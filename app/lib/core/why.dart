import 'dart:math';

import 'day_plan.dart';
import 'place_clock.dart';
import 'price_advice.dart';
import 'run_shape.dart';
import 'sun_gain.dart';
import 'tariff.dart';

// "Waarom dit moment?" and "Zo rekenen we" (internal notes
// iedereen-besparen.md §0b): the figures behind an advice, taken from the
// same calculation the plan made. Nothing here is new arithmetic; it only
// reads out what the planner and the savings already counted, so the
// explanation can never disagree with the card.

/// One sun run as the planner counts it ([SunGain], [DayPlan.savedKwhOf]).
class SunRunFacts {
  /// What the run uses ([planRunKwh]).
  final double runKwh;

  /// What the forecast sun gives it at its planned start, after the runs
  /// before it took their part, at most what the panels can give.
  final double sunKwh;

  /// The same run started at an ordinary moment (07:00–22:00), on average.
  final double ordinaryKwh;

  /// What counts as saved: the extra own sun ([DayPlan.savedKwhOf]).
  final double savedKwh;

  const SunRunFacts(
      {required this.runKwh,
      required this.sunKwh,
      required this.ordinaryKwh,
      required this.savedKwh});

  /// [sunKwh] as a whole percentage of the run.
  int get sunPct => runKwh > 0 ? (100 * sunKwh / runKwh).round() : 0;

  /// [ordinaryKwh] as a whole percentage of the run.
  int get ordinaryPct => runKwh > 0 ? (100 * ordinaryKwh / runKwh).round() : 0;

  /// a25fix1 (texts-2): the difference as the sheet writes it: the two
  /// numbers above it, each to two decimals, minus each other (never
  /// below zero), so "van je dak" minus "op een gewoon moment" is "Het
  /// verschil" when checked by hand. Without a home battery [savedKwh] is
  /// that difference unrounded.
  double get savedShownKwh {
    double r2(double v) => (v * 100).round() / 100;
    return max(0.0, r2(sunKwh) - r2(ordinaryKwh));
  }
}

/// The facts of the planned run of [applianceId] on [plan], or null when
/// the plan has no such run or no [DayPlan.gain] (a grey day).
///
/// [atUtc]: the start the card shows ([RunView.shownStartUtc]); null: the
/// planned start. Logic round 3 (15 November 2026): a late run says
/// "Zet hem nu aan" and "Aangezet" counts it from the start shown
/// ([loggedSavedKwh]); its "Waarom?" counted the planned start that had
/// passed, so the explanation promised more sun than the run still gets.
SunRunFacts? sunRunFacts(DayPlan plan, String applianceId,
    {DateTime? atUtc}) {
  final g = plan.gain;
  if (g == null) return null;
  final run = plan.runs.where((r) => r.appliance.id == applianceId).firstOrNull;
  if (run == null) return null;
  final a = run.appliance;
  final at = atUtc ?? run.startUtc;
  final kwh = planRunKwh(a);
  // a25fix1 (texts-1): the same share as "Dekt ± X% met zon".
  final share = countedSunShare(g, a, at, earlierRuns(plan.runs, a.id, at));
  return SunRunFacts(
      runKwh: kwh,
      sunKwh: kwh * share,
      ordinaryKwh: kwh * g.ordinaryShare(a),
      savedKwh: plan.savedKwhOf(a.id, at));
}

/// The dryer waits for the planned washing machine on [plan]
/// ([washerDoneAt]): its start is the washer's end, not the sun's best.
bool dryerWaitsForWasher(DayPlan plan, String applianceId) {
  if (applianceId != Appliance.dryer.id) return false;
  final dryer =
      plan.runs.where((r) => r.appliance.id == applianceId).firstOrNull;
  final washer =
      plan.runs.where((r) => r.appliance.id == Appliance.washer.id).firstOrNull;
  if (dryer == null || washer == null) return false;
  return dryer.startUtc == washerDoneAt(washer);
}

/// One run on fixed hours, as [runSaving] counts it: the price of an
/// ordinary moment (07:00–22:00, or the own habit), what the run pays over
/// its program, and the difference times its kWh.
class PriceRunFacts {
  final double kwh;
  final double normal;
  final double at;

  /// What the run saves (never below zero), as [runSaving].
  final double saved;
  const PriceRunFacts(
      {required this.kwh,
      required this.normal,
      required this.at,
      required this.saved});
}

/// [runSaving] written out, or null without the prices.
PriceRunFacts? priceRunFacts(TariffSchedule t, String applianceId,
    DateTime startUtc, double kwh,
    {Duration? length, WashHabit? habit}) {
  // a25fix1 (tariff-4): the town's own fields ([placeFields]): a phone in
  // another zone cannot hold 02:30 on the night its clock skips it.
  final w = placeFields(startUtc);
  final normal =
      normalPrice(t, DateTime(w.year, w.month, w.day), habit: habit);
  final at = length != null
      ? runPrice(
          applianceId, startUtc, length, (u) => t.priceAt(placeFields(u)))
      : t.priceAt(w);
  final saved = runSaving(t, startUtc, kwh,
      applianceId: length == null ? null : applianceId,
      length: length,
      habit: habit);
  if (normal == null || at == null || saved == null) return null;
  return PriceRunFacts(kwh: kwh, normal: normal, at: at, saved: saved);
}

/// One run on hourly prices: the mean price of the hours it runs in and
/// of an ordinary moment of [day] (07:00–22:00), both in EUR per kWh, as
/// the ranking counts them ([PriceHour.cost]: the exchange price, plus
/// Denmark's grid tariff when the grid company is known).
class HourlyRunFacts {
  final double atEurKwh;
  final double normalEurKwh;

  /// The grid tariff is in it ([PriceHour.costValue]).
  final bool withGrid;

  /// Our own estimate ([PriceHour.est]): the 80% band of [atEurKwh]
  /// (the band of each hour, weighed as [atEurKwh]); null for an exchange
  /// price or when an hour has no band.
  final double? loEurKwh;
  final double? hiEurKwh;
  const HourlyRunFacts(
      {required this.atEurKwh,
      required this.normalEurKwh,
      required this.withGrid,
      this.loEurKwh,
      this.hiEurKwh});
}

/// The prices around a run from [startUtc] to [endUtc] in [hours], or
/// null when a part of it lies in no known hour.
///
/// Logic round 1 (15 November 2026): each hour weighs as long as the run
/// lies in it ([runOverlapMinutes]), as the plan counts it per quarter
/// hour (core/price_advice.dart). Before, every hour the run touched
/// counted whole: a run 13:45–15:15 around one cheap hour got the dear
/// hours on each side as much weight, and "Waarom?" could say the cheapest
/// moment cost more than an ordinary one.
HourlyRunFacts? hourlyRunFacts(
    List<PriceHour> hours, DateTime startUtc, DateTime endUtc, DateTime day) {
  var sum = 0.0, n = 0;
  var grid = false;
  // Our own estimate: the band, weighed the same way ([PriceHour.est]).
  var loSum = 0.0, hiSum = 0.0;
  var band = true;
  for (final h in hours) {
    final m = runOverlapMinutes(h, startUtc, endUtc);
    if (m > 0) {
      sum += h.cost * m;
      n += m;
      if (h.costValue != null) grid = true;
      final lo = h.est?.lo, hi = h.est?.hi;
      if (lo == null || hi == null) {
        band = false;
      } else {
        // The band is around the price; a grid tariff moves it along.
        final shift = h.cost - h.mean;
        loSum += (lo + shift) * m;
        hiSum += (hi + shift) * m;
      }
    }
  }
  if (n == 0 || n < endUtc.difference(startUtc).inMinutes) return null;
  final from =
      placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
  final until =
      placeDateUtc(day.year, day.month, day.day, kOrdinaryUntilHour);
  var nSum = 0.0, nn = 0;
  for (final h in hours) {
    if (!h.startUtc.isBefore(from) && h.startUtc.isBefore(until)) {
      nSum += h.cost;
      nn++;
    }
  }
  if (nn == 0) return null;
  return HourlyRunFacts(
      atEurKwh: sum / n / 1000,
      normalEurKwh: nSum / nn / 1000,
      withGrid: grid,
      loEurKwh: band ? loSum / n / 1000 : null,
      hiEurKwh: band ? hiSum / n / 1000 : null);
}
