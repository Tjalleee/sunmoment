// Review 5, §8.8 (architect §1.3, top-15 #13): the rows of Today's plan as
// data. `_planCards` in ui/today.dart used to decide ~25 things per run
// inline (the big line, the homecoming, logged or skipped, the timer, the
// start line, the status, the one loud chip, …) between its widgets. The
// rules live here now, pure and table-testable (test/plan_row_model_test.dart);
// `_planCards` only lays the rows out.
library;

import '../../core/day_plan.dart';
import '../../core/day_sentence.dart' show endTimeClock;
import '../../core/place_clock.dart';
import '../../core/run_view.dart';
import '../../data/day_skips.dart' show SkipKind;
import '../../l10n/strings.dart';
import 'plan_timeline.dart' show RunStatus;

/// R5-B (user test, 3): from this share of own sun a late start is still
/// worth saying ("a large part of the run").
const kLateNowMinPct = 50;

/// R5-B (user test, 3): for a run of [a] that is too late for a whole run
/// in the sun ([RunView.over]): the share of it a start at [nowUtc] still
/// gets from the sun, in whole percent, when that is [kLateNowMinPct] or
/// more; else null. Not the dryer while the washing machine of the plan
/// has not been started (no wet laundry yet). One rule for the row on
/// Today and "Bij de machine" (verbeteringen F, F1): where one still
/// offers "Aangezet", the other does too.
int? lateNowPctOf(DayPlan plan, Appliance a, DateTime nowUtc,
    {Map<String, DateTime?> started = const {},
    Map<String, SkipKind> skipped = const {}}) {
  final gain = plan.gain;
  if (gain == null) return null;
  final dryerWaits = a.id == Appliance.dryer.id &&
      plan.runs.any((r) => r.appliance.id == Appliance.washer.id) &&
      !started.containsKey(Appliance.washer.id) &&
      // "Al gedaan" (also by a housemate): the wash ran, wet laundry
      // waits. "Vandaag niet" keeps the dryer waiting.
      skipped[Appliance.washer.id] != SkipKind.doneOffSun &&
      skipped[Appliance.washer.id] != SkipKind.doneByHousemate;
  if (dryerWaits) return null;
  final pct = (gain.shareAt(a, nowUtc) * 100).round();
  return pct >= kLateNowMinPct ? pct : null;
}

/// Group AK (round 7): a marked start this close after now is "now": the
/// start [round5] gives a tap on "Aangezet" can lie up to 2.5 minutes
/// ahead. Only further ahead was a timer set.
const kLoggedNowSlack = Duration(seconds: 150);

/// Group AK (round 7): what a run marked "Aangezet" / "Timer gezet" with
/// [startUtc] (unrounded, as kept) says at [nowUtc], on the sunny card
/// and the cheap-hours card alike:
/// - its start still ahead (beyond [kLoggedNowSlack]): the timer was
///   set, "Timer gezet · start rond 10:05". A tap on "Aangezet" at 11:08
///   keeps a start that [round5] makes 11:10: that is now, not a timer;
/// - started: "Aangezet om 10:05 · klaar rond 12:05";
/// - its program over: "Aangezet om 10:05 · klaar".
/// A start that has passed is never shown later than now. [at] is the
/// start shown, to five minutes.
({String text, bool timer, DateTime at, bool done}) loggedRunLine(
    DateTime startUtc, Appliance appliance, DateTime nowUtc) {
  final timer = appliance.timerKind != TimerKind.none &&
      startUtc.difference(nowUtc) > kLoggedNowSlack;
  var at = round5(startUtc);
  if (!timer) {
    for (var i = 0; i < 2 && at.isAfter(nowUtc); i++) {
      at = at.subtract(const Duration(minutes: 5));
    }
  }
  final end = startUtc.add(appliance.programDuration);
  final done = !timer && !nowUtc.isBefore(end);
  return (
    text: timer
        ? S.timerGezetRond(clockAt(at))
        : done
            ? S.akAanKlaar(clockAt(at))
            : S.akAanKlaarRond(clockAt(at), clockAt(round5(end))),
    timer: timer,
    at: at,
    done: done,
  );
}

/// What a row's action line says.
enum PlanRowAction {
  /// "Vandaag niet" / "Al gedaan (niet op zon)": quiet, nothing logged.
  skipped,

  /// Marked "Aangezet" or "Timer gezet" today: the card calms down.
  logged,

  /// The start only ("Start rond 11:30"): the timer is said once above the
  /// list (set tomorrow morning), or not chosen yet.
  startOnly,

  /// Nothing: the day's card says the act already (r5-b, review 5, §3.8).
  hero,

  /// The moment has passed ("Moment voorbij").
  over,

  /// What to do, the big line ([PlanRowModel.line]).
  instruction,

  /// Beyond the timer's reach: "Stel hem in vanaf 13:00".
  beyondRange,
}

/// One run of Today's plan as the row shows it.
class PlanRowModel {
  final RunView view;

  /// The act is setting a timer (not switching on now).
  final bool timer;

  /// u2today (D15): the timer is not known yet, so the act is a clock
  /// time ("laat hem rond 10:00 starten"): the button says "Aangezet"
  /// (as the message's "Geregeld"), never "Timer gezet", and logs
  /// [logStartUtc].
  final bool clock;

  /// u2today (D15): the start a tap on the button logs: the start the
  /// row says. With [clock] the planned start, or now once it has passed
  /// ([RunView.handStartUtc]); else the start the timer set now gives.
  final DateTime logStartUtc;

  /// The appliance has no timer: a clock time leads its row.
  final bool noTimer;

  /// The big line: what to set or do now, with "klaar rond …" when the
  /// run is the zonwekker's ([homecoming]).
  final String line;

  /// The zonwekker's run, done around the homecoming hour.
  final bool homecoming;

  /// Marked "Aangezet" today (only on today's tab).
  final bool logged;

  /// "Vandaag niet" or "Al gedaan" today, when not logged.
  final SkipKind? skip;

  /// When it was marked (or its shown start), to five minutes.
  final DateTime loggedAt;

  /// Marked while its start was still ahead: the timer was set.
  final bool loggedTimer;

  /// Group AK (round 7): what a marked row says now: the timer set and
  /// its start; once started, when it is done; once done, that it is.
  /// Null when not marked.
  final String? loggedText;

  /// Group AK (round 7): marked, and its program is over by now.
  final bool loggedDone;

  final PlanRowAction action;

  /// The small start (and ready) line in clock times, or null.
  final String? startLine;

  /// R3-D (review 6, §25.4): the row whose act the day's card says
  /// already ([PlanRowAction.hero]) keeps it small and not bold, so the
  /// list is complete in itself: "Timer op 2 uur · klaar rond 11:40".
  /// Null for an act without a number of hours (a clock time, "now").
  final String? heroLine;

  /// Planned after the sunny window: the share the sun covers, or null.
  final int? afterSunPct;

  /// Group L (L6): planned before the sunny window so the dryer gets it
  /// ([DayPlan.beforeSun]); the row says why.
  final bool beforeSun;

  /// The price chose this start together with the sun
  /// ([DayPlan.cheapest]); the row says so.
  final bool sunAndPrice;

  /// R5-B (user test, 3): the planned start has passed and the run no
  /// longer fits whole in the sun, but a start now still gets a large
  /// part of it from the sun ([kLateNowMinPct] or more): that share, in
  /// percent. The row then says "Nu nog aanzetten levert nog ± 60% zon
  /// op" instead of "Te laat". Null otherwise.
  final int? lateNowPct;

  /// The "Aangezet" / "Timer gezet" button (today, not skipped).
  final bool button;

  /// "Vandaag niet" / "Al gedaan" / the calendar behind a small menu.
  final bool skipMenu;

  /// "Ongedaan maken" for a skip.
  final bool undo;

  final RunStatus status;

  /// The one sun-coloured chip of the screen: the first run to act on now.
  final bool loud;

  /// The clock time that leads the row (an appliance without a timer), or
  /// null.
  final String? time;

  /// The small "Waarom?" at the row's end.
  final bool why;

  const PlanRowModel({
    required this.view,
    required this.timer,
    this.clock = false,
    required this.logStartUtc,
    required this.noTimer,
    required this.line,
    required this.homecoming,
    required this.logged,
    required this.skip,
    required this.loggedAt,
    required this.loggedTimer,
    this.loggedText,
    this.loggedDone = false,
    required this.action,
    required this.startLine,
    this.heroLine,
    required this.afterSunPct,
    this.beforeSun = false,
    this.sunAndPrice = false,
    this.lateNowPct,
    required this.button,
    required this.skipMenu,
    required this.undo,
    required this.status,
    required this.loud,
    required this.time,
    required this.why,
  });

  String get applianceId => view.applianceId;

  /// The start as the instruction given now implies it, on the town's
  /// clock. Logica-ronde 5: a row that says only the start (the timer not
  /// known yet, or beyond its reach) says the planned start, as the head
  /// and the morning message do (core/day_sentence.dart); the start a
  /// relative timer would give is a guessed timer then.
  DateTime get startLocal => placeTime(action == PlanRowAction.startOnly
      ? (clock ? view.handStartUtc : view.steadyStartUtc)
      : view.shownStartUtc);

  /// update 4 (a50 #4): the finish that belongs to [logStartUtc]: the
  /// hand start plus the program while the timer is not known (as the
  /// head's "Klaar rond"), else the timer's finish.
  DateTime get logReadyUtc => clock
      ? round5(logStartUtc.add(view.run.appliance.programDuration))
      : view.readyUtc;

  /// Whether a run asks for a tap now: start it, or set its timer.
  static bool actNow(RunView v) => asksTapNow(v); // update 4: one rule

  /// The act is setting a timer (not switching on now).
  static bool setsTimer(RunView v) =>
      !v.instr.startNow && v.instr.kind != TimerKind.none;
}

/// The rows of a day's plan, with the one note above them.
class PlanRows {
  final List<PlanRowModel> rows;

  /// Every timer on the plan is set on another day than now (the morning
  /// of its run): said once above the list ("Zet de timers morgenochtend"),
  /// each row only its start (review of 28 October 2026).
  final bool morningNote;

  /// The runs whose timer is beyond reach now ([morningNote]'s count).
  final int beyondCount;

  /// The latest moment one of them can be set, on the town's clock.
  final DateTime? latestSettable;

  const PlanRows({
    required this.rows,
    required this.morningNote,
    required this.beyondCount,
    required this.latestSettable,
  });

  /// The rows of [plan]'s [runs] (as they can still be followed at
  /// [nowUtc], [runViews]). [today]: today's tab (logging, skipping and the
  /// chips only there). [started]: the runs marked today with their
  /// start; [skipped]: "Vandaag niet" / "Al gedaan". [anchorUtc]: the
  /// zonwekker's homecoming moment of this day, if any. [timerUnknown]:
  /// the timer questions are still open. [heroId]: the appliance whose act
  /// the day's card says already.
  static PlanRows of({
    required DayPlan plan,
    required List<RunView> runs,
    required DateTime nowUtc,
    required bool today,
    Map<String, DateTime?> started = const {},
    Map<String, SkipKind> skipped = const {},
    DateTime? anchorUtc,
    bool timerUnknown = false,
    String? heroId,
  }) {
    final beyond = [
      for (final v in runs)
        if (!v.over && v.instr.beyondTimerRange) v
    ];
    // Only when every one is set on another day than now; from the latest
    // of their times.
    final settable = [
      for (final v in beyond)
        if (!handStartInMorning(v.settableFromUtc!, v.run.startUtc, nowUtc))
          placeTime(v.settableFromUtc!)
    ]..sort();
    // Group P (round 4): "Zet de timer morgenochtend" above a row that
    // says "Zet de timer op 12 uur" (at 22:45, one timer already within
    // reach) read as a contradiction; and above "Laat hem rond 10:00
    // starten" while the timer is not chosen yet. The note only when no
    // run waits for a timer that can be set now, and the timer is known.
    final timerNow = runs.any((v) =>
        !v.over &&
        !v.instr.beyondTimerRange &&
        PlanRowModel.setsTimer(v) &&
        !(today &&
            (started.containsKey(v.applianceId) ||
                skipped.containsKey(v.applianceId))));
    final morningNote = !timerUnknown &&
        !timerNow &&
        settable.isNotEmpty &&
        !settable.any((at) => sameDate(at, placeTime(nowUtc)));
    // Only the first run to act on now gets the sun-coloured chip: the
    // screen never shouts twice.
    var loudGiven = false;
    final rows = <PlanRowModel>[];
    for (final view in runs) {
      final row = _row(view,
          plan: plan,
          nowUtc: nowUtc,
          today: today,
          started: started,
          skipped: skipped,
          anchorUtc: anchorUtc,
          morningNote: morningNote,
          timerUnknown: timerUnknown,
          heroId: heroId,
          loudLeft: !loudGiven);
      if (row.loud) loudGiven = true;
      rows.add(row);
    }
    return PlanRows(
      rows: rows,
      morningNote: morningNote,
      beyondCount: beyond.length,
      latestSettable: settable.isEmpty ? null : settable.last,
    );
  }

  static PlanRowModel _row(
    RunView view, {
    required DayPlan plan,
    required DateTime nowUtc,
    required bool today,
    required Map<String, DateTime?> started,
    required Map<String, SkipKind> skipped,
    required DateTime? anchorUtc,
    required bool morningNote,
    required bool timerUnknown,
    required String? heroId,
    required bool loudLeft,
  }) {
    final id = view.applianceId;
    final instr = view.instr;
    // A run whose moment has passed must never read "klaar over 0 uur".
    final isOver = view.over;
    // Ready and start as the instruction given now implies them, to five
    // minutes (core/run_view.dart: the same times in every channel).
    final readyAt = view.readyUtc;
    final shownStart = view.shownStartUtc;
    final startLocal = placeTime(shownStart);
    final timer = PlanRowModel.setsTimer(view);
    // An appliance without a timer is switched on at a clock time: that
    // time leads its row. A timer is set now, so no clock time leads.
    final noTimer = view.run.appliance.timerKind == TimerKind.none;
    // The number to set on the machine is the big line; what it means
    // follows in clock times.
    var line = instr.startNow
        ? S.zetNuAan
        : switch (instr.kind) {
            TimerKind.readyIn ||
            TimerKind.startIn =>
              S.zetTimerOp(S.uren(instr.delay!)),
            TimerKind.endTime => S.eindtijd(endTimeClock(instr)),
            TimerKind.none => S.startOm(hhmm(startLocal)),
          };
    final homecoming = anchorUtc != null &&
        id == plan.anchoredRun?.appliance.id &&
        readyAt.difference(anchorUtc).abs() <= const Duration(hours: 1);
    if (homecoming) {
      line = '$line — ${S.klaarRond(clockAt(readyAt))}';
    }
    // u2today (D15): the timer not known, so a clock time; once the
    // planned start has passed, "Zet hem nu aan" (never a guessed timer's
    // start that moves on with every look).
    final clock = timerUnknown && !noTimer && !instr.startNow;
    final handNow = clock && !isOver && view.handLate;
    if (handNow) line = S.zetNuAan;
    final logged = today && started.containsKey(id);
    final skip = today && !logged ? skipped[id] : null;
    // Group AK (round 7): what a marked run says ([loggedRunLine]).
    final mark = loggedRunLine(
        started[id] ?? shownStart, view.run.appliance, nowUtc);
    final loggedTimer = logged && mark.timer;
    final loggedAt = mark.at;
    final loggedText = logged ? mark.text : null;
    final PlanRowAction action;
    if (skip != null) {
      action = PlanRowAction.skipped;
    } else if (logged) {
      action = PlanRowAction.logged;
    } else if (handNow) {
      action = id == heroId ? PlanRowAction.hero : PlanRowAction.instruction;
    } else if (!isOver &&
        ((morningNote && instr.beyondTimerRange) ||
            (timerUnknown && !noTimer && !instr.startNow))) {
      action = PlanRowAction.startOnly;
    } else if (id == heroId && !isOver && !instr.beyondTimerRange) {
      action = PlanRowAction.hero;
    } else if (isOver) {
      action = PlanRowAction.over;
    } else if (!instr.beyondTimerRange) {
      action = PlanRowAction.instruction;
    } else {
      action = PlanRowAction.beyondRange;
    }
    final showStart = !logged &&
        skip == null &&
        !isOver &&
        !instr.startNow &&
        !(morningNote && instr.beyondTimerRange) &&
        // The row's own sentence names the start already.
        !(view.settableFromUtc != null &&
            handStartInMorning(
                view.settableFromUtc!, view.run.startUtc, nowUtc)) &&
        !(timerUnknown && !noTimer) &&
        (instr.beyondTimerRange || instr.kind != TimerKind.none);
    // R3-D (§25.4): the hero row says the hours small, with the time that
    // matters for its kind of timer, in the place of its start line.
    final heroLine = action != PlanRowAction.hero || instr.startNow || clock
        ? null
        : switch (instr.kind) {
            TimerKind.readyIn =>
              S.timerOpKlaar(S.uren(instr.delay!), clockAt(readyAt)),
            TimerKind.startIn =>
              S.timerOpStart(S.uren(instr.delay!), hhmm(startLocal)),
            _ => null,
          };
    final startLine = !showStart
        ? null
        // The small act says the time already; no third line (the plan
        // stays within the first screen, review 5, §5.1).
        : heroLine != null
            ? null
        : homecoming || instr.beyondTimerRange
            ? S.startRond(hhmm(startLocal))
            : switch (instr.kind) {
                // R11B (review 11, #10): no space after 。 in Japanese.
                TimerKind.readyIn => S.zinnen(S.klaarRondZin(clockAt(readyAt)),
                    S.startZelfRond(hhmm(startLocal))),
                TimerKind.startIn => S.zinnen(S.startZelfRond(hhmm(startLocal)),
                    S.klaarRondZin(clockAt(readyAt))),
                _ => S.startZelfRond(hhmm(startLocal)),
              };
    // R5-B (user test, 3): too late for a whole run in the sun, but a
    // start now still gets a large part from the sun ([lateNowPctOf]).
    final lateNowPct = today && isOver && !logged && skip == null
        ? lateNowPctOf(plan, view.run.appliance, nowUtc,
            started: started, skipped: skipped)
        : null;
    // A run that is over stays readable: only its icon and name step back.
    final status = logged
        ? RunStatus.logged
        : skip != null
            ? RunStatus.skipped
            : isOver && lateNowPct == null
                ? RunStatus.over
                : lateNowPct != null || (today && PlanRowModel.actNow(view))
                    ? RunStatus.now
                    : RunStatus.later;
    // Review 10 #16: a run that is over and was not marked: the label
    // "Voorbij" and its sentence say it; no "Aangezet" button as a third
    // signal (a late start that still pays keeps it).
    final button =
        today && skip == null && !(status == RunStatus.over && !logged);
    // "Zet je hem nu aan, dan draait hij grotendeels op zon.": the button
    // under it is switching on, now; never "Timer gezet" for a timer whose
    // moment has passed.
    final lateNow = lateNowPct != null;
    return PlanRowModel(
      view: view,
      timer: timer && !lateNow,
      clock: clock,
      logStartUtc: clock || lateNow ? view.handStartUtc : shownStart,
      noTimer: noTimer,
      line: line,
      homecoming: homecoming,
      logged: logged,
      skip: skip,
      loggedAt: loggedAt,
      loggedTimer: loggedTimer,
      loggedText: loggedText,
      loggedDone: logged && mark.done,
      action: action,
      startLine: startLine,
      heroLine: heroLine,
      afterSunPct:
          !logged && !isOver && skip == null ? plan.afterSunPct(id) : null,
      beforeSun:
          !logged && !isOver && skip == null && plan.beforeSun.contains(id),
      sunAndPrice:
          !logged && !isOver && skip == null && plan.cheapest.contains(id),
      lateNowPct: lateNowPct,
      button: button,
      // u2today (D67): also on a run that is over and was not marked,
      // so one started without a tap can still be noted ("Op een ander
      // moment aangezet"): today only.
      skipMenu: skip == null && !logged && today && (button || isOver),
      undo: skip != null,
      status: status,
      loud: loudLeft && status == RunStatus.now,
      time: !noTimer
          ? null
          : hhmm(logged ? placeTime(loggedAt) : startLocal),
      why: !logged && !isOver && skip == null,
    );
  }
}
