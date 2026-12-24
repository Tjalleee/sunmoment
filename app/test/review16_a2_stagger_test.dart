// Review 16 A2 (15 November 2026): a late run that was not tapped made the
// next run move half an hour later during its heating phase and then jump
// back (dishwasher 10:00, washing machine 10:30: 11:00 from 10:08 to 10:23,
// then 10:30 again). Swept minute by minute, for every timer type: the
// washing machine's time may only move one way.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';

Appliance _as(Appliance base, TimerKind k) => Appliance(
      id: base.id,
      peakKw: base.peakKw,
      programDuration: base.programDuration,
      peakDuration: base.peakDuration,
      timerKind: k,
    );

DateTime _at(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  for (final k in TimerKind.values) {
    test('washing machine after a late dishwasher never jumps back '
        '(${k.name})', () {
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(9),
        windowEndUtc: _at(16),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: _as(Appliance.dishwasher, k), startUtc: _at(10)),
          PlannedRun(
              appliance: _as(Appliance.washer, k), startUtc: _at(10, 30)),
        ],
      );
      DateTime? prev;
      var direction = 0;
      for (var now = _at(9, 50);
          !now.isAfter(_at(12));
          now = now.add(const Duration(minutes: 1))) {
        final runs = staggeredRuns(plan, now);
        final w = runs
            .firstWhere((r) => r.run.appliance.id == Appliance.washer.id)
            .run
            .startUtc;
        if (prev != null && w != prev) {
          final d = w.isAfter(prev) ? 1 : -1;
          expect(direction == 0 || direction == d, isTrue,
              reason: '${k.name} at $now: $prev -> $w moved back');
          direction = d;
        }
        prev = w;
      }
    });
  }

  test('the untapped late dishwasher leaves the washer at 10:30 '
      '(no timer)', () {
    final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(9),
      windowEndUtc: _at(16),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(
            appliance: _as(Appliance.dishwasher, TimerKind.none),
            startUtc: _at(10)),
        PlannedRun(
            appliance: _as(Appliance.washer, TimerKind.none),
            startUtc: _at(10, 30)),
      ],
    );
    for (final m in [1, 8, 15, 23, 24, 29]) {
      final w = staggeredRuns(plan, _at(10, m))
          .firstWhere((r) => r.run.appliance.id == Appliance.washer.id);
      expect(w.run.startUtc, _at(10, 30), reason: '10:$m');
    }
  });
}
