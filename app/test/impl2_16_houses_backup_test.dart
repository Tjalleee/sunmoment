// Review 17 (round 2): houses, a new phone and the backup.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/impl2_16_houses_backup_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/new_phone_todo.dart';

import 'auto_backup_test.dart' show FakeFolder, fakeFile;

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

String _list(String active, List<String> ids) => jsonEncode({
      'active': active,
      'list': [
        for (final i in ids) {'id': i, 'name': 'Huis $i'}
      ],
      'next': ids.length + 1,
    });

/// A folder whose writes to [slow] wait for [release].
class _SlowFolder extends FakeFolder {
  final String slow;
  final gate = Completer<void>();
  final into = <String>[];
  _SlowFolder(this.slow);

  @override
  Future<FolderWrite> write(String folder, String name, String text) async {
    if (folder == slow) await gate.future;
    files[name] = text;
    into.add(folder);
    return FolderWrite.ok;
  }
}

void main() {
  setUp(_prefs);
  tearDown(AutoBackup.resetForTest);

  group('17.1.1 a switch that does not work', () {
    test('a broken copy: no marker left, the broken text kept, an error',
        () async {
      _prefs({
        Houses.listKey: _list('1', ['1', '2']),
        Houses.copyKey('2'): '{kapot',
      });
      await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
      await expectLater(Houses.switchTo('2'), throwsStateError);
      final prefs = SharedPreferencesAsync();
      expect(await prefs.getString(Houses.switchingKey), isNull);
      expect(await prefs.getString('${Houses.copyKey('2')}_corrupt'), '{kapot');
      expect((await Houses.load()).activeId, '1');
      // A start does not try it again.
      await Houses.finishSwitch();
      expect(await prefs.getString(Houses.switchingKey), isNull);
    });

    testWidgets('the user hears that they stay in the house in use',
        (t) async {
      _prefs({
        Houses.listKey: _list('1', ['1', '2']),
        Houses.copyKey('2'): '{kapot',
      });
      const hs = Houses([House('1', 'Thuis'), House('2', 'Zee')], '1');
      var switched = false;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl', 'NL')],
        locale: const Locale('nl', 'NL'),
        home: Scaffold(
            body: ListView(children: [
          HousesFields(
              houses: hs,
              beforeSwitch: () async {},
              onSwitched: () async => switched = true,
              onChanged: (_) {}),
        ])),
      ));
      await t.tap(find.text('Zee'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('huis_wissel_ok')));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(switched, isFalse);
      expect(find.text(S.huisWisselMislukt('Thuis')), findsOneWidget);
    });
  });

  group('17.1.2 a list of houses that cannot be read', () {
    test('the houses come back from their copies, the text is kept',
        () async {
      _prefs({
        Houses.listKey: '{kapot',
        Houses.copyKey('2'): '{}',
        Houses.copyKey('3'): '{}',
      });
      final hs = await Houses.load();
      expect(hs.list.map((h) => h.id).toList(), ['1', '2', '3']);
      expect(hs.activeId, '1');
      expect(hs.nextId, 4);
      expect(await SharedPreferencesAsync().getString('houses_v1_corrupt'),
          '{kapot');
      // Stored again, so a second load reads it as usual.
      expect((await Houses.load()).list.length, 3);
    });
  });

  group('17.3 and 17.5.1 the backup run', () {
    test('17.3.1 a forced run waits for the busy one and then writes to '
        'the new folder', () async {
      final folder = _SlowFolder('content://old');
      AutoBackup.folder = folder;
      AutoBackup.buildFile = () async => fakeFile('Utrecht');
      await SharedPreferencesAsync().setString(
          autoBackupKey, jsonEncode({'on': true, 'folder': 'content://old'}));
      final first = AutoBackup.run();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final turned = AutoBackup.turnOn((uri: 'content://new', name: 'Nieuw'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      folder.gate.complete();
      await first;
      final s = await turned;
      expect(folder.into.where((f) => f == 'content://new'), hasLength(1));
      expect(s.lastFile, isNotNull);
    });

    test('17.3.2 a file built while the house was switched is not written',
        () async {
      final folder = FakeFolder();
      AutoBackup.folder = folder;
      _prefs({
        Houses.listKey: _list('1', ['1', '2']),
        autoBackupKey: jsonEncode({'on': true, 'folder': 'content://f'}),
      });
      AutoBackup.buildFile = () async {
        await SharedPreferencesAsync().setString(Houses.listKey, _list('2', ['1', '2']));
        return fakeFile('Utrecht');
      };
      expect(await AutoBackup.run(force: true), AutoBackupRun.notDue);
      expect(folder.writes, 0);
    });

    test('17.5.1 a step without an answer fails, and the next run starts',
        () async {
      const channel = MethodChannel('app.sunmoment/backup');
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel, (_) => Completer<Object?>().future);
      addTearDown(() =>
          binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
      AutoBackup.folder =
          const ChannelBackupFolder(limit: Duration(milliseconds: 50));
      AutoBackup.buildFile = () async => fakeFile('Utrecht');
      await SharedPreferencesAsync().setString(
          autoBackupKey, jsonEncode({'on': true, 'folder': 'content://f'}));
      expect(await AutoBackup.run(force: true), AutoBackupRun.failed);
      expect((await AutoBackup.load()).problem, AutoBackupProblem.write);
      expect(await AutoBackup.run(force: true), AutoBackupRun.failed);
    });
  });

  test('17.8.1 another house with a broken log comes, without that log',
      () {
    final settings = jsonEncode({'placeName': 'Zee', 'lat': 52.0, 'lon': 4.0});
    final file = jsonEncode({
      'format': phoneMoveFormat,
      'version': 1,
      'settings': {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1},
      'houses': {
        'inUse': 'Thuis',
        'others': [
          {
            'name': 'Zee',
            'values': {
              'settings_v1': ['s', settings],
              'yield_log_v1': ['s', '{"expected":{"2026-06-10":"veel"}}'],
              'shift_log_v1': ['s', '{"e":3}'],
              'sun_log_kwh_v1': ['s', '12'],
              'sun_log_lifetime_v1': ['i', 4],
            },
          },
        ],
      },
    });
    final data = readPhoneMoveFile(file);
    expect(data.houses, hasLength(1));
    final v = data.houses.single.values;
    expect(v.containsKey('settings_v1'), isTrue);
    expect(v.containsKey('yield_log_v1'), isFalse);
    expect(v.containsKey('shift_log_v1'), isFalse);
    expect(v.containsKey('sun_log_kwh_v1'), isFalse);
    expect(v['sun_log_lifetime_v1'], 4);
  });

  test('17.16.1 a backup that is on but failed for weeks is on the card',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    if (!AutoBackup.available) return;
    await SharedPreferencesAsync().setString(
        autoBackupKey,
        jsonEncode({
          'on': true,
          'folder': 'content://f',
          'problem': 'access',
        }));
    final todo = await readNewPhoneTodo();
    expect(todo.backup, isTrue);
    expect(todo.backupProblem, AutoBackupProblem.access);
  });
}
