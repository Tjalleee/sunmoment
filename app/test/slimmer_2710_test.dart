// Smarter advice (internal notes): learning from the
// entered day yields, "pak vandaag" before grey days, the weekly proposal
// per appliance, and the moment of the "Aangezet" tap kept on the phone.
// Dates by fields: the suite runs in Europe/Amsterdam and UTC alike.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

final today = DateTime(2027, 6, 30);

String ago(int days) =>
    isoDay(DateTime(today.year, today.month, today.day - days));

/// A log with [ratios] (actual ÷ expected) on the days [ages] ago.
YieldLog yields(Map<int, double> ratioByAge, {double expected = 10}) =>
    YieldLog(expected: {
      for (final a in ratioByAge.keys) ago(a): expected,
    }, actual: {
      for (final e in ratioByAge.entries) ago(e.key): expected * e.value,
    });

// 14 June 2027 is a Monday.
DayOutlook o(int i, double kwh,
        {DayVerdict verdict = DayVerdict.zonnig,
        bool forecast = true,
        int startDay = 14}) =>
    DayOutlook(
      day: DateTime(2027, 6, startDay + i),
      index: i,
      hasForecast: forecast,
      verdict: verdict,
      blockKwh: kwh,
      fromUtc: DateTime.utc(2027, 6, startDay + i, 9),
      toUtc: DateTime.utc(2027, 6, startDay + i, 15),
    );

const grey = DayVerdict.weinigZon;
const mixed = DayVerdict.wisselend;

WeekOutlook weekOf(List<DayOutlook> days) =>
    WeekOutlook(days: days, floorKwh: 1.0);

final morningUtc = DateTime.utc(2027, 6, 14, 6);

DayPlan sunnyPlan() {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: DateTime.utc(2027, 6, 14, h),
        duration: const Duration(hours: 1),
        ghi: h >= 7 && h <= 17 ? 700.0 : 0.0,
        dni: h >= 7 && h <= 17 ? 770.0 : 0.0,
        dhi: h >= 7 && h <= 17 ? 175.0 : 0.0,
        temperatureC: 15,
        windMs: 2,
      ),
  ];
  final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(system, steps, 52.1, 5.1),
    appliances: const [Appliance.washer, Appliance.dishwasher],
    someoneHome: false,
  );
}

Settings utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  // Kernflow A4: one card a day in the one box; here it is this card's
  // turn.
  setUp(() {
    yesterdayOnTodayEnabled = true;
    weekProposalOnTodayEnabled = true;
    debugBoxTurn = BoxCard.yesterday;
  });
  tearDown(() {
    yesterdayOnTodayEnabled = false;
    weekProposalOnTodayEnabled = false;
    debugBoxTurn = null;
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  group('learning from entered day yields', () {
    test('fewer than 3 usable days: nothing learned', () {
      expect(
          learnedYieldFactor(yields({1: 0.8, 2: 0.8}),
              today: today, ratedKw: 4),
          isNull);
    });

    test('five days at 0.8: pulled a little towards 1.0', () {
      final r = learnedYieldFactor(
          yields({1: 0.8, 2: 0.8, 3: 0.8, 4: 0.8, 5: 0.8}),
          today: today,
          ratedKw: 4)!;
      expect(r.days, 5);
      expect(r.factor, closeTo(1 - 0.2 * 5 / 7, 1e-9));
    });

    test('an outlier (a typo) does not count', () {
      final r = learnedYieldFactor(
          yields({1: 0.9, 2: 0.9, 3: 5.0, 4: 0.9, 5: 0.9}),
          today: today,
          ratedKw: 4)!;
      expect(r.days, 4);
      expect(r.factor, closeTo(1 - 0.1 * 4 / 6, 1e-9));
      // And a 0 (the inverter was off) neither.
      expect(
          learnedYieldFactor(yields({1: 0.9, 2: 0.0, 3: 0.9, 4: 0.9}),
                  today: today, ratedKw: 4)!
              .days,
          3);
    });

    test('days older than 60 days do not count', () {
      expect(
          learnedYieldFactor(yields({90: 0.8, 91: 0.8, 92: 0.8, 1: 0.8}),
              today: today, ratedKw: 4),
          isNull);
    });

    test('recent days weigh most', () {
      final r = learnedYieldFactor(
          yields({
            50: 1.2, 51: 1.2, 52: 1.2, 53: 1.2, 54: 1.2, //
            1: 0.8, 2: 0.8, 3: 0.8, 4: 0.8, 5: 0.8,
          }),
          today: today,
          ratedKw: 4)!;
      expect(r.factor, lessThan(1));
    });

    test('dark days do not count; the floor follows the roof size', () {
      final log = yields({1: 0.8, 2: 0.8, 3: 0.8}, expected: 1.2);
      // 4.3 kW: under 1.5 kWh expected is too dark.
      expect(learnedYieldFactor(log, today: today, ratedKw: 4.3), isNull);
      // A balcony system of 0.8 kW: from 0.5 kWh on.
      expect(learnedYieldFactor(log, today: today, ratedKw: 0.8), isNotNull);
    });

    test('limits: 0.7..1.3 learned, 0.6..1.2 together', () {
      final low = learnedYieldFactor(
          yields({for (var a = 1; a <= 30; a++) a: 0.4}),
          today: today,
          ratedKw: 4)!;
      expect(low.factor, 0.7);
      final s = utrecht()
        ..yieldFactor = 1.3
        ..yieldFactorFor = utrecht().baselineFingerprint;
      expect(s.computedCalibration(), 1.2);
      s.yearlyKwh = s.expectedYearlyKwh() * 0.7;
      s.yieldFactorFor = s.baselineFingerprint;
      s.yieldFactor = 0.7;
      expect(s.computedCalibration(), 0.6);
    });

    test('the forecast uses it only for the roof it was learned for', () {
      final s = utrecht()..calibration = 1.05;
      s.yieldFactor = 0.9;
      s.yieldFactorFor = 'another roof';
      expect(s.computedCalibration(), 1.05);
      s.yieldFactorFor = s.baselineFingerprint;
      expect(s.computedCalibration(), closeTo(0.9, 1e-9));
      // A new panel count: the old factor no longer counts.
      s.panels = 12;
      expect(s.computedCalibration(), 1.05);
    });

    test('with a yearly yield: both multiply, never counted twice', () {
      final s = utrecht()..yearlyKwh = 3500;
      final year = s.yearlyFactor();
      s
        ..yieldFactor = 0.95
        ..yieldFactorFor = s.baselineFingerprint;
      expect(s.computedCalibration(),
          closeTo((year * 0.95).clamp(0.6, 1.2), 1e-9));
      // The watchdog's yardstick stays frozen.
      expect(s.yearlyFactor(), year);
    });

    test('updateYieldFactor only learns from this roof\'s yardstick', () {
      final s = utrecht();
      final log = yields({1: 0.8, 2: 0.8, 3: 0.8})..baselineFor = 'old roof';
      expect(updateYieldFactor(s, log, today), isFalse);
      expect(s.yieldFactor, isNull);
      log.baselineFor = s.baselineFingerprint;
      expect(updateYieldFactor(s, log, today), isTrue);
      expect(s.yieldFactor, closeTo(1 - 0.2 * 3 / 5, 1e-4));
      expect(s.yieldFactorDays, 3);
      expect(s.activeYieldFactor, isNotNull);
      expect(updateYieldFactor(s, log, today), isFalse);
    });

    test('settings keep it; old settings have none', () {
      final s = utrecht()
        ..yieldFactor = 0.93
        ..yieldFactorFor = 'fp'
        ..yieldFactorDays = 8
        ..runsPerWeek = {'wasmachine': 4};
      final back = Settings.fromJson(s.toJson());
      expect(back.yieldFactor, 0.93);
      expect(back.yieldFactorFor, 'fp');
      expect(back.yieldFactorDays, 8);
      expect(back.runsPerWeek, {'wasmachine': 4});
      final old = Settings.fromJson(
          {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
      expect(old.yieldFactor, isNull);
      expect(old.runsPerWeek, isEmpty);
    });

    test('the watchdog looks at the last 120 days; the log keeps 400', () {
      final log = YieldLog();
      for (var a = 200; a < 210; a++) {
        log.expected[ago(a)] = 10;
        log.actual[ago(a)] = 3; // an old defect, long fixed
      }
      for (var a = 1; a <= 5; a++) {
        log.expected[ago(a)] = 10;
        log.actual[ago(a)] = 9.5;
      }
      expect(watchdogStatus(log, today: today).state, WatchdogState.healthy);
      log.prune(today);
      expect(log.actual.containsKey(ago(209)), isTrue);
      log.actual[ago(401)] = 1;
      log.prune(today);
      expect(log.actual.containsKey(ago(401)), isFalse);
    });
  });

  group('pak vandaag', () {
    test('sunny, then two grey days: 2', () {
      final w = weekOf([o(0, 8), o(1, 1, verdict: grey), o(2, 1, verdict: grey)]);
      expect(w.grabDay(0, nowUtc: morningUtc), 2);
    });

    test('three grey days: 3; counting stops at sun', () {
      final w = weekOf([
        o(0, 8),
        o(1, 1, verdict: grey),
        o(2, 1, verdict: grey),
        o(3, 1, verdict: grey),
        o(4, 7),
      ]);
      expect(w.grabDay(0, nowUtc: morningUtc), 3);
    });

    test('grey, then sun again: nothing', () {
      final w = weekOf([o(0, 8), o(1, 1, verdict: grey), o(2, 8)]);
      expect(w.grabDay(0, nowUtc: morningUtc), isNull);
    });

    test('a grey day itself: nothing', () {
      final w = weekOf([
        o(0, 3, verdict: grey),
        o(1, 1, verdict: grey),
        o(2, 1, verdict: grey),
      ]);
      expect(w.grabDay(0, nowUtc: morningUtc), isNull);
    });

    test('a better day comes later: nothing', () {
      final w = weekOf([
        o(0, 4, verdict: mixed),
        o(1, 1, verdict: grey),
        o(2, 9),
      ]);
      expect(w.bestAfter(0), isNotNull);
      expect(w.grabDay(0, nowUtc: morningUtc), isNull);
    });

    test('tomorrow without a forecast: nothing', () {
      final w = weekOf([
        o(0, 8),
        o(1, 1, verdict: grey, forecast: false),
        o(2, 1, verdict: grey),
      ]);
      expect(w.grabDay(0, nowUtc: morningUtc), isNull);
      expect(weekOf([o(0, 8)]).grabDay(0, nowUtc: morningUtc), isNull);
    });

    // As the strip: only days it calls "bewolkt" count as grey, however
    // little energy a "wisselend" day has (review of 28 October 2026).
    test('mixed days never count as grey', () {
      final w = weekOf([o(0, 8), o(1, 3.5, verdict: mixed), o(2, 3, verdict: mixed)]);
      expect(w.grabDay(0, nowUtc: morningUtc), isNull);
    });

    // Fixer 5 (review r17): "veel minder zon" needs a real wash gain
    // ([kWaitMinKwh]) when the wash kWh is known.
    test('grey days with almost the same wash sun: nothing', () {
      DayOutlook w(int i, double block, double wash, DayVerdict v) =>
          DayOutlook(
            day: DateTime(2027, 6, 14 + i),
            index: i,
            hasForecast: true,
            verdict: v,
            blockKwh: block,
            washKwh: wash,
            fromUtc: DateTime.utc(2027, 6, 14 + i, 9),
            toUtc: DateTime.utc(2027, 6, 14 + i, 15),
          );
      final small = weekOf(
          [w(0, 3, 0.10, mixed), w(1, 1, 0.05, grey), w(2, 1, 0.04, grey)]);
      expect(small.grabDay(0, nowUtc: morningUtc), isNull);
      final big = weekOf(
          [w(0, 8, 0.60, mixed), w(1, 1, 0.05, grey), w(2, 1, 0.04, grey)]);
      expect(big.grabDay(0, nowUtc: morningUtc), 2);
    });

    test('today\'s window over: not for today, still for tomorrow', () {
      final w = weekOf([
        o(0, 8),
        o(1, 8),
        o(2, 1, verdict: grey),
        o(3, 1, verdict: grey),
      ]);
      final evening = DateTime.utc(2027, 6, 14, 18);
      expect(w.grabDay(0, nowUtc: evening), isNull);
      expect(w.grabDay(1, nowUtc: evening), 2);
      // Further ahead is too uncertain.
      expect(w.grabDay(2, nowUtc: evening), isNull);
    });

    test('the morning message ends with it, within 80 characters', () {
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        final msg =
            buildMorningMessage(sunnyPlan(), morningUtc, greyAfter: true)!;
        expect(msg.body.endsWith(S.grijsNa), isTrue, reason: lang.name);
        expect(msg.body.length, lessThanOrEqualTo(80),
            reason: '${lang.name}: ${msg.body}');
        expect(msg.body, isNot(contains(S.tikVoorPlan)));
        final evening = buildEveningMessage(
            sunnyPlan(), DateTime.utc(2027, 6, 13, 19),
            greyAfter: true)!;
        expect(evening.body.endsWith(S.grijsNa), isTrue, reason: lang.name);
      }
      useLanguage(AppLanguage.nl);
      expect(buildMorningMessage(sunnyPlan(), morningUtc)!.body,
          endsWith(S.tikVoorPlan));
    });
  });

  group('weekly habits', () {
    // Monday 14 June 2027; the weeks before start 7, 31 May, 24 May...
    final monday = DateTime(2027, 6, 14);
    String e(DateTime week, int day, String id) =>
        '${isoDay(DateTime(week.year, week.month, week.day + day))}|$id';
    DateTime weeksBack(int n) =>
        DateTime(monday.year, monday.month, monday.day - 7 * n);

    test('an empty log: the defaults', () {
      final h = weeklyHabits([], monday,
          ['wasmachine', 'vaatwasser', 'wasdroger'], const {});
      expect(h['wasmachine']!.perWeek, 3);
      expect(h['vaatwasser']!.perWeek, 5);
      expect(h['wasmachine']!.source, HabitSource.standard);
      // No researched number for the dryer: no proposal until known.
      expect(h['wasdroger']!.perWeek, 0);
    });

    test('4, 3, 4 washes and a week without anything: 4', () {
      final entries = [
        for (var d = 0; d < 4; d++) e(weeksBack(1), d, 'wasmachine'),
        for (var d = 0; d < 3; d++) e(weeksBack(2), d, 'wasmachine'),
        for (var d = 0; d < 4; d++) e(weeksBack(3), d, 'wasmachine'),
      ];
      expect(learnedPerWeek(entries, monday, 'wasmachine'), 4);
      final h = weeklyHabits(entries, monday, ['wasmachine'], const {});
      expect(h['wasmachine']!.perWeek, 4);
      expect(h['wasmachine']!.source, HabitSource.learned);
    });

    test('a week with only the dishwasher counts as 0 washes', () {
      final entries = [
        for (var w = 1; w <= 3; w++) e(weeksBack(w), 0, 'wasmachine'),
        for (var w = 1; w <= 3; w++) e(weeksBack(w), 1, 'wasmachine'),
        e(weeksBack(4), 0, 'vaatwasser'),
      ];
      expect(learnedPerWeek(entries, monday, 'wasmachine'), 2);
    });

    test('learned 1 with a default of 3: the default (few taps)', () {
      final entries = [
        for (var w = 1; w <= 4; w++) e(weeksBack(w), 2, 'wasmachine'),
      ];
      final h = weeklyHabits(entries, monday, ['wasmachine'], const {});
      expect(h['wasmachine']!.perWeek, 3);
      expect(h['wasmachine']!.source, HabitSource.standard);
    });

    test('the user\'s own number always wins', () {
      final entries = [
        for (var w = 1; w <= 4; w++)
          for (var d = 0; d < 5; d++) e(weeksBack(w), d, 'wasmachine'),
      ];
      final h = weeklyHabits(entries, monday, ['wasmachine', 'vaatwasser'],
          const {'wasmachine': 2, 'vaatwasser': 0});
      expect(h['wasmachine']!.perWeek, 2);
      expect(h['wasmachine']!.source, HabitSource.user);
      expect(h['vaatwasser']!.perWeek, 0);
    });

    test('housemates count, the same run on two phones once', () {
      final log = SunLog([
        for (var w = 1; w <= 3; w++) e(weeksBack(w), 0, 'wasmachine'),
        for (var w = 1; w <= 3; w++) e(weeksBack(w), 2, 'wasmachine'),
      ], null, null, null, {
        'phone2': [
          for (var w = 1; w <= 3; w++) e(weeksBack(w), 0, 'wasmachine'),
          for (var w = 1; w <= 3; w++) e(weeksBack(w), 4, 'wasmachine'),
          for (var w = 1; w <= 3; w++) e(weeksBack(w), 5, 'wasmachine'),
        ],
      });
      expect(learnedPerWeek(log.entries, monday, 'wasmachine'), 4);
      expect(doneInWeek(log.entries, weeksBack(1))['wasmachine']!.length, 4);
    });

    test('weeks over the summer-time switch keep whole days', () {
      // Monday 26 October 2026 follows the switch of Sunday 25 October.
      expect(mondayOf(DateTime(2026, 10, 25)), DateTime(2026, 10, 19));
      expect(mondayOf(DateTime(2026, 10, 26)), DateTime(2026, 10, 26));
      expect(mondayOf(DateTime(2027, 3, 31)), DateTime(2027, 3, 29));
      final done = doneInWeek(
          ['2026-10-19|wasmachine', '2026-10-25|wasmachine', '2026-10-26|wasmachine'],
          DateTime(2026, 10, 19));
      expect(done['wasmachine'], {'2026-10-19', '2026-10-25'});
    });
  });

  group('weekly proposal', () {
    final nowLocal = DateTime(2027, 6, 14, 8);
    WeekProposal propose(WeekOutlook w, Map<String, int> perWeek,
            {Map<String, Set<String>> done = const {},
            DateTime? at,
            bool grabToday = false}) =>
        weekProposal(w, {
          for (final e in perWeek.entries)
            e.key: Habit(e.key, e.value, HabitSource.standard)
        },
            done: done,
            nowLocal: at ?? nowLocal,
            nowUtc: placeToUtc(at ?? nowLocal),
            grabToday: grabToday);

    List<int> idx(ApplianceProposal p) => [for (final d in p.days) d.index];

    setUp(() => usePlaceZone('Europe/Amsterdam'));

    test('3 washes, 5 good days: the best, not two in a row', () {
      final w = weekOf([
        o(0, 8),
        o(1, 7),
        o(2, 7),
        o(3, 6.9),
        o(4, 6.95),
        o(5, 2, verdict: grey),
      ]);
      final p = propose(w, {'wasmachine': 3}).items.single;
      // Without the small penalty it would be Monday to Wednesday.
      expect(idx(p), [0, 2, 4]);
      expect(p.short, isFalse);
    });

    test('the dishwasher may run on days in a row', () {
      final w = weekOf([o(0, 8), o(1, 7.9), o(2, 5)]);
      expect(idx(propose(w, {'vaatwasser': 2}).items.single), [0, 1]);
    });

    test('2 washes done of 3: one day left, not on a day it ran', () {
      final w = weekOf([o(0, 8), o(1, 7), o(2, 6)]);
      final p = propose(w, {'wasmachine': 3},
          done: {'wasmachine': {isoDay(DateTime(2027, 6, 14)), '2027-06-12'}})
          .items
          .single;
      expect(p.left, 1);
      expect(p.days.length, 1);
      expect(p.days.single.index, isNot(0));
    });

    test('3 done of 3: done for this week', () {
      final w = weekOf([o(0, 8)]);
      final p = propose(w, {'wasmachine': 3},
          done: {'wasmachine': {'2027-06-10', '2027-06-11', '2027-06-12'}});
      expect(p.items.single.done, isTrue);
    });

    test('only grey days: the "little sun" line', () {
      final w = weekOf([
        o(0, 1, verdict: grey),
        o(1, 1, verdict: grey),
        o(2, 1, verdict: grey),
      ]);
      final p = propose(w, {'wasmachine': 3});
      expect(p.noSun, isTrue);
      expect(p.anyForecast, isTrue);
    });

    test('no forecast at all: the proposal says nothing', () {
      final w = weekOf([o(0, 8, forecast: false)]);
      expect(propose(w, {'wasmachine': 3}).anyForecast, isFalse);
    });

    test('7 a week: every sunny day', () {
      final w = weekOf([o(0, 8), o(1, 7)]);
      expect(propose(w, {'vaatwasser': 7}).items.single.everySunnyDay, isTrue);
    });

    test('a day after tomorrow: not certain yet; fewer days: short', () {
      final w = weekOf([o(0, 2, verdict: grey), o(1, 1, verdict: grey), o(2, 8)]);
      final p = propose(w, {'wasmachine': 3}).items.single;
      expect(p.uncertain, isTrue);
      expect(p.short, isTrue);
      useLanguage(AppLanguage.nl);
    });

    test('only days up to Sunday; Sunday evening: the next week', () {
      // Saturday 19 June: Sat, Sun this week; Mon, Tue next week.
      final w = weekOf([
        for (var i = 0; i < 6; i++) o(i, 8 - i * 0.1, startDay: 19),
      ]);
      final sat = propose(w, {'vaatwasser': 5},
              at: DateTime(2027, 6, 19, 8))
          .items
          .single;
      expect([for (final d in sat.days) d.day.day], [19, 20]);
      // Sunday 20 June, 19:30: Monday on.
      final sun = weekOf([
        for (var i = 0; i < 6; i++) o(i, 8, startDay: 20),
      ]);
      final p = propose(sun, {'wasmachine': 2},
          at: DateTime(2027, 6, 20, 19, 30),
          done: {'wasmachine': {'2027-06-19', '2027-06-20'}});
      expect(p.nextWeek, isTrue);
      expect(p.items.single.left, 2);
      expect(p.items.single.days.every((d) => d.day.weekday != 7), isTrue);
      // Sunday morning too: the coming-days row has no tile for today.
      final morning = propose(sun, {'wasmachine': 2},
          at: DateTime(2027, 6, 20, 9),
          done: {'wasmachine': {'2027-06-19'}});
      expect(morning.nextWeek, isTrue);
      expect(morning.items.single.left, 2);
      expect(morning.items.single.days.every((d) => d.day.weekday != 7),
          isTrue);
    });

    test('"pak vandaag" goes first, also against a slightly better day', () {
      final w = weekOf([o(0, 8), o(1, 1, verdict: grey), o(2, 1, verdict: grey), o(3, 9)]);
      expect(idx(propose(w, {'wasmachine': 1}).items.single), [3]);
      expect(idx(propose(w, {'wasmachine': 1}, grabToday: true).items.single),
          [0]);
    });

    test('today\'s window over: not today', () {
      final w = weekOf([o(0, 8), o(1, 7)]);
      final p = propose(w, {'wasmachine': 1}, at: DateTime(2027, 6, 14, 18))
          .items
          .single;
      expect(idx(p), [1]);
    });
  });

  group('the moment of the tap', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('kept with where it came from; taken back with the run', () async {
      final day = DateTime(2027, 6, 14);
      final at = DateTime.utc(2027, 6, 14, 7, 12);
      await SunLog([]).logDone(day, 'wasmachine', tapUtc: at);
      await SunLog([])
          .logDone(day, 'vaatwasser', tapUtc: at, via: TapVia.melding);
      final log = await SunLog.load();
      expect(log.tapOf(day, 'wasmachine'), (utc: at, via: TapVia.app));
      expect(log.tapOf(day, 'vaatwasser')!.via, TapVia.melding);
      // Not for the housemates: their block has runs and starts only.
      expect(log.ownWithin(day).join(), isNot(contains('07:12')));
      await log.unlogDone(day, 'wasmachine');
      expect((await SunLog.load()).tapOf(day, 'wasmachine'), isNull);
    });
  });

  group('screen', () {
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> open(WidgetTester t, Settings s, List<double> clouds,
        {YieldLog? log}) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await t.runAsync(() async => log?.save());
      final now = roofToday(s.tzName);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: clouds),
        ),
      ));
      await settle(t);
    }

    setUp(() {
      useLanguage(AppLanguage.nl);
      usePlaceZone('Europe/Amsterdam');
    });

    testWidgets('sun before grey days: the line on the day card, and the '
        'proposal on the week card', (t) async {
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        await open(t, s, const [1.0, 0.1, 0.1, 0.1, 0.1, 0.1]);
        expect(find.textContaining('Grijp vandaag je kans: daarna waarschijnlijk'),
            findsOneWidget);
        await t.scrollUntilVisible(find.text(S.voorstelAanpassen), 300);
        // Since 28 October the proposal is icons under the days of the
        // strip, with the counts under it; the grey days get none.
        expect(find.text('Wasmachine 3×'), findsOneWidget);
        expect(find.textContaining('Voorstel voor'), findsNothing);
        // The counts: a step up for the washing machine is saved as the
        // user's own.
        await t.tap(find.text(S.voorstelAanpassen));
        await settle(t);
        expect(find.text(S.hoeVaakPerWeek), findsOneWidget);
        await t.tap(find.byTooltip(S.keerMeerPerWeek(S.applianceName('wasmachine'))));
        await t.pump();
        await t.tap(find.text(S.opslaan));
        await settle(t);
        expect(s.runsPerWeek, {'wasmachine': 4});
      });
    });

    testWidgets('a grey day after a grey day: no "pak vandaag"', (t) async {
      await atRoofTime(9, 40, () async {
        await open(t, utrecht(), const [1.0, 1.0, 1.0, 0.1, 0.1, 0.1]);
        expect(find.textContaining('Grijp vandaag je kans'), findsNothing);
      });
    });

    testWidgets('entered yields: the watchdog says what the app learned',
        (t) async {
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        final now = roofToday();
        final log = YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
        for (var a = 1; a <= 5; a++) {
          final k = isoDay(DateTime(now.year, now.month, now.day - a));
          log.expected[k] = 20;
          log.actual[k] = 16;
        }
        await open(t, s, const [1.0, 1.0], log: log);
        expect(s.activeYieldFactor, closeTo(1 - 0.2 * 5 / 7, 1e-4));
        expect(s.computedCalibration(), closeTo(1 - 0.2 * 5 / 7, 1e-4));
        await t.scrollUntilVisible(find.text(S.waakhond), 300);
        expect(
            find.text(
                'De app verwacht nu 14% minder. Dat leerde hij van 5 dagen die je invulde.'),
            findsOneWidget);
      });
    });
  });
}
