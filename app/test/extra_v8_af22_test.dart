// AF22 (ronde 8): the own power limit holds for what the house takes from
// the grid. In the plan's sun window the own sun comes off the draw (the
// net draw from the grid counts against the limit), in stackedPeak (the
// warning on Today) and in carBusyFor (when the car waits for a run).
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

final _day = DateTime(2027, 6, 15);
DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m));

/// Hourly steps; the sun from 06:00 to 18:00 with [peak] kW at noon.
(List<WeatherStep>, List<double>) _sunDay({double peak = 6}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    final x = (h + 0.5 - 6) / 12;
    ac.add(x <= 0 || x >= 1 ? 0 : peak * sin(pi * x));
  }
  return (steps, ac);
}

DayPlan _plan(List<Appliance> appliances, {double peak = 6}) {
  final (steps, ac) = _sunDay(peak: peak);
  return buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: appliances,
      someoneHome: true,
      capacityKw: peak);
}

Settings _car() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..evPhases = 1
  ..evMaxAmps = 16
  ..powerLimitKw = 5.8;

void main() {
  late bool oneHouse, own;
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    oneHouse = oneHousePlanEnabled;
    own = ownPowerLimitEnabled;
    oneHousePlanEnabled = false;
    ownPowerLimitEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    oneHousePlanEnabled = oneHouse;
    ownPowerLimitEnabled = own;
  });

  test('ownSunKwAt: the roof\'s power on a day with a sunny window', () {
    final (steps, ac) = _sunDay();
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(10),
        windowEndUtc: _at(16),
        maxSurplusKw: 5,
        runs: const []);
    final sun = ownSunKwAt(plan, steps, ac);
    expect(sun(_at(12, 30)), ac[12]);
    expect(sun(_at(9, 30)), ac[9], reason: 'before the window too');
    expect(sun(_at(16)), ac[16], reason: 'and after it');
    expect(sun(_at(24, 30)), 0, reason: 'past the day');
    expect(ownSunKwAt(plan, const [], const [])(_at(12)), 0);
    expect(leastSunKw(sun, _at(11), _at(13)), ac[11]);
  });

  test('carBusyFor: a run in the sun no longer makes the car wait', () {
    final plan = _plan([Appliance.washer]);
    final (steps, ac) = _sunDay();
    final s = _car();
    // Without the sun (as before): the washer and the car together come
    // above 5.8 kW.
    expect(carBusyFor(s, plan, _day), hasLength(1));
    // With the own sun in its window the grid draw stays under it.
    expect(carBusyFor(s, plan, _day, steps: steps, acKw: ac), isEmpty);
    // No sun on the roof: as before.
    expect(
        carBusyFor(s, plan, _day,
            steps: steps, acKw: [for (final _ in ac) 0.0]),
        hasLength(1));
  });

  test('stackedPeak: the net draw from the grid in the sun window', () {
    final plan = _plan([Appliance.washer, Appliance.dishwasher]);
    expect(plan.runs, hasLength(2));
    final (steps, ac) = _sunDay();
    final gross = stackedPeak(plan, someoneHome: true)!;
    final net = stackedPeak(plan, someoneHome: true, steps: steps, acKw: ac)!;
    expect(net.kw, lessThan(gross.kw));
    final sun = ownSunKwAt(plan, steps, ac);
    // At the net peak's moment: its loads minus the sun there.
    expect(net.kw, greaterThanOrEqualTo(0));
    expect(sun(net.atUtc), greaterThan(0));
    // A limit between the two: a warning before, none now.
    final limit = (gross.kw + net.kw) / 2;
    expect(
        overPowerLimit(plan,
            limitKw: limit, someoneHome: true, stacked: false),
        isNotNull);
    expect(
        overPowerLimit(plan,
            limitKw: limit,
            someoneHome: true,
            stacked: false,
            steps: steps,
            acKw: ac),
        isNull);
  });

  test('a run just outside a short window: its own sun comes off too', () {
    final (steps, ac) = _sunDay();
    const washer = Appliance.washer;
    // Broken cloud: the window is half an hour, the run beside it still
    // gets kilowatts from the roof.
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(13),
        windowEndUtc: _at(13, 30),
        maxSurplusKw: 5,
        runs: [PlannedRun(appliance: washer, startUtc: _at(14))]);
    expect(ac[14], greaterThan(1));
    expect(stackedPeak(plan, someoneHome: true, steps: steps, acKw: ac)!.kw,
        lessThan(stackedPeak(plan, someoneHome: true)!.kw));
  });
}
