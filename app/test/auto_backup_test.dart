// backup1 (kAutoBackup): the automatic backup into a folder the user
// picks (data/auto_backup.dart, ui/settings/auto_backup_tile.dart), with a
// fake folder instead of Android's Storage Access Framework.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart' show debugPhoneZone;
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/start_over.dart' show ownNewerStoreKey;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/auto_backup_tile.dart';

/// A folder in memory: its files, and what goes wrong.
class FakeFolder implements BackupFolder {
  final files = <String, String>{};
  PickedFolder? toPick = (uri: 'content://tree/docs', name: 'Documents');
  FolderWrite next = FolderWrite.ok;
  final released = <String>[];
  int writes = 0;

  /// vertrouwen1 N5: what a read-back gives instead of the file (null:
  /// the file as written).
  String? Function(String text)? readsAs;
  final reads = <String>[];

  @override
  Future<PickedFolder?> pick() async => toPick;

  @override
  Future<void> release(String folder) async => released.add(folder);

  @override
  Future<List<String>?> list(String folder) async =>
      next == FolderWrite.access ? null : files.keys.toList();

  @override
  Future<FolderWrite> write(String folder, String name, String text) async {
    writes++;
    if (next == FolderWrite.ok) files[name] = text;
    return next;
  }

  @override
  Future<bool> delete(String folder, String name) async =>
      files.remove(name) != null;

  @override
  Future<String?> read(String folder, String name) async {
    reads.add(name);
    final text = files[name];
    if (text == null) return null;
    return readsAs == null ? text : readsAs!(text);
  }
}

/// A move file with [data] as its content, made at the clock's now.
String fakeFile(String data) => const JsonEncoder.withIndent('  ').convert({
      'format': 'sunmoment-export',
      'version': 1,
      'createdUtc': clock.now().toUtc().toIso8601String(),
      'settings': {'placeName': data, 'lat': 52.09, 'lon': 5.12},
    });

void main() {
  late FakeFolder folder;
  var data = 'Utrecht';

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    folder = FakeFolder();
    data = 'Utrecht';
    AutoBackup.folder = folder;
    AutoBackup.buildFile = () async => fakeFile(data);
    // Group U: a phone in Amsterdam, whatever the machine's TZ (the
    // backup's day is the phone's own; Auckland and Los Angeles failed).
    debugPhoneZone = 'Europe/Amsterdam';
  });
  tearDown(AutoBackup.resetForTest);
  tearDown(() => debugPhoneZone = null);

  final day1 = DateTime.utc(2026, 11, 23, 10);
  Future<T> at<T>(DateTime utc, Future<T> Function() body) =>
      withClock(Clock.fixed(utc), body);

  group('names', () {
    test('the file name is the phone\'s own date', () {
      expect(autoBackupFileName(day1), 'sunmoment-backup-2026-11-23.json');
      expect(autoBackupFilePattern.hasMatch('sunmoment-backup-2026-11-23.json'),
          isTrue);
      for (final other in [
        'sunmoment-2026-11-23.json',
        'sunmoment-backup-2026-11-23.json.bak',
        'mijn-foto.jpg',
        'sunmoment-backup-latest.json',
      ]) {
        expect(autoBackupFilePattern.hasMatch(other), isFalse, reason: other);
      }
    });

    test('the stored key is wiped by "Alles wissen" and is in §4', () {
      expect(ownNewerStoreKey(autoBackupKey), isTrue);
    });

    test('the fingerprint ignores when the file was made', () {
      final a = withClock(Clock.fixed(day1), () => fakeFile('x'));
      final b = withClock(
          Clock.fixed(day1.add(const Duration(days: 3))), () => fakeFile('x'));
      final c = withClock(Clock.fixed(day1), () => fakeFile('y'));
      expect(a, isNot(b));
      expect(autoBackupHash(a), autoBackupHash(b));
      expect(autoBackupHash(a), isNot(autoBackupHash(c)));
    });
  });

  group('due', () {
    const on = AutoBackupState(on: true, folder: 'f', folderName: 'F');
    final last = on.copyWith(lastUtc: day1, lastHash: 'h1');

    test('never while off or without a folder', () {
      expect(autoBackupDue(AutoBackupState.off, nowUtc: day1, hash: 'h'),
          isFalse);
      expect(
          autoBackupDue(const AutoBackupState(on: true),
              nowUtc: day1, hash: 'h'),
          isFalse);
    });

    test('the first one at once', () {
      expect(autoBackupDue(on, nowUtc: day1, hash: 'h1'), isTrue);
    });

    test('unchanged: not before a week', () {
      expect(
          autoBackupDue(last,
              nowUtc: day1.add(const Duration(days: 6, hours: 23)),
              hash: 'h1'),
          isFalse);
      expect(
          autoBackupDue(last,
              nowUtc: day1.add(const Duration(days: 7)), hash: 'h1'),
          isTrue);
    });

    test('changed: the next day, not the same day', () {
      expect(
          autoBackupDue(last,
              nowUtc: day1.add(const Duration(hours: 5)), hash: 'h2'),
          isFalse);
      expect(
          autoBackupDue(last,
              nowUtc: day1.add(const Duration(hours: 16)), hash: 'h2'),
          isTrue,
          reason: 'past midnight in Amsterdam: another day');
    });

    test('after a failed try: not again within six hours', () {
      final failed = on.copyWith(
          triedUtc: day1, problem: AutoBackupProblem.write);
      expect(
          autoBackupDue(failed,
              nowUtc: day1.add(const Duration(hours: 1)), hash: 'h'),
          isFalse);
      expect(
          autoBackupDue(failed,
              nowUtc: day1.add(const Duration(hours: 6)), hash: 'h'),
          isTrue);
    });

    test('a clock set back writes again', () {
      expect(
          autoBackupDue(last,
              nowUtc: day1.subtract(const Duration(days: 2)), hash: 'h1'),
          isTrue);
    });

    test('the state survives a round trip, and broken JSON is off', () {
      final s = last.copyWith(
          lastFile: 'sunmoment-backup-2026-11-23.json',
          triedUtc: day1,
          problem: AutoBackupProblem.access);
      final back = AutoBackupState.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(back.on, isTrue);
      expect(back.folder, 'f');
      expect(back.lastUtc, day1);
      expect(back.lastFile, 'sunmoment-backup-2026-11-23.json');
      expect(back.problem, AutoBackupProblem.access);
      expect(AutoBackupState.fromJson('x').on, isFalse);
      expect(AutoBackupState.fromJson({'on': true}).on, isFalse,
          reason: 'no folder');
      expect(
          AutoBackupState.fromJson({'on': true, 'folder': 'f', 'lastFile': '../x'})
              .lastFile,
          isNull);
    });
  });

  group('keep the newest two', () {
    const a = 'sunmoment-backup-2026-11-01.json';
    const b = 'sunmoment-backup-2026-11-08.json';
    const c = 'sunmoment-backup-2026-11-15.json';
    const d = 'sunmoment-backup-2026-11-22.json';

    test('older backups go, other files never', () {
      expect(
          autoBackupToDelete([a, 'foto.jpg', b, c, 'sunmoment-2026-11-01.json', d],
              written: d),
          [a, b]);
      expect(autoBackupToDelete([c, d], written: d), isEmpty);
      expect(autoBackupToDelete([], written: d), isEmpty);
    });

    test('an unchanged week replaces the last one', () {
      expect(autoBackupToDelete([b, c, d], written: d, replaced: c), [c],
          reason: 'b, the last different one, stays');
      expect(autoBackupToDelete([c, d], written: d, replaced: d), isEmpty,
          reason: 'never the file just written');
      expect(autoBackupToDelete([c, d], written: d, replaced: 'foto.jpg'),
          isEmpty);
    });

    test('the written file stays, also when the clock went back', () {
      expect(autoBackupToDelete([b, c, d], written: a), [b, c]);
    });
  });

  group('run', () {
    Future<void> turnOn() => at(day1, () async {
          await AutoBackup.turnOn(folder.toPick!);
        });

    // impl3-15: the second backup of a day writes over the first; when it
    // does not read back, that file is gone and not shown as checked.
    test('a failed second backup on one day forgets the last one', () async {
      await turnOn();
      final name = autoBackupFileName(day1);
      expect((await AutoBackup.load()).lastFile, name);
      data = 'Amersfoort';
      folder.readsAs = (_) => 'kapot';
      expect(
          await at(day1.add(const Duration(hours: 5)),
              () => AutoBackup.run(force: true)),
          AutoBackupRun.failed);
      final s = await AutoBackup.load();
      expect(folder.files.containsKey(name), isFalse);
      expect(s.lastFile, isNull);
      expect(s.lastUtc, isNull);
      expect(s.lastChecked, isFalse);
      expect(s.problem, AutoBackupProblem.unreadable);
    });

    test('a cut-off second write on one day forgets the last one', () async {
      await turnOn();
      folder.next = FolderWrite.failed;
      expect(
          await at(day1.add(const Duration(hours: 5)),
              () => AutoBackup.run(force: true)),
          AutoBackupRun.failed);
      final s = await AutoBackup.load();
      expect(s.lastFile, isNull);
      expect(s.lastChecked, isFalse);
    });

    test('off: nothing is written', () async {
      expect(await at(day1, () => AutoBackup.run()), AutoBackupRun.notDue);
      expect(folder.writes, 0);
    });

    test('on: a first backup at once, then not again the same day',
        () async {
      await turnOn();
      expect(folder.files.keys, ['sunmoment-backup-2026-11-23.json']);
      final s = await AutoBackup.load();
      expect(s.on, isTrue);
      expect(s.folderName, 'Documents');
      expect(s.lastUtc, day1);
      expect(s.problem, isNull);
      data = 'Amersfoort';
      expect(
          await at(day1.add(const Duration(hours: 2)), () => AutoBackup.run()),
          AutoBackupRun.notDue);
      expect(folder.writes, 1);
    });

    test('after a change, the next day; the newest two stay', () async {
      folder.files['foto.jpg'] = 'mine';
      await turnOn();
      for (var i = 1; i <= 3; i++) {
        data = 'Plaats $i';
        expect(
            await at(day1.add(Duration(days: i)), () => AutoBackup.run()),
            AutoBackupRun.written);
      }
      expect(folder.files.keys.toSet(), {
        'foto.jpg',
        'sunmoment-backup-2026-11-25.json',
        'sunmoment-backup-2026-11-26.json',
      });
      expect(folder.files['sunmoment-backup-2026-11-26.json'],
          contains('Plaats 3'));
    });

    test('a week without changes replaces the last one, keeps the one '
        'before', () async {
      await turnOn();
      data = 'Amersfoort';
      await at(day1.add(const Duration(days: 1)), () => AutoBackup.run());
      expect(
          await at(day1.add(const Duration(days: 5)), () => AutoBackup.run()),
          AutoBackupRun.notDue);
      expect(
          await at(day1.add(const Duration(days: 8)), () => AutoBackup.run()),
          AutoBackupRun.written);
      expect(folder.files.keys.toSet(), {
        'sunmoment-backup-2026-11-23.json',
        'sunmoment-backup-2026-12-01.json',
      });
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Utrecht'));
    });

    test('a lost folder: the problem is kept, retried later, cleared by a '
        'good one', () async {
      await turnOn();
      folder.next = FolderWrite.access;
      data = 'Amersfoort';
      final t1 = day1.add(const Duration(days: 1));
      expect(await at(t1, () => AutoBackup.run()), AutoBackupRun.failed);
      var s = await AutoBackup.load();
      expect(s.problem, AutoBackupProblem.access);
      expect(s.lastUtc, day1, reason: 'the last good one');
      expect(s.on, isTrue, reason: 'the switch stays on');
      expect(
          await at(t1.add(const Duration(hours: 1)), () => AutoBackup.run()),
          AutoBackupRun.notDue);
      folder.next = FolderWrite.failed;
      expect(
          await at(t1.add(const Duration(hours: 7)), () => AutoBackup.run()),
          AutoBackupRun.failed);
      expect((await AutoBackup.load()).problem, AutoBackupProblem.write);
      folder.next = FolderWrite.ok;
      expect(
          await at(t1.add(const Duration(hours: 14)), () => AutoBackup.run()),
          AutoBackupRun.written);
      s = await AutoBackup.load();
      expect(s.problem, isNull);
      expect(s.triedUtc, isNull);
    });

    test('"Nu een back-up maken" writes also when not due', () async {
      await turnOn();
      expect(
          await at(day1.add(const Duration(hours: 1)),
              () => AutoBackup.run(force: true)),
          AutoBackupRun.written);
      expect(folder.writes, 2);
      expect(folder.files.length, 1, reason: 'the same day: the same file');
    });

    test('off gives up the folder; its files stay', () async {
      await turnOn();
      await AutoBackup.turnOff();
      expect(folder.released, ['content://tree/docs']);
      expect(folder.files, hasLength(1));
      expect((await AutoBackup.load()).on, isFalse);
      expect(
          await at(day1.add(const Duration(days: 9)), () => AutoBackup.run()),
          AutoBackupRun.notDue);
    });

    test('P044-0: unreadable settings write nothing, delete nothing, and '
        'the last good copy outlives the new set-up', () async {
      await turnOn();
      data = 'Amersfoort';
      await at(day1.add(const Duration(days: 1)), () => AutoBackup.run());
      final good = folder.files.keys.toSet();
      expect(good, hasLength(2));
      // The settings break: nothing at all happens in the folder.
      var unreadable = true;
      AutoBackup.settingsUnreadable = () => unreadable;
      AutoBackup.buildFile = () async => '{"format":"sunmoment-export"}';
      expect(
          await at(day1.add(const Duration(days: 3)), () => AutoBackup.run()),
          AutoBackupRun.notDue);
      expect(folder.files.keys.toSet(), good);
      expect((await AutoBackup.load()).keepFile,
          'sunmoment-backup-2026-11-24.json');
      // "Opnieuw instellen": new settings, used for days.
      unreadable = false;
      AutoBackup.buildFile = () async => fakeFile(data);
      for (var i = 4; i <= 7; i++) {
        data = 'Nieuw $i';
        expect(
            await at(day1.add(Duration(days: i)), () => AutoBackup.run()),
            AutoBackupRun.written);
      }
      expect(folder.files.keys.toSet(), {
        'sunmoment-backup-2026-11-24.json',
        'sunmoment-backup-2026-11-29.json',
        'sunmoment-backup-2026-11-30.json',
      });
      expect(folder.files['sunmoment-backup-2026-11-24.json'],
          contains('Amersfoort'));
    });

    test('P044-0: a file the app could not read back is not written',
        () async {
      await turnOn();
      AutoBackup.buildFile = () async => '{"format":"sunmoment-export"}';
      expect(
          await at(day1.add(const Duration(days: 2)), () => AutoBackup.run()),
          AutoBackupRun.failed);
      expect(folder.files.keys, ['sunmoment-backup-2026-11-23.json']);
      // The tile says the backup did not work (not an old "last backup").
      final s = await AutoBackup.load();
      expect(s.problem, AutoBackupProblem.write);
      expect(s.lastUtc, day1, reason: 'the last good one');
    });

    test('P045-0: the copy before "Bestand openen" outlives the rotation',
        () async {
      await turnOn();
      expect(await at(day1, AutoBackup.copyBeforeImport), isTrue);
      expect(folder.files.keys,
          contains('sunmoment-voor-overzetten-2026-11-23.json'));
      // The wrong file was read in; three days of due backups follow.
      for (var i = 1; i <= 3; i++) {
        data = 'Verkeerd $i';
        await at(day1.add(Duration(days: i)), () => AutoBackup.run());
      }
      expect(folder.files['sunmoment-voor-overzetten-2026-11-23.json'],
          contains('Utrecht'));
      // Off: nothing is copied.
      await AutoBackup.turnOff();
      folder.files.clear();
      expect(await at(day1, AutoBackup.copyBeforeImport), isFalse);
      expect(folder.files, isEmpty);
    });

    // vertrouwen1 N5 (kBackupReadBack): the file is read back before an
    // older one may go.
    test('N5: a backup is read back and marked checked', () async {
      await turnOn();
      expect(folder.reads, ['sunmoment-backup-2026-11-23.json']);
      final s = await AutoBackup.load();
      expect(s.checkedUtc, day1);
      expect(s.lastChecked, isTrue);
      final again = AutoBackupState.fromJson(
          jsonDecode(jsonEncode(s.toJson())));
      expect(again.checkedUtc, day1, reason: 'stored');
    });

    test('N5: a file that does not read back deletes nothing', () async {
      await turnOn();
      data = 'Plaats 1';
      await at(day1.add(const Duration(days: 1)), () => AutoBackup.run());
      final before = Map.of(folder.files);
      expect(before, hasLength(2));
      // A card that hands back something else (cut off, other text).
      folder.readsAs = (t) => t.substring(0, t.length ~/ 2);
      data = 'Plaats 2';
      final day3 = day1.add(const Duration(days: 2));
      expect(await at(day3, () => AutoBackup.run()), AutoBackupRun.failed);
      final s = await AutoBackup.load();
      expect(s.problem, AutoBackupProblem.unreadable);
      expect(s.lastUtc, day1.add(const Duration(days: 1)),
          reason: 'the last good backup stays the last backup');
      expect(s.lastChecked, isTrue);
      // Both older backups are still there; the new file is not counted.
      for (final e in before.entries) {
        expect(folder.files[e.key], e.value);
      }
      // fixer 97: the file that failed is gone, so no later rotation
      // counts it.
      expect(folder.files, hasLength(2));
      // The next try that reads back right clears the line.
      folder.readsAs = null;
      expect(
          await at(day3.add(autoBackupRetry), () => AutoBackup.run()),
          AutoBackupRun.written);
      expect((await AutoBackup.load()).problem, isNull);
    });

    // fixer 97: a failed file never pushes the last good one out later.
    test('N5: after a failed read-back the next backup keeps a good one',
        () async {
      await turnOn();
      data = 'Plaats 1';
      final day2 = day1.add(const Duration(days: 1));
      await at(day2, () => AutoBackup.run());
      folder.readsAs = (t) => t.substring(0, t.length ~/ 2);
      data = 'Plaats 2';
      final day3 = day1.add(const Duration(days: 2));
      expect(await at(day3, () => AutoBackup.run()), AutoBackupRun.failed);
      folder.readsAs = null;
      data = 'Plaats 3';
      final day4 = day1.add(const Duration(days: 3));
      expect(await at(day4, () => AutoBackup.run(force: true)),
          AutoBackupRun.written);
      expect(folder.files.keys.toList()..sort(), [
        autoBackupFileName(day2),
        autoBackupFileName(day4),
      ]);
    });

    test('N5: a file that reads back the same but cannot be opened fails',
        () async {
      await turnOn();
      folder.readsAs = (_) => '{"format":"other"}';
      expect(await at(day1, () => AutoBackup.run(force: true)),
          AutoBackupRun.failed);
      expect((await AutoBackup.load()).problem, AutoBackupProblem.unreadable);
    });

    test('N5: the copy before "Bestand openen" is read back too', () async {
      await turnOn();
      folder.reads.clear();
      expect(await at(day1, AutoBackup.copyBeforeImport), isTrue);
      expect(folder.reads, ['sunmoment-voor-overzetten-2026-11-23.json']);
      folder.readsAs = (_) => '';
      expect(await at(day1, AutoBackup.copyBeforeImport), isFalse);
    });

    test('N5 flag off: no read-back, as before', () async {
      backupReadBackEnabled = false;
      addTearDown(() => backupReadBackEnabled = kBackupReadBack);
      folder.readsAs = (_) => '';
      await turnOn();
      expect(folder.reads, isEmpty);
      final s = await AutoBackup.load();
      expect(s.lastUtc, day1);
      expect(s.problem, isNull);
      expect(s.lastChecked, isFalse);
    });

    // Fixer 52 (reviews 136, 141): the kept copy and other files.
    test('P044-0: "Nu een back-up maken" never writes over the kept copy',
        () async {
      await turnOn();
      AutoBackup.settingsUnreadable = () => true;
      await at(day1.add(const Duration(hours: 1)), () => AutoBackup.run());
      AutoBackup.settingsUnreadable = () => false;
      data = 'Leeg';
      expect(
          await at(day1.add(const Duration(hours: 2)),
              () => AutoBackup.run(force: true)),
          AutoBackupRun.notDue);
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Utrecht'));
      expect(
          await at(day1.add(const Duration(days: 1)),
              () => AutoBackup.run(force: true)),
          AutoBackupRun.written);
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Utrecht'));
    });

    test('P044-0: off and on with the same folder keeps the kept copy',
        () async {
      await turnOn();
      AutoBackup.settingsUnreadable = () => true;
      await at(day1, () => AutoBackup.run());
      AutoBackup.settingsUnreadable = () => false;
      for (var i = 1; i <= 2; i++) {
        data = 'Nieuw $i';
        await at(day1.add(Duration(days: i)), () => AutoBackup.run());
      }
      await AutoBackup.turnOff();
      expect((await AutoBackup.load()).on, isFalse);
      await at(day1.add(const Duration(days: 2)),
          () => AutoBackup.turnOn(folder.toPick!));
      expect((await AutoBackup.load()).keepFile,
          'sunmoment-backup-2026-11-23.json');
      for (var i = 3; i <= 5; i++) {
        data = 'Nieuw $i';
        await at(day1.add(Duration(days: i)), () => AutoBackup.run());
      }
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Utrecht'));
    });

    test('a folder with another phone\'s backups keeps their newest',
        () async {
      folder.files['sunmoment-backup-2026-11-20.json'] = fakeFile('Oud 1');
      folder.files['sunmoment-backup-2026-11-23.json'] = fakeFile('Oud 2');
      data = 'Nieuw';
      await turnOn();
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Oud 2'), reason: 'not written over the same day');
      for (var i = 1; i <= 3; i++) {
        data = 'Nieuw $i';
        await at(day1.add(Duration(days: i)), () => AutoBackup.run());
      }
      expect(folder.files['sunmoment-backup-2026-11-23.json'],
          contains('Oud 2'));
      expect(folder.files.containsKey('sunmoment-backup-2026-11-20.json'),
          isFalse);
    });

    test('P045-0: a second "Bestand openen" on one day keeps the first copy',
        () async {
      await turnOn();
      expect(await at(day1, AutoBackup.copyBeforeImport), isTrue);
      data = 'Verkeerd';
      expect(await at(day1.add(const Duration(hours: 1)),
          AutoBackup.copyBeforeImport), isTrue);
      expect(folder.files['sunmoment-voor-overzetten-2026-11-23.json'],
          contains('Utrecht'));
    });

    test('another folder gives up the old one', () async {
      await turnOn();
      await at(day1, () => AutoBackup.turnOn((uri: 'content://tree/sd', name: 'SD')));
      expect(folder.released, ['content://tree/docs']);
      expect((await AutoBackup.load()).folderName, 'SD');
    });
  });

  group('card', () {
    Future<void> pump(WidgetTester t, {TargetPlatform? platform}) async {
      await t.pumpWidget(MaterialApp(
          theme: ThemeData(platform: platform),
          home: const Scaffold(
              body: SingleChildScrollView(child: AutoBackupTile()))));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
    }

    testWidgets('off by default; on picks a folder and shows the last '
        'backup', (t) async {
      expect(kAutoBackup, isTrue);
      await pump(t);
      final sw = find.byKey(const ValueKey('backup_switch'));
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
      expect(find.text(S.backupTitel), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_nu')), findsNothing);
      await t.runAsync(() async {
        await t.tap(sw);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      expect(t.widget<SwitchListTile>(sw).value, isTrue);
      expect(find.text(S.backupMap('Documents')), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_nu')), findsOneWidget);
      expect(find.text(S.backupTerugzetten), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_probleem')), findsNothing);
      expect(folder.files, hasLength(1));
    });

    // Fixer 54 (r141, r144): the kept good backup is named (the newest
    // files hold the new set-up); a copy on the phone goes with the phone.
    testWidgets('the kept good backup is named', (t) async {
      await t.runAsync(() async {
        await at(day1, () => AutoBackup.turnOn(folder.toPick!));
        AutoBackup.settingsUnreadable = () => true;
        await at(day1.add(const Duration(days: 2)), () => AutoBackup.run());
        AutoBackup.settingsUnreadable = () => false;
      });
      await pump(t);
      final keep = (await t.runAsync(AutoBackup.load))!.keepFile!;
      expect(find.text(S.backupGoedBestand(keep)), findsOneWidget);
      expect(find.text(S.backupTelefoonKwijt), findsOneWidget);
    });

    testWidgets('no keep file: no line naming one', (t) async {
      await t.runAsync(() => at(day1, () => AutoBackup.turnOn(folder.toPick!)));
      await pump(t);
      expect(find.byKey(const ValueKey('backup_goed')), findsNothing);
      expect(find.byKey(const ValueKey('backup_telefoon')), findsOneWidget);
    });

    // Fixer 55 (reviews 137, 138, 142): "Nu een back-up maken" says it
    // worked; how to restore, also to before a file was read in.
    testWidgets('backup now shows a SnackBar; restore lines are shown',
        (t) async {
      await t.runAsync(() => AutoBackup.turnOn(folder.toPick!));
      await pump(t);
      expect(find.text(S.backupTerugzetten), findsOneWidget);
      expect(find.text(S.backupVoorOverzetten), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('backup_nu')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(S.backupGemaakt), findsOneWidget);
    });

    Future<void> tapNow(WidgetTester t) async {
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('backup_nu')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }

    // 17.4.1: "Nu een back-up maken" always says something.
    testWidgets('backup now, no new file (kept copy of today): a SnackBar',
        (t) async {
      await t.runAsync(() async {
        await AutoBackup.turnOn(folder.toPick!);
        final s = await AutoBackup.load();
        await SharedPreferencesAsync().setString(
            autoBackupKey,
            jsonEncode(s
                .copyWith(keepFile: autoBackupFileName(clock.now().toUtc()))
                .toJson()));
      });
      await pump(t);
      final writes = folder.writes;
      await tapNow(t);
      expect(folder.writes, writes);
      expect(find.text(S.backupNietNodig), findsOneWidget);
    });

    // impl3-15: a new phone with the old phone's folder: the kept copy
    // has today's date and this phone never made a backup.
    testWidgets('backup now, no backup on this phone yet: no promise',
        (t) async {
      folder.files[autoBackupFileName(clock.now().toUtc())] = fakeFile('Oud');
      await t.runAsync(() => AutoBackup.turnOn(folder.toPick!));
      expect((await t.runAsync(AutoBackup.load))!.lastUtc, isNull);
      await pump(t);
      await tapNow(t);
      expect(find.text(S.backupNuNiet), findsOneWidget);
      expect(find.text(S.backupNietNodig), findsNothing);
    });

    testWidgets('backup now with settings that cannot be read: it failed',
        (t) async {
      await t.runAsync(() => AutoBackup.turnOn(folder.toPick!));
      AutoBackup.settingsUnreadable = () => true;
      await pump(t);
      await tapNow(t);
      expect(find.text(S.backupMislukt), findsWidgets);
    });

    // 17.20.1: the folder name in its own direction in a right-to-left
    // screen.
    testWidgets('right to left: the folder name is isolated', (t) async {
      await t.runAsync(() => AutoBackup.turnOn(folder.toPick!));
      await t.pumpWidget(const MaterialApp(
          home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                  body: SingleChildScrollView(child: AutoBackupTile())))));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
      expect(find.text(S.backupMap('\u2068Documents\u2069')), findsOneWidget);
    });

    testWidgets('no folder picked: the switch stays off', (t) async {
      folder.toPick = null;
      await pump(t);
      final sw = find.byKey(const ValueKey('backup_switch'));
      await t.runAsync(() async {
        await t.tap(sw);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
      expect(folder.writes, 0);
    });

    testWidgets('a lost folder: one calm line in the card', (t) async {
      await t.runAsync(() async {
        await AutoBackup.turnOn(folder.toPick!);
        folder.next = FolderWrite.access;
        await AutoBackup.run(force: true);
      });
      await pump(t);
      expect(find.text(S.backupGeenToegang), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('N5: "Nagekeken" after a good read-back; one calm line '
        'when it did not read back', (t) async {
      await t.runAsync(() => at(day1, () => AutoBackup.turnOn(folder.toPick!)));
      await pump(t);
      expect(find.text(S.backupNagekeken(S.datumKort(day1.toLocal()))),
          findsOneWidget);
      await t.runAsync(() async {
        folder.readsAs = (_) => '';
        // impl3-15: the next day (a failed try the same day writes over
        // the day's file, and that one is then gone).
        await at(day1.add(const Duration(days: 1)),
            () => AutoBackup.run(force: true));
      });
      // Settings opened again.
      await t.pumpWidget(const SizedBox());
      await pump(t);
      expect(find.text(S.backupNietLeesbaar), findsOneWidget);
      // The last good backup is still named, checked.
      expect(find.text(S.backupNagekeken(S.datumKort(day1.toLocal()))),
          findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('iPhone: no switch, one line about the device backup',
        (t) async {
      await pump(t, platform: TargetPlatform.iOS);
      expect(find.byKey(const ValueKey('backup_switch')), findsNothing);
      expect(find.text(S.backupIphone), findsOneWidget);
    });

    testWidgets('flag off: nothing', (t) async {
      autoBackupEnabled = false;
      addTearDown(() => autoBackupEnabled = kAutoBackup);
      await pump(t);
      expect(find.byKey(const ValueKey('backup_switch')), findsNothing);
      expect(find.text(S.backupIphone), findsNothing);
    });
  });
}
