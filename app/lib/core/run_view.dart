import 'day_plan.dart';
import 'place_clock.dart';
import 'quiet_hours.dart' show kAwakeFromHour, kAwakeUntilHour;

/// One run as every channel shows it: the card on Today, the shared text,
/// the morning and evening messages and the widget. One source, so the
/// times never differ between them.
///
/// Which start a channel shows. A relative timer ("klaar over", "start
/// over") rounds up to its step from the moment it is set, so the start it
/// really gives moves through a whole step every step ([shownStartUtc]).
/// - Live channels, read at the moment they are built, show that start:
///   the card on Today, the shared text, the time saved with "Aangezet" /
///   "Timer gezet", and the morning and evening messages (built for their
///   own delivery moment: the card at that moment says the same, and their
///   clock time belongs to the relative setting they give).
/// - Channels read for hours show [steadyStartUtc]: the widget (both of its
///   days, redrawn about once an hour, its tomorrow built the day before).
///   That is the planned start, the earliest the timer gives: the card's
///   start is the same or at most one timer step later. A late run has no
///   planned start left; it shows the start as of when it was built.
class RunView {
  /// The run as it can still be followed ([staggeredRuns]).
  final LateRun late;

  /// What to set now ([timerInstruction] at the moment of the view).
  final TimerInstruction instr;

  /// Too late to follow (it would no longer finish in the sun).
  final bool over;

  /// The start the instruction really implies, to five minutes: for a
  /// relative timer (and a late run) the ready time minus the program, so
  /// a timer that rounds up shows the later start; else the planned start. Shown on the card
  /// and saved with "Aangezet", so the dryer waits for it.
  final DateTime shownStartUtc;

  /// The start for a channel read for hours (the widget): the planned
  /// start while it is ahead, which does not move with the clock; else
  /// [shownStartUtc]. See the class comment.
  final DateTime steadyStartUtc;

  /// u2today (D15): the start of a hand start, for a run whose timer is
  /// not known (the act is a clock time, "laat hem rond 10:00 starten"):
  /// the planned start while it is ahead; once that has passed, now (to
  /// the minute): "Zet hem nu aan". Never the start a guessed timer would
  /// give, which moves on with every look. Shown, and logged with
  /// "Aangezet", on every surface ([handLate]).
  final DateTime handStartUtc;

  /// The planned start has passed: a hand start is now ([handStartUtc]).
  bool get handLate => !handStartUtc.isAtSameMomentAs(late.run.startUtc);

  /// When the run will be done when set as [instr] says now, to five
  /// minutes ("klaar rond …"): the card does not change every minute.
  final DateTime readyUtc;

  /// Further ahead than the timer reaches: from this moment it can be set.
  /// Null when the timer reaches.
  final DateTime? settableFromUtc;

  const RunView({
    required this.late,
    required this.instr,
    required this.over,
    required this.shownStartUtc,
    required this.steadyStartUtc,
    required this.readyUtc,
    required this.settableFromUtc,
    required this.handStartUtc,
  });

  PlannedRun get run => late.run;
  String get applianceId => late.run.appliance.id;
}

/// [late] as shown at [nowUtc]. [endTimeStartNow]: see [timerInstruction]
/// (ronde 8, AK17; [runViews] decides).
RunView runView(LateRun late, DateTime nowUtc, {bool endTimeStartNow = false}) {
  final run = late.run;
  final instr =
      timerInstruction(run, nowUtc, endTimeStartNow: endTimeStartNow);
  // "Ready around" follows the instruction actually given, which can be
  // later than planned once the planned start has passed.
  final exactReady = readyAtUtc(run, instr, nowUtc);
  final shown = _shownStart(run, instr, exactReady, nowUtc);
  return RunView(
    late: late,
    instr: instr,
    over: late.over,
    shownStartUtc: shown,
    steadyStartUtc: run.startUtc.isAfter(nowUtc) ? run.startUtc : shown,
    readyUtc: round5(exactReady),
    settableFromUtc: instr.beyondTimerRange ? instr.settableFromUtc : null,
    handStartUtc: run.startUtc.isAfter(nowUtc)
        ? run.startUtc
        : DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day, nowUtc.hour,
            nowUtc.minute),
  );
}

/// The start the instruction set now really gives. A relative timer rounds
/// up to its step, so the run can start later than planned: ready time
/// minus the program, to five minutes. Then the start, the ready time and
/// the time saved with "Aangezet" add up. No timer and a run still
/// beyond the timer's reach keep the planned start. P054-4 (open findings,
/// 30 Nov 2026): an end time is rounded to the half hour, so the run
/// starts at that end minus the program, not at the planned start.
DateTime _shownStart(PlannedRun run, TimerInstruction instr,
    DateTime exactReady, DateTime nowUtc) {
  final relative = instr.startNow ||
      instr.kind == TimerKind.readyIn ||
      instr.kind == TimerKind.startIn ||
      instr.kind == TimerKind.endTime;
  if (run.startUtc.isAfter(nowUtc) && (!relative || instr.beyondTimerRange)) {
    return run.startUtc;
  }
  final shown = round5(exactReady.subtract(run.appliance.programDuration));
  // "Start now": never a start before this minute, so "Aangezet" does not
  // log a time a few minutes ago (review 14 #16).
  if (instr.startNow) {
    final minute = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day,
        nowUtc.hour, nowUtc.minute);
    if (shown.isBefore(minute)) return minute;
  }
  return shown;
}

/// The plan's runs as they can still be followed at [nowUtc]
/// ([staggeredRuns]), as views.
///
/// Ronde 8 (AK17): a late run with an end-time timer gets "Zet hem nu
/// aan" ([timerInstruction]'s endTimeStartNow), but at most one run at a
/// time: none while another run is already told to start now or a run
/// marked started still heats, and only the first late one (P055-3: two
/// late runs heated at once). The others keep their end time.
List<RunView> runViews(DayPlan plan, DateTime nowUtc,
    {Map<String, DateTime?> started = const {}}) {
  final lates = _dryerByHand(
      staggeredRuns(plan, nowUtc, started: started), nowUtc, started);
  final views = [for (final late in lates) runView(late, nowUtc)];
  final i = lateEndTimeStartNow(views, nowUtc, started: started);
  // On the price a run that starts now, not late: its end time gives the
  // same start to the minutes, as the rows on Today say.
  if (i != null &&
      !(plan.onPrice && !lates[i].run.startUtc.isBefore(nowUtc))) {
    views[i] = runView(lates[i], nowUtc, endTimeStartNow: true);
  }
  return views;
}

/// Whether the dryer's run starting at [dryerStartUtc] waits at [nowUtc] for
/// the wash that starts at [washStartUtc] and takes [washLength]: the
/// laundry is not in the dryer yet, so its timer cannot be set. Nothing to
/// wait for without a known wash, or with one planned after the dryer.
bool dryerWaitsForWash(
        {required DateTime dryerStartUtc,
        required DateTime? washStartUtc,
        required Duration washLength,
        required DateTime nowUtc}) =>
    washStartUtc != null &&
    !dryerStartUtc.isBefore(washStartUtc) &&
    washStartUtc.add(washLength).isAfter(nowUtc);

/// [lates] with the dryer as a run started by hand for as long as its wash
/// is not done: "Start om 14:30" (with a reminder), in every channel.
/// Before, the screen and the messages asked in the morning to set the
/// timer of an empty dryer, sometimes as the first thing to do.
List<LateRun> _dryerByHand(
    List<LateRun> lates, DateTime nowUtc, Map<String, DateTime?> started) {
  final i = lates.indexWhere((l) => l.run.appliance.id == Appliance.dryer.id);
  final wash = lates
      .where((l) => l.run.appliance.id == Appliance.washer.id)
      .firstOrNull;
  if (i < 0 || wash == null) return lates;
  final marked = started.containsKey(wash.run.appliance.id);
  if (wash.over && !marked) return lates;
  final dry = lates[i];
  if (dry.over ||
      dry.run.appliance.timerKind == TimerKind.none ||
      started.containsKey(dry.run.appliance.id) ||
      !dry.run.startUtc.isAfter(nowUtc)) {
    return lates;
  }
  // Not marked and late: it is still "start now", so it ends after now.
  final washStart = marked
      ? started[wash.run.appliance.id]
      : wash.run.startUtc.isAfter(nowUtc)
          ? wash.run.startUtc
          : nowUtc;
  if (!dryerWaitsForWash(
      dryerStartUtc: dry.run.startUtc,
      washStartUtc: washStart,
      washLength: wash.run.appliance.programDuration,
      nowUtc: nowUtc)) {
    return lates;
  }
  return [
    for (final (n, l) in lates.indexed)
      n != i
          ? l
          : LateRun(
              PlannedRun(
                  appliance:
                      dry.run.appliance.copyWith(timerKind: TimerKind.none),
                  startUtc: dry.run.startUtc,
                  room: dry.run.room),
              over: false),
  ];
}

/// Ronde 8 (AK17): the index in [views] of the one late end-time run that
/// gets "Zet hem nu aan", or null ([runViews]).
int? lateEndTimeStartNow(List<RunView> views, DateTime nowUtc,
    {Map<String, DateTime?> started = const {}}) {
  // A run marked started heats from the moment it was started.
  bool heatingNow(RunView v, DateTime s) =>
      !s.isAfter(nowUtc) &&
      s.add(v.run.appliance.peakDuration).isAfter(nowUtc);

  int? found;
  for (final (i, v) in views.indexed) {
    if (v.over) continue;
    if (started.containsKey(v.applianceId)) {
      final at = started[v.applianceId];
      if (at != null && heatingNow(v, at)) return null;
      continue;
    }
    if (v.instr.startNow) return null;
    if (found == null &&
        v.instr.kind == TimerKind.endTime &&
        !v.instr.beyondTimerRange &&
        v.run.startUtc.difference(nowUtc) <= kStartNowEarly) {
      found = i;
    }
  }
  return found;
}

/// update 4 (a50 #6): the moment to name for "Stel hem in vanaf …" and
/// "Herinner me om …": [settableFromUtc], unless that falls in the night
/// (before 07:00 on the town's clock) while the run itself starts at or
/// after 07:00 that same morning. Then 07:00: the timer can be set after
/// waking just as well, and nobody is asked to get up at 02:00.
///
/// F8 (verbeteringen ronde 2): 07:00 is the start of the awake hours
/// ([kAwakeFromHour]): with own hours in "Thuis en weg" (a shift worker
/// up from 11:00) the app no longer asks to set the timer at 07:00.
DateTime wakeSettableFrom(DateTime settableFromUtc, DateTime startUtc) {
  // a25fix1 (time-1): the town's own fields ([placeFields]).
  final at = placeFields(settableFromUtc);
  final awake = kAwakeFromHour;
  if (at.hour >= awake) return settableFromUtc;
  final wake = placeDateUtc(at.year, at.month, at.day, awake);
  return wake.isAfter(startUtc) ? settableFromUtc : wake;
}

/// A run beyond the timer's reach that starts as people get up tomorrow: by
/// the time anyone can set the timer ([wakeSettableFrom]) it is time to
/// start, so it is switched on by hand. "Set the timer tomorrow morning"
/// with a reminder at the start itself left nothing to set.
bool handStartInMorning(
    DateTime settableFromUtc, DateTime startUtc, DateTime nowUtc) {
  final wake = wakeSettableFrom(settableFromUtc, startUtc);
  return wake != settableFromUtc &&
      !sameDate(placeFields(wake), placeFields(nowUtc)) &&
      startUtc.difference(wake) <= kStartNowEarly;
}

/// "Set the timer from …" for a run beyond the timer's reach, seen at
/// [nowUtc]: the clock time on the town's clock, with whether that is
/// another day than now. A time before 07:00 on another day is true but
/// useless ("from 03:30 tomorrow"): then [nextMorning] ("tomorrow
/// morning"). Each channel brings its own wording. F8: 07:00, or the
/// own start of the awake hours ([kAwakeFromHour]).
String timerFromText(
  DateTime settableFromUtc,
  DateTime nowUtc, {
  required String Function() nextMorning,
  required String Function(String hhmm, {required bool otherDay}) from,
}) {
  // a25fix1 (time-1): hour and minute from the town's own fields
  // ([placeFields]): [placeTime] builds a phone-local time, which moves
  // 02:30 to 03:30 on the night the phone's own clock skips it.
  final at = placeFields(settableFromUtc);
  final same = sameDate(at, placeFields(nowUtc));
  if (!same && at.hour < kAwakeFromHour) return nextMorning();
  return from(hhmm(at), otherDay: !same);
}

/// update 4 (a50 #9): whether [v] asks for a tap now: start it, or set
/// its timer (kernflow §1 rule 4: first what runs without a person). One
/// rule for Today's head ([PlanRowModel.actNow]) and the lead of the
/// morning and evening message.
bool asksTapNow(RunView v) =>
    !v.over &&
    !v.instr.beyondTimerRange &&
    (v.instr.startNow || v.instr.kind != TimerKind.none);

/// A timer that goes in steps and misses the planned start by half an hour
/// or more: the planned start [bestUtc], the start it gives now [realUtc],
/// and the first later moment today ([setAtUtc]) at which a setting does
/// give the planned start; null when there is none while people are up.
typedef TimerStepShift = ({
  DateTime bestUtc,
  DateTime realUtc,
  DateTime? setAtUtc
});

/// The [TimerStepShift] of [v] at [nowUtc], or null when its timer gives
/// the planned start (nearly), or there is nothing to set.
TimerStepShift? timerStepShift(RunView v, DateTime nowUtc) {
  final a = v.run.appliance;
  if (v.over ||
      v.instr.startNow ||
      v.instr.beyondTimerRange ||
      v.instr.delay == null ||
      !v.run.startUtc.isAfter(nowUtc)) {
    return null;
  }
  final best = v.run.startUtc, real = v.shownStartUtc;
  if (real.difference(best).abs() < const Duration(minutes: 30)) return null;
  final ready = v.instr.kind == TimerKind.readyIn;
  final target = ready ? v.run.endUtc : best;
  final step = a.timerStep;
  final delay = step * (target.difference(nowUtc).inMinutes ~/ step.inMinutes);
  final at = target.subtract(delay);
  final wall = placeFields(at);
  final fits = delay > Duration.zero &&
      (!ready || delay >= a.programDuration) &&
      at.isAfter(nowUtc.add(const Duration(minutes: 5))) &&
      sameDate(wall, placeFields(nowUtc)) &&
      wall.hour >= kAwakeFromHour &&
      wall.hour < kAwakeUntilHour;
  return (bestUtc: best, realUtc: real, setAtUtc: fits ? at : null);
}
