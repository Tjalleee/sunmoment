// Review-N1907 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('Review-N1907: a reading counts up to exactly 36 h, not later and not '
      'from the future', () {
    const b = Battery(capacityKwh: 10, usablePct: 90);
    final at = DateTime.utc(2027, 6, 10, 18);
    expect(batteryLevel(b, 80, at, at)!.kwh, closeTo(7, 1e-9));
    expect(batteryLevel(b, 80, at, at.add(kBatteryLevelValidFor)), isNotNull);
    expect(
        batteryLevel(b, 80, at,
            at.add(kBatteryLevelValidFor + const Duration(seconds: 1))),
        isNull);
    expect(batteryLevel(b, 80, at, at.subtract(const Duration(minutes: 1))),
        isNull);
  });

  test('Review-N1900: a day without a forecast ends the reckoning', () {
    BatteryDayInput dayOf(DateTime d, {bool forecast = true}) {
      final steps = <WeatherStep>[];
      final ac = <double>[];
      if (forecast) {
        for (var h = 0; h < 24; h++) {
          steps.add(WeatherStep(
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
              duration: const Duration(hours: 1),
              ghi: 0, dni: 0, dhi: 0, temperatureC: 15, windMs: 2));
          ac.add(h >= 10 && h < 16 ? 2.0 : 0.0);
        }
      }
      return (
        day: d,
        steps: steps,
        acKw: ac,
        plan: const DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: []),
        someoneHome: true,
        homeEvening: true,
      );
    }

    const b = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
    final out = planHomeBattery(b, [
      dayOf(DateTime(2027, 6, 10)),
      dayOf(DateTime(2027, 6, 11), forecast: false),
      dayOf(DateTime(2027, 6, 12)),
    ]);
    expect(out, hasLength(3));
    expect(out[0], isNotNull);
    expect(out[0]!.endKwh, inInclusiveRange(0.0, b.usableKwh));
    expect(out[1], isNull);
    expect(out[2], isNull);
  });

}
