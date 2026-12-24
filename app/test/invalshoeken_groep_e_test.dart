// Cycle 3, group E (angles 41–50: quality and process), 16 November 2026
// (internal notes).
//
// Angle 41, mutation testing: small bugs were put into lib/core one at a
// time (a copy of the app, never the tree) and the related tests run. Each
// test below kills a mutant that SURVIVED: the mutation is named in the
// test, and the test fails with it in place. The rest guard behaviour the
// mutants showed was not pinned down by any test.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_e_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measured_sun.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/day_prices.dart';

void main() {
  group('41 mutation survivors, now killed', () {
    // M04: max(1, 7 ~/ perWeek) → max(2, …). Four or more runs a week
    // compete over one day each, not two.
    test('nudge horizon: a week divided by the rhythm, at least one day', () {
      expect(nudgeHorizonDays(0), 7);
      expect(nudgeHorizonDays(1), 7);
      expect(nudgeHorizonDays(2), 3);
      expect(nudgeHorizonDays(3), 2);
      expect(nudgeHorizonDays(4), 1);
      expect(nudgeHorizonDays(7), 1);
    });

    // M07: learned >= standard - 1 → learned >= standard. A learned
    // rhythm one below the default is the user's own, not "few taps".
    test('a learned rhythm one below the default counts as learned', () {
      final today = DateTime(2026, 11, 16); // a Monday
      final entries = <String>[
        for (final monday in [
          DateTime(2026, 11, 9),
          DateTime(2026, 11, 2),
          DateTime(2026, 10, 26),
        ]) ...[
          '${isoDay(monday)}|wasmachine',
          '${isoDay(monday.add(const Duration(days: 3)))}|wasmachine',
        ],
      ];
      expect(defaultRunsPerWeek('wasmachine'), 3);
      expect(learnedPerWeek(entries, today, 'wasmachine'), 2);
      final h = weeklyHabits(entries, today, ['wasmachine'], {})['wasmachine']!;
      expect(h.source, HabitSource.learned);
      expect(h.perWeek, 2);
      // Two below the default: mostly few taps, the default stays.
      final one = <String>[
        for (final monday in [
          DateTime(2026, 11, 9),
          DateTime(2026, 11, 2),
          DateTime(2026, 10, 26),
        ])
          '${isoDay(monday)}|wasmachine',
      ];
      final h1 = weeklyHabits(one, today, ['wasmachine'], {})['wasmachine']!;
      expect(h1.source, HabitSource.standard);
      expect(h1.perWeek, 3);
    });

    // M08: (kwh / kw * 4).ceil() → .round(). A charge of 5.4 quarters
    // needs six: rounding down leaves the car short.
    test('charging time is rounded UP to whole quarters', () {
      expect(evChargeTime(10, 7.4), const Duration(minutes: 105));
      expect(evChargeTime(10, 10), const Duration(minutes: 75));
      expect(evChargeTime(9, 10), const Duration(hours: 1));
      expect(evChargeTime(0, 7.4), Duration.zero);
      expect(evChargeTime(10, 0), Duration.zero);
    });

    // M12: gap > kMeasureMaxGap → gap >= kMeasureMaxGap. Two readings
    // exactly two minutes apart are joined ("further apart than this").
    test('readings exactly kMeasureMaxGap apart are still joined', () {
      final t0 = DateTime.utc(2026, 7, 1, 10);
      LiveReading r(DateTime at) =>
          LiveReading(at: at, source: 'test', pvW: 2000, gridW: -500);
      final a = r(t0), b = r(t0.add(kMeasureMaxGap));
      final wh = ownSunWh(a, b, t0, t0.add(const Duration(hours: 1)));
      expect(wh, closeTo(1500 * 2 / 60, 1e-9));
      final c = r(t0.add(kMeasureMaxGap + const Duration(seconds: 1)));
      expect(ownSunWh(a, c, t0, t0.add(const Duration(hours: 1))), 0);
    });

    // M16: hi - lo < kFlatDaySpread → <=. A spread of exactly 5 EUR/MWh is
    // not "below" it: the day has cheap and dear hours.
    test('a spread of exactly kFlatDaySpread is not a flat day', () {
      final start = placeToUtc(DateTime(2026, 11, 17));
      final p = DayPrices(
          zone: 'DE-LU',
          day: '2026-11-17',
          startUtc: start,
          step: const Duration(hours: 1),
          prices: [
            for (var i = 0; i < 24; i++) i < 12 ? 100.0 : 100.0 + kFlatDaySpread
          ]);
      final h = rankHours(p);
      expect(h.where((x) => x.rank == PriceRank.cheap), hasLength(12));
      expect(h.where((x) => x.rank == PriceRank.expensive), hasLength(12));
      // Just below: flat, every hour normal.
      final q = DayPrices(
          zone: 'DE-LU',
          day: '2026-11-17',
          startUtc: start,
          step: const Duration(hours: 1),
          prices: [
            for (var i = 0; i < 24; i++)
              i < 12 ? 100.0 : 100.0 + kFlatDaySpread - 0.01
          ]);
      expect(rankHours(q).every((x) => x.rank == PriceRank.normal), isTrue);
    });

    // M17: _weekend: saturday || sunday → saturday only. Own hours with
    // "the whole weekend is cheap" were dear all Sunday.
    test('own hours: the whole weekend is cheap, Sunday too', () {
      const t = TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)], weekendCheap: true);
      expect(t.bandAt(DateTime(2026, 11, 21, 12)), Band.offPeak); // Saturday
      expect(t.bandAt(DateTime(2026, 11, 22, 12)), Band.offPeak); // Sunday
      expect(t.bandAt(DateTime(2026, 11, 23, 12)), Band.peak); // Monday
      expect(t.bandAt(DateTime(2026, 11, 23, 23, 30)), Band.offPeak);
      const noWeekend = TariffSchedule(blocks: [HourBlock(23 * 60, 7 * 60)]);
      expect(noWeekend.bandAt(DateTime(2026, 11, 22, 12)), Band.peak);
    });

    // M22: the cells' temperature coefficient 0.35 %/K → 0.45 %/K. The
    // older guard (40 °C gives 85–95 % of 15 °C) let both through.
    test('the cells lose 0.35 % of rated power per degree', () {
      const plane = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4);
      const system = PvSystem(planes: [plane]);
      final noon = DateTime.utc(2027, 6, 21, 11, 30);
      final sun = solarPosition(noon, 52.1, 5.1);
      final sp = erbsSplit(800, sun.zenithDeg);
      WeatherStep step(double c) => WeatherStep(
          startUtc: noon.subtract(const Duration(minutes: 30)),
          duration: const Duration(hours: 1),
          ghi: 800,
          dni: sp.dni,
          dhi: sp.dhi,
          temperatureC: c,
          windMs: 2);
      final poa = planeOfArrayIrradiance(
          ghi: 800,
          dni: sp.dni,
          dhi: sp.dhi,
          sun: sun,
          tiltDeg: plane.tiltDeg,
          planeAzimuthDeg: plane.azimuthDeg,
          dniExtra: extraterrestrialDni(noon));
      // kW per unit of the temperature factor, for this light.
      final unit =
          plane.kwp * poa / 1000 * system.systemEfficiency * system.calibration;
      final perDegree =
          (acPowerKw(system, step(10), sun) - acPowerKw(system, step(30), sun)) /
              20 /
              unit;
      expect(perDegree, closeTo(0.0035, 0.0001));
      expect(max(poa, 0), greaterThan(500));
    });

    // M34: max(0.0, p - base) → p - base. Surplus below the base load is
    // no surplus: Today, the flex card and the controller add it up.
    test('surplus is never negative', () {
      expect(surplusSeries([0.1, 0.4, 2.0], someoneHome: true),
          [0.0, 0.0, closeTo(1.6, 1e-9)]);
      expect(surplusSeries([0.5], someoneHome: true, heatingKw: 1.0), [0.0]);
    });

    // M26 / M36: the window is the longest stretch at or above 60 % of
    // the day's best (design §6), not 50 %, on both yardsticks.
    group('the window rule: 60 % of the day\'s peak', () {
      final day = DateTime.utc(2026, 6, 10);
      List<WeatherStep> steps() => [
            for (var h = 0; h < 24; h++)
              WeatherStep(
                  startUtc: day.add(Duration(hours: h)),
                  duration: const Duration(hours: 1),
                  ghi: h >= 6 && h < 20 ? 400 : 0,
                  dni: 0,
                  dhi: 0,
                  temperatureC: 20,
                  windMs: 2),
          ];
      List<double> ac(List<double> from8) => [
            for (var h = 0; h < 24; h++)
              h >= 8 && h < 8 + from8.length ? from8[h - 8] : 0.0,
          ];
      setUp(() => usePlaceZone('UTC'));
      tearDown(() => usePlaceZone(null));

      test('on surplus (no rated power known)', () {
        // Surplus (ac − 0.4) 0.3 … 2.0 … 0.3: 60 % of 2.0 is 1.2, so the
        // hours at 1.1 stay out (at 50 % they would be in).
        final p = buildDayPlan(
            steps: steps(),
            acKw: ac([0.7, 1.0, 1.5, 1.8, 2.4, 2.4, 1.8, 1.5, 1.0, 0.7]),
            appliances: const [],
            someoneHome: true);
        expect(p.windowStartUtc, DateTime.utc(2026, 6, 10, 11));
        expect(p.windowEndUtc, DateTime.utc(2026, 6, 10, 15));
      });

      test('on production (rated power known)', () {
        // floor 0.4 + 60 % of (2.4 − 0.4) = 1.6.
        final p = buildDayPlan(
            steps: steps(),
            acKw: ac([0.7, 1.0, 1.4, 1.8, 2.4, 2.4, 1.8, 1.4, 1.0, 0.7]),
            appliances: const [],
            someoneHome: true,
            capacityKw: 4.0);
        expect(p.windowStartUtc, DateTime.utc(2026, 6, 10, 11));
        expect(p.windowEndUtc, DateTime.utc(2026, 6, 10, 15));
      });
    });
  });
}
