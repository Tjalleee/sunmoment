// Tester gamma (30 Nov 2026): kOwnPowerLimit (A-14), the user's own power
// limit, tried to break: a high limit must cost the car no sun, a low one
// must keep the car out of the heavy runs, the warning must name real
// stacking only (never "Zet één apparaat later" for the car alone), and
// the limits of the field. Clock-change days included.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/own_power_limit_stress_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart' show carBusyFor;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/power_limit.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

(List<WeatherStep>, List<double>) _sunDay(DateTime day, {double peak = 8}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    steps.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    final x = (placeFields(t).hour + 0.5 - 6) / 14;
    ac.add(x <= 0 || x >= 1 ? 0 : peak * sin(pi * x));
  }
  return (steps, ac);
}

Settings _car({double? limit, int phases = 1, int amps = 16}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..evPhases = phases
      ..evMaxAmps = amps
      ..powerLimitKw = limit;

/// The car's advice and the plan of [day] for [s].
(DayPlan, FlexAdvice?) _day(Settings s, DateTime day) {
  final (steps, ac) = _sunDay(day);
  final plan = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
      someoneHome: true,
      capacityKw: 8);
  final residual =
      residualAfterRuns(steps, surplusSeries(ac, someoneHome: true), plan);
  final ev = evAdvice(
      steps: steps,
      residual: residual,
      verdict: plan.verdict,
      phases: s.evPhases,
      maxAmps: s.evMaxAmps,
      busy: carBusyFor(s, plan, day));
  return (plan, ev);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    ownPowerLimitEnabled = false;
    oneHousePlanEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    ownPowerLimitEnabled = false;
    oneHousePlanEnabled = false;
  });

  final days = [
    DateTime(2027, 6, 21),
    DateTime(2027, 3, 28),
    DateTime(2027, 10, 31),
    DateTime(2028, 2, 29),
  ];

  for (final day in days) {
    test('$day: a high limit (25 kW) leaves the car\'s window as it was',
        () {
      final (_, free) = _day(_car(limit: 25), day);
      ownPowerLimitEnabled = true;
      final (_, ev) = _day(_car(limit: 25), day);
      expect(ev?.fromUtc, free?.fromUtc);
      expect(ev?.toUtc, free?.toUtc);
      expect(ev?.kwh, free?.kwh);
    });

    test('$day: a low limit (5.8 kW): the car never charges in a heavy '
        'run\'s heating', () {
      ownPowerLimitEnabled = true;
      final s = _car(limit: 5.8);
      final (plan, ev) = _day(s, day);
      final busy = carBusyFor(s, plan, day);
      expect(busy, isNotEmpty);
      if (ev != null) {
        for (final b in busy) {
          expect(b.fromUtc.isBefore(ev.toUtc) && b.toUtc.isAfter(ev.fromUtc),
              isFalse,
              reason: '$b vs ${ev.fromUtc}-${ev.toUtc}');
        }
      }
      // What the plan then asks together stays under the limit.
      final over = overPowerLimit(plan,
          limitKw: 5.8, someoneHome: true, ev: ev, evPhases: s.evPhases);
      expect(over, isNull, reason: '$over');
    });
  }

  test('the car alone above the limit: no "set one appliance later"', () {
    // 3 × 16 A (11 kW) on a 6 kW limit: the car's own current is the
    // problem, not the stacking.
    const plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: []);
    final ev = FlexAdvice(
        fromUtc: placeDateUtc(2027, 6, 21, 11),
        toUtc: placeDateUtc(2027, 6, 21, 15),
        amps: 16,
        kwh: 30);
    expect(
        stackedPeak(plan, someoneHome: true, ev: ev, evPhases: 3)!.kw,
        greaterThan(6));
    expect(
        overPowerLimit(plan,
            limitKw: 6, someoneHome: true, ev: ev, evPhases: 3),
        isNull);
    // Unstacked it is found, so Today drops "na elkaar, niet tegelijk".
    expect(
        overPowerLimit(plan,
            limitKw: 6,
            someoneHome: true,
            ev: ev,
            evPhases: 3,
            stacked: false),
        isNotNull);
  });

  test('two heavy loads at once above the limit: warned', () {
    final start = placeDateUtc(2027, 6, 21, 12);
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: [PlannedRun(appliance: Appliance.washer, startUtc: start)]);
    final ev = FlexAdvice(
        fromUtc: start,
        toUtc: start.add(const Duration(hours: 3)),
        amps: 16,
        kwh: 10);
    final over = overPowerLimit(plan,
        limitKw: 5, someoneHome: true, ev: ev, evPhases: 1);
    expect(over, isNotNull);
    expect(over!.atUtc, start);
    // No limit, zero, a negative or a broken one: never a warning.
    for (final l in [null, 0.0, -3.0, double.nan]) {
      expect(
          overPowerLimit(plan,
              limitKw: l, someoneHome: true, ev: ev, evPhases: 1),
          isNull,
          reason: '$l');
    }
  });

  test('without a car the limit makes nothing wait', () {
    ownPowerLimitEnabled = true;
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..powerLimitKw = 3;
    final (plan, _) = _day(_car(limit: 3), DateTime(2027, 6, 21));
    // A washer of 2 kW with the base load fits under 3 kW on its own.
    expect(carBusyFor(s, plan, DateTime(2027, 6, 21)), isEmpty);
  });

  test('the field keeps 1..100 kW and drops the rest', () {
    for (final (v, want) in [
      (0.5, null),
      (1.0, 1.0),
      (5.8, 5.8),
      (100.0, 100.0),
      (250.0, null),
    ]) {
      final j = (_car()..powerLimitKw = v).toJson();
      expect(Settings.fromJson(j).powerLimitKw, want, reason: '$v');
    }
  });
}
