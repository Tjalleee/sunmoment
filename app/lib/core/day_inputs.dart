import 'dart:async';
import 'dart:math' show max, min;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../config.dart'
    show oneHousePlanEnabled, ownPowerLimitEnabled, stickyPlanEnabled;

import '../data/brightsky.dart' show coversDaylight;
import '../data/day_prices.dart'
    show hasHourlyPriceSource, hourlySourceCode, priceZoneFor;
import '../data/savings.dart' show asksExportCost;
import '../data/own_price.dart' show ownPriceActive;
import '../data/settings.dart';
import 'appliance_spec.dart';
import 'battery.dart';
import 'day_plan.dart';
import 'when_away.dart';
import 'ev_charge.dart' show evChargeKw;
import 'flex_load.dart';
import 'money_starts.dart';
import 'off_grid.dart';
import 'off_main.dart';
import 'outage_windows.dart' show OutageSpan;
import 'place_clock.dart';
import 'price_advice.dart' show CheapRun, PriceHour, priceDayFlat;
import 'pv_model.dart';
import 'pv_system.dart';
import 'plan_context.dart';
import 'quiet_hours.dart' show QuietHours, kAwakeFromHour;
import 'sun_hours.dart' show sunShareOfDay;
import 'tariff.dart' show ContractKind, SpecialWindow, tariffQuarters;
import 'week_ahead.dart';

/// Group AG (round 6): the plans made in one run, kept for that run
/// only ([withPlanMemo]). A background run planned the same day up to
/// 20 times (the messages, the widget, the week, the set-ahead days);
/// with a home battery every one of those planned all eight days again
/// (107 day plans, about 0.6 s of work per run on a test VM). Within one
/// run the settings, the forecast and the minute are the same, so the
/// plan is too.
final _planMemoKey = Object();

/// Runs [body] with the day plans of the same settings object, the same
/// forecast map, the same day and the same minute kept ([planDay],
/// [planDays] without an own roof or context). Only for a run that does
/// not change the settings while it plans (the morning pipeline).
T withPlanMemo<T>(T Function() body) => runZoned(body,
    zoneValues: {_planMemoKey: <Object, Object>{}});

Map<Object, Object>? get _planMemo =>
    Zone.current[_planMemoKey] as Map<Object, Object>?;

/// Tests: how many days were planned ([_planDay]) since the last reset.
@visibleForTesting
int debugPlanDayCount = 0;

T _memo<T extends Object>(String kind, Settings s,
    Map<DateTime, List<WeatherStep>> byDay, DateTime day, T Function() make,
    [Object? kept]) {
  final memo = _planMemo;
  if (memo == null) return make();
  final key = (
    kind,
    s,
    byDay,
    day,
    clock.now().millisecondsSinceEpoch ~/ 60000,
    kept,
    knownHourPrices
  );
  return memo.putIfAbsent(key, make) as T;
}

/// One day's plan with what it was made from. Today, the coming days, the
/// notifications and the widget all plan a day this way ([planDay]), so
/// they never disagree.
class DayInputs {
  /// Local midnight on the town's clock.
  final DateTime day;
  final List<WeatherStep> steps;

  /// The roof's output per step, kW.
  final List<double> acKw;
  final DayPlan plan;

  /// False when the forecast does not (yet) cover this day's daylight.
  final bool hasForecast;

  /// Off-grid ([Settings.offGrid]): the battery over the coming days, the
  /// same for every day of [planDays]; null on the grid.
  final OffGridOutlook? offGrid;

  const DayInputs({
    required this.day,
    required this.steps,
    required this.acKw,
    required this.plan,
    required this.hasForecast,
    this.offGrid,
  });

  /// Off-grid: this day's battery budget.
  BudgetDay? get budget => offGrid?.dayAt(day);

  DayInputs _with(DayPlan plan, OffGridOutlook outlook) => DayInputs(
      day: day,
      steps: steps,
      acKw: acKw,
      plan: plan,
      hasForecast: hasForecast,
      offGrid: outlook);
}

/// What one run uses off-grid, kWh: washer, dishwasher and dryer as the
/// sun log counts them ([PlanContext.runKwh], with the user's own numbers
/// of [ctx]); an own appliance at its full power for its whole program
/// (the safe side for a battery).
double offGridRunKwh(Appliance a, PlanContext ctx) =>
    ApplianceSpec.isBuiltIn(a.id)
        ? ctx.runKwh(a.id, const {}, a.programDuration.inMinutes)
        : a.peakKw * a.programDuration.inMinutes / 60;

/// The appliances that only the long steps of their timer keep out of
/// [plan] on [day], with the moment to switch them on by hand
/// ([handStartOf]). One rule for Today, the messages and the widget: only
/// when someone is home, and not where the price or the battery gives its
/// own advice. [except]: started or left alone today.
Map<String, DateTime> handStartsFor(Settings s, DayPlan plan, DateTime day,
    {required DateTime fromUtc, Set<String> except = const {}}) {
  if (!s.homeOn(day) ||
      s.offGrid != null ||
      s.timingQuiet ||
      s.contract?.kind == ContractKind.timeOfUse ||
      s.contract?.kind == ContractKind.dynamic ||
      // Also the hours of a grid company beside one price.
      s.tariffSchedule != null) {
    return const {};
  }
  final out = <String, DateTime>{};
  final also = <PlannedRun>[];
  for (final a in s.toAppliances()) {
    if (except.contains(a.id) || plan.batteryRunOf(a.id) != null) continue;
    final at = handStartOf(plan, a, fromUtc: fromUtc, also: also);
    if (at == null) continue;
    out[a.id] = at;
    // Between two cuts several machines may want the same gap.
    if (plan.quiet?.allOutages != null) {
      also.add(PlannedRun(appliance: a, startUtc: at));
    }
  }
  return out;
}

/// Whether the plan may say "too little sun" ([DayPlan.tooLittleSun]): on
/// the grid with panels and without a battery (a battery can give the
/// rest of the heating; off-grid plans on the battery).
///
/// R3-B (review 6, §1.45, E-47): a plug-in battery does not give the
/// heating power of a washer; the honest line stays with it.
bool honestSunPlan(Settings s) =>
    s.hasPanels && s.offGrid == null && !s.battery.hasHome;

/// What a run of [applianceId] marked "Aangezet" saves, kWh, for
/// [SunLog.logDone]: the extra own-sun kWh at the start the card shows
/// ([SunGain.savedKwh]). On the grid without a plan that knows the run (no
/// forecast, a grey day, too little sun, a run no longer on the plan):
/// 0, never more than it was. Off-grid without a sunny plan: null (the
/// run counts as before). The same rule for Today's card, the app icon's
/// shortcut, the message and the widget's button.
double? loggedSavedKwh(Settings s, DayPlan? plan, String applianceId,
    DateTime? shownStartUtc) {
  // r5-d: a run "uit je batterij" counts its own sun with the round trip
  // ([BatteryDay.runSavedKwh]), as the plan placed it.
  if (plan?.batteryRunOf(applianceId) != null) {
    return plan!.battery!.runSavedKwh[applianceId] ?? 0.0;
  }
  if (plan?.gain == null) return s.offGrid == null ? 0.0 : null;
  if (shownStartUtc == null) return 0.0;
  return plan!.savedKwhOf(applianceId, shownStartUtc);
}

/// r5-d: what a run of [applianceId] marked "Timer gezet" / "Aangezet"
/// took from the home battery, kWh with the round trip, for
/// [SunLog.logDone]'s `batteryKwh` (the "Batterij" line of the overview);
/// null when it is no run "uit je batterij" on [plan].
double? loggedBatteryKwh(DayPlan? plan, String applianceId) =>
    plan?.batteryRunOf(applianceId) == null
        ? null
        : plan!.battery!.runBatteryKwh[applianceId];

/// Ronde 6, groep AC (V13): what the app advised before per day
/// ([PlanAnchor]), as kept on this phone (data/plan_anchor_store.dart
/// loads and keeps them; empty until then). The planner keeps that window
/// and those starts unless a new forecast makes others clearly better.
/// 'yyyy-mm-dd' on the town's clock → the anchor.
Map<String, PlanAnchor> keptPlanAnchors = const {};

/// The hourly prices known on this phone, per day of the town's clock
/// ('yyyy-mm-dd'), ranked as every screen reads them, and where they came
/// from ([hourlySourceCode]).
class KnownHourPrices {
  final String source;
  final Map<String, List<PriceHour>> days;
  const KnownHourPrices(this.source, this.days);
}

/// The hourly prices the plans of a sunny day count with
/// ([moneyRatesFor]): Today, the messages, the widget and their buttons
/// set the same ones before they plan (data/hour_prices.dart). Null or
/// without a day: that day is planned on the sun alone.
KnownHourPrices? knownHourPrices;

/// Whether [s] plans with [keptPlanAnchors]: on the grid without a
/// battery the app reckons with (with one, the battery moves the runs
/// after the plan, [planDays]; off-grid the battery decides).
bool sticksToAdvice(Settings s) =>
    s.offGrid == null && s.estimateBattery == null;

/// Whether the sun's share of a run counts passing clouds
/// ([SunPower.clouds]): a roof on the grid without a battery. A battery
/// bridges a cloud. On a balcony set the plain count was right already
/// (0.25 shown, 0.25 measured, as [kSkySpread]): its small power is
/// mostly below the house's own use, where bright spells make up for the
/// clouds.
bool countsClouds(Settings s) =>
    !debugNoClouds &&
    s.offGrid == null &&
    !s.plugInSolar &&
    !s.battery.hasHome &&
    s.estimateBattery == null;

/// Tests only: count each hour of the forecast as even sun.
@visibleForTesting
bool debugNoClouds = false;

PlanAnchor? _keptFor(Settings s, DateTime day,
        Map<String, PlanAnchor>? keep) =>
    sticksToAdvice(s) ? (keep ?? keptPlanAnchors)[isoDay(day)] : null;

/// The plan for [day] (a local date) from the forecast grouped by day.
/// Pass [system], [appliances] and [context] when planning several days in
/// a row: they only depend on the settings.
DayInputs planDay(
  Settings s,
  Map<DateTime, List<WeatherStep>> byDay,
  DateTime day, {
  PvSystem? system,
  List<Appliance>? appliances,
  PlanContext? context,
}) {
  // Off-grid, a day's plan depends on the days before it (the battery):
  // plan the outlook from today, as Today does.
  if (s.offGrid != null) {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final i = DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    if (i >= 0 && i <= kOutlookDays) {
      return planDays(s, byDay, today, context: context)[i];
    }
  }
  // r5-d: the home battery carries over from day to day, as off-grid.
  // c5pkg5 (p7): the plug-in battery of a known size too.
  if (s.estimateBattery != null) {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final i = DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    if (i >= 0 && i <= kOutlookDays) {
      return planDays(s, byDay, today, system: system, context: context)[i];
    }
  }
  DayInputs make() {
    final list = appliances ?? s.toAppliances();
    return _planDay(s, byDay, day,
        system: system,
        appliances: list,
        context: context ?? s.planContext(appliances: list),
        keep: _keptFor(s, day, null));
  }

  // Group AG: kept for the run ([withPlanMemo]) when made from the
  // settings alone. The kept advice (group AC) is part of the key.
  return system == null && appliances == null && context == null
      ? _memo('day', s, byDay, day, make, _keptFor(s, day, null))
      : make();
}

/// F9 (verbeteringen ronde 2): the hours the sun plan of [day] keeps
/// free: the quiet hours ([quiet], "Niet plannen als je slaapt") and a
/// "Liever geen stroom" window ([window], E3 "Speciale uren vandaag")
/// when it is for [day]. "De app plant dan niets" in "Waarom?" now holds
/// for the sun plan as well as the price plan; a late or pushed run keeps
/// out of it too ([DayPlan.quiet]). The window is widened to whole
/// quarter hours, the steps [QuietHours.touches] looks at. A window of
/// cheap or free hours ("Juist goedkoop") changes nothing on the sun.
QuietHours? sunQuiet(QuietHours? quiet, SpecialWindow? window, DateTime day) {
  final w = window;
  if (w == null ||
      !w.avoid ||
      w.day.year != day.year ||
      w.day.month != day.month ||
      w.day.day != day.day) {
    return quiet;
  }
  final from = w.fromMin ~/ 15 * 15;
  final to = ((w.toMin + 14) ~/ 15 * 15).clamp(0, 24 * 60);
  if (to <= from) return quiet;
  return QuietHours(from ~/ 60, to ~/ 60 % 24,
      fromMinute: from % 60, toMinute: to % 60, also: quiet);
}

/// Group L (L6, the coordinator's guard of 22 December 2026): the
/// earliest time of day an early wash may start, so the user hears of it
/// first: the morning message's time plus a quarter hour. Null when the
/// evening message alone speaks for the day (it named the plan the
/// evening before); with neither on, the morning time all the same.
Duration? earlyWashNotBefore(Settings s) =>
    !s.morningNotification && s.eveningNotification
        ? null
        : Duration(hours: s.notifyHour, minutes: s.notifyMinute + 15);

/// [plan] with the room its runs have together ([DayPlan.powerRoom]): the
/// own power limit less the house, plus the least own sun of the stretch,
/// as the car's room ([carRoomFor]); with only a capacity tariff what the
/// heaviest run alone takes from the grid. [plan] itself without either.
DayPlan _withPowerRoom(Settings s, DayPlan plan, DateTime day,
    List<WeatherStep> steps, List<double> acKw) {
  if (plan.runs.length < 2 || s.offGrid != null) return plan;
  final limit = ownPowerLimitEnabled ? s.powerLimitKw : null;
  if (limit == null && !s.hasPeakCharge) return plan;
  final room = limit == null
      ? plan.runs.fold(0.0, (m, r) => max(m, r.appliance.peakKw))
      : limit -
          baseLoadKw(someoneHome: s.homeOn(day), heatingKw: plan.heatingKw);
  final sun = ownSunKwAt(plan, steps, acKw);
  return plan.withPowerRoom(PowerRoom(
      (from, to) => room + leastSunKw(sun, from, to),
      hard: limit != null));
}

/// The first moment of [day] a start chosen on the price may take: people
/// are up and the morning message has named it ([earlyWashNotBefore]).
DateTime _firstStartOf(Settings s, DateTime day) {
  final awake = placeDateUtc(day.year, day.month, day.day, kAwakeFromHour);
  final told = earlyWashNotBefore(s);
  if (told == null) return awake;
  final at =
      placeDateUtc(day.year, day.month, day.day, 0, told.inMinutes);
  return at.isAfter(awake) ? at : awake;
}

/// What a kWh costs and brings at each moment of [day], for the choice of
/// the starts on a sunny day ([withCheapestStarts]). Null where the money
/// does not depend on the moment or is not known: no panels, off-grid, net
/// metering, a feed-in worth more than the price, a home battery, or fixed
/// hours without their prices or without a feed-in price. Hourly prices:
/// [_hourlyRates].
MoneyRates? moneyRatesFor(Settings s, DateTime day) {
  if (!s.hasPanels ||
      s.offGrid != null ||
      s.timingQuiet ||
      s.planOnPriceOnly ||
      s.battery != BatteryKind.none) {
    return null;
  }
  final limit = planExportLimitKw(s);
  final t = s.tariffSchedule;
  if (_hourlyRates(s, day, limit) case final hourly?) return hourly;
  if (t == null) {
    // One price, or hourly prices the plan does not know: any own sun is worth the same, so the most own sun wins.
    return MoneyRates(
        priceAt: (_) => 1,
        feedInAt: (_) => 0,
        exportLimitKw: limit,
        nightPlan: false,
        varies: false);
  }
  if (t.grid != null) return null;
  final own = s.ownTariffOn(day);
  final export = own == null ||
          own.netMetering ||
          own.currency != s.currency ||
          own.export == null
      ? null
      : own.export! -
          (asksExportCost(s.country) ? own.exportCost ?? 0 : 0);
  if (export == null) return null;
  for (final h in tariffQuarters(t, day)) {
    if (t.priceAt(placeFields(h.startUtc)) == null) return null;
  }
  return MoneyRates(
      priceAt: (u) => t.priceAt(placeFields(u)) ?? 0,
      feedInAt: (_) => export,
      exportLimitKw: limit);
}

/// [moneyRatesFor] on hourly prices: the exchange price of the hour, moved
/// to what a kWh costs this home. The exchange says what the hours differ,
/// not what comes on top, so the price is set by what a kWh from the grid
/// costs more than one fed in ([Settings.ownUseGapOn]) at the day's middle
/// price. Paid per hour for what goes back: the feed-in moves along. Of a
/// country's range the high end counts: the own sun then weighs as much as
/// it can. Over a year homes lower in the range still paid less than with
/// the plan on the sun alone.
///
/// Null, so on the sun alone: no prices for (all of) this day's waking
/// hours, a day whose hours cost about the same ([priceDayFlat]), our own
/// estimate, or no gap known.
MoneyRates? _hourlyRates(Settings s, DateTime day, double? exportLimitKw) {
  final known = knownHourPrices;
  if (!s.dynamicContract ||
      known == null ||
      known.source != hourlySourceCode(s)) {
    return null;
  }
  final hours = known.days[isoDay(day)] ?? const <PriceHour>[];
  if (hours.isEmpty || hours.any((h) => h.est != null)) return null;
  final gap = s.ownUseGapOn(day);
  if (gap == null) return null;
  // In the home's own money only (the app knows no exchange rates). An own
  // price is in it already, but Danish kroner count as euros there.
  final money = ownPriceActive(s)
      ? (s.currency == 'DKK' ? 'EUR' : s.currency)
      : priceZoneFor(s)?.currency;
  if (money != s.currency) return null;
  final night = known.days[
          isoDay(DateTime(day.year, day.month, day.day + 1))] ??
      const <PriceHour>[];
  final all = [
    ...hours,
    if (night.isNotEmpty && night.first.startUtc == hours.last.endUtc) ...night
  ];
  // Every hour from waking to midnight, without a gap.
  final awake = placeDateUtc(day.year, day.month, day.day, kAwakeFromHour);
  final midnight = placeDateUtc(day.year, day.month, day.day + 1);
  if (hours.first.startUtc.isAfter(awake) ||
      hours.last.endUtc.isBefore(midnight)) {
    return null;
  }
  for (var i = 1; i < all.length; i++) {
    if (all[i].startUtc != all[i - 1].endUtc) return null;
  }
  if (priceDayFlat(hours,
      nextHours: night, day: day, nextDaytime: s.planIntoNextDay(day))) {
    return null;
  }
  PriceHour at(DateTime u) {
    if (u.isBefore(all.first.startUtc)) return all.first;
    for (final h in all) {
      if (u.isBefore(h.endUtc)) return h;
    }
    return all.last;
  }

  final sorted = [for (final h in hours) h.cost]..sort();
  final middle = sorted[sorted.length ~/ 2];
  double over(DateTime u) => (at(u).cost - middle) / 1000;
  final hourlyFeed = s.exportHourlyHere;
  final now = utcNow();
  return MoneyRates(
      priceAt: (u) => gap.high + over(u),
      feedInAt: (u) => hourlyFeed ? over(u) : 0,
      exportLimitKw: exportLimitKw,
      untilUtc: all.last.endUtc,
      nowUtc: sameDate(day, placeFields(now)) ? now : null);
}

DayInputs _planDay(
  Settings s,
  Map<DateTime, List<WeatherStep>> byDay,
  DateTime day, {
  PvSystem? system,
  required List<Appliance> appliances,
  required PlanContext context,
  PlanAnchor? keep,
}) {
  debugPlanDayCount++;
  final pv = system ?? s.toPvSystem();
  var steps = byDay[day] ?? const <WeatherStep>[];
  // Logica-ronde 5: in time order, one step per start ([stepOrder]).
  final order = stepOrder(steps);
  if (order != null) steps = [for (final i in order) steps[i]];
  // R11B (review 11, #11): panels under snow (the user's word): no sun.
  // 7.12.1: without panels the home battery gets no sun from an old
  // roof's figures: [_withHomeBattery] gives it none (fix 24.12.1).
  final ac = s.snowOn(day)
      ? List<double>.filled(steps.length, 0)
      : acPowerSeries(pv, steps, s.lat, s.lon);
  final planned = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: appliances,
      // r4-m1 (review 4, #34): the day's entry of the week schedule.
      someoneHome: s.homeOn(day),
      anchorEndUtc: s.anchorEndUtcFor(day),
      timersSetUtc: s.offGrid == null ? s.timersSetUtcFor(day) : null,
      capacityKw: pv.ratedAcKw,
      // Core batch (P008-0): the label against what this geometry can
      // give today on a clear sky.
      // The yardstick without calibration (as [PvSystem.ratedAcKw]).
      labelCapacityKw:
          clearSkyPeakKw(pv.withCalibration(1.0), steps, s.lat, s.lon),
      sunShare: sunShareOfDay(steps, s.lat, s.lon),
      honest: honestSunPlan(s),
      clouds: countsClouds(s),
      shareCaps: context.sunShares,
      afterSun: s.offGrid == null,
      // R3-C (review 6, §8.6): the heat pump by this day's expected
      // temperature (the month without one), plus the house's own delta.
      heatingKw: s.heatPumpKw == null
          ? context.heatingLoadKw
          : s.heatingLoadKwFor(day, steps) + context.houseDeltaKw,
      houseDeltaKw: context.houseDeltaKw,
      // Cycle 3, group G: "Niet plannen als je slaapt" also keeps the sun
      // runs out (not off-grid: there the battery decides, and the
      // switch is not shown).
      // F9 (verbeteringen ronde 2): a "Liever geen stroom" window of this
      // day keeps the sun runs out too ([sunQuiet]).
      quiet: s.offGrid == null
          ? sunQuiet(s.noRunHours, s.specialToday, day)
          : null,
      // A-12 (kExportLimitPlan, read in the planner): the inverter's
      // feed-in limit; not off-grid (nothing is fed in there).
      exportLimitKw: planExportLimitKw(s),
      // Group L (L6): the early wash never before the day's message can
      // name it, and not on hourly prices the plan does not see.
      earlyWashNotBefore: earlyWashNotBefore(s),
      earlyWashBlocked: s.dynamicContract && hasHourlyPriceSource(s),
      // Ronde 6, groep AC (V13): what the app advised before for this day.
      keep: keep,
    );
  final rates = moneyRatesFor(s, day);
  final cheap = rates == null
      ? planned
      : withCheapestStarts(planned,
          steps: steps,
          acKw: ac,
          appliances: appliances,
          someoneHome: s.homeOn(day),
          rates: rates,
          earliestUtc: _firstStartOf(s, day),
          shareCaps: context.sunShares,
          keep: stickyPlanEnabled ? keep : null);
  final plan = _withPowerRoom(s, cheap, day, steps, ac);
  return DayInputs(
    day: day,
    steps: steps,
    acKw: ac,
    // u1plan (C18): a day of the away period has no runs (nobody starts
    // one), so the off-grid outlook, the home battery's estimate and the
    // day after it count none. One rule for every user of the plan.
    plan: s.awayOn(day) ? plan.withoutRuns() : plan,
    hasForecast: coversDaylight(steps, day, nowLocal: placeNow()),
  );
}

/// Today ([today], a local date) and the coming [kOutlookDays] days. Days
/// are built by date fields, so a 23- or 25-hour DST day is still one day.
/// [system]: the roof as [Settings.toPvSystem] gives it, when already
/// made (it reads the typical year's cache of this isolate). [context]:
/// [Settings.planContext] when already made.
///
/// [keep]: the advice kept per day ([keptPlanAnchors] when null).
List<DayInputs> planDays(Settings s, Map<DateTime, List<WeatherStep>> byDay,
    DateTime today,
    {PvSystem? system,
    PlanContext? context,
    Map<String, PlanAnchor>? keep}) {
  // Group AG: kept for the run ([withPlanMemo]) when made from the
  // settings alone (a home battery asked this for every single day).
  if (system == null && context == null && keep == null && _planMemo != null) {
    return _memo('days', s, byDay, today,
        () => List<DayInputs>.unmodifiable(
            _planDays(s, byDay, today, shared: true)),
        keptPlanAnchors);
  }
  return _planDays(s, byDay, today,
      system: system, context: context, keep: keep);
}

/// [shared]: each day's own plan comes from (and goes into) the run's
/// memo too, as a single [planDay] of that day makes it.
List<DayInputs> _planDays(Settings s, Map<DateTime, List<WeatherStep>> byDay,
    DateTime today,
    {PvSystem? system,
    PlanContext? context,
    Map<String, PlanAnchor>? keep,
    bool shared = false}) {
  system ??= s.toPvSystem();
  final appliances = s.toAppliances();
  final ctx = context ?? s.planContext(appliances: appliances);
  DayInputs one(DateTime day) {
    final kept = _keptFor(s, day, keep);
    DayInputs make() => _planDay(s, byDay, day,
        system: system, appliances: appliances, context: ctx, keep: kept);
    return shared ? _memo('day', s, byDay, day, make, kept) : make();
  }

  final days = [
    for (var i = 0; i <= kOutlookDays; i++)
      one(DateTime(today.year, today.month, today.day + i)),
  ];
  final og = s.offGrid;
  // c5pkg5 (concurrentie p7): the home battery, else the plug-in battery
  // of a known size: the same reckoning ([Settings.estimateBattery]).
  // The plug-in battery has no level reading ([Settings.homeBatteryLevelAt]
  // is the home battery's): it starts from yesterday's estimate or empty.
  final home = s.estimateBattery;
  if (og == null && home != null) {
    return _withHomeBattery(s, home, byDay, days, appliances, ctx, system);
  }
  if (og == null) return days;
  // The battery's reckoning runs over the days with a forecast, from
  // today on (core/off_grid.dart).
  final inputs = <BudgetInput>[];
  for (final d in days) {
    if (d.steps.isEmpty) break;
    // R3-B (review 6, §9.4): a day of the pause has its own fixed use.
    inputs.add(BudgetInput(d.day, d.steps, d.acKw, away: s.awayOn(d.day)));
  }
  final r = planOffGrid(og, inputs, [for (final d in days) d.plan],
      nowUtc: utcNow(),
      kwhOf: (a) => offGridRunKwh(a, ctx),
      replan: (i, without) => _planDay(s, byDay, days[i].day,
              system: system,
              appliances: [
                for (final a in appliances)
                  if (!without.contains(a.id)) a
              ],
              context: ctx)
          .plan);
  return [
    for (final (i, d) in days.indexed) d._with(r.plans[i], r.outlook),
  ];
}

/// A-13 (kOneHousePlan): when the car should not charge on [day] by [s]'s
/// plan [plan]: the heavy runs' heating and the boiler's block
/// as the boiler card works it out ([Settings.boilerClockNow]), so
/// Today, the morning message and the battery's sum use one rule.
/// A-14 (kOwnPowerLimit): the same once the user entered an own power
/// limit ([Settings.powerLimitKw]), but only for the loads that would
/// come above it together with the car at its highest current and the
/// house's base load (tester gamma, 30 Nov 2026: a high limit made the car
/// wait for every run and lose about a sixth of its own sun in a year).
///
/// Ronde 8 (AF22): the limit holds for what the house takes from the
/// grid: in the plan's sun window its own sun ([steps], [acKw]) comes off
/// ([ownSunKwAt]).
List<BusySpan> carBusyFor(Settings s, DayPlan plan, DateTime day,
    {List<WeatherStep> steps = const [], List<double> acKw = const []}) {
  final limit = s.powerLimitKw;
  if (!oneHousePlanEnabled && !(ownPowerLimitEnabled && limit != null)) {
    return const [];
  }
  // Group AF (round 6): at the voltage the car's window counts with.
  final carKw = evChargeKw(s.evLoadPhases, s.evLoadAmps, cc: s.placeCc);
  final base =
      baseLoadKw(someoneHome: s.homeOn(day), heatingKw: plan.heatingKw);
  // Group Q (round 4): the block the boiler card shows on [day].
  final block = s.boilerClockShown;
  return carBusy(plan,
      boiler: block,
      boilerKw: block == null ? 0 : s.boilerProfileNow.kw,
      day: day,
      overKw: oneHousePlanEnabled ? null : limit! - carKw - base,
      sunKw: oneHousePlanEnabled ? null : ownSunKwAt(plan, steps, acKw));
}

/// A-14 (kOwnPowerLimit): what the own power limit leaves the car on [day]
/// beside [plan]'s runs and the boiler's block ([carRoom]); for the second
/// car also beside the first in its window ([first]). Empty with the
/// one-house plan ([carBusyFor] rules then).
///
/// Where the highest peak costs money and the car may take a part from the
/// grid ([Settings.evPartGridOn]): beside a heavy load the house takes no
/// more from the grid than it does on a night with the car alone
/// ([_peakKwWithCar]): on top of another load it would set a higher peak.
List<CarRoom> carRoomFor(Settings s, DayPlan plan, DateTime day,
    {List<WeatherStep> steps = const [],
    List<double> acKw = const [],
    FlexAdvice? first}) {
  final base =
      baseLoadKw(someoneHome: s.homeOn(day), heatingKw: plan.heatingKw);
  final own = s.powerLimitKw;
  final peak = s.hasPeakCharge && s.evPartGridOn(day)
      ? _peakKwWithCar(s, base)
      : null;
  final limit = own == null || peak == null ? own ?? peak : min(own, peak);
  if (oneHousePlanEnabled || !ownPowerLimitEnabled || limit == null) {
    return const [];
  }
  final block = s.boilerClockShown;
  return carRoom(plan,
      limitKw: limit,
      baseKw: base,
      boiler: block == null || block.hours <= 0
          ? null
          : (
              fromUtc:
                  placeDateUtc(day.year, day.month, day.day, block.fromHour),
              toUtc: placeDateUtc(day.year, day.month, day.day, block.toHour)
            ),
      boilerKw: block == null ? 0 : s.boilerProfileNow.kw,
      other:
          first == null ? null : (fromUtc: first.fromUtc, toUtc: first.toUtc),
      otherKw: first?.amps == null
          ? 0
          : evChargeKw(s.evLoadPhases, first!.amps!,
              cc: s.placeCc, maxAmps: first.maxAmps),
      steps: steps,
      acKw: acKw);
}

/// What a home with a car takes from the grid at least where the highest
/// peak counts ([carRoomFor]): the house ([baseKw]) with the car alone at
/// its lowest current, or at the power that puts the usual charge in it in
/// a night of [_kNightHours] hours; never below [kPeakHomeKw].
double _peakKwWithCar(Settings s, double baseKw) {
  if (s.evLoadPhases <= 0) return kPeakHomeKw;
  final least =
      evChargeKw(s.evLoadPhases, s.evMinAmpsUsed, cc: s.placeCc, maxAmps: s.evLoadAmps);
  return max(kPeakHomeKw,
      baseKw + max(least, (s.evNeedKwh ?? 0) / _kNightHours));
}

const _kNightHours = 8;

/// The peak a home has anyway where it counts, kW: in Flanders everyone pays for a peak of 2.5 kW
/// at least ("Die bijdrage komt overeen met een piek van 2,5 kW",
/// https://www.vlaamsenutsregulator.be/elektriciteit-en-aardgas/nettarieven/capaciteitstarief,
/// opened 26 Dec 2026). Elsewhere an own choice: about one heating machine.
const kPeakHomeKw = 2.5;

/// From when the car can charge at home on [day]: from [nowUtc] on, and on
/// a day everyone is out not before the homecoming hour of the week
/// schedule ([Settings.homecomingOn]).
DateTime? carHomeFromUtc(Settings s, DateTime day, DateTime? nowUtc) {
  final back = s.anchorEndUtcFor(day);
  if (back == null) return nowUtc;
  return nowUtc == null || back.isAfter(nowUtc) ? back : nowUtc;
}

/// The waiting of the one-house plan ([kOneHousePlan]); with only an own
/// power limit [carRoomFor] says what fits. And [day]'s hours without
/// power ([Settings.outageWindows]).
List<BusySpan> carWaitFor(Settings s, DayPlan plan, DateTime day) => [
      if (oneHousePlanEnabled) ...carBusyFor(s, plan, day),
      ...outagesOn(s, day),
    ];

/// The stretches without power on [day], by the town's clock
/// ([Settings.outageWindows]); empty without a schedule.
List<OutageSpan> outagesOn(Settings s, DateTime day) =>
    s.outageWindows?.between(placeDateUtc(day.year, day.month, day.day),
        placeDateUtc(day.year, day.month, day.day + 1)) ??
    const [];

/// The runs on the price ([runs]) the car should not charge beside on [day]:
/// all of them, unless the own power limit ([Settings.powerLimitKw]) says
/// that the car at its highest current, the house and the heaviest of them
/// fit together. With a capacity tariff every peak counts, so then always
/// all of them.
List<CheapRun> runsBesideCar(
    Settings s, List<CheapRun> runs, DateTime day) {
  final limit = s.powerLimitKw;
  if (!ownPowerLimitEnabled ||
      limit == null ||
      s.hasPeakCharge ||
      runs.isEmpty ||
      s.evLoadPhases <= 0) {
    return runs;
  }
  final ids = {for (final r in runs) ...r.applianceIds};
  final heaviest = s
      .toAppliances()
      .where((a) => ids.contains(a.id))
      .fold(0.0, (m, a) => max(m, a.peakKw));
  final all = evChargeKw(s.evLoadPhases, s.evLoadAmps, cc: s.placeCc) +
      heaviest +
      baseLoadKw(
          someoneHome: s.homeOn(day),
          heatingKw: s.planContext().heatingLoadKw);
  return all <= limit ? const [] : runs;
}

/// R3-B (review 6, §1.38): the long loads of one day that take the same
/// surplus as the home battery ([BatteryLoad]): the car in the window its
/// card advises ([evAdvice], window × kW) and the boiler in its time
/// switch's block ([clock], with [boiler]'s kWh spread over the block).
/// The same rules as Today's card, so the sums agree.
List<BatteryLoad> flexLoadsOn({
  required List<WeatherStep> steps,
  required List<double> acKw,
  required DayPlan plan,
  required DateTime day,
  required bool someoneHome,
  int evPhases = 0,
  int evMaxAmps = 16,
  int evMinAmps = kEvMinAmps,
  int ev2Phases = 0,
  int ev2MaxAmps = 16,
  double evSunShare = 1,
  double ev2SunShare = 1,
  double? evNeedKwh,
  String? cc,
  BoilerClock? clock,
  BoilerProfile? boiler,
  DateTime? nowUtc,
  bool boilerAtNight = false,
  List<BusySpan> carBusy = const [],
  List<CarRoom> Function(FlexAdvice? first)? roomOf,
}) {
  final out = <BatteryLoad>[];
  if (steps.isEmpty || acKw.length != steps.length) return out;
  if (evPhases > 0 || ev2Phases > 0) {
    final residual = residualAfterRuns(
        steps,
        surplusSeries(acKw,
            someoneHome: someoneHome, heatingKw: plan.heatingKw),
        plan);
    final ev = evPhases <= 0
        ? null
        : evAdvice(
        steps: steps,
        residual: residual,
        verdict: plan.verdict,
        phases: evPhases,
        maxAmps: evMaxAmps,
        nowUtc: nowUtc,
        busy: carBusy,
        room: roomOf?.call(null) ?? const [],
        // Review (Dec 2026): the car's own lowest current and the town's
        // country, as Today's card, so the window and kW agree.
        minAmps: evMinAmps,
        sunShare: evSunShare,
        needKwh: evNeedKwh,
        cc: cc);
    if (ev != null) {
      out.add(BatteryLoad(
          fromUtc: ev.fromUtc,
          toUtc: ev.toUtc,
          kw: evChargeKw(evPhases, ev.amps!, cc: cc, maxAmps: ev.maxAmps),
          car: true));
    }
    // kSecondCar: the second car on what the first leaves, as Today.
    final ev2 = ev2Phases <= 0
        ? null
        : secondEvAdvice(
            steps: steps,
            residual: residual,
            verdict: plan.verdict,
            first: ev,
            firstPhases: evPhases,
            phases: ev2Phases,
            maxAmps: ev2MaxAmps,
            sunShare: ev2SunShare,
            nowUtc: nowUtc,
            busy: carBusy,
            room: roomOf?.call(ev) ?? const [],
            cc: cc);
    if (ev2 != null) {
      out.add(BatteryLoad(
          fromUtc: ev2.fromUtc,
          toUtc: ev2.toUtc,
          kw: evChargeKw(ev2Phases, ev2.amps!, cc: cc, maxAmps: ev2.maxAmps),
          car: true));
    }
  }
  if (clock != null && boiler != null && clock.hours > 0) {
    out.add(BatteryLoad(
        fromUtc: placeDateUtc(day.year, day.month, day.day, clock.fromHour),
        toUtc:
            placeDateUtc(day.year, day.month, day.day, clock.toHour),
        kw: boiler.kw * boiler.duration.inMinutes / 60 / clock.hours));
  } else if (clock == null && boilerAtNight && boiler != null) {
    // a25fix3 (battery-4): weeks with too little sun: the boiler card says
    // "Laat hem 's nachts opwarmen" ([boilerClock] null). A battery in
    // self-use covers that too, so it counts: its whole heating time
    // ([BoilerProfile.duration]) from midnight, the night before the day
    // and the night after it (where "tot de ochtend" is counted).
    final dur = boiler.duration;
    if (dur > Duration.zero && boiler.kw > 0) {
      for (final d in [day.day, day.day + 1]) {
        final from = placeDateUtc(day.year, day.month, d);
        out.add(BatteryLoad(fromUtc: from, toUtc: from.add(dur), kw: boiler.kw));
      }
    }
  }
  return out;
}

/// r5-d: [days] with the home battery's estimate on each plan
/// ([DayPlan.battery], core/battery.dart [planHomeBattery]): today from
/// the level the user read, else from yesterday's forecast when there is
/// one, else empty; each next day from the day before.
///
/// Update 2 (u2money, D44): [pv] is the roof [planDays] got: on another
/// isolate a fresh [Settings.toPvSystem] lacks the town's typical year
/// (its calibration), so the battery's start and the boiler block would
/// differ from Today's own by a few %.
List<DayInputs> _withHomeBattery(Settings s, Battery b,
    Map<DateTime, List<WeatherStep>> byDay, List<DayInputs> days,
    List<Appliance> appliances, PlanContext ctx, PvSystem pv) {
  if (days.isEmpty) return days;
  BatteryDayInput input(DayInputs d) => (
        day: d.day,
        steps: d.steps,
        // Fix 24.12.1: no panels, no sun in the battery (it may still
        // charge in cheap hours); the roof fields keep their old values.
        acKw: s.hasPanels ? d.acKw : List<double>.filled(d.acKw.length, 0),
        plan: d.plan,
        // u1plan (C18): nobody home on a day away.
        someoneHome: !s.awayOn(d.day) && s.homeOn(d.day),
        // 7.3.1: home in the evening also on a day with a homecoming.
        homeEvening: !s.awayOn(d.day),
      );
  final first = days.first.day;
  final y = DateTime(first.year, first.month, first.day - 1);
  BatteryDayInput? yesterday;
  final ySteps = byDay[y];
  if (ySteps != null && ySteps.isNotEmpty) {
    final yd = _planDay(s, byDay, y,
        system: pv, appliances: appliances, context: ctx);
    yesterday = input(yd);
  }
  final nowUtc = utcNow();
  final today = dateOf(placeTime(nowUtc));
  // R3-B (review 6, §1.38, E-7): the car in its advised window and the
  // boiler in its time switch's block take their sun before the battery.
  final profile = s.boilerProfileNow;
  // The block the boiler card shows (it keeps an earlier setting while
  // that still gives 95%), and none where the card shows no sun block.
  final clock = s.boilerClockShown;
  final inPlan = s.boilerInPlan;
  List<BatteryLoad> loadsOf(BatteryDayInput d) {
    return flexLoadsOn(
        steps: d.steps,
        acKw: d.acKw,
        plan: d.plan,
        day: d.day,
        someoneHome: d.someoneHome,
        // u1plan (C18): no car charging at home on a day away (the
        // boiler's time switch runs on).
        // update 4 (#15): a charger that regulates itself counts too.
        evPhases:
            s.carHomeOn(d.day) && !s.awayOn(d.day) ? s.evLoadPhases : 0,
        evMaxAmps: s.evLoadAmps,
        evMinAmps: s.evMinAmpsUsed,
        ev2Phases:
            s.car2HomeOn(d.day) && !s.awayOn(d.day) ? s.ev2LoadPhases : 0,
        ev2MaxAmps: s.ev2MaxAmps,
        evSunShare: s.evSunShareOn(d.day),
        ev2SunShare: s.evSunShareOn(d.day, second: true),
        evNeedKwh: s.evWindowKwhOn(d.day),
        cc: s.placeCc,
        clock: clock,
        // a25fix3 (battery-4): heated at night when there is no block.
        boiler: inPlan == BoilerKind.none ? null : profile,
        boilerAtNight: clock == null && inPlan != BoilerKind.none,
        nowUtc: carHomeFromUtc(
            s, d.day, sameDate(d.day, today) ? nowUtc : null),
        carBusy: carWaitFor(s, d.plan, d.day),
        roomOf: (first) => carRoomFor(s, d.plan, d.day,
            steps: d.steps, acKw: d.acKw, first: first),
      );
  }
  // Ronde 8 (AF19): a fresh live charge of the linked home battery is
  // today's start level; without one, the level the user gave (as before).
  final live = s.estimateIsPlug
      ? null
      : liveBatteryLevel(b, liveHomeBatteryReading(), nowUtc);
  final est = planHomeBattery(b, [for (final d in days) input(d)],
      appliances: {for (final a in appliances) a.id: a},
      level: live ?? s.homeBatteryLevelAt(nowUtc),
      levelMeasured: live != null,
      yesterday: yesterday,
      loadsOf: loadsOf,
      house: s.batteryHouse,
      // R3-B (§6.5): on a day the battery fills, the runs after it is
      // full when that saves more.
      moveAfterFull: true,
      // Logic cycle 2, round 4: "Niet 's nachts plannen" holds for the
      // runs from the battery too.
      quiet: s.noRunHours,
      // a25fix3 (battery-3): today's runs from the battery from now on.
      nowUtc: nowUtc,
      homeFromOf: (d) => s.anchorEndUtcFor(d.day));
  return [
    for (final (i, d) in days.indexed)
      i < est.length && est[i] != null
          ? DayInputs(
              day: d.day,
              steps: d.steps,
              acKw: d.acKw,
              plan: (est[i]!.movedAfterFull
                      ? est[i]!.gain!.input.plan
                      : d.plan)
                  .withBattery(est[i]),
              hasForecast: d.hasForecast,
              offGrid: d.offGrid)
          : d,
  ];
}

/// [planDays] on another core (r4-m2, review 4, #40), so Today's first
/// frame and its scrolling never wait for it. The same result: the roof
/// (with its calibration, which needs this isolate's typical-year cache),
/// the town's zone, "now" and the [PlanContext] (review 5, §8.2: a plain
/// value, no process globals to set there) go along. Anything that cannot
/// go to another isolate, or fails there, plans here as before.
Future<List<DayInputs>> planDaysInBackground(Settings s,
    Map<DateTime, List<WeatherStep>> byDay, DateTime today,
    {@visibleForTesting bool? force}) async {
  final system = s.toPvSystem();
  final ctx = s.planContext();
  final zone = placeLocation;
  final now = clock.now();
  // The kept advice goes along: the other core has its own copy of
  // [keptPlanAnchors] (empty).
  final keep = keptPlanAnchors;
  // The hourly prices go along too.
  final prices = knownHourPrices;
  // Ronde 8 (AF19): the live battery reading goes along too.
  final live = liveHomeBatteryReading();
  try {
    return await runOffMain(() {
      usePlaceLocation(zone);
      // On this core (a test) the hook is put back afterwards.
      final before = liveHomeBatteryReading;
      liveHomeBatteryReading = () => live;
      knownHourPrices = prices;
      try {
        return withClock(
            Clock.fixed(now),
            () => planDays(s, byDay, today,
                system: system, context: ctx, keep: keep));
      } finally {
        liveHomeBatteryReading = before;
      }
    }, force: force);
  } catch (_) {
    return planDays(s, byDay, today, system: system, context: ctx, keep: keep);
  }
}

/// The coming days for "Beste wasdag" (core/week_ahead.dart) from days
/// planned with [planDays], today first.
///
/// r5-a (review 5, §2.9): a day of the away period ([Settings.awayOn])
/// keeps its sun bar but is never a day to use: no "beste", no "bewaar de
/// was voor …", and the week proposal skips it ([DayOutlook.usable]).
WeekOutlook weekOutlookOf(Settings s, List<DayInputs> days,
        {PlanContext? context}) =>
    _weekOutlookOf(s, days, context ?? s.planContext());

WeekOutlook _weekOutlookOf(
        Settings s, List<DayInputs> days, PlanContext ctx) =>
    WeekOutlook(
      days: [
        for (final (i, d) in days.indexed)
          _awayAware(
              s,
              dayOutlook(
                day: d.day,
                index: i,
                steps: d.steps,
                acKw: d.acKw,
                plan: d.plan,
                hasForecast: d.hasForecast,
                // u2plan (D56): the quiet hours, as the day plan has them.
                quiet: s.offGrid == null ? s.noRunHours : null,
                // On the grid with panels: a day to wait for must give a
                // wash clearly more own sun ([kWaitMinKwh]). Off-grid the
                // battery decides. r5-a (review 5, §2.6): with the day's
                // entry of the week schedule.
                washKwh: s.hasPanels && s.offGrid == null
                    ? bestWashKwh(d.steps, d.acKw,
                        // R3-I (§8.6): with the heat pump as this
                        // day's plan counts it (by its temperature).
                        baseKw: baseLoadKw(
                            someoneHome: s.homeOn(d.day),
                            heatingKw: d.plan.heatingKw),
                        cap: ctx.sunShares[Appliance.washer.id] ?? 1,
                        runKwh: ctx.runKwhOverrides[Appliance.washer.id],
                        quiet: s.noRunHours,
                        // u2plan (D58): with a home battery, its own
                        // reckoning of what the wash saves.
                        batterySaved: _washerGain(s, d.plan),
                        fullAtUtc: d.plan.battery?.fullAtUtc)
                    : null,
              ),
              d.plan),
      ],
      floorKwh: usefulBlockKwh(s.toPvSystem().ratedAcKw),
    );

/// u2plan (D58): what a wash from a start saves by the home battery's
/// reckoning ([BatteryGain.savedKwh]); null without a battery, or when the
/// day's reckoning does not know the washing machine (then the own sun).
double Function(DateTime)? _washerGain(Settings s, DayPlan plan) {
  final bg = plan.battery?.gain;
  if (bg == null || !s.applianceIds.contains(Appliance.washer.id)) {
    return null;
  }
  return (t) => bg.savedKwh(Appliance.washer.id, t);
}

/// [d] as a day nobody uses when it lies in the away period: without its
/// moment, so it is never [DayOutlook.usable].
///
/// A day nobody is home to start what has no timer is marked as such
/// ([DayOutlook.noStarter]).
DayOutlook _awayAware(Settings s, DayOutlook d, DayPlan plan) => !s
        .awayOn(d.day)
    ? (nobodyToStart(s, plan, d.day, untilUtc: d.toUtc)
        ? d.withoutStarter()
        : d)
    : DayOutlook(
        day: d.day,
        index: d.index,
        hasForecast: d.hasForecast,
        verdict: d.verdict,
        skyVerdict: d.skyVerdict,
        blockKwh: d.blockKwh,
        washKwh: d.washKwh,
        maxTempC: d.maxTempC,
        away: true,
        windowed: d.windowed,
        estimated: d.estimated,
      );

/// The coming days for "Beste wasdag", planned exactly like the
/// notifications.
WeekOutlook buildWeekOutlook(Settings settings,
        Map<DateTime, List<WeatherStep>> byDay, DateTime today) =>
    weekOutlookOf(settings, planDays(settings, byDay, today));

/// A-12 (kExportLimitPlan, read in the planner): the inverter's feed-in
/// limit in kW, as the user set it or accepted it (Germany's 60 %,
/// [Settings.answerDeNewSystem]); not off-grid (nothing is fed in there).
double? planExportLimitKw(Settings s) =>
    s.offGrid == null && s.exportLimitW != null ? s.exportLimitW! / 1000 : null;
