import 'package:timezone/timezone.dart' as tz;

import '../background/widget_sync.dart' show WidgetDay;
import '../core/outage_text.dart';
import '../core/place_clock.dart';
import '../core/day_plan.dart';
import '../core/flex_load.dart' show FlexAdvice;
import '../core/run_clock.dart';
import '../core/run_view.dart';
import '../l10n/strings.dart';

/// The day's plan as plain text for someone else in the household
/// ("Deel met huisgenoot"). Clock times only: a relative "klaar over 6 uur"
/// means nothing an hour later. Nothing about the place, the roof or kWh.
///
/// The clock times are the roof's (a housemate at home needs home time,
/// also when the sender is abroad). The town's clock (core/place_clock) is
/// the roof's zone already; [roofTz] (an IANA name) only says so outright,
/// and counts when no town zone is set (tests).
///
/// The run times are those of the cards on Today (core/run_view.dart).
String buildShareText({
  required DayPlan plan,
  required DateTime nowUtc,
  required bool isToday,
  required String lowSunLine,
  bool cheapHours = false,
  String? roofTz,
  Map<String, DateTime?> started = const {},
  DayPlan? cheapRuns,
  String cheapHeading = '',
  Set<String> cheapNextDay = const {},
  Set<String> unknownIds = const {},
  bool unknownAll = false,
}) {
  String at(DateTime utc) => hhmmIn(utc, roofTz);
  // u1surf (C5): the times of every surface ([runClock]); with the timer
  // not known ([unknownIds], [unknownAll]) the planned start and finish,
  // as Today's head and rows say them, not the guessed timer's.
  RunClock clock(RunView v) => runClock(v,
      nowUtc: nowUtc,
      unknownTimer:
          runTimerUnknown(v, unknownIds: unknownIds, unknownAll: unknownAll));
  // As Today's row: from [kStartNowEarly] before the start the timer's
  // instruction is "Zet hem nu aan" ([RunInstruction.startNow]), not a time.
  String? start(RunView v) => v.instr.startNow || !v.run.startUtc.isAfter(nowUtc)
      ? null
      : at(clock(v).startUtc);
  // SLOT-LOGICA: a run still beyond its timer's reach (tomorrow's plan,
  // shared in the evening) has no setting yet: [RunView.readyUtc] is then
  // "now plus whole hours", which moved with the minute of sharing and
  // did not add up with the start beside it ("start 10:00, klaar rond
  // 12:10" for a program of 1 h 50; the morning message said 12:30). Then
  // the planned end, which belongs to the planned start shown.
  String ready(RunView v) => at(clock(v).readyUtc);
  // SLOT-LOGICA (group W, open): the runs the plan puts on the cheap
  // hours ([cheapRuns]: what does not fit in the sun, or everything on a
  // grey day; core/price_plan.dart), as the rows under the sun's on
  // Today. Before, the shared text left them out: the housemate read the
  // washing machine's time and not the dryer's tonight. Under
  // [cheapHeading] ("Goedkope uren", "Minst duur"; empty: none, the line
  // above names the cheap hours already).
  //
  // SLOT-LOGICA-2: a run of tomorrow in the daytime ([cheapNextDay])
  // stands under a line of its own, "Morgen" ([Strings.morgen], the tab's
  // word), with the plain time in its row. Before, "morgen 11:00" went
  // into the row's start slot, which has its own words in most languages
  // ("empieza a las mañana 11:00", "départ à demain 11:00"), and the
  // row's "klaar rond" did not say it was tomorrow's either.
  String cheapLine(RunView view) =>
      S.deelRegel(S.applianceName(view.applianceId), start(view), ready(view));
  final cheapViews = [
    if (cheapRuns != null)
      for (final view in runViews(cheapRuns, nowUtc))
        if (!view.over) view,
  ];
  final cheapLines = <String>[
    for (final view in cheapViews)
      if (!cheapNextDay.contains(view.applianceId)) cheapLine(view),
  ];
  final nextDayLines = <String>[
    for (final view in cheapViews)
      if (cheapNextDay.contains(view.applianceId)) cheapLine(view),
  ];
  final cheapBlock = cheapLines.isEmpty && nextDayLines.isEmpty
      ? ''
      : '\n${[
          if (cheapHeading.isNotEmpty) cheapHeading,
          ...cheapLines,
          if (nextDayLines.isNotEmpty) S.morgen,
          ...nextDayLines,
        ].join('\n')}';
  if (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null) {
    // GROUP-U (angle 207): [cheapHours]: [lowSunLine] names cheap hours
    // still to come ("Weinig zon vandaag. Goedkoop: 23:00–07:00."); "geen
    // goed moment" above them would say the opposite.
    if (cheapHours) return '$lowSunLine$cheapBlock\n\n${S.deelVoet}';
    return '${S.geenGoedMoment(isToday: isToday)}\n$lowSunLine$cheapBlock\n\n${S.deelVoet}';
  }
  // The power is off on a schedule in (nearly) the whole sunny part: no
  // "best moment" then, but why.
  final cuts = plan.windowCuts;
  if (cuts.isNotEmpty && plan.runs.isEmpty) {
    return '${S.geenGoedMoment(isToday: isToday)}\n'
        '${S.uitvalZon(outageText(cuts))}$cheapBlock\n\n${S.deelVoet}';
  }
  // u1surf (S8): as [windowText] ([rangeText]), the whole window isolated
  // in a right-to-left language or where the times carry a direction mark
  // (Arabic, Hebrew), so the start stays left of the end: plain digits
  // around a dash in a Hebrew sentence would show as "14:30–10:30".
  final window = rangeText(at(plan.windowStartUtc!), at(plan.windowEndUtc!));
  final lines = [
    S.deelKop(
      sunny: plan.sky == DayVerdict.zonnig,
      window: window,
      isToday: isToday,
    ),
  ];
  // The same times as the cards on Today (core/run_view.dart).
  for (final view in runViews(plan, nowUtc, started: started)) {
    // Over, or already started ("Aangezet"): nothing left to do.
    if (view.over || started.containsKey(view.applianceId)) continue;
    final name = S.applianceName(view.applianceId);
    // Started late but still worth it: "switch on now, done around …",
    // following the instruction the app gives right now.
    final pct = plan.afterSunPct(view.applianceId);
    final line = S.deelRegel(name, start(view), ready(view));
    // Planned after the sunny window: how much the sun covers.
    lines.add(pct == null ? line : '$line ${S.dektMetZon(pct)}');
  }
  return '${lines.join('\n')}$cheapBlock\n\n${S.deelVoet}';
}

/// V15 (cluster epsilon, kPlugText): the day's runs as plain text for a
/// smart plug or a car app: per run the start and "klaar rond" in clock
/// times, exactly as the rows on Today say them, and the car's charging
/// window ([ev]). Only what can still be set: a run whose row says "Zet
/// hem nu aan", whose start has passed, that is over or [started], is
/// left out (a plug cannot be set to a time that has passed). The first
/// line names the day. Null when nothing is left. Plain text: nothing is
/// linked or sent.
///
/// Tester (30 Nov 2026): the line is the shared text's "start …, klaar
/// rond …" ([Strings.deelRegel]), never "uit …": the finish is an
/// estimate, and a plug set to switch off then could cut a program that
/// runs longer. The cheap hours' runs as their own rows on Today
/// (ui/today/tariff_day.dart, `lineOf`): one run at a time, the planned
/// start on the Morgen tab.
String? buildPlugText({
  required DayPlan plan,
  required DateTime nowUtc,
  required bool isToday,
  String? roofTz,
  Map<String, DateTime?> started = const {},
  DayPlan? cheapRuns,
  Set<String> cheapNextDay = const {},
  FlexAdvice? ev,
  Set<String> unknownIds = const {},
  bool unknownAll = false,
}) {
  String at(DateTime utc) => hhmmIn(utc, roofTz);
  // Tester (30 Nov 2026): isolated as a whole in Arabic and Hebrew
  // ([rangeText]), so the start stays left of the end in the car's line.
  String window(DateTime fromUtc, DateTime toUtc) =>
      rangeText(at(fromUtc), at(toUtc));

  final lines = <String>[];
  void add(String id, RunClock c) {
    if (!c.startUtc.isAfter(nowUtc)) return;
    lines.add(S.deelRegel(S.applianceName(id), at(c.startUtc), at(c.readyUtc)));
  }

  if (plan.verdict != DayVerdict.weinigZon && plan.windowStartUtc != null) {
    for (final v in runViews(plan, nowUtc, started: started)) {
      // The row says "Zet hem nu aan" (or the moment is over): no time.
      if (v.over || v.instr.startNow || started.containsKey(v.applianceId)) {
        continue;
      }
      add(
          v.applianceId,
          runClock(v,
              nowUtc: nowUtc,
              unknownTimer: runTimerUnknown(v,
                  unknownIds: unknownIds, unknownAll: unknownAll)));
    }
  }
  for (final r in cheapRuns?.runs ?? const <PlannedRun>[]) {
    final id = r.appliance.id;
    // A run of the next day's daytime belongs to that day's text.
    if (cheapNextDay.contains(id) || started.containsKey(id)) continue;
    if (!isToday) {
      add(id, (startUtc: r.startUtc, readyUtc: round5(r.endUtc)));
      continue;
    }
    final unknown = unknownAll && r.appliance.timerKind != TimerKind.none;
    final v = runView(LateRun(r, over: false), nowUtc);
    if (!unknown &&
        r.appliance.timerKind != TimerKind.none &&
        v.instr.startNow) {
      continue;
    }
    add(id, runClock(v, nowUtc: nowUtc, unknownTimer: unknown));
  }
  if (ev != null && ev.fromUtc.isAfter(nowUtc)) {
    lines.add(S.slimStekkerAuto(window(ev.fromUtc, ev.toUtc)));
  }
  if (lines.isEmpty) return null;
  return [isToday ? S.vandaag : S.morgen, ...lines].join('\n');
}

/// u2widget (D69): whether [buildShareText] hands over something to do
/// for [plan] seen at [nowUtc]: always on a grey day (the advice); on a
/// sun day a run still to come that is not in [started], or a run on the
/// cheap hours ([cheapRuns], as passed to [buildShareText]) that is not
/// over. Before, the card's "Deel met huisgenoot" looked at the sun runs
/// only and went once those were marked, while the text (and "Plan
/// delen" on the app icon) still carried tonight's "Droger 23:00".
bool shareHasOpenRuns(DayPlan plan, DateTime nowUtc,
    {Map<String, DateTime?> started = const {}, DayPlan? cheapRuns}) {
  if (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null) {
    return true;
  }
  if (runViews(plan, nowUtc, started: started)
      .any((v) => !v.over && !started.containsKey(v.applianceId))) {
    return true;
  }
  return cheapRuns != null && runViews(cheapRuns, nowUtc).any((v) => !v.over);
}

/// GROUP-W (angle 226): the plan on the price of a home without panels
/// as plain text for a housemate, in the widget's own words
/// (background/widget_sync.dart, priceWidgetDay): "Vandaag goedkoop:
/// 23:00–07:00", then a line per appliance at its start. No "schatting
/// op basis van het weerbericht": these hours come from the contract or
/// the prices, not from the weather. Null when there is nothing to hand
/// over: no plan, the time does not matter, or every run is in [done]
/// (started or left alone today: nothing left to do, as [buildShareText]).
String? buildPriceShareText(WidgetDay? day,
    {required bool isToday, Set<String> done = const {}}) {
  if (day == null) return null;
  final open = [
    for (final r in day.runs)
      if (!done.contains(r.applianceId)) r,
  ];
  if (open.isEmpty) return null;
  return [
    isToday ? day.titleOnDay : day.titleBefore,
    for (final r in open) r.label,
    '',
    S.appName,
  ].join('\n');
}

/// [text] under a first line with the date of its [day] ("za 26 dec."):
/// "Morgen" sent in the evening is read the next morning too, by someone
/// without the app to check it with.
String withDate(String text, DateTime day) =>
    '${S.datumMetDag(day)}\n$text';

/// GROUP-AA (angle 269, behind kShareHomeTime): [text] with the line
/// "De tijden zijn die van de klok thuis." when the sender's phone is in
/// another time zone than the home ([phoneAway]). The line goes before
/// the closing line (the source, or the app's name), so the times and
/// what they mean stay together. Unchanged at home, or with the flag off.
String withHomeTimeNote(String text,
    {required bool phoneAway, required bool enabled}) {
  if (!enabled || !phoneAway) return text;
  final foot = text.lastIndexOf('\n\n');
  if (foot < 0) return '$text\n${S.deelTijdThuis}';
  return '${text.substring(0, foot)}\n${S.deelTijdThuis}'
      '${text.substring(foot)}';
}

/// "HH:MM" of [utc] in the time zone [zone]. Without a zone, or when the
/// zone data is not loaded (tests), on the town's clock ([clockAt]), which
/// is the phone's own clock when no town zone is set either.
String hhmmIn(DateTime utc, String? zone) {
  try {
    if (zone != null) return hhmm(tz.TZDateTime.from(utc, tz.getLocation(zone)));
  } catch (_) {
    // Zone data not loaded (tests) or an unknown zone: the town's clock below.
  }
  return clockAt(utc);
}
