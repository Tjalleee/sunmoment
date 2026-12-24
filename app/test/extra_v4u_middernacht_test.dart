// Group U (ronde 4): the town's midnight as a moment comes from
// placeDateUtc, never from placeToUtc(DateTime(y, m, d)): that DateTime
// is on the phone's clock, and a phone whose clock skips midnight that
// day (Santiago on 6 September 2026, Havana, Asunción) made it 01:00.
// The roof's first hour then dropped out of the off-grid budget.
//
//   cd app && TZ=America/Santiago flutter test test/extra_v4u_middernacht_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  // Chile's summer time starts at midnight on 6 September 2026.
  final day = DateTime(2026, 9, 6);

  BudgetInput greyDay() {
    final steps = <WeatherStep>[];
    for (var h = 0; h < 24; h++) {
      steps.add(WeatherStep(
          startUtc: placeDateUtc(day.year, day.month, day.day, h),
          duration: const Duration(hours: 1),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 15,
          windMs: 2));
    }
    return BudgetInput(day, steps, List.filled(24, 0.0));
  }

  test('off-grid: the fixed use counts all 24 hours of the town\'s day', () {
    const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 2.4);
    final o = offGridOutlook(og, [greyDay()],
        // 22:00 the evening before, on the town's clock.
        nowUtc: placeDateUtc(2026, 9, 5, 22),
        kwhOf: (Appliance a) => 1);
    expect(o.days.single.baseKwh, closeTo(2.4, 1e-6));
  });

  test('the helper itself: midnight, also where the phone skips it', () {
    expect(placeDateUtc(2026, 9, 6), DateTime.utc(2026, 9, 5, 22));
  });
}
