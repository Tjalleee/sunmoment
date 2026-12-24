// Group N (round 3): writes test/fixtures/upgrade/build_NN.json for a
// RELEASED build that came after build 64, from that build's OWN code.
// (The generator of builds 58–64 is not in the repo.)
//
// It takes the four homes of build_64.json (made by build 64 itself) and
// lets the released build start them as an update would: its own start
// steps (main.dart: fresh-install check, an unfinished move, the settings
// with their migrations, the one-time steps, the trial, the logs and the
// household), the typical year kept, and the settings saved once by that
// build. What it then has stored is the fixture: the storage a user of
// that build has today.
//
// Run it in a checkout of the RELEASED build's commit, never in the
// current code (the point is storage written by the old code):
//
//   git archive <commit> app | tar -x -C /some/dir
//   cp app/tool/upgrade_fixture_gen.dart /some/dir/app/tool/
//   cp app/test/fixtures/upgrade/build_64.json /some/dir/app/
//   cd /some/dir/app && flutter pub get
//   IN=build_64.json OUT=/tmp/build_NN.json BUILD=NN COMMIT=<commit> \
//     TZ=Europe/Amsterdam flutter test tool/upgrade_fixture_gen.dart
//
// Never edit the output by hand.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/typical_year_store.dart';
import 'package:sunmoment/sync/household.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('write the upgrade fixture of each home', () async {
    final env = Platform.environment;
    final input = env['IN'], output = env['OUT'];
    final build = int.tryParse(env['BUILD'] ?? '');
    if (input == null || output == null || build == null) {
      markTestSkipped('set IN, OUT, BUILD and COMMIT');
      return;
    }
    final f = jsonDecode(File(input).readAsStringSync()) as Map;
    // The day of build 64's own fixture, as the update's first start.
    final clockUtc = DateTime.parse(f['clockUtc'] as String).toUtc();
    final homes = <String, Object?>{};
    for (final e in (f['homes'] as Map).entries) {
      final h = e.value as Map;
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues(
          (h['legacy'] as Map).cast<String, Object>());
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      // ignore: invalid_use_of_visible_for_testing_member
      FlutterSecureStorage.setMockInitialValues(
          (h['secure'] as Map).cast<String, String>());
      final prefs = SharedPreferencesAsync();
      for (final kv in (h['async'] as Map).entries) {
        final k = kv.key as String, v = kv.value;
        if (v is String) {
          await prefs.setString(k, v);
        } else if (v is bool) {
          await prefs.setBool(k, v);
        } else if (v is int) {
          await prefs.setInt(k, v);
        } else if (v is double) {
          await prefs.setDouble(k, v);
        } else if (v is List) {
          await prefs.setStringList(k, v.cast<String>());
        }
      }
      await withClock(Clock.fixed(clockUtc), () async {
        // main.dart's steps before the first frame.
        await wipeSecretsOnFreshInstall();
        await finishPhoneMove();
        final s = (await Settings.load())!;
        await runAppMigrationsAtStart(s, unreadable: false);
        await loadTypicalYears();
        usePlaceZone(s.tzName);
        await Access.startTrialIfNeeded(settings: s);
        await Access.load(settings: s);
        await SunLog.load();
        await ShiftLog.load();
        await Household.load();
        // The typical year of the roof, kept for the next start.
        if (s.hasPanels) typicalYearKwh(s.toPvSystem(), s.lat, s.lon);
        await Future<void>.delayed(Duration.zero);
        // Settings left once in that build (they are saved by it).
        await s.save();
      });
      final legacy = await SharedPreferences.getInstance();
      homes[e.key as String] = {
        'legacy': {for (final k in legacy.getKeys()) k: legacy.get(k)},
        'async': await prefs.getAll(),
        'secure': await const FlutterSecureStorage().readAll(),
      };
    }
    File(output).writeAsStringSync(const JsonEncoder.withIndent(' ').convert({
      '_about': 'Storage written by build $build (commit ${env['COMMIT']}) '
          'own code: the four homes of build_64.json started once by it as '
          'an update (tool/upgrade_fixture_gen.dart, clock ${f['clockUtc']}). '
          'Never edit by hand.',
      'build': build,
      'commit': env['COMMIT'],
      'clockUtc': f['clockUtc'],
      'homes': homes,
    }));
  });
}
