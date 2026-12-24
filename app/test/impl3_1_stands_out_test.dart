import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart' show DayVerdict;
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/ui/today/week_strip.dart';

DayOutlook _d(int i, double kwh) => DayOutlook(
      day: DateTime(2026, 12, 14 + i),
      index: i,
      hasForecast: true,
      verdict: DayVerdict.wisselend,
      blockKwh: kwh,
    );

void main() {
  test('no "meeste zon" when the sunniest day stays under the floor', () {
    final days = [_d(1, 0.10), _d(2, 0.12), _d(3, 0.20)];
    expect(WeekStrip.standsOut(days, floorKwh: 0.48), isNull);
    expect(WeekStrip.standsOut(days)?.index, 3);
  });
}
