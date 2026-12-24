// The dryer after a washing machine that runs late near the end of the
// sunny window (werklijst B2, 2 November 2026). Before the fix the dryer
// was held to its last start in the sun, also when that came before the
// washer was done: the plan showed "Wasdroger 14:00" next to "Wasmachine
// klaar 14:25", or kept the dryer on "start now" while the washer ran.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

DayPlan laundry({Appliance washer = Appliance.washer}) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: utc(8),
      windowEndUtc: utc(16),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: washer, startUtc: utc(8)),
        PlannedRun(appliance: Appliance.dryer, startUtc: utc(10, 30)),
      ],
    );

LateRun of(List<LateRun> runs, Appliance a) =>
    runs.firstWhere((r) => r.run.appliance.id == a.id);

/// When the washer, as its card says at [now], is done at the earliest.
DateTime washerReady(PlannedRun w, DateTime now) =>
    w.startUtc.isAfter(now) ? w.endUtc : readyAtUtc(w, timerInstruction(w, now), now);

/// When the dryer, as its card says at [now], starts.
DateTime dryerStart(PlannedRun d, DateTime now) =>
    d.startUtc.isAfter(now) ? d.startUtc : now;

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  test('washer switched on late at 12:30: no dryer before it is done', () {
    final now = utc(12, 30);
    final runs = staggeredRuns(laundry(), now);
    final washer = of(runs, Appliance.washer);
    final dryer = of(runs, Appliance.dryer);
    expect(washer.over, isFalse);
    // 12:30 + 1 h 52: "zet hem nu aan" (a25fix1, appliances-1), done at
    // 14:22.
    expect(washerReady(washer.run, now), utc(14, 22));
    // The dryer's last start that is still done in time is 14:00: before
    // the laundry is washed, so there is no dryer today.
    expect(dryer.over, isTrue);
  });

  test('washer marked started late: the dryer does not say "start now"',
      () {
    final now = utc(13, 30);
    final runs = staggeredRuns(laundry(), now,
        started: {Appliance.washer.id: utc(13, 30)});
    final dryer = of(runs, Appliance.dryer);
    expect(dryer.over || !dryerStart(dryer.run, now).isBefore(utc(15, 22)),
        isTrue);
    expect(dryer.over, isTrue);
  });

  test('a late washer that still leaves room keeps the dryer after it', () {
    // Ready at 13:52: the dryer at 14:00, as before.
    final runs = staggeredRuns(laundry(), utc(12));
    expect(of(runs, Appliance.dryer).over, isFalse);
    expect(of(runs, Appliance.dryer).run.startUtc, utc(14));
  });

  for (final kind in TimerKind.values) {
    test('every minute of the day, ${kind.name} washer: the timeline holds',
        () {
      final w = Appliance(
        id: Appliance.washer.id,
        peakKw: Appliance.washer.peakKw,
        programDuration: Appliance.washer.programDuration,
        peakDuration: Appliance.washer.peakDuration,
        timerKind: kind,
      );
      final plan = laundry(washer: w);
      for (var now = utc(7);
          now.isBefore(utc(17));
          now = now.add(const Duration(minutes: 5))) {
        for (final startedAt in <DateTime?>[null, now]) {
          final runs = staggeredRuns(plan, now,
              started: startedAt == null ? const {} : {w.id: startedAt});
          final washer = of(runs, w);
          final dryer = of(runs, Appliance.dryer);
          if (washer.over || dryer.over) continue;
          final ready = startedAt == null
              ? washerReady(washer.run, now)
              : washer.run.endUtc;
          expect(dryerStart(dryer.run, now).isBefore(ready), isFalse,
              reason: 'now ${now.toIso8601String()}, started $startedAt: '
                  'dryer ${dryer.run.startUtc} before washer ready $ready');
          // And the dryer is still done in time (the planner's rule).
          expect(
              dryerStart(dryer.run, now)
                  .add(Appliance.dryer.programDuration)
                  .isAfter(utc(16, 30)),
              isFalse,
              reason: 'now $now: dryer ends after the sun');
        }
      }
    });
  }
}
