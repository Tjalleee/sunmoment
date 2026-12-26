/// The widget's texts, its button and the app icon's shortcuts as the
/// morning pipeline writes them. Split from scheduler.dart (review 4,
/// nr. 53); import that file, it re-exports this one.
library;

import 'package:flutter/foundation.dart';

import '../../config.dart' show widgetCarLineEnabled;
import '../../core/appliance_spec.dart';
import '../../core/day_inputs.dart';
import '../../core/place_clock.dart';
import '../../core/day_plan.dart';
import '../../core/day_sentence.dart' show greyGenericLine, handSentence;
import '../../core/headline.dart';
import '../../core/pv_system.dart';
import '../../core/week_ahead.dart';
import '../../core/when_away.dart';
import '../../core/off_grid.dart';
import '../../core/price_advice.dart';
import '../../core/regelboek.dart' show ExportBasis;
import '../../core/price_plan.dart';
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../data/sun_log.dart';
import '../../feedback/error_log.dart';
import '../../l10n/strings.dart';
import '../ahead.dart' show forecastTooOldAt;
import '../widget_sync.dart';
import 'common.dart';
import 'message_policy.dart';

/// The widget's line on a grey day [index] (0 = today), as Today's day
/// card says it, in the widget's short words: off-grid "do it sooner"
/// when the battery gets tight first ([batteryBeforeWaiting]); too little
/// sun for the appliances ([DayPlan.tooLittleSun], [tooLittle]) the one
/// honest line, unless a later day is worth waiting for; else the day to
/// wait for, or the best chance. Null: the general line.
@visibleForTesting
String? widgetLowSunLine(WeekOutlook week, int index, DateTime nowUtc,
    {bool tooLittle = false, OffGridOutlook? offGrid, bool laundry = true}) {
  // Review 10 #12: the same decision as Today's head and the message.
  final h = greyHeadline(week, index, nowUtc,
      tooLittle: tooLittle, offGrid: offGrid);
  return switch (h.kind) {
    HeadKind.batteryTight =>
      batteryTightLine(offGrid!, h.tight!,
          readUtc: nowUtc, laundry: laundry),
    HeadKind.tooLittle => S.teWeinigZonKort,
    // GROUP-L (angle 119): no "de was" without a laundry appliance.
    HeadKind.waitFor => laundry
        // The same reserve as the message's (message_policy).
        ? S.widgetBewaarVoor(h.day!.day.weekday, onzeker: h.day!.uncertain)
        : S.widgetWachtVoor(h.day!.day.weekday, onzeker: h.day!.uncertain),
    HeadKind.bestChance => S.widgetBesteKans(outlookWindow(h.day!)),
    // update 4 (a50 #12): off-grid has no grid to fall back on; else
    // the widget's general line ([widgetDay]).
    HeadKind.generic =>
      offGrid == null ? null : greyGenericLine(offGrid: true),
  };
}

/// u2widget (D13): the moment the widget's finish times for [day] are
/// read at ([widgetAnchorUtc]): the moment the user acts on. Usually the
/// morning message of that day; for "De avond ervoor" (evening only) the
/// evening message the day before, unless the timer cannot reach [day]'s
/// run from then ([eveningOutOfReach]: that day's message comes in the
/// morning). Before, the widget read a 15-hour timer set at 21:00 as one
/// set at 07:30: "klaar 12:30" next to the message's "rond 12:00".
@visibleForTesting
DateTime widgetAnchorFor(Settings settings, DateTime day, DayPlan? plan) {
  final eveningOnly = !settings.morningNotification &&
      settings.notifyWhen == NotifyWhen.evening;
  if (eveningOnly && !eveningOutOfReach(settings, plan, day)) {
    return placeDateUtc(day.year, day.month, day.day - 1,
        settings.eveningHour, settings.eveningMinute);
  }
  return widgetAnchorUtc(day, settings.notifyHour, settings.notifyMinute);
}

/// Group BL: [widgetAnchorFor] (without panels the morning message's
/// time) for the clock times in the rows, or null for "Op het moment
/// zelf": its message comes at the planned start and names the planned
/// finish, so the rows do too. Before, they read the timer at the hidden
/// morning time: "klaar 13:30" next to the message's "rond 12:50".
DateTime? rowAnchorFor(Settings settings, DateTime day, DayPlan? plan) {
  final noSun = noSunPlan(settings);
  if (settings.notifyWhen == NotifyWhen.moment &&
      (noSun
          ? cheapNowOn(settings)
          : settings.startNudge == true && settings.homeOn(day))) {
    return null;
  }
  return noSun
      ? widgetAnchorUtc(day, settings.notifyHour, settings.notifyMinute)
      : widgetAnchorFor(settings, day, plan);
}

/// u2widget (D13): whether [day]'s slot may show clock times from a
/// forecast fetched at [madeUtc]: not when it is too old at the moment it
/// is acted on ([anchorUtc]). Then the slot is written without times
/// ([timelessWidgetDay]).
///
/// update 4 (u4infra, a50 #31): the rule of the messages itself
/// ([forecastTooOldAt]: 30 h from the fetch and 48 h from a world pack's
/// [runUtc]). Before, 30 h counted from the model run (the old C41 rule),
/// so a world pack fetched in the evening lost tomorrow's times on the
/// widget while the messages kept them (every iPhone, every place
/// outside Europe).
@visibleForTesting
bool widgetForecastStale(DateTime? madeUtc, DateTime anchorUtc,
        {DateTime? runUtc}) =>
    madeUtc != null &&
    forecastTooOldAt(anchorUtc, fetchedUtc: madeUtc, runUtc: runUtc);

/// u2widget (D11): tonight's cheap run as tomorrow's slot says it the
/// evening before: "vandaag 23:00–01:00" ([Strings.vandaagTijd]), as the
/// slot's title already says "Morgen"; a run after midnight keeps
/// "(vannacht)" and a run tomorrow in the daytime "morgen 13:00"
/// ([cheapLine]).
@visibleForTesting
String tonightCheapLine(CheapRun r, DateTime nowUtc, {bool ahead = false}) {
  if (r.overnight || r.nextDay) {
    return cheapLine(r, seenUtc: nowUtc, ahead: ahead);
  }
  // update 3 (u3today): the names as Today's price lines join them
  // ([Strings.joinNames]: "、" in Japanese, "، " in Arabic).
  return (ahead ? S.prijsVerwachtGoedkoop : S.prijsGoedkoopst)(
      S.joinNames(r.applianceIds.map(S.applianceName)),
      S.vandaagTijd(cheapRunWindow(r, S.morgenTijd)),
      nacht: false);
}

/// Legal review 23-12-2026 (C10): whether the run [r] lies on hours of
/// our own price estimate ([PriceHour.est]) in [prices]. The widget then
/// adds " (schatting)" ([Strings.schattingAchtervoegsel]), as the card
/// and the strip show the badge "Schatting".
@visibleForTesting
bool runOnEstimate(CheapRun r, List<List<PriceHour>> prices,
        {bool aheadOnly = false}) =>
    prices.any((day) => day.any((h) =>
        h.est != null &&
        (!aheadOnly || h.est!.ahead) &&
        h.startUtc.isBefore(r.endUtc) &&
        h.endUtc.isAfter(r.startUtc)));

/// [line] about the run [r] with " (schatting)" when it lies on our own
/// estimate ([runOnEstimate]).
@visibleForTesting
String estimateMarked(String line, CheapRun r, List<List<PriceHour>> prices) =>
    runOnEstimate(r, prices) ? '$line${S.schattingAchtervoegsel}' : line;

Future<void> syncWidget(
    Settings settings,
    Map<DateTime, List<WeatherStep>> byDay,
    DateTime now,
    WeekOutlook week,
    DateTime fetchedLocal,
    {List<List<PriceHour>> prices = const [[], []],
    DateTime? madeUtc,
    DateTime? runUtc}) async {
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final noSun = noSunPlan(settings);
  // Runs logged today, housemates' included, stay off the widget. Only
  // when the widget's day (the forecast's) is today. Without panels: the
  // runs in the cheap hours (that log does not depend on the forecast).
  // Ronde 7, groep AN (AN4): also a forecast fetched before midnight
  // that covers today (offline in the morning on last night's fetch):
  // the widget plans today from it ([forDay]), as Today does, so it must
  // also know today's logged runs (a housemate's run came back as open)
  // and give today's button and shortcuts, as Today's card does. A
  // forecast too old for clock times still gets none ([staleOn]).
  final sameDay = sameDate(fetchedLocal, now) ||
      (byDay[today]?.isNotEmpty ?? false);
  final sun = sameDay && !noSun ? await SunLog.load() : null;
  final nowUtc = utcNow();
  final started = noSun
      ? await shiftStarted(settings, today)
      : <String, DateTime?>{
          // Left alone today (r4-w): as started, without a start.
          if (sun != null)
            for (final id in await skipsOn(today)) id: null,
          if (sun != null)
            for (final id in settings.toAppliances().map((a) => a.id))
              if (sun.isLogged(today, id)) id: sun.shownStart(today, id),
        };
  // The plan on the price leaves the runs marked in the cheap hours too.
  final priceStarted =
      noSun
          ? started
          : await shiftStarted(settings, today, sun: started);
  // SLOT-LOGICA-3: last night's runs only keep the plan from a new start
  // before 07:00; tonight's run stays on the widget.
  final lastNight = await shiftLastNight(settings, today);
  // The plan on the price per day (no panels: the whole plan; with panels
  // what does not fit in the sun), as Today's card makes it.
  PricePlan? priceFor(int index, DateTime day, DayPlan? sunPlan) {
    if (!noSun && sunPlan == null) return null;
    return pricePlan(settings, day,
        nowUtc: nowUtc,
        isToday: index == 0,
        sunPlan: noSun ? null : sunPlan,
        hours: index < prices.length ? prices[index] : const [],
        nextHours: index == 0 && prices.length > 1 ? prices[1] : const [],
        started: index == 0 ? priceStarted : const {},
        lastNight: index == 0 ? lastNight : const {});
  }

  // R3-A: the finish times are the ones the morning message of that day
  // gives ([widgetAnchorUtc]); u2widget (D13): the evening message's for
  // "De avond ervoor" ([widgetAnchorFor]).
  DateTime anchorOf(DateTime day, [DayPlan? plan]) => noSun
      ? widgetAnchorUtc(day, settings.notifyHour, settings.notifyMinute)
      : widgetAnchorFor(settings, day, plan);
  // u2widget (D13): no clock times from a forecast too old for them.
  bool staleOn(DateTime day, [DayPlan? plan]) =>
      !noSun &&
      widgetForecastStale(madeUtc, anchorOf(day, plan), runUtc: runUtc);
  final awayToday = settings.awayOn(today);
  // u1surf (C5): with the timer not known, the planned clock times, as
  // Today's head ([runClock]).
  final unknownIds = settings.timerUnknownIds;
  final unknownAll = timerUnknown(settings);
  // u1surf (C6): netting said, or timing saves nothing (Kernflow B9):
  // Today shows no plan rows and no act; the widget, its button, the
  // shortcuts and "Plan delen" give no timer advice either.
  final quiet = settings.timingQuiet;
  final todayPrice = noSun && !awayToday ? priceFor(0, today, null) : null;
  // Group BL: tomorrow's slot (from midnight on) with every appliance: one
  // marked today is open again then, as Today and the morning message have
  // it. Before, it was missing until the morning's background run, and the
  // others moved to other times then.
  PricePlan? tomorrowPrice() => todayPrice == null || started.isEmpty
      ? todayPrice
      : pricePlan(settings, today,
          nowUtc: nowUtc,
          isToday: true,
          hours: prices.isEmpty ? const [] : prices.first,
          nextHours: prices.length > 1 ? prices[1] : const [],
          lastNight: lastNight);
  // With panels: the sun plan, or on a grey day the better day to wait
  // for.
  WidgetDay? sunWidgetDay(int index, DateTime day, DayPlan? plan,
      {OffGridOutlook? offGrid}) {
    // u2widget (D35): when the time does not matter, no day to wait for
    // either ([widgetDay] says "Het tijdstip maakt niet uit").
    final line = quiet
        ? null
        : widgetLowSunLine(week, index, nowUtc,
            tooLittle: plan?.tooLittleSun ?? false,
            offGrid: offGrid,
            laundry: ApplianceSpec.anyLaundry(settings.applianceIds));
    // u2widget (low, dim 28): until the best chance ends only when the
    // line is that chance (the head's own kind): "Te weinig zon" or the
    // battery line keep the grey day until its evening, as Today.
    final head = quiet
        ? null
        : greyHeadline(week, index, nowUtc,
            tooLittle: plan?.tooLittleSun ?? false, offGrid: offGrid);
    return widgetDay(
      plan,
      day,
      // Today's late runs wait as on the card; tomorrow is all ahead.
      started: index == 0 ? started : const {},
      anchorUtc: rowAnchorFor(settings, day, plan),
      unknownIds: unknownIds,
      unknownAll: unknownAll,
      quiet: quiet,
      // Fixer 32 (finding 76): netting: "weinig uit", as Today.
      quietLine: quiet && !settings.ownUseSavesNothing
          ? S.widgetTijdWeinigUit
          // Audit of 9 December 2026, error 3: a net feed-in above the
          // price: better after sunset, as Today says.
          : quiet && settings.exportBasis == ExportBasis.net
          ? S.widgetNaZonsondergang
          : null,
      lowSunLine: line,
      lowSunUntilUtc: head?.kind == HeadKind.bestChance && line != null
          ? head!.day!.toUtc
          : null,
      greyUntilUtc: settings.eveningNotification
          ? greyDayEndUtc(day, settings.lat, settings.lon,
              hour: settings.eveningHour, minute: settings.eveningMinute)
          : greyDayEndUtc(day, settings.lat, settings.lon),
      // As Today: "only while someone is home" just when that is the
      // reason. Runs that do not fit (an own end time, quiet hours) are
      // named on today's slot; tomorrow's shows on both days, so its line
      // would name the wrong one.
      emptyLine: plan == null ||
              plan.skipped.isEmpty ||
              plan.skipped.containsValue(SkipReason.notHome) ||
              waitingForHome(settings, plan, day).isNotEmpty
          ? settings.emptyPlanText
          : index == 0 && plan.noRoomForPrice.isNotEmpty
          ? S.pastNietInZon(S.joinNames(plan.noRoomForPrice.map(S.applianceName)),
              isToday: true)
          : null,
    );
  }

  // u2widget (D11): today's cheap run that lasts past today's slot
  // (tonight's dryer after the sun's window): tomorrow's slot names it
  // the evening before ([tonightCheapLine]).
  CheapRun? todayLate;
  // Review (widget, round 3; [kWidgetCarLine]): the car's charging window
  // on the extra line; a battery or cheap line below takes its place.
  WidgetDay withCarLine(WidgetDay w, DayInputs inputs) {
    if (!widgetCarLineEnabled) return w;
    final car = carChargeLine(settings, inputs, nowUtc);
    return car == null ? w : w.copyWith(extraBefore: car, extraOnDay: car);
  }
  WidgetDay? forDay(int index, DateTime day) {
    final inputs = planDay(settings, byDay, day);
    // r4-m1 (review 4, #42): away: one calm line, no runs; off-grid only
    // the battery.
    if (settings.awayOn(day)) {
      return awayWidgetDay(day, inputs,
          stale: staleOn(day),
          homeBefore: !settings
              .awayOn(DateTime(day.year, day.month, day.day - 1)));
    }
    final sunPlan = inputs.hasForecast ? inputs.plan : null;
    if (noSun) {
      // a25fix4 (widget-1): tomorrow's runs on hourly prices are in
      // today's plan ([nextDayPricePlan]).
      final plan = index == 0
          ? todayPrice
          : (index == 1 ? nextDayPricePlan(tomorrowPrice(), day) : null) ??
              priceFor(index, day, null);
      return priceWidgetDay(
          plan,
          settings,
          day,
          isToday: index == 0,
          started: index == 0 ? started : const {},
          anchorUtc: rowAnchorFor(settings, day, null),
          sky: sunPlan?.sky,
          unknownIds: unknownIds,
          unknownAll: unknownAll,
          // Legal review 23-12-2026 (C10): " (schatting)".
          estimate:
              plan?.runs.any((r) => runOnEstimate(r, prices)) ?? false);
    }
    final w0 = sunWidgetDay(index, day, sunPlan, offGrid: inputs.offGrid);
    if (w0 == null) return null;
    // u2widget (D13): a forecast too old for clock times: the day's label
    // and "open the app", as the messages leave their times out then.
    if (staleOn(day, sunPlan)) return timelessWidgetDay(w0);
    // A second machine to switch on by hand, as Today says it, before
    // the car's line.
    final hand = sunPlan == null || quiet
        ? null
        : handStartsFor(settings, sunPlan, day,
            fromUtc: index == 0 ? nowUtc : anchorOf(day, sunPlan),
            except: index == 0 ? started.keys.toSet() : const {})
            .entries
            .firstOrNull;
    final handLine =
        hand == null ? null : handSentence(hand.key, hand.value).head;
    final w = handLine == null
        ? withCarLine(w0, inputs)
        : w0.copyWith(extraBefore: handLine, extraOnDay: handLine);
    // One more line where the widget has room: off-grid the battery
    // tonight; with a price contract the cheapest moment for what does
    // not fit in the sun (on a grey day: for every appliance).
    final budget = inputs.budget;
    final outlook = inputs.offGrid;
    if (outlook != null && budget != null) {
      // fixer 41 (r109): without a recent reading the level is a guess:
      // no percentage, as the evening message leaves it out then.
      if (outlook.estimated) return w;
      final pct = outlook.pct(budget.endKwh);
      return w.copyWith(
          extraBefore: S.widgetBatterij(pct, isToday: false),
          extraOnDay: S.widgetBatterij(pct, isToday: true));
    }
    // u1surf (C6): no cheapest moment to aim for when the time does not
    // matter.
    final runs = quiet
        ? const <CheapRun>[]
        : priceFor(index, day, sunPlan)?.runs ?? const <CheapRun>[];
    final cheap = runs.firstOrNull;
    if (cheap == null) return w;
    WidgetDay keepLate(WidgetDay slot) {
      // u2widget (D11): a run of today's that is still to come when the
      // slot ends goes on tomorrow's slot (below).
      if (index == 0) {
        todayLate = runs.where((r) => r.endUtc.isAfter(slot.untilUtc)).firstOrNull;
      }
      return slot;
    }
    // "morgen" only on today's slot: under tomorrow's title it is one day
    // off once the slot becomes today (review 3, 18 November 2026).
    final line = estimateMarked(
        cheapLine(cheap,
            seenUtc: index == 0 ? nowUtc : null,
            ahead: runOnEstimate(cheap, prices, aheadOnly: true)),
        cheap,
        prices);
    // GROUP-U (angle 207): a grey day with cheap hours still to come: the
    // cheapest moment is the widget's line, as it is the head of Today's
    // day ("Vandaag goedkoop: …"). Before, the line said "Bewaar de was
    // voor donderdag" or "Moet het toch? Dan vooral op netstroom." and
    // the cheap hours stood only on the extra line of the larger sizes.
    // Also when the panels give too little: Today's head is those hours.
    if ((sunPlan?.verdict == DayVerdict.weinigZon ||
            // Not a day whose sun the heat pump took: its own line.
            (sunPlan?.windowStartUtc == null &&
                !(sunPlan?.heatingTookTheSun ?? false))) &&
        // u2widget (D11): not for tomorrow's daytime (hourly prices):
        // Today moves on to Morgen then ([TodayController.priceRowsLeft]
        // leaves nextDay runs out), so the grey day must not stay here
        // until midnight.
        !cheap.nextDay &&
        w.runs.isEmpty &&
        greyCheapWindows(settings, index,
                hours: index < prices.length ? prices[index] : const [],
                day: day,
                fromUtc: nowUtc) !=
            null) {
      // SLOT-LOGICA-2: and for as long as Today shows those rows.
      // Before, the widget's grey day ended at sunset ([greyDayEndUtc],
      // about 16:40 in November) and it went on to tomorrow's sun, while
      // the cheap hours of tonight were still to come and Today still
      // showed them.
      // SLOT-LOGICA-3: until the run in the line ends (at most the end
      // of the day), not always midnight: "00:30–03:00", synced at 00:30,
      // stayed all day when no later run of the task replaced it.
      final dayEnd =
          placeDateUtc(day.year, day.month, day.day + 1);
      // More than one run left today: after the cheapest moment the line
      // names the others too, in the words of the widget without panels,
      // and stays until the last one ends. Before, only the first one, as
      // if the rest had no moment.
      final todays = [for (final r in runs) if (!r.nextDay) r];
      final others = todays.length < 2
          ? const <WidgetRun>[]
          : [
              for (final r in priceWidgetDay(
                          PricePlan(runs: todays), settings, day,
                          isToday: index == 0,
                          started: index == 0 ? started : const {},
                          anchorUtc: rowAnchorFor(settings, day, sunPlan),
                          unknownIds: unknownIds,
                          unknownAll: unknownAll)
                      ?.runs ??
                  const <WidgetRun>[])
                if (!cheap.applianceIds.contains(r.applianceId)) r,
            ];
      final lastEnd = others.isEmpty
          ? cheap.endUtc
          : todays.map((r) => r.endUtc).reduce((a, b) => a.isAfter(b) ? a : b);
      final shownEnd = lastEnd.isBefore(dayEnd) ? lastEnd : dayEnd;
      return keepLate(w.copyWith(
          line: [line, for (final r in others) r.label].join(' · '),
          untilUtc: w.untilUtc.isBefore(shownEnd) ? shownEnd : w.untilUtc));
    }
    // u2widget (D11), replacing u1surf (C43): a sunny slot ends at
    // [DayPlan.doneByUtc] again. C43 kept it until tonight's cheap run
    // ended, but the run stood only on the extra line, which the small
    // sizes and the Lock Screen never show (and the two-row size not
    // under two run rows): they showed the past window all evening and
    // hid tomorrow's "Morgen zonnig …", the evening's own news; a run of
    // tomorrow's daytime kept the slot until midnight. Now tonight's run
    // moves to tomorrow's slot, as "vandaag 23:00–01:00" ([todayLate]).
    return keepLate(w.copyWith(extraBefore: line, extraOnDay: line));
  }

  var todayWidget = forDay(0, today);
  var tomorrowWidget = forDay(1, tomorrow);
  final late = todayLate;
  if (late != null && tomorrowWidget != null && !staleOn(tomorrow)) {
    // u2widget (D11): tonight's run on tomorrow's slot the evening
    // before; a run of tomorrow's daytime (hourly prices) also on the
    // day itself when tomorrow names no cheap moment of its own.
    final lateAhead = runOnEstimate(late, prices, aheadOnly: true);
    tomorrowWidget = tomorrowWidget.copyWith(
        extraBefore: estimateMarked(
            tonightCheapLine(late, nowUtc, ahead: lateAhead), late, prices),
        extraOnDay: late.nextDay && tomorrowWidget.extraOnDay.isEmpty
            ? estimateMarked(
                cheapLine(
                    CheapRun(late.applianceIds, late.startUtc, late.endUtc),
                    ahead: lateAhead),
                late,
                prices)
            : null);
  }
  // u2widget (D12): without panels, all done today and nothing known for
  // tomorrow yet: the done day stays until midnight ([priceDoneWidgetDay])
  // instead of "Open SunMoment voor een nieuw plan".
  if (noSun &&
      todayWidget == null &&
      tomorrowWidget == null &&
      !awayToday &&
      todayPrice != null &&
      todayPrice.runs.isEmpty &&
      !todayPrice.flat) {
    final sky = planDay(settings, byDay, today);
    todayWidget = priceDoneWidgetDay(settings, today, started,
        sky: sky.hasForecast ? sky.plan.sky : null);
  }
  // P028-4 (honderd perspectieven): a phone in another zone reads the
  // widget's times as its own; Today has a banner, the widget says it:
  // "Tijden op de klok van Utrecht." In the line of a day without run
  // rows (the line is the note then); with run rows on the extra line.
  if (!phoneInPlaceZone()) {
    final note = S.widgetTijdThuis(settings.placeName);
    // Fixer 29 (reviews 66, 70): the line (a fragment such as "Bewaar de
    // was voor donderdag") ends as a sentence before the note; on the
    // one-line extra line the note comes first, so a long cheap line
    // cannot push it out of view.
    String add(String t) {
      if (t.isEmpty) return note;
      final end = t[t.length - 1];
      final closed = const {'.', '!', '?', '…', '。', '！', '？', '؟'}
          .contains(end);
      return S.zinnen(closed ? t : '$t${S.zinPunt}', note);
    }

    String first(String t) => t.isEmpty ? note : S.zinnen(note, t);
    WidgetDay? withZone(WidgetDay? d) => d == null
        ? d
        : d.runs.isEmpty && d.line.isNotEmpty
            ? d.copyWith(line: add(d.line))
            : d.copyWith(
                extraBefore: first(d.extraBefore),
                extraOnDay: first(d.extraOnDay));
    todayWidget = withZone(todayWidget);
    tomorrowWidget = withZone(tomorrowWidget);
  }
  final access = await Access.load();
  final unlocked = access.unlocked(nowUtc);
  // The app icon shortcuts, next to the widget's texts (ShortcutSync.kt
  // sets them at the redraw below). Today's runs only when the forecast
  // is today's. Without panels no run shortcuts: the app logs those in the
  // sun log; the widget's button (below) logs them as the card does.
  final sunToday = sameDay && !noSun && !awayToday && !quiet
      ? planFor(settings, byDay, today)
      : null;
  // u2widget (D13): no buttons or shortcuts with times from a forecast
  // too old for them.
  final sunTodayFresh =
      sunToday != null && !staleOn(today, sunToday) ? sunToday : null;
  // Without panels: the plan behind tomorrow's rows, for their button.
  final tomorrowRows = noSun && !settings.awayOn(tomorrow)
      ? nextDayPricePlan(tomorrowPrice(), tomorrow) ??
          priceFor(1, tomorrow, null)
      : null;
  try {
    await saveShortcuts(shortcutsFor(
      today: sunTodayFresh,
      localToday: today,
      nowUtc: nowUtc,
      started: started,
      unlocked: unlocked,
      // GROUP-W (angle 226): without panels only with a plan on the
      // price to hand over (ui/share_text.dart, buildPriceShareText):
      // not for "Het tijdstip maakt niet uit".
      // u1surf (dim 13, C6): not for a day of the away period (Today
      // hands nothing over then), nor when the time does not matter.
      canShare: noSun
          ? (todayWidget?.runs.isNotEmpty ?? false) ||
              (tomorrowWidget?.runs.isNotEmpty ?? false)
          : !quiet &&
              ((todayWidget != null && !awayToday) ||
                  (tomorrowWidget != null && !settings.awayOn(tomorrow))),
      lockAtUtc: access.lockAtUtc,
      washer: settings.applianceIds.contains(Appliance.washer.id),
      // update 3 (u3today): the button's word as Today's row says it.
      unknownIds: unknownIds,
      unknownAll: unknownAll,
    ));
    // The widget's button: the same moments, for the plan it shows.
    await saveWidgetActions(unlocked
        ? [
            ...runActionsFor(
                today: noSun
                    ? (todayPrice == null || todayPrice.runs.isEmpty
                        ? null
                        : pricePlanAsDay(todayPrice, settings))
                    : sunTodayFresh,
                localToday: today,
                nowUtc: nowUtc,
                started: started,
                lockAtUtc: access.lockAtUtc,
                // update 3 (u3today): "Aangezet" while the timer is not
                // known, as Today's row and the message say it.
                unknownIds: unknownIds,
                unknownAll: unknownAll),
            ...tomorrowWidgetActions(settings, byDay, tomorrow,
                nowUtc: nowUtc,
                lockAtUtc: access.lockAtUtc,
                stale: (plan) => staleOn(tomorrow, plan),
                pricePlan: tomorrowRows == null || tomorrowRows.runs.isEmpty
                    ? null
                    : pricePlanAsDay(tomorrowRows, settings)),
          ]
        : const []);
  } catch (e) {
    await logError('bg.shortcuts', e);
  }
  // Fixer 32 (review finding 73): read the logs again right before the
  // write. A run logged meanwhile in another isolate (a tap on the morning
  // message, posted just before this sync) must not come back on the
  // widget; the snapshot above is from before the plans were built.
  Iterable<String>? doneNow = noSun || sun != null ? started.keys : null;
  try {
    await debugBeforeWidgetSave?.call();
    if (noSun) {
      doneNow = (await shiftStarted(settings, today)).keys;
    } else if (sun != null) {
      final fresh = await SunLog.load();
      doneNow = {
        ...await skipsOn(today),
        for (final id in settings.toAppliances().map((a) => a.id))
          if (fresh.isLogged(today, id)) id,
      };
    }
  } catch (e) {
    // Unreadable now: the snapshot above.
    await logError('bg.widgetDone', e);
  }
  await saveWidgetDays(
    today: todayWidget,
    tomorrow: tomorrowWidget,
    // The forecast's own time: an offline run must not stamp 'now' on it.
    nowLocal: fetchedLocal,
    lockAtUtc: access.lockAtUtc,
    doneToday: doneNow,
    todayLocal: now,
    rtl: settings.language.isRtl,
    // M5 (verbeteringen ronde 3): the fetch as a moment, not read back
    // from its wall time (only when it is that same fetch).
    updatedUtc: madeUtc != null && placeTime(madeUtc) == fetchedLocal
        ? madeUtc
        : null,
  );
}

/// Ronde 7, groep AN (AN7): the button's moments for [tomorrow]'s sun
/// plan, from its midnight on (never the evening before: a tap logs the
/// run for the day it is about, and that day must have begun). The
/// widget turns to tomorrow's rows at midnight by itself (its alarm),
/// but its button stayed away until the next background run, often the
/// morning message's time: whoever sets the timer at 06:30, before the
/// 07:30 run, had to open the app for what the widget's row already
/// said. Group BL: without panels too, from [pricePlan] (tomorrow's plan
/// on the price as a day). None while away, when the time does not matter
/// ([Settings.timingQuiet]) or from a forecast too old for clock times
/// ([stale]).
@visibleForTesting
List<RunAction> tomorrowWidgetActions(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime tomorrow,
    {required DateTime nowUtc,
    DateTime? lockAtUtc,
    bool Function(DayPlan plan)? stale,
    DayPlan? pricePlan}) {
  final noSun = noSunPlan(settings);
  if (!noSun && settings.timingQuiet ||
      settings.awayOn(tomorrow)) {
    return const [];
  }
  final plan = noSun ? pricePlan : planFor(settings, byDay, tomorrow);
  if (plan == null || (stale?.call(plan) ?? false)) return const [];
  final dayStart = placeDateUtc(tomorrow.year, tomorrow.month, tomorrow.day);
  return [
    for (final a in runActionsFor(
        today: plan,
        localToday: tomorrow,
        nowUtc: nowUtc,
        lockAtUtc: lockAtUtc,
        unknownIds: settings.timerUnknownIds,
        unknownAll: timerUnknown(settings)))
      if (a.untilUtc == null || a.untilUtc!.isAfter(dayStart))
        RunAction(
            day: a.day,
            applianceId: a.applianceId,
            timer: a.timer,
            fromUtc: a.fromUtc == null || a.fromUtc!.isBefore(dayStart)
                ? dayStart
                : a.fromUtc,
            untilUtc: a.untilUtc),
  ];
}

/// r4-m1 (review 4, #42): the widget on a day of the away period: "Je
/// bent weg", no runs and no button; off-grid the battery tonight stays
/// (the only forecast kept while away). [homeBefore]: the first day away:
/// the evening before, someone is still home ("Morgen ben je weg").
@visibleForTesting
WidgetDay awayWidgetDay(DateTime day, DayInputs inputs,
    {bool stale = false, bool homeBefore = false}) {
  final outlook = inputs.offGrid;
  final budget = inputs.budget;
  // Fixer 28: no battery figure from a forecast too old for that day.
  // fixer 41 (r109): no guessed percentage without a recent reading.
  final pct = !stale && outlook != null && budget != null && !outlook.estimated
      ? outlook.pct(budget.endKwh)
      : null;
  return WidgetDay(
    titleBefore: homeBefore ? S.wegWidgetMorgen : S.wegWidget,
    titleOnDay: S.wegWidget,
    line: '',
    dayStartUtc: placeDateUtc(day.year, day.month, day.day),
    untilUtc: placeDateUtc(day.year, day.month, day.day + 1),
    verdict: inputs.hasForecast ? inputs.plan.sky : null,
    extraBefore: pct == null ? '' : S.widgetBatterij(pct, isToday: false),
    extraOnDay: pct == null ? '' : S.widgetBatterij(pct, isToday: true),
  );
}

/// Fixer 32: runs in [syncWidget] right before the logs are read again
/// for the widget; a test logs a run there, as another isolate would.
@visibleForTesting
Future<void> Function()? debugBeforeWidgetSave;

/// The widget's texts, its button and the app icon's shortcuts for [now],
/// as the morning task writes them.
@visibleForTesting
Future<void> syncWidgetForTest(Settings settings,
        Map<DateTime, List<WeatherStep>> byDay, DateTime now,
        {List<List<PriceHour>> prices = const [[], []],
        DateTime? fetchedLocal,
        DateTime? madeUtc,
        DateTime? runUtc}) =>
    syncWidget(
        settings,
        byDay,
        now,
        buildWeekOutlook(settings, byDay, DateTime(now.year, now.month, now.day)),
        fetchedLocal ?? now,
        prices: prices,
        madeUtc: madeUtc,
        runUtc: runUtc);
