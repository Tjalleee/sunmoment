// E9 (internal notes, "nooit
// geschiedenis kwijt bij een update"): a fixed test that an update never
// loses the user's history.
//
//  * Every backup file in test/fixtures/move/ (written by the code of a
//    released build, tool/move_fixture_gen.dart; never edited by hand)
//    is read by the current code onto an empty phone: every setting, the
//    logbook (runs and their taps), the cheap-hour log and its totals
//    come back, also across a settings schema bump (build 64 wrote
//    schema 1).
//  * What the current code stores after that, written to a new backup
//    file and read in again, is the same (a backup of today survives
//    the next update too).
//  * A tripwire: raising [Settings.kSettingsSchema] fails this test until
//    a backup file of the last released build is added (internal notes,
//    "Vóór elke versie"). The stored data of older builds are covered by
//    test/upgrade_builds_test.dart.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/history_survives_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';

/// The newest settings schema a backup file in test/fixtures/move/ was
/// checked against. Raise it only together with a new fixture.
const _schemaCovered = 2;

List<File> _fixtures() => (Directory('test/fixtures/move')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList())
  ..sort((a, b) => a.path.compareTo(b.path));

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

/// Reads [file] (a move file's JSON) onto this phone as "Bestand openen"
/// does, then starts the app's migrations as main() does.
Future<void> _restore(Map file) async {
  final data = readPhoneMoveFile(jsonEncode(file));
  await applyPhoneMove(data);
  await runAppMigrations(await Settings.load());
}

/// The logbook of the file: runs and their taps.
void _expectSunLog(Map file, SunLog log, String home) {
  final sun = file['sunLog'] as Map?;
  final own = ((sun?['own'] as List?) ?? const []).cast<String>();
  expect(log.own.toSet(), own.toSet(), reason: '$home: logbook runs');
  final taps = (sun?['taps'] as Map?) ?? const {};
  for (final e in taps.entries) {
    expect(jsonEncode(log.ownPart()['taps']?[e.key]), jsonEncode(e.value),
        reason: '$home: tap of ${e.key}');
  }
}

void _expectShiftLog(Map file, ShiftLog log, String home) {
  final shift = file['shiftLog'] as Map?;
  final entries = (shift?['e'] as List?) ?? const [];
  expect(log.entries, hasLength(entries.length),
      reason: '$home: cheap-hour log');
  for (final (i, e) in entries.indexed) {
    final m = e as Map;
    expect(log.entries[i].day, m['d'], reason: '$home: entry $i day');
    expect(log.entries[i].id, m['id'], reason: '$home: entry $i');
    expect(log.entries[i].kwh, m['kwh'], reason: '$home: entry $i kWh');
    expect(log.entries[i].money, m['m'], reason: '$home: entry $i money');
  }
  if (shift?['ln'] case final int n) {
    expect(log.lifeCount, n, reason: '$home: runs since the start');
  }
  if (shift?['lk'] case final num kwh) {
    expect(log.lifeKwh, closeTo(kwh, 1e-9), reason: '$home: kWh since start');
  }
}

/// Every setting of the file, as the current code reads it back. The
/// schema number and the questions a migration step opens are the
/// intended changes (as test/upgrade_builds_test.dart).
void _expectSettings(Map file, Settings s, String home) {
  final old = file['settings'] as Map;
  final now = s.toJson();
  for (final e in old.entries) {
    if (e.key == 'schema') {
      expect(now['schema'], Settings.kSettingsSchema, reason: home);
      continue;
    }
    if (e.key == 'openAsks') {
      final was = (e.value as List).cast<String>().toSet();
      final is_ = (now['openAsks'] as List).cast<String>().toSet();
      expect(was.difference(is_), isEmpty,
          reason: '$home: no open question lost');
      continue;
    }
    expect(jsonEncode(now[e.key]), jsonEncode(e.value),
        reason: '$home: setting ${e.key}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('there is at least one backup file of a released build', () {
    expect(_fixtures(), isNotEmpty);
  });

  test('a newer settings schema needs a backup file of the last build', () {
    expect(Settings.kSettingsSchema, lessThanOrEqualTo(_schemaCovered),
        reason: 'kSettingsSchema was raised: add test/fixtures/move/'
            'build_NN.json of the last released build '
            '(tool/move_fixture_gen.dart) and raise _schemaCovered');
  });

  for (final f in _fixtures()) {
    final fixture = jsonDecode(f.readAsStringSync()) as Map;
    final build = fixture['build'];
    // The first start after the update: the day after the file.
    final made = DateTime.parse(fixture['clockUtc'] as String).toUtc();
    final now = made.add(const Duration(days: 1));
    final homes = (fixture['homes'] as Map).cast<String, Map>();

    group('backup file of build $build', () {
      for (final MapEntry(key: home, value: file) in homes.entries) {
        test('$home: everything comes back on the current code', () async {
          _emptyPhone();
          await withClock(Clock.fixed(now), () async {
            await _restore(file);
            final s = await Settings.load();
            expect(s, isNotNull, reason: '$home: settings read');
            _expectSettings(file, s!, home);
            _expectSunLog(file, await SunLog.load(), home);
            _expectShiftLog(file, await ShiftLog.load(), home);
          });
        });

        test('$home: a backup made now survives being read in again',
            () async {
          _emptyPhone();
          await withClock(Clock.fixed(now), () async {
            await _restore(file);
            final again =
                jsonDecode(await buildPhoneMoveFile(note: 'test')) as Map;
            _emptyPhone();
            await _restore(again);
            final s = await Settings.load();
            _expectSettings(file, s!, home);
            _expectSunLog(file, await SunLog.load(), home);
            _expectShiftLog(file, await ShiftLog.load(), home);
            // And the second file is the first one, apart from its time.
            final third =
                jsonDecode(await buildPhoneMoveFile(note: 'test')) as Map;
            again.remove('createdUtc');
            third.remove('createdUtc');
            expect(jsonEncode(third), jsonEncode(again),
                reason: '$home: read and written again, nothing changes');
          });
        });
      }
    });
  }
}
