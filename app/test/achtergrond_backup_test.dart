// Cluster delta (29 November 2026), A-10 (kBackgroundBackup): the
// automatic backup from the background task, through the
// shared_preferences file (PrefsBackupFolder). Android's side
// (FolderBackup.onRequest) is played here by a fake that answers each
// question as FolderBackup.kt does.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/achtergrond_backup_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/settings.dart';

import 'auto_backup_test.dart' show FakeFolder, fakeFile;

/// Android's process: answers each question in the older store, as
/// FolderBackup.onRequest does, with [folder] as the folder.
class FakeAndroid {
  final FakeFolder folder;
  final questions = <String>[];
  Timer? _timer;
  String? _last;
  FakeAndroid(this.folder);

  void start() {
    _timer = Timer.periodic(const Duration(milliseconds: 5), (_) async {
      final store = SharedPreferencesStorePlatform.instance;
      final raw = (await store.getAll())['flutter.$autoBackupRequestKey'];
      if (raw is! String || raw == _last) return;
      _last = raw;
      final j = jsonDecode(raw) as Map;
      questions.add(j['method'] as String);
      final f = j['folder'] as String? ?? '';
      final name = j['name'] as String? ?? '';
      final Object? value = switch (j['method']) {
        'list' => await folder.list(f),
        'write' => (await folder.write(f, name, j['text'] as String)).name,
        'delete' => await folder.delete(f, name),
        'read' => await folder.read(f, name),
        _ => null,
      };
      await store.setValue('String', 'flutter.$autoBackupAnswerKey',
          jsonEncode({'id': j['id'], 'value': value}));
    });
  }

  void stop() => _timer?.cancel();
}

void main() {
  late FakeFolder folder;
  final day1 = DateTime.utc(2026, 11, 23, 10);

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
    folder = FakeFolder();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    backgroundBackupEnabled = true;
    AutoBackup.backgroundFolder = const PrefsBackupFolder(
        wait: Duration(seconds: 2), poll: Duration(milliseconds: 5));
    AutoBackup.buildFile = () async => fakeFile('Utrecht');
    await SharedPreferencesAsync().setString(
        autoBackupKey,
        jsonEncode(const AutoBackupState(
                on: true, folder: 'content://tree/docs', folderName: 'Docs')
            .toJson()));
  });
  tearDown(() {
    AutoBackup.resetForTest();
    backgroundBackupEnabled = kBackgroundBackup;
    debugDefaultTargetPlatformOverride = null;
  });

  test('the switch is off in this version', () {
    expect(kBackgroundBackup, isFalse);
  });

  test('a backup that is due is written, read back and kept', () async {
    final android = FakeAndroid(folder)..start();
    addTearDown(android.stop);
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.written);
    expect(folder.files.keys, ['sunmoment-backup-2026-11-23.json']);
    expect(android.questions, containsAllInOrder(['write', 'read', 'list']));
    final s = await AutoBackup.load();
    expect(s.lastFile, 'sunmoment-backup-2026-11-23.json');
    expect(s.problem, isNull);
    // Nothing is left behind in the store.
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getString(autoBackupRequestKey), isNull);
    expect(prefs.getString(autoBackupAnswerKey), isNull);
    // The next run that day: nothing due, no question asked.
    android.questions.clear();
    expect(
        await withClock(Clock.fixed(day1.add(const Duration(hours: 2))),
            () => AutoBackup.runInBackground()),
        AutoBackupRun.notDue);
    expect(android.questions, isEmpty);
  });

  test('the rotation runs too: the newest two stay', () async {
    final android = FakeAndroid(folder)..start();
    addTearDown(android.stop);
    folder.files['mijn-foto.jpg'] = 'x';
    for (var d = 0; d < 3; d++) {
      AutoBackup.buildFile = () async => fakeFile('Utrecht $d');
      final r = await withClock(
          Clock.fixed(day1.add(Duration(days: 7 * d))),
          () => AutoBackup.runInBackground());
      expect(r, AutoBackupRun.written);
    }
    expect(folder.files.keys.toSet(), {
      'mijn-foto.jpg',
      'sunmoment-backup-2026-11-30.json',
      'sunmoment-backup-2026-12-07.json',
    });
  });

  test('no answer from Android: a failed try, nothing deleted', () async {
    folder.files['sunmoment-backup-2026-11-01.json'] = fakeFile('oud');
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.failed);
    expect(folder.files.keys, ['sunmoment-backup-2026-11-01.json']);
    expect((await AutoBackup.load()).problem, AutoBackupProblem.write);
  });

  test('nothing without the switch, the backup switch or readable settings',
      () async {
    final android = FakeAndroid(folder)..start();
    addTearDown(android.stop);
    backgroundBackupEnabled = false;
    expect(await AutoBackup.runInBackground(), AutoBackupRun.notDue);
    backgroundBackupEnabled = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await AutoBackup.runInBackground(), AutoBackupRun.notDue);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'settings_v1': 'kapot'});
    expect(await AutoBackup.runInBackground(), AutoBackupRun.notDue);
    await SharedPreferencesAsync().remove(autoBackupKey);
    expect(await AutoBackup.runInBackground(), AutoBackupRun.notDue);
    expect(android.questions, isEmpty);
    expect(folder.files, isEmpty);
  });
}
