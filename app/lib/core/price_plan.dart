import '../data/settings.dart';
import 'day_plan.dart';
import 'place_clock.dart';
import 'price_advice.dart';
import 'tariff.dart';

/// One day's plan on the price as Today shows it (today/tariff_day.dart),
/// for the channels outside the app: the widget, the morning message and
/// the buttons that mark a run started. One rule, so they never disagree
/// with the card.
class PricePlan {
  /// When each appliance is cheapest, in time order.
  final List<CheapRun> runs;

  /// The cheap stretch the first run starts in ("Goedkoop: 13:00–15:00"):
  /// the cheap hours around it, merged; on fixed hours also the stretch a
  /// run that begins before it runs into ([cheapMomentOf]). Null when no
  /// run is in one (then it is only the least dear moment left).
  final Span? cheapWindow;

  /// The time does not matter: one price all day, a whole cheap day, or
  /// fixed hours not known without panels ("Weet ik niet": no message
  /// about the price, [priceTimeMatters]). No runs then.
  final bool flat;

  const PricePlan({this.runs = const [], this.cheapWindow, this.flat = false});

  /// The runs' appliances in order.
  List<String> get applianceIds => [for (final r in runs) ...r.applianceIds];
}

/// Whether the price can say anything about the time at all for [s]: hourly
/// prices (a day-ahead zone) or fixed hours with more than one price. False for one
/// price all day and for "Weet ik niet" without a known grid tariff: then
/// the app sends no message about the price either.
bool priceTimeMatters(Settings s, {required bool hourly}) {
  if (s.offGrid != null) return false;
  if (hourly) return true;
  final t = s.tariffSchedule;
  if (t == null) return false;
  final now = placeNow();
  // Two bands in the coming week (a weekend may be cheap all day, the
  // weekdays are not). update 4 (a50 #20): over the whole week, not per
  // day: own hours with only a cheap weekend have one band each day,
  // and on Friday the plan waits for Saturday.
  final bands = <double>{};
  for (var i = 0; i < 7; i++) {
    final day = DateTime(now.year, now.month, now.day + i);
    bands.addAll([for (final h in tariffQuarters(t, day)) h.mean]);
    if (bands.length > 1) return true;
  }
  return false;
}

/// The plan on the price for [day] (a local date), as Today's card makes
/// it: from the hourly prices ([hours], [nextHours]; "Elk uur een andere
/// prijs") when there are any, else from the contract's fixed hours.
/// [nowUtc]: from when (today: now; another day: its morning, 07:00, and
/// then without the timers' reach, as the card). [sunPlan]: with panels
/// the sun goes first (only what does not fit in the sun, or a grey day);
/// null without panels. Null when the price says nothing (off-grid, no
/// hours known). [lastNight]: the runs of last evening and night
/// ([ShiftLog.lastNightFor]), as [priceAdvice] takes them.
PricePlan? pricePlan(
  Settings s,
  DateTime day, {
  required DateTime nowUtc,
  required bool isToday,
  DayPlan? sunPlan,
  List<PriceHour> hours = const [],
  List<PriceHour> nextHours = const [],
  Map<String, DateTime?> started = const {},
  Map<String, DateTime> lastNight = const {},
}) {
  if (s.offGrid != null) return null;
  final appliances = s.toAppliances();
  final hourly = s.dynamicContract && hours.isNotEmpty;
  // 10 December 2026 ([Settings.sunCostsFeedIn]): a net feed-in above the
  // price: the cheapest moments outside the sun.
  final sunCost = s.sunCostsFeedIn ? sunUpAt(s.lat, s.lon) : null;
  // Hourly prices, but none for this day yet (tomorrow's come in the
  // afternoon; offline): the price says nothing, not "the time does not
  // matter" (flow review, internal notes).
  if (s.dynamicContract && !hourly) return null;
  final List<CheapRun> runs;
  final bool Function(DateTime utc) cheapAt;
  if (hourly) {
    // R12 #4: every hour "normal" (the day differs less than
    // kFlatDaySpread, also a day all below zero): the time does not
    // matter, as with one price all day. u1price (C15, S2): the one rule
    // ([priceDayFlat]), with tomorrow's hours the plan looks at: a cheap
    // night after a flat day is still planned.
    // update 4 (a50 #19): on costs, from now on (as [priceAdvice]).
    if (priceDayFlat(hours,
        nextHours: nextHours,
        day: day,
        nextDaytime: s.planIntoNextDay(day),
        fromUtc: isToday ? nowUtc : hours.first.startUtc)) {
      return const PricePlan(flat: true);
    }
    runs = priceAdvice(
      hours: hours,
      nextHours: nextHours,
      // u1plan (C18): not into a next day of the away period.
      nextDaytime: s.planIntoNextDay(day),
      plan: sunPlan ?? _greyDay,
      appliances: appliances,
      day: day,
      nowUtc: nowUtc,
      isToday: isToday,
      someoneHome: s.homeOn(day),
      homecomingHour: s.homecomingOn(day),
      // fixer 36 (r91): someone home tomorrow, as planTariffDay (D53):
      // tomorrow's daytime is then also open to appliances started by
      // hand and the dryer.
      nextDayHome: s.homeOn(DateTime(day.year, day.month, day.day + 1)),
      oneAtATime: s.oneMachineAtATime,
      started: isToday ? started : const {},
      lastNight: isToday ? lastNight : const {},
      quiet: s.noRunHours,
      // R12 #1: as the card; the timer's reach is no hard limit.
      timers: false,
      sunCost: sunCost,
    ).cheapest;
    final all = [...hours, ...nextHours];
    // Each file is ranked within its own day: a next day's "cheap" hour
    // only stretches the window when it costs no more than the dearest
    // cheap hour of this day (not a dear night after a cheap evening).
    final todayCheap = [
      for (final h in hours)
        if (h.rank == PriceRank.cheap) h.cost
    ];
    final cheapTop = todayCheap.isEmpty
        ? null
        : todayCheap.reduce((a, b) => a > b ? a : b);
    final nextSet = nextHours.toSet();
    cheapAt = (t) {
      for (final h in all) {
        if (!t.isBefore(h.startUtc) && t.isBefore(h.endUtc)) {
          if (h.rank != PriceRank.cheap) return false;
          return cheapTop == null ||
              !nextSet.contains(h) ||
              h.cost <= cheapTop + 1e-9;
        }
      }
      return false;
    };
  } else {
    final schedule = s.tariffSchedule;
    if (schedule == null) return sunPlan == null ? const PricePlan(flat: true) : null;
    final from = isToday
        ? nowUtc
        : placeDateUtc(day.year, day.month, day.day, kAwakeFromHour);
    final t = planTariffDay(schedule, day,
        nowUtc: from,
        appliances: appliances,
        someoneHome: s.homeOn(day),
        homecomingHour: s.homecomingOn(day),
        sunPlan: sunPlan,
        started: isToday ? started : const {},
        lastNight: isToday ? lastNight : const {},
        // As the card: the cheap night may lie beyond the timer's reach
        // now; the run then says from when the timer can be set.
        timers: false,
        quiet: s.noRunHours,
        // u2price (D53): tomorrow's daytime when it is cheap all day.
        oneAtATime: s.oneMachineAtATime,
        nextDayOk: s.planIntoNextDay(day),
        tomorrowHome:
            s.homeOn(DateTime(day.year, day.month, day.day + 1)),
        sunCost: sunCost);
    if (t.flat) return const PricePlan(flat: true);
    // R8 #4: the rest of today has one price: the time does not matter.
    if (t.restFlat) return const PricePlan(flat: true);
    runs = t.runs;
    // Update 1 (u1msg): fields only ([placeFields], as tariffQuarters).
    // a25fix3 (tariff-1): the stretch of the first run's own band, as
    // Today's head ([cheapIn]) reads a day cheap at two prices. With
    // [Band.cheap] an Ontario ULO weekend (off-peak and ultra-low, every
    // quarter cheap) named "00:00–07:00" at 07:30: a stretch already over
    // that held none of the runs.
    final firstStart = runs.isEmpty
        ? null
        : runs
            .map((r) => r.startUtc)
            .reduce((a, b) => a.isBefore(b) ? a : b);
    final band = firstStart == null
        ? null
        : schedule.bandAt(placeFields(cheapMomentOf(
            [...runs]..sort((a, b) => a.startUtc.compareTo(b.startUtc)),
            (u) => schedule.bandAt(placeFields(u)).cheap)));
    cheapAt = (u) {
      final b = schedule.bandAt(placeFields(u));
      return b.cheap && b == band;
    };
  }
  if (runs.isEmpty) return const PricePlan();
  final sorted = [...runs]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  final cuts = s.outageWindows;
  return PricePlan(
      runs: sorted,
      cheapWindow: _cheapStretch(
          hours.isEmpty
              ? cheapMomentOf(sorted, cheapAt)
              : sorted.first.startUtc,
          day,
          // The stretch ends where the power is cut on a schedule.
          cuts == null
              ? cheapAt
              : (u) =>
                  cheapAt(u) &&
                  !cuts.touches(u, u.add(const Duration(minutes: 15)))));
}

/// How long a cheap stretch must be before it names a plan whose first
/// run begins before it ([cheapMomentOf]). Own choice, no source.
const kNamedCheapStretch = Duration(hours: 1);

/// The moment whose cheap stretch names the plan of [runs] (in time order,
/// fixed hours): the first run's start; or, when a short cheap stretch
/// (two or three hours at night) cannot hold every run and the first one
/// begins before it, the first cheap quarter inside a run. A stretch
/// shorter than [kNamedCheapStretch] names nothing.
DateTime cheapMomentOf(
    List<CheapRun> runs, bool Function(DateTime utc) cheapAt) {
  final start = runs.first.startUtc;
  if (cheapAt(start)) return start;
  const step = Duration(minutes: 15);
  for (final r in runs) {
    for (var u = floorQuarterUtc(r.startUtc);
        u.isBefore(r.endUtc);
        u = u.add(step)) {
      if (!cheapAt(u)) continue;
      var end = u;
      while (cheapAt(end) && end.difference(u) < kNamedCheapStretch) {
        end = end.add(step);
      }
      if (end.difference(u) >= kNamedCheapStretch) return u;
      break;
    }
  }
  return start;
}

/// Whether the cheap stretch [span] that names the plan is tonight's
/// ("Vannacht goedkoop"): the [first] run goes after midnight, or the
/// stretch begins from [kAwakeUntilHour] or after the coming midnight.
bool cheapSpanAtNight(CheapRun first, Span span) {
  if (first.overnight) return true;
  final from = placeFields(span.fromUtc);
  final start = placeFields(first.startUtc);
  return from.hour >= kAwakeUntilHour ||
      (from.hour < kAwakeFromHour &&
          DateTime(from.year, from.month, from.day)
              .isAfter(DateTime(start.year, start.month, start.day)));
}

/// The quarter of an hour [t] lies in, from its start.
DateTime floorQuarterUtc(DateTime t) {
  final q = const Duration(minutes: 15).inMilliseconds;
  final ms = t.millisecondsSinceEpoch;
  return DateTime.fromMillisecondsSinceEpoch(ms - ms % q, isUtc: true);
}

const _greyDay = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

/// The cheap quarters around [startUtc], merged: back to the day's
/// midnight at most, forward a day at most. Null when [startUtc] itself is
/// not cheap.
Span? _cheapStretch(
    DateTime startUtc, DateTime day, bool Function(DateTime utc) cheapAt) {
  if (!cheapAt(startUtc)) return null;
  const q = Duration(minutes: 15);
  final dayStart = placeDateUtc(day.year, day.month, day.day);
  var from = startUtc;
  while (true) {
    final before = from.subtract(q);
    if (before.isBefore(dayStart) || !cheapAt(before)) break;
    from = before;
  }
  final limit = startUtc.add(const Duration(days: 1));
  var to = startUtc;
  while (to.isBefore(limit) && cheapAt(to)) {
    to = to.add(q);
  }
  // Cheap for a whole day or more (a night before the weekend or a
  // holiday): "23:00–23:00" reads as nothing (simulation of 6 November
  // 2026, every Friday on the Dutch night tariff). Then up to the next
  // morning ([kOvernightUntilHour]): true, and read as the night it is.
  if (!to.isBefore(limit)) {
    final w = placeTime(startUtc);
    var morning = placeDateUtc(w.year, w.month, w.day, kOvernightUntilHour);
    if (!morning.isAfter(startUtc)) {
      morning = placeDateUtc(w.year, w.month, w.day + 1, kOvernightUntilHour);
    }
    to = morning;
  }
  return (fromUtc: from, toUtc: to);
}

/// [p] as a day plan, for what is built from one ([runViews], the morning
/// message's lines and buttons, the widget's rows): the runs at their
/// cheap starts, the window from the cheap stretch (or the first start) to
/// the last run's end. Its verdict means nothing here.
DayPlan pricePlanAsDay(PricePlan p, Settings s) {
  final byId = {for (final a in s.toAppliances()) a.id: a};
  final runs = <PlannedRun>[
    for (final r in p.runs)
      for (final id in r.applianceIds)
        if (byId[id] case final Appliance a)
          r.runOf(a),
  ];
  var end = p.cheapWindow?.toUtc;
  for (final r in runs) {
    if (end == null || r.endUtc.isAfter(end)) end = r.endUtc;
  }
  return DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc:
        p.cheapWindow?.fromUtc ?? (runs.isEmpty ? null : runs.first.startUtc),
    windowEndUtc: end,
    maxSurplusKw: 0,
    runs: runs,
    onPrice: true,
    // A run set later than planned never slides into the hours without
    // power.
    quiet: switch (s.outageWindows) {
      final cuts? => QuietHours.outages(cuts),
      null => null,
    },
  );
}
