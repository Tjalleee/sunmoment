// Effectiveness review of 6 November 2026
// (internal notes): a run counts on the own sun
// for at most what the panels can give it. A balcony set (2 × 430 Wp on
// 800 W) gives about 0.34 kW after the house's base load: never the 2 kW
// a washing machine heats with.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/settings.dart';

Settings roof() => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 10, yearlyKwh: 4000)
  ..wpPerPanel = 430
  ..someoneHome = true
  ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};

Settings balcony() => roof()
  ..panels = 2
  ..plugInSolar = true;

void main() {
  group('sunShareOf', () {
    test('enough power: the whole run', () {
      expect(
          sunShareOf(
              kwh: 0.65,
              peakKw: 2,
              peak: const Duration(minutes: 12),
              program: const Duration(minutes: 112),
              availKw: 3.3),
          1.0);
    });

    test('the heating is capped, the rest is not', () {
      // Heating 2 kW × 12 min = 0.4 kWh, of which 0.34/2 is covered; the
      // other 0.25 kWh (0.15 kW) is covered whole.
      final s = sunShareOf(
          kwh: 0.65,
          peakKw: 2,
          peak: const Duration(minutes: 12),
          program: const Duration(minutes: 112),
          availKw: 0.34);
      expect(s, closeTo((0.4 * 0.34 / 2 + 0.25) / 0.65, 1e-9));
    });

    test('no power left after the base load: nothing', () {
      expect(
          sunShareOf(
              kwh: 2,
              peakKw: 0.8,
              peak: const Duration(minutes: 150),
              program: const Duration(minutes: 150),
              availKw: -0.1),
          0.0);
    });
  });

  group('Settings sets the shares', () {
    test('a 4.3 kWp roof covers every run whole', () {
      final ctx = roof().planContext();
      expect(ctx.sunShares, isEmpty);
      expect(ctx.sunRunKwh('wasmachine'), 0.65);
    });

    test('a balcony set covers only a part', () {
      final s = balcony();
      final sunShares = s.planContext().sunShares;
      // 0.86 kWp × 0.86 = 0.74 kW (under the 800 W cap), minus 0.4 kW
      // base load with someone home.
      final avail = s.toPvSystem().ratedAcKw - baseLoadKw(someoneHome: true);
      expect(avail, closeTo(0.3396, 1e-3));
      expect(sunShares['wasmachine'], closeTo(0.49, 0.01));
      expect(sunShares['vaatwasser'], closeTo(0.29, 0.01));
      // The dryer of 1.2 kW (the label's 3.0 kWh over 150 minutes,
      // decision H1) gets a smaller part than one of 0.8 kW.
      expect(sunShares['wasdroger'],
          closeTo(dryerLabelKwhEnabled ? 0.28 : 0.42, 0.01));
      expect(s.planContext().sunRunKwh('wasmachine'), closeTo(0.32, 0.01));
    });

    test('the week card counts the capped kWh', () {
      final ctx = balcony().planContext();
      final sunShares = ctx.sunShares;
      final w = SunWeek.of(
          ['2026-11-04|wasmachine', '2026-11-04|wasdroger'],
          DateTime(2026, 11, 6),
          null,
          ctx);
      expect(w.runs, 2);
      expect(w.kwh,
          closeTo(
              0.65 * sunShares['wasmachine']! +
                  ctx.runKwh('wasdroger') * sunShares['wasdroger']!,
              1e-9));
      expect(w.kwh, lessThan(1.5));
    });

    test('with a home battery or off-grid the whole run counts', () {
      // R3-I: review 6, §1.45 (R3-B): a plug-in battery does not give the
      // heating power; only a home battery lifts the cap.
      expect((balcony()..battery = BatteryKind.plug).planContext().sunShares,
          isNotEmpty);
      expect((balcony()..battery = BatteryKind.home).planContext().sunShares,
          isEmpty);
      expect(
          (balcony()..offGrid = const OffGrid(batteryKwh: 5))
              .planContext()
              .sunShares,
          isEmpty);
    });

    test('a grid run (cheap hours) counts whole', () {
      expect(balcony().planContext().runKwh('wasmachine'), 0.65);
    });
  });
}
