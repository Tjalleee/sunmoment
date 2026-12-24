// Group Q (round 4, 22 Dec 2026): flexible loads and storage share the
// sun once. Measured with a year of made-up days in Utrecht through the
// real planner, and pinned with small cases.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v4q_flex_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/small_surplus.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart' show batteryGridLine;
import 'package:sunmoment/ui/today/today_model.dart';

const _lat = 52.1, _lon = 5.1;

/// The made-up sky of gamma_year_stress_test.dart: clear, mixed or grey,
/// the same for the same date.
List<WeatherStep> _sky(DateTime day) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day);
  final pick = r.nextDouble();
  final k = pick < 0.3
      ? 0.9 + 0.08 * r.nextDouble()
      : pick < 0.7
          ? 0.4 + 0.3 * r.nextDouble()
          : 0.1 + 0.15 * r.nextDouble();
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final out = <WeatherStep>[];
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, _lat, _lon).zenithDeg * pi / 180);
    final clear = cz <= 0.02 ? 0.0 : 1098 * cz * exp(-0.057 / cz);
    final hourK = (k * (0.85 + 0.3 * r.nextDouble())).clamp(0.05, 1.0);
    final ghi = clear * hourK;
    final dhi = ghi * (hourK > 0.75 ? 0.2 : 0.8);
    final dni = cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz);
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: dni,
        dhi: dhi,
        temperatureC: 5 + 15 * sin(pi * (day.month - 1) / 11),
        windMs: 3));
  }
  return out;
}

/// Twenty-four flat hourly steps of [day].
List<WeatherStep> _hours(DateTime day) => [
      for (var h = 0; h < 24; h++)
        WeatherStep(
            startUtc: placeDateUtc(day.year, day.month, day.day, h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 2),
    ];

const _noRuns = DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    secondCarEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    secondCarEnabled = kSecondCar;
    batteryGridAdviceEnabled = kBatteryGridAdvice;
  });

  group('Q1/Q2 small devices after both cars and the boiler', () {
    final day = DateTime(2027, 6, 15);
    late final steps = _hours(day);
    DateTime at(int h, [int m = 0]) =>
        placeDateUtc(day.year, day.month, day.day, h, m);

    test('the second car and the boiler block come off', () {
      final surplus = [
        for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 4.0 : 0.0
      ];
      final car = FlexAdvice(fromUtc: at(10), toUtc: at(12), amps: 10, kwh: 0);
      final car2 = FlexAdvice(fromUtc: at(12), toUtc: at(14), amps: 10, kwh: 0);
      final left = smallSurplusLeft(
          steps: steps,
          surplus: surplus,
          plan: _noRuns,
          ev: car,
          evPhases: 1,
          ev2: car2,
          ev2Phases: 1,
          boiler: const BoilerClock(14, 16),
          boilerKw: 2,
          day: day);
      expect(left[9], closeTo(4, 1e-9));
      expect(left[10], closeTo(4 - 2.3, 1e-9)); // the first car
      expect(left[12], closeTo(4 - 2.3, 1e-9)); // the second car
      expect(left[14], closeTo(2, 1e-9)); // the boiler's block
      expect(left[16], closeTo(4, 1e-9));
    });

    test('a car window from half past takes half a step', () {
      final surplus = [
        for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 3.0 : 0.0
      ];
      final car =
          FlexAdvice(fromUtc: at(10, 30), toUtc: at(12), amps: 10, kwh: 0);
      final left = smallSurplusLeft(
          steps: steps, surplus: surplus, plan: _noRuns, ev: car, evPhases: 1);
      // Before: a step only counted when it started inside the window,
      // so 10:00-11:00 kept all 3 kW while the car took half of it.
      expect(left[10], closeTo(3 - 2.3 / 2, 1e-9));
      expect(left[11], closeTo(3 - 2.3, 1e-9));
    });

    test('the hours of a run are the machines\'', () {
      final surplus = [
        for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 3.0 : 0.0
      ];
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at(9),
          windowEndUtc: at(17),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: Appliance.washer, startUtc: at(11))]);
      final left =
          smallSurplusLeft(steps: steps, surplus: surplus, plan: plan);
      expect(left[11], 0);
      expect(left[9], greaterThan(0));
    });

    test('a year in Utrecht: the e-bike and laptop line never names sun '
        'the cars or the boiler use', () {
      var lines = 0, short = 0;
      for (var i = 0; i < 365; i += 2) {
        final d0 = DateTime(2027, 1, 1 + i);
        final s = Settings(placeName: 'Utrecht', lat: _lat, lon: _lon)
          ..panels = 16
          ..evPhases = 1
          ..evMaxAmps = 16
          ..ev2Phases = 1
          ..ev2MaxAmps = 10
          ..boiler = BoilerKind.electric;
        final at6 = Clock.fixed(placeDateUtc(d0.year, d0.month, d0.day, 6));
        final d = withClock(at6, () => planDays(s, {d0: _sky(d0)}, d0)).first;
        final plan = d.plan;
        final surplus = surplusSeries(d.acKw,
            someoneHome: s.homeOn(d0), heatingKw: plan.heatingKw);
        final res = residualAfterRuns(d.steps, surplus, plan);
        final ev = evAdvice(
            steps: d.steps,
            residual: res,
            verdict: plan.verdict,
            phases: 1,
            maxAmps: 16);
        final ev2 = secondEvAdvice(
            steps: d.steps,
            residual: res,
            verdict: plan.verdict,
            first: ev,
            firstPhases: 1,
            phases: 1,
            maxAmps: 10);
        final block =
            withClock(at6, () => s.boilerClockNow(d0, plan.heatingKw));
        final p = s.boilerProfileNow;
        final boilerKw = block == null
            ? 0.0
            : p.kw * p.duration.inMinutes / 60 / block.hours;
        final left = smallSurplusLeft(
            steps: d.steps,
            surplus: surplus,
            plan: plan,
            ev: ev,
            evPhases: 1,
            ev2: ev2,
            ev2Phases: 1,
            boiler: block,
            boilerKw: boilerKw,
            day: d0);
        final w = smallSurplusWindow(d.steps, left, needW: 350);
        if (w == null) continue;
        lines++;
        // What is really left after every load, step by step.
        var truth = residualAfterCar(
            d.steps, residualAfterCar(d.steps, res, ev, 1), ev2, 1);
        if (block != null) {
          final bf = placeDateUtc(d0.year, d0.month, d0.day, block.fromHour);
          final bt = placeDateUtc(d0.year, d0.month, d0.day, block.toHour);
          truth = [
            for (var j = 0; j < truth.length; j++)
              !d.steps[j].startUtc.isBefore(bf) &&
                      d.steps[j].startUtc.isBefore(bt)
                  ? max(0.0, truth[j] - boilerKw)
                  : truth[j]
          ];
        }
        for (var j = 0; j < d.steps.length; j++) {
          final st = d.steps[j];
          if (st.startUtc.isBefore(w.fromUtc) ||
              !st.startUtc.isBefore(w.toUtc)) {
            continue;
          }
          if (truth[j] < 0.35 - 1e-6) {
            short++;
            break;
          }
        }
      }
      // Before (only the first car, on whole steps): 146 of 365 days
      // named sun the second car or the boiler used.
      expect(lines, greaterThan(20));
      expect(short, 0);
    });
  });

  group('Q4 the small devices\' stretch never starts in the past', () {
    final day = DateTime(2027, 6, 15);
    late final steps = _hours(day);
    DateTime at(int h, [int m = 0]) =>
        placeDateUtc(day.year, day.month, day.day, h, m);
    final surplus = [
      for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? 0.5 : 0.0
    ];

    test('at 11:20 from 11:30, at 11:00 from 11:00', () {
      expect(smallSurplusWindow(steps, surplus, nowUtc: at(11, 20))!.fromUtc,
          at(11, 30));
      expect(smallSurplusWindow(steps, surplus, nowUtc: at(11))!.fromUtc,
          at(11));
      expect(smallSurplusWindow(steps, surplus, nowUtc: at(9))!.fromUtc,
          at(11));
    });

    test('less than an hour left after rounding: no stretch', () {
      // 13:50: from 14:00 to 15:00 is just an hour; 14:10: 14:30-15:00.
      expect(smallSurplusWindow(steps, surplus, nowUtc: at(13, 50)),
          isNotNull);
      expect(smallSurplusWindow(steps, surplus, nowUtc: at(14, 10)), isNull);
    });
  });

  group('Q5 home battery from the grid: a cheap night from midnight', () {
    Settings home(List<HourBlock> blocks, {bool weekendCheap = false}) =>
        Settings(placeName: 'Utrecht', lat: _lat, lon: _lon)
          ..panels = 12
          ..battery = BatteryKind.home
          ..homeBatteryKwh = 10
          ..contract = Contract(
              kind: ContractKind.timeOfUse,
              blocks: blocks,
              prices: const {Band.offPeak: 0.20, Band.peak: 0.36},
              currency: 'EUR',
              weekendCheap: weekendCheap);

    int lines(Settings s, {int step = 3}) {
      var n = 0;
      for (var i = 0; i < 365; i += step) {
        final day = DateTime(2027, 1, 1 + i);
        final next = DateTime(2027, 1, 2 + i);
        final at = placeDateUtc(day.year, day.month, day.day, 20);
        final line = withClock(Clock.fixed(at), () {
          final ins = planDays(s, {day: _sky(day), next: _sky(next)}, day);
          return batteryGridLine(s, [
            for (final d in ins.take(2))
              DayData(d.day, d.steps, d.acKw, d.plan, null)
          ]);
        });
        if (line != null && line != S.accuNetNiet) {
          n++;
          expect(line, contains('00:00'), reason: line);
          expect(line, contains('08:00'), reason: line);
        }
      }
      return n;
    }

    test('00:00-08:00 gets the advice on grey nights, as 23:00-07:00 does',
        () {
      batteryGridAdviceEnabled = true;
      // Before: 0 lines in a year, the stretch did not begin before
      // midnight.
      expect(lines(home(const [HourBlock(0, 8 * 60)])), greaterThan(20));
    });

    test('a Friday before a weekend cheap all day: nothing to charge for',
        () {
      batteryGridAdviceEnabled = true;
      final s = home(const [HourBlock(0, 8 * 60)], weekendCheap: true);
      final friday = DateTime(2027, 1, 15);
      final sat = DateTime(2027, 1, 16);
      final line = withClock(
          Clock.fixed(placeDateUtc(2027, 1, 15, 20)), () {
        final ins =
            planDays(s, {friday: _sky(friday), sat: _sky(sat)}, friday);
        return batteryGridLine(s, [
          for (final d in ins.take(2))
            DayData(d.day, d.steps, d.acKw, d.plan, null)
        ]);
      });
      expect(line, isNull);
    });
  });

  test('Q3 the boiler after the car: a window from half past takes half '
      'the step', () {
    final day = DateTime(2027, 6, 15);
    final steps = _hours(day);
    final car = FlexAdvice(
        fromUtc: placeDateUtc(2027, 6, 15, 10, 30),
        toUtc: placeDateUtc(2027, 6, 15, 12),
        amps: 10,
        kwh: 0);
    final res = [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 6.0 : 0.0];
    final weighted = residualAfterCar(steps, res, car, 1);
    final byStart = residualAfterEv(steps, res, car, 1);
    expect(byStart[10], 6.0); // the old rule: the car's half hour left over
    expect(weighted[10], closeTo(6 - 1.15, 1e-9));
    BoilerSun sun(List<double> r) => boilerSunOn(
        steps: steps,
        residual: r,
        clock: const BoilerClock(10, 12),
        day: day,
        kind: BoilerKind.electric,
        profile: (kw: 6.0, duration: const Duration(hours: 2)));
    // 9.7 of 12 kWh by the old rule ("genoeg"), 8.55 of 12 by what the
    // car really leaves ("deels").
    expect(sun(byStart), BoilerSun.enough);
    expect(sun(weighted), BoilerSun.part);
  });

  test('Q6 one boiler block: the sums use the block the card shows', () {
    var differedBefore = 0;
    for (var i = 0; i < 365; i += 2) {
      final day = DateTime(2027, 1, 1 + i);
      final next = DateTime(2027, 1, 2 + i);
      final s = Settings(placeName: 'Utrecht', lat: _lat, lon: _lon)
        ..panels = 12
        ..heatPumpKw = 3
        ..boiler = BoilerKind.heatPump;
      withClock(Clock.fixed(placeDateUtc(day.year, day.month, day.day, 9)),
          () {
        final ins = planDays(s, {day: _sky(day), next: _sky(next)}, day);
        // The card (flex_card.dart): today's block, the heat pump by
        // today's forecast on today's tab and by the month on Morgen.
        final cardToday = s.boilerClockNow(
            day, s.extraLoadKwFor(placeNow(), ins[0].steps));
        final cardTomorrow =
            s.boilerClockNow(day, s.extraLoadKwFor(placeNow(), const []));
        expect(s.boilerClockOn(day, ins[0].plan.heatingKw), cardToday,
            reason: '$day');
        expect(s.boilerClockOn(next, ins[1].plan.heatingKw), cardTomorrow,
            reason: '$next');
        // The old rules: the battery's month block today, the day's own
        // block for the car's busy hours tomorrow.
        if (s.boilerClockNow(day, s.extraLoadKwOn(placeNow())) !=
                cardToday ||
            s.boilerClockNow(next, ins[1].plan.heatingKw) != cardTomorrow) {
          differedBefore++;
        }
      });
    }
    expect(differedBefore, greaterThan(10));
  });
}
