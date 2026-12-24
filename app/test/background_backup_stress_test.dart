// Tester kBackgroundBackup (30 November 2026): the background backup's
// question-and-answer through the shared_preferences file tried to break
// (PrefsBackupFolder in data/auto_backup.dart). Android's side
// (FolderBackup.onRequest) is played by a fake; the Kotlin itself was
// only read (no Android SDK here), so the switch stays off.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/background_backup_stress_test.dart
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
import 'package:sunmoment/core/place_clock.dart' show debugPhoneZone;
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/settings.dart';

import 'auto_backup_test.dart' show FakeFolder, fakeFile;

/// Android's process, with a [reply] that may lie: it gets the question
/// and returns the raw answer text to store (null: no answer).
class _Android {
  final String? Function(Map<String, Object?> question) reply;
  final Duration delay;
  final asked = <String>[];
  Timer? _timer;
  String? _last;
  _Android(this.reply, {this.delay = Duration.zero});

  void start() {
    _timer = Timer.periodic(const Duration(milliseconds: 5), (_) async {
      final store = SharedPreferencesStorePlatform.instance;
      final raw = (await store.getAll())['flutter.$autoBackupRequestKey'];
      if (raw is! String || raw == _last) return;
      _last = raw;
      final q = (jsonDecode(raw) as Map).cast<String, Object?>();
      asked.add(q['method'] as String);
      final a = reply(q);
      if (a == null) return;
      await Future<void>.delayed(delay);
      await store.setValue('String', 'flutter.$autoBackupAnswerKey', a);
    });
  }

  void stop() => _timer?.cancel();
}

/// An honest answer from [folder], as FolderBackup.onRequest gives it.
Future<Object?> _honest(FakeFolder folder, Map<String, Object?> q) async {
  final f = q['folder'] as String? ?? '';
  final name = q['name'] as String? ?? '';
  return switch (q['method']) {
    'list' => await folder.list(f),
    'write' => (await folder.write(f, name, q['text'] as String)).name,
    'delete' => await folder.delete(f, name),
    'read' => await folder.read(f, name),
    _ => null,
  };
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
        wait: Duration(milliseconds: 400), poll: Duration(milliseconds: 5));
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

  test('still off: only a device run can switch it on', () {
    expect(kBackgroundBackup, isFalse);
  });

  test('an answer to an older question is never taken', () async {
    // Android first answers with a wrong id, then right.
    var n = 0;
    final pending = <Map<String, Object?>>[];
    final android = _Android((q) {
      pending.add(q);
      return jsonEncode({'id': 'old-${n++}', 'value': 'ok'});
    })
      ..start();
    addTearDown(android.stop);
    // The wrong id: the write counts as failed, nothing is written.
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.failed);
    expect(folder.files, isEmpty);
    expect((await AutoBackup.load()).lastFile, isNull);
  });

  test('garbage from Android: a failed step, never a throw', () async {
    final bads = ['not json', '[]', '{"id": 5}', '{}', 'null'];
    for (final (i, bad) in bads.indexed) {
      final android = _Android((q) => bad)..start();
      // A day apart: after a failed try the next waits (as on open).
      final r = await withClock(Clock.fixed(day1.add(Duration(days: i))),
          () => AutoBackup.runInBackground());
      android.stop();
      expect(r, AutoBackupRun.failed, reason: bad);
      expect(folder.files, isEmpty, reason: bad);
    }
  });

  test('a wrong value type for the right id: failed, nothing deleted',
      () async {
    folder.files['sunmoment-backup-2026-11-01.json'] = fakeFile('oud');
    final android = _Android((q) => jsonEncode({
          'id': q['id'],
          'value': switch (q['method']) {
            'write' => 42,
            'list' => 'not a list',
            _ => true,
          },
        }))
      ..start();
    addTearDown(android.stop);
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.failed);
    expect(folder.files.keys, ['sunmoment-backup-2026-11-01.json']);
  });

  test('an answer after the wait: failed now, the next run is clean',
      () async {
    final late = _Android(
        (q) => jsonEncode({'id': q['id'], 'value': 'ok'}),
        delay: const Duration(milliseconds: 800))
      ..start();
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.failed);
    // The late answer lands after the run gave up.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    late.stop();
    // The next day, an honest Android: the stale answer is not taken.
    final good = _HonestAndroid(folder)..start();
    addTearDown(good.stop);
    final next = await withClock(Clock.fixed(day1.add(const Duration(days: 1))),
        () => AutoBackup.runInBackground());
    expect(next, AutoBackupRun.written);
    expect(folder.files.keys, ['sunmoment-backup-2026-11-24.json']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getString(autoBackupRequestKey), isNull);
    expect(prefs.getString(autoBackupAnswerKey), isNull);
  });

  test('the night the clocks go back: one backup, named by its day',
      () async {
    final good = _HonestAndroid(folder)..start();
    addTearDown(good.stop);
    // Group U: a phone in Amsterdam, whatever the machine's TZ (in Los
    // Angeles both moments were still the 24th).
    debugPhoneZone = 'Europe/Amsterdam';
    addTearDown(() => debugPhoneZone = null);
    // 25 October 2026, Amsterdam: 02:59 CEST, then 02:00 CET again.
    final before = DateTime.utc(2026, 10, 25, 0, 30);
    final after = DateTime.utc(2026, 10, 25, 1, 30);
    expect(
        await withClock(
            Clock.fixed(before), () => AutoBackup.runInBackground()),
        AutoBackupRun.written);
    expect(
        await withClock(Clock.fixed(after), () => AutoBackup.runInBackground()),
        AutoBackupRun.notDue);
    expect(folder.files.keys, ['sunmoment-backup-2026-10-25.json']);
  });

  test('a large file (1.9 MB) goes through the store and reads back',
      () async {
    final good = _HonestAndroid(folder)..start();
    addTearDown(good.stop);
    final big = fakeFile('Utrecht ${'x' * (1900 * 1024)}');
    AutoBackup.buildFile = () async => big;
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    expect(r, AutoBackupRun.written);
    expect(folder.files.values.single, big);
  });

  // 17.14.1: one end for the whole run. Android takes 3 s per step, a
  // step may wait 20 s: the run still ends within its limit, and the new
  // backup is stored before the clean-up of old files.
  test('a slow Android (3 s per step): stored, and ended in time',
      () async {
    for (var d = 1; d <= 5; d++) {
      folder.files['sunmoment-backup-2026-11-0$d.json'] = fakeFile('oud $d');
    }
    AutoBackup.backgroundFolder = const PrefsBackupFolder(
        wait: Duration(seconds: 20), poll: Duration(milliseconds: 5));
    // An honest answer, 3 s after each question.
    String? last;
    final timer = Timer.periodic(const Duration(milliseconds: 5), (_) async {
      final store = SharedPreferencesStorePlatform.instance;
      final raw = (await store.getAll())['flutter.$autoBackupRequestKey'];
      if (raw is! String || raw == last) return;
      last = raw;
      final q = (jsonDecode(raw) as Map).cast<String, Object?>();
      await Future<void>.delayed(const Duration(seconds: 3));
      final value = await _honest(folder, q);
      await store.setValue('String', 'flutter.$autoBackupAnswerKey',
          jsonEncode({'id': q['id'], 'value': value}));
    });
    addTearDown(timer.cancel);
    final watch = Stopwatch()..start();
    final r = await withClock(
        Clock.fixed(day1), () => AutoBackup.runInBackground());
    watch.stop();
    expect(r, AutoBackupRun.written);
    expect(folder.files, contains('sunmoment-backup-2026-11-23.json'));
    expect((await AutoBackup.load()).lastFile,
        'sunmoment-backup-2026-11-23.json');
    expect(watch.elapsed, lessThan(AutoBackup.backgroundTaskLimit));
  }, timeout: const Timeout(Duration(seconds: 30)));
}

/// Honest, as FolderBackup.onRequest.
class _HonestAndroid {
  final FakeFolder folder;
  Timer? _timer;
  String? _last;
  _HonestAndroid(this.folder);

  void start() {
    _timer = Timer.periodic(const Duration(milliseconds: 5), (_) async {
      final store = SharedPreferencesStorePlatform.instance;
      final raw = (await store.getAll())['flutter.$autoBackupRequestKey'];
      if (raw is! String || raw == _last) return;
      _last = raw;
      final q = (jsonDecode(raw) as Map).cast<String, Object?>();
      final value = await _honest(folder, q);
      await store.setValue('String', 'flutter.$autoBackupAnswerKey',
          jsonEncode({'id': q['id'], 'value': value}));
    });
  }

  void stop() => _timer?.cancel();
}
