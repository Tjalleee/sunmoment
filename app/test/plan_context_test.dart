// Review 5, §8.2: what the plans need from the settings is one explicit
// value (PlanContext), no longer five process globals set as a side effect
// of Settings.toAppliances(). A second Settings object (a housemate's
// settings taken over, a phone-move file) must not change the active plan.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/appliance_spec.dart' show kCondenserDryerLabelKwh;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

const _zone = 'Europe/Amsterdam';

/// A clear March day in Utrecht, hour by hour.
List<WeatherStep> _clearDay(DateTime day) {
  final start = placeToUtc(day);
  final end = placeToUtc(DateTime(day.year, day.month, day.day + 1));
  return [
    for (var t = start; t.isBefore(end); t = t.add(const Duration(hours: 1)))
      () {
        final sun = solarPosition(t.add(const Duration(minutes: 30)), 52.1, 5.1);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi = cosZ <= 0.01 ? 0.0 : 1098 * cosZ * exp(-0.059 / cosZ);
        final sp = erbsSplit(ghi, sun.zenithDeg);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: sp.dni,
            dhi: sp.dhi,
            temperatureC: 8,
            windMs: 3);
      }(),
  ];
}

/// The active setup: a heat pump, own kWh numbers, a short dryer program
/// and an own appliance.
Settings _active() => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12, yearlyKwh: 4000)
  ..someoneHome = true
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
  ..heatPumpKw = 1.0
  ..washerRunKwh = 0.5
  ..dryerProgramMinutes = 120
  ..customAppliances.add(const CustomAppliance(
      id: 'eigen_1', name: 'Pomp', watt: 600, minutes: 120));

/// Another phone's setup: a balcony set, no heat pump, other numbers and
/// other own appliances.
Settings _other() => Settings(
    placeName: 'Faro', lat: 37.0, lon: -7.9, panels: 2, yearlyKwh: 800)
  ..plugInSolar = true
  ..someoneHome = false
  ..applianceIds = {'wasmachine', 'wasdroger'}
  ..washerRunKwh = 2.0
  ..dryerRunKwh = Settings.heatPumpDryerKwh
  ..dryerProgramMinutes = 240
  ..customAppliances.add(const CustomAppliance(
      id: 'eigen_1', name: 'Broodmachine', watt: 2000, minutes: 30));

void _expectSameContext(PlanContext a, PlanContext b) {
  expect(a.heatingLoadKw, b.heatingLoadKw);
  expect(a.runKwhOverrides, b.runKwhOverrides);
  expect(a.dryerMinutes, b.dryerMinutes);
  expect(a.sunShares, b.sunShares);
  expect(a.ownKwh, b.ownKwh);
}

void _expectSamePlan(DayPlan a, DayPlan b) {
  expect(a.verdict, b.verdict);
  expect(a.windowStartUtc, b.windowStartUtc);
  expect(a.windowEndUtc, b.windowEndUtc);
  expect(a.maxSurplusKw, b.maxSurplusKw);
  expect(a.heatingKw, b.heatingKw);
  expect(a.gainKwh, b.gainKwh);
  expect([for (final r in a.runs) '${r.appliance.id}@${r.startUtc}'],
      [for (final r in b.runs) '${r.appliance.id}@${r.startUtc}']);
}

void main() {
  setUp(() => usePlaceZone(_zone));
  tearDown(() {
    usePlaceZone(null);
    useApplianceNames(const {});
  });

  final day = DateTime(2026, 3, 16);
  DateTime now() => placeToUtc(DateTime(2026, 3, 16, 6));

  test('planContext has what toAppliances used to set, without side effects',
      () {
    withClock(Clock.fixed(now()), () {
      final s = _active();
      final ctx = s.planContext();
      // March: 70% of the winter's heating.
      expect(ctx.heatingLoadKw, closeTo(0.7, 1e-9));
      expect(ctx.runKwhOverrides, {'wasmachine': 0.5});
      expect(ctx.dryerMinutes, 120);
      expect(ctx.ownKwh['eigen_1'], closeTo(1.2, 1e-9));
      expect(ctx.runKwh('wasmachine'), 0.5);
      // The dryer of 120 minutes: 0.8 kW × 2 h, or the label's 3.0 kWh
      // (kDryerLabelKwh, on at the launch: decision H1).
      expect(ctx.runKwh('wasdroger'),
          closeTo(dryerLabelKwhEnabled ? kCondenserDryerLabelKwh : 0.8 * 2, 1e-9));
      expect(ctx.baseLoadKwFor(someoneHome: true),
          closeTo(houseLoadKw(someoneHome: true) + 0.7, 1e-9));
      // The planner gets the user's kWh on its appliance.
      final washer = s.toAppliances().first;
      expect(washer.runKwh, 0.5);
      // toAppliances names nothing: only the active settings do.
      s.toAppliances();
      expect(S.applianceName('eigen_1'), 'eigen_1');
      s.useOwnNames();
      expect(S.applianceName('eigen_1'), 'Pomp');
    });
  });

  test('a second Settings object no longer changes the active plan', () {
    withClock(Clock.fixed(now()), () {
      final active = _active()..useOwnNames();
      final byDay = {day: _clearDay(day)};
      final ctxBefore = active.planContext();
      final before = planDay(active, byDay, day);
      // R3-C (review 6, §8.6): the day's plan counts the heat pump by
      // that day's expected temperature, not by the month.
      final hp = active.heatingLoadKwFor(day, byDay[day]!);
      expect(hp, inExclusiveRange(0.0, active.heatPumpKw!));
      expect(before.plan.heatingKw, closeTo(hp, 1e-9));
      expect(before.plan.runs, isNotEmpty);

      // A housemate's settings taken over (not saved), and a phone-move
      // file read: each makes its appliances and its context, and plans.
      final other = _other();
      final taken =
          takeOverSettings(active, sharedDataOf(sharedSettingsOf(other))!)!;
      final moved = Settings.fromJson(other.toJson());
      for (final s in [taken, moved, other]) {
        s.toAppliances();
        s.planContext();
        planDay(s, {day: _clearDay(day)}, day);
        planDays(s, byDay, day);
      }
      expect(moved.planContext().runKwh('wasmachine'), 2.0);

      // The active setup plans exactly as before.
      _expectSameContext(active.planContext(), ctxBefore);
      _expectSamePlan(planDay(active, byDay, day).plan, before.plan);
      expect(active.planContext().runKwh('wasmachine'), 0.5);
      expect(active.planContext().runKwh('wasdroger'),
          closeTo(dryerLabelKwhEnabled ? kCondenserDryerLabelKwh : 1.6, 1e-9));
      // And its own appliance keeps its name in every text.
      expect(S.applianceName('eigen_1'), 'Pomp');
    });
  });
}
