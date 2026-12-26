// A plan on the price: the messages and the widget (runViews) give the same
// start and act as the rows on Today, which show the plan itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/run_clock.dart' show cheapRunAsSet, runClock;
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show cheapRowLine;

DateTime at(int h, [int m = 0]) => placeDateUtc(2027, 12, 14, h, m);

void main() {
  Settings home() => Settings(
      placeName: 'Aarhus',
      lat: 56.2,
      lon: 10.2,
      applianceIds: {'wasmachine', 'vaatwasser'},
      washerTimerKind: TimerKind.readyIn,
      washerTimerStepMinutes: 180,
      washerProgramMinutes: 200,
      dishwasherTimerKind: TimerKind.startIn,
      dishwasherTimerStepMinutes: 180,
      dishwasherProgramMinutes: 240)
    ..timersConfirmed = true;

  PricePlan plan(Settings s, Map<String, DateTime> starts) => PricePlan(runs: [
        for (final a in s.toAppliances())
          if (starts[a.id] case final t?)
            CheapRun([a.id], t, t.add(a.programDuration))
      ], cheapWindow: (fromUtc: at(8), toUtc: at(18)));

  test('coarse timers: the same start as the row, not hours later', () {
    final s = home(), now = at(7, 30);
    final starts = {'wasmachine': at(8), 'vaatwasser': at(10)};
    final views = runViews(pricePlanAsDay(plan(s, starts), s), now);
    expect(views, hasLength(2));
    for (final v in views) {
      expect(v.run.startUtc, starts[v.applianceId]);
      final a = s.toAppliances().firstWhere((a) => a.id == v.applianceId);
      final row =
          cheapRowLine(s, a, starts[a.id]!, isToday: true, nowUtc: now);
      expect(runClock(v, nowUtc: now, unknownTimer: false).startUtc,
          row.shownUtc);
    }
  });

  test('an end-time timer for a run from now: its end time, as the row', () {
    final s = home()
      ..applianceIds = {'wasmachine'}
      ..washerTimerKind = TimerKind.endTime
      ..washerTimerStepMinutes = 60;
    final now = at(9, 30);
    final v = runViews(
            pricePlanAsDay(plan(s, {'wasmachine': at(9, 30)}), s), now)
        .single;
    expect(v.instr.startNow, isFalse);
    expect(v.instr.kind, TimerKind.endTime);
  });

  test('a late run still holds the next one back', () {
    final s = home()..washerTimerKind = TimerKind.none;
    final late = runViews(
        pricePlanAsDay(
            plan(s, {'wasmachine': at(8), 'vaatwasser': at(9, 30)}), s),
        at(9, 20),
        started: {'wasmachine': at(9, 20)});
    expect(late.last.run.startUtc.isAfter(at(9, 30)), isTrue);
  });

  test('the cheapest moment in a message: the start the timer gives', () {
    for (final kind in TimerKind.values) {
      for (final step in [30, 60, 180]) {
        final s = home()
          ..applianceIds = {'wasmachine'}
          ..washerTimerKind = kind
          ..washerTimerStepMinutes = step;
        final a = s.toAppliances().single, now = at(7, 30);
        final r = CheapRun(['wasmachine'], at(10), at(10).add(a.programDuration));
        final row = cheapRowLine(s, a, r.startUtc, isToday: true, nowUtc: now);
        final m = cheapRunAsSet(r, s, now);
        expect(m.startUtc, row.shownUtc, reason: '$kind $step');
        expect(m.endUtc.difference(m.startUtc), a.programDuration);
      }
    }
    // Not only the planned start.
    final s = home();
    final a = s.toAppliances().firstWhere((a) => a.id == 'vaatwasser');
    final r = CheapRun([a.id], at(12), at(16));
    expect(cheapRunAsSet(r, s, at(7, 30)).startUtc, isNot(at(12)));
  });
}
