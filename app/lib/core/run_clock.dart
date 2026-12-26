/// u1surf (C5, logic audit of 20 November 2026): the clock times shown
/// for one run outside Today's own row: the widget, "Deel met
/// huisgenoot", "Toevoegen aan agenda" and the price messages. One rule,
/// so that every surface gives the same start and finish as Today.
library;

import '../data/settings.dart' show Settings, timerUnknown;
import 'day_plan.dart';
import 'place_clock.dart';
import 'price_advice.dart' show CheapRun;
import 'run_view.dart';

/// Whether the act for [v] is a clock time because its timer is not known
/// (kernflow B1/B2): nobody answered the timer question yet
/// ([unknownAll], [timerUnknown]), or "Weet ik niet" for this machine
/// ([unknownIds]). The same rule as Today's head and the messages.
bool runTimerUnknown(RunView v,
        {Set<String> unknownIds = const {}, bool unknownAll = false}) =>
    unknownAll ||
    (v.run.appliance.timerKind == TimerKind.none &&
        unknownIds.contains(v.applianceId));

/// [runTimerUnknown] with the household's own answers.
bool runTimerUnknownIn(Settings s, RunView v) => runTimerUnknown(v,
    unknownIds: s.timerUnknownIds, unknownAll: timerUnknown(s));

/// The start and the finish a surface shows for a run.
typedef RunClock = ({DateTime startUtc, DateTime readyUtc});

/// The clock times of [v] (seen at [nowUtc]) on every surface:
/// - [unknownTimer] ([runTimerUnknown]) and the run still ahead: the
///   planned start and the planned finish ([RunView.steadyStartUtc] plus
///   the program, to five minutes), as Today says "laat hem rond 10:00
///   starten. Klaar rond 11:50." A guessed timer setting would give
///   other times (a timer that rounds up to whole hours).
/// - [steady] (the widget, read for hours): the times of the timer set
///   at [anchorUtc] (the morning message's moment), when it reaches then
///   and that start is still ahead; else the steady start (an over run
///   its planned one) and its finish.
/// - Otherwise (a live surface: the shared text, the calendar entry):
///   the start and finish of the timer set now, as on Today's card; a run
///   still beyond its timer's reach keeps the planned finish, which
///   belongs to the planned start shown beside it.
RunClock runClock(
  RunView v, {
  required DateTime nowUtc,
  bool unknownTimer = false,
  bool steady = false,
  DateTime? anchorUtc,
}) {
  final program = v.run.appliance.programDuration;
  final start = v.run.startUtc;
  if (unknownTimer && !v.over && !v.instr.startNow) {
    // u2today (D15): a passed planned start is now, not a guessed timer's.
    final s = v.handStartUtc;
    return (startUtc: s, readyUtc: round5(s.add(program)));
  }
  if (steady) {
    if (!v.over &&
        anchorUtc != null &&
        start.isAfter(nowUtc) &&
        start.isAfter(anchorUtc)) {
      final a = runView(v.late, anchorUtc);
      // Not a start that has passed: a timer in steps of three hours, set
      // at the anchor, would have run before now.
      if (!a.instr.beyondTimerRange && !a.shownStartUtc.isBefore(nowUtc)) {
        return (startUtc: a.shownStartUtc, readyUtc: a.readyUtc);
      }
    }
    final s = v.over ? start : v.steadyStartUtc;
    return (startUtc: round5(s), readyUtc: round5(s.add(program)));
  }
  if (v.settableFromUtc != null && start.isAfter(nowUtc)) {
    return (startUtc: v.shownStartUtc, readyUtc: round5(v.run.endUtc));
  }
  return (startUtc: v.shownStartUtc, readyUtc: v.readyUtc);
}

/// Group BL: the start behind the finish that the message or the widget
/// named for [applianceId], read at [anchorUtc] (the message's moment):
/// "Klaar rond 12:30" with a timer in whole hours. A tap on "Timer gezet"
/// logs this start, so "Klaar rond 12:30" stays true afterwards; before,
/// the plan was made again at the tap and said 11:45. Null when nothing
/// was named that can still be true: no such run, no timer or one not
/// known, not in the timer's reach at that moment, or its start is past.
/// [plannedAhead]: also null once the planned start has passed (the
/// widget's button then says "Aangezet": started now).
DateTime? namedStartUtc(DayPlan plan, String applianceId,
    {required DateTime nowUtc,
    required DateTime anchorUtc,
    Map<String, DateTime?> started = const {},
    Set<String> unknownIds = const {},
    bool unknownAll = false,
    bool plannedAhead = false}) {
  for (final v in runViews(plan, anchorUtc, started: started)) {
    if (v.applianceId != applianceId) continue;
    if (v.over ||
        v.instr.startNow ||
        v.instr.beyondTimerRange ||
        v.instr.kind == TimerKind.none ||
        runTimerUnknown(v, unknownIds: unknownIds, unknownAll: unknownAll)) {
      return null;
    }
    if (plannedAhead && !v.run.startUtc.isAfter(nowUtc)) return null;
    return v.shownStartUtc.isAfter(nowUtc) ? v.shownStartUtc : null;
  }
  return null;
}

/// Whether the dryer among [runs] (the rest of the day's plan on the price)
/// waits for a wash in [runs] or [sunPlan], or for one marked in [started]
/// ([dryerWaitsForWash]).
bool priceDryerWaits(List<CheapRun> runs, Map<String, Appliance> byId,
    Map<String, DateTime?> started, DayPlan? sunPlan, DateTime nowUtc) {
  CheapRun? of(String id) =>
      runs.where((r) => r.applianceIds.contains(id)).firstOrNull;
  final dryer = of(Appliance.dryer.id);
  final washer = byId[Appliance.washer.id];
  if (dryer == null || washer == null) return false;
  return dryerWaitsForWash(
      dryerStartUtc: dryer.startUtc,
      washStartUtc: started.containsKey(washer.id)
          ? started[washer.id]
          : of(washer.id)?.startUtc ??
              sunPlan?.runs
                  .where((r) => r.appliance.id == washer.id)
                  .firstOrNull
                  ?.startUtc,
      washLength: washer.programDuration,
      nowUtc: nowUtc);
}

/// The price run [r] at the start its timer really gives when set at
/// [nowUtc] ([runClock], as the rows on Today): a message that names "the
/// cheapest moment" then gives the time the screen gives. [r] itself when
/// its appliances do not agree on one shift. [dryerByHand]: the dryer waits for
/// its wash ([priceDryerWaits]) and is started by hand, at the planned time.
CheapRun cheapRunAsSet(CheapRun r, Settings s, DateTime nowUtc,
    {bool dryerByHand = false}) {
  final shifts = <Duration>{};
  for (final a in s.toAppliances()) {
    if (!r.applianceIds.contains(a.id)) continue;
    if (dryerByHand && a.id == Appliance.dryer.id) {
      shifts.add(Duration.zero);
      continue;
    }
    final v = runView(LateRun(r.runOf(a), over: false), nowUtc);
    shifts.add(
        runClock(v, nowUtc: nowUtc, unknownTimer: runTimerUnknownIn(s, v))
            .startUtc
            .difference(r.startUtc));
  }
  if (shifts.length != 1 || shifts.single == Duration.zero) return r;
  final start = r.startUtc.add(shifts.single);
  // Past midnight the line would need another word: the planned time.
  if (!sameDate(placeFields(start), placeFields(r.startUtc))) return r;
  return CheapRun(r.applianceIds, start, r.endUtc.add(shifts.single),
      overnight: r.overnight,
      nextDay: r.nextDay,
      room: r.room,
      stepWorth: r.stepWorth);
}
