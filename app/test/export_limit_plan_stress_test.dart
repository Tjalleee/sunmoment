// Tester gamma (30 Nov 2026): kExportLimitPlan, the feed-in limit in the
// planner (A-12), tried to break: clock-change days, a place far from the
// phone's zone, tiny, huge and no limits, a grey day, off-grid and the
// home battery. The year totals are in gamma_year_stress_test.dart.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/export_limit_plan_stress_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

/// One local day of hourly steps on [day]; the sun from 06:00 to 20:00
/// with its top ([peak] kW) at 13:00.
(List<WeatherStep>, List<double>) _sunDay(DateTime day, {double peak = 7}) {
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
    final h = placeFields(t).hour + 0.5;
    final x = (h - 6) / 14;
    ac.add(x <= 0 || x >= 1 ? 0 : peak * sin(pi * x));
  }
  return (steps, ac);
}

DayPlan _plan(DateTime day, double? limitKw, {double peak = 7}) {
  final (steps, ac) = _sunDay(day, peak: peak);
  return buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
      someoneHome: true,
      capacityKw: peak,
      exportLimitKw: limitKw);
}

Set<String> _ids(DayPlan p) => {for (final r in p.runs) r.appliance.id};

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    exportLimitPlanEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    exportLimitPlanEnabled = false;
  });

  final days = {
    'spring forward': DateTime(2027, 3, 28),
    'fall back': DateTime(2027, 10, 31),
    'leap day': DateTime(2028, 2, 29),
    'midsummer': DateTime(2027, 6, 21),
    'new year': DateTime(2027, 1, 1),
  };

  for (final e in days.entries) {
    test('${e.key}: the same runs, inside the window, never worse '
        'on the sun', () {
      final off = _plan(e.value, 3);
      exportLimitPlanEnabled = true;
      final on = _plan(e.value, 3);
      expect(_ids(on), _ids(off));
      for (final r in on.runs) {
        expect(placeFields(r.startUtc).day, e.value.day,
            reason: '${r.appliance.id} ${r.startUtc}');
      }
      // What the sun gives the runs plus what they rescue above the
      // limit: never less with the switch on.
      final (steps, ac) = _sunDay(e.value);
      final surplus = surplusSeries(ac, someoneHome: true);
      double score(DayPlan p) =>
          p.runs.fold(0.0, (a, r) => a + p.savedKwhOf(r.appliance.id, r.startUtc)) +
          rescuedAboveLimitKwh(steps, surplus, p.runs, 3);
      expect(score(on), greaterThanOrEqualTo(score(off) - 1e-6));
    });
  }

  test('no limit, zero, a negative one or one above the roof: as off', () {
    final day = DateTime(2027, 6, 21);
    final off = _plan(day, null);
    exportLimitPlanEnabled = true;
    for (final l in [null, 0.0, -2.0, 50.0, 1e9]) {
      final on = _plan(day, l);
      expect([for (final r in on.runs) r.startUtc],
          [for (final r in off.runs) r.startUtc],
          reason: 'limit $l');
    }
  });

  test('a tiny limit (100 W, the whole roof above it): no crash, all runs',
      () {
    final day = DateTime(2027, 6, 21);
    final off = _plan(day, 0.1);
    exportLimitPlanEnabled = true;
    final on = _plan(day, 0.1);
    expect(_ids(on), _ids(off));
  });

  test('a grey day: nothing above the limit, so the plan as off', () {
    final day = DateTime(2027, 11, 20);
    final off = _plan(day, 3, peak: 1.2);
    exportLimitPlanEnabled = true;
    final on = _plan(day, 3, peak: 1.2);
    expect([for (final r in on.runs) r.startUtc],
        [for (final r in off.runs) r.startUtc]);
  });

  test('rescued kWh never above the sun over the limit nor the runs\' own',
      () {
    exportLimitPlanEnabled = true;
    final day = DateTime(2027, 6, 21);
    final (steps, ac) = _sunDay(day, peak: 9);
    final surplus = surplusSeries(ac, someoneHome: true);
    final p = _plan(day, 2, peak: 9);
    final got = rescuedAboveLimitKwh(steps, surplus, p.runs, 2);
    final over = [for (final s in surplus) max(0.0, s - 2)]
        .fold(0.0, (a, b) => a + b);
    final own = p.runs.fold(
        0.0,
        (a, r) =>
            a +
            r.appliance.peakKw * r.appliance.peakDuration.inMinutes / 60 +
            0.15 * r.appliance.programDuration.inMinutes / 60);
    expect(got, greaterThan(0));
    expect(got, lessThanOrEqualTo(over + 1e-9));
    expect(got, lessThanOrEqualTo(own + 1e-9));
    // Empty inputs.
    expect(rescuedAboveLimitKwh(const [], const [], p.runs, 2), 0);
    expect(rescuedAboveLimitKwh(steps, surplus, const [], 2), 0);
  });

  test('Sydney on a phone in Amsterdam: plans in the town\'s own day', () {
    usePlaceZone('Australia/Sydney');
    exportLimitPlanEnabled = true;
    final day = DateTime(2027, 1, 15); // summer there
    final p = _plan(day, 3);
    expect(p.runs, isNotEmpty);
    for (final r in p.runs) {
      final h = placeFields(r.startUtc).hour;
      expect(h, inInclusiveRange(6, 20));
    }
  });

  test('with a home battery: the plan is made and keeps its runs', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..panels = 20
      ..exportLimitW = 2500
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 5;
    final day = DateTime(2027, 6, 21);
    final (steps, _) = _sunDay(day);
    List<String> run() => withClock(
        Clock.fixed(placeDateUtc(2027, 6, 21, 6)),
        () => [
              for (final r in planDays(s, {day: steps}, day).first.plan.runs)
                r.appliance.id
            ]..sort());
    final off = run();
    exportLimitPlanEnabled = true;
    expect(run(), off);
  });
}
