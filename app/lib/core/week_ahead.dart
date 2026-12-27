import 'dart:math';

import 'day_plan.dart';
import 'price_advice.dart' show QuietHours;
import 'pv_system.dart';
import 'sun_gain.dart';

/// "Beste wasdag": a look at the coming days, so a grey day can say WHICH day
/// to save the laundry for, and a winter week (when every day is grey in
/// absolute terms, especially on east-west roofs) still gets an answer.
/// Days are compared with each other on the energy of their best two hours.

/// Days after today the outlook covers. Beyond that the DWD forecast
/// flattens out and says little.
const kOutlookDays = 5;

/// A wash or dishwasher run needs about two good hours.
const kBlock = Duration(hours: 2);

// Own assumptions, checked against DWD data for Dec 2025 – Jan 2026:
/// A later day must be clearly better than the reference day to wait for it.
const kBeatFactor = 1.3;

/// Near-ties go to the earliest day: sooner is more certain.
const kTieFactor = 0.85;

/// The weekly message only names a day that stands out from the week.
const kStandOutFactor = 1.25;

/// The smallest best-two-hours energy worth naming a day for, in kWh:
/// 1.0 kWh for a normal roof, less for a balcony system.
double usefulBlockKwh(double capacityKw) =>
    kBlock.inMinutes / 60 * min(0.5, 0.3 * capacityKw);

/// The strongest stretch of [length] in a day, by energy. Ties go to the
/// earliest stretch. Null when there is no sun at all. u2plan (D56): never
/// a stretch that touches the [quiet] hours ("Niet plannen als je
/// slaapt"), as the day plan itself does not use them.
({DateTime startUtc, DateTime endUtc, double kwh})? bestBlock(
  List<WeatherStep> steps,
  List<double> acKw, {
  Duration length = kBlock,
  QuietHours? quiet,
}) {
  if (steps.isEmpty) return null;
  final stepLen = steps.first.duration;
  final hours = stepLen.inMinutes / 60;
  final n = min(steps.length, (length.inMinutes / stepLen.inMinutes).ceil());
  var bestI = -1;
  var best = 0.0;
  for (var i = 0; i + n <= steps.length; i++) {
    if (quiet != null &&
        quiet.touches(steps[i].startUtc,
            steps[i + n - 1].startUtc.add(stepLen))) {
      continue;
    }
    // Review-035/036: a stretch is only hours that follow each other, each
    // as long as the first; never one across a gap in the forecast.
    var whole = true;
    for (var k = i; k < i + n && whole; k++) {
      whole = steps[k].duration == stepLen &&
          (k == i + n - 1 ||
              steps[k].startUtc.add(stepLen) == steps[k + 1].startUtc);
    }
    if (!whole) continue;
    var sum = 0.0;
    for (var k = i; k < i + n; k++) {
      sum += acKw[k] * hours;
    }
    if (sum > best + 1e-9) {
      best = sum;
      bestI = i;
    }
  }
  if (bestI < 0) return null;
  return (
    startUtc: steps[bestI].startUtc,
    endUtc: steps[bestI + n - 1].startUtc.add(stepLen),
    kwh: best,
  );
}

/// The highest real air temperature of [steps], °C; null when the source
/// gave none ([WeatherStep.tempKnown]).
double? maxTempOf(List<WeatherStep> steps) {
  double? most;
  for (final s in steps) {
    if (!s.tempKnown) continue;
    if (most == null || s.temperatureC > most) most = s.temperatureC;
  }
  return most;
}

/// One day in the outlook.
class DayOutlook {
  /// Local midnight.
  final DateTime day;

  /// 0 = today, 1 = tomorrow, ...
  final int index;

  /// False when the forecast does not cover this day's daylight.
  final bool hasForecast;
  final DayVerdict verdict;

  /// [DayPlan.skyVerdict]: the day's own word where the sky and the
  /// panels disagree; else null.
  final DayVerdict? skyVerdict;

  /// The word and picture the day is shown with ([DayPlan.sky]); what is
  /// compared or advised stays on [verdict].
  DayVerdict get sky => skyVerdict ?? verdict;

  /// Energy of the best two hours. Only for comparing days, never shown.
  final double blockKwh;

  /// The plan's window on a good day, else the best two hours.
  final DateTime? fromUtc;
  final DateTime? toUtc;

  /// The most own sun one wash (the washing machine) can get this day,
  /// kWh ([bestWashKwh]); null when not known (then days are compared on
  /// [blockKwh] alone).
  final double? washKwh;

  /// The day's highest air temperature, °C, from the forecast steps;
  /// null without steps. Shown without panels only (the weather of the
  /// coming days), never used to plan.
  final double? maxTempC;

  const DayOutlook({
    required this.day,
    required this.index,
    required this.hasForecast,
    required this.verdict,
    this.skyVerdict,
    required this.blockKwh,
    this.fromUtc,
    this.toUtc,
    this.washKwh,
    this.maxTempC,
    this.away = false,
    this.noStarter = false,
    this.windowed = true,
    this.estimated = false,
    this.madeDaysAgo = 0,
  });

  /// Ronde 5, groep V (V3): how many days before today the forecast was
  /// made (fetched, or the model run of an old pack): 0 for a forecast
  /// of today. Offline on the cache of two days ago, "tomorrow" is three
  /// days ahead of that forecast: as unsure as any day after tomorrow.
  final int madeDaysAgo;

  /// This day with [days] as [madeDaysAgo].
  DayOutlook madeAgo(int days) => DayOutlook(
        day: day,
        index: index,
        hasForecast: hasForecast,
        verdict: verdict,
        skyVerdict: skyVerdict,
        blockKwh: blockKwh,
        fromUtc: fromUtc,
        toUtc: toUtc,
        washKwh: washKwh,
        maxTempC: maxTempC,
        away: away,
        noStarter: noStarter,
        windowed: windowed,
        estimated: estimated,
        madeDaysAgo: days,
      );

  /// This day as one nobody can use ([noStarter]).
  DayOutlook withoutStarter() => DayOutlook(
        day: day,
        index: index,
        hasForecast: hasForecast,
        verdict: verdict,
        skyVerdict: skyVerdict,
        blockKwh: blockKwh,
        fromUtc: fromUtc,
        toUtc: toUtc,
        washKwh: washKwh,
        maxTempC: maxTempC,
        away: away,
        noStarter: true,
        windowed: windowed,
        estimated: estimated,
        madeDaysAgo: madeDaysAgo,
      );

  /// Fixer 6 (R14): most of this day's sunlight was estimated from the
  /// clouds (the weather source forecasts no radiation here), by energy as
  /// data/brightsky.dart mostlyEstimated; the day's card says "(geschat)".
  final bool estimated;

  /// Update 2 (u2money, D20): whether the day's own plan has a window
  /// ([DayPlan.windowStartUtc]). A heat-pump day without one keeps its
  /// weather label ("zonnig") while its plan says the heat pump takes the
  /// sun: such a day never wins on its label alone ([bestWashDay]).
  final bool windowed;

  /// a25fix1 (week-1/2): the label this day ranks with when the days are
  /// compared for use: [verdict], or "weinig zon" for a day without a
  /// window ([windowed] false: the heat pump takes the sun). The shown
  /// label stays [verdict] (D20, r5-a). One rule for [bestWashDay],
  /// [WeekOutlook.lowSunAdvice], [WeekOutlook.grabDay], the strip's
  /// "meeste zon" and the week proposal.
  DayVerdict get useVerdict => windowed ? verdict : DayVerdict.weinigZon;

  /// Update 2 (u2msg, D57): a day of the away period (core/day_inputs.dart
  /// _awayAware): nobody runs anything, so it never competes for a
  /// message nor counts as a better day ahead.
  final bool away;

  /// Nobody is home while the sun shines and what would wait for this day
  /// has no timer: its sun shows, but it is no day to wait for, nor one
  /// whose hours to name (core/when_away.dart nobodyToStart).
  final bool noStarter;

  /// From the day after tomorrow on, a forecast is a rough guess;
  /// counted from the day the forecast was made ([madeDaysAgo], V3).
  bool get uncertain => index + madeDaysAgo >= 2;

  bool get usable => hasForecast && fromUtc != null;
}

/// One day of the week strip from its plan. A day with a window
/// ([DayPlan.windowStartUtc]) shows that window. A day without one shows
/// its "best chance": the block of the day with the most sun
/// ([bestBlock]); not when the roof gives too little for the appliances
/// at all ([DayPlan.tooLittleSun]): then a day without a window has no
/// moment and is no day to wait for ([DayOutlook.usable] is false,
/// [DayOutlook.blockKwh] 0).
DayOutlook dayOutlook({
  required DateTime day,
  required int index,
  required List<WeatherStep> steps,
  required List<double> acKw,
  required DayPlan plan,
  required bool hasForecast,
  double? washKwh,
  QuietHours? quiet,
}) {
  // Too little sun for the appliances (a balcony set on a mixed day): no
  // "best chance" and no day to wait for ([DayPlan.tooLittleSun]).
  final block =
      plan.tooLittleSun ? null : bestBlock(steps, acKw, quiet: quiet);
  // A window with (nearly) no power in it is no moment to wait for.
  final windowed = plan.windowStartUtc != null && plan.windowCuts.isEmpty;
  return DayOutlook(
    day: day,
    index: index,
    hasForecast: hasForecast,
    verdict: plan.verdict,
    skyVerdict: plan.skyVerdict,
    blockKwh: block?.kwh ?? 0,
    fromUtc: windowed ? plan.windowStartUtc : block?.startUtc,
    toUtc: windowed ? plan.windowEndUtc : block?.endUtc,
    washKwh: washKwh,
    maxTempC: maxTempOf(steps),
    windowed: windowed,
    estimated: _mostlyEstimated(steps),
  );
}

/// Fixer 6 (R14): as data/brightsky.dart mostlyEstimated (core does not
/// import data): most of the sunlight in [steps], by energy, estimated.
bool _mostlyEstimated(List<WeatherStep> steps) {
  var all = 0.0, estimated = 0.0;
  for (final s in steps) {
    all += s.ghi;
    if (s.estimated) estimated += s.ghi;
  }
  return all > 0 && estimated > all / 2;
}

/// How much more own sun a later day must give one wash (the washing
/// machine) before the app says "bewaar de was voor …": 0.2 kWh, the
/// owner's choice of 7 November 2026. At €0.22–0.30 per kWh that is
/// €0.04–0.06 per wash; a smaller gain is not worth waiting for. Only from
/// a grey day: the "bewaar de was" line, and the weekly message when Monday
/// is grey ([bestWashDay]). In the simulation of 6 November 2026
/// a balcony set (800 W, Hamburg) said "bewaar de was" on 17 of 30
/// October days; with 0.2 kWh, 9 of them drop out.
const kWaitMinKwh = 0.2;

/// Kernflow B6 (§3.4): "Wacht tot [dag]" only when that day is at most
/// this many days after the grey day. The simulation of 14 November 2026
/// (kernflow §8, B6) found a wash on a grey day gets 0–0.07 kWh of sun in
/// January and October against 0.33–0.49 kWh on a sunny day: waiting pays
/// when the better day is near and sure.
const kWaitMaxDays = 2;

/// Ronde 6, groep AC (V14): whether [d] is a day the advice may wait for
/// from day [ref]: after it and at most [kWaitMaxDays] after it, counted
/// from the day the forecast was made ([DayOutlook.madeDaysAgo]): offline
/// on a forecast of two days ago, the day after tomorrow is four days
/// ahead of that forecast, too unsure to hold the laundry for. With a
/// forecast of today the same days as before.
bool withinWait(DayOutlook d, int ref) =>
    d.index > ref && d.index + d.madeDaysAgo <= ref + kWaitMaxDays;

/// The most own sun one run of the washing machine can get on a day, kWh:
/// its best half-hour start, the run in its measured shape (REFIT) on the
/// sun left after the house's base load ([SunPower]), at most [cap] of it
/// (what the panels can give, [PlanContext.sunShares]); [runKwh]: the
/// user's own kWh per wash, if any ([PlanContext.runKwhOverrides]). What
/// waiting for that day gives over today is the difference of the two
/// days' values: the own sun the wash really gets.
///
/// u2plan (D56): never a start whose run touches the [quiet] hours.
/// u2plan (D58): with a home battery ([batterySaved], the day's
/// [BatteryGain.savedKwh] for the washer) what the wash saves by the
/// battery's own reckoning, at the best start or once the battery is full
/// ([fullAtUtc]): a battery that does not fill takes the sun anyway, so
/// waiting for a sunnier day gains a wash almost nothing.
double bestWashKwh(List<WeatherStep> steps, List<double> acKw,
    {required double baseKw,
    double cap = 1,
    double? runKwh,
    QuietHours? quiet,
    double Function(DateTime startUtc)? batterySaved,
    DateTime? fullAtUtc}) {
  if (steps.isEmpty) return 0;
  final sun = SunPower(steps, acKw, baseKw);
  const washer = Appliance.washer;
  var best = 0.0;
  DateTime? bestAt;
  final end = steps.last.startUtc.add(steps.last.duration);
  for (var t = steps.first.startUtc;
      t.isBefore(end);
      t = t.add(const Duration(minutes: 30))) {
    if (quiet != null && quiet.touchesRun(t, t.add(washer.programDuration))) {
      continue;
    }
    final share = sunShareAt(washer, t, sun, refit: true);
    if (share > best + 1e-9) {
      best = share;
      bestAt = t;
    }
  }
  if (batterySaved != null) {
    var saved = bestAt == null ? 0.0 : batterySaved(bestAt);
    final full = fullAtUtc;
    if (full != null &&
        full.isBefore(end) &&
        !(quiet?.touchesRun(full, full.add(washer.programDuration)) ?? false)) {
      saved = max(saved, batterySaved(full));
    }
    return saved;
  }
  return min(best, cap) * (runKwh ?? planRunKwh(washer));
}

/// u2plan (grey-day low): waiting from [ref] for [d] is not worth it: from
/// a grey day the wash gets less than [kWaitMinKwh] more own sun there.
/// One rule for [bestWashDay] and Today's "Wacht tot" fallback.
///
/// Update 2 (u2money, D20): also from a day without a window under
/// another label (a heat pump took the sun): that is a grey day too.
bool waitGainTooSmall(DayOutlook ref, DayOutlook d) {
  final dw = d.washKwh, rw = ref.washKwh;
  return (ref.verdict == DayVerdict.weinigZon || !ref.windowed) &&
      dw != null &&
      rw != null &&
      dw - rw < kWaitMinKwh;
}

/// The day to name among [candidates], or null when none is worth it.
/// The day label comes first, so the outlook never contradicts the plan: a
/// later day with a better verdict than [ref] always qualifies; a day with
/// the same verdict must reach [floorKwh] and beat [ref] clearly. Of the
/// qualifying days with the best verdict, the earliest one close to the
/// best wins (sooner is surer).
DayOutlook? bestWashDay(
  Iterable<DayOutlook> candidates, {
  required double floorKwh,
  DayOutlook? ref,
  bool requireStandOut = false,
  Iterable<DayOutlook>? standOutAmong,
}) {
  final usable = [for (final d in candidates) if (d.usable) d];
  // [requireStandOut]: the best must stand out from these days (default:
  // the candidates themselves).
  final pool = standOutAmong == null
      ? usable
      : [for (final d in standOutAmong) if (d.usable) d];
  final r = ref != null && ref.hasForecast ? ref : null;
  bool qualifies(DayOutlook d) {
    if (r == null) return d.blockKwh >= floorKwh;
    // From a grey day ("bewaar de was voor …"), waiting must save the
    // wash clearly more ([kWaitMinKwh]).
    if (waitGainTooSmall(r, d)) return false;
    // a25fix1 (week-2): [ref] without a window (the heat pump takes the
    // sun) ranks as a grey day ([DayOutlook.useVerdict]).
    final rv = r.useVerdict.index;
    if (d.verdict.index < rv) {
      // Update 2 (u2money, D20): a better label wins alone only when the
      // day has a window; one without (the heat pump takes the sun) only
      // with a measured wash gain of at least [kWaitMinKwh].
      if (d.windowed) return true;
      final dw = d.washKwh, rw = r.washKwh;
      return dw != null && rw != null && dw - rw >= kWaitMinKwh;
    }
    return d.useVerdict.index == rv &&
        d.blockKwh >= floorKwh &&
        d.blockKwh >= kBeatFactor * r.blockKwh;
  }

  var eligible = [for (final d in usable) if (qualifies(d)) d];
  if (eligible.isEmpty) return null;
  // a25fix1 (week-1): ranked by [DayOutlook.useVerdict]: a day without a
  // window never wins on its label alone, also without a [ref].
  final bestVerdict =
      eligible.map((d) => d.useVerdict.index).reduce((a, b) => a < b ? a : b);
  eligible = [
    for (final d in eligible) if (d.useVerdict.index == bestVerdict) d
  ];
  final best = eligible.map((d) => d.blockKwh).reduce(max);
  if (requireStandOut) {
    if (pool.length < 3) return null;
    final sorted = [for (final d in pool) d.blockKwh]..sort();
    final mid = sorted.length ~/ 2;
    final median = sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
    if (best < kStandOutFactor * median) return null;
  }
  eligible.sort((a, b) => a.index.compareTo(b.index));
  return eligible.firstWhere((d) => d.blockKwh >= kTieFactor * best);
}

/// What to say on a day with little sun.
enum LowSun {
  /// A later day is clearly better: "save the laundry for Thursday".
  waitFor,

  /// No better day ahead: "if it can't wait, today around 11–13".
  bestChance,

  /// Nothing useful to add.
  generic,
}

class WeekOutlook {
  /// Today first, then the coming [kOutlookDays] days.
  final List<DayOutlook> days;
  final double floorKwh;

  const WeekOutlook({required this.days, required this.floorKwh});

  /// Ronde 5, groep V (V3): these days for a forecast made on [madeDay]
  /// (the town's calendar) while [today] is the first day:
  /// each day knows how old its forecast is ([DayOutlook.madeDaysAgo]).
  /// The same outlook when the forecast is of today (or of a later day:
  /// a wrong clock is no reason to call a day unsure).
  WeekOutlook madeOn(DateTime madeDay, DateTime today) {
    final ago = DateTime.utc(today.year, today.month, today.day)
        .difference(DateTime.utc(madeDay.year, madeDay.month, madeDay.day))
        .inDays;
    if (ago <= 0) return this;
    return WeekOutlook(
        days: [for (final d in days) d.madeAgo(ago)], floorKwh: floorKwh);
  }

  /// The day worth waiting for after day [ref]. This one choice drives the
  /// screen, the strip, the widget and the weekly message, so they always
  /// name the same day.
  ///
  /// Kernflow B6 (§3.4): only a day within [kWaitMaxDays] after [ref]: a
  /// forecast further ahead is too unsure to hold the laundry for.
  DayOutlook? bestAfter(int ref) {
    if (ref >= days.length) return null;
    return bestWashDay(
      days.where((d) => !d.noStarter && withinWait(d, ref)),
      floorKwh: floorKwh,
      ref: days[ref],
    );
  }

  /// What to say on a grey day [ref] (index in [days]; 0 is today), in
  /// this order:
  /// - [LowSun.waitFor]: a day worth waiting for comes soon ([bestAfter]);
  /// - [LowSun.bestChance]: no better day is in sight, so this day's own
  ///   best block is the moment. Only when that block is still ahead of
  ///   [nowUtc], gives at least [floorKwh], and at least two later days
  ///   have a forecast (else "no better day comes" would be a guess);
  /// - [LowSun.generic]: neither can be said.
  ({LowSun kind, DayOutlook? day}) lowSunAdvice(int ref, DateTime nowUtc) {
    final later = bestAfter(ref);
    if (later != null) return (kind: LowSun.waitFor, day: later);
    if (ref < days.length) {
      final r = days[ref];
      final ahead =
          days.where((d) => d.index > ref && d.hasForecast).length;
      // Update 2 (u2msg, D57): a day away is no better day ahead
      // ([DayOutlook.away]).
      final betterAhead = days.any((d) =>
          d.index > ref &&
          d.hasForecast &&
          !d.away &&
          !d.noStarter &&
          d.useVerdict.index < r.useVerdict.index);
      // Only "no better day comes" when we can actually see days ahead,
      // and none of them has a better label.
      // Fixer 4 (review r10): a better day skipped only because the
      // user is away: "no sunnier day comes" would be untrue next to
      // its sunny tile. Then the plain advice.
      final betterAway = days.any((d) =>
          d.index > ref &&
          d.hasForecast &&
          (d.away || d.noStarter) &&
          d.useVerdict.index < r.useVerdict.index);
      if (r.usable &&
          !r.noStarter &&
          !betterAhead &&
          !betterAway &&
          r.blockKwh >= floorKwh &&
          r.toUtc!.isAfter(nowUtc) &&
          ahead >= 2) {
        return (kind: LowSun.bestChance, day: r);
      }
    }
    return (kind: LowSun.generic, day: null);
  }

  /// R5-B (user test, 4): on a grey today where the advice is to wait
  /// (or has no moment at all), the hours with the most sun that are
  /// still ahead: the least bad moment for a run that cannot wait (the
  /// dishes). Null when the advice names today's window already
  /// ([LowSun.bestChance]), on another tab, off-grid (the battery's
  /// advice leads there) or when that window has passed.
  (DateTime, DateTime)? leastBadWindow(int tab, DateTime nowUtc,
      {bool offGrid = false}) {
    if (tab != 0 || offGrid || days.isEmpty) return null;
    if (lowSunAdvice(tab, nowUtc).kind == LowSun.bestChance) return null;
    final r = days[0];
    if (!r.usable || r.noStarter || r.blockKwh <= 0 || !r.toUtc!.isAfter(nowUtc)) {
      return null;
    }
    return (r.fromUtc!, r.toUtc!);
  }

  /// The best laundry day of the coming days, for the weekly message: only
  /// when it beats Monday and stands out from the rest of the week.
  ///
  /// It arrives on Sunday at 19:00, when Sunday is over, so the comparison
  /// is with Monday: whenever it names a day, that is exactly [bestAfter](1),
  /// the day the widget, the Morgen tab and Monday's strip name too.
  ///
  /// When nothing beats Monday, Monday itself is the week's best day if it
  /// reaches the floor and stands out (Sunday's screen then says "bewaar de
  /// was voor maandag" as well).
  DayOutlook? weekBest() {
    if (days.length < 2) return null;
    final coming = days.where((d) => d.index > 0 && !d.noStarter);
    // Logic cycle 2, round 1: the same days as [bestAfter](1) (at most
    // [kWaitMaxDays] after Monday), standing out from the whole week.
    // Before, all five days competed, so Sunday could name Friday while
    // Monday's screen named nothing.
    final later = bestWashDay(
        coming.where((d) => withinWait(d, 1)),
        floorKwh: floorKwh,
        ref: days[1],
        requireStandOut: true,
        standOutAmong: coming);
    if (later != null || bestAfter(1) != null) {
      // Fixer 4 (reviews r17, r13): the message says "deze week". When a
      // day after those (Thursday, Friday) is the better one, naming
      // Tuesday would be wrong: then no message.
      final week = later == null
          ? null
          : bestWashDay(coming.where((d) => d.index > 1),
              floorKwh: floorKwh,
              ref: days[1],
              requireStandOut: true,
              standOutAmong: coming);
      if (week != null &&
          week.index + week.madeDaysAgo > 1 + kWaitMaxDays) {
        return null;
      }
      return later;
    }
    final top =
        bestWashDay(coming, floorKwh: floorKwh, requireStandOut: true);
    return top?.index == 1 ? top : null;
  }

  /// "Pak vandaag": day [ref] (today or tomorrow) is good and the days
  /// after it are grey. How many grey days follow it in a row (2 or more),
  /// or null.
  ///
  /// Kept rare and true: the day itself is sunny or mixed (its label comes
  /// first, as in [bestWashDay], so it never contradicts the plan), no
  /// better day comes after it ([bestAfter]), and BOTH next days have a
  /// forecast and the label "weinig zon": the same label the strip shows
  /// ("bewolkt"), so the screen never says "less sun" over days the strip
  /// calls "wisselend" (review of 28 October 2026). A sunny day right after
  /// (grey, then sun again) says nothing: then the laundry can wait. For
  /// today, its window must still be ahead of [nowUtc]. Later than tomorrow
  /// is too uncertain.
  ///
  /// Fixer 5 (review r17): "veel minder zon" must be true in energy too,
  /// with the yardstick of the wait advice ([kWaitMinKwh]): when the wash
  /// kWh of both days is known (panels), a grey day only counts when the
  /// wash gets at least [kWaitMinKwh] less own sun there than on [ref].
  int? grabDay(int ref, {DateTime? nowUtc}) {
    if (ref < 0 || ref > 1 || ref >= days.length) return null;
    final r = days[ref];
    if (!r.usable ||
        r.noStarter ||
        r.useVerdict == DayVerdict.weinigZon) {
      return null;
    }
    if (ref == 0 && nowUtc != null && !r.toUtc!.isAfter(nowUtc)) return null;
    if (bestAfter(ref) != null) return null;
    bool grey(DayOutlook d) {
      if (!d.hasForecast || d.verdict != DayVerdict.weinigZon) return false;
      final rw = r.washKwh, dw = d.washKwh;
      return rw == null || dw == null || rw - dw >= kWaitMinKwh;
    }
    var n = 0;
    for (var i = ref + 1; i < days.length && grey(days[i]); i++) {
      n++;
    }
    return n >= 2 ? n : null;
  }

  /// The coming days that have a forecast (for the strip).
  List<DayOutlook> get coming => [
        for (final d in days)
          if (d.index > 0 && d.hasForecast) d,
      ];
}

/// c5pkg6 (concurrentie p3-B): the first day after day [from] (index in
/// [WeekOutlook.days]; 0 is today) that someone is home in the daytime
/// ([homeOn], the week schedule) AND the forecast gives sun: a day the
/// forecast covers ([DayOutlook.hasForecast]), with a sunny window of its
/// own ([DayOutlook.windowed]), not a grey day and not in the away period
/// ([DayOutlook.away]). Null when no such day is in the forecast: the app
/// never guesses beyond it. Said under the plan for what waits for
/// someone at home ("Zaterdag is er wel iemand thuis en er is zon voorspeld.").
DayOutlook? nextHomeSunDay(
    WeekOutlook week, int from, bool Function(DateTime localDay) homeOn) {
  for (final d in week.days) {
    if (d.index <= from) continue;
    if (d.hasForecast &&
        d.windowed &&
        d.verdict != DayVerdict.weinigZon &&
        !d.away &&
        homeOn(d.day)) {
      return d;
    }
  }
  return null;
}
