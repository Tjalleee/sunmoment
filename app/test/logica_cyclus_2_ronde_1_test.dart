// Logic cycle 2, round 1 (16 November 2026), core calculations:
// internal notes. One test per finding,
// each failing before its fix.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/week_ahead.dart';

/// One local day of hourly steps, [kw] from [from] up to [to] o'clock.
(List<WeatherStep>, List<double>) _day(DateTime day, double kw,
    {int from = 10, int to = 16}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= from && h < to ? kw : 0);
  }
  return (steps, ac);
}

DayOutlook _o(int i, double kwh) => DayOutlook(
      day: DateTime(2026, 12, 13 + i),
      index: i,
      hasForecast: true,
      verdict: DayVerdict.weinigZon,
      blockKwh: kwh,
      fromUtc: DateTime.utc(2026, 12, 13 + i, 10),
      toUtc: DateTime.utc(2026, 12, 13 + i, 12),
    );

void main() {
  group('1. a heavy dryer was planned before the washing machine', () {
    test('the dryer starts after the wash is done', () {
      final day = DateTime(2026, 6, 10);
      final (steps, ac) = _day(day, 4.0, from: 9, to: 17);
      // The user's own dryer: 3.5 kWh in 90 minutes, so 2.33 kW, more
      // than the washing machine's 2.0 kW (Settings._dryer).
      const dryer = Appliance(
        id: 'wasdroger',
        peakKw: 3.5 * 60 / 90,
        programDuration: Duration(minutes: 90),
        peakDuration: Duration(minutes: 90),
        needsSomeoneHome: true,
      );
      final plan = buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: const [Appliance.washer, dryer],
        someoneHome: true,
      );
      final w = plan.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      final d = plan.runs.where((r) => r.appliance.id == 'wasdroger');
      for (final r in d) {
        expect(r.startUtc.isBefore(w.endUtc), isFalse,
            reason: 'dryer ${r.startUtc} before the wash ends ${w.endUtc}');
      }
      expect(d, isNotEmpty);
    });
  });

  group('2. Sunday names a day Monday does not', () {
    test('weekBest only names a day bestAfter(1) names', () {
      // Sunday, Monday grey; Thursday (index 4) the only good day: too far
      // for Monday's "wacht tot" (kWaitMaxDays), so Sunday is quiet too.
      final w = WeekOutlook(days: [
        for (final (i, k) in [0.3, 0.3, 0.3, 0.3, 2.5, 0.3].indexed) _o(i, k),
      ], floorKwh: 0.5);
      expect(w.bestAfter(1), isNull);
      expect(w.weekBest(), isNull);
      // Within reach: both name Tuesday... and stand out from the week.
      final near = WeekOutlook(days: [
        for (final (i, k) in [0.3, 0.3, 2.5, 0.3, 0.3, 0.3].indexed) _o(i, k),
      ], floorKwh: 0.5);
      expect(near.weekBest()!.index, 2);
      expect(near.bestAfter(1)!.index, 2);
    });
  });

  group('3. a battery reading from before yesterday', () {
    test('starts yesterday, not an empty battery', () {
      const b = Battery(capacityKwh: 20, usablePct: 100, powerKw: 5);
      final today = DateTime(2026, 6, 10);
      final y = DateTime(2026, 6, 9);
      BatteryDayInput input(DateTime day, double kw) {
        final (steps, ac) = _day(day, kw);
        return (
          day: day,
          steps: steps,
          acKw: ac,
          plan: DayPlan(
            verdict: DayVerdict.weinigZon,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: const [],
          ),
          someoneHome: true, homeEvening: true,
        );
      }

      // Read at 23:00 the day before yesterday: 90%, 18 kWh; now 08:00
      // today (33 hours, still valid). Yesterday had no sun.
      final at = placeToUtc(DateTime(2026, 6, 8, 23));
      final now = placeToUtc(DateTime(2026, 6, 10, 8));
      final level = batteryLevel(b, 90, at, now)!;
      final days = planHomeBattery(b, [input(today, 0)],
          level: level, yesterday: input(y, 0));
      expect(days[0]!.startFrom, BatteryStart.level);
      // 18 kWh less a night and a day of the house (about 9.7 kWh with
      // the whole loss on the way out; tester gamma, 30 Nov 2026: with
      // kBatterySplitEfficiency only half the loss is on the way out).
      expect(days[0]!.startKwh,
          closeTo(18 - 9.7 * kBatteryRoundTrip / batteryOutEff, 0.3));
    });
  });
}
