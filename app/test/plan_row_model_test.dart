// Review 5, §8.8: the rules of a row on Today's plan, as data
// (ui/today/plan_row_model.dart), table-tested without building widgets.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/day_skips.dart' show SkipKind;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart' show RunStatus;

const _zone = 'Europe/Amsterdam';

DateTime _at(int h, [int m = 0]) => placeToUtc(DateTime(2027, 6, 15, h, m));

/// A sunny day: washer (ready-in timer) at 11:00, dishwasher (ready-in) at
/// 12:00, dryer (no timer) at 13:00.
DayPlan _plan({Appliance dryer = Appliance.dryer, PlannedRun? anchored}) {
  final runs = [
    PlannedRun(appliance: Appliance.washer, startUtc: _at(11)),
    PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(12)),
    PlannedRun(appliance: dryer, startUtc: _at(13)),
  ];
  return DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: _at(10),
    windowEndUtc: _at(17),
    maxSurplusKw: 3,
    runs: runs,
    anchoredRun: anchored,
  );
}

PlanRows _rows(DayPlan plan, DateTime nowUtc,
        {bool today = true,
        Map<String, DateTime?> started = const {},
        Map<String, SkipKind> skipped = const {},
        DateTime? anchorUtc,
        bool timerUnknown = false,
        String? heroId}) =>
    PlanRows.of(
        plan: plan,
        runs: runViews(plan, nowUtc,
            started: {for (final id in skipped.keys) id: null, ...started}),
        nowUtc: nowUtc,
        today: today,
        started: started,
        skipped: skipped,
        anchorUtc: anchorUtc,
        timerUnknown: timerUnknown,
        heroId: heroId);

PlanRowModel _row(PlanRows rows, String id) =>
    rows.rows.firstWhere((r) => r.applianceId == id);

void main() {
  setUp(() {
    usePlaceZone(_zone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('a morning plan: timers to set, one loud chip, the dryer at a time',
      () {
    final rows = _rows(_plan(), _at(8));
    final washer = _row(rows, 'wasmachine');
    expect(washer.action, PlanRowAction.instruction);
    expect(washer.timer, isTrue);
    expect(washer.status, RunStatus.now);
    expect(washer.loud, isTrue);
    expect(washer.line, S.zetTimerOp(S.uren(washer.view.instr.delay!)));
    expect(washer.startLine, contains(clockAt(washer.view.readyUtc)));
    expect(washer.time, isNull, reason: 'a timer: no clock time leads');
    expect(washer.button, isTrue);
    expect(washer.skipMenu, isTrue);
    expect(washer.why, isTrue);
    // The screen never shouts twice.
    final dish = _row(rows, 'vaatwasser');
    expect(dish.status, RunStatus.now);
    expect(dish.loud, isFalse);
    // No timer: switched on at a clock time, which leads the row.
    final dryer = _row(rows, 'wasdroger');
    expect(dryer.noTimer, isTrue);
    expect(dryer.timer, isFalse);
    expect(dryer.status, RunStatus.later);
    expect(dryer.time, hhmm(placeTime(dryer.view.shownStartUtc)));
    expect(dryer.line, S.startOm(hhmm(placeTime(dryer.view.shownStartUtc))));
    expect(dryer.startLine, isNull);
    expect(rows.morningNote, isFalse);
  });

  test('logged and skipped rows calm down', () {
    final rows = _rows(_plan(), _at(9), started: {
      'wasmachine': _at(9)
    }, skipped: {
      'vaatwasser': SkipKind.notToday
    });
    final washer = _row(rows, 'wasmachine');
    expect(washer.logged, isTrue);
    expect(washer.action, PlanRowAction.logged);
    expect(washer.status, RunStatus.logged);
    expect(washer.loggedTimer, isFalse, reason: 'marked at its start');
    expect(washer.skipMenu, isFalse);
    expect(washer.why, isFalse);
    expect(washer.startLine, isNull);
    final dish = _row(rows, 'vaatwasser');
    expect(dish.skip, SkipKind.notToday);
    expect(dish.action, PlanRowAction.skipped);
    expect(dish.status, RunStatus.skipped);
    expect(dish.button, isFalse);
    expect(dish.undo, isTrue);
    expect(dish.why, isFalse);
  });

  test('another day\'s tab: no logging, no chips, no buttons', () {
    final rows =
        _rows(_plan(), _at(8), today: false, started: {'wasmachine': _at(8)});
    final washer = _row(rows, 'wasmachine');
    expect(washer.logged, isFalse);
    expect(washer.status, RunStatus.later);
    expect(washer.loud, isFalse);
    expect(washer.button, isFalse);
    expect(washer.skipMenu, isFalse);
    expect(washer.undo, isFalse);
  });

  test('the day card says the act: the row keeps times and the button', () {
    final rows = _rows(_plan(), _at(8), heroId: 'wasmachine');
    final washer = _row(rows, 'wasmachine');
    expect(washer.action, PlanRowAction.hero);
    // Review 6, §25.4 (R3-D): the act small, with its time.
    expect(washer.heroLine ?? washer.startLine, isNotNull);
    expect(washer.button, isTrue);
  });

  test('timers not chosen yet: the start only', () {
    final rows = _rows(_plan(), _at(8), timerUnknown: true);
    final washer = _row(rows, 'wasmachine');
    expect(washer.action, PlanRowAction.startOnly);
    expect(washer.startLine, isNull);
    // Without a timer nothing is unknown.
    expect(_row(rows, 'wasdroger').action, PlanRowAction.instruction);
  });

  test('a run whose moment has passed reads so, without a button', () {
    final rows = _rows(_plan(), _at(18));
    for (final r in rows.rows) {
      expect(r.view.over, isTrue);
      expect(r.action, PlanRowAction.over);
      expect(r.status, RunStatus.over);
      // u2today (D67): the menu stays, to note a run started untapped.
      expect(r.skipMenu, isTrue);
      expect(r.why, isFalse);
      expect(r.loud, isFalse);
    }
  });

  test('the zonwekker\'s run says when it is done', () {
    final plan = _plan(
        anchored: PlannedRun(appliance: Appliance.washer, startUtc: _at(11)));
    final washerReady = _rows(plan, _at(8)).rows.first.view.readyUtc;
    final rows = _rows(plan, _at(8), anchorUtc: washerReady);
    final washer = _row(rows, 'wasmachine');
    expect(washer.homecoming, isTrue);
    expect(washer.line, endsWith(S.klaarRond(clockAt(washerReady))));
    expect(washer.startLine, S.startRond(hhmm(washer.startLocal)));
    expect(_row(rows, 'vaatwasser').homecoming, isFalse);
  });

  test('timers beyond reach the evening before: one note above the list', () {
    // Seen at 22:00 the day before: a 12-hour timer reaches none of them.
    const shortReach = Appliance(
        id: 'wasdroger',
        peakKw: 0.8,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 150),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 3));
    // Group P (round 4): every timer beyond reach (a 24-hour timer on
    // the washer could be set now, and then the note contradicts its
    // row: extra_v4p_reizen_test.dart).
    final base = _plan(dryer: shortReach);
    final plan = DayPlan(
        verdict: base.verdict,
        windowStartUtc: base.windowStartUtc,
        windowEndUtc: base.windowEndUtc,
        maxSurplusKw: base.maxSurplusKw,
        runs: [
          for (final r in base.runs)
            PlannedRun(
                appliance: Appliance(
                    id: r.appliance.id,
                    peakKw: r.appliance.peakKw,
                    programDuration: r.appliance.programDuration,
                    peakDuration: r.appliance.peakDuration,
                    timerKind: TimerKind.readyIn,
                    maxTimerAhead: const Duration(hours: 3)),
                startUtc: r.startUtc),
        ]);
    final now = placeToUtc(DateTime(2027, 6, 14, 22));
    final rows = _rows(plan, now);
    expect(rows.morningNote, isTrue);
    expect(rows.beyondCount, greaterThan(0));
    expect(rows.latestSettable, isNotNull);
    final dish = _row(rows, 'vaatwasser');
    expect(dish.view.instr.beyondTimerRange, isTrue);
    expect(dish.action, PlanRowAction.startOnly);
    expect(dish.startLine, isNull);
    // The dryer waits for its laundry: a clock time, no timer to set.
    expect(_row(rows, 'wasdroger').line, 'Start om 13:00');
  });
}
