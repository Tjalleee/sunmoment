/// u1surf (C5, logic audit of 20 November 2026): the clock times shown
/// for one run outside Today's own row: the widget, "Deel met
/// huisgenoot", "Toevoegen aan agenda" and the price messages. One rule,
/// so that every surface gives the same start and finish as Today.
library;

import '../data/settings.dart' show Settings, timerUnknown;
import 'day_plan.dart';
import 'place_clock.dart';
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
///   at [anchorUtc] (the morning message's moment), when it reaches then;
///   else the steady start (an over run its planned one) and its finish.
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
      if (!a.instr.beyondTimerRange) {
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
