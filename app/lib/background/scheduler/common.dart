/// Helpers shared by the scheduler's files (scheduler/*.dart). Internal:
/// scheduler.dart does not re-export them (review 4, nr. 53).
library;

import '../../config.dart' show morningCarLineEnabled;
import '../../core/day_inputs.dart';
import '../../core/flex_load.dart'
    show FlexAdvice, evAdvice, residualAfterRuns;
import '../../core/nudge_budget.dart' show NudgeRhythm;
import '../../core/place_clock.dart';
import '../../core/day_plan.dart';
import '../../core/pv_system.dart';
import '../../core/week_ahead.dart';
import '../../core/price_advice.dart';
import '../../core/pv_model.dart';
import '../../data/brightsky.dart' show coversDaylight, mostlyEstimated;
import '../../data/day_prices.dart';
import '../../data/day_skips.dart';
import '../../data/shift_log.dart';
import '../../data/settings.dart';
import '../../data/sun_log.dart';
import '../../data/yield_log.dart';
import '../../l10n/strings.dart';
import '../notifications.dart';
import '../nudge_log.dart';

/// The local day the next morning notification will arrive on: today when the
/// notify time is still ahead, otherwise tomorrow. Keeps the message and the
/// delivery day in sync (a run at 23:50 must describe TOMORROW).
DateTime deliveryDayFor(DateTime now, int notifyHour, int notifyMinute) {
  final notifyToday =
      DateTime(now.year, now.month, now.day, notifyHour, notifyMinute);
  return now.isBefore(notifyToday)
      ? DateTime(now.year, now.month, now.day)
      : DateTime(now.year, now.month, now.day + 1);
}

/// No panels (on the grid): the evening and weekly messages are about the
/// sun, so they stay away; the morning message, the widget and its button
/// follow the plan on the price (core/price_plan.dart), as Today does.
/// Audit of 9 December 2026 (error 2): also panels where exporting pays
/// more and the price changes in the day ([Settings.planOnPriceOnly]).
bool noSunPlan(Settings s) =>
    (!s.hasPanels && s.offGrid == null) || s.planOnPriceOnly;

/// "Elk uur een andere prijs" is on and the app has prices for the place.
bool hourlyOffered(Settings s) =>
    s.dynamicContract && s.offGrid == null && offersDynamicPrices(s);

/// The runs of [day] already marked in the cheap hours, with the start
/// the plan gave then ([ShiftLog.startedOn]): they keep that time, and a
/// dryer waits for the washing machine, as on Today. With panels also the
/// runs marked in the sun ([sun], today's): the plan on the price leaves
/// those alone, as Today's card does.
///
/// The runs left alone that day ("Vandaag niet", "Al gedaan (niet op
/// zon)", [skipsOn]) count as started too, without a start, as Today's
/// card counts them: they are not planned again and push nothing.
///
/// SLOT-LOGICA-3: with the runs marked the day before for [day]'s
/// daytime ([ShiftLog.startedFor]); the runs of last night are not in
/// here, they go to the plan apart ([shiftLastNight]).
///
/// Without a plan on the sun, the sun log's runs of [day] count too: a
/// housemate whose phone does plan on the sun may have started it.
Future<Map<String, DateTime?>> shiftStarted(Settings s, DateTime day,
    {Map<String, DateTime?> sun = const {}}) async {
  final log = await ShiftLog.load();
  return {
    for (final id in await skipsOn(day)) id: null,
    ...log.startedFor(day, s.toAppliances().map((a) => a.id)),
    ...noSunPlan(s) ? await sunStarted(s, day) : sun,
  };
}

/// SLOT-LOGICA-3: the runs of last evening and night seen from [day], for
/// the plan on the price (`lastNight` of [pricePlan]): no new start of
/// that appliance before 07:00 on [day], and nothing else
/// ([ShiftLog.lastNightFor]).
Future<Map<String, DateTime>> shiftLastNight(Settings s, DateTime day) async =>
    (await ShiftLog.load())
        .lastNightFor(day, s.toAppliances().map((a) => a.id));

/// The runs of [day] left alone on this phone ([DaySkips], r4-a1; read
/// here by r4-w); none when they cannot be read.
Future<Set<String>> skipsOn(DateTime day) async {
  try {
    return (await DaySkips.load(day)).keys.toSet();
  } catch (_) {
    return const {};
  }
}

/// Today's runs marked in the sun log, with the start shown then.
Future<Map<String, DateTime?>> sunStarted(Settings s, DateTime day) async {
  final sun = await SunLog.load();
  return {
    for (final id in s.toAppliances().map((a) => a.id))
      if (sun.isLogged(day, id)) id: sun.shownStart(day, id),
  };
}

/// Whether a message at [deliveryUtc] still comes before the end of the
/// trial ([lockAtUtc]; null: never locked).
bool beforeLock(DateTime? lockAtUtc, DateTime deliveryUtc) =>
    lockAtUtc == null || deliveryUtc.isBefore(lockAtUtc);

/// "Goedkoopste moment: 23:00–01:00 (Wasdroger)", as the price card says.
///
/// SLOT-LOGICA-3: [seenUtc]: when the line is read. In the night (before
/// 07:00) a run in the night after reads "morgen 05:00–06:50", not
/// "(vannacht)": that word is then the night that is going on
/// ([nightAfter]).
///
/// Legal review 23-12-2026 (C9): [ahead]: the run lies on our own
/// forecast ahead ([PriceAdvice.isAhead]): "Verwacht goedkoop".
String cheapLine(CheapRun r, {DateTime? seenUtc, bool ahead = false}) {
  final after = seenUtc != null && nightAfter(r.startUtc, seenUtc);
  // SLOT-LOGICA-2: the end to five minutes, as the price card and
  // Today's rows show it ("12:00–13:50"; before "12:00–13:52").
  final window = cheapRunWindow(r, S.morgenTijd);
  // update 3 (u3today): the names joined as on Today's price lines
  // ([Strings.joinNames]), not always with ", ".
  return (ahead ? S.prijsVerwachtGoedkoop : S.prijsGoedkoopst)(
      S.joinNames(r.applianceIds.map(S.applianceName)),
      after && !r.nextDay ? S.morgenTijd(window) : window,
      nacht: r.overnight && !after);
}

String outlookWindow(DayOutlook d) => windowText(d.fromUtc!, d.toUtc!);

/// c5pkg2 (concurrentie p2-B, flag [kMorningCarLine]): the car's line in
/// the morning message about [d] ("Auto: laden kan van 11:00 tot
/// 15:00."), or null. The same sum as Today's car card
/// (today_controller.dart: [evAdvice] on [residualAfterRuns] of the
/// day's plan, with that day's entry of the week schedule), from the
/// message's own time [notifyUtc] on: never hours that are over then.
/// Only with panels on the grid, a car set with its phases (a charger
/// that picks its own hours gets no line, as on Today), the car at home
/// that day ([Settings.carHomeOn]) and someone home by the week schedule,
/// from the homecoming hour on if there is one (else Today asks "Staat de auto wel thuis?"). No boiler line: its
/// time switch is set once for weeks.
String? morningCarLine(Settings s, DayInputs d, DateTime notifyUtc) {
  if (!morningCarLineEnabled) return null;
  return carChargeLine(s, d, notifyUtc);
}

/// The car's line about [d] from [fromUtc] on, whatever the switches say:
/// [morningCarLine] and the widget's extra line ([kWidgetCarLine]).
String? carChargeLine(Settings s, DayInputs d, DateTime notifyUtc) {
  final (:shown, :ev) = carWindowFor(s, d, notifyUtc);
  if (!shown || ev == null || !ev.toUtc.isAfter(notifyUtc)) return null;
  // P005-2 (honderd perspectieven): with the current the window was
  // worked out for, as the card on Today; at a higher current most of
  // it comes from the grid.
  return S.autoOchtend(clockAt(ev.fromUtc), clockAt(ev.toUtc),
      ev.amps ?? s.evLoadAmps);
}

/// The car's window on the sun for [carChargeLine] from [notifyUtc] on:
/// [shown] false when no car line is given at all (no car set with its
/// phases, off-grid, no forecast, the car or nobody home), else [ev] the
/// window or null. Ronde 6, groep AC: the morning run keeps it
/// ([PlanAnchorStore.remember]), as Today does.
({bool shown, FlexAdvice? ev}) carWindowFor(
    Settings s, DayInputs d, DateTime notifyUtc) {
  const none = (shown: false, ev: null);
  if (s.evPhases <= 0 || s.offGrid != null || !s.hasPanels) return none;
  // As Today (_flexShown): when the time does not matter, or the plan
  // goes on the price alone, no charging window on the sun beside it.
  if (s.timingQuiet || s.planOnPriceOnly) return none;
  if (!d.hasForecast || d.steps.isEmpty) return none;
  if (d.acKw.length != d.steps.length) return none;
  if (!s.carHomeOn(d.day)) return none;
  // Everyone out: only from a known homecoming hour on.
  if (!s.homeOn(d.day) && s.homecomingOn(d.day) == null) return none;
  final ev = evAdvice(
      steps: d.steps,
      residual: residualAfterRuns(
          d.steps,
          surplusSeries(d.acKw,
              someoneHome: s.homeOn(d.day), heatingKw: d.plan.heatingKw),
          d.plan),
      verdict: d.plan.verdict,
      phases: s.evPhases,
      maxAmps: s.evMaxAmps,
      nowUtc: carHomeFromUtc(s, d.day, notifyUtc),
      minAmps: s.evMinAmpsUsed,
      cc: s.placeCc,
      sunShare: s.evSunShareOn(d.day),
      needKwh: s.evWindowKwhOn(d.day),
      busy: carWaitFor(s, d.plan, d.day),
      room: carRoomFor(s, d.plan, d.day, steps: d.steps, acKw: d.acKw),
      // Ronde 6, groep AC (V13): the window Today advised before.
      keep: sticksToAdvice(s) ? keptPlanAnchors[isoDay(d.day)]?.car : null);
  return (shown: true, ev: ev);
}

/// The plan for [day], or null when the forecast does not cover it.
DayPlan? planFor(Settings settings, Map<DateTime, List<WeatherStep>> byDay,
    DateTime day) {
  final d = planDay(settings, byDay, day);
  return d.hasForecast ? d.plan : null;
}

/// [day]'s place in the outlook seen from [now] (0 = today), by date.
int dayIndex(DateTime now, DateTime day) =>
    DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;

/// The day the next morning message is about (and goes out on).
Future<DateTime> morningTarget(Settings settings, DateTime now) async {
  final target =
      deliveryDayFor(now, settings.notifyHour, settings.notifyMinute);
  // The time was moved later after today's message went out: the next one
  // is for tomorrow, never a second one today.
  if (target.day == now.day && await Notifications.morningSentToday(now)) {
    return DateTime(now.year, now.month, now.day + 1);
  }
  return target;
}

/// The ranked prices of [day] from [prices] (today's and tomorrow's, seen
/// at [now]); empty for another day.
List<PriceHour> pricesOf(
    List<List<PriceHour>> prices, DateTime now, DateTime day) {
  final i = dayIndex(now, day);
  return i >= 0 && i < prices.length ? prices[i] : const [];
}

/// The model's expected kWh for [day] with the FROZEN yardstick of [log]
/// (as [recordExpectedYield] stores it for today, scheduler/pipeline.dart),
/// so it compares fairly with the stored days. Null when the forecast does
/// not cover the day's daylight, or its sun is mostly estimated.
double? frozenExpectedKwh(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime day, YieldLog log) {
  final d = DateTime(day.year, day.month, day.day);
  final steps = byDay[d] ?? const <WeatherStep>[];
  if (!coversDaylight(steps, d) || mostlyEstimated(steps)) return null;
  final frozen = frozenYardstick(
      settings,
      log.baselineK != null && log.baselineFor == settings.baselineFingerprint
          ? log.baselineK!
          : settings.yearlyFactor());
  return dayKwh(steps, acPowerSeries(frozen, steps, settings.lat, settings.lon));
}

/// The roof as the watchdog measures it: the forecasts' own system
/// (planes, inverter, plug-in limit, shade, ...) with the FROZEN
/// calibration [baselineK] instead of the learned one. One helper for
/// [recordExpectedYield] and [frozenExpectedKwh] (update 1, C1: a copy by
/// hand dropped the shade, so a shaded roof read as 'too low').
///
/// Update 2 (u2money, D22): of the panels the entered yields measure
/// ([Settings.yieldYardstick]: a balcony set next to the roof is left out).
PvSystem frozenYardstick(Settings settings, double baselineK) =>
    settings.yieldYardstick(baselineK);

/// P038-0 (honderd perspectieven): the message that starts a quiet sunny
/// streak ([steadyWindow]) says so (under its first line), as kernflow §4
/// promised: the
/// next days stay quiet while the window holds ([steadyQuiet]). [index]
/// is the day of [week] the message is about.
String withSteadyOpener(String body, WeekOutlook week, int index) {
  if (index < 0 || index >= week.days.length) return body;
  final d = week.days[index];
  final from = d.fromUtc, to = d.toUtc;
  if (from == null || to == null) return body;
  // Fixer 26: on its own line under the first one, so the act and its
  // clock time stay what a folded message shows (kMorningMax).
  final opener = S.vasteZonOpener(clockAt(from), clockAt(to));
  return underFirstLine(body, opener);
}

/// [body] with [line] on its own line under the first one.
String underFirstLine(String body, String line) {
  final nl = body.indexOf('\n');
  return nl < 0
      ? '$body\n$line'
      : '${body.substring(0, nl)}\n$line${body.substring(nl)}';
}

/// P038-0: whether the message about [day] starts the stored quiet
/// streak ([NudgeLog.steadyStreak]); never with "Elke zonnige dag" (no
/// quiet then).
Future<bool> startsSteadyStreak(Settings s, DateTime day) async =>
    s.nudgeRhythm != NudgeRhythm.every &&
    ((await NudgeLog.steadyStreak())?.startsWith('${isoDay(day)}|') ?? false);
