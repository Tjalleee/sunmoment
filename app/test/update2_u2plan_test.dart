// Update 2 (u2plan): the planners' fixes after the audit of 21 November
// 2026 (internal notes): the usable timer
// decided once (D14), the dryer after the washer (D17), off-grid priority
// (D18), the generator and a reading (D30), "do it sooner" skips away
// days (D31), quiet hours and the battery in the week outlook (D56, D58),
// no grid inverter off-grid (D72), an end time across a clock change
// (D83), the dryer's own kWh capped (D87) and three lows.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show QuietHours;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/ask_cards.dart' show nextSunDay;

import 'off_grid_model_test.dart' show sunDay, day, at, kwhOf;

/// Hourly steps 04-22 on 15 June 2027 (Amsterdam), [kw] from [from] to [to].
({List<WeatherStep> steps, List<double> ac}) _sun(int from, int to,
    {double kw = 4.0}) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: placeToUtc(DateTime(2027, 6, 15, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 20,
        windMs: 2,
      ),
  ];
  return (
    steps: steps,
    ac: [for (var h = 4; h < 22; h++) h >= from && h < to ? kw : 0.0],
  );
}

DayOutlook _day(int i, DayVerdict v, double kwh, {double? wash}) => DayOutlook(
    day: DateTime(2026, 11, 3 + i),
    index: i,
    hasForecast: true,
    verdict: v,
    blockKwh: kwh,
    washKwh: wash,
    fromUtc: DateTime.utc(2026, 11, 3 + i, 10),
    toUtc: DateTime.utc(2026, 11, 3 + i, 12));

void main() {
  group('D14 the usable timer, decided once', () {
    test('ready-in whose reach is not longer than the program: no timer', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..applianceIds = {Appliance.washer.id}
        ..washerTimerKind = TimerKind.readyIn
        ..timerMaxAheadHours = 3
        ..washerTimerStepMinutes = 60
        ..washerProgramMinutes = 240;
      final w = s.toAppliances().single;
      // Before: readyIn, so the planners treated it as timed.
      expect(w.timerKind, TimerKind.none);
      expect(s.hasNoTimerAppliance, isTrue);
      // The user's own answer stays as it was.
      expect(s.washerTimerKind, TimerKind.readyIn);
      // Exactly the reach (180 min, 3 h): only "start now"; no timer too.
      s.washerProgramMinutes = 180;
      expect(s.toAppliances().single.timerKind, TimerKind.none);
      // A reach that leaves room keeps the timer.
      s
        ..washerProgramMinutes = 120
        ..timerMaxAheadHours = 6;
      expect(s.toAppliances().single.timerKind, TimerKind.readyIn);
    });

    test('an end time that never fits: start time, not "vanaf" for ever', () {
      final a = Appliance.washer.copyWith(
          timerKind: TimerKind.endTime,
          maxTimerAhead: const Duration(hours: 3),
          programDuration: const Duration(minutes: 240));
      expect(a.usableTimerKind, TimerKind.none);
      final run = PlannedRun(
          appliance: a, startUtc: DateTime.utc(2027, 6, 15, 11));
      final i = timerInstruction(run, DateTime.utc(2027, 6, 15, 6));
      // Before: endTime, beyond the reach, settable from 12:00.
      expect(i.kind, TimerKind.none);
      expect(i.beyondTimerRange, isFalse);
      expect(i.atUtc, run.startUtc);
      // The same in the plans: nobody home, so it waits for someone.
      final d = _sun(9, 17);
      final p = buildDayPlan(
          steps: d.steps,
          acKw: d.ac,
          appliances: [a.withUsableTimer()],
          someoneHome: false);
      expect(p.runs, isEmpty);
    });
  });

  group('D17 the dryer never before the washer', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('quiet hours skip the washer in the window: no dryer first', () {
      final d = _sun(10, 20);
      final washer = Appliance.washer
          .copyWith(programDuration: const Duration(minutes: 180));
      final dryer = Appliance.dryer
          .copyWith(programDuration: const Duration(minutes: 120));
      final p = buildDayPlan(
        steps: d.steps,
        acKw: d.ac,
        appliances: [washer, dryer],
        someoneHome: true,
        afterSun: true,
        quiet: const QuietHours(13, 18),
      );
      final dry = p.runs.where((r) => r.appliance.id == dryer.id);
      final wash = p.runs.where((r) => r.appliance.id == washer.id);
      // Before: dryer 10:00, washer 18:00.
      for (final r in dry) {
        expect(wash, isNotEmpty);
        expect(r.startUtc.isBefore(washerDoneAt(wash.first)), isFalse);
      }
    });
  });

  group('off-grid', () {
    setUp(() => usePlaceZone('Europe/Oslo'));
    tearDown(() => usePlaceZone(null));

    test('D18 runs are tried by priority: the washer before an own one', () {
      const own = Appliance(
          id: 'eigen_1',
          peakKw: 0.3,
          programDuration: Duration(minutes: 120),
          peakDuration: Duration(minutes: 120));
      final runs = [
        PlannedRun(appliance: own, startUtc: at(0, 12, 30)),
        PlannedRun(appliance: Appliance.washer, startUtc: at(0, 15)),
      ];
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at(0, 10),
          windowEndUtc: at(0, 16),
          maxSurplusKw: 1,
          runs: runs);
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 2);
      double kwh(Appliance a) => a.id == own.id ? 0.65 : 0.65;
      // Find a level at which only one of the two fits.
      PlannedRun? only;
      for (var pct = 40; pct <= 80 && only == null; pct++) {
        final g = og.withLevel(pct, at(0, 8));
        final r = planOffGrid(g, [sunDay(0, 3), sunDay(1, 0.2)],
            [plan, const DayPlan(verdict: DayVerdict.weinigZon, windowStartUtc: null, windowEndUtc: null, maxSurplusKw: 0, runs: [])],
            nowUtc: at(0, 9), kwhOf: kwh);
        if (r.plans[0].runs.length == 1) only = r.plans[0].runs.single;
      }
      expect(only, isNotNull);
      // Before: the own appliance (earlier in time) was kept.
      expect(only!.appliance.id, Appliance.washer.id);
    });

    test('D30 a run planned the evening before survives a morning reading',
        () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final g = og
          .withGenerator(day(1), const GeneratorRun(3, 2),
              today: day(0), atUtc: at(0, 20))
          .withLevel(30, at(1, 7));
      final o = offGridOutlook(g, [sunDay(1, 0.5)],
          nowUtc: at(1, 7, 30), kwhOf: kwhOf);
      // Before: generatorKwh 0, end 0, tight.
      expect(o.days[0].generatorKwh, greaterThan(5));
      expect(o.days[0].tight, isFalse);
      // Saved again with the same hours and kW: the first moment stays.
      final again = g.withGenerator(day(1), const GeneratorRun(3, 2),
          today: day(1), atUtc: at(1, 9));
      expect(again.generator[isoDay(day(1))]!.atUtc, at(0, 20));
    });

    test('D30 an evening run is not lost overnight', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 3);
      final g = og
          .withLevel(40, at(0, 18))
          .withGenerator(day(0), const GeneratorRun(3, 1.5),
              today: day(0), atUtc: at(0, 18, 5));
      final plain = og.withLevel(40, at(0, 18));
      final next = offGridOutlook(g, [sunDay(1, 0.5)],
          nowUtc: at(1, 7), kwhOf: kwhOf);
      final none = offGridOutlook(plain, [sunDay(1, 0.5)],
          nowUtc: at(1, 7), kwhOf: kwhOf);
      // Before: the same as without the generator.
      expect(next.days[0].startKwh - none.days[0].startKwh,
          closeTo(4.5, 0.01));
    });

    test('D30 a run before a reading today is not taken off it again', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 1);
      final g = og.withLevel(60, at(0, 14));
      final o = offGridOutlook(g, [sunDay(0, 3)],
          nowUtc: at(0, 14),
          runs: {
            0: [PlannedRun(appliance: Appliance.washer, startUtc: at(0, 11))]
          },
          kwhOf: kwhOf);
      // Before: about 53% right after typing 60%.
      expect(o.pct(o.nowKwh!), 60);
    });

    test('D31 "do it sooner" never points to a day away', () {
      final inputs = [
        sunDay(0, 1),
        BudgetInput(sunDay(1, 6).day, sunDay(1, 6).steps, sunDay(1, 6).acKw,
            away: true),
        sunDay(2, 3),
        sunDay(3, 0.1),
      ];
      const og = OffGrid(batteryKwh: 5, baseKwhPerDay: 3);
      final o = offGridOutlook(og, inputs, nowUtc: at(0, 8), kwhOf: kwhOf);
      // Before: day 1 (the sunniest, but away).
      expect(sunnierDayBefore(o, day(3)), day(2));
      // An away day has nothing over for appliances (low).
      expect(o.days[1].away, isTrue);
      expect(o.days[1].spareKwh, 0);
    });

    test('low: the generator on a day the sun fills the battery adds 0', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 2);
      final g = og
          .withLevel(40, at(0, 6))
          .withGenerator(day(0), const GeneratorRun(3, 1.5),
              today: day(0), atUtc: at(0, 6));
      final o = offGridOutlook(g, [sunDay(0, 15)],
          nowUtc: at(0, 6, 30), kwhOf: kwhOf);
      // Before: "+4,5 kWh" while the end level is the same without it.
      expect(o.days[0].generatorKwh, lessThan(0.05));
    });
  });

  group('D56/D58 the week outlook', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('quiet hours: no wash and no best block inside them', () {
      final d = _sun(9, 16);
      const quiet = QuietHours(8, 17);
      expect(bestWashKwh(d.steps, d.ac, baseKw: 0.3), greaterThan(0.3));
      // Before: the same 0.65 kWh as without quiet hours.
      expect(bestWashKwh(d.steps, d.ac, baseKw: 0.3, quiet: quiet), 0);
      expect(bestBlock(d.steps, d.ac, quiet: quiet)?.kwh ?? 0, 0);
      final night = bestBlock(d.steps, d.ac, quiet: const QuietHours(22, 7));
      expect(night!.kwh, greaterThan(0));
    });

    test('with a home battery the wash gain is the battery\'s', () {
      final d = _sun(9, 16);
      final v = bestWashKwh(d.steps, d.ac,
          baseKw: 0.3, batterySaved: (_) => 0.04);
      expect(v, 0.04);
    });

    test('grey-day low: nextSunDay honours kWaitMinKwh', () {
      final now = DateTime.utc(2026, 11, 3, 8);
      final week = WeekOutlook(floorKwh: 1, days: [
        _day(0, DayVerdict.weinigZon, 0.4, wash: 0.05),
        _day(1, DayVerdict.weinigZon, 0.4, wash: 0.05),
        _day(2, DayVerdict.wisselend, 1.4, wash: 0.2),
      ]);
      expect(week.lowSunAdvice(0, now).kind, isNot(LowSun.waitFor));
      // Before: Sunday ("Wacht tot zondag").
      expect(nextSunDay(week, 0, now), isNull);
    });
  });

  group('settings', () {
    test('D72 no grid inverter cap off-grid', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..inverterKw = 3.0;
      expect(s.toPvSystem().inverterLimitKw, 3.0);
      s.offGrid = const OffGrid();
      // Before: 3.0, a hidden field clipping every off-grid forecast.
      expect(s.toPvSystem().inverterLimitKw, isNull);
    });

    test('D87 the dryer\'s own kWh is capped like the label\'s', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..applianceIds = {Appliance.dryer.id}
        ..dryerProgramMinutes = 60
        ..dryerRunKwh = 3.5;
      final dryer = s.toAppliances().single;
      // Before: 3.5 kW.
      expect(dryer.peakKw, kDryerMaxElementKw);
      expect(dryerPeakKw(1.5, 90), closeTo(1.0, 1e-9));
    });
  });

  group('D83 an end time across a clock change', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('the instruction says the clock changes before the end', () {
      final a = Appliance.washer.copyWith(
          timerKind: TimerKind.endTime, noTimerReach: true);
      // Sunday 28 March 2027, 02:00 -> 03:00.
      final run = PlannedRun(
          appliance: a, startUtc: placeToUtc(DateTime(2027, 3, 28, 5)));
      final evening = timerInstruction(
          run, placeToUtc(DateTime(2027, 3, 27, 21, 30)));
      expect(evening.kind, TimerKind.endTime);
      expect(evening.clockChangeBefore, isTrue);
      // P039-0 (30 Nov 2026): on the morning after the change the hint
      // stays: a machine without Wi-Fi still has the old time.
      final morning =
          timerInstruction(run, placeToUtc(DateTime(2027, 3, 28, 4)));
      expect(morning.clockChangeBefore, isTrue);
      final weekLater = timerInstruction(
          PlannedRun(
              appliance: a,
              startUtc: placeToUtc(DateTime(2027, 4, 5, 12))),
          placeToUtc(DateTime(2027, 4, 5, 4)));
      expect(weekLater.clockChangeBefore, isFalse);
    });
  });
}
