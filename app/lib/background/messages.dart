import 'package:flutter/foundation.dart';

import '../core/day_plan.dart';
import '../core/day_sentence.dart';
import '../core/off_grid.dart';
import '../core/place_clock.dart';
import '../core/outage_text.dart';
import '../core/price_advice.dart' show QuietHours, kAwakeUntilHour;
import '../core/price_plan.dart';
import '../core/run_clock.dart';
import '../core/run_view.dart';
import '../core/week_ahead.dart';
import '../core/when_away.dart';
import '../data/settings.dart' show Settings, timerUnknown;
import '../l10n/strings.dart';

// The texts of the morning, evening and weekly messages: pure functions,
// so they are testable without the notification plugin
// (notifications.dart schedules them).

/// BACKLOG-DEVICES (M7, kRunOngoing): the ongoing notification's text,
/// "Wasmachine klaar rond 15:00" (the ready time on the roof's clock).
String runOngoingText(String applianceId, DateTime readyUtc) =>
    S.lopendKlaarRond(S.applianceName(applianceId), clockAt(readyUtc));

/// M7: how long the ongoing notification of a run ready at [readyUtc]
/// stays, seen at [nowUtc]: until a minute after it; null when that time
/// passed or is more than a day away (a timer set for tomorrow does not
/// sit in the status bar all night and day).
Duration? ongoingTimeout(DateTime readyUtc, DateTime nowUtc) {
  final left = readyUtc.difference(nowUtc);
  if (left <= Duration.zero || left > const Duration(hours: 24)) return null;
  return left + const Duration(minutes: 1);
}

/// N6 startcount1 (kStartCountdown): the ongoing notification's text
/// before the start, "Wasmachine gaat aan rond 12:00, klaar rond 14:00"
/// (both on the roof's clock); the phone counts down to the start beside
/// it.
String runStartingText(
        String applianceId, DateTime startUtc, DateTime readyUtc) =>
    S.lopendAanRond(
        S.applianceName(applianceId), clockAt(startUtc), clockAt(readyUtc));

/// N6: a start this close (or closer) is not counted down: the line
/// would change again almost at once. Then only "klaar rond" (M7).
const startCountdownMin = Duration(minutes: 5);

/// fixer 97: a start further away than this is not counted down either:
/// then only "klaar rond" (M7), as before N6. The "klaar rond" line that
/// takes over at the start is planned with an inexact alarm, which
/// Android may hold back for a large part of the wait (Doze, batching:
/// https://developer.android.com/develop/background-work/services/alarms#inexact);
/// a late one would show a stale "klaar rond" with its full timeout.
/// Own choice, no source: an hour keeps that delay short.
const startCountdownMax = Duration(hours: 1);

/// N6: how long the countdown to [startUtc] stays, seen at [nowUtc]: until
/// the start, where the "klaar rond" line ([runOngoingText]) takes over.
/// Null when there is nothing to count down: the start is less than
/// [startCountdownMin] away (or passed) or more than [startCountdownMax],
/// or the run has no ongoing line at all ([ongoingTimeout]: ready more
/// than a day away, or passed).
Duration? startCountdownTimeout(
    DateTime startUtc, DateTime readyUtc, DateTime nowUtc) {
  if (ongoingTimeout(readyUtc, nowUtc) == null) return null;
  if (!readyUtc.isAfter(startUtc)) return null;
  final left = startUtc.difference(nowUtc);
  return left < startCountdownMin || left > startCountdownMax ? null : left;
}

/// M7: the notification id per appliance, the same in every isolate (a
/// tap in a message logs in the background; "Ongedaan maken" may come
/// from the app): 100 up to [ongoingIdEnd], apart from the fixed ids 1–9
/// and the ahead ids. A million buckets, not a thousand: two appliances of
/// one household would share a line (the second one's replacing the
/// first's) far more often than any phone holds appliances.
int ongoingIdOf(String applianceId) {
  var h = 0;
  for (final c in applianceId.codeUnits) {
    h = (h * 31 + c) % 1000000;
  }
  return 100 + h;
}

/// The first id after the ones [ongoingIdOf] gives.
const ongoingIdEnd = 1000100;

/// BACKLOG-DEVICES (B3, kEveningBattery): below this, the home battery's
/// evening estimate is not worth a line (as Today's battery line,
/// ui/today/battery_line.dart kBatteryLineMinKwh).
const kEveningBatteryMinKwh = 0.5;

/// BACKLOG-DEVICES (B3, kEveningBattery): the one line the evening message
/// adds about TONIGHT's home battery, "Wasdroger: vanavond uit je batterij,
/// vanaf 21:00" (Today's row, S.accuRij): the first run of [tonight]'s plan
/// that runs from the battery and starts at or after [deliveryUtc]. Null
/// when there is no estimate (no battery size filled in, off-grid, no
/// forecast), when the estimate has too little for the evening, or when no
/// such run is still to come. Never a message of its own.
String? eveningBatteryLine(DayPlan? tonight, DateTime deliveryUtc) {
  final b = tonight?.battery;
  if (b == null || b.eveningKwh < kEveningBatteryMinKwh) return null;
  final runs = [
    for (final r in b.runs)
      if (!r.startUtc.isBefore(deliveryUtc)) r,
  ]..sort((a, c) => a.startUtc.compareTo(c.startUtc));
  if (runs.isEmpty) return null;
  final r = runs.first;
  return S.accuRij(S.applianceName(r.appliance.id), clockAt(r.startUtc));
}

/// [body] with [eveningBatteryLine] under it, as its own line.
/// Fixer 23: as a sentence, and the way to the plan stays last, as in
/// the morning message.
String withEveningBattery(String body, String? line) {
  if (line == null) return body;
  final tik = body.endsWith(S.tikVoorPlan);
  final rest =
      tik ? body.substring(0, body.length - S.tikVoorPlan.length) : body;
  return '$rest\n$line${S.zinPunt}${tik ? '\n${S.tikVoorPlan.trim()}' : ''}';
}

/// Evening message about TOMORROW, phrased as read at the evening time
/// ([deliveryUtc]): "Zet de vaatwasser vanavond op klaar over 15 uur."
/// Falls back to a plain line when tomorrow's start is beyond the
/// appliance timer's reach. Times as on Today (core/run_view.dart).
///
/// [greyAfter]: grey days follow tomorrow ([WeekOutlook.grabDay]); the
/// message then ends with that instead of "tap for your plan".
///
/// [byHand]: a second machine is switched on by hand (handStartsFor): the
/// message then also ends with the way to the plan.
///
/// [unknownAll]: nobody answered the timer question yet ([timerUnknown]).
/// Logic round 3 (15 November 2026): then the act is a clock time, as the
/// morning message and Today say it (kernflow, choice 1: never a guessed
/// timer setting); before, the evening message said "zet vanavond de
/// timer op 15 uur" from the default timer.
({String title, String body})? buildEveningMessage(
  DayPlan tomorrowPlan,
  DateTime deliveryUtc, {
  bool greyAfter = false,
  bool unknownAll = false,
  bool byHand = false,
}) {
  if (tomorrowPlan.verdict == DayVerdict.weinigZon ||
      tomorrowPlan.windowStartUtc == null ||
      tomorrowPlan.runs.isEmpty) {
    return null;
  }
  final window =
      windowText(tomorrowPlan.windowStartUtc!, tomorrowPlan.windowEndUtc!);
  final title = S.avondTitel(
      sunny: tomorrowPlan.sky == DayVerdict.zonnig, window: window);

  // update 4 (a50 #9): the lead by Today's rule ([leadFirst]): a timer
  // that can be set tonight before a run without one.
  final first =
      leadFirst(runViews(tomorrowPlan, deliveryUtc), unknownAll: unknownAll)
          .first;
  final instr = first.instr;
  // The name and the value first: a collapsed notification shows one line.
  final name = S.applianceName(first.applianceId);
  final unknown = unknownAll && !instr.startNow;
  final body = switch (instr.kind) {
    // fixer 22 (r58): the morning message's and Today's words ("laat hem
    // rond 10:00 starten"), with a timer or by hand.
    _ when unknown => S.avondLaatRond(name, clockAt(first.steadyStartUtc)),
    // Beyond the timer's reach tonight: a whole sentence (review 6, §5.2),
    // "vanavond hoeft niets. Zet de timer morgenochtend."
    _ when first.settableFromUtc != null &&
            handStartInMorning(
                first.settableFromUtc!, first.run.startUtc, deliveryUtc) =>
      S.avondStartOm(name, clockAt(first.shownStartUtc)),
    _ when first.settableFromUtc != null => timerFromText(
        first.settableFromUtc!, deliveryUtc,
        nextMorning: () => S.avondHoeftNiets(name),
        from: (t, {required otherDay}) => _vanaf(name, t, otherDay)),
    TimerKind.readyIn =>
      S.avondKlaarOver(name, S.uren(instr.delay!), clockAt(first.readyUtc)),
    TimerKind.startIn =>
      S.avondStartOver(name, S.uren(instr.delay!), _startAt(first)),
    TimerKind.endTime => S.avondEindtijd(name, endTimeClock(instr)),
    TimerKind.none => S.avondStartOm(name, clockAt(first.shownStartUtc)),
  };
  // Planned after the sunny window: how much the sun covers.
  final pct = tomorrowPlan.afterSunPct(first.applianceId);
  // Group H (72): Japanese writes no space after 。 ([Strings.zinTussen]).
  final dekt = pct == null ? '' : '${S.zinTussen}${S.dektMetZon(pct)}';
  // The power goes off before the start: the timer may lose its setting.
  final cut = unknown
      ? ''
      : timerCutLines(
              [first], deliveryUtc, tomorrowPlan.quiet?.allOutages)
          .map((l) => '\n$l')
          .join();
  // More appliances: the plan in the app has them all.
  final more = greyAfter
      ? S.grijsNa
      : tomorrowPlan.runs.length > 1 || byHand
          ? S.tikVoorPlan
          : '';
  // Beyond the timer's reach tonight: no act to lead with.
  if (first.settableFromUtc != null && !unknown) {
    return (title: title, body: '$body$dekt$more$cut');
  }
  // Kernflow B1 (§1, "De avond ervoor"): the act is the title ("Wasmachine:
  // zet vanavond de timer op 15 uur"), then when it is done and the one
  // reason, tomorrow's sun ("Morgen zonnig: 10:30–14:30.").
  // Split on the sentence with stand-ins for the hours and the time: an
  // abbreviation in them ("14 val.") is no sentence end.
  final uren = instr.delay == null ? '' : S.uren(instr.delay!);
  final template = switch (instr.kind) {
    _ when unknown => body,
    TimerKind.readyIn => S.avondKlaarOver('\u0003', '\u0001', '\u0002'),
    TimerKind.startIn => S.avondStartOver('\u0003', '\u0001', '\u0002'),
    _ => body,
  };
  final tijd = instr.kind == TimerKind.readyIn
      ? clockAt(first.readyUtc)
      : _startAt(first);
  // The name too: an own name ("Wasm. zolder") is no sentence end.
  String fill(String t) => t
      .replaceAll('\u0001', uren)
      .replaceAll('\u0002', tijd)
      .replaceAll('\u0003', name);
  final (h, t) = eveningHeadTail(template,
      split: !unknown &&
          (instr.kind == TimerKind.readyIn ||
              instr.kind == TimerKind.startIn));
  final head = fill(h), tail = fill(t);
  // a25fix4 (texts-4): a start at a clock time ("start om 23:00") is
  // followed by when it is done, as the morning message and Today say it
  // (R8 #6, "Klaar rond {K}." after every clock time).
  final ready = unknown
      ? round5(first.steadyStartUtc.add(first.run.appliance.programDuration))
      : first.readyUtc;
  final klaar = tail.isEmpty && (unknown || instr.kind == TimerKind.none)
      ? S.klaarRondZin(clockAt(ready))
      : '';
  // Fixer 23: the hours count from the evening time and the message
  // stays till midnight; read later, the start to aim for, as the
  // morning message says it ([S.meldingLaterStart]).
  // A timer that counts to the end is set by the finish time, as in
  // morningBodyWithPlan (fixer 22, r56).
  final later = unknown || !isRelativeAct(first)
      ? ''
      : instr.kind == TimerKind.readyIn
          ? S.meldingLaterKlaar(clockAt(first.readyUtc))
          : S.meldingLaterStart(clockAt(first.shownStartUtc));
  final reason = '$title${S.zinPunt}';
  return (
    title: head,
    body: '${[tail, klaar, later, reason].where((t) => t.isNotEmpty).join(S.zinTussen)}$dekt$more$cut'
  );
}

/// Kernflow B1: an evening sentence ("Wasmachine: zet vanavond de timer op
/// 15 uur. Dan is hij morgen rond 11:40 klaar.") as the message's title
/// (the act, without its full stop) and text (what follows). The existing
/// translations stay: [split] only for the two sentences of a timer in
/// hours, at the first sentence end; else all of it is the title.
@visibleForTesting
(String, String) eveningHeadTail(String sentence, {required bool split}) {
  String noStop(String t) =>
      t.endsWith('.') || t.endsWith('。') ? t.substring(0, t.length - 1) : t;
  if (split) {
    for (final end in const ['. ', '。']) {
      final i = sentence.indexOf(end);
      if (i > 0 && i + end.length < sentence.length) {
        return (
          sentence.substring(0, i),
          sentence.substring(i + end.length).trim()
        );
      }
    }
  }
  return (noStop(sentence.trim()), '');
}

/// When a start-in timer set now starts the run: the start Today shows
/// (core/run_view.dart: now plus the delay, to five minutes).
String _startAt(RunView v) => clockAt(v.shownStartUtc);

/// Beyond the timer's reach: "set it from 23:00", the same rule as on
/// Today ([timerFromText]); a time in the small hours of another day
/// becomes "tomorrow morning".
///
/// fixer 22 (r60): [night] (the evening message about a cheap night): the
/// run itself is in the small hours, so "tomorrow morning" would be too
/// late; then always the clock time ("Stel hem in vanaf 02:30").
String _tooFar(String name, DateTime settableFromUtc, DateTime nowUtc,
        {bool night = false}) =>
    timerFromText(settableFromUtc, nowUtc,
        nextMorning: () => night
            ? S.avondVanaf(name, hhmm(placeFields(settableFromUtc)))
            : S.avondTeVer(name),
        from: (t, {required otherDay}) => _vanaf(name, t, otherDay));

/// F13 (verbeteringen ronde 2): "Stel hem in vanaf 13:00", with "morgen"
/// when that moment is tomorrow: the evening message is read the day
/// before, and 13:00 alone read as this afternoon's, long gone.
String _vanaf(String name, String hhmm, bool otherDay) =>
    otherDay ? S.fAvondVanafMorgen(name, hhmm) : S.avondVanaf(name, hhmm);

/// The winter Sunday message: "Beste wasdag: donderdag".
/// GROUP-L (angle 119): without a washing machine or dryer ([laundry]
/// false) "Beste dag voor je apparaten: donderdag".
({String title, String body})? buildWeekMessage(DayOutlook? best,
    {bool laundry = true}) {
  if (best == null || best.fromUtc == null) return null;
  return (
    title: laundry
        ? S.weekTitel(best.day.weekday)
        : S.weekTitelApparaten(best.day.weekday),
    body: S.weekTekst(windowText(best.fromUtc!, best.toUtc!))
  );
}

/// Pure builder for the morning notification text, so it is unit-testable.
/// Returns null on days not worth a notification (rule: max calm, no spam),
/// and when every planned run is already over at [nowUtc] (a late
/// notification time must never say "klaar over 0 uur").
/// Speaks about the first run that can still be followed, with the times
/// of Today (core/run_view.dart).
///
/// [greyAfter]: grey days follow ([WeekOutlook.grabDay]): the message ends
/// with that instead of "tap for your plan". [cheapLine]: with a price
/// contract, the cheapest moment for what does not fit in the sun
/// ("Goedkoopste moment: 23:00–01:00 (Wasdroger)"), in its place.
///
/// Kernflow B1 (§1, one sentence): the title is the act of the first run
/// ("Wasmachine: zet de timer op 2 uur"), the text its clock time and
/// one reason ("Klaar rond 11:40. Zon 10:30–14:30."). A first run beyond
/// its timer's reach keeps the weather as the title. [unknownIds] /
/// [unknownAll]: "Weet ik niet" per machine, or the timer question not
/// answered yet: a clock time instead of a timer setting.
///
/// c5pkg2 (concurrentie p2-B): [carLine], the car's line
/// ([morningCarLine], "Auto: laden kan van 11:00 tot 15:00."), takes the
/// place of "Tik voor je hele plan" (the opened message still ends with
/// it, [morningBodyWithPlan]); [greyAfter] and [cheapLine] go first.
({String title, String body})? buildMorningMessage(
  DayPlan plan,
  DateTime nowUtc, {
  bool greyAfter = false,
  String? cheapLine,
  String? carLine,
  Set<String> unknownIds = const {},
  bool unknownAll = false,
}) {
  if (plan.verdict == DayVerdict.weinigZon ||
      plan.windowStartUtc == null ||
      plan.runs.isEmpty) {
    return null;
  }
  final title = S.ochtendTitel(
      sunny: plan.sky == DayVerdict.zonnig,
      window: windowText(plan.windowStartUtc!, plan.windowEndUtc!));

  final upcoming = leadFirst([
    for (final v in runViews(plan, nowUtc))
      if (!v.over) v,
  ], unknownIds: unknownIds, unknownAll: unknownAll);
  if (upcoming.isEmpty) return null;
  final more = greyAfter
      ? S.grijsNa
      : cheapLine != null
          // a25fix4 (texts-7): no Latin space or full stop in Japanese.
          ? '${S.zinTussen}$cheapLine${S.zinPunt}'
          : carLine != null
              ? '${S.zinTussen}$carLine'
              : upcoming.length > 1
                  ? S.tikVoorPlan
                  : '';
  final first = upcoming.first;
  final pct = plan.afterSunPct(first.applianceId);
  // u2today (D15): with the timer not known the act is a clock time,
  // which no timer's reach limits: the sentence, as Today's head says it.
  if (!first.instr.startNow &&
      first.settableFromUtc != null &&
      !_unknown(first, unknownIds, unknownAll)) {
    return (title: title, body: _fit(first, nowUtc, more, afterSunPct: pct));
  }
  final sentence = runSentence(first,
      unknownTimer: _unknown(first, unknownIds, unknownAll));
  final parts = [
    sentence.after,
    if (pct != null) S.dektMetZon(pct),
    sunReason(plan),
  ];
  return (title: _noStop(sentence.head), body: _fitTail(parts, more));
}

/// "Vaatwasser: zet aan vlak voor je weggaat. …": one line for Today and
/// the morning message ([leaveStarts]).
String leaveLine(LeaveStart l) => S.voorVertrek(S.applianceName(l.applianceId),
    (l.share * 100).round(), (l.eveningShare * 100).round());

/// The morning message of a day nobody is home with nothing on a timer:
/// what to switch on before leaving ([leaveStarts]). Null without any, or
/// when it comes more than an hour after people usually leave.
({String title, String body})? buildLeaveMessage(
    Settings s, DayPlan plan, DateTime day, DateTime notifyUtc,
    {Set<String> except = const {}}) {
  if (plan.runs.isNotEmpty ||
      plan.windowStartUtc == null ||
      plan.windowCuts.isNotEmpty) {
    return null;
  }
  final starts = [
    for (final l in leaveStarts(s, plan, day, except: except))
      if (notifyUtc.isBefore(l.startUtc.add(const Duration(hours: 1)))) l
  ];
  if (starts.isEmpty) return null;
  return (
    title: S.ochtendTitel(
        sunny: plan.sky == DayVerdict.zonnig,
        window: windowText(plan.windowStartUtc!, plan.windowEndUtc!)),
    body: starts.map(leaveLine).join('\n')
  );
}

/// Kernflow B1: whether [v] gets the clock-time act ("Weet ik niet").
bool _unknown(RunView v, Set<String> ids, bool all) =>
    all ||
    (v.run.appliance.timerKind == TimerKind.none &&
        ids.contains(v.applianceId));

/// update 4 (a50 #9): [runs] with the run the message leads with first,
/// by Today's rule for its head (kernflow §1 rules 3 and 4): the first
/// run that asks for a tap now ([asksTapNow]) or has a clock-time act
/// (timer not known); else the first run. So the title, the first button
/// and Today's big line are about the same appliance.
List<RunView> leadFirst(List<RunView> runs,
    {Set<String> unknownIds = const {}, bool unknownAll = false}) {
  final i = runs.indexWhere((v) =>
      asksTapNow(v) || (!v.over && _unknown(v, unknownIds, unknownAll)));
  if (i <= 0) return runs;
  return [runs[i], ...runs.take(i), ...runs.skip(i + 1)];
}

/// A title has no full stop ("Wasmachine: zet de timer op 2 uur").
String _noStop(String t) => t.endsWith('.') || t.endsWith('。')
    ? t.substring(0, t.length - 1)
    : t;

/// The message's text under the act: the clock time, then the reason
/// ([parts], in that order), then [more]. Within [kMorningMax] where it
/// can: the reason goes first, then the clock time.
String _fitTail(List<String> parts, String more) {
  final p = [for (final t in parts) if (t.isNotEmpty) t];
  final tries = [
    for (var n = p.length; n >= 1; n--) '${p.take(n).join(S.zinTussen)}$more',
  ];
  if (tries.isEmpty) return more.trim();
  return tries.firstWhere((t) => t.length <= kMorningMax,
      orElse: () => tries.last);
}

/// R5-B (user test, notifications 1–3): the lines under the morning
/// message's first line, read when the message is opened: what to set
/// for the next runs too (the message has a button "Timer gezet" for
/// them, so their hours belong in it; at most [maxMorningLines] runs in
/// all), "Tik voor je hele plan" when there are more or when the first
/// line ended on something else ("Daarna minder zon."), and, with a
/// timer in hours, what to do when the message is read later. [body]:
/// the message as [buildMorningMessage] made it. Unchanged without
/// anything to add.
///
/// Kernflow B1: the later lines in the sentence's words, and the clock
/// time to aim for when it is read later ("Zet je hem later? Kies de
/// stand waarmee hij rond 09:30 start.").
///
/// [byHand]: the machines to switch on by hand (handStartsFor), as Today
/// says them under the plan.
String morningBodyWithPlan(String body, DayPlan plan, DateTime nowUtc,
    {Set<String> unknownIds = const {},
    bool unknownAll = false,
    Map<String, DateTime> byHand = const {}}) {
  final upcoming = leadFirst([
    for (final v in runViews(plan, nowUtc))
      if (!v.over) v,
  ], unknownIds: unknownIds, unknownAll: unknownAll);
  if (upcoming.isEmpty) return body;
  final shown = upcoming.take(maxMorningLines).toList();
  final relative = [
    for (final v in shown)
      if (isRelativeAct(v) && !_unknown(v, unknownIds, unknownAll)) v,
  ].firstOrNull;
  // GROUP-U (angles 202, 206): "Zet je hem later? …" stands right under
  // the run it is about. Before, it came after the lines of the other
  // appliances, where "hem" read as the last one named (the dryer).
  // fixer 22 (r56): a timer that counts to the end ("klaar over") is set
  // by the finish time, so the line names that one.
  // A timer in steps of two hours or more: twenty minutes later no setting
  // ends near that time, and Today names another one. So the line points
  // to the app.
  final later = relative == null
      ? null
      : relative.run.appliance.timerStep >= const Duration(hours: 2)
      ? S.meldingLaterApp
      : relative.instr.kind == TimerKind.readyIn
          ? S.meldingLaterKlaar(clockAt(relative.readyUtc))
          : S.meldingLaterStart(clockAt(relative.shownStartUtc));
  Iterable<String> cutLines(List<RunView> views) =>
      timerCutLines(views, nowUtc, plan.quiet?.allOutages, except: {
        for (final v in views)
          if (_unknown(v, unknownIds, unknownAll)) v.applianceId,
      });
  final lines = [
    if (later != null && identical(relative, shown.first)) later,
    for (final v in shown.skip(1)) ...[
      !v.instr.startNow &&
              v.settableFromUtc != null &&
              !_unknown(v, unknownIds, unknownAll)
          ? _morningLine(v, nowUtc,
              afterSunPct: plan.afterSunPct(v.applianceId))
          : runSentence(v, unknownTimer: _unknown(v, unknownIds, unknownAll))
              .line(switch (plan.afterSunPct(v.applianceId)) {
                final int pct => S.dektMetZon(pct),
                _ => '',
              }),
      if (later != null && identical(relative, v)) later,
    ],
    for (final e in byHand.entries) handSentence(e.key, e.value).line(''),
    // The power goes off before a start: the timer may lose its setting.
    ...cutLines(shown),
  ];
  // The way to the plan never falls away (also after "Daarna minder
  // zon."); it stands last.
  final first = body.endsWith(S.tikVoorPlan)
      ? body.substring(0, body.length - S.tikVoorPlan.length)
      : body;
  final tail = [
    ...lines,
    if (upcoming.length > 1) S.tikVoorPlan.trim(),
  ];
  return tail.isEmpty ? body : '$first\n${tail.join('\n')}';
}

/// Group BL: the lines of a morning message ([title] over [body]) once the
/// runs in [done] are set: without their act, clock times and "Zet je hem
/// later?", so "Genoteerd" is followed by what is left. Before, the first
/// line under "Wasmachine: timer gezet." still said "Wasmachine: zet de
/// timer op 5 uur". A block starts at a line with the name of an appliance
/// in [ids] and runs to the next one, or to "Tik voor je hele plan". As it
/// was when none of the runs in [open] has a line of its own.
String messageWithoutDone(String title, String body,
    {required Set<String> done,
    required Iterable<String> open,
    required Iterable<String> ids}) {
  final whole = '$title\n$body';
  final names = {for (final id in ids) id: S.applianceName(id)};
  String? nameOf(String line) {
    for (final e in names.entries) {
      if (!line.startsWith(e.value)) continue;
      final rest = line.substring(e.value.length).trimLeft();
      if (rest.startsWith(':') || rest.startsWith('：')) return e.key;
    }
    return null;
  }

  final kept = <String>[];
  final left = <String>{};
  var drop = false;
  for (final line in whole.split('\n')) {
    final id = nameOf(line);
    if (id != null) {
      drop = done.contains(id);
      if (!drop) left.add(id);
    } else if (line == S.tikVoorPlan.trim()) {
      drop = false;
    }
    if (!drop) kept.add(line);
  }
  return open.any(left.contains) ? kept.join('\n') : whole;
}

/// The most runs the morning message names when opened
/// ([morningBodyWithPlan]).
const maxMorningLines = 3;

/// The morning message for a household without panels: its plan on the
/// price (core/price_plan.dart, as Today's card), [plan] being that plan
/// as a day ([pricePlanAsDay]). "Vandaag goedkoop: 13:00–15:00" and what
/// to set for the first run, as the sunny morning message says it. Null
/// when the time does not matter, or nothing is left to do at [nowUtc].
///
/// u1surf (C5): [unknownIds] / [unknownAll] as [buildMorningMessage]: with
/// the timer not known a clock time ("laat hem rond 23:00 starten"),
/// never a guessed timer setting next to a "Geregeld" button.
({String title, String body})? buildPriceMorningMessage(
    PricePlan price, DayPlan plan, DateTime nowUtc,
    {Set<String> unknownIds = const {}, bool unknownAll = false}) {
  if (price.flat || price.runs.isEmpty) return null;
  final upcoming = leadFirst([
    for (final v in runViews(plan, nowUtc))
      if (!v.over) v,
  ], unknownIds: unknownIds, unknownAll: unknownAll);
  if (upcoming.isEmpty) return null;
  final cheap = price.cheapWindow;
  // update 4: the words of Today's price head (tariff_day.dart): a cheap
  // stretch from [kAwakeUntilHour] or after midnight is "Vannacht
  // goedkoop", the daytime of tomorrow "Morgen goedkoop".
  final first = price.runs.first;
  final title = cheap == null
      ? S.planVoor(isToday: !first.nextDay)
      : cheapSpanAtNight(first, cheap)
          ? S.prijsVannachtTitel(windowText(cheap.fromUtc, cheap.toUtc))
          : S.prijsGoedkoopTitel(windowText(cheap.fromUtc, cheap.toUtc),
              isToday: !first.nextDay);
  final more = upcoming.length > 1 ? S.tikVoorPlan : '';
  return (
    title: title,
    body: _fit(upcoming.first, nowUtc, more,
        unknown: runTimerUnknown(upcoming.first,
            unknownIds: unknownIds, unknownAll: unknownAll))
  );
}

/// r4-m2 (review 4, #43): the evening message without panels, only when
/// the coming night really is the cheapest: the plan on the price seen
/// from the evening ([price], [plan] as a day, [pricePlanAsDay]) starts
/// its first run in the night (from [kAwakeUntilHour], or after midnight:
/// [CheapRun.overnight]; so cheaper than the rest of the evening and than
/// tomorrow's daytime, [CheapRun.nextDay]) in a cheap stretch
/// ([PricePlan.cheapWindow]). "Vannacht goedkoop: 02:00–05:00" and what to
/// set, as the morning message says it ("Wasmachine: Zet de timer op 5
/// uur. Klaar rond 06:40."). Null on any other evening.
///
/// u1surf (C5): [unknownIds] / [unknownAll] as [buildPriceMorningMessage].
({String title, String body})? buildPriceEveningMessage(
    PricePlan price, DayPlan plan, DateTime deliveryUtc,
    {Set<String> unknownIds = const {}, bool unknownAll = false}) {
  if (price.flat || price.runs.isEmpty) return null;
  final first = price.runs.first;
  final cheap = price.cheapWindow;
  // At night: after midnight, or from [kAwakeUntilHour] (a night tariff
  // from 23:00); never tomorrow in the daytime.
  final night = first.overnight ||
      (!first.nextDay &&
          placeFields(first.startUtc).hour >= kAwakeUntilHour &&
          sameDate(placeFields(first.startUtc), placeFields(deliveryUtc)));
  if (!night || cheap == null) return null;
  // a25fix4 (texts-3): the lead by Today's rule ([leadFirst]), as the
  // price morning and the sun evening message: a timer that can be set
  // tonight before a run without one.
  final upcoming = leadFirst([
    for (final v in runViews(plan, deliveryUtc))
      if (!v.over) v,
  ], unknownIds: unknownIds, unknownAll: unknownAll);
  if (upcoming.isEmpty || upcoming.first.instr.startNow) return null;
  // The night's cheap stretch, never before the message itself.
  final from =
      cheap.fromUtc.isBefore(deliveryUtc) ? deliveryUtc : cheap.fromUtc;
  final more = upcoming.length > 1 ? S.tikVoorPlan : '';
  return (
    title: S.prijsVannachtTitel(windowText(from, cheap.toUtc)),
    body: _fit(upcoming.first, deliveryUtc, more,
            night: true,
            unknown: runTimerUnknown(upcoming.first,
                unknownIds: unknownIds, unknownAll: unknownAll)) +
        timerCutLines(
                [upcoming.first], deliveryUtc, plan.quiet?.allOutages,
                except: unknownAll ? {upcoming.first.applianceId} : unknownIds)
            .map((l) => '\n$l')
            .join(),
  );
}

/// When the morning message without panels goes out: at [notifyUtc] (the
/// time in Settings), or, when the first run of [plan] (the plan on the
/// price, [pricePlanAsDay]) is then further ahead than its timer reaches,
/// at the moment the timer can be set, if that is later the same day and
/// before [kAwakeUntilHour]. The simulation of 6 November 2026 found every
/// weekday at 07:30 "too far ahead for your timer, set it from 13:00"
/// (Dutch night tariff, a 12-hour timer): a message about something to do
/// six hours later.
///
/// u1surf (C5): with the timer not known ([unknownIds] / [unknownAll]) the
/// act is a clock time, which needs no timer's reach: at [notifyUtc].
///
/// a25fix4 (background-4): never inside the quiet hours [quiet] ("Niet
/// plannen tussen"): a moved moment that falls in them goes to their end,
/// when that is still the same day, before [kAwakeUntilHour] and before
/// the run; else the message stays at [notifyUtc].
DateTime priceMorningAt(DayPlan plan, DateTime notifyUtc,
    {Set<String> unknownIds = const {},
    bool unknownAll = false,
    QuietHours? quiet}) {
  final first = [
    for (final v in runViews(plan, notifyUtc))
      if (!v.over) v,
  ].firstOrNull;
  final from = first?.settableFromUtc;
  if (first == null || first.instr.startNow || from == null) return notifyUtc;
  if (runTimerUnknown(first, unknownIds: unknownIds, unknownAll: unknownAll)) {
    return notifyUtc;
  }
  final at = placeTime(from);
  if (!from.isAfter(notifyUtc) ||
      !sameDate(at, placeTime(notifyUtc)) ||
      at.hour >= kAwakeUntilHour) {
    return notifyUtc;
  }
  if (quiet != null && quiet.containsWall(at)) {
    final end = placeDateUtc(at.year, at.month, at.day, quiet.toHour);
    final endAt = placeTime(end);
    if (end.isAfter(from) &&
        sameDate(endAt, at) &&
        endAt.hour < kAwakeUntilHour &&
        end.isBefore(first.run.startUtc)) {
      return end;
    }
    return notifyUtc;
  }
  return from;
}

/// The morning message on the price: when it goes out ([priceMorningAt])
/// and the plan as Today makes it at that moment ([planAt]). Before, a
/// message that waited until the evening told the plan of the morning: a
/// machine Today had by then could be missing, and the times differ.
({PricePlan? price, DayPlan? plan, DateTime atUtc}) priceMorningPlan(
    Settings s,
    DateTime notifyUtc,
    PricePlan? Function(DateTime nowUtc) planAt) {
  var atUtc = notifyUtc;
  var price = planAt(atUtc);
  if (price == null || price.runs.isEmpty) {
    return (price: price, plan: null, atUtc: atUtc);
  }
  var plan = pricePlanAsDay(price, s);
  // The later plan may begin with another run, set at another moment.
  for (var i = 0; i < 3; i++) {
    final later = priceMorningAt(plan, atUtc,
        unknownIds: s.timerUnknownIds,
        unknownAll: timerUnknown(s),
        quiet: s.quietRange);
    if (later == atUtc) break;
    atUtc = later;
    final then = planAt(atUtc);
    if (then == null || then.runs.isEmpty) break;
    price = then;
    plan = pricePlanAsDay(then, s);
  }
  return (price: price, plan: plan, atUtc: atUtc);
}

/// A morning message stays short ([kMorningMax]): the clock time after
/// the act ("Klaar rond 11:40.") only when it fits; the act itself always.
///
/// [afterSunPct]: the run is planned after the sunny window
/// ([DayPlan.afterSunPct]): "Dekt ± 70% met zon." follows the act.
String _fit(RunView first, DateTime nowUtc, String more,
    {int? afterSunPct, bool unknown = false, bool night = false}) {
  final full = _morningLine(first, nowUtc,
      afterSunPct: afterSunPct, unknown: unknown, night: night);
  final short = _morningLine(first, nowUtc,
      short: true, afterSunPct: afterSunPct, unknown: unknown, night: night);
  // The act and what follows it ("grey days follow", the cheapest moment)
  // stay; the clock time goes first.
  // "Tap for your plan" is a plain ending: the whole line keeps it.
  if (more == S.tikVoorPlan || more.isEmpty) return '$full$more';
  final tries = ['$full$more', '$short$more'];
  return tries.firstWhere((t) => t.length <= kMorningMax,
      orElse: () => tries.last);
}

/// The most characters a morning message's text has, when it can (the
/// translation tests hold every language to it: messages stay short).
const kMorningMax = 80;

/// What to do now for [first], read at [nowUtc], in the words Today uses
/// for the same run (usability review of 6 November 2026, point 6):
/// "Wasmachine: Zet de timer op 6 uur. Klaar rond 15:00."
///
/// [unknown] (u1surf, C5): the timer is not known: the planned clock
/// time ([runClock]), as Today's head says it, also for a run further
/// ahead than a guessed timer would reach.
String _morningLine(RunView first, DateTime nowUtc,
    {bool short = false,
    int? afterSunPct,
    bool unknown = false,
    bool night = false}) {
  final instr = first.instr;
  final name = S.applianceName(first.applianceId);
  final dekt =
      afterSunPct == null ? '' : '${S.zinTussen}${S.dektMetZon(afterSunPct)}';
  // Further ahead than the timer reaches: when it can be set, as Today
  // and the evening message say.
  final clockAct = unknown && !instr.startNow;
  if (!clockAct && !instr.startNow && first.settableFromUtc != null) {
    if (handStartInMorning(
        first.settableFromUtc!, first.run.startUtc, nowUtc)) {
      return '${S.avondStartOm(name, clockAt(first.shownStartUtc))}$dekt';
    }
    return '${_tooFar(name, first.settableFromUtc!, nowUtc, night: night)}'
        '$dekt';
  }
  // a25fix4 (texts-4, texts-5): the act and its clock time from the one
  // sentence ([runSentence]), so a price message says what the sun
  // message and Today's head say ("Hij start zelf rond 11:30. Klaar rond
  // 14:00."), and a late run with the timer not known gets its finish
  // whatever the guessed timer kind.
  final sentence = runSentence(first, unknownTimer: unknown);
  final after = [
    if (!short && sentence.after.isNotEmpty) sentence.after,
    if (dekt.isNotEmpty) dekt.trim()
  ];
  return S.ochtendRegel(name, sentence.act, after.join(S.zinTussen));
}

/// The test message from Settings (review 6, §5.1): what a morning
/// message looks like, marked as an example in its title ("Voorbeeld: …")
/// and its first line. With [todayPlan] and something left to do at
/// [nowUtc]: today's own message. Otherwise a sample (a washing machine,
/// a timer of two hours), built from the same words.
///
/// update 4 (a50 #9): the same rules as the real message. [unknownIds] /
/// [unknownAll] as [buildMorningMessage]: with the timer not known the
/// sample says a clock time ("laat hem rond 09:40 starten"), never a
/// timer setting. [noPanels]: the sample has the price title ("Vandaag
/// goedkoop: …"), as the real message of a home without panels.
({String title, String body}) buildTestMessage(
    DayPlan? todayPlan, DateTime nowUtc,
    {Set<String> unknownIds = const {},
    bool unknownAll = false,
    bool noPanels = false}) {
  final real = todayPlan == null
      ? null
      : buildMorningMessage(todayPlan, nowUtc,
          unknownIds: unknownIds, unknownAll: unknownAll);
  if (real != null) {
    return (
      title: S.testMeldingTitel(real.title),
      body: '${S.testMeldingUitleg}\n${real.body}'
    );
  }
  final now = placeTime(nowUtc);
  DateTime at(int h, int m) =>
      placeDateUtc(now.year, now.month, now.day, h, m);
  final unknown = unknownAll || unknownIds.contains('wasmachine');
  final act = smallAfterColon(unknown
      ? S.laatRondStarten(clockAt(at(9, 40)))
      : S.zetTimerOp(S.uren(const Duration(hours: 2))));
  final line = S.ochtendRegel(
      S.applianceName('wasmachine'),
      _noStop(act),
      S.klaarRondZin(clockAt(at(11, 40))));
  final window = windowText(at(10, 30), at(14, 30));
  return (
    title: S.testMeldingTitel(noPanels
        ? S.prijsGoedkoopTitel(window, isToday: true)
        : S.ochtendTitel(sunny: true, window: window)),
    body: '${S.testMeldingUitleg}\n$line'
  );
}

/// The most "Aangezet" buttons a morning message gets. Android shows three:
/// at most two of these, and "Vandaag niet" (review 6, §5.4).
const maxMorningActions = 2;

/// One "Aangezet" button of the morning message: the appliance, and
/// whether the button says "Timer gezet" ([timer]) or "… aangezet".
/// [clock] (R8 #15): the head is a clock time ("laat hem rond 10:00
/// starten", the timer not known): the button says "Geregeld".
typedef MorningAction = ({String id, bool timer, bool clock});

/// The buttons the morning message at [nowUtc] gets: the runs that can
/// still be followed, in the order of the plan (the first is the one the
/// text is about), at most [maxMorningActions].
///
/// Labelled by Today's rule for the same moment: "Timer gezet" only when
/// the act is setting a timer (it has one and the text does not say
/// "zet nu aan"); a late run is switched on. A run further ahead than its
/// timer reaches gets no button: the text says to set the timer later,
/// and tapping "Timer gezet" now would be untrue.
List<MorningAction> morningActionRuns(DayPlan plan, DateTime nowUtc,
    {Set<String> unknownIds = const {}, bool unknownAll = false}) {
  if (plan.verdict == DayVerdict.weinigZon ||
      plan.windowStartUtc == null ||
      plan.runs.isEmpty) {
    return const [];
  }
  final out = <MorningAction>[];
  for (final v in runViews(plan, nowUtc)) {
    // R8 #15: the timer not known: the head is a clock time, and the
    // button says "Geregeld" (a timer set or switched on, either).
    final clock = !v.instr.startNow && _unknown(v, unknownIds, unknownAll);
    // u2today (D15): a clock time has no timer's reach to wait for.
    if (v.over || (v.instr.beyondTimerRange && !clock)) continue;
    final timer =
        !clock && !v.instr.startNow && v.instr.kind != TimerKind.none;
    // R8 #1: a run without a timer gets its button only once it is time
    // to switch it on (Today does the same, review 7 #11).
    if (!clock && !v.instr.startNow && v.instr.kind == TimerKind.none) {
      continue;
    }
    out.add((id: v.applianceId, timer: timer, clock: clock));
  }
  return out.take(maxMorningActions).toList();
}

/// Off-grid: the heads-up the evening before a tight day ("Morgen wordt
/// het krap"), or null when [tomorrow] is not tight. [pct] is how full
/// the battery is expected at its lowest that day, as a monitor shows it.
({String title, String body})? buildOffGridWarning(
    OffGridOutlook outlook, BudgetDay? tomorrow) {
  if (tomorrow == null || !tomorrow.tight) return null;
  return (
    title: S.ogMeldingTitel,
    // update 4 (#18, u4plan): without a recent reading the level is a
    // guess: no exact percentage, but the ask to look.
    // Batch 23 (#3): when it runs empty at a known hour
    // ([BudgetDay.emptyHour]), that hour, as the day's tile on Today
    // ("leeg, rond 08:00"): a user can plan around a time.
    body: outlook.estimated
        ? S.ogMeldingSchatting
        : tomorrow.empty && tomorrow.emptyHour != null
            ? S.ogMeldingLeegOm(
                hhmm(DateTime(2000, 1, 1, tomorrow.emptyHour! % 24)))
            : S.ogMeldingTekst(outlook.pct(tomorrow.minKwh),
                empty: tomorrow.empty),
  );
}
