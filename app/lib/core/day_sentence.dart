// Kernflow B1 (internal notes §1): one sentence, three
// places. The morning message, the head of Today and the widget take the
// act for a run from here, so the words and the clock time never differ
// between them.
import '../l10n/strings.dart';
import 'day_plan.dart';
import 'place_clock.dart';
import 'run_view.dart';

/// Update 3 (u3msg, D83): the clock time for an end-time timer, with the
/// time on a machine clock that was not changed ([S.tijdNaKlokwissel],
/// "07:30 (klok nog niet verzet? Dan 06:30)") when the clocks change
/// between now and that end ([TimerInstruction.clockChangeBefore]): a
/// machine without Wi-Fi keeps its old time. One place for every
/// end-time surface (P039-4, honderd perspectieven: the comment named a
/// text that no longer exists).
String endTimeClock(TimerInstruction i) {
  final t = clockAt(i.atUtc!);
  return i.clockChangeBefore
      ? S.tijdNaKlokwissel(t, endTimeOldClock(i))
      : t;
}

/// update 4 (u4infra, a50 #30): the end of [i] on a clock that still has
/// the time from before the change: the town's time at the end minus the
/// change ([TimerInstruction.clockShift]).
String endTimeOldClock(TimerInstruction i) {
  final f = placeFields(i.atUtc!);
  return hhmm(DateTime.utc(f.year, f.month, f.day, f.hour, f.minute)
      .subtract(i.clockShift));
}

/// The sentence for one run: [head] "Wasmachine: zet de timer op 2 uur."
/// (the message's title, Today's big line) and [after] "Klaar rond
/// 11:40." (the clock time that belongs to the act; empty when the head
/// has it already, as with an end time).
class DaySentence {
  final String applianceId;

  /// The act without its name and without a full stop ("zet de timer op
  /// 2 uur"), small after the colon where the language does so.
  final String act;

  /// "Klaar rond 11:40." / "Hij start zelf rond 09:30."; may be empty.
  final String after;

  const DaySentence(
      {required this.applianceId, required this.act, required this.after});

  /// "Wasmachine: zet de timer op 2 uur."
  String get head => S.ochtendRegel(S.applianceName(applianceId), act, '');

  /// The head and what follows it on one line, with [extra] (a reason)
  /// at the end: the message's line for a second run.
  String line([String extra = '']) => S.ochtendRegel(
      S.applianceName(applianceId),
      act,
      // update 4: S.zinTussen (no space in Japanese).
      [after, extra].where((t) => t.isNotEmpty).join(S.zinTussen));
}

/// [t] with its first letter small, where the language writes a small
/// letter after a colon ([Strings.kleinNaDubbelePunt]; not German, whose
/// nouns keep their capital).
String smallAfterColon(String t) {
  if (t.isEmpty || !S.kleinNaDubbelePunt) return t;
  final first = String.fromCharCode(t.runes.first);
  return first.toLowerCase() + t.substring(first.length);
}

String _noStop(String t) => t.endsWith('.') || t.endsWith('。')
    ? t.substring(0, t.length - 1)
    : t;

/// The sentence for [v] as read at the moment [v] was made
/// (core/run_view.dart). [unknownTimer] (kernflow §1 and §2, "Weet ik
/// niet", or the timer question not answered yet): a clock time ("laat
/// hem rond 12:30 starten"), which fits every machine.
DaySentence runSentence(RunView v, {bool unknownTimer = false}) {
  final instr = v.instr;
  // The planned start while it is ahead (it does not move with a timer's
  // steps), and when the run is done from there. u2today (D15): once it
  // has passed, now ("Zet hem nu aan"), never a guessed timer's start
  // that moves on with every look.
  final start = unknownTimer ? v.handStartUtc : v.steadyStartUtc;
  final ready = round5(start.add(v.run.appliance.programDuration));
  final (doen, daarna) = switch (instr.kind) {
    // a25fix4 (texts-5): with the timer not known, a late run gets its
    // finish time whatever the guessed timer kind (startNow is set only
    // for startIn and none).
    _ when unknownTimer && v.handLate =>
      (S.zetNuAan, S.klaarRondZin(clockAt(ready))),
    // R8 #6: "Klaar rond {K}." also after "Zet hem nu aan".
    _ when instr.startNow => (
        S.zetNuAan,
        S.klaarRondZin(clockAt(v.readyUtc))
      ),
    _ when unknownTimer => (
        S.laatRondStarten(clockAt(start)),
        S.klaarRondZin(clockAt(ready))
      ),
    TimerKind.readyIn => (
        S.zetTimerOp(S.uren(instr.delay!)),
        S.klaarRondZin(clockAt(v.readyUtc))
      ),
    // R8 #6 (kernflow §1): "Klaar rond {K}." after every clock time.
    TimerKind.startIn => (
        S.zetTimerOp(S.uren(instr.delay!)),
        '${S.startZelfRond(clockAt(v.shownStartUtc))}${S.zinTussen}'
            '${S.klaarRondZin(clockAt(v.readyUtc))}'
      ),
    TimerKind.endTime => (S.eindtijd(endTimeClock(instr)), ''),
    TimerKind.none => (
        S.startOm(clockAt(v.shownStartUtc)),
        S.klaarRondZin(clockAt(v.readyUtc))
      ),
  };
  return DaySentence(
      applianceId: v.applianceId,
      act: smallAfterColon(_noStop(doen)),
      after: daarna);
}

/// The sentence for an appliance to switch on by hand at [startUtc]
/// (core/day_inputs.dart, handStartsFor): its timer cannot reach the sun.
DaySentence handSentence(String applianceId, DateTime startUtc) => DaySentence(
    applianceId: applianceId,
    act: smallAfterColon(_noStop(S.startOm(clockAt(startUtc)))),
    after: '');

/// The one reason at the end of the message (kernflow §1): "Zon
/// 10:30–14:30." on a sunny day, "Wisselend zonnig: 10:30–14:30." on a
/// mixed one.
String sunReason(DayPlan plan) {
  final w = windowText(plan.windowStartUtc!, plan.windowEndUtc!);
  return plan.sky == DayVerdict.zonnig
      ? S.redenZon(w)
      : S.redenWisselend(w);
}

/// Whether [v]'s act is a relative timer setting ("zet de timer op 2
/// uur"), which is right only at the moment it is read.
bool isRelativeAct(RunView v) =>
    !v.instr.startNow &&
    !v.instr.beyondTimerRange &&
    (v.instr.kind == TimerKind.readyIn || v.instr.kind == TimerKind.startIn);

/// update 4 (a50 #12): a grey day's general line, when no better day or
/// chance is worth naming ([LowSun.generic], [HeadKind.generic]): [S.bewaarDeWas]
/// ("Moet het toch? Dan komt de stroom vooral van het net."); off-grid,
/// where there is no grid, [S.bewaarDeWasOffGrid]. One rule for Today, the widget and
/// the message.
String greyGenericLine({required bool offGrid}) =>
    offGrid ? S.bewaarDeWasOffGrid : S.bewaarDeWas;
