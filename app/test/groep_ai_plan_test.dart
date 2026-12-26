// Starts that ask for a person, the dryer after the wash, and runs that do
// not heat together: the plan on the sun, the price and the late advice.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';

final _day = DateTime(2027, 6, 15);

DateTime _at(int h, [int m = 0]) =>
    placeDateUtc(_day.year, _day.month, _day.day, h, m);

DayPlan _plan(int from, List<double> surplus, List<Appliance> apps,
    {bool home = true, int? homeAt}) {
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
      someoneHome: home,
      anchorEndUtc: homeAt == null ? null : _at(homeAt),
      capacityKw: 4.2,
      honest: true,
      afterSun: true);
}

void main() {
  // Also for the times below that are made before setUp runs.
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('a start by hand waits until people are up', () {
    // June, sun from 05:00.
    final strong = [2.5, 2.6, 2.6, 2.5, 2.0, 0.2];
    final hand = Appliance.washer.copyWith(timerKind: TimerKind.none);
    final p = _plan(5, strong, [hand]);
    for (final r in p.runs) {
      expect(r.startUtc.isBefore(_at(kAwakeFromHour)), isFalse);
    }
    expect(p.runs, isNotEmpty);
  });

  test('coming home to dry: the dryer after the wash, not before it', () {
    final dryer = Appliance.dryer
        .copyWith(timerKind: TimerKind.startIn, needsSomeoneHome: false);
    final washer = Appliance.washer.copyWith(timerKind: TimerKind.endTime);
    final p = _plan(9, List.filled(10, 2.8), [washer, dryer],
        home: false, homeAt: 15);
    final by = {for (final r in p.runs) r.appliance.id: r};
    expect(by.keys, containsAll([washer.id, dryer.id]));
    expect(
        by[dryer.id]!.startUtc.isBefore(washerDoneAt(by[washer.id]!)), isFalse);
  });

  group('a late run pushes the next', () {
    DayPlan day(List<PlannedRun> runs) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(10),
        windowEndUtc: _at(18),
        maxSurplusKw: 3,
        runs: runs);

    test('a small steady load does not', () {
      const charger = Appliance(
          id: 'eigen_1',
          peakKw: 0.2,
          programDuration: Duration(hours: 3),
          peakDuration: Duration(hours: 3));
      final p = day([
        PlannedRun(appliance: charger, startUtc: _at(10)),
        PlannedRun(appliance: Appliance.washer, startUtc: _at(12)),
      ]);
      // Switched on at 11:00 instead of 10:00.
      final late =
          staggeredRuns(p, _at(11, 5), started: {charger.id: _at(11)});
      expect(late.last.run.appliance.id, Appliance.washer.id);
      expect(late.last.run.startUtc, _at(12));
    });

    group('the dryer, after a wash marked as set', () {
      // The timer says done at 13:00: a start at 11:08, shown as 11:10.
      final set = Appliance.washer.copyWith(timerKind: TimerKind.endTime);
      final p = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _at(10),
          windowEndUtc: _at(15),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(appliance: set, startUtc: _at(11)),
            PlannedRun(appliance: Appliance.dryer, startUtc: _at(13)),
          ]);

      test('waits minutes: the shown start is only rounded', () {
        final r = staggeredRuns(p, _at(10),
            started: {set.id: _at(13).subtract(const Duration(minutes: 110))}).last;
        expect(r.over, isFalse);
        expect(r.run.startUtc, _at(13, 5));
      });

      test('really late: no dryer today, as before', () {
        final r = staggeredRuns(p, _at(12), started: {set.id: _at(11, 20)}).last;
        expect(r.over, isTrue);
      });
    });

    test('never past its own end time', () {
      // The washing machine heats for two hours and runs late; the dishwasher
      // must be done by 15:00.
      final dish =
          Appliance.dishwasher.copyWith(readyBy: const Duration(hours: 15));
      final last = _at(15).subtract(dish.programDuration);
      final plan = roundToHalfHour(last, up: false)
          .subtract(const Duration(minutes: 30));
      final p = day([
        PlannedRun(
            appliance: Appliance.washer.copyWith(
                peakDuration: const Duration(hours: 2),
                timerKind: TimerKind.none),
            startUtc: plan.subtract(const Duration(hours: 1))),
        PlannedRun(appliance: dish, startUtc: plan),
      ]);
      final now = plan.subtract(const Duration(minutes: 5));
      final r = staggeredRuns(p, now).last;
      expect(r.run.appliance.id, dish.id);
      expect(r.run.endUtc.isAfter(_at(15)), isFalse,
          reason: 'start ${r.run.startUtc}, planned $plan');
    });
  });

  test('a run on the price does not heat with a run in the sun', () {
    // The dishwasher is in the sun at midday; the washing machine found no
    // room and goes to the cheapest hours, which are the same ones.
    final dish = Appliance.dishwasher;
    final washer = Appliance.washer
        .copyWith(timerKind: TimerKind.endTime, peakDuration: const Duration(hours: 1));
    final sun = _plan(12, [2.6, 2.6, 2.6], [dish]);
    final dishAt = sun.runs.single.startUtc;
    final at = placeFields(dishAt).hour;
    final a = priceAdvice(
        hours: [
          for (var h = 0; h < 24; h++)
            PriceHour(
                startUtc: _at(h),
                endUtc: _at(h + 1),
                mean: h == at || h == at + 1 ? 10 : (h > 10 && h < 20 ? 14 : 90),
                rank: h > 10 && h < 20 ? PriceRank.cheap : PriceRank.normal)
        ],
        plan: DayPlan(
            verdict: sun.verdict,
            windowStartUtc: sun.windowStartUtc,
            windowEndUtc: sun.windowEndUtc,
            maxSurplusKw: sun.maxSurplusKw,
            runs: sun.runs,
            skipped: {washer.id: SkipReason.noRoom}),
        appliances: [dish, washer],
        day: _day,
        nowUtc: _at(8),
        isToday: true,
        someoneHome: true);
    final run = a.cheapest.firstWhere((r) => r.applianceIds.contains(washer.id));
    final apart = !run.startUtc.isBefore(dishAt.add(dish.peakDuration)) ||
        !dishAt.isBefore(run.startUtc.add(washer.peakDuration));
    expect(apart, isTrue, reason: '${run.startUtc} $dishAt');
  });
}
