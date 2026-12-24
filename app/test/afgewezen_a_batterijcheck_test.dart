// Afgewezen-A (herbeoordeling 18 Dec 2026): the battery check. kWh only;
// a range over the coming days; never money.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/battery_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/l10n/strings.dart';

BatteryDayInput _input(DateTime day, double kw) {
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
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (
    day: day,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: const [],
    ),
    someoneHome: true,
    homeEvening: true,
  );
}

void main() {
  final days = [
    _input(DateTime(2026, 6, 10), 4),
    _input(DateTime(2026, 6, 11), 4),
    _input(DateTime(2026, 6, 12), 0.2),
  ];

  test('a range over the days, never more than the battery holds', () {
    final r = batteryCheck(10, days)!;
    expect(r.days, 3);
    expect(r.low, lessThan(r.high));
    expect(r.high, greaterThan(0));
    // Never more than one full usable battery after both losses, plus
    // what it carried into the day.
    expect(r.high, lessThanOrEqualTo(2 * 10 * kBatteryCheckUsablePct / 100));
    expect(r.low, greaterThanOrEqualTo(0));
  });

  test('a larger battery never gives less', () {
    final small = batteryCheck(5, days)!;
    final large = batteryCheck(15, days)!;
    expect(large.high, greaterThanOrEqualTo(small.high - 1e-9));
  });

  test('no sun: nothing to store', () {
    final r = batteryCheck(10, [_input(DateTime(2026, 12, 20), 0)])!;
    expect(r.high, closeTo(0, 1e-9));
    expect(batteryCheck(10, const []), isNull);
    expect(batteryCheck(0, days), isNull);
  });

  test('the texts name no money and no payback figure, in every language',
      () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = S.batterijCheckUitkomst('10', '3,1', '7,4', 5);
      expect(t, contains('10'), reason: '$l');
      expect(t, contains('7,4'), reason: '$l');
      expect(t, isNot(contains('€')), reason: '$l');
      expect(S.batterijCheckUitleg, contains('89'), reason: '$l');
    }
  });
}
