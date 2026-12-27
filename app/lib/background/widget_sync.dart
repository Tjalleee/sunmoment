import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show housesEnabled, whenShortcutEnabled;
import '../core/outage_text.dart';
import '../core/place_clock.dart';
import '../core/day_plan.dart';
import '../core/price_advice.dart' show CheapRun;
import '../core/price_plan.dart';
import '../core/tariff.dart' show ContractKind;
import '../core/run_clock.dart';
import '../core/run_view.dart';
import '../core/solar_position.dart';
import '../data/day_skips.dart';
import '../data/json_store.dart' show StoreLock;
import '../data/profiles.dart' show Houses;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'messages.dart' show priceMorningAt;
import 'notifications.dart' show Notifications;
import '../feedback/error_log.dart';

/// What the home-screen widget shows for one day. Before [dayStartUtc] (the
/// evening before) it shows [titleBefore] ("Morgen zonnig: …"); from that
/// local midnight on, [titleOnDay] ("Vandaag zonnig: …"). After [untilUtc]
/// the widget moves on to the next day, or to the "open the app" text.
///
/// The widget itself shows the parts on their own lines, so that no line
/// is long ([saveWidgetDays]): a small label ([labelBefore]/[labelOnDay],
/// "Morgen zonnig"/"Vandaag zonnig"), the [window] big ("10:00–15:00"),
/// then one row per run. Without a [window] (little sun) the title is the
/// big line and [line] the note under it.
class WidgetDay {
  final String titleBefore;
  final String titleOnDay;
  final String line;

  /// "10:00–15:00"; null on a day with little sun.
  final String? window;
  final String labelBefore;
  final String labelOnDay;
  final DateTime dayStartUtc;
  final DateTime untilUtc;

  /// The day's verdict, for the widget's icon (sun, sun behind a cloud,
  /// cloud). Null shows the sun.
  final DayVerdict? verdict;

  /// The runs [line] lists, so a run marked "Aangezet" can leave the widget
  /// at once ([markWidgetRunDone]). Empty when [line] is not a run list.
  final List<WidgetRun> runs;

  /// One more line where the widget has room ([extraBefore] the evening
  /// before, [extraOnDay] on the day): off-grid "Batterij vanavond ±60%",
  /// or with panels the cheapest moment for what does not fit in the sun.
  final String extraBefore;
  final String extraOnDay;

  /// Ronde 7, groep AN (AN14): [window] as a screen reader says it
  /// ("van 10:00 tot 15:00", [Strings.tijdVanTot]), as Today's head does
  /// (angle 71): TalkBack and VoiceOver read the big line's dash as a
  /// dash, or not at all. Empty without a window.
  final String windowSpoken;
  const WidgetDay({
    required this.titleBefore,
    required this.titleOnDay,
    required this.line,
    required this.dayStartUtc,
    required this.untilUtc,
    this.verdict,
    this.runs = const [],
    this.window,
    this.labelBefore = '',
    this.labelOnDay = '',
    this.extraBefore = '',
    this.extraOnDay = '',
    this.windowSpoken = '',
  });

  WidgetDay copyWith(
          {DateTime? untilUtc,
          String? line,
          String? extraBefore,
          String? extraOnDay}) =>
      WidgetDay(
          titleBefore: titleBefore,
          titleOnDay: titleOnDay,
          line: line ?? this.line,
          dayStartUtc: dayStartUtc,
          untilUtc: untilUtc ?? this.untilUtc,
          verdict: verdict,
          runs: runs,
          window: window,
          labelBefore: labelBefore,
          labelOnDay: labelOnDay,
          extraBefore: extraBefore ?? this.extraBefore,
          extraOnDay: extraOnDay ?? this.extraOnDay,
          windowSpoken: windowSpoken);
}

/// One appliance in the widget's run list: "Wasmachine 10:00" ([label]),
/// with the clock time on its own ([time]) for the widget's rows.
class WidgetRun {
  final String applianceId;
  final String label;
  final String time;

  /// " (ongeveer 70% zon)" for a run planned after the window; empty
  /// otherwise. Ronde 7, groep AN (AN12): in the row it follows the
  /// name, not the time ([_runItems]).
  final String share;
  const WidgetRun(this.applianceId, this.label,
      [this.time = '', this.share = '']);
}

/// The label part of a title such as "Vandaag zonnig: 10:00–15:00": the
/// title with the window left out ("Vandaag zonnig"). The strings put the
/// window in themselves (word order differs per language), so it is cut
/// out of the text at a marker. Empty when the title has no window slot.
String _labelOf(String Function(String window) title) {
  const mark = '\u0001';
  final t = title(mark);
  if (!t.contains(mark)) return '';
  return t
      .replaceFirst(mark, '')
      // Direction marks (LRM/RLM, isolates) around the window in RTL
      // strings would otherwise stay behind at the edges.
      .replaceAll(RegExp('^[\\s:：,，.–—\u200E\u200F\u2066-\u2069-]+|'
          '[\\s:：,，.–—\u200E\u200F\u2066-\u2069-]+\$'), '')
      .replaceAll(RegExp(r'\s+'), ' ');
}

/// The widget's icon per verdict; SunMomentWidgetProvider maps these to
/// its drawables.
String _icon(DayVerdict? v) => switch (v) {
      DayVerdict.weinigZon => 'cloud',
      DayVerdict.wisselend => 'mixed',
      _ => 'sun',
    };

/// r5-b (review 5, §3.7): the widget says when a run is ready ("klaar
/// 11:40"), as the day's card and the morning message do.
///
/// Review 6, round 3 (R3-A): for a run that is still ahead, that is the
/// finish the timer gives when it is set at [anchorUtc], the moment of
/// that day's morning message ([widgetAnchorUtc]): the very clock time the
/// message says ("Klaar rond 11:30") and Today shows at that moment. A
/// timer in whole hours set at 07:30 for a run planned to end at 10:50
/// ends at 11:30; the widget said "klaar 10:50" next to that message.
/// The anchor is a fixed moment, so the time stays the same all the hours
/// the widget is read (it does not move with the clock, as the start a
/// timer set "now" would), and it stays true for whoever set the timer
/// when the message came. Without an anchor, for a run that had already
/// begun at the anchor (a late message time) or that the timer does not
/// reach yet at the anchor: the planned finish (the steady start plus the
/// program), as before. A run whose planned start has passed shows the
/// finish as of when the widget was built; one that is over its planned
/// finish.
String _readyClock(RunView v, DateTime nowUtc, DateTime? anchorUtc,
        {bool unknown = false}) =>
    // u1surf (C5): one rule for every surface ([runClock]); with the timer
    // not known, the planned finish, as Today says it.
    clockAt(runClock(v,
            nowUtc: nowUtc,
            steady: true,
            anchorUtc: anchorUtc,
            unknownTimer: unknown)
        .readyUtc);

/// R5-B (user test, widget): the widget speaks in the form of the run's
/// timer, as Today and the morning message do. A timer that sets when the
/// run is ready ("klaar over", an end time): "klaar 11:40" ([_readyClock]).
/// A timer that sets the start ("start over"), or no timer: "start 09:30",
/// read at the same fixed moment ([anchorUtc]), so it does not move with
/// the clock either. [unknown]: the timer is not known yet (u1surf, C5):
/// the planned times, as Today's head ("laat hem rond 10:00 starten").
String _runClock(RunView v, DateTime nowUtc, DateTime? anchorUtc,
    {bool unknown = false}) {
  final kind = v.run.appliance.timerKind;
  if (kind == TimerKind.readyIn || kind == TimerKind.endTime) {
    return S.widgetKlaar(_readyClock(v, nowUtc, anchorUtc, unknown: unknown));
  }
  return S.widgetStart(clockAt(runClock(v,
          nowUtc: nowUtc,
          steady: true,
          anchorUtc: anchorUtc,
          unknownTimer: unknown)
      .startUtc));
}

/// The moment the widget's finish times are read at ([_readyClock]): the
/// morning message's time ([hour]:[minute], Settings) on [localDay], on
/// the roof's clock. Also with the message switched off: Today shows the
/// same time at that moment.
DateTime widgetAnchorUtc(DateTime localDay, int hour, int minute) =>
    placeDateUtc(localDay.year, localDay.month, localDay.day, hour, minute);

/// The mark of a run that needs no more taps: "✓" when done, "–" when
/// left alone today ("Vandaag niet", "Al gedaan"; r5-b, review 5, §2.12).
String _doneMark(String id, Set<String> skipped) =>
    skipped.contains(id) ? '–' : '✓';

/// [runs] without the ones in [done]. When every run is done, all of them
/// stay, ticked (or "–" when left alone, [skipped]) and without a time,
/// rather than an empty line.
String _runLine(List<WidgetRun> runs, Set<String> done,
    [Set<String> skipped = const {}]) {
  final open = [for (final r in runs) if (!done.contains(r.applianceId)) r];
  if (open.isEmpty) {
    return [
      for (final r in runs)
        '${S.applianceName(r.applianceId)} ${_doneMark(r.applianceId, skipped)}'
    ].join(' · ');
  }
  return [for (final r in open) r.label].join(' · ');
}

/// The widget's rows for [runs] (the same choice as [_runLine]), as JSON:
/// `[{"name": "Wasmachine", "time": "10:00"}, …]`; a done run has "✓" as
/// its time. Name and time are separate views, so a long name is cut
/// with "…" and the time always shows.
String _runItems(List<WidgetRun> runs, Set<String> done,
    [Set<String> skipped = const {}]) {
  final open = [for (final r in runs) if (!done.contains(r.applianceId)) r];
  final all = open.isEmpty;
  return jsonEncode([
    for (final r in all ? runs : open)
      if (r.time.isEmpty && !all)
        {'name': r.label, 'time': '', 'id': r.applianceId}
      else
        {
          'name': all
              ? S.applianceName(r.applianceId)
              : '${S.applianceName(r.applianceId)}${r.share}',
          'time': all ? _doneMark(r.applianceId, skipped) : r.time,
          // AN12: the share on its own too, so the Quick Settings tile
          // and the Lock Screen line, one short line each, can put the
          // time right after the name.
          if (!all && r.share.isNotEmpty) 'share': r.share,
          // The widget ticks a run at once after a tap on its button.
          'id': r.applianceId,
        },
  ]);
}

/// The widget text for [localDay]'s plan, or null when the forecast does not
/// reach that day. Clock times only: the widget is redrawn about once an
/// hour, so a relative "ready in 6 hours" would be wrong most of the day.
///
/// On a day with little sun, [lowSunLine] names the better day or the best
/// chance (weekday names only: the same line shows the evening before and
/// on the day itself), and [lowSunUntilUtc] says until when it holds.
///
/// [emptyLine] explains a good day without runs (as on Today).
///
/// [greyUntilUtc]: until when a grey day shows on its own day, without a
/// better chance to point at ([greyDayEndUtc]); else 17:00.
///
/// The start times are the steady ones of [nowUtc] (core/run_view.dart,
/// [RunView.steadyStartUtc]): the widget is read for hours, so a run ahead
/// shows its planned start, not the start a relative timer set at this
/// very minute would give (that moved through a whole timer step every
/// step). A late run waits as it does on the card, also for the runs in
/// [started] (marked "Aangezet", with the start shown then). A run that is
/// over keeps its planned start.
WidgetDay? widgetDay(
  DayPlan? plan,
  DateTime localDay, {
  String? lowSunLine,
  DateTime? lowSunUntilUtc,
  DateTime? greyUntilUtc,
  String? emptyLine,
  DateTime? nowUtc,
  DateTime? anchorUtc,
  Map<String, DateTime?> started = const {},
  Set<String> unknownIds = const {},
  bool unknownAll = false,
  bool quiet = false,
  String? quietLine,
}) {
  if (plan == null) return null;
  // Fixer 32 (finding 76): after "Klopt" on netting the time changes
  // little on the bill ([quietLine]), as Today says; "niet uit" else.
  final quietText = quietLine ?? S.widgetTijdMaaktNietUit;
  final seenUtc = nowUtc ?? utcNow();
  final dayStart =
      placeDateUtc(localDay.year, localDay.month, localDay.day);
  final dayEnd =
      placeDateUtc(localDay.year, localDay.month, localDay.day + 1);
  // fixer 33 (r80): the heat pump took the sun on a sunny or mixed day
  // ([DayPlan.heatingTookTheSun]): the weather's title and icon, as
  // Today's card, not "weinig zon"; and not "Je panelen leveren te
  // weinig" (the panels do fine) but the heat pump as the reason.
  if (plan.heatingTookTheSun) {
    final sunny = plan.sky == DayVerdict.zonnig;
    final low = lowSunLine;
    return WidgetDay(
      titleBefore: _labelOf((w) => S.avondTitel(sunny: sunny, window: w)),
      titleOnDay: _labelOf((w) => S.ochtendTitel(sunny: sunny, window: w)),
      // As the other days: netting said, or "Liever na zonsondergang"
      // with net export above the price (quietLine), not always "maakt
      // niet uit".
      line: quiet
          ? quietText
          : low == null || low == S.teWeinigZonKort
              ? S.widgetWarmtepompZon
              : low,
      dayStartUtc: dayStart,
      untilUtc: lowSunUntilUtc ??
          greyUntilUtc ??
          placeDateUtc(localDay.year, localDay.month, localDay.day, 17),
      verdict: plan.sky,
    );
  }
  if (plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null) {
    // No room for a window on a small set does not make the sky grey: the
    // title names the weather as Today's card does ([DayPlan.sky]).
    final grey = plan.sky == DayVerdict.weinigZon;
    final sunny = plan.sky == DayVerdict.zonnig;
    return WidgetDay(
      titleBefore: grey
          ? S.widgetWeinigZon(isToday: false)
          : _labelOf((w) => S.avondTitel(sunny: sunny, window: w)),
      titleOnDay: grey
          ? S.widgetWeinigZon(isToday: true)
          : _labelOf((w) => S.ochtendTitel(sunny: sunny, window: w)),
      // u2widget (D35): netting said, or timing saves nothing: no "Wacht
      // tot dinsdag" / "Bewaar de was" either, as on a sunny day.
      line: quiet ? quietText : lowSunLine ?? S.bewaarDeWas,
      dayStartUtc: dayStart,
      untilUtc: lowSunUntilUtc ??
          greyUntilUtc ??
          placeDateUtc(localDay.year, localDay.month, localDay.day, 17),
      verdict: plan.sky,
    );
  }
  final sunny = plan.sky == DayVerdict.zonnig;
  // The power is off on a schedule in (nearly) the whole sunny part: the
  // weather without hours to use, and those without power.
  if (plan.windowCuts.isNotEmpty && plan.runs.isEmpty) {
    return WidgetDay(
      titleBefore: _labelOf((w) => S.avondTitel(sunny: sunny, window: w)),
      titleOnDay: _labelOf((w) => S.ochtendTitel(sunny: sunny, window: w)),
      line: quiet ? quietText : S.uitvalUren(outageDayText(plan.quiet?.allOutages, localDay)),
      dayStartUtc: dayStart,
      untilUtc: plan.windowEndUtc!,
      verdict: plan.sky,
    );
  }
  final window = windowText(plan.windowStartUtc!, plan.windowEndUtc!);
  final runs = [
    // u1surf (C6): netting said, or timing saves nothing (Kernflow B9):
    // Today shows no plan rows, so the widget shows no runs either.
    if (!quiet)
      for (final v in runViews(plan, seenUtc, started: started))
        // u1surf (C28): a run that is over and was never started is left
        // out, as Today ("Voorbij"), the share text and the morning lines
        // leave it: the dryer made over because the washing machine runs
        // late no longer says "start 12:00" before the washing is done.
        if (!v.over || started.containsKey(v.applianceId))
          if ((
                _runClock(v, seenUtc, anchorUtc,
                    unknown: runTimerUnknown(v,
                        unknownIds: unknownIds, unknownAll: unknownAll)),
                // Planned after the window: "(± 70% zon)", as on Today.
                switch (plan.afterSunPct(v.applianceId)) {
                  final int pct when !v.over => ' (${S.dektKort(pct)})',
                  _ => '',
                }
              )
              case (final clock, final share))
            WidgetRun(
                v.applianceId,
                '${S.applianceName(v.applianceId)} $clock$share',
                // u1surf (C43): the share in the widget's row too.
                // Ronde 7, groep AN (AN12): after the name, not in the
                // time column: the time column takes the width it needs
                // and the name the rest, so "start 16:00 (ongeveer 70%
                // zon)" (Finnish: "alkaa klo 16:00 (noin 70 % aurinkoa)")
                // left no room for the name on two cells wide, and the
                // time itself was cut. Now the name and the share give
                // way ("Wasdroger (ongev…") and the time always shows.
                clock,
                share),
  ];
  return WidgetDay(
    titleBefore: S.avondTitel(sunny: sunny, window: window),
    titleOnDay: S.ochtendTitel(sunny: sunny, window: window),
    window: window,
    windowSpoken: S.tijdVanTot(
        clockAt(plan.windowStartUtc!), clockAt(plan.windowEndUtc!)),
    labelBefore: _labelOf((w) => S.avondTitel(sunny: sunny, window: w)),
    labelOnDay: _labelOf((w) => S.ochtendTitel(sunny: sunny, window: w)),
    line: runs.isEmpty
        ? (quiet
            ? quietText
            : plan.runs.isNotEmpty
                // u1surf (C28): every run is over: no "add appliances".
                ? ''
                : emptyLine ?? '')
        : [for (final r in runs) r.label].join(' · '),
    dayStartUtc: dayStart,
    // A run after the window keeps the day in view until it is done, but
    // today's slot ends at midnight at the latest: its texts name the
    // day, and its button (that day's date) is dropped at a tap after it.
    untilUtc: !seenUtc.isBefore(dayStart) &&
            seenUtc.isBefore(dayEnd) &&
            plan.doneByUtc!.isAfter(dayEnd)
        ? dayEnd
        : plan.doneByUtc!,
    verdict: plan.sky,
    runs: runs,
  );
}

/// Until when a grey [localDay] shows on the widget before tomorrow takes
/// over: sunset at [lat], [lon] (the geometric sun, to 5 minutes), at the
/// latest 21:00, the evening message's default time ("tomorrow" talk
/// starts then). Without a sunset after noon (polar night, or a sun that
/// is already down at noon): 17:00, about sunset on a Dutch winter day.
/// A fixed 17:00 everywhere would turn the widget to tomorrow in broad
/// daylight where the sun sets at 22:00, or where the clock runs hours
/// ahead of the sun (western China on Beijing time).
///
/// P038-2 (open findings, 30 Nov 2026): at the latest at the evening
/// message's own time ([hour]:[minute]), where "tomorrow" talk starts,
/// not always at 21:00.
DateTime greyDayEndUtc(DateTime localDay, double lat, double lon,
    {int hour = 21, int minute = 0}) {
  final noon =
      placeDateUtc(localDay.year, localDay.month, localDay.day, 12);
  final latest = placeDateUtc(
      localDay.year, localDay.month, localDay.day, hour, minute);
  if (!solarPosition(noon, lat, lon).isUp) {
    // Group AA (round 5): in the polar night too at the latest at the
    // evening message's own time (it can be 16:00-16:59), never after it.
    final dark =
        placeDateUtc(localDay.year, localDay.month, localDay.day, 17);
    return dark.isBefore(latest) ? dark : latest;
  }
  for (var t = noon; t.isBefore(latest); t = t.add(const Duration(minutes: 5))) {
    if (!solarPosition(t, lat, lon).isUp) return t;
  }
  return latest;
}

/// The widget text for [localDay]'s plan on the price, for a household
/// without panels (core/price_plan.dart, the same plan as Today's card):
/// "Vandaag goedkoop" over the cheap stretch ("13:00–15:00"), then a row
/// per appliance at its cheap start. When the first run does not start
/// in a cheap hour (only the least dear moment is left): "Je plan voor
/// vandaag" over that run's time. When the time does not matter: "Het
/// tijdstip maakt niet uit", all day. [sky]: the day's weather, for the
/// widget's sky only. Null when the price says nothing for that day.
WidgetDay? priceWidgetDay(
  PricePlan? price,
  Settings settings,
  DateTime localDay, {
  required bool isToday,
  DateTime? nowUtc,
  DateTime? anchorUtc,
  Map<String, DateTime?> started = const {},
  DayVerdict? sky,
  Set<String> unknownIds = const {},
  bool unknownAll = false,
  bool estimate = false,
}) {
  if (price == null) return null;
  final seenUtc = nowUtc ?? utcNow();
  final dayStart =
      placeDateUtc(localDay.year, localDay.month, localDay.day);
  final dayEnd =
      placeDateUtc(localDay.year, localDay.month, localDay.day + 1);
  WidgetDay titleOnly(String title) => WidgetDay(
      titleBefore: title,
      titleOnDay: title,
      line: '',
      dayStartUtc: dayStart,
      untilUtc: dayEnd,
      verdict: sky);
  // update 4 (a50 #12): tomorrow's slot shows from the evening before,
  // while today's prices may still be high: it names its day.
  if (price.flat) {
    // Fixer 35 (r95): "Weet ik niet" is not "one price" (Today says
    // S.contractOnbekend, P001-0): no "Het tijdstip maakt niet uit" as a
    // fact the app does not have.
    if ((settings.contract?.kind ?? ContractKind.unknown) ==
        ContractKind.unknown) {
      return null;
    }
    // lux-9: cheaper fixed hours chosen, the hours not filled in (Today
    // asks for them, S.urenOntbreken): no "the time does not matter".
    if (settings.timeOfUseChosen && settings.tariffSchedule == null) {
      return null;
    }
    return isToday
        ? titleOnly(S.widgetTijdMaaktNietUit)
        : WidgetDay(
            titleBefore: S.widgetTijdMaaktNietUitMorgen,
            titleOnDay: S.widgetTijdMaaktNietUit,
            line: '',
            dayStartUtc: dayStart,
            untilUtc: dayEnd,
            verdict: sky);
  }
  if (price.runs.isEmpty) {
    // u1surf (C27): every appliance started or left alone today: nothing
    // failed to fit, so not "Vandaag past er geen goedkoop moment meer"
    // until midnight. The day is done: tomorrow's slot takes over.
    final ids = settings.toAppliances().map((a) => a.id);
    // No appliances at all: say so, not "geen goedkoop moment".
    if (isToday && ids.isEmpty) return titleOnly(settings.emptyPlanText);
    if (isToday && ids.every(started.containsKey)) {
      return null;
    }
    return isToday ? titleOnly(S.geenGoedkoopMoment) : null;
  }
  final plan = pricePlanAsDay(price, settings);
  final first = price.runs.first;
  // u1surf (C27): the end to five minutes, as the cheapest moment says it
  // everywhere (SLOT-LOGICA-2): not "11:00–12:52" next to "klaar 12:50".
  final span = price.cheapWindow ??
      (fromUtc: first.startUtc, toUtc: round5(first.endUtc));
  final window = windowText(span.fromUtc, span.toUtc);
  final cheap = price.cheapWindow != null;
  // The cheapest is tomorrow's midday (hourly prices, seen in the
  // evening): the title says "Morgen goedkoop", also on today's widget.
  final tomorrowFirst = first.nextDay;
  // Fixer 35 (r94): on the day itself the words of Today's price head
  // (tariff_day.dart) and the morning message (messages.dart): a cheap
  // stretch from [kAwakeUntilHour] or after midnight is "Vannacht
  // goedkoop", not "Vandaag goedkoop".
  final atNight = !tomorrowFirst &&
      cheapSpanAtNight(first, span);
  // Legal review 23-12-2026 (C10): on our own price estimate ([estimate])
  // the title says so: " (schatting)".
  String cheapTitle(String w, {required bool today}) => [
        today && atNight
            ? S.prijsVannachtTitel(w)
            : S.prijsGoedkoopTitel(w, isToday: today && !tomorrowFirst),
        if (estimate) S.schattingAchtervoegsel,
      ].join();
  String label({required bool today}) => cheap
      ? _labelOf((w) => cheapTitle(w, today: today))
      // u1surf (C27): tomorrow's runs are not "Je plan voor vandaag".
      : S.planVoor(isToday: today && !tomorrowFirst);
  String title({required bool today}) => cheap
      ? cheapTitle(window, today: today)
      : '${S.planVoor(isToday: today && !tomorrowFirst)} $window';
  final next = {
    for (final r in price.runs)
      if (r.nextDay) ...r.applianceIds,
  };
  // Without panels the message waits until the timer reaches
  // ([priceMorningAt]): its finish is read at that moment.
  DateTime? anchorIn(DayPlan p, DateTime? at) => at == null
      ? null
      : priceMorningAt(p, at,
          unknownIds: unknownIds,
          unknownAll: unknownAll,
          quiet: settings.quietRange);
  final anchor = anchorIn(plan, anchorUtc);
  // Group BL: a run of tomorrow is about tomorrow's message. Before, the
  // evening said "morgen klaar 13:50" and from midnight on the same row
  // and the message said 14:30.
  final nextAnchor = anchorUtc == null || next.isEmpty
      ? null
      : anchorIn(
          pricePlanAsDay(
              nextDayPricePlan(price,
                  DateTime(localDay.year, localDay.month, localDay.day + 1))!,
              settings),
          widgetAnchorUtc(
              DateTime(localDay.year, localDay.month, localDay.day + 1),
              settings.notifyHour,
              settings.notifyMinute));
  final runs = [
    for (final v in runViews(plan, seenUtc, started: started))
      if (_runClock(
              v,
              seenUtc,
              next.contains(v.applianceId) ? nextAnchor : anchor,
              unknown: runTimerUnknown(v,
                  unknownIds: unknownIds, unknownAll: unknownAll))
          case final clock)
        // u1surf (C43): "morgen" in the row's time too: the widget's rows
        // (zn_*_items) show only the time, not the joined label.
        if (next.contains(v.applianceId) ? S.morgenTijd(clock) : clock
            case final time)
          WidgetRun(v.applianceId,
              '${S.applianceName(v.applianceId)} $time', time),
  ];
  final end = plan.windowEndUtc!;
  return WidgetDay(
    titleBefore: title(today: false),
    titleOnDay: title(today: true),
    window: window,
    windowSpoken: S.tijdVanTot(clockAt(span.fromUtc), clockAt(span.toUtc)),
    labelBefore: label(today: false),
    labelOnDay: label(today: true),
    line: [for (final r in runs) r.label].join(' · '),
    dayStartUtc: dayStart,
    // u2widget (D12): today's slot ends at midnight at the latest, as the
    // sun's slot does too. Its texts are fixed when it is built ("Morgen
    // goedkoop", "morgen 11:00"); after midnight they named today as
    // tomorrow, and its button (yesterday's date) was dropped at a tap.
    // Tomorrow's slot, with its own date and words, takes over.
    untilUtc: isToday && end.isAfter(dayEnd) ? dayEnd : end,
    verdict: sky,
    runs: runs,
  );
}

/// a25fix4 (widget-1): tomorrow's plan on the price as today's plan
/// ([today], seen now) has it: its runs in tomorrow's daytime
/// ([CheapRun.nextDay], hourly prices seen in the evening), as plain runs
/// of [tomorrow] (a local date). [priceWidgetDay] then gives tomorrow's
/// slot "Morgen goedkoop" before and "Vandaag goedkoop" on the day, with
/// no "morgen" before the times. A plan on the price for another day
/// ([pricePlan] with isToday false) never has runs, so after midnight
/// (today's slot ends then, D12) the widget asked to open the app on the
/// very day of the cheap run. Null when [today] has no such run.
PricePlan? nextDayPricePlan(PricePlan? today, DateTime tomorrow) {
  if (today == null || today.flat) return null;
  final runs = [
    for (final r in today.runs)
      if (r.nextDay)
        CheapRun(r.applianceIds, r.startUtc, r.endUtc,
            room: r.room, stepWorth: r.stepWorth),
  ];
  if (runs.isEmpty) return null;
  final dayStart =
      placeDateUtc(tomorrow.year, tomorrow.month, tomorrow.day);
  final w = today.cheapWindow;
  return PricePlan(
      runs: runs,
      cheapWindow: w != null && !w.fromUtc.isBefore(dayStart) ? w : null);
}

/// u2widget (D12): without panels, every appliance started or left alone
/// today ([started], in the order of [Settings.toAppliances]) while
/// tomorrow has no slot yet (hourly prices before about 13:00): the day
/// stays on the widget, done ("Wasmachine ✓ · Vaatwasser –"), until
/// midnight. Before, both slots were empty and the widget asked to "Open
/// SunMoment voor een nieuw plan", which opening the app could not give.
/// Null when nothing was started.
WidgetDay? priceDoneWidgetDay(
    Settings settings, DateTime localDay, Map<String, DateTime?> started,
    {DayVerdict? sky}) {
  final ids = [
    for (final a in settings.toAppliances())
      if (started.containsKey(a.id)) a.id,
  ];
  if (ids.isEmpty) return null;
  final title = S.planVoor(isToday: true);
  return WidgetDay(
    titleBefore: title,
    titleOnDay: title,
    line: '',
    dayStartUtc:
        placeDateUtc(localDay.year, localDay.month, localDay.day),
    untilUtc:
        placeDateUtc(localDay.year, localDay.month, localDay.day + 1),
    verdict: sky,
    // Every run is done ([saveWidgetDays] marks [started] as done): the
    // rows show the names with "✓" (or "–" when left alone).
    runs: [for (final id in ids) WidgetRun(id, S.applianceName(id))],
  );
}

/// u2widget (D13): [day] without clock times, for a forecast too old for
/// them ([aheadFreshFor], the rule of the messages): the label ("Morgen
/// zonnig", "Vandaag weinig zon") and "Open SunMoment voor een nieuw
/// plan"; no window, no runs, no extra line. Before, the widget showed
/// exact times from a forecast days old while the message deliberately
/// had none.
WidgetDay timelessWidgetDay(WidgetDay day) {
  String plain(String label, String title) =>
      day.window == null || label.isEmpty ? title : label;
  return WidgetDay(
    titleBefore: plain(day.labelBefore, day.titleBefore),
    titleOnDay: plain(day.labelOnDay, day.titleOnDay),
    line: S.widgetOud,
    dayStartUtc: day.dayStartUtc,
    untilUtc: day.untilUtc,
    verdict: day.verdict,
  );
}

const _channel = MethodChannel('app.sunmoment/widget');

enum WidgetPinStatus {
  placed,
  available,
  unsupported,

  /// iOS: the app has the widget, but only the user can put it on the
  /// Home Screen (no "pin" request there); the card says how.
  manual,
}

/// Whether the widget is already on the home screen, or can be put there
/// from inside the app (Android 8+ with a launcher that supports it; on
/// iOS by hand, [WidgetPinStatus.manual]).
Future<WidgetPinStatus> widgetPinStatus() async {
  try {
    final s = await _channel.invokeMethod<String>('status');
    return WidgetPinStatus.values.firstWhere((v) => v.name == s,
        orElse: () => WidgetPinStatus.unsupported);
  } on MissingPluginException {
    return WidgetPinStatus.unsupported;
  } on PlatformException {
    return WidgetPinStatus.unsupported;
  }
}

/// Opens the launcher's own "add widget" dialog. False if it could not.
Future<bool> requestPinWidget() async {
  try {
    return await _channel.invokeMethod<bool>('pin') ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

/// Stores the widget text where the native widget reads it (the plugin's
/// "FlutterSharedPreferences" file, keys prefixed "flutter.") and asks the
/// widget to redraw. From a background isolate the redraw call has no
/// receiver; then a stamp in the same file asks the app's process to
/// redraw it ([widgetRedrawKey]).
///
/// [lockAtUtc] is when the trial ends (null when bought or free): no day
/// is shown past it, and then the widget asks to open the app. Without
/// this the widget showed the paid plan until the next morning run.
///
/// Runs marked done with [markWidgetRunDone] stay off the widget. When
/// [doneToday] is given (the appliance ids logged today, e.g. from
/// SunLog, housemates included), it replaces what was marked for today.
Future<void> saveWidgetDays({
  required WidgetDay? today,
  required WidgetDay? tomorrow,
  required DateTime nowLocal,
  DateTime? lockAtUtc,
  Iterable<String>? doneToday,
  DateTime? todayLocal,
  bool? rtl,
  DateTime? updatedUtc,
}) =>
    // A tap ([markWidgetRunDone]) between reading zn_done and writing the
    // run lists below was written away: one at a time, as the taps are.
    StoreLock.local(
        'widget_run_done',
        () => _saveWidgetDays(
            today: today,
            tomorrow: tomorrow,
            nowLocal: nowLocal,
            lockAtUtc: lockAtUtc,
            doneToday: doneToday,
            todayLocal: todayLocal,
            rtl: rtl,
            updatedUtc: updatedUtc));

Future<void> _saveWidgetDays({
  required WidgetDay? today,
  required WidgetDay? tomorrow,
  required DateTime nowLocal,
  DateTime? lockAtUtc,
  Iterable<String>? doneToday,
  DateTime? todayLocal,
  bool? rtl,
  DateTime? updatedUtc,
}) async {
  // M5 (verbeteringen ronde 3): the update as a moment. [nowLocal] is a
  // wall time, and the hour the clock goes back comes twice: read back
  // from the wall it was the first time, an hour early ("oud" an hour
  // too soon on the Lock Screen widget).
  final updated = updatedUtc ?? placeToUtc(nowLocal);
  final prefs = await SharedPreferences.getInstance();
  // Logic cycle 2, round 2: another isolate (a tap on "… aangezet" in a
  // message or on the widget's button) may have marked a run since this
  // one cached the file; the list below is written back whole, so read it
  // fresh (as [markWidgetRunDone] does), or the run came back on the
  // widget.
  try {
    await prefs.reload();
  } catch (_) {
    // Only to see what another isolate wrote.
  }
  // Area 26 (performance): on Android each write commits the whole
  // preferences file again. A text that stays the same (most of them:
  // the fixed labels, a plan that did not change) is not written again.
  // Group AG (round 6): and the widget is redrawn only when something
  // it shows changed ([_redrawDue]): a run that wrote the same texts
  // (an app start within the forecast's ten minutes, a run on the kept
  // forecast while offline) redrew every widget for nothing (and in the
  // background wrote [widgetRedrawKey] to wake the app's process).
  var changed = false;
  Future<void> setIfChanged(String key, String value) async {
    if (prefs.get(key) == value) return;
    changed = true;
    await prefs.setString(key, value);
  }

  // Logic round 2: the day the runs are marked for is the real today
  // ([todayLocal]); [nowLocal] is the forecast's time for "Bijgewerkt",
  // after an offline run often yesterday.
  final realDay = todayLocal ?? nowLocal;
  final todayKey = isoDay(realDay);
  final yesterdayKey =
      isoDay(DateTime(realDay.year, realDay.month, realDay.day - 1));
  // Kept a day back: tomorrow's slot may still be "today" for the widget.
  // "Vandaag niet" and "Al gedaan (niet op zon)" (r4-a1): off the widget
  // too, without counting as logged.
  final skipped = doneToday == null
      ? const <String>{}
      : (await DaySkips.load(realDay)).keys;
  final done = <String>{
    for (final e in prefs.getStringList(_doneKey) ?? const <String>[])
      if (e.compareTo(yesterdayKey) >= 0 &&
          !(doneToday != null && e.startsWith('$todayKey|')))
        e,
    if (doneToday != null)
      for (final id in {...doneToday, ...skipped}) '$todayKey|$id',
  };
  final doneSorted = done.toList()..sort();
  // X3 (ronde 5): the list too only when it changed.
  if ((prefs.getStringList(_doneKey) ?? const <String>[]).join('\n') !=
          doneSorted.join('\n') ||
      !prefs.containsKey(_doneKey)) {
    changed = true;
    await prefs.setStringList(_doneKey, doneSorted);
  }
  await setIfChanged(_doneFlatKey, doneSorted.join(','));
  // Today's runs left alone show "–", not "✓" (r5-b, review 5, §2.12).
  final leftAlone = await _skipsOf(realDay);
  // Tester kHouses, round 2 (30 Nov 2026): with more than one house the
  // widget names the house its plan is for ("Vandaag zonnig · Thuis"),
  // as the messages do (notifications.dart withHouseName); else nothing.
  final house = await _houseName();
  String named(String text) =>
      house == null || text.isEmpty ? text : S.titelMetHuis(text, house);
  var locks = false;
  Future<void> put(String day, WidgetDay? d) async {
    if (d != null && lockAtUtc != null && d.untilUtc.isAfter(lockAtUtc)) {
      locks = true;
      d = d.copyWith(untilUtc: lockAtUtc);
    }
    if (d == null) {
      // Group AG: only when it is there (each write commits the whole
      // preferences file again on Android).
      if (prefs.containsKey('zn_${day}_until')) {
        changed = true;
        await prefs.remove('zn_${day}_until');
      }
      return;
    }
    // dayStartUtc is that day's local midnight.
    final date = isoDay(placeTime(d.dayStartUtc));
    final doneIds = {
      for (final e in done)
        if (e.startsWith('$date|')) e.substring(date.length + 1),
    };
    await setIfChanged('zn_${day}_title', named(d.titleBefore));
    await setIfChanged('zn_${day}_title_on_day', named(d.titleOnDay));
    final alone = date == todayKey ? leftAlone : const <String>{};
    await setIfChanged('zn_${day}_line',
        d.runs.isEmpty ? d.line : _runLine(d.runs, doneIds, alone));
    // The widget's own lines (SunMomentWidgetViews.kt): label, big head,
    // a note or one row per run. A window day without a label (a title
    // without the window in it) shows the whole title as its head.
    final window = d.window;
    final split = window != null && d.labelOnDay.isNotEmpty;
    await setIfChanged(
        'zn_${day}_label', split ? named(d.labelBefore) : '');
    await setIfChanged(
        'zn_${day}_label_on_day', split ? named(d.labelOnDay) : '');
    await setIfChanged(
        'zn_${day}_head', split ? window : named(d.titleBefore));
    await setIfChanged(
        'zn_${day}_head_on_day', split ? window : named(d.titleOnDay));
    // AN14: what a screen reader says for the window.
    await setIfChanged(
        'zn_${day}_head_spoken', split ? d.windowSpoken : '');
    await setIfChanged('zn_${day}_note', d.runs.isEmpty ? d.line : '');
    await setIfChanged('zn_${day}_items',
        d.runs.isEmpty ? '[]' : _runItems(d.runs, doneIds, alone));
    await setIfChanged('zn_${day}_extra', d.extraBefore);
    await setIfChanged('zn_${day}_extra_on_day', d.extraOnDay);
    await setIfChanged('zn_${day}_icon', _icon(d.verdict));
    await setIfChanged('zn_${day}_date', date);
    await setIfChanged(
        'zn_${day}_runs',
        jsonEncode([
          for (final r in d.runs)
            {
              'id': r.applianceId,
              'label': r.label,
              'time': r.time,
              if (r.share.isNotEmpty) 'share': r.share,
            },
        ]));
    await setIfChanged(
        'zn_${day}_from', '${d.dayStartUtc.millisecondsSinceEpoch}');
    await setIfChanged(
        'zn_${day}_until', '${d.untilUtc.millisecondsSinceEpoch}');
  }

  await put('today', today);
  await put('tomorrow', tomorrow);
  await setIfChanged(
      'zn_stale', locks ? S.widgetProefVoorbij : S.widgetOud);
  await setIfChanged('zn_updated', S.widgetBijgewerkt(hhmm(nowLocal)));
  // What a screen reader says for a row's "✓" or "–" (review: the two
  // signs sound alike, or not at all): "Wasmachine: Aangezet".
  await setIfChanged('zn_mark_done', S.gedaan);
  await setIfChanged('zn_mark_skipped', S.vandaagNiet);
  // The "+2" of runs that did not fit is read as "More appliances: 2",
  // not "plus two".
  await setIfChanged('zn_more_runs', S.widgetMeerApparaten);
  // From midnight on, the same moment is "yesterday" (a missed night run
  // must not look like this morning's forecast).
  await setIfChanged(
      'zn_updated_yday', S.widgetBijgewerkt(S.gisterenOm(hhmm(nowLocal))));
  await setIfChanged('zn_updated_day_end',
      '${placeDateUtc(nowLocal.year, nowLocal.month, nowLocal.day + 1).millisecondsSinceEpoch}');
  // u2widget (D13): from the midnight after that, "gisteren" would be a
  // day or more off (an offline run plans from a cache up to 72 hours
  // old): the weekday ("bijgewerkt maandag 05:15"), as Today's banner
  // says it. The fetch moment itself is kept too.
  await setIfChanged('zn_updated_older',
      S.widgetBijgewerktOp(nowLocal.weekday, hhmm(nowLocal)));
  await setIfChanged('zn_updated_yday_end',
      '${placeDateUtc(nowLocal.year, nowLocal.month, nowLocal.day + 2).millisecondsSinceEpoch}');
  await setIfChanged(
      'zn_updated_ms', '${updated.millisecondsSinceEpoch}');
  // u2widget (low, dim 81): the widget's direction is the app language's,
  // not the phone's (Arabic or Hebrew in the app on a Dutch phone).
  await setIfChanged(
      'zn_rtl', (rtl ?? appLanguage.value.isRtl) ? '1' : '0');
  // P048-0: the Quick Settings tile's label in the app language too, as
  // the line under it (QuickTileService.kt); Android's own resource
  // follows the phone's language.
  await setIfChanged('zn_tile_label', S.tegelLabel);
  // R13B (review 13 #7): from 18 hours after this update the iOS Lock
  // Screen widget shows "Bijgewerkt …" instead of its label (iOS can skip
  // the background refresh for days).
  await setIfChanged('zn_updated_old_at',
      '${updated.add(kWidgetOldAfter).millisecondsSinceEpoch}');
  if (changed || _redrawDue) await _redraw();
}

/// Group AG (round 6): the button list or the shortcuts were written
/// since the last redraw of this isolate ([saveWidgetActions],
/// [saveShortcuts]); the next [saveWidgetDays] redraws then, also when
/// its own texts stayed the same (the redraw is what sets them).
bool _redrawDue = false;

/// Tester kHouses, round 2: the house in use when there is more than one
/// (and the houses are on, [Houses.labelName]); null otherwise or when
/// the list cannot be read.
Future<String?> _houseName() async {
  if (!housesEnabled) return null;
  try {
    return (await Houses.load()).labelName;
  } catch (_) {
    return null;
  }
}

/// R13B (review 13 #7): when the widget's plan counts as old.
const kWidgetOldAfter = Duration(hours: 18);

const _doneKey = 'zn_done';

/// The runs of [day] left alone ([DaySkips]); none when unreadable.
Future<Set<String>> _skipsOf(DateTime day) async {
  try {
    return (await DaySkips.load(day)).keys.toSet();
  } catch (_) {
    return const {};
  }
}

/// [_doneKey] as one comma-separated string, for Kotlin (a string list is
/// stored in a plugin format there).
const _doneFlatKey = 'zn_done_flat';

/// Takes [applianceId] off the widget's run list for [day] (local date)
/// right after "Aangezet", instead of at the next forecast run; with
/// [done] false (undo) it comes back. Remembered, so the next
/// [saveWidgetDays] keeps it off too.
///
/// Group J (96): one call at a time in this isolate, in the order of the
/// taps. "Gedaan" first cancels a planned reminder (a call to the
/// notification plugin); a quick "Ongedaan maken" after it no longer
/// overtakes it and leaves the run marked done on the widget.
Future<void> markWidgetRunDone(DateTime day, String applianceId,
        {bool done = true}) =>
    StoreLock.local('widget_run_done',
        () => _markWidgetRunDone(day, applianceId, done: done));

Future<void> _markWidgetRunDone(DateTime day, String applianceId,
    {required bool done}) async {
  // Review 6, §3.6 (R4-A): done or left alone, from wherever (Today, a
  // message, the widget, a housemate): no "Herinner me" for it any more.
  if (done) {
    try {
      await Notifications.cancelTimerReminder(forRun: applianceId);
    } catch (_) {
      // None planned, or no notification plugin here: nothing to cancel.
    }
  }
  final prefs = await SharedPreferences.getInstance();
  // Another isolate (a tap on "… aangezet" in a message) may have marked
  // a run since this one cached the file: never write its mark away.
  try {
    await prefs.reload();
  } catch (_) {
    // Only to see what another isolate wrote; without it the values read
    // before.
  }
  final date = isoDay(day);
  final entry = '$date|$applianceId';
  final marked = {...?prefs.getStringList(_doneKey)};
  if (!(done ? marked.add(entry) : marked.remove(entry))) return;
  await prefs.setStringList(_doneKey, marked.toList()..sort());
  // The app icon shortcuts read this plain copy (ShortcutSync.kt).
  await prefs.setString(_doneFlatKey, (marked.toList()..sort()).join(','));
  final doneIds = {
    for (final e in marked)
      if (e.startsWith('$date|')) e.substring(date.length + 1),
  };
  for (final slot in const ['today', 'tomorrow']) {
    if (prefs.getString('zn_${slot}_date') != date) continue;
    final raw = prefs.getString('zn_${slot}_runs');
    if (raw == null) continue;
    final List<WidgetRun> runs;
    try {
      runs = [
        for (final r in jsonDecode(raw) as List)
          WidgetRun((r as Map)['id'] as String, r['label'] as String,
              r['time'] as String? ?? '', r['share'] as String? ?? ''),
      ];
    } on Object {
      continue;
    }
    if (runs.isEmpty) continue;
    final alone = await _skipsOf(day);
    await prefs.setString('zn_${slot}_line', _runLine(runs, doneIds, alone));
    await prefs.setString('zn_${slot}_items', _runItems(runs, doneIds, alone));
  }
  await _redraw();
}

/// The look chosen in the app ('system', 'light' or 'dark'), for the
/// widget. Only written (and redrawn) when it changed.
Future<void> saveWidgetTheme(String theme) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getString('zn_theme') == theme) return;
  await prefs.setString('zn_theme', theme);
  await _redraw();
}

/// Empties the widget down to its "open the app" text, e.g. when the stored
/// plan is about a place the user no longer has.
///
/// X9 (ronde 5): written and redrawn only when something changed, as
/// [lockWidget] does: every background run while offline with a stale
/// forecast came here and redrew the widget, the shortcuts and the tile
/// for nothing.
Future<void> clearWidgetDays() async {
  final prefs = await SharedPreferences.getInstance();
  final changed = prefs.containsKey('zn_today_until') ||
      prefs.containsKey('zn_tomorrow_until') ||
      prefs.getString('zn_stale') != S.widgetOud ||
      prefs.getString(shortcutsKey) != '[]' ||
      prefs.getString(widgetActionsKey) != '[]' ||
      _languageKeysStale(prefs);
  if (!changed) return;
  await _saveLanguageKeys(prefs);
  await prefs.remove('zn_today_until');
  await prefs.remove('zn_tomorrow_until');
  await prefs.setString('zn_stale', S.widgetOud);
  await prefs.setString(shortcutsKey, '[]');
  await prefs.setString(widgetActionsKey, '[]');
  await _redraw();
}

/// The settings are stored but cannot be read: the widget, the shortcuts
/// and the buttons stop giving the old plan's times, as the messages do.
Future<void> dropWidgetPlan() async {
  final prefs = await SharedPreferences.getInstance();
  if (!prefs.containsKey('zn_today_until') &&
      !prefs.containsKey('zn_tomorrow_until')) {
    return;
  }
  await prefs.remove('zn_today_until');
  await prefs.remove('zn_tomorrow_until');
  // Also when it said what comes after the trial: the widget then has its
  // own words ("open the app").
  await prefs.remove('zn_stale');
  await prefs.setString(shortcutsKey, '[]');
  await prefs.setString(widgetActionsKey, '[]');
  await _redraw();
}

/// After the trial without a purchase the widget is a paid part: it only
/// asks to open the app.
Future<void> lockWidget({bool notStarted = false}) async {
  final prefs = await SharedPreferences.getInstance();
  // iOS before the App Store trial: "not started", not "over" (INTEG).
  final stale = notStarted ? S.widgetProefNietGestart : S.widgetProefVoorbij;
  // P034-0 (honderd perspectieven): redrawn only when something changed;
  // every locked background run redrew the widget, the shortcuts and
  // the tile for nothing.
  final changed = prefs.containsKey('zn_today_until') ||
      prefs.containsKey('zn_tomorrow_until') ||
      prefs.getString('zn_stale') != stale ||
      prefs.getString(shortcutsKey) != '[]' ||
      prefs.getString(widgetActionsKey) != '[]' ||
      _languageKeysStale(prefs);
  // Group AG (round 6): nor written again: five commits of the whole
  // preferences file on Android at every locked run.
  if (!changed) return;
  await _saveLanguageKeys(prefs);
  await prefs.remove('zn_today_until');
  await prefs.remove('zn_tomorrow_until');
  await prefs.setString('zn_stale', stale);
  // The shortcuts and the widget's button are a paid part too: none
  // after the trial.
  await prefs.setString(shortcutsKey, '[]');
  await prefs.setString(widgetActionsKey, '[]');
  await _redraw();
}

/// Ronde 7, groep AN (AN2): the widget's direction and the Quick
/// Settings tile's label follow the app language also while the widget
/// has no plan to show ([lockWidget], [clearWidgetDays]). Before, they
/// were written only with a plan ([saveWidgetDays]): after a switch to
/// Arabic or Hebrew during a locked or empty spell the widget's message
/// stood left to right, and the tile kept the old language's label.
bool _languageKeysStale(SharedPreferences prefs) =>
    prefs.getString('zn_rtl') != (appLanguage.value.isRtl ? '1' : '0') ||
    prefs.getString('zn_tile_label') != S.tegelLabel;

Future<void> _saveLanguageKeys(SharedPreferences prefs) async {
  final rtl = appLanguage.value.isRtl ? '1' : '0';
  if (prefs.getString('zn_rtl') != rtl) await prefs.setString('zn_rtl', rtl);
  if (prefs.getString('zn_tile_label') != S.tegelLabel) {
    await prefs.setString('zn_tile_label', S.tegelLabel);
  }
}

/// Written from a background isolate to have the widget redrawn
/// (SunMomentApplication.kt listens for it).
const widgetRedrawKey = 'zn_redraw';

Future<void> _redraw() async {
  _redrawDue = false;
  try {
    await _channel.invokeMethod<void>('update');
  } on MissingPluginException {
    // A background isolate (the morning task, a tap on "… aangezet" in a
    // message) has no receiver for the channel. The app's process watches
    // this key and redraws the widget then (SunMomentApplication.kt).
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          widgetRedrawKey, '${DateTime.now().microsecondsSinceEpoch}');
    } catch (e) {
      await logError('keep.widget', e, typeOnly: true);
    }
  } on PlatformException {
    // No widget placed, or the launcher refused; nothing to redraw.
  }
}

/// One shortcut on the app icon (long press), set by ShortcutSync.kt from
/// [shortcutsKey]. [action] goes to the app with the tap ("morgen",
/// "delen", "aan|yyyy-mm-dd|applianceId"; TodayScreen handles it).
class AppShortcut {
  /// The shortcut's id: the same id is one shortcut ("aan_wasmachine").
  final String id;
  final String shortLabel;
  final String longLabel;
  final String action;

  /// Shown only from [fromUtc] and before [untilUtc] (null: always).
  final DateTime? fromUtc;
  final DateTime? untilUtc;
  const AppShortcut({
    required this.id,
    required this.shortLabel,
    required this.longLabel,
    required this.action,
    this.fromUtc,
    this.untilUtc,
  });

  Map<String, Object> toJson() => {
        'id': id,
        'short': shortLabel,
        'long': longLabel,
        'action': action,
        if (fromUtc != null) 'from': fromUtc!.millisecondsSinceEpoch,
        if (untilUtc != null) 'until': untilUtc!.millisecondsSinceEpoch,
      };
}

/// Where the shortcuts are kept for ShortcutSync.kt (JSON, in order).
const shortcutsKey = 'zn_shortcuts';

/// The short label (≤ 10 characters, as Android advises): cut with "…".
///
/// u1surf (dim 13): never cut through a surrogate pair (an emoji in an own
/// appliance's name), which Android shows as "�".
///
/// Ronde 7, groep AN (AN10): counted and cut in characters as the eye
/// sees them (grapheme clusters), not in UTF-16 units: an emoji made of
/// several ("👩‍🍳", a flag, a skin tone) was cut in half into a stray
/// part, and a letter with a separate accent mark lost its accent; and a
/// short name with one emoji was cut while it fitted.
@visibleForTesting
String shortLabel(String s) {
  final chars = s.characters;
  if (chars.length <= 10) return s;
  return '${chars.take(9)}…';
}

String _short(String s) => shortLabel(s);

/// One stretch of time in which a run of today's plan asks for a tap, as
/// the card on Today: "Timer gezet" while its timer is to be set,
/// "aangezet" once it is time to switch on. For the app icon's shortcuts
/// and the widget's button.
class RunAction {
  /// 'yyyy-mm-dd' on the roof's clock.
  final String day;
  final String applianceId;

  /// The act is setting a timer ("Timer gezet: Wasmachine").
  final bool timer;

  /// From and until when it holds (null: from now, no end).
  final DateTime? fromUtc;
  final DateTime? untilUtc;
  const RunAction(
      {required this.day,
      required this.applianceId,
      required this.timer,
      this.fromUtc,
      this.untilUtc});

  /// "Timer gezet: Wasmachine" or "Wasmachine aangezet", as the button in
  /// the morning message.
  String get label => timer
      ? S.actieTimerGezet(S.applianceName(applianceId))
      : S.actieAangezet(S.applianceName(applianceId));

  Map<String, Object> toJson() => {
        'day': day,
        'id': applianceId,
        'label': label,
        // On the widget's button, right under the run's own row.
        'short': timer ? S.timerGezet : S.gedaan,
        if (fromUtc != null) 'from': fromUtc!.millisecondsSinceEpoch,
        if (untilUtc != null) 'until': untilUtc!.millisecondsSinceEpoch,
      };
}

/// The taps [today]'s plan asks for, seen at [nowUtc] (research of 28
/// October 2026, §3.3): for a run while it asks for one, as the card on
/// Today: "Timer gezet" while its timer is to be set (from when it
/// reaches), "aangezet" once it is time to switch on (from its start),
/// until the end of the window. Not for a run in [started] (marked done,
/// also by a housemate; Kotlin also skips a run marked later on the
/// widget's list). Nothing after [lockAtUtc].
///
/// a25fix4 (widget-3): every run for the widget's button (Kotlin shows
/// the first action valid at the moment); [maxRuns] caps the runs only
/// for the app icon's shortcuts ([shortcutsFor], [kMaxShortcuts]).
/// Before, a third run (the dryer at 14:00, no timer) never got the
/// widget's button, while Today and the widget's row named it.
List<RunAction> runActionsFor({
  required DayPlan? today,
  required DateTime localToday,
  required DateTime nowUtc,
  Map<String, DateTime?> started = const {},
  DateTime? lockAtUtc,
  Set<String> unknownIds = const {},
  bool unknownAll = false,
  int? maxRuns,
}) {
  // u2widget (D12): never past the day's midnight: the action carries
  // today's date, and a tap after midnight was dropped (another day).
  final dayEnd = placeDateUtc(localToday.year, localToday.month, localToday.day + 1);
  final last = lockAtUtc == null || lockAtUtc.isAfter(dayEnd)
      ? dayEnd
      : lockAtUtc;
  DateTime? cap(DateTime? t) => t == null || t.isAfter(last) ? last : t;
  final end = today?.doneByUtc;
  if (today == null ||
      today.verdict == DayVerdict.weinigZon ||
      today.windowStartUtc == null ||
      end == null ||
      !end.isAfter(nowUtc)) {
    return const [];
  }
  final day = isoDay(localToday);
  final out = <RunAction>[];
  var runs = 0;
  for (final v in runViews(today, nowUtc, started: started)) {
    if (maxRuns != null && runs >= maxRuns) break;
    if (v.over || started.containsKey(v.applianceId)) continue;
    RunAction segment(
            {required bool timer, DateTime? from, required DateTime until}) =>
        RunAction(
            day: day,
            applianceId: v.applianceId,
            timer: timer,
            fromUtc: from,
            untilUtc: cap(until));
    final start = v.steadyStartUtc;
    final hasTimer = v.run.appliance.timerKind != TimerKind.none;
    // Until the window's end; a run planned after the window until its
    // own end ([DayPlan.afterSun]).
    final runEnd = today.afterSun.containsKey(v.applianceId) &&
            v.run.endUtc.isAfter(today.windowEndUtc!)
        ? v.run.endUtc
        : today.windowEndUtc!;
    // update 3 (u3today): the timer not known ([runTimerUnknown]): the
    // row on Today, the message and the shortcut's own tap say
    // "Aangezet" for the planned start (u2today D15, R8 #15), from now
    // on and whatever the timer's reach. Before, the widget's button
    // said "Timer gezet" for that same run.
    final clock = !v.instr.startNow &&
        runTimerUnknown(v, unknownIds: unknownIds, unknownAll: unknownAll);
    if (v.instr.startNow || clock) {
      out.add(segment(timer: false, until: runEnd));
    } else if (hasTimer) {
      // Its timer is set from now (or from when it reaches), then it
      // is switched on at its start.
      out.add(segment(
          timer: true,
          from: v.instr.beyondTimerRange ? v.settableFromUtc : null,
          until: start));
      out.add(segment(timer: false, from: start, until: runEnd));
    } else {
      // No timer: switched on at its start.
      out.add(segment(timer: false, from: start, until: runEnd));
    }
    runs++;
  }
  return out;
}

/// The shortcuts on the app icon, seen at [nowUtc]:
/// - "Wasmachine aangezet" (or "Timer gezet: …") for the runs of [today]'s
///   plan while they ask for a tap ([runActionsFor]);
/// - "Morgen" and, when there is a plan for today or tomorrow
///   ([canShare]), "Plan delen".
/// None when not [unlocked] (after the trial). Nothing after [lockAtUtc].
List<AppShortcut> shortcutsFor({
  required DayPlan? today,
  required DateTime localToday,
  required DateTime nowUtc,
  Map<String, DateTime?> started = const {},
  required bool unlocked,
  bool canShare = true,
  DateTime? lockAtUtc,
  bool washer = true,
  Set<String> unknownIds = const {},
  bool unknownAll = false,
}) {
  if (!unlocked) return const [];
  DateTime? cap(DateTime? t) => lockAtUtc == null
      ? t
      : (t == null || t.isAfter(lockAtUtc) ? lockAtUtc : t);
  final out = <AppShortcut>[
    for (final a in runActionsFor(
        today: today,
        localToday: localToday,
        nowUtc: nowUtc,
        started: started,
        lockAtUtc: lockAtUtc,
        // update 3 (u3today): "aangezet" while the timer is not known.
        unknownIds: unknownIds,
        unknownAll: unknownAll,
        // At most two runs: "Morgen" and "Plan delen" keep their place.
        maxRuns: 2))
      AppShortcut(
        id: 'aan_${a.applianceId}',
        shortLabel: _short(S.applianceName(a.applianceId)),
        longLabel: a.label,
        action: 'aan|${a.day}|${a.applianceId}',
        fromUtc: a.fromUtc,
        untilUtc: a.untilUtc,
      ),
  ];
  out.add(AppShortcut(
      id: 'morgen',
      shortLabel: _short(S.snelMorgenKort),
      longLabel: S.snelMorgenLang,
      action: 'morgen',
      untilUtc: cap(null)));
  if (canShare) {
    out.add(AppShortcut(
        id: 'delen',
        shortLabel: _short(S.snelDelenKort),
        longLabel: S.snelDelenLang,
        action: 'delen',
        untilUtc: cap(null)));
  }
  // BACKLOG-DEVICES (M10): the question a voice assistant can open by
  // name; it opens Today ("vandaag"). u1surf (dim 29): last, so that it
  // is the one left out when there is no room: iOS shows four quick
  // actions, most launchers four shortcuts, and "Plan delen" fell off
  // when two runs asked for a tap. It names the washing machine only
  // in a house that has one ([washer]).
  // One run can have two entries with one id (its timer, then
  // "aangezet"): one shortcut at a time.
  if (whenShortcutEnabled &&
      {for (final x in out) x.id}.length < kMaxShortcuts) {
    out.add(AppShortcut(
        id: 'vraag',
        shortLabel: _short(S.snelWanneerKort),
        longLabel: washer ? S.snelWanneerLang : S.snelWanneerAlgemeen,
        // Ronde 7, groep AN (AN11): the day the app picks itself (Morgen
        // once today's sun is over), not always Today.
        action: 'beste',
        untilUtc: cap(null)));
  }
  return out;
}

/// u1surf (dim 29): the most app icon shortcuts the app sets: iOS shows
/// four Home Screen quick actions, most Android launchers four.
const kMaxShortcuts = 4;

/// Where the widget's button finds its runs (SunMomentWidgetViews.kt,
/// JSON [RunAction]s in order; the first that holds is shown).
const widgetActionsKey = 'zn_actions';

/// Stores [actions] for the widget's button; the next redraw shows it.
///
/// X3 (ronde 5): only when the list changed, as [saveWidgetDays] writes
/// its texts (area 26): on Android each write commits the whole
/// preferences file again, at every background run.
Future<void> saveWidgetActions(List<RunAction> actions) async {
  final prefs = await SharedPreferences.getInstance();
  final json = jsonEncode([for (final a in actions) a.toJson()]);
  if (prefs.getString(widgetActionsKey) == json) return;
  _redrawDue = true;
  await prefs.setString(widgetActionsKey, json);
}

/// Set by WidgetActionReceiver.kt at a tap on the widget's button
/// ("day|id|ms"): the widget ticks that run until it is logged.
const widgetPendingKey = 'zn_pending';

/// The tap on the widget's button is handled (logged or not): the widget
/// shows what is stored again.
Future<void> clearWidgetPending() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(widgetPendingKey);
  await _redraw();
}

/// "Ongedaan maken" on the widget right after its button logged a run
/// (review 4, #31; r4-w): SunMomentWidgetViews.kt shows it for a minute
/// (UNDO_MS) while the run is still marked done, and a tap takes the run
/// back ([widgetUndoActionId], notification_actions.dart).
const widgetUndoKey = 'zn_undo';

/// Offers "Ongedaan maken" for [applianceId] on [day] ('yyyy-mm-dd'),
/// from [now] on. Written before [clearWidgetPending], whose redraw shows
/// it.
Future<void> offerWidgetUndo(String day, String applianceId,
    {DateTime? now}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
      widgetUndoKey,
      jsonEncode({
        'day': day,
        'id': applianceId,
        'at': (now ?? utcNow()).millisecondsSinceEpoch,
        'label': S.ongedaanMaken,
        'spoken': S.veld(S.applianceName(applianceId), S.ongedaanMaken),
      }));
}

/// No "Ongedaan maken" on the widget (taken back, or another tap).
Future<void> clearWidgetUndo() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(widgetUndoKey);
}

/// Stores [shortcuts] for ShortcutSync.kt; the next redraw sets them.
/// Only when the list changed (X3, as [saveWidgetActions]).
Future<void> saveShortcuts(List<AppShortcut> shortcuts) async {
  final prefs = await SharedPreferences.getInstance();
  final json = jsonEncode([for (final s in shortcuts) s.toJson()]);
  if (prefs.getString(shortcutsKey) == json) return;
  _redrawDue = true;
  await prefs.setString(shortcutsKey, json);
}
