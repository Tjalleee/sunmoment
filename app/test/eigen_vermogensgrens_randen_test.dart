// Job 11 (own checks, 20 December 2026): edge cases of the power-limit
// warning (lib/core/power_limit.dart) with hand-made plans, so every
// number can be checked by hand.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/power_limit.dart';

final _t0 = DateTime.utc(2027, 6, 21, 10);
DateTime _at(int min) => _t0.add(Duration(minutes: min));

DayPlan _plan(List<PlannedRun> runs) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _t0,
      windowEndUtc: _at(8 * 60),
      maxSurplusKw: 5,
      runs: runs,
    );

PlannedRun _run(Appliance a, int min) =>
    PlannedRun(appliance: a, startUtc: _at(min));

void main() {
  final base = baseLoadKw(someoneHome: true);

  test('nothing planned: no peak and no warning', () {
    expect(stackedPeak(_plan([]), someoneHome: true), isNull);
    expect(overPowerLimit(_plan([]), limitKw: 0.1, someoneHome: true),
        isNull);
  });

  test('no usable limit (null, 0, negative, NaN): never a warning', () {
    final p = _plan([_run(Appliance.washer, 0), _run(Appliance.dishwasher, 5)]);
    for (final l in [null, 0.0, -3.0, double.nan]) {
      expect(overPowerLimit(p, limitKw: l, someoneHome: true), isNull,
          reason: '$l');
    }
  });

  test('two heating runs overlapping: their peaks add up, with the base load',
      () {
    final p = _plan([_run(Appliance.washer, 0), _run(Appliance.dishwasher, 10)]);
    final peak = stackedPeak(p, someoneHome: true, stacked: true)!;
    expect(peak.kw, closeTo(2.0 + 2.0 + base, 1e-9));
    expect(peak.atUtc, _at(10));
    expect(peak.ids, unorderedEquals(['wasmachine', 'vaatwasser']));
    expect(peak.car, isFalse);
  });

  test('exactly at the limit is no warning; just above is', () {
    final p = _plan([_run(Appliance.washer, 0), _run(Appliance.dishwasher, 10)]);
    final kw = 4.0 + base;
    expect(overPowerLimit(p, limitKw: kw, someoneHome: true), isNull);
    expect(overPowerLimit(p, limitKw: kw - 0.01, someoneHome: true),
        isNotNull);
  });

  test('a run after the other one heated: only the 0.15 kW tail stacks', () {
    // The washer heats 12 minutes; the dishwasher starts at minute 15.
    final p = _plan([_run(Appliance.washer, 0), _run(Appliance.dishwasher, 15)]);
    expect(stackedPeak(p, someoneHome: true, stacked: true), isNull,
        reason: 'the tail is below kSmallLoadKw, so nothing stacks');
    final any = stackedPeak(p, someoneHome: true)!;
    expect(any.kw, closeTo(2.0 + 0.15 + base, 1e-9));
  });

  test('a start on the 5-minute grid inside the other heating is caught', () {
    // The washer heats until minute 12; the dishwasher starts at 10 (on
    // the grid) and overlaps two minutes.
    final p = _plan([_run(Appliance.washer, 0), _run(Appliance.dishwasher, 10)]);
    expect(stackedPeak(p, someoneHome: true, stacked: true), isNotNull);
  });

  test('one heavy load alone: only without stacked', () {
    final p = _plan([_run(Appliance.washer, 0)]);
    expect(overPowerLimit(p, limitKw: 1, someoneHome: true), isNull);
    expect(
        overPowerLimit(p, limitKw: 1, someoneHome: true, stacked: false)!.kw,
        closeTo(2.0 + base, 1e-9));
  });

  test('a car window without its own current counts at the highest current',
      () {
    final ev = FlexAdvice(fromUtc: _at(0), toUtc: _at(60), kwh: 5);
    final p = _plan([_run(Appliance.washer, 0)]);
    final peak = stackedPeak(p,
        someoneHome: true, ev: ev, evPhases: 3, evMaxAmps: 16, stacked: true)!;
    expect(peak.kw, closeTo(2.0 + 16 * kEvKwPerAmpPhase * 3 + base, 1e-9));
    expect(peak.car, isTrue);
  });

  test('a car without phases is not counted', () {
    final ev = FlexAdvice(fromUtc: _at(0), toUtc: _at(60), amps: 16, kwh: 5);
    final p = _plan([_run(Appliance.washer, 0)]);
    expect(stackedPeak(p, someoneHome: true, ev: ev, stacked: true), isNull);
  });

  test('a second car without a current is not counted', () {
    final ev2 = FlexAdvice(fromUtc: _at(0), toUtc: _at(60), kwh: 5);
    final p = _plan([_run(Appliance.washer, 0)]);
    expect(
        stackedPeak(p,
            someoneHome: true, ev2: ev2, ev2Phases: 1, stacked: true),
        isNull);
  });
}
