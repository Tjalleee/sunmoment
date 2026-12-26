// A run that starts as people get up tomorrow, beyond the timer's reach:
// switched on by hand, in the row, the plan and the messages alike.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show cheapRowLine;

DateTime _at(int d, int h, [int m = 0]) => placeDateUtc(2027, 6, d, h, m);

void main() {
  // Also for the times below that are made before setUp runs.
  usePlaceZone('Europe/Amsterdam');
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  final a = Appliance.dishwasher.copyWith(
      timerKind: TimerKind.startIn, maxTimerAhead: const Duration(hours: 9));
  final now = _at(15, 20);
  DayPlan plan(DateTime start) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: start,
      windowEndUtc: _at(16, 15),
      maxSurplusKw: 3,
      runs: [PlannedRun(appliance: a, startUtc: start)]);
  Settings settings() => Settings(
      placeName: 'Utrecht', lat: 52.1, lon: 5.1, timersConfirmed: true);

  test('starts at 07:00, settable from 22:00 tonight: the timer', () {
    final near = _at(16, 7);
    final v = runViews(plan(near), now).single;
    expect(v.settableFromUtc, _at(15, 22));
    expect(handStartInMorning(v.settableFromUtc!, near, now), isFalse);
  });

  group('settable only in the night', () {
    final short = a.copyWith(maxTimerAhead: const Duration(hours: 3));
    DayPlan p(DateTime start) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: start,
        windowEndUtc: _at(16, 15),
        maxSurplusKw: 3,
        runs: [PlannedRun(appliance: short, startUtc: start)]);

    test('every language: switch it on, nothing about the timer', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final act = S.avondStartOm(S.applianceName(short.id), '07:00');
        expect(cheapRowLine(settings(), short, _at(16, 7),
                isToday: true, nowUtc: now).line,
            S.aiMorgenAan('07:00'), reason: '$l');
        expect(buildEveningMessage(p(_at(16, 7)), now)!.body, contains(act),
            reason: '$l');
        expect(S.aiMorgenAan('07:00'), contains('07:00'), reason: '$l');
        expect(act.toLowerCase(),
            endsWith(S.aiMorgenAan('07:00').toLowerCase()), reason: '$l');
      }
    });

    test('the plan row: no note about the timer, no second start line', () {
      final d = p(_at(16, 7));
      final rows = PlanRows.of(
          plan: d, runs: runViews(d, now), nowUtc: now, today: false);
      expect(rows.morningNote, isFalse);
      expect(rows.rows.single.action, PlanRowAction.beyondRange);
      expect(rows.rows.single.startLine, isNull);
    });

    test('a start later in the morning keeps the timer', () {
      expect(cheapRowLine(settings(), short, _at(16, 9),
              isToday: true, nowUtc: now).line,
          S.timerMorgenochtend);
      final d = p(_at(16, 9));
      expect(
          PlanRows.of(plan: d, runs: runViews(d, now), nowUtc: now, today: false)
              .morningNote,
          isTrue);
    });
  });
}
