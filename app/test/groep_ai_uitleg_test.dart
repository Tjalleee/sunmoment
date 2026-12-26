// "Waarom dit moment?" when the timer goes in steps of hours and cannot hit
// the best start: the sheet says why, and when setting it does.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/why_text.dart';

DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 6, 15, h, m);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  RunView view(DateTime now,
          {TimerKind kind = TimerKind.startIn, int step = 180, int start = 12}) =>
      runView(
          LateRun(
              PlannedRun(
                  appliance: Appliance.dishwasher.copyWith(
                      timerKind: kind, timerStep: Duration(minutes: step)),
                  startUtc: _at(start)),
              over: false),
          now);

  Settings known() =>
      Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12, timersConfirmed: true);

  test('says why it starts later, and when setting it hits the moment', () {
    // +6 h = 13:20; +3 h only fits at 09:00.
    final now = _at(7, 20);
    final d = timerStepShift(view(now), now)!;
    expect(d.realUtc, _at(13, 20));
    expect(d.setAtUtc, _at(9));
    final line = timerStepLine(known(), view(now), now)!.text;
    expect(line, contains('13:20'));
    expect(line, contains('12:00'));
    expect(line, contains('09:00'));
  });

  test('the moment named really gives the planned start', () {
    for (final kind in [TimerKind.startIn, TimerKind.readyIn]) {
      for (final step in [60, 180]) {
        for (var m = 0; m < 12 * 60; m += 7) {
          final now = _at(2, m);
          final d = timerStepShift(view(now, kind: kind, step: step, start: 15), now);
          final at = d?.setAtUtc;
          if (at == null) continue;
          expect(at.isAfter(now), isTrue);
          expect(placeFields(at).hour, inInclusiveRange(7, 21));
          final v = view(at, kind: kind, step: step, start: 15);
          expect(v.shownStartUtc, _at(15), reason: '$kind $step $now');
        }
      }
    }
  });

  test('no line when it fits, for half-hour steps, or no known timer', () {
    final now = _at(7, 20);
    expect(timerStepLine(known(), view(_at(9)), _at(9)), isNull);
    expect(timerStepLine(known(), view(now, step: 30), now), isNull);
    expect(timerStepLine(known(), view(now, kind: TimerKind.none), now), isNull);
    expect(timerStepLine(known(), view(now, kind: TimerKind.endTime), now), isNull);
    final unknown = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    if (timerUnknown(unknown)) {
      expect(timerStepLine(unknown, view(now), now), isNull);
    }
  });

  test('too far ahead, settable in the night: a clock time, one sentence', () {
    // Tomorrow 14:00, reach 12 hours: settable from 02:00, so 07:00.
    final a = Appliance.dishwasher.copyWith(
        timerKind: TimerKind.startIn, maxTimerAhead: const Duration(hours: 12));
    final start = placeDateUtc(2027, 6, 16, 14);
    final now = _at(20);
    final v = runView(
        LateRun(PlannedRun(appliance: a, startUtc: start), over: false), now);
    final sun = timerReachLine(v, now)!.text;
    final price = priceRunWhy(
            settings: known(),
            appliance: a,
            startUtc: start,
            nowUtc: now,
            isToday: true,
            schedule: null,
            hours: const [],
            washerPlanned: false)
        .lines
        .map((l) => l.text)
        .firstWhere((t) => t.contains(S.uren(const Duration(hours: 12))));
    for (final t in [sun, price]) {
      expect(t, contains('vanaf morgen 07:00.'));
      expect(t, isNot(contains('..')));
      expect(t, isNot(contains(S.timerMorgenochtend)));
    }
  });

  test('every language names the times', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = S.aiStapGevolg('13:20', '12:00');
      expect(t, contains('13:20'), reason: l.name);
      expect(t, contains('12:00'), reason: l.name);
      expect(S.aiStapPrecies('09:00'), contains('09:00'), reason: l.name);
    }
  });

  test('an abbreviated hour gives no double full stop in the timer help', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final e in timerBrandEntries) {
        for (final line in timerBrandLines(e)) {
          expect(line, isNot(matches(RegExp(r'(?<!\.)\.\.(?!\.)'))),
              reason: l.name);
        }
      }
    }
  });
}
