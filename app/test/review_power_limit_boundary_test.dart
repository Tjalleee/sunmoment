// The limit itself does not warn, 0.01 kW less does; car and boiler in the
// same minutes add up. From an independent review, 24 December 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/power_limit.dart';

void main() {
  const plan = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: [],
  );
  final start = DateTime.utc(2027, 1, 1, 12);
  DateTime at(int minute) => start.add(Duration(minutes: minute));
  final ev = FlexAdvice(fromUtc: at(0), toUtc: at(4), amps: 10, kwh: 0);

  test('a peak exactly at the limit gives no warning', () {
    final peak = stackedPeak(plan, someoneHome: false, ev: ev,
        evPhases: 1, cc: 'NL')!;
    expect(overPowerLimit(plan, limitKw: peak.kw, someoneHome: false,
        ev: ev, evPhases: 1, cc: 'NL', stacked: false), isNull);
    expect(overPowerLimit(plan, limitKw: peak.kw - 0.01,
        someoneHome: false, ev: ev, evPhases: 1, cc: 'NL',
        stacked: false), isNotNull);
  });

  test('car and boiler at the same time go over the limit', () {
    expect(overPowerLimit(plan, limitKw: 3, someoneHome: false,
        ev: ev, evPhases: 1, cc: 'NL',
        boiler: (fromUtc: at(0), toUtc: at(4)), boilerKw: 2),
        isNotNull);
  });
}
