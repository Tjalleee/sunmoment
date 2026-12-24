// Review 6, §21.3 (A-72, r6-f): build 57 is the first build people keep.
// test/fixtures/opslag_build57.json holds the storage of four kinds of
// homes, written by build 57's own code (commit f8fe0ad) at a fixed clock.
// Every later version must start with it: settings, logs, trial and
// messages readable, nothing set aside as damaged (`*_corrupt_backup`).
//
// The fixture is never edited. A new format gets a NEW fixture next to
// this one (opslag_build<nr>.json) and its own group here.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';

const _file = 'test/fixtures/opslag_build57.json';
final _now = DateTime.utc(2026, 11, 12, 10, 30);

Map<String, dynamic> _fixture() =>
    jsonDecode(File(_file).readAsStringSync()) as Map<String, dynamic>;

/// Puts one home's storage on the "phone", as build 57 left it.
Future<void> _install(String home) async {
  final h = (_fixture()['homes'] as Map)[home] as Map;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      (h['legacy'] as Map).cast<String, Object>());
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = SharedPreferencesAsync();
  for (final e in (h['async'] as Map).entries) {
    final k = e.key as String;
    final v = e.value;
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
    } else {
      fail('unknown value for $k');
    }
  }
}

/// Reads everything a start of the app reads, and returns the keys of
/// both stores afterwards.
Future<Set<String>> _readAll() async {
  await Settings.load();
  await Access.load();
  await SunLog.load();
  await YieldLog.load();
  await ShiftLog.load();
  await MorningWhyLog.load();
  await NudgeLog.has(DateTime(2026, 11, 11));
  await DaySkips.load(DateTime(2026, 11, 12));
  await Household.load();
  final legacy = await SharedPreferences.getInstance();
  return {...legacy.getKeys(), ...(await SharedPreferencesAsync().getKeys())};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the fixture is as build 57 wrote it (never edited)', () async {
    final hash = await Sha256().hash(File(_file).readAsBytesSync());
    expect(
        [for (final b in hash.bytes) b.toRadixString(16).padLeft(2, '0')]
            .join(),
        '9c9afccda5b877f84ce52c79f524ec7fbb9b92897a7fed26b788de60c858d92b',
        reason: 'Do not change opslag_build57.json: add a new fixture.');
    expect(_fixture()['build'], 57);
    expect((_fixture()['homes'] as Map).keys, [
      'nl_panelen',
      'nl_zonder_panelen_gratis',
      'dk_uurprijzen_batterij_auto',
      'de_balkon_gekocht',
    ]);
  });

  for (final home in [
    'nl_panelen',
    'nl_zonder_panelen_gratis',
    'dk_uurprijzen_batterij_auto',
    'de_balkon_gekocht',
  ]) {
    test('$home: everything is read, nothing is set aside as damaged',
        () async {
      await _install(home);
      final before =
          ((_fixture()['homes'] as Map)[home] as Map)['async'] as Map;
      await withClock(Clock.fixed(_now), () async {
        final keys = await _readAll();
        expect(keys.where((k) => k.contains('corrupt')), isEmpty);
        expect(await Settings.load(), isNotNull);
        expect(await Settings.resetField(), isNull,
            reason: 'no setting was put back to its default');
        // Saving again keeps every setting build 57 stored (new fields
        // may be added; none may get lost or change).
        final s = (await Settings.load())!;
        final old = jsonDecode(((_fixture()['homes'] as Map)[home]
            as Map)['legacy']['settings_v1'] as String) as Map;
        final again = s.toJson();
        for (final e in old.entries) {
          // c5pkg2 (concurrentie p2-A): migration step 2 opens the
          // big-users question once when no car or boiler is set; every
          // question that was open stays open.
          if (e.key == 'openAsks') {
            expect((again[e.key] as List).toSet().difference(
                    (e.value as List).toSet()),
                anyOf(isEmpty, {Settings.askBigUsers}),
                reason: 'setting ${e.key}');
            expect(again[e.key], containsAll(e.value as List));
            continue;
          }
          expect(jsonEncode(again[e.key]), jsonEncode(e.value),
              reason: 'setting ${e.key}');
        }
        // The logs keep their content when read and stored again.
        await (await SunLog.load()).save();
        await (await YieldLog.load()).save();
        final after = await SharedPreferencesAsync().getAll();
        for (final k in ['yield_log_v1', 'morning_why_v1', 'nudge_days_v1']) {
          if (before[k] == null) continue;
          expect(jsonEncode(after[k]), jsonEncode(before[k]), reason: k);
        }
        // The mail "Help SunMoment verbeteren" can be made from it.
        expect(helpImproveText(await collectHelpImprove()),
            contains('days with a message (last 14 days): 2'));
      });
    });
  }

  test('nl_panelen: the values themselves', () async {
    await _install('nl_panelen');
    await withClock(Clock.fixed(_now), () async {
      final s = (await Settings.load())!;
      expect(s.placeName, 'Utrecht');
      expect(s.panels, 12);
      expect(s.wpPerPanel, 400);
      expect(s.hasPanels, isTrue);
      expect(s.contract?.kind, ContractKind.single);
      final a = await Access.load();
      expect(a.trialStartUtc, DateTime.utc(2026, 11, 3, 10, 30));
      expect(a.usableDays, hasLength(6));
      expect(a.purchased, isFalse);
      expect(a.inTrial(_now), isTrue);
      final log = await SunLog.load();
      expect(log.own, hasLength(6));
      expect(log.own, contains('2026-11-11|vaatwasser'));
      final y = await YieldLog.load();
      expect(y.expected['2026-11-11'], 4.0);
      expect(y.actual['2026-11-07'], 7.5);
      expect(await NudgeLog.has(DateTime(2026, 11, 11)), isTrue);
      expect(await NudgeLog.has(DateTime(2026, 11, 10)), isFalse);
      expect(
          await NudgeLog.firstPlannedAt(DateTime(2026, 11, 12)),
          DateTime(2026, 11, 12, 7, 30));
      final why = await MorningWhyLog.load();
      expect(why['2026-11-11']?.why, MorningWhy.planned);
      expect(why['2026-11-12']?.why, MorningWhy.noGoodMoment);
      expect((await DaySkips.load(DateTime(2026, 11, 12)))['wasdroger'],
          SkipKind.notToday);
      expect(await SharedPreferencesAsync().getStringList('hints_v1'),
          ['nacht', 'balkon@2026-11-10']);
    });
  });

  test('nl_zonder_panelen_gratis: free home, cheap runs and a tip', () async {
    await _install('nl_zonder_panelen_gratis');
    await withClock(Clock.fixed(_now), () async {
      final s = (await Settings.load())!;
      expect(s.hasPanels, isFalse);
      expect(s.eveningNotification, isTrue);
      expect(s.customAppliances.single.name, 'Pomp');
      expect(s.customAppliances.single.watt, 600);
      expect(s.ownTariff?.price, 0.31);
      final a = await Access.load();
      expect(a.trialStartUtc, isNull, reason: 'no trial started');
      final shifts = await ShiftLog.load();
      expect(shifts.entries, hasLength(2));
      final run = shifts.entries.firstWhere((e) => e.isRun);
      expect(run.id, 'wasmachine');
      expect(run.money, 0.08);
      expect(run.startUtc, DateTime.utc(2026, 11, 10, 23));
      expect(shifts.entries.where((e) => !e.isRun).single.id, 'tip:koelkast');
    });
  });

  test('dk_uurprijzen_batterij_auto: battery, car, week, the household',
      () async {
    await _install('dk_uurprijzen_batterij_auto');
    await withClock(Clock.fixed(_now), () async {
      final s = (await Settings.load())!;
      expect(s.language, AppLanguage.da);
      expect(s.country, Country.dk);
      expect(s.dynamicContract, isTrue);
      expect(s.battery, BatteryKind.home);
      expect(s.homeBatteryKwh, 10);
      expect(s.homeBatteryLevelPct, 60);
      expect(s.evPhases, 3);
      expect(s.evKwh, 60);
      expect(s.toJson()['weekHome'], [1, 1, 0, 0, 1, 2, 2]);
      final h = await Household.load();
      expect(h, isNotNull);
      expect(h!.id, 'a041d6a2cc14b77cccf03e6f22ee46f9');
      expect(h.deviceId, '6f595599fde525078cb717d6fe489bc8');
      expect(await Household.keyLost(), isFalse);
      expect(await Household.installTag(), matches(RegExp(r'^[0-9a-f]{8}$')));
    });
  });

  test('de_balkon_gekocht: bought stays bought, open questions stay open',
      () async {
    await _install('de_balkon_gekocht');
    await withClock(Clock.fixed(_now), () async {
      final s = (await Settings.load())!;
      expect(s.plugInSolar, isTrue);
      expect(s.plugInWatts, 800);
      expect(s.morningNotification, isFalse);
      expect(s.timersConfirmed, isFalse);
      // c5pkg2: plus the big-users question (migration step 2; no car
      // or boiler set).
      expect(s.openAsks,
          {Settings.askAppliances, Settings.askHome, Settings.askBigUsers});
      final a = await Access.load();
      expect(a.purchased, isTrue);
      expect(trialState(a, _now), 'bought');
      expect((await SunLog.load()).own, hasLength(3));
    });
  });
}
