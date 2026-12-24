// Cycle 3, group X (angles 231–240: data honesty over time),
// 17 November 2026: internal notes.
//
// 231 what the answers to "Klopte gisteren?" taught fades once nobody
//     answers any more; the entered day yields already forget by
//     themselves.
// 232 every part of the forecast correction stays within its bounds, also
//     from a stored value changed by hand.
// 233 what a linked meter measured is its own line: never in the estimate,
//     the money or the earn-back; a day holds what a day can hold.
// 234 the month card about December, seen in January, counts December's
//     kWh at December's worth. A new tariff moves the sun money (said in
//     "Zo rekenen we"), never the cheap-hours money.
// 235 a run taken away leaves every total as it was before the run, also
//     after the appliance's kWh changed (group N's open point); the week,
//     the month and "Wat telde mee" keep the kWh a run counted.
// 236 the files hold what the screens show: the kWh of "Wat telde mee" in
//     the CSV, the measured log in the move file.
// 237 the same moment, the same number: Today, the overview, the CSV.
// 238 10 kWh is written "10", also when it is 9,96.
// 239 every moment in a file is ISO 8601 with its zone.
// 240 the logs of builds 58–64 and the older formats read without loss,
//     and stay so after the first write of this version.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_x_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/measured_log.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart' show houseKeys;
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/counted_list.dart';
import 'package:sunmoment/ui/savings_screen.dart'
    show SavingsScreen, kwhText, moneyText;
import 'package:sunmoment/ui/today/extras.dart'
    show monthMoneyLine, zonweekMoneyLine;
import 'package:sunmoment/ui/why_text.dart' show sunSavingWhy;

Settings _roof({int panels = 10}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    panels: panels);

/// [body] with "now" pinned at noon of [day] in Utrecht.
T _on<T>(DateTime day, T Function() body) {
  usePlaceZone('Europe/Amsterdam');
  final at = placeToUtc(DateTime(day.year, day.month, day.day, 12));
  return withClock(Clock.fixed(at), body);
}

void _emptyStores() {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Map<String, dynamic> _fixture(int b) =>
    jsonDecode(File('test/fixtures/upgrade/build_$b.json').readAsStringSync())
        as Map<String, dynamic>;

/// The storage of [home] as build [b] left it (test/upgrade_builds_test.dart).
Future<void> _install(int b, String home) async {
  final h = (_fixture(b)['homes'] as Map)[home] as Map;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      (h['legacy'] as Map).cast<String, Object>());
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = SharedPreferencesAsync();
  for (final e in (h['async'] as Map).entries) {
    final k = e.key as String, v = e.value;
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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    _emptyStores();
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    answerFadeEnabled = kAnswerFade;
    measuredSavingsEnabled = kMeasuredSavings;
  });

  group('231 learning from "Klopte gisteren?"', () {
    test('the switch is on at the launch', () {
      expect(kAnswerFade, isTrue);
    });

    test('answers count in full for 60 days, then fade back towards 1', () {
      // Three times "Te zonnig voorspeld" in a grey November.
      final s = _roof()
        ..calibration = 0.95 * 0.95 * 0.95
        ..calibrationAnsweredDay = '2026-11-20';
      double at(DateTime d) => s.computedCalibration(today: d);
      expect(at(DateTime(2026, 11, 20)), closeTo(0.857, 0.001));
      expect(at(DateTime(2027, 1, 19)), closeTo(0.857, 0.001),
          reason: '60 days: still in full');
      // 30 days later half of it is left, another 30 a quarter.
      expect(at(DateTime(2027, 2, 18)), closeTo(1 - 0.1426 / 2, 0.001));
      expect(at(DateTime(2027, 3, 20)), closeTo(1 - 0.1426 / 4, 0.001));
      // By midsummer the forecast is its own again (it stayed 14 % low).
      expect(at(DateTime(2027, 6, 21)), closeTo(1.0, 0.005));
      // It only ever moves towards 1, never past it.
      var last = at(DateTime(2026, 11, 20));
      for (var d = 0; d < 800; d += 7) {
        final v = at(DateTime(2026, 11, 20 + d));
        expect(v, greaterThanOrEqualTo(last - 1e-12));
        expect(v, lessThanOrEqualTo(1.0));
        last = v;
      }
    });

    test('"Te somber" fades the same way, from above', () {
      final s = _roof()
        ..calibration = 1.2
        ..calibrationAnsweredDay = '2026-06-01';
      expect(s.computedCalibration(today: DateTime(2026, 7, 1)), 1.2);
      expect(s.computedCalibration(today: DateTime(2026, 8, 30)),
          closeTo(1.1, 0.001));
      expect(s.computedCalibration(today: DateTime(2027, 6, 1)),
          closeTo(1.0, 0.002));
    });

    test('a new answer starts from what still counted, and counts in full',
        () {
      final s = _roof()
        ..calibration = 0.8
        ..calibrationAnsweredDay = '2026-11-20';
      final day = DateTime(2027, 2, 18); // 90 days later: 0.9 left
      final left = s.answerCalibration(today: day);
      expect(left, closeTo(0.9, 0.001));
      // As the card does it ("Klopte": factor 1.0).
      s
        ..calibration = (left * 1.0).clamp(0.6, 1.2)
        ..calibrationAnsweredDay = isoDay(day);
      expect(s.computedCalibration(today: day), closeTo(0.9, 0.001));
      expect(
          s.computedCalibration(today: DateTime(2027, 3, 30)),
          closeTo(0.9, 0.001),
          reason: 'a fresh answer counts in full for 60 days again');
    });

    test('no day of the last answer known, or the clock set back: as it is',
        () {
      final s = _roof()..calibration = 0.8;
      expect(s.computedCalibration(today: DateTime(2030, 1, 1)), 0.8);
      // After the merge (Klopte gisteren, batch 14): an answer day in
      // the future does not keep the answer.
      s.calibrationAnsweredDay = '2027-05-01';
      expect(s.computedCalibration(today: DateTime(2026, 1, 1)), 1.0);
      s.calibrationAnsweredDay = 'x';
      expect(s.computedCalibration(today: DateTime(2030, 1, 1)), 0.8);
    });

    test('with the switch off the answers stay for ever (as before)', () {
      answerFadeEnabled = false;
      final s = _roof()
        ..calibration = 0.8
        ..calibrationAnsweredDay = '2026-11-20';
      expect(s.computedCalibration(today: DateTime(2029, 1, 1)), 0.8);
    });

    test('the fade is not stored: the settings read back the same', () {
      final s = _roof()
        ..calibration = 0.8
        ..calibrationAnsweredDay = '2026-11-20';
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.calibration, 0.8);
      expect(back.calibrationAnsweredDay, '2026-11-20');
    });

    test('entered day yields forget by themselves (guard)', () {
      final s = _roof();
      final fp = s.baselineFingerprint;
      final log = YieldLog(baselineK: 1.0, baselineFor: fp);
      // Five days in May that gave 25 % less than expected.
      for (var d = 1; d <= 5; d++) {
        final k = '2027-05-0$d';
        log.expected[k] = 20;
        log.actual[k] = 15;
      }
      expect(updateYieldFactor(s, log, DateTime(2027, 5, 6)), isTrue);
      expect(s.activeYieldFactor, lessThan(0.9));
      // Nothing entered since: after the window it no longer counts.
      expect(updateYieldFactor(s, log, DateTime(2027, 7, 20)), isTrue);
      expect(s.activeYieldFactor, isNull);
      expect(s.computedCalibration(today: DateTime(2027, 7, 20)), 1.0);
    });
  });

  group('232 bounds of the forecast correction', () {
    test('a stored answer factor outside 0.6–1.2 is read inside it', () {
      for (final (raw, want) in [(5.0, 1.2), (-3.0, 0.6), (0.0, 0.6)]) {
        final j = _roof().toJson()..['calibration'] = raw;
        final s = Settings.fromJson(
            jsonDecode(jsonEncode(j)) as Map<String, dynamic>);
        expect(s.calibration, want, reason: '$raw');
      }
    });

    test('every combination stays within 0.6–1.2', () {
      final base = _roof();
      final typical = base.expectedYearlyKwh();
      for (final yearly in [null, typical * 0.2, typical, typical * 5]) {
        for (final answers in [0.6, 1.0, 1.2]) {
          for (final learned in [null, 0.7, 1.0, 1.3]) {
            final s = _roof()
              ..yearlyKwh = yearly
              ..calibration = answers;
            if (learned != null) {
              s
                ..yieldFactor = learned
                ..yieldFactorFor = s.baselineFingerprint;
            }
            final c = s.computedCalibration(today: DateTime(2027, 6, 1));
            expect(c, inInclusiveRange(0.6, 1.2),
                reason: '$yearly $answers $learned');
            expect(s.yearlyFactor(), inInclusiveRange(0.6, 1.2));
          }
        }
      }
    });

    test('a learned factor from a file is read within 0.7–1.3', () {
      final j = _roof().toJson()..['yieldFactor'] = 9;
      expect(
          Settings.fromJson(jsonDecode(jsonEncode(j)) as Map<String, dynamic>)
              .yieldFactor,
          1.3);
    });
  });

  group('233 measured and estimated never add up', () {
    test('a day holds at most what a day can give', () async {
      await SharedPreferencesAsync().setString(
          'measured_sun_v1',
          jsonEncode({
            '2027-06-01': 3.2,
            '2027-06-02': 1e9,
            '2027-06-03': -1,
            'gisteren': 2,
          }));
      final log = await MeasuredLog.load();
      expect(log.kwh, {'2027-06-01': 3.2});
      expect(log.since().kwh, 3.2);
    });

    test('adding never passes the day\'s most, and what is no day is not kept',
        () async {
      await MeasuredLog.add('2027-06-01', 150);
      await MeasuredLog.add('2027-06-01', 150);
      await MeasuredLog.add('morgen', 1);
      final log = await MeasuredLog.load();
      expect(log.kwh, {'2027-06-01': MeasuredLog.maxDayKwh});
    });

    test('the measured kWh are in no estimate, money or earn-back', () async {
      measuredSavingsEnabled = true;
      final s = _roof()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR');
      final day = DateTime(2027, 6, 1);
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      await (await SunLog.load())
          .logDone(day, 'wasmachine', kwhOf: kwhOf, savedKwh: 0.6);
      final sun = await SunLog.load();
      final shift = await ShiftLog.load();
      double? money() => _on(DateTime(2027, 6, 2),
          () => savedSinceStart(settings: s, sun: sun, shift: shift));
      final before = money();
      final line = _on(
          DateTime(2027, 6, 2), () => zonweekMoneyLine(s, sun, placeNow()));
      await MeasuredLog.add('2027-06-01', 3.2);
      expect(money(), before);
      expect(
          _on(DateTime(2027, 6, 2),
              () => zonweekMoneyLine(s, sun, placeNow())),
          line);
      final m = _on(
          DateTime(2027, 6, 2),
          () => measuredBetween(
              settings: s,
              sun: sun,
              shift: shift,
              fromDay: '2027-05-01',
              toDay: '2027-06-30'));
      expect(m.sunSavedKwh, closeTo(0.6, 1e-9));
      expect((await SunLog.load()).lifetimeSaved, closeTo(0.6, 1e-9));
    });

    test('the measured log belongs to its house', () {
      expect(houseKeys.map((k) => k.key), contains('measured_sun_v1'));
    });
  });

  group('234 money history', () {
    test('December on the month card in January: at December\'s worth', () {
      final s = _roof();
      const december = SunMonth(
          year: 2026,
          month: 12,
          runs: 20,
          days: 12,
          kwh: 20,
          perAppliance: {'wasmachine': 20},
          together: false,
          saved: 15);
      // In December the house netted (no feed-in costs entered): a run
      // on the sun saved nothing on the bill, and the card said nothing.
      final then = DateTime(2026, 12, 20);
      expect(
          _on(then, () => worthNow(s.savings, december.saved, then)), isNull);
      // 3 January 2027: netting has ended, a kWh of NOW is worth the gap.
      final jan = DateTime(2027, 1, 3);
      _on(jan, () {
        expect(worthNow(s.savings, 15, jan), greaterThan(1),
            reason: 'the test needs a gap in 2027');
        expect(monthMoneyLine(december, s.savings, s, jan), isNull,
            reason: 'December\'s kWh saved nothing in December');
        // As "Sinds je begon" counts the same kWh.
        expect(
            sunMoneyByYear(s, {2026: 15}, jan, 'EUR', lenient: true), 0);
      });
    });

    test('with feed-in costs December counts those, not the gap of 2027', () {
      final s = _roof()
        ..ownTariff = const OwnTariff(
            price: 0.30, export: 0.05, exportCost: 0.10, currency: 'EUR');
      const december = SunMonth(
          year: 2026,
          month: 12,
          runs: 20,
          days: 12,
          kwh: 20,
          perAppliance: {'wasmachine': 20},
          together: false,
          saved: 20);
      final jan = DateTime(2027, 1, 3);
      _on(jan, () {
        // 20 kWh × € 0,10 = € 2,00 (not × € 0,35 = € 7,00).
        final line = monthMoneyLine(december, s.savings, s, jan);
        expect(line, contains(moneyText('EUR', 2.0)));
        expect(line, isNot(contains(moneyText('EUR', 7.0)!)));
        // "Zo rekenen we" shows the same sum.
        final why = sunSavingWhy(
            settings: s,
            savedKwh: december.saved,
            logged: true,
            byYear: {2026: december.saved});
        expect(why.lines.map((l) => l.text).join('\n'),
            contains(moneyText('EUR', 2.0)));
      });
    });

    test('a month of the same year counts as before', () {
      final s = _roof()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR');
      const may = SunMonth(
          year: 2027,
          month: 5,
          runs: 20,
          days: 12,
          kwh: 20,
          perAppliance: {'wasmachine': 20},
          together: false,
          saved: 20);
      final june = DateTime(2027, 6, 2);
      _on(june, () {
        expect(monthMoneyLine(may, s.savings, s, june),
            contains(moneyText('EUR', 5.0)));
      });
    });

    test(
        'a new tariff: the sun money follows it (and says so), the '
        'cheap-hours money stays as counted', () async {
      final s = _roof()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.10, currency: 'EUR');
      final day = DateTime(2027, 6, 1);
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final sun = await SunLog.load();
      for (var d = 1; d <= 10; d++) {
        await sun.logDone(DateTime(2027, 6, d), 'wasmachine',
            kwhOf: kwhOf, savedKwh: 1.0);
      }
      final shift = await ShiftLog.load();
      await _on(
          day,
          () => shift.add(const ShiftEntry('2027-06-01', 'droger', 2.0,
              money: 0.40, currency: 'EUR')));
      final today = DateTime(2027, 6, 11);
      double? total() => _on(today,
          () => savedSinceStart(settings: s, sun: sun, shift: shift));
      // 10 kWh × € 0,20 + € 0,40.
      expect(total(), closeTo(2.40, 1e-9));
      s.ownTariff =
          const OwnTariff(price: 0.40, export: 0.10, currency: 'EUR');
      // 10 kWh × € 0,30 + € 0,40: the cheap run keeps its € 0,40.
      expect(total(), closeTo(3.40, 1e-9));
      expect(shift.life('EUR').money, closeTo(0.40, 1e-9));
      // And "Zo rekenen we" says the earlier runs count at the price of now.
      final why = _on(today,
          () => sunSavingWhy(settings: s, savedKwh: 10, logged: true));
      expect(why.lines.map((l) => l.text), contains(S.somPrijsVanNu));
    });
  });

  group('235 a run taken away leaves every total as it was', () {
    test('after a change of the kWh per run (group N\'s open point)',
        () async {
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final day = DateTime(2027, 6, 1);
      final log = await SunLog.load();
      await log.logDone(day, 'vaatwasser', kwhOf: kwhOf, savedKwh: 0.5);
      final before = (await SunLog.load()).lifetimeKwhOr(kwhOf);
      await log.logDone(day, 'wasmachine', kwhOf: kwhOf, savedKwh: 0.8);
      // A new, thriftier machine three days later.
      s.washerRunKwh = 0.5;
      await log.unlogDone(day, 'wasmachine', kwhOf: kwhOf);
      final after = await SunLog.load();
      expect(after.lifetimeKwh, closeTo(before, 1e-9),
          reason: 'the run brought 1.0 kWh and takes 1.0 kWh away');
      expect(after.lifetimeSaved, closeTo(0.5, 1e-9));
      expect(after.savedByYear[2027], closeTo(0.5, 1e-9));
      expect(after.lifetimeRuns, 1);
      expect(after.used.keys, ['2027-06-01|vaatwasser']);
    });

    test('the other way round: a larger kWh never takes more than it brought',
        () async {
      final s = _roof()..washerRunKwh = 0.5;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 1), 'vaatwasser',
          kwhOf: kwhOf, savedKwh: 0.5);
      final dish = (await SunLog.load()).lifetimeKwh!;
      await log.logDone(DateTime(2027, 6, 2), 'wasmachine',
          kwhOf: kwhOf, savedKwh: 0.3);
      s.washerRunKwh = 2.0;
      await log.unlogDone(DateTime(2027, 6, 2), 'wasmachine', kwhOf: kwhOf);
      expect((await SunLog.load()).lifetimeKwh, closeTo(dish, 1e-9),
          reason: 'it took 2.0 away: the dishwasher\'s kWh were gone too');
    });

    test('also when the roof changed what a run counts (a home battery)',
        () async {
      // One plug-in panel: the panels cannot give a whole run, so a run
      // counts part of its kWh; with a home battery it counts whole.
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          panels: 2,
          plugInSolar: true);
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final part = kwhOf('wasmachine');
      expect(part, lessThan(s.planContext().runKwh('wasmachine')),
          reason: 'the test needs a roof that cannot give a whole run');
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 1), 'wasmachine', kwhOf: kwhOf);
      expect((await SunLog.load()).lifetimeKwh, closeTo(part, 1e-9));
      // More panels on the roof: a run now counts whole.
      s
        ..plugInSolar = false
        ..panels = 12;
      expect(kwhOf('wasmachine'), greaterThan(part));
      await log.unlogDone(DateTime(2027, 6, 1), 'wasmachine', kwhOf: kwhOf);
      final after = await SunLog.load();
      expect(after.lifetimeKwh, closeTo(0, 1e-9));
      expect(after.lifetimeSaved ?? 0, closeTo(0, 1e-9));
      expect(after.savedByYear, isEmpty);
    });

    test('"Weghalen" and "Ongedaan maken": back exactly as it was', () async {
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final today = DateTime(2027, 6, 3);
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 1), 'wasmachine',
          kwhOf: kwhOf,
          savedKwh: 0.8,
          shownStartUtc: DateTime.utc(2027, 6, 1, 11),
          tapUtc: DateTime.utc(2027, 6, 1, 6));
      final stored = await SharedPreferencesAsync().getString('sun_log_v2');
      s.washerRunKwh = 0.5;
      final item = countedSunRuns(log, today, kwhOf).single;
      expect(item.kwh, 1.0,
          reason: 'the list shows what the run counted, not the kWh of now');
      await item.remove();
      expect((await SunLog.load()).lifetimeKwh, closeTo(0, 1e-9));
      await item.restore();
      expect(await SharedPreferencesAsync().getString('sun_log_v2'), stored);
    });

    test('the week and the month keep the kWh the runs counted', () async {
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      // Monday to Thursday of one week in June 2027.
      for (var d = 7; d <= 10; d++) {
        await log.logDone(DateTime(2027, 6, d), 'wasmachine',
            kwhOf: kwhOf, savedKwh: 0.6);
      }
      s.washerRunKwh = 0.5;
      final ctx = s.planContext();
      double? usedOf(String e) => log.used[e];
      final today = DateTime(2027, 6, 11);
      final week =
          SunWeek.of(log.entries, today, null, ctx, log.foreignKwh, usedOf);
      final month = monthTally(log.entries, log.own, 2027, 6, kwhOf,
          usedOf: usedOf, savedOf: (e) => log.savedOf(e, kwhOf));
      // As "Sinds je begon": the same four runs, the same 4 kWh.
      expect(week.kwh, closeTo(4.0, 1e-9));
      expect(month.kwh, closeTo(4.0, 1e-9));
      expect(log.lifetimeKwhOr(kwhOf), closeTo(4.0, 1e-9));
      // The saving is never more than the kWh on the line above it (it
      // was "2,0 kWh gebruikt" with € for 2,4 kWh under it).
      expect(month.saved, lessThanOrEqualTo(month.kwh));
      // A new run counts with the new machine.
      await log.logDone(today, 'wasmachine', kwhOf: kwhOf, savedKwh: 0.3);
      expect(
          SunWeek.of(log.entries, today, null, ctx, log.foreignKwh,
                  (e) => log.used[e])
              .kwh,
          closeTo(4.5, 1e-9));
    });

    testWidgets('the overview: week, month and "Sinds je begon" agree',
        (t) async {
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = SunLog([]);
      await t.runAsync(() async {
        for (var d = 7; d <= 10; d++) {
          await log.logDone(DateTime(2027, 6, d), 'wasmachine',
              kwhOf: kwhOf, savedKwh: 0.6);
        }
      });
      s.washerRunKwh = 0.5;
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 6, 11, 12))), () async {
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: SavingsScreen(settings: s, log: log),
        ));
        await t.pumpAndSettle();
        // Four runs of 1 kWh each: 4,0 kWh in the week, the month and
        // since the start (the week and the month said 2,0 after the
        // new machine, "Sinds je begon" 4,0).
        expect(find.text(S.gebruiktKwh('4,0')), findsNWidgets(3));
        expect(find.text(S.gebruiktKwh('2,0')), findsNothing);
        // And the list under the week.
        await t.tap(find.byKey(const PageStorageKey<String>('telde_mee')));
        await t.pumpAndSettle();
        expect(find.textContaining(S.approxKwh('1,0')), findsNWidgets(4));
      });
    });

    test('a cheap-hours run taken away: kWh, count and money all go',
        () async {
      final log = await ShiftLog.load();
      await _on(DateTime(2027, 6, 2), () async {
        await log.add(const ShiftEntry('2027-06-01', 'wasmachine', 1.0,
            money: 0.12, currency: 'EUR'));
        await log.add(const ShiftEntry('2027-06-02', 'droger', 3.0,
            money: 0.30, currency: 'EUR'));
        await log.remove('2027-06-02', 'droger');
      });
      final back = await ShiftLog.load();
      expect(back.lifeKwh, closeTo(1.0, 1e-9));
      expect(back.lifeCount, 1);
      expect(back.lifeMoney['EUR'], closeTo(0.12, 1e-9));
      expect(back.lifeMoneyComplete, isTrue);
    });
  });

  group('236 the files hold what the screens show', () {
    test('the CSV has the kWh of "Wat telde mee", per run', () async {
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      await log.logDone(DateTime(2027, 6, 1), 'wasmachine',
          kwhOf: kwhOf, savedKwh: 0.8);
      s.washerRunKwh = 0.5;
      await log.logDone(DateTime(2027, 6, 2), 'wasmachine',
          kwhOf: kwhOf, savedKwh: 0.4);
      final csv = runsCsv(
          settings: s, sun: log, shift: ShiftLog([]), nameOf: (id) => id);
      final rows = csv.split('\r\n');
      expect(rows[1], startsWith('2027-06-01,wasmachine,1.00,0.80,kWh,sun'));
      expect(rows[2], startsWith('2027-06-02,wasmachine,0.50,0.40,kWh,sun'));
      // The same figures as the list on the overview.
      final list = countedSunRuns(log, DateTime(2027, 6, 3), kwhOf);
      expect([for (final i in list) i.kwh], [0.5, 1.0]);
    });

    test('the move file takes the kWh per run and the measured log along',
        () async {
      final s = _roof()..washerRunKwh = 1.0;
      await s.save();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      await (await SunLog.load()).logDone(DateTime(2027, 6, 1), 'wasmachine',
          kwhOf: kwhOf, savedKwh: 0.8);
      await MeasuredLog.add('2027-06-01', 3.2);
      final text = await buildPhoneMoveFile(note: 'x');
      // On the new phone.
      _emptyStores();
      final data = readPhoneMoveFile(text);
      await applyPhoneMove(data);
      final sun = await SunLog.load();
      expect(sun.used, {'2027-06-01|wasmachine': 1.0});
      expect((await MeasuredLog.load()).kwh, {'2027-06-01': 3.2});
      // The new machine there: the old run still takes away what it brought.
      s.washerRunKwh = 0.5;
      await sun.unlogDone(DateTime(2027, 6, 1), 'wasmachine', kwhOf: kwhOf);
      expect((await SunLog.load()).lifetimeKwh, closeTo(0, 1e-9));
    });

    test('a move file without a measured log clears the one on this phone',
        () async {
      await _roof().save();
      final text = await buildPhoneMoveFile(note: 'x');
      expect(jsonDecode(text), isNot(contains('measuredLog')));
      await MeasuredLog.add('2027-06-01', 3.2);
      await applyPhoneMove(readPhoneMoveFile(text));
      expect((await MeasuredLog.load()).kwh, isEmpty);
    });

    test('a measured log made by hand in a move file is bounded', () async {
      await _roof().save();
      final j = jsonDecode(await buildPhoneMoveFile(note: 'x'))
          as Map<String, dynamic>;
      j['measuredLog'] = {'2027-06-01': 1e9, '2027-06-02': 2.5, 'x': 1};
      final data = readPhoneMoveFile(jsonEncode(j));
      expect(data.measuredLog!.kwh, {'2027-06-02': 2.5});
    });
  });

  group('237 the same moment, the same number', () {
    test('money since the start: Today, the overview and the earn-back',
        () async {
      final s = _roof()
        ..ownTariff = const OwnTariff(
            price: 0.31, export: 0.07, exportCost: 0.115, currency: 'EUR');
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final sun = await SunLog.load();
      // Runs over the turn of the year: 2026 at the feed-in costs, 2027
      // at the whole gap.
      for (var d = 1; d <= 20; d++) {
        await sun.logDone(DateTime(2026, 12, 11 + d), 'wasmachine',
            kwhOf: kwhOf, savedKwh: 0.73);
      }
      for (var d = 1; d <= 9; d++) {
        await sun.logDone(DateTime(2027, 1, d), 'vaatwasser',
            kwhOf: kwhOf, savedKwh: 0.41);
      }
      final shift = ShiftLog([]);
      final today = DateTime(2027, 1, 10);
      _on(today, () {
        final byYear = sun.lifetimeSavedByYear(kwhOf, todayYear: 2027);
        // What the overview's "Sinds je begon" writes.
        final overview = moneyText(
            'EUR', sunMoneyByYear(s, byYear, today, 'EUR', lenient: true)!);
        // Today's week card.
        expect(zonweekMoneyLine(s, sun, today), contains(overview));
        // The earn-back counts the same euros.
        final since = savedSinceStart(settings: s, sun: sun, shift: shift)!;
        expect(moneyText('EUR', since), overview);
        // And the parts add up to the whole.
        expect(
            byYear.values.fold<double>(0, (a, v) => a + v),
            closeTo(sun.lifetimeSavedOr(kwhOf), 1e-9));
      });
    });

    test('the kWh of a run: the list, the CSV and the total agree', () async {
      final s = _roof();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      final days = [for (var d = 1; d <= 6; d++) DateTime(2027, 6, d)];
      for (final d in days) {
        await log.logDone(d, d.day.isEven ? 'wasmachine' : 'droger',
            kwhOf: kwhOf, savedKwh: 0.3);
        // Something changes between the runs.
        s.washerRunKwh = 0.4 + d.day / 10;
        s.dryerProgramMinutes = 60 + 10 * d.day;
      }
      final list = countedSunRuns(log, DateTime(2027, 6, 6), kwhOf);
      final sum = list.fold<double>(0, (a, i) => a + i.kwh);
      expect(sum, closeTo(log.lifetimeKwh!, 1e-9));
      final csv = runsCsv(
          settings: s, sun: log, shift: ShiftLog([]), nameOf: (id) => id);
      final fromCsv = [
        for (final r in csv.split('\r\n').skip(1))
          if (r.isNotEmpty) double.parse(r.split(',')[2])
      ];
      // Two decimals per row in the file.
      expect(fromCsv.fold<double>(0, (a, v) => a + v),
          closeTo(sum, 0.005 * fromCsv.length));
    });
  });

  group('238 rounding', () {
    test('kWh: one decimal below 10, whole from 10 on, also at the edge', () {
      useLanguage(AppLanguage.nl);
      expect(kwhText(9.94), '9,9');
      expect(kwhText(9.96), '10');
      expect(kwhText(9.999), '10');
      expect(kwhText(10.0), '10');
      expect(kwhText(10.4), '10');
      expect(kwhText(0.04), '0,0');
      // Never two ways of writing the same rounded number.
      for (var v = 9.5; v < 12; v += 0.013) {
        expect(kwhText(v), isNot(contains(',0')), reason: '$v');
        expect(kwhText(v), isNot(contains('10,')), reason: '$v');
      }
    });

    test('money: the edge at 10 units is written whole (guard)', () {
      useLanguage(AppLanguage.nl);
      expect(moneyText('EUR', 9.996), moneyText('EUR', 10));
      expect(moneyText('EUR', 0.004), isNull);
    });
  });

  group('239 moments in the files', () {
    test('isoWithZone: the town\'s clock with its offset', () {
      usePlaceZone('Europe/Amsterdam');
      expect(isoWithZone(DateTime.utc(2026, 11, 7, 12, 30)),
          '2026-11-07T13:30:00+01:00');
      expect(isoWithZone(DateTime.utc(2027, 6, 1, 9)),
          '2027-06-01T11:00:00+02:00');
      usePlaceZone('Asia/Kolkata');
      expect(isoWithZone(DateTime.utc(2027, 6, 1, 9)),
          '2027-06-01T14:30:00+05:30');
      usePlaceZone('America/St_Johns');
      expect(isoWithZone(DateTime.utc(2027, 1, 1, 12)),
          '2027-01-01T08:30:00-03:30');
      usePlaceZone('Atlantic/Reykjavik');
      expect(isoWithZone(DateTime.utc(2027, 1, 1, 12)),
          '2027-01-01T12:00:00Z');
      // It reads back as the same moment.
      usePlaceZone('Pacific/Chatham');
      final t = DateTime.utc(2027, 3, 4, 5, 6, 7);
      expect(DateTime.parse(isoWithZone(t)).toUtc(), t);
    });

    test('the CSV says when each run started, with the zone', () async {
      usePlaceZone('Europe/Amsterdam');
      final s = _roof();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final sun = await SunLog.load();
      await sun.logDone(DateTime(2027, 6, 1), 'wasmachine',
          kwhOf: kwhOf,
          savedKwh: 0.5,
          shownStartUtc: DateTime.utc(2027, 6, 1, 10, 30));
      await sun.logDone(DateTime(2027, 6, 2), 'vaatwasser', kwhOf: kwhOf);
      final shift = ShiftLog([
        ShiftEntry('2027-01-05', 'droger', 3.0,
            money: 0.2,
            currency: 'EUR',
            startUtc: DateTime.utc(2027, 1, 5, 1)),
      ]);
      final rows = runsCsv(
              settings: s, sun: sun, shift: shift, nameOf: (id) => id)
          .split('\r\n');
      expect(rows[0], '﻿date,appliance,kwh,saved,saved_unit,source,start');
      expect(rows[1], endsWith(',cheap,2027-01-05T02:00:00+01:00'));
      expect(rows[2], endsWith(',sun,2027-06-01T12:30:00+02:00'));
      // No start known: the cell is empty, not a guess.
      expect(rows[3], endsWith(',sun,'));
      // Every row has the seven columns.
      for (final r in rows.skip(1).where((r) => r.isNotEmpty)) {
        expect(r.split(','), hasLength(7));
      }
    });

    test('the move file: no moment as a bare number', () async {
      final s = _roof();
      await s.save();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      await (await SunLog.load()).logDone(DateTime(2027, 6, 1), 'wasmachine',
          kwhOf: kwhOf,
          savedKwh: 0.5,
          shownStartUtc: DateTime.utc(2027, 6, 1, 10, 30),
          tapUtc: DateTime.utc(2027, 6, 1, 5));
      await _on(
          DateTime(2027, 6, 2),
          () async => (await ShiftLog.load()).add(ShiftEntry(
              '2027-06-01', 'droger', 3.0,
              startUtc: DateTime.utc(2027, 6, 1, 23))));
      final text = await _on(
          DateTime(2027, 6, 2), () => buildPhoneMoveFile(note: 'x'));
      final j = jsonDecode(text) as Map<String, dynamic>;
      expect(j['createdUtc'], endsWith('Z'));
      final sun = j['sunLog'] as Map;
      expect((sun['starts'] as Map).values.single, '2027-06-01T10:30:00.000Z');
      expect((sun['taps'] as Map).values.single,
          'app 2027-06-01T05:00:00.000Z');
      final e = ((j['shiftLog'] as Map)['e'] as List).single as Map;
      expect(e['u'], '2027-06-01T23:00:00.000Z');
      // Nothing in the logs that looks like milliseconds since 1970.
      void walk(Object? v, String path) {
        if (v is Map) {
          v.forEach((k, x) => walk(x, '$path/$k'));
        } else if (v is List) {
          for (final x in v) {
            walk(x, path);
          }
        } else if (v is num) {
          expect(v.abs() < 1e11, isTrue, reason: '$path: $v');
        }
      }

      for (final k in ['sunLog', 'shiftLog', 'yieldLog', 'measuredLog']) {
        walk(j[k], k);
      }
      // And it reads back as the same moments.
      _emptyStores();
      await applyPhoneMove(readPhoneMoveFile(text));
      expect((await ShiftLog.load()).entries.single.startUtc,
          DateTime.utc(2027, 6, 1, 23));
    });
  });

  group('240 old logs read without loss', () {
    test('a cheap-hours start as the phone keeps it (milliseconds)',
        () async {
      final ms = DateTime.utc(2026, 11, 6, 2).millisecondsSinceEpoch;
      await SharedPreferencesAsync().setString(
          'shift_log_v1',
          '{"e":[{"d":"2026-11-06","id":"wasmachine","kwh":1.0,"m":0.12,'
              '"c":"EUR","u":$ms},{"d":"2026-11-05","id":"droger","kwh":2.0,'
              '"s":150}],"lk":3.0,"ln":2,"lm":{"EUR":0.12},"lu":1}');
      final log = await _on(DateTime(2026, 11, 7), ShiftLog.load);
      expect(log.entries, hasLength(2));
      expect(log.entries.first.startUtc, DateTime.utc(2026, 11, 6, 2));
      expect(log.entries.last.startMin, 150);
      expect(log.lifeKwh, 3.0);
      // The first write of this version: nothing lost, the moment the same.
      await _on(
          DateTime(2026, 11, 7),
          () => log.add(const ShiftEntry('2026-11-07', 'vaatwasser', 1.1,
              money: 0.05, currency: 'EUR')));
      final back = await _on(DateTime(2026, 11, 8), ShiftLog.load);
      expect(back.entries, hasLength(3));
      expect(back.entries.first.startUtc, DateTime.utc(2026, 11, 6, 2));
      expect(back.entries.first.money, 0.12);
      expect(back.entries[1].startMin, 150);
      expect(back.lifeKwh, closeTo(4.1, 1e-9));
      expect(back.lifeMoney['EUR'], closeTo(0.17, 1e-9));
      expect(back.lifeNoMoney, 1);
    });

    test('a start no clock can hold loses the start, not the log', () async {
      await SharedPreferencesAsync().setString(
          'shift_log_v1',
          '{"e":[{"d":"2026-11-06","id":"wasmachine","kwh":1.0,'
              '"u":9000000000000000000},{"d":"2026-11-06","id":"droger",'
              '"kwh":2.0,"u":"geen tijd"}],"lk":3.0,"ln":2,"lm":{},"lu":2}');
      final log = await _on(DateTime(2026, 11, 7), ShiftLog.load);
      expect(log.entries, hasLength(2));
      expect(log.entries.map((e) => e.startUtc), [null, null]);
      expect(log.lifeKwh, 3.0);
    });

    test('a sun log from before the kWh per run were kept', () async {
      await SharedPreferencesAsync().setString(
          'sun_log_v2',
          jsonEncode({
            'own': ['2026-11-10|wasmachine', '2026-11-11|vaatwasser'],
            'starts': {'2026-11-10|wasmachine': '2026-11-10T11:00:00.000Z'},
            'kwh': 7.5,
            'runs': 9,
            'saved': {'2026-11-10|wasmachine': 0.6},
            'savedKwh': 4.2,
            'savedYears': {'2026': 4.2},
            'foreign': {},
            'mates': {},
          }));
      final s = _roof();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      expect(log.used, isEmpty);
      expect(log.lifetimeKwh, 7.5);
      expect(log.lifetimeRuns, 9);
      expect(log.lifetimeSaved, 4.2);
      // An old run counts its appliance's kWh of now, as before.
      expect(log.usedOf('2026-11-11|vaatwasser', kwhOf), kwhOf('vaatwasser'));
      expect(log.savedOf('2026-11-11|vaatwasser', kwhOf), kwhOf('vaatwasser'));
      // A new run next to it: the old ones keep everything.
      await log.logDone(DateTime(2026, 11, 12), 'droger',
          kwhOf: kwhOf, savedKwh: 1.0);
      final back = await SunLog.load();
      expect(back.own, hasLength(3));
      expect(back.lifetimeKwh, closeTo(7.5 + kwhOf('droger'), 1e-9));
      expect(back.lifetimeSaved, closeTo(5.2, 1e-9));
      expect(back.savedByYear[2026], closeTo(5.2, 1e-9));
      expect(back.saved['2026-11-10|wasmachine'], 0.6);
      expect(back.starts['2026-11-10|wasmachine'], '2026-11-10T11:00:00.000Z');
      expect(back.used.keys, ['2026-11-12|droger']);
      // Taking the OLD run away: as before, its appliance's kWh of now.
      await back.unlogDone(DateTime(2026, 11, 11), 'vaatwasser', kwhOf: kwhOf);
      expect((await SunLog.load()).lifetimeKwh,
          closeTo(7.5 + kwhOf('droger') - kwhOf('vaatwasser'), 1e-9));
    });

    test('the five keys of before 26 October 2026', () async {
      final prefs = SharedPreferencesAsync();
      await prefs.setString('sun_log_v1',
          jsonEncode(['2026-10-20|wasmachine', '2026-10-21|eigen_1@1a2b3c4d']));
      await prefs.setString('sun_log_starts_v1',
          jsonEncode({'2026-10-20|wasmachine': '2026-10-20T10:00:00.000Z'}));
      await prefs.setDouble('sun_log_kwh_v1', 12.5);
      await prefs.setInt('sun_log_lifetime_v1', 14);
      await prefs.setString(
          'sun_log_foreign_kwh_v1', jsonEncode({'eigen_1@1a2b3c4d': 0.7}));
      final s = _roof();
      double kwhOf(String id) => s.planContext().sunRunKwh(id);
      final log = await SunLog.load();
      expect(log.own, ['2026-10-20|wasmachine']);
      expect(log.entries, hasLength(2));
      expect(log.lifetimeKwh, 12.5);
      expect(log.lifetimeRuns, 14);
      await log.logDone(DateTime(2026, 10, 22), 'vaatwasser', kwhOf: kwhOf);
      final back = await SunLog.load();
      expect(back.lifetimeKwh, closeTo(12.5 + kwhOf('vaatwasser'), 1e-9));
      expect(back.lifetimeRuns, 15);
      expect(back.entries, hasLength(3));
      expect(back.starts['2026-10-20|wasmachine'], '2026-10-20T10:00:00.000Z');
      expect(back.foreignKwh['eigen_1@1a2b3c4d'], 0.7);
    });

    for (final b in const [58, 59, 60, 61, 62, 63, 64]) {
      for (final home in const ['nl_panelen', 'nl_zonder_panelen']) {
        test('build $b, $home: the logs after the first write of this version',
            () async {
          await _install(b, home);
          final clock =
              Clock.fixed(DateTime.parse(_fixture(b)['clockUtc'] as String));
          await withClock(clock, () async {
            final s = (await Settings.load())!;
            usePlaceZone(s.tzName);
            double kwhOf(String id) => s.planContext().sunRunKwh(id);
            final sun = await SunLog.load();
            final shift = await ShiftLog.load();
            final yields = await YieldLog.load();
            final own = [...sun.own];
            final saved = {...sun.saved};
            final starts = {...sun.starts};
            final kwh = sun.lifetimeKwhOr(kwhOf);
            final savedKwh = sun.lifetimeSavedOr(kwhOf);
            final runs = sun.lifetimeRuns ?? sun.own.length;
            final years = {...sun.savedByYear};
            final cheap = [
              for (final e in shift.entries) jsonEncode(e.toJson()..remove('u'))
            ];
            final cheapStarts = [for (final e in shift.entries) e.startAt];
            final (lk, ln, lm) =
                (shift.lifeKwh, shift.lifeCount, {...shift.lifeMoney});
            final expected = {...yields.expected};
            final actual = {...yields.actual};
            // A run today, taken back: every log is written once by this
            // version and must hold what it held.
            final now = placeNow();
            final today = DateTime(now.year, now.month, now.day);
            const id = 'eigen_99';
            // (A log without totals counts its runs with their kWh of now.)
            await sun.logDone(today, id,
                kwhOf: (x) => x == id ? 1.25 : kwhOf(x), savedKwh: 0.5);
            await sun.unlogDone(today, id,
                kwhOf: (x) => x == id ? 7.0 : kwhOf(x));
            await shift.add(ShiftEntry(isoDay(today), id, 1.25,
                money: 0.1,
                currency: s.currency ?? 'EUR',
                startUtc: clock.now().toUtc()));
            await shift.remove(isoDay(today), id);
            await YieldLog.change((_) {});
            final sun2 = await SunLog.load();
            final shift2 = await ShiftLog.load();
            final yields2 = await YieldLog.load();
            expect(sun2.own, own);
            expect(sun2.saved, saved);
            expect(sun2.starts, starts);
            expect(sun2.lifetimeKwhOr(kwhOf), closeTo(kwh, 1e-9));
            expect(sun2.lifetimeSavedOr(kwhOf), closeTo(savedKwh, 1e-9));
            expect(sun2.lifetimeRuns ?? sun2.own.length, runs);
            expect(sun2.savedByYear.keys, years.keys);
            for (final y in years.keys) {
              expect(sun2.savedByYear[y], closeTo(years[y]!, 1e-9));
            }
            expect([
              for (final e in shift2.entries)
                jsonEncode(e.toJson()..remove('u'))
            ], cheap);
            expect([for (final e in shift2.entries) e.startAt], cheapStarts);
            expect(shift2.lifeKwh, closeTo(lk, 1e-9));
            expect(shift2.lifeCount, ln);
            expect(shift2.lifeMoney.keys, lm.keys);
            for (final c in lm.keys) {
              expect(shift2.lifeMoney[c], closeTo(lm[c]!, 1e-9));
            }
            expect(yields2.expected, expected);
            expect(yields2.actual, actual);
          });
        });
      }
    }

    test('the fixtures hold something to lose', () async {
      await _install(64, 'nl_panelen');
      expect((await SunLog.load()).own, isNotEmpty);
      expect((await ShiftLog.load()).entries, isNotEmpty);
      expect((await ShiftLog.load()).entries.first.startUtc, isNotNull);
    });
  });
}
