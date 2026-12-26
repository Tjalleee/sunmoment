// The dryer's timer cannot be set before its laundry is in it: until the
// wash is done the dryer is a clock time on every surface.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime _at(int h, [int m = 0]) => placeToUtc(DateTime(2027, 6, 15, h, m));

void main() {
  // Also for the times below that are made before setUp runs.
  usePlaceZone('Europe/Amsterdam');
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  // The washer's timer reaches four hours only.
  final washer = Appliance.washer.copyWith(
      timerKind: TimerKind.readyIn, maxTimerAhead: const Duration(hours: 4));
  final dryer = Appliance.dryer.copyWith(
      timerKind: TimerKind.readyIn, maxTimerAhead: const Duration(hours: 24));
  final wash = PlannedRun(appliance: washer, startUtc: _at(11));
  final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(18),
      maxSurplusKw: 3,
      runs: [wash, PlannedRun(appliance: dryer, startUtc: _at(14))]);
  RunView dry(DateTime now, {Map<String, DateTime?> started = const {}}) =>
      runViews(plan, now, started: started)
          .firstWhere((v) => v.applianceId == dryer.id);

  test('before the wash is done: a clock time, never a timer to set', () {
    for (final now in [_at(6), _at(9), _at(11, 30), _at(12, 30)]) {
      final v = dry(now, started: {
        if (now.isAfter(_at(11))) washer.id: _at(11),
      });
      expect(v.instr.kind, TimerKind.none, reason: '$now');
      expect(asksTapNow(v), isFalse);
      expect(v.shownStartUtc, _at(14));
    }
  });

  test('the laundry is there: its timer again', () {
    final v = dry(wash.endUtc.add(const Duration(minutes: 1)),
        started: {washer.id: _at(11)});
    expect(v.instr.kind, TimerKind.readyIn);
  });

  test('the wash already done elsewhere ("Al gedaan"): its timer', () {
    expect(dry(_at(9), started: {washer.id: null}).instr.kind,
        TimerKind.readyIn);
  });

  test('the morning message does not start with the empty dryer', () {
    final m = buildMorningMessage(plan, _at(6))!;
    expect('${m.title} ${m.body}', isNot(contains('Wasdroger')));
    final all = morningBodyWithPlan(m.body, plan, _at(6));
    expect(all, contains('Wasdroger: start om 14:00'));
  });
}
