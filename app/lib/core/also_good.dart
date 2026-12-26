// V4 "Ook goed: starten om 13:30" (internal notes,
// proposal V4; flag kAlsoGood): one second good start time for the main
// appliance, on the same day, under the day's main advice. People cannot
// always run a machine at the best moment (Google Maps, Waze and
// Citymapper show a second route for the same reason). Only when that
// second moment is really almost as good; otherwise nothing.
//
// Pure: no Flutter, no storage, no clock of its own. It uses the planning
// core's own measures, so the line never promises more than the plan:
// the sun share of a run as the planner counts it ([sunShareAfter], with
// the plan's other runs taking their part of the sun first), and the
// price of a run as the price planner counts it (per 15 minutes,
// [PriceHour.cost] plus [PriceHour.planBias]).
library;

import 'dart:math';

import 'day_plan.dart';
import 'place_clock.dart';
import 'price_advice.dart';
import 'run_shape.dart' show kRunShapes, runPieces;
import 'sun_gain.dart';

/// A second good start, [startUtc], for [applianceId].
class AlsoGood {
  final String applianceId;
  final DateTime startUtc;
  const AlsoGood(this.applianceId, this.startUtc);

  @override
  String toString() => 'AlsoGood($applianceId, $startUtc)';
}

/// The second moment must lie at least this far from the best start, so
/// it is a real other choice ("als je vanochtend weg bent"), not the same
/// moment a little later. OWN CHOICE, not from a source.
const kAlsoGoodMinApart = Duration(hours: 2);

/// Sun: the second moment gets at most this much less of the run from
/// the sun than the best start (0.10 = 10 percentage points): "bijna
/// even goed" (proposal V4). OWN CHOICE, not from a source.
const kAlsoGoodSunMargin = 0.10;

/// Sun: and at least this share of the run comes from the sun at the
/// second moment (half of it): still a good moment on the sun, not only
/// a moment close to a weak best. OWN CHOICE, not from a source.
const kAlsoGoodMinSunShare = 0.5;

/// Hourly prices: the second moment costs on average at most this much
/// more (EUR per MWh) than the best start, and lies wholly in cheap
/// hours. The app's own "costs the same" spread ([kFlatDaySpread], own
/// choice there too): a difference below it is price noise.
const kAlsoGoodPriceMargin = kFlatDaySpread;

/// The half hours from which a second moment is looked for: from
/// [fromUtc] (rounded up to a half hour) while the run of [program]
/// still ends on the same date on the town's clock as [dayOf], and
/// starts before [kOrdinaryUntilHour] (an ordinary moment, 07:00–22:00:
/// the product decision of 6 November 2026, [SunGain]).
///
/// [endByEvening]: the run also ends by then, as the main price plan
/// asks of an appliance that needs someone home and awake (the dryer,
/// price_advice.dart; P057-1, honderd perspectieven).
Iterable<DateTime> _halfHours(
  DateTime fromUtc,
  DateTime dayOf,
  Duration program, {
  bool endByEvening = false,
}) sync* {
  final day = placeFields(dayOf);
  final dayFrom = placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
  final dayUntil = placeDateUtc(
    day.year,
    day.month,
    day.day,
    kOrdinaryUntilHour,
  );
  final start = fromUtc.isAfter(dayFrom) ? fromUtc : dayFrom;
  for (
    var t = roundToHalfHour(start, up: true);
    t.isBefore(dayUntil);
    t = t.add(const Duration(minutes: 30))
  ) {
    if (!sameDate(placeFields(t.add(program)), day)) break;
    if (endByEvening && t.add(program).isAfter(dayUntil)) break;
    yield t;
  }
}

/// Whether [t] is far enough from [best] ([kAlsoGoodMinApart]).
bool _apart(DateTime t, DateTime best) =>
    t.difference(best).abs() >= kAlsoGoodMinApart;

/// Of the candidates, the best by [score] (higher is better); a tie goes
/// to the one closest to [best] (the smaller change of plans).
DateTime? _pick(Iterable<(DateTime, double)> candidates, DateTime best) {
  DateTime? out;
  var outScore = double.negativeInfinity;
  for (final (t, score) in candidates) {
    final closer =
        out != null && t.difference(best).abs() < out.difference(best).abs();
    if (score > outScore + 1e-9 ||
        ((score - outScore).abs() <= 1e-9 && closer)) {
      out = t;
      outScore = score;
    }
  }
  return out;
}

/// The washing machine before the dryer (the dryer needs the laundry,
/// [planPriority]): a second moment for one may not cross the other's
/// planned run on [plan], nor leave the laundry wet for longer than the
/// plan itself lets it wait ([kMaxWetLaundryWait]).
bool _keepsLaundryOrder(Appliance a, DateTime t, List<PlannedRun> others) {
  for (final o in others) {
    final (wash, dry) = switch ((a.id, o.appliance.id)) {
      ('wasmachine', 'wasdroger') => (
        PlannedRun(appliance: a, startUtc: t),
        o.startUtc
      ),
      ('wasdroger', 'wasmachine') => (o, t),
      _ => (null, t),
    };
    if (wash == null) continue;
    if (wash.endUtc.isAfter(dry) ||
        dry.isAfter(washerDoneAt(wash).add(kMaxWetLaundryWait))) {
      return false;
    }
  }
  return true;
}

/// Whether [a] from [t] heats on its own: the plan never lets two heavy
/// machines heat together ([nextStartAfter]), so a second moment it names
/// does not either.
bool _heatsAlone(Appliance a, DateTime t, List<PlannedRun> others) {
  if (a.peakKw < kSmallLoadKw) return true;
  final end = nextStartAfter(PlannedRun(appliance: a, startUtc: t));
  return others.every((o) =>
      o.appliance.peakKw < kSmallLoadKw ||
      !t.isBefore(nextStartAfter(o)) ||
      !o.startUtc.isBefore(end));
}

/// Whether [a] may start at [t] beside the plan's [others]: not in the
/// quiet hours, done by its own end time ([Appliance.readyBy], as the
/// plan's own runs) and with the laundry in order.
bool _mayStart(
        DayPlan plan, Appliance a, DateTime t, List<PlannedRun> others) =>
    !runTouchesQuiet(plan.quiet, a, t) &&
    !pastReadyBy(a, t) &&
    _keepsLaundryOrder(a, t, others);

/// Sun: a second good start for the run [main] of [plan], or null when
/// there is none. The second moment is on the same day, from [notBeforeUtc]
/// on (now, or when someone is home for an appliance that needs it), not
/// in the quiet hours, at least [kAlsoGoodMinApart] from the planned
/// start, keeps the laundry order, gets at least [kAlsoGoodMinSunShare] of
/// the run from the sun and at most [kAlsoGoodSunMargin] less than the
/// planned start. The plan's other runs keep their place and their part
/// of the sun. [aroundUtc]: the start the advice gives now (a late run:
/// "zet hem nu aan"); a second moment lies apart from that one too, or it
/// would name the same time again. Null on a day without a sunny window
/// or gain.
AlsoGood? alsoGoodOnSun(
  DayPlan plan,
  PlannedRun main, {
  required DateTime notBeforeUtc,
  DateTime? aroundUtc,
}) {
  final gain = plan.gain;
  if (gain == null || plan.windowStartUtc == null) return null;
  final a = main.appliance;
  final others = [
    for (final r in plan.runs)
      if (r.appliance.id != a.id) r,
  ];
  final cap = gain.caps[a.id] ?? 1.0;
  double share(DateTime t) => min(sunShareAfter(a, t, gain.sun, others), cap);
  final best = share(main.startUtc);
  if (best < kAlsoGoodMinSunShare) return null;
  final found = _pick([
    for (final t in _halfHours(notBeforeUtc, main.startUtc, a.programDuration,
        endByEvening: a.needsSomeoneHome))
      if (_apart(t, main.startUtc) &&
          _apart(t, aroundUtc ?? main.startUtc) &&
          _heatsAlone(a, t, others) &&
          _mayStart(plan, a, t, others))
        if (share(t) case final s
            when s >= kAlsoGoodMinSunShare && s >= best - kAlsoGoodSunMargin)
          (t, s),
  ], main.startUtc);
  return found == null ? null : AlsoGood(a.id, found);
}

/// The mean price of a run of [program] from [start] over [hours], per 15
/// minutes, as the price planner counts it; null when a part has no
/// price, or with [cheapOnly] when a part is not in a cheap hour. An
/// appliance with a measured shape ([shapeOf], [kRunShapes]) weighs each
/// quarter by its share of the run's kWh, as the plan does. With [sunCost]
/// (`Settings.sunCostsFeedIn`) null when a part lies in the sun.
double? _runCost(
  List<PriceHour> hours,
  DateTime start,
  Duration program, {
  bool cheapOnly = false,
  String? shapeOf,
  bool Function(DateTime utc)? sunCost,
}) {
  final end = start.add(program);
  var sum = 0.0;
  var n = 0;
  for (var t = start; t.isBefore(end); t = t.add(const Duration(minutes: 15))) {
    final h = priceHourAt(hours, t);
    if (h == null) return null;
    if (cheapOnly && h.rank != PriceRank.cheap) return null;
    if (sunCost != null && sunCost(t)) return null;
    sum += h.cost + h.planBias;
    n++;
  }
  if (n > 0 && shapeOf != null && kRunShapes.containsKey(shapeOf)) {
    var w = 0.0;
    for (final p in runPieces(shapeOf, start, program)) {
      final h = priceHourAt(hours, p.fromUtc);
      if (h == null) return null;
      w += p.share * (h.cost + h.planBias);
    }
    return w;
  }
  return n == 0 ? null : sum / n;
}

/// Hourly prices: a second good start for [a], whose cheapest run starts
/// at [bestUtc], over the day's [hours], or null when there is none. The
/// second moment is on the same day, from [notBeforeUtc] on, not in the
/// [quiet] hours, at least [kAlsoGoodMinApart] from [bestUtc], wholly in
/// cheap hours, and on average at most [kAlsoGoodPriceMargin] dearer than
/// the best start. Done by the appliance's own end time, and with the
/// laundry of the plan's other runs ([others]) in order. Never a start
/// that a timer's step can push into a dear hour, nor, with [sunCost], one
/// in the sun when feeding that in pays more than the price.
AlsoGood? alsoGoodOnPrice(
  List<PriceHour> hours,
  Appliance a,
  DateTime bestUtc, {
  required DateTime notBeforeUtc,
  QuietHours? quiet,
  List<PlannedRun> others = const [],
  bool Function(DateTime utc)? sunCost,
}) {
  if (hours.isEmpty) return null;
  final best = _runCost(hours, bestUtc, a.programDuration, shapeOf: a.id);
  if (best == null) return null;
  final margin = kAlsoGoodPriceMargin * hours.first.spreadScale;
  final by = readyByDeadline(a, notBeforeUtc);
  bool stepIsDear(DateTime end) {
    final last = end.add(timerSlackOf(a));
    for (var t = end;
        t.isBefore(last);
        t = t.add(const Duration(minutes: 15))) {
      if (priceHourAt(hours, t)?.rank == PriceRank.expensive) return true;
    }
    return false;
  }

  final found = _pick([
    for (final t in _halfHours(notBeforeUtc, bestUtc, a.programDuration,
        endByEvening: a.needsSomeoneHome))
      if (_apart(t, bestUtc) &&
          !runTouchesQuiet(quiet, a, t) &&
          (by == null ||
              !t.add(a.programDuration + timerSlackOf(a)).isAfter(by)) &&
          _heatsAlone(a, t, others) &&
          _keepsLaundryOrder(a, t, others))
        if (_runCost(hours, t, a.programDuration,
                cheapOnly: true, shapeOf: a.id, sunCost: sunCost)
            case final c?
            when !stepIsDear(t.add(a.programDuration)) &&
                c <= best + margin)
          // Cheaper is better: the score is the price, negated.
          (t, -c),
  ], bestUtc);
  return found == null ? null : AlsoGood(a.id, found);
}

/// The first and the last start of [anotherRunOnSun] lie at least this far
/// apart: a single half hour is no choice. OWN CHOICE, not from a source.
const kAnotherRunMinSpan = Duration(minutes: 30);

/// Another run of [a] on the same day, after the one that started at
/// [firstStartUtc] ("nog een was"): the first and the last start (half
/// hours on the town's clock) of the first stretch in which the sun covers
/// at least [kAlsoGoodMinSunShare] of it, or null when there is none of at
/// least [kAnotherRunMinSpan]. From [notBeforeUtc] on, and never before the
/// first run is done. [others]: the day's other runs with their real or
/// planned starts; they take their part of the sun first, and two heavy
/// machines never heat together. The quiet hours and the appliance's own
/// end time hold, as for every start the app names.
({DateTime fromUtc, DateTime lastUtc})? anotherRunOnSun(
  DayPlan plan,
  Appliance a, {
  required DateTime firstStartUtc,
  required DateTime notBeforeUtc,
  required List<PlannedRun> others,
}) {
  final gain = plan.gain;
  if (gain == null || plan.windowStartUtc == null) return null;
  final free = firstStartUtc.add(a.programDuration);
  final from = free.isAfter(notBeforeUtc) ? free : notBeforeUtc;
  final cap = gain.caps[a.id] ?? 1.0;
  bool good(DateTime t) =>
      _heatsAlone(a, t, others) &&
      !runTouchesQuiet(plan.quiet, a, t) &&
      !pastReadyBy(a, t) &&
      min(sunShareAfter(a, t, gain.sun, others), cap) >= kAlsoGoodMinSunShare;
  DateTime? first;
  DateTime? last;
  for (final t in _halfHours(from, firstStartUtc, a.programDuration)) {
    if (good(t)) {
      first ??= t;
      last = t;
    } else if (first != null) {
      if (last!.difference(first) >= kAnotherRunMinSpan) break;
      first = last = null;
    }
  }
  if (first == null || last == null) return null;
  if (last.difference(first) < kAnotherRunMinSpan) return null;
  return (fromUtc: first, lastUtc: last);
}

// moment group (N3, E2; internal notes §2).
//
// N3 "Vandaag maakt het tijdstip weinig uit" (internal notes
// uitstekende-apps-lessen-2-2026-11.md, N3; flag kTimeMattersLittle): on a
// day with panels where the sun stays strong for hours, the main
// appliance runs (almost) wholly on the sun at any start in a long
// stretch. The day's card then says so in the place of "Ook goed", so
// there are never two lines about the moment.

/// "Helemaal op zon": from this share of the run the sun covers. The same
/// boundary as the row's "Zet je hem nu aan, dan draait hij helemaal op
/// zon." (Strings.nuNogZon: 90 percent), so the two never disagree.
const kWideSunShare = 0.9;

/// The first and the last start of the stretch lie at least this far
/// apart: only then does the time of day really matter little. OWN
/// CHOICE, not from a source (twice [kAlsoGoodMinApart]).
const kWideSunMinSpan = Duration(hours: 4);

/// A long stretch of starts for the run [main] of [plan] at each of which
/// the sun covers at least [kWideSunShare] of it: the first and the last
/// start (half hours on the town's clock), or null when there is none.
/// The candidates are those of [alsoGoodOnSun]: on the same day, from
/// [notBeforeUtc] on, in the ordinary hours, not in the quiet hours, the
/// laundry order kept, the plan's other runs taking their part of the sun
/// first. The planned start itself must be such a moment too, and the
/// stretch has no gaps, spans at least [kWideSunMinSpan] and holds the
/// start the advice gives ([aroundUtc], to the half hour; the planned
/// start when not given), so the line never says "start between 11:00
/// and 17:00" under "zet hem nu aan" at 09:00.
({DateTime fromUtc, DateTime lastUtc})? wideSunStretch(
  DayPlan plan,
  PlannedRun main, {
  required DateTime notBeforeUtc,
  DateTime? aroundUtc,
}) {
  final around = aroundUtc ?? main.startUtc;
  const half = Duration(minutes: 30);
  final gain = plan.gain;
  if (gain == null || plan.windowStartUtc == null) return null;
  final a = main.appliance;
  final others = [
    for (final r in plan.runs)
      if (r.appliance.id != a.id) r,
  ];
  final cap = gain.caps[a.id] ?? 1.0;
  bool full(DateTime t) =>
      min(sunShareAfter(a, t, gain.sun, others), cap) >= kWideSunShare;
  if (!full(main.startUtc)) return null;
  ({DateTime fromUtc, DateTime lastUtc})? best;
  DateTime? from;
  DateTime? last;
  void close() {
    final (f, l) = (from, last);
    if (f != null && l != null) {
      final span = l.difference(f);
      if (span >= kWideSunMinSpan &&
          !f.isAfter(around.add(half)) &&
          !l.isBefore(around.subtract(half))) {
        best = (fromUtc: f, lastUtc: l);
      }
    }
    from = null;
    last = null;
  }

  for (final t in _halfHours(notBeforeUtc, main.startUtc, a.programDuration,
      endByEvening: a.needsSomeoneHome)) {
    if (_mayStart(plan, a, t, others) && full(t)) {
      from ??= t;
      last = t;
    } else {
      close();
    }
  }
  close();
  return best;
}

// E2 "goed moment" / "heel goed moment" (internal notes
// energie-apps-lessen-2026-11.md, E2; flag kMomentWord): one of two words
// for the planned moment, never a percentage. The boundary comes from the
// planning core itself: how much of the run the sun covers as the app
// counts it everywhere ([countedSunShare]: "Dekt ± X% met zon", "Waarom?",
// the saving).

/// The two words.
enum MomentGrade {
  /// "Goed moment": the sun covers at least [kGoodMomentShare] of the run.
  good,

  /// "Heel goed moment": the sun covers at least [kWideSunShare] of it
  /// ("helemaal op zon").
  veryGood,
}

/// "Goed moment" from this share: half of the run. The row's own
/// boundary for "grotendeels op zon" (Strings.nuNogZon, 50 percent) and
/// [kAlsoGoodMinSunShare]; below it the app says no word.
const kGoodMomentShare = kAlsoGoodMinSunShare;

/// The word for a run of [applianceId] from [startUtc] on [plan], or null
/// without a sunny plan ([DayPlan.gain]), for a run the plan does not
/// have, or when the sun covers less than [kGoodMomentShare]. The share
/// is the counted one ([countedSunShare]), with the plan's runs that start
/// before it taking their part first, as "Waarom?" counts it.
MomentGrade? momentGrade(DayPlan plan, String applianceId, DateTime startUtc) {
  final g = plan.gain;
  if (g == null) return null;
  final run = plan.runs.where((r) => r.appliance.id == applianceId).firstOrNull;
  if (run == null) return null;
  final share = countedSunShare(
    g,
    run.appliance,
    startUtc,
    earlierRuns(plan.runs, applianceId, startUtc),
  );
  if (share >= kWideSunShare) return MomentGrade.veryGood;
  if (share >= kGoodMomentShare) return MomentGrade.good;
  return null;
}
// end moment group

// advies N10 ("Snelle vragen bij het advies", flag kQuickAnswers;
// internal notes, N10): three
// answers for someone who cannot start the run at the planned moment,
// from the same measure as [alsoGoodOnSun].

/// "Moet binnen 3 uur": how far ahead the third answer looks. The number
/// is the example in proposal N10 ("Moet binnen 3 uur: het minst slechte
/// is 14:10"). OWN CHOICE, not from a source.
const kQuickWithin = Duration(hours: 3);

/// The answers for one run ([quickAnswersOnSun]); a null field has no
/// answer (the sheet leaves that line out). Shares are 0..1.
class QuickAnswers {
  /// The share of the run from the sun at its planned start.
  final double plannedShare;

  /// The share when started now; null when a start now cannot be (the
  /// run would end on another date, it touches the quiet hours, nobody is
  /// home for it yet, or the dryer would run before the washer).
  final double? nowShare;

  /// The latest start on the day that is still almost as good as the
  /// planned one (the V4 margins: [kAlsoGoodSunMargin] and
  /// [kAlsoGoodMinSunShare]); null when there is none.
  final DateTime? latestGoodUtc;

  /// The best start within [kQuickWithin] from now, and its share; null
  /// when the planned start already lies in that time, or no start fits.
  final DateTime? withinUtc;
  final double? withinShare;

  const QuickAnswers({
    required this.plannedShare,
    this.nowShare,
    this.latestGoodUtc,
    this.withinUtc,
    this.withinShare,
  });
}

/// The quick answers for the run [main] of [plan] at [nowUtc], or null on
/// a day without a sunny window or gain. [notBeforeUtc]: the earliest
/// start (now, or when someone is home for an appliance that needs it),
/// as for [alsoGoodOnSun]. The plan's other runs keep their place; the
/// ones that start earlier take their part of the sun first; the quiet hours and the laundry order hold for
/// every answer, and the later starts are the half hours of an ordinary
/// moment on the run's own date, as for [alsoGoodOnSun].
QuickAnswers? quickAnswersOnSun(
  DayPlan plan,
  PlannedRun main, {
  required DateTime nowUtc,
  required DateTime notBeforeUtc,
}) {
  final gain = plan.gain;
  if (gain == null || plan.windowStartUtc == null) return null;
  final a = main.appliance;
  final others = [
    for (final r in plan.runs)
      if (r.appliance.id != a.id) r,
  ];
  // fixer 97: the counted share, with only the runs that start earlier
  // ([countedSunShare] with [earlierRuns]), as "Dekt ± X% met zon" and
  // "Waarom?" count it: one number for one start.
  double share(DateTime t) =>
      countedSunShare(gain, a, t, earlierRuns(plan.runs, a.id, t));
  bool allowed(DateTime t) => _mayStart(plan, a, t, others);
  final planned = share(main.startUtc);
  final day = placeFields(main.startUtc);
  final from = notBeforeUtc.isAfter(nowUtc) ? notBeforeUtc : nowUtc;
  // Now: only on the run's own date, while the run ends on that date.
  final nowFits = !notBeforeUtc.isAfter(nowUtc) &&
      sameDate(placeFields(nowUtc), day) &&
      sameDate(placeFields(nowUtc.add(a.programDuration)), day) &&
      // P057-1: the dryer ends by 22:00 ([_halfHours]).
      (!a.needsSomeoneHome ||
          !nowUtc.add(a.programDuration).isAfter(placeDateUtc(
              day.year, day.month, day.day, kOrdinaryUntilHour))) &&
      allowed(nowUtc);
  final slots = [
    for (final t in _halfHours(from, main.startUtc, a.programDuration,
        endByEvening: a.needsSomeoneHome))
      if (allowed(t) && _heatsAlone(a, t, others)) (t, share(t)),
  ];
  DateTime? latest;
  if (planned >= kAlsoGoodMinSunShare) {
    for (final (t, s) in slots) {
      if (s >= kAlsoGoodMinSunShare && s >= planned - kAlsoGoodSunMargin) {
        latest = t;
      }
    }
  }
  final until = nowUtc.add(kQuickWithin);
  final plannedSoon =
      !main.startUtc.isBefore(nowUtc) && !main.startUtc.isAfter(until);
  final within = plannedSoon
      ? null
      : _pick([
          for (final (t, s) in slots)
            if (!t.isAfter(until)) (t, s),
        ], main.startUtc);
  return QuickAnswers(
    plannedShare: planned,
    nowShare: nowFits ? share(nowUtc) : null,
    latestGoodUtc: latest,
    withinUtc: within,
    withinShare: within == null ? null : share(within),
  );
}
