// The day plan against the best plan there is: the dishwasher before a
// short window, the dryer when the wash must be done before the sun, runs
// that step over a cloudy hour, and a grey day's laundry.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';

final _day = DateTime(2027, 4, 20);

DateTime _at(int h, [int m = 0]) =>
    placeDateUtc(_day.year, _day.month, _day.day, h, m);

/// A day with [surplus] kW above the base load from [from] o'clock on.
DayPlan _plan(int from, List<double> surplus, List<Appliance> apps,
    {PlanAnchor? keep, double capacity = 4.2}) {
  final ac = List<double>.filled(24, 0);
  for (final (i, v) in surplus.indexed) {
    ac[from + i] = v + 0.4;
  }
  return buildDayPlan(
      steps: [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 10,
              windMs: 3)
      ],
      acKw: ac,
      appliances: apps,
      someoneHome: true,
      capacityKw: capacity,
      honest: true,
      afterSun: true,
      earlyWashNotBefore: const Duration(hours: 7, minutes: 45),
      keep: keep);
}

Map<String, DateTime> _starts(DayPlan p) =>
    {for (final r in p.runs) r.appliance.id: r.startUtc};

void main() {
  final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);
  final dish = Appliance.dishwasher.copyWith(timerKind: TimerKind.none);
  const dryer = Appliance.dryer;

  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('a short morning: the dishwasher first, so the dryer gets the sun', () {
    final p = _plan(8, [0.4, 1.0, 1.8, 2.5], [dish, dryer]);
    final s = _starts(p);
    expect(s.keys, containsAll([dish.id, dryer.id]));
    expect(s[dish.id]!.isBefore(p.windowStartUtc!), isTrue);
    expect(p.beforeSun, {dish.id});
    expect(s[dryer.id]!.isBefore(_at(9, 30)), isFalse);
    // Never two machines heating together.
    expect(
        s[dryer.id]!
            .isBefore(nextStartAfter(PlannedRun(appliance: dish, startUtc: s[dish.id]!))),
        isFalse);
  });

  group('the wash must be done before the sun', () {
    const strong = [1.6, 2.6, 2.8, 2.8, 2.6, 1.8];

    test('it can still be washed first: washing early, drying in the sun', () {
      final p = _plan(
          12, strong, [washer.copyWith(readyBy: const Duration(hours: 11)), dryer]);
      final s = _starts(p);
      expect(s.keys, containsAll([washer.id, dryer.id]));
      expect(s[washer.id]!.add(washer.programDuration).isAfter(_at(11)), isFalse);
      expect(
          s[dryer.id]!.isAfter(washerDoneAt(
                  PlannedRun(appliance: washer, startUtc: s[washer.id]!))
              .add(kMaxWetLaundryWait)),
          isFalse);
    });

    test('no time for that: the dryer still gets the sun, after it', () {
      final p = _plan(
          12, strong, [washer.copyWith(readyBy: const Duration(hours: 9)), dryer]);
      expect(_starts(p).keys, [dryer.id]);
      expect(p.skipped, {washer.id: SkipReason.noRoom});
      expect(p.savedKwhOf(dryer.id, p.runs.single.startUtc), greaterThan(1.0));
    });

    test('an end time in the sun: never dried before it', () {
      final p = _plan(13, strong,
          [washer.copyWith(readyBy: const Duration(hours: 14)), dryer, dish]);
      final s = _starts(p);
      expect(s, contains(dryer.id));
      final wash = s[washer.id];
      expect(
          s[dryer.id]!.isBefore(wash == null
              ? _at(14)
              : washerDoneAt(PlannedRun(appliance: washer, startUtc: wash))),
          isFalse);
    });

    test('and that moment stays when the forecast moves a little', () {
      final apps = [
        washer.copyWith(readyBy: const Duration(hours: 9)),
        dryer,
      ];
      final first = _plan(12, strong, apps);
      final again = _plan(12, [1.6, 2.5, 2.7, 2.85, 2.7, 1.8], apps,
          keep: PlanAnchor.of(first));
      expect(_starts(again), _starts(first));
    });
  });

  test('two runs in the window: as good as the best pair of starts', () {
    for (final sky in const [
      [2.4, 2.4, 1.2, 2.4, 2.4, 2.4],
      [1.6, 1.3, 1.3, 2.6, 2.6, 2.6, 1.5],
      [2.6, 1.4, 2.6, 1.4, 2.6, 1.4, 2.6],
      [1.4, 1.4, 1.4, 1.4, 2.6, 2.6],
    ]) {
      final p = _plan(9, sky, [washer, dish], capacity: 3.2);
      double covered(List<PlannedRun> l) => l.fold(
          0.0,
          (a, r) =>
              a +
              sunShareAfter(r.appliance, r.startUtc, p.gain!.sun,
                      earlierRuns(l, r.appliance.id, r.startUtc),
                      refit: true) *
                  planRunKwh(r.appliance));
      final from = p.windowStartUtc!, to = p.windowEndUtc!;
      const half = Duration(minutes: 30);
      var best = 0.0;
      for (var w = from; w.isBefore(to); w = w.add(half)) {
        for (var d = from; d.isBefore(to); d = d.add(half)) {
          final a = PlannedRun(appliance: washer, startUtc: w);
          final b = PlannedRun(appliance: dish, startUtc: d);
          final l = w.isBefore(d) ? [a, b] : [b, a];
          if (l[1].startUtc.isBefore(nextStartAfter(l[0]))) continue;
          final got = covered(l);
          if (got > best) best = got;
        }
      }
      expect(covered(p.runs), greaterThan(best - 0.06), reason: '$sky');
    }
  });

  test('a grey day: the wash goes early when the dryer then gets the best hour',
      () {
    final p = _plan(
        9, [0.2, 0.3, 0.45, 0.6, 0.6, 0.45, 0.2], [washer, dryer],
        capacity: 12);
    expect(p.windowStartUtc, isNull);
    final s = {for (final r in p.greyRuns) r.appliance.id: r.startUtc};
    expect(s.keys, containsAll([washer.id, dryer.id]));
    expect(
        s[dryer.id]!.isBefore(washerDoneAt(
            PlannedRun(appliance: washer, startUtc: s[washer.id]!))),
        isFalse);
  });

  test('a grey moment around the limit does not come and go', () {
    // The sun covers the dryer for a little under 30% at best.
    DayPlan day(double f, {PlanAnchor? keep}) => _plan(
        10, [for (final v in const [0.3, 0.45, 0.45, 0.3]) v * f], [dryer],
        capacity: 12, keep: keep);
    double? f;
    var seen = false;
    for (var x = 4.0; x > 0.3; x -= 0.02) {
      if (day(x).greyRuns.isNotEmpty) {
        seen = true;
      } else if (seen) {
        f = x;
        break;
      }
    }
    final shown = day(f! + 0.02);
    expect(shown.greyRuns, hasLength(1));
    final again = day(f, keep: PlanAnchor.of(shown));
    expect(again.greyRuns.single.startUtc, shown.greyRuns.single.startUtc);
    // Clearly less sun: gone.
    expect(day(f * 0.7, keep: PlanAnchor.of(shown)).greyRuns, isEmpty);
  });

  test('a run moved into the window is no run before the sun', () {
    final p = _plan(8, [0.4, 1.0, 1.8, 2.5], [dish, dryer]);
    expect(p.beforeSun, {dish.id});
    final moved = p.withRuns([
      for (final r in p.runs)
        PlannedRun(
            appliance: r.appliance,
            startUtc: r.startUtc.add(const Duration(hours: 2)))
    ]);
    expect(moved.beforeSun, isEmpty);
    expect(p.withRuns(p.runs).beforeSun, {dish.id});
  });
}
