import 'package:flutter/foundation.dart' show visibleForTesting;

import 'dart:math' show max;

export 'day_plan.dart' show kMaxWetLaundryWait;
export 'quiet_hours.dart' show QuietHours, kAwakeFromHour, kAwakeUntilHour;

import '../config.dart' show readyByEnabled;
import '../data/day_prices.dart';
import 'day_plan.dart';
import 'place_clock.dart';
import 'quiet_hours.dart';
import 'run_shape.dart';
import 'solar_position.dart' show solarPosition;
import 'sun_gain.dart' show planRunKwh;
import 'tariff.dart'
    show Band, TariffSchedule, dkGridSchedule, dkGridShown;

/// What the option "Ik heb een dynamisch contract" adds to the plan. Built
/// from internal notes:
///
/// - the sun comes first: on a sunny day the plan stays as it is (own sun
///   was cheaper than the cheapest grid hour on 360 of 360 Dutch days);
/// - the price only counts on a grey day, or for an appliance that does
///   not fit in the sun: then the cheapest hours;
/// - a warning when the exchange price is below zero, and which hours are
///   expensive ("18–22 uur is duur");
/// - no amounts: the hours of a day are only ranked cheap, normal or
///   expensive. Taxes and the supplier's margin are the same per kWh, so
///   the order of the hours stays the same for the customer (§4).

enum PriceRank { cheap, normal, expensive }

/// From this chance (0..1) an hour of our own price estimate
/// ([kPriceEstimate]) counts as "kans op een negatieve prijs". OWN
/// CHOICE: measured on the analog zones (internal notes
/// prijsschatting-2026-12.md, section 5) a chance of 50% or more catches
/// 42% (DK1) to 99% (DK2) of the real negative hours, with 27% to 74%
/// false alarms; the estimate's own price below zero has far more false
/// alarms (DK1 54%). The card never says the price IS below zero.
const kEstimateNegativeChance = 0.5;

/// What our own price estimate ([kPriceEstimate], app/tool/prijsschatting)
/// adds to an hour: the 80% band ([lo]..[hi], EUR per MWh, null when the
/// file has none) and the chance that the price is below zero (null when
/// the file has none). Only on hours of an estimate file.
class PriceEstimate {
  final double? lo;
  final double? hi;
  final double? chanceNegative;

  /// The forecast ahead ([DayPrices.ahead]) for a day without a price
  /// yet, not the estimate after the auction.
  final bool ahead;
  const PriceEstimate(
      {this.lo, this.hi, this.chanceNegative, this.ahead = false});
}

/// One clock hour of a day's prices.
class PriceHour {
  final DateTime startUtc;
  final DateTime endUtc;

  /// The mean exchange price of the hour (EUR per MWh): only for ranking,
  /// never shown.
  final double mean;
  final PriceRank rank;

  /// Below zero: the exchange price; for our own estimate ([est]) a
  /// chance of [kEstimateNegativeChance] or more (never the estimated
  /// price itself: its false alarms are too many).
  bool get negative {
    final e = est;
    if (e == null) return mean < 0;
    final c = e.chanceNegative;
    return c != null && c >= kEstimateNegativeChance;
  }

  /// Our own estimate ([kPriceEstimate]): band and chance of a negative
  /// price. Null for an exchange price (or a fixed tariff); a copy of the
  /// hour keeps it.
  final PriceEstimate? est;

  /// What the hour costs for choosing the cheapest moment: [mean], plus
  /// Denmark's grid tariff when the grid company is known ([rankHours]).
  final double? costValue;
  double get cost => costValue ?? mean;

  /// R3-C: "expensive" because of Denmark's grid tariff of 17–21 h
  /// ([kDkPeakFromHour]), whatever the exchange price.
  final bool tariffPeak;

  /// a25fix3 (tariff-2): what only the choice of a moment adds to [cost]
  /// (EUR per MWh, never shown, never a price): Denmark on hourly prices
  /// without a picked grid company. The grid company's low band of the
  /// common rule (dk_net, 00–06) is preferred unless another hour's
  /// exchange price is at least [kNoticeableSpread] lower: hours outside
  /// that band carry it. 0 everywhere else.
  final double planBias;

  /// a25fix3 (tariff-3): the prices of the hour per step of the file
  /// (four quarters), in order; empty when the file is per hour (or the
  /// hour is no exchange price). [priceSteps] reads them.
  final List<double> steps;

  /// The zone's [PriceMarket.spreadScale] (data/day_prices.dart): 1, or
  /// 100 for yen. The limits of the advice (kFlatDaySpread,
  /// kNoticeableSpread, kSpikeSpread) are multiplied by it, so they mean
  /// the same step in the zone's own currency. Set by [rankHours]; a copy
  /// of an hour keeps it.
  final double spreadScale;

  const PriceHour(
      {required this.startUtc,
      required this.endUtc,
      required this.mean,
      required this.rank,
      this.costValue,
      this.tariffPeak = false,
      this.planBias = 0,
      this.steps = const [],
      this.spreadScale = 1,
      this.est});
}

/// a25fix3 (tariff-3): [hours] per step of their file: an hour of four
/// quarter-hour prices becomes four quarters, each at its own price
/// ([PriceHour.mean]), with the hour's rank and grid tariff. For what
/// names a stretch below zero or under a limit (the price card, the
/// price alert): an hour at -40/+45/-40/+45 averages 2.5, yet two of its
/// quarters are below zero. The planner keeps the hours ([rankHours]).
List<PriceHour> priceSteps(List<PriceHour> hours) {
  final out = <PriceHour>[];
  for (final h in hours) {
    final n = h.steps.length;
    if (n < 2) {
      out.add(h);
      continue;
    }
    final len = h.endUtc.difference(h.startUtc) ~/ n;
    final grid = h.costValue == null ? null : h.costValue! - h.mean;
    for (var k = 0; k < n; k++) {
      final from = h.startUtc.add(len * k);
      out.add(PriceHour(
          startUtc: from,
          endUtc: k == n - 1 ? h.endUtc : from.add(len),
          mean: h.steps[k],
          rank: h.rank,
          costValue: grid == null ? null : h.steps[k] + grid,
          tariffPeak: h.tariffPeak,
          planBias: h.planBias,
          spreadScale: h.spreadScale,
          est: h.est));
    }
  }
  return out;
}

/// Below this spread (EUR per MWh, so 0.5 cent per kWh) between a day's
/// cheapest and dearest hour every hour is "normal": telling apart hours
/// that cost the same would be noise. Own choice, not from a source.
const kFlatDaySpread = 5.0;

/// R3-C (review 6, §7.4a, E-9): from this much above the day's mean (EUR
/// per MWh, so 5 cent per kWh before VAT) a stretch of dear hours is
/// named "duur", and below this spread between a day's cheapest and
/// dearest hour the card says "het tijdstip scheelt weinig". Before, six
/// hours were "duur" every day the spread was over half a cent, so the
/// line said the same on a calm day and on a real peak. OWN CHOICE, not
/// from a source: a wash (about 1 kWh) then costs about 5 cent more than
/// at the day's mean.
const kNoticeableSpread = 50.0;

// Currency (6 December 2026): these limits are numbers per MWh of the
// zone's own file: EUR for Energi Data Service, AUD for the NEM regions
// (AEMO). No exchange rate is applied (the app keeps none, and inventing
// one is not allowed): in AUD the same number is a somewhat smaller step
// (50 AUD per MWh is 5 Australian cent per kWh). The NEM's spreads in a
// day are mostly far larger than these limits, so the ranking hardly
// changes; reviewed and left as is on purpose.

/// R3-C (review 6, §7.4b): a real peak: the dear stretch costs at least
/// this many times the mean of the last days ([kPeakMinDays] or more of
/// the last 30, data/price_history.dart). OWN CHOICE, not from a source.
const kPeakFactor = 2.0;
const kPeakMinDays = 14;

/// Cycle 3, group D (angle 35): a dear stretch shorter than two hours (a
/// spike: one hour at €2 per kWh) is named when its price lies this much
/// above the day's mean (EUR per MWh, so 20 cent per kWh before VAT: a
/// wash of about 1 kWh then costs 20 cent more). OWN CHOICE, not from a
/// source: four times [kNoticeableSpread], so an ordinary dear hour stays
/// unnamed.
const kSpikeSpread = 200.0;

/// Denmark's grid tariff is highest from 17 to 21 h (rule `dk_net` in
/// regels/tariffs.json: Energinet's DatahubPricelist, checked 24 November
/// 2026; P020-5, honderd perspectieven), so there
/// those hours count as expensive whatever the exchange price.
const kDkPeakFromHour = 17;
const kDkPeakUntilHour = 21;

/// The hours of [p], each with its rank within the day: the cheapest
/// quarter of the hours is cheap, the dearest quarter expensive, the rest
/// normal; on a day that is not flat an hour below zero (with the grid
/// tariff, when known) is always cheap. A 23- or 25-hour day (summer
/// time) has 23 or 25 hours: the hours are counted from the file's
/// start, not by clock fields.
///
/// Denmark with a known grid company: [gridEurMwh] gives the grid tariff
/// of the hour starting at a UTC moment (in EUR per MWh, null when not
/// known); it is added to the exchange price before ranking, and then
/// 17–21 is not forced to "expensive" (the tariff itself says what it
/// costs).
List<PriceHour> rankHours(DayPrices p,
    {double? Function(DateTime startUtc)? gridEurMwh}) {
  final perHour = const Duration(hours: 1).inMinutes ~/ p.step.inMinutes;
  if (perHour < 1) return const [];
  final means = <(DateTime, double)>[];
  final steps = <List<double>>[];
  // Our own estimate: the hour's band and chance of a negative price
  // (means of its steps), so they stay with the hour.
  final ests = <PriceEstimate?>[];
  double? meanOf(List<double>? v, int i) {
    if (v == null) return null;
    var sum = 0.0;
    for (var k = 0; k < perHour; k++) {
      sum += v[i + k];
    }
    return sum / perHour;
  }

  for (var i = 0; i + perHour <= p.prices.length; i += perHour) {
    var sum = 0.0;
    for (var k = 0; k < perHour; k++) {
      sum += p.prices[i + k];
    }
    means.add((p.startOf(i), sum / perHour));
    steps.add(perHour > 1
        ? List.unmodifiable(p.prices.sublist(i, i + perHour))
        : const []);
    ests.add(p.estimate
        ? PriceEstimate(
            lo: meanOf(p.lo, i),
            hi: meanOf(p.hi, i),
            chanceNegative: meanOf(p.chanceNegative, i),
            ahead: p.ahead)
        : null);
  }
  if (means.isEmpty) return const [];
  final dk = p.zone == PriceZone.dk1.code || p.zone == PriceZone.dk2.code;
  // The grid tariff of every hour, or none (then the 17–21 rule).
  final grid = dk && gridEurMwh != null
      ? [for (final m in means) gridEurMwh(m.$1)]
      : null;
  final withGrid = grid != null && !grid.contains(null);
  // u1price (C20): the 17–21 rule is the rule book's dk_net: not past its
  // shelf life or once revoked ([dkGridShown]).
  final commonPeak = dk && !withGrid && dkGridShown();
  bool peak(DateTime startUtc) {
    if (!commonPeak) return false;
    // R12 #21: placeFields: the hour stays right on the night the phone's
    // own clock skips one.
    final h = placeFields(startUtc).hour;
    return h >= kDkPeakFromHour && h < kDkPeakUntilHour;
  }

  // a25fix3 (tariff-2): the common rule's low band (dk_net: 00–06) is
  // where the grid tariff is lowest; within [kNoticeableSpread] of the
  // exchange price an hour in it is preferred ([PriceHour.planBias]).
  // An existing threshold, no new amount: the grid tariff itself is not
  // known without the grid company.
  final dkNet = commonPeak ? TariffSchedule(preset: dkGridSchedule) : null;
  double bias(DateTime startUtc) =>
      dkNet == null || dkNet.bandAt(placeFields(startUtc)) == Band.offPeak
          ? 0
          : kNoticeableSpread;

  // What ranks the hours: the exchange price, plus the grid tariff.
  final values = [
    for (var i = 0; i < means.length; i++)
      means[i].$2 + (withGrid ? grid[i]! : 0),
  ];
  final lo = values.reduce((a, b) => a < b ? a : b);
  final hi = values.reduce((a, b) => a > b ? a : b);
  // 22 December 2026: in the zone's own currency ([spreadScaleOfZone]).
  final scale = spreadScaleOfZone(p.zone);
  final flat = hi - lo < kFlatDaySpread * scale;
  final order = [for (var i = 0; i < means.length; i++) i]..sort((a, b) {
      final c = values[a].compareTo(values[b]);
      return c != 0 ? c : a.compareTo(b);
    });
  final quarter = means.length ~/ 4;
  final rank = List.filled(means.length, PriceRank.normal);
  if (!flat) {
    for (var k = 0; k < quarter; k++) {
      rank[order[k]] = PriceRank.cheap;
      rank[order[order.length - 1 - k]] = PriceRank.expensive;
    }
    // R12 #2: an hour at the same price as the last cheap (or first dear)
    // one gets the same rank: eight hours at one floor price are all
    // cheap, not the first six.
    if (quarter > 0) {
      final cheapTop = values[order[quarter - 1]];
      final dearBottom = values[order[order.length - quarter]];
      if (cheapTop < dearBottom - 1e-9) {
        for (var i = 0; i < values.length; i++) {
          if (values[i] <= cheapTop + 1e-9) {
            rank[i] = PriceRank.cheap;
          } else if (values[i] >= dearBottom - 1e-9) {
            rank[i] = PriceRank.expensive;
          }
        }
      } else {
        // Review-N1819 (18 Dec 2026): the cheap quarter and the dear quarter
        // meet at one price (3 hours at 50, 21 at 100): an hour at that
        // price is neither, below it cheap, above it dear. Before, every
        // hour came out "cheap", the dearest too.
        for (var i = 0; i < values.length; i++) {
          rank[i] = values[i] < cheapTop - 1e-9
              ? PriceRank.cheap
              : values[i] > cheapTop + 1e-9
                  ? PriceRank.expensive
                  : PriceRank.normal;
        }
      }
    }
    // Review: on a day with more than a quarter of its hours below zero,
    // the ones past the quarter were "normal": an hour below zero is
    // cheap. Not on a flat day (R12 #4: the time does not matter there).
    for (var i = 0; i < values.length; i++) {
      if (means[i].$2 < 0 && values[i] < 0) rank[i] = PriceRank.cheap;
    }
  }
  return [
    for (var i = 0; i < means.length; i++)
      PriceHour(
          startUtc: means[i].$1,
          endUtc: means[i].$1.add(const Duration(hours: 1)),
          mean: means[i].$2,
          costValue: withGrid ? values[i] : null,
          tariffPeak: peak(means[i].$1),
          planBias: bias(means[i].$1),
          steps: steps[i],
          spreadScale: scale,
          est: ests[i],
          rank: peak(means[i].$1) ? PriceRank.expensive : rank[i]),
  ];
}

/// A stretch of time, in UTC.
typedef Span = ({DateTime fromUtc, DateTime toUtc});

/// The cheapest moment for one or more appliances (same moment).
class CheapRun {
  final List<String> applianceIds;
  final DateTime startUtc;
  final DateTime endUtc;

  /// Starts after midnight, in tomorrow's early hours ("vannacht").
  final bool overnight;

  /// Starts tomorrow in the daytime ([kOvernightUntilHour] or later): on
  /// hourly prices, when tomorrow's prices are known and its midday is
  /// cheaper than tonight ("morgen 13:00–14:50").
  final bool nextDay;

  /// The room around [startUtc] per appliance ([PlannedRun.room]): the
  /// starts that cost the same.
  final Map<String, RunRoom> room;

  /// Per appliance whose timer goes in steps of two or three hours: which
  /// start beside [startUtc] is the cheaper one ([PlannedRun.stepWorth]).
  final Map<String, StepWorth> stepWorth;
  const CheapRun(this.applianceIds, this.startUtc, this.endUtc,
      {this.overnight = false,
      this.nextDay = false,
      this.room = const {},
      this.stepWorth = const {}});

  /// This run of [a] for [timerInstruction].
  PlannedRun runOf(Appliance a) => PlannedRun(
      appliance: a,
      startUtc: startUtc,
      room: room[a.id],
      stepWorth: stepWorth[a.id]);
}

/// SLOT-LOGICA-3: whether a run that starts at [startUtc], seen at
/// [seenUtc] in the night (before [kOvernightUntilHour] on the town's
/// clock), lies on the next date: the night after the one that is going
/// on. Then its time gets "morgen" ("Start morgen rond 05:00"): at 05:30
/// "Start rond 05:00" under "Vannacht goedkoop" read as half an hour ago.
bool nightAfter(DateTime startUtc, DateTime seenUtc) {
  // a25fix3 (time-1): fields only ([placeFields]).
  final seen = placeFields(seenUtc);
  return seen.hour < kOvernightUntilHour &&
      !sameDate(placeFields(startUtc), seen);
}

/// The time of [r] as the channels show it: "13:00–14:50", or for a run
/// tomorrow in the daytime "morgen 13:00–14:50" ([CheapRun.nextDay]).
/// [round]: the end to five minutes (the price card).
String cheapRunWindow(CheapRun r, String Function(String) tomorrow,
    {bool round = true}) {
  final w = windowText(r.startUtc, round ? round5(r.endUtc) : r.endUtc);
  return r.nextDay ? tomorrow(w) : w;
}

/// Everything the price adds to one day; [isEmpty] = nothing to say.
class PriceAdvice {
  /// Hours below zero still to come (or going on now), merged.
  final List<Span> negative;

  /// The longest stretch of expensive hours still to come, if at least
  /// two hours long.
  final Span? expensive;

  /// On a grey day, or for appliances that do not fit in the sun.
  final List<CheapRun> cheapest;

  /// R3-C (review 6, §7.4b): [expensive] is a real peak: far above the
  /// mean of the last 30 days ([kPeakFactor]).
  final bool peak;

  /// R3-C (review 6, §7.4c): the hours still to come differ less than
  /// [kNoticeableSpread]: the time of day makes little difference.
  final bool flat;

  /// u1price (C15, S2): the flat-day rule ([priceDayFlat]): every hour
  /// the plan looks at is "normal", so the time does not matter and
  /// [cheapest] is empty.
  final bool timeFree;

  /// update 4 (a50 #19): the stretches of [negative] that are NOT the
  /// cheapest of the hours the plan looks at ([planHours]): with
  /// Denmark's grid tariff a midday just below zero can cost more than
  /// the night. Their line only says the exchange price is below zero,
  /// not "cheapest of the day, run it then".
  final List<Span> negativeNotLowest;

  /// A-15 ([readyByEnabled]): per appliance with its own end time
  /// ([Appliance.readyBy]) that the end time moves on the price: to a
  /// dearer moment, or off the plan ([readyByPriceNotes]).
  final Map<String, ReadyByPrice> readyBy;

  /// The hours are our own estimate ([PriceHour.est], [kPriceEstimate]):
  /// [negative] holds the stretches with a chance of a negative price
  /// ([kEstimateNegativeChance]), and the card says "kans op een
  /// negatieve prijs", never "onder nul".
  final bool estimate;

  /// Legal review 23-12-2026 (C9): the hours of our own forecast ahead
  /// ([PriceEstimate.ahead]), one span per hour. A cheapest moment on
  /// them is "Verwacht goedkoop", not "Goedkoopste moment" ([isAhead]):
  /// a few days ahead the cheapest hours are hardly better than a rule
  /// of thumb.
  final List<Span> ahead;

  /// Whether [r] lies on hours of the forecast ahead ([ahead]).
  bool isAhead(CheapRun r) => ahead.any(
      (s) => s.fromUtc.isBefore(r.endUtc) && s.toUtc.isAfter(r.startUtc));

  const PriceAdvice(
      {this.readyBy = const {},
      this.estimate = false,
      this.ahead = const [],
      this.negative = const [],
      this.expensive,
      this.cheapest = const [],
      this.peak = false,
      this.flat = false,
      this.timeFree = false,
      this.negativeNotLowest = const []});

  bool get isEmpty =>
      negative.isEmpty && expensive == null && cheapest.isEmpty && !flat;
}

/// A-15 ([readyByEnabled]): what an own end time does to an appliance's
/// moment on the price ([PriceAdvice.readyBy]).
enum ReadyByPrice {
  /// It runs at a dearer moment than without the end time.
  dearer,

  /// It has no moment before the end time, but would have one without.
  noRoom,
}

/// A-15: [withBy] (the cheapest moments with the own end times) against
/// [free] (the same without them): per appliance with an end time, a
/// dearer moment ([ReadyByPrice.dearer]: its mean price over the run is
/// higher, [hours] as the planner ranks them) or none at all
/// ([ReadyByPrice.noRoom]). Nothing when the end time changes nothing.
Map<String, ReadyByPrice> readyByPriceNotes(List<CheapRun> withBy,
    List<CheapRun> free, List<Appliance> appliances, List<PriceHour> hours) {
  CheapRun? runOf(List<CheapRun> runs, String id) =>
      runs.where((r) => r.applianceIds.contains(id)).firstOrNull;
  double? meanOf(CheapRun r) {
    var sum = 0.0, n = 0;
    for (var t = r.startUtc;
        t.isBefore(r.endUtc);
        t = t.add(const Duration(minutes: 15))) {
      final h = priceHourAt(hours, t);
      if (h == null) return null;
      sum += h.cost;
      n++;
    }
    return n == 0 ? null : sum / n;
  }

  final out = <String, ReadyByPrice>{};
  for (final a in appliances) {
    if (a.readyBy == null) continue;
    final f = runOf(free, a.id);
    if (f == null) continue;
    final b = runOf(withBy, a.id);
    if (b == null) {
      out[a.id] = ReadyByPrice.noRoom;
      continue;
    }
    final fc = meanOf(f), bc = meanOf(b);
    if (fc != null && bc != null && bc > fc + 1e-9) {
      out[a.id] = ReadyByPrice.dearer;
    }
  }
  return out;
}

/// How far into the next morning today's cheapest moment may lie (the
/// night is often cheapest in winter, research note §5).
const kOvernightUntilHour = 7;

/// 10 December 2026 (open punten A7; audit of 9 December 2026, error 3):
/// what a quarter in the sun weighs extra in the cheapest-moment search
/// where the feed-in is net and worth more than the price
/// (`Settings.sunCostsFeedIn`). A kWh used at home while the panels give power
/// then misses that feed-in (the 44 c in Queensland and South Australia,
/// Qatar), and that feed-in lies above every price the plan can choose
/// (the rule book's `NoMoney.exportMore`; the dear hours are left out
/// anyway). So the simplest order that is right is: every moment without
/// sun first, by price; the sun's moments only when nothing else fits,
/// among themselves by price. A weight far above any price (band numbers,
/// EUR or AUD per MWh: the NEM's cap is about 20,000) gives exactly that
/// order without knowing the feed-in or the price's unit, as the car does
/// with Denmark's dear grid hours (ev_charge.dart).
const kSunFeedInWeight = 1e6;

/// The test for [priceAdvice]'s `sunCost` at [latitude], [longitude]:
/// whether the geometric sun is above the horizon, per quarter hour and
/// remembered. The sun above the horizon, not the forecast's window: the
/// widget and the messages plan without a forecast too, and one rule
/// keeps them and Today the same. A grey day counts the same way: the
/// panels still give some power then, and the plan stays one rule.
bool Function(DateTime utc) sunUpAt(double latitude, double longitude) {
  final seen = <int, bool>{};
  return (utc) {
    final q = utc.millisecondsSinceEpoch ~/ (15 * 60 * 1000);
    return seen[q] ??= solarPosition(
                DateTime.fromMillisecondsSinceEpoch(q * 15 * 60 * 1000 +
                    7 * 60 * 1000 + 30 * 1000,
                    isUtc: true),
                latitude,
                longitude)
            .elevationDeg >
        0;
  };
}


/// The price advice for [day] (a local date). [hours]: that day's ranked
/// hours ([rankHours]); [nextHours]: the next day's, when known (for a
/// cheap moment in the night, and with [nextDaytime] also tomorrow up to
/// [kAwakeUntilHour], [CheapRun.nextDay]). [isToday]: only today gets cheapest
/// moments (the plan the user acts on now, with the timer's reach from
/// now); another day only gets the warnings.
///
/// The sun first: on a day with a sunny window only the appliances that do
/// not fit in the sun ([DayPlan.noRoomForPrice]) get a cheapest moment. Runs
/// already started ([started]) get none. [quiet]: hours no run may touch
/// (its whole program, plus its timer's step). [lastNight] (SLOT-LOGICA-3):
/// the appliances with a run of last evening or night and its start: no
/// new start of those before [kAwakeFromHour] on [day], planned as usual
/// from then on.
PriceAdvice priceAdvice({
  required List<PriceHour> hours,
  List<PriceHour> nextHours = const [],
  required DayPlan plan,
  required List<Appliance> appliances,
  required DateTime day,
  required DateTime nowUtc,
  required bool isToday,
  required bool someoneHome,
  int? homecomingHour,
  Map<String, DateTime?> started = const {},
  Map<String, DateTime> lastNight = const {},
  double? Function(DateTime utc)? priceAt,
  bool nextDaytime = false,
  QuietHours? quiet,
  double? noticeable,
  double? usualMean,
  bool timers = true,
  bool nextDayHome = false,
  bool oneAtATime = false,
  bool exchange = true,
  bool Function(DateTime utc)? sunCost,
}) {
  // [oneAtATime]: the highest peak costs money or the supply has a limit
  // (`Settings.oneMachineAtATime`): a timer in steps of hours keeps its
  // whole step clear of the other machines.
  // [sunCost] (10 December 2026, `Settings.sunCostsFeedIn`): the moments the sun
  // is on the panels where each kWh used at home misses a net feed-in
  // worth more than the price; the cheapest moments go outside them.
  // update 4 (a50 #19): [exchange]: [hours] are exchange prices (hourly
  // prices); false for fixed hours ([tariffQuarters], band numbers):
  // [priceDayFlat] then keeps its rank rule.
  // [noticeable] (R3-C, review 6, §7.4; exchange prices only, in EUR per
  // MWh: [kNoticeableSpread]): the dear stretch is only named when its
  // mean lies that much above the day's mean, and a day whose hours to
  // come differ less is [PriceAdvice.flat]. Null (fixed hours, whose
  // values are in the user's money): as before. [usualMean]: the mean of
  // the last 30 days' exchange prices ([PriceHour.mean]'s unit), for
  // [PriceAdvice.peak]; null: not known, never a peak.
  if (hours.isEmpty) return const PriceAdvice();
  final from = isToday ? nowUtc : hours.first.startUtc;
  if (!hours.last.endUtc.isAfter(from)) return const PriceAdvice();

  // Below zero: merged stretches that are not over yet.
  // a25fix3 (tariff-3): per step of the file ([priceSteps]), not per
  // hour's mean.
  final negative = <Span>[];
  for (final h in priceSteps(hours)) {
    if (!h.negative || !h.endUtc.isAfter(from)) continue;
    if (negative.isNotEmpty && negative.last.toUtc == h.startUtc) {
      negative[negative.length - 1] =
          (fromUtc: negative.last.fromUtc, toUtc: h.endUtc);
    } else {
      negative.add((fromUtc: h.startUtc, toUtc: h.endUtc));
    }
  }

  // Expensive: the longest stretch still to come (two hours or more).
  Span? expensive;
  Span? cur;
  // Cycle 3, group D (angle 35): the shorter dear stretches still to
  // come, for a spike ([kSpikeSpread]).
  final short = <Span>[];
  void close() {
    final c = cur;
    if (c == null) return;
    final len = c.toUtc.difference(c.fromUtc);
    if (len >= const Duration(hours: 2) &&
        c.toUtc.isAfter(from) &&
        (expensive == null ||
            len > expensive!.toUtc.difference(expensive!.fromUtc))) {
      expensive = c;
    } else if (len < const Duration(hours: 2) && c.toUtc.isAfter(from)) {
      short.add(c);
    }
    cur = null;
  }

  for (final h in hours) {
    // Review review (20 Dec 2026): a missing hour ends the stretch; two dear
    // hours around a gap are not one stretch of two hours.
    // Verbeteringen E (E33): only a real gap; an hour listed twice (a
    // file that overlaps) does not split a dear stretch, nor shorten it.
    if (cur != null && h.startUtc.isAfter(cur!.toUtc)) close();
    if (h.rank == PriceRank.expensive) {
      cur = cur == null
          ? (fromUtc: h.startUtc, toUtc: h.endUtc)
          : (
              fromUtc: cur!.fromUtc,
              toUtc: h.endUtc.isAfter(cur!.toUtc) ? h.endUtc : cur!.toUtc
            );
    } else {
      close();
    }
  }
  close();

  // R3-C (review 6, §7.4): "duur" only when it is felt; a real peak; a
  // flat day.
  var peak = false, flat = false;
  if (noticeable != null) {
    // 22 December 2026: the limits in the zone's own currency (yen: 100
    // times, [PriceHour.spreadScale]).
    final scale = hours.first.spreadScale;
    final felt = noticeable * scale;
    final dayMean =
        hours.fold(0.0, (a, h) => a + h.cost) / hours.length;
    List<PriceHour> hoursOf(Span e) => [
          for (final h in hours)
            if (!h.startUtc.isBefore(e.fromUtc) && h.startUtc.isBefore(e.toUtc))
              h
        ];
    double meanCost(List<PriceHour> hs) =>
        hs.fold(0.0, (a, h) => a + h.cost) / hs.length;
    final e = expensive;
    if (e != null) {
      final inSpan = hoursOf(e);
      // Denmark's tariff hours stay dear whatever the exchange price.
      if (meanCost(inSpan) - dayMean < felt &&
          !inSpan.any((h) => h.tariffPeak)) {
        expensive = null;
      }
    }
    // Cycle 3, group D (angle 35): one hour at €2 per kWh was never
    // named, because a dear stretch needs two hours. A shorter one is
    // named when it lies [kSpikeSpread] above the day's mean.
    if (expensive == null) {
      double best = dayMean + kSpikeSpread * scale;
      for (final s in short) {
        final m = meanCost(hoursOf(s));
        if (m >= best) {
          best = m;
          expensive = s;
        }
      }
    }
    final x = expensive;
    if (x != null) {
      final inSpan = hoursOf(x);
      // The exchange price alone, as the history keeps it.
      final spanExchange =
          inSpan.fold(0.0, (a, h) => a + h.mean) / inSpan.length;
      if (usualMean != null &&
          usualMean > 0 &&
          spanExchange >= kPeakFactor * usualMean &&
          // A ratio alone is unstable near a mean of zero (2 against 1
          // EUR per MWh is "twice as dear" but no peak): the stretch also
          // costs at least [kNoticeableSpread] more than usual.
          spanExchange - usualMean >= kNoticeableSpread * scale) {
        peak = true;
      }
    }
    // Fixer 35 (r91): over the hours the plan looks at ([planHours]),
    // as the cheapest moments on the same card: not "het tijdstip
    // scheelt weinig" at 22:30 above a much cheaper night.
    final left = [
      for (final h in planHours(hours,
          nextHours: nextHours, day: day, nextDaytime: nextDaytime))
        if (h.endUtc.isAfter(from)) h.cost
    ];
    if (left.length >= 2 && negative.isEmpty && expensive == null) {
      final lo = left.reduce((a, b) => a < b ? a : b);
      final hi = left.reduce((a, b) => a > b ? a : b);
      flat = hi - lo < felt;
    }
  }

  // update 4 (a50 #19): which stretches below zero are not the cheapest
  // of the hours the plan looks at (cost: with Denmark's grid tariff).
  final notLowest = <Span>[];
  if (negative.isNotEmpty) {
    final ahead = [
      for (final h in planHours(hours,
          nextHours: nextHours, day: day, nextDaytime: nextDaytime))
        if (h.endUtc.isAfter(from)) h
    ];
    // Fixer 35 (r97): per step of the file ([priceSteps]), as the
    // stretches were built: a quarter-hour stretch without a whole
    // hour's start (11:15-11:45) found no hour and was always called
    // the cheapest of the day. Still nothing in it: not the cheapest.
    final steps = [
      for (final h in priceSteps(ahead))
        if (h.endUtc.isAfter(from)) h
    ];
    final lowest =
        steps.map((h) => h.cost).reduce((a, b) => a < b ? a : b);
    for (final n in negative) {
      final inSpan = [
        for (final h in steps)
          if (!h.startUtc.isBefore(n.fromUtc) && h.startUtc.isBefore(n.toUtc))
            h.cost
      ];
      if (inSpan.isEmpty ||
          inSpan.reduce((a, b) => a < b ? a : b) > lowest + 1e-9) {
        notLowest.add(n);
      }
    }
  }

  // u1price (C15): on a flat day no cheapest moment ([priceDayFlat]).
  final timeFree = priceDayFlat(hours,
      nextHours: nextHours,
      day: day,
      nextDaytime: nextDaytime,
      fromUtc: exchange ? from : null,
      bandsOnly: !exchange);
  List<CheapRun> cheapestFor(List<Appliance> appliances) => _cheapest(
          hours: hours,
          nextHours: nextHours,
          plan: plan,
          appliances: appliances,
          day: day,
          nowUtc: nowUtc,
          someoneHome: someoneHome,
          homecomingHour: homecomingHour,
          started: started,
          lastNight: lastNight,
          priceAt: priceAt,
          nextDaytime: nextDaytime,
          quiet: quiet,
          timers: timers,
          nextDayHome: nextDaytime && nextDayHome,
          oneAtATime: oneAtATime,
          exchange: exchange,
          sunCost: sunCost);
  final cheapest =
      isToday && !timeFree ? cheapestFor(appliances) : const <CheapRun>[];
  // A-15 ([readyByEnabled]): what the own end times cost on the price,
  // against the same plan without them.
  var readyBy = const <String, ReadyByPrice>{};
  if (isToday &&
      !timeFree &&
      readyByEnabled &&
      appliances.any((a) => a.readyBy != null)) {
    final free =
        cheapestFor([for (final a in appliances) a.copyWith(noReadyBy: true)]);
    readyBy = readyByPriceNotes(cheapest, free, appliances,
        [...hours, if (nextHours.isNotEmpty) ...nextHours]);
  }
  return PriceAdvice(
      readyBy: readyBy,
      estimate: hours.first.est != null,
      ahead: [
        for (final h in [...hours, ...nextHours])
          if (h.est?.ahead ?? false) (fromUtc: h.startUtc, toUtc: h.endUtc),
      ],
      negative: negative,
      expensive: expensive,
      cheapest: cheapest,
      peak: peak,
      flat: flat,
      timeFree: timeFree,
      negativeNotLowest: notLowest);
}

/// The hours the plan of [day] looks at ([priceAdvice]): [hours], and
/// the next day's ([nextHours], when they follow on) up to the next
/// morning ([kOvernightUntilHour]), or with [nextDaytime] up to the next
/// evening ([kAwakeUntilHour]).
List<PriceHour> planHours(List<PriceHour> hours,
    {List<PriceHour> nextHours = const [],
    required DateTime day,
    bool nextDaytime = false}) {
  if (hours.isEmpty) return const [];
  final until = placeDateUtc(day.year, day.month, day.day + 1,
      nextDaytime ? kAwakeUntilHour : kOvernightUntilHour);
  return [
    ...hours,
    if (nextHours.isNotEmpty && nextHours.first.startUtc == hours.last.endUtc)
      for (final h in nextHours)
        if (!h.endUtc.isAfter(until)) h,
  ];
}

/// u1price (C15, S2): the one flat-day rule (R12 #4). Every hour the plan
/// of [day] looks at ([planHours]: today's and, when known, the next
/// night's or day's) is "normal": the day differs less than
/// [kFlatDaySpread] (also a day all below zero) and no cheap hour follows
/// tomorrow. Then the time does not matter, as with one price all day:
/// no run is picked from price noise. The same for Today's card, the
/// widget, the messages and sharing ([pricePlan], [priceAdvice]).
///
/// u2price (D73): two refinements. Hours that are dear only because of
/// Denmark's grid tariff ([PriceHour.tariffPeak]) are avoided by the plan
/// but do not make a flat day "not flat" (the card names them as dear).
/// And each file is ranked within its own day, so a following day's
/// "cheap" hours only count when they really cost less than today's
/// hours: at least [kFlatDaySpread] below the cheapest of them. A dearer
/// tomorrow no longer turns today's price noise into times.
///
/// update 4 (a50 #19): with [fromUtc] (hourly exchange prices only; the
/// fixed hours' values are band numbers, no prices) the rule looks at
/// costs, not ranks, and only at the hours not over at [fromUtc]: the
/// time does not matter when today's hours still to come differ less
/// than [kFlatDaySpread] and no later hour the plan looks at is that much
/// cheaper. Before, a morning after a cheap night picked exact times from
/// a 0.04 cent difference, and a flat today before a flat but much
/// cheaper night said "the time does not matter" (each day is ranked on
/// its own, so both were all "normal"). [bandsOnly]: fixed hours, whose
/// values are band numbers.
bool priceDayFlat(List<PriceHour> hours,
    {List<PriceHour> nextHours = const [],
    required DateTime day,
    bool nextDaytime = false,
    DateTime? fromUtc,
    bool bandsOnly = false}) {
  if (hours.isEmpty) return false;
  // 22 December 2026: in the zone's own currency ([PriceHour.spreadScale]).
  final limit = kFlatDaySpread * hours.first.spreadScale;
  if (fromUtc != null) {
    final rest = [
      for (final h in planHours(hours,
          nextHours: nextHours, day: day, nextDaytime: nextDaytime))
        if (!h.tariffPeak && h.endUtc.isAfter(fromUtc)) h
    ];
    if (rest.isNotEmpty) {
      final todayEnd = hours.last.endUtc;
      final todayRest = [
        for (final h in rest)
          if (h.startUtc.isBefore(todayEnd)) h
      ];
      // As fixed hours' rule (u2price, D1): the rest of today at one
      // cheap price (a cheap night from 22:00) is the advice itself: the
      // runs in it are planned, one after the other.
      if (todayRest.isNotEmpty &&
          todayRest.every((h) => h.rank == PriceRank.cheap)) {
        return false;
      }
      final today = [for (final h in todayRest) h.cost];
      // Late in the evening today's last hours are shorter than one run and
      // say nothing: at 23:05 a single hour always differs nothing. Then
      // every hour the plan looks at counts, so tomorrow's cheap moment
      // does not vanish for the last hours of the day.
      final short =
          todayEnd.difference(fromUtc) < const Duration(hours: 3) &&
              rest.length > todayRest.length;
      final base =
          today.isEmpty || short ? [for (final h in rest) h.cost] : today;
      final lo = base.reduce((a, b) => a < b ? a : b);
      final hi = base.reduce((a, b) => a > b ? a : b);
      if (hi - lo >= limit) return false;
      return rest.every((h) => h.cost > lo - limit);
    }
  }
  final all = [
    for (final h in planHours(hours,
        nextHours: nextHours, day: day, nextDaytime: nextDaytime))
      if (!h.tariffPeak) h
  ];
  if (all.every((h) => h.rank == PriceRank.normal)) return true;
  final today = [
    for (final h in hours)
      if (!h.tariffPeak) h
  ];
  if (today.isEmpty || !today.every((h) => h.rank == PriceRank.normal)) {
    return false;
  }
  final lo = today.map((h) => h.cost).reduce((a, b) => a < b ? a : b);
  final hi = today.map((h) => h.cost).reduce((a, b) => a > b ? a : b);
  // Fixed hours: one band all day is flat already ([TariffDay.flat]); a
  // band index is no price to compare across days.
  if (hi - lo >= limit) return false;
  // [bandsOnly]: the values are band numbers of fixed hours. A cheap band
  // the plan can still reach (the night before a new season) is cheaper.
  if (bandsOnly) return !all.any((h) => h.rank == PriceRank.cheap);
  return all
      .skip(today.length)
      .every((h) => h.rank != PriceRank.cheap || h.cost > lo - limit);
}

/// Tests only: a coarse timer keeps its whole step clear of another machine.
@visibleForTesting
bool debugCoarseTimersApart = false;

List<CheapRun> _cheapest({
  required List<PriceHour> hours,
  required List<PriceHour> nextHours,
  required DayPlan plan,
  required List<Appliance> appliances,
  required DateTime day,
  required DateTime nowUtc,
  required bool someoneHome,
  required int? homecomingHour,
  required Map<String, DateTime?> started,
  Map<String, DateTime> lastNight = const {},
  double? Function(DateTime utc)? priceAt,
  bool nextDaytime = false,
  QuietHours? quiet,
  bool timers = true,
  bool nextDayHome = false,
  bool oneAtATime = false,
  bool exchange = true,
  bool Function(DateTime utc)? sunCost,
}) {
  final grey =
      plan.verdict == DayVerdict.weinigZon || plan.windowStartUtc == null;
  final wanted = grey
      ? [for (final a in appliances) a.id]
      : plan.noRoomForPrice;
  final todo = [
    for (final a in appliances)
      if (wanted.contains(a.id) && !started.containsKey(a.id)) a
  ];
  if (todo.isEmpty) return const [];
  // The washing machine before the dryer: the dryer needs the laundry.
  todo.sort((a, b) => (b.id == Appliance.washer.id ? 1 : 0)
      .compareTo(a.id == Appliance.washer.id ? 1 : 0));

  // Today's hours and the next day's, one after the other: its early
  // hours (the night), and with [nextDaytime] (hourly prices) its daytime
  // up to [kAwakeUntilHour] when that is cheaper (simulation of 6
  // November 2026: in June the night in Denmark was dearer than the next
  // midday, and the plan did not look past 07:00). Fixed hours are the
  // same tomorrow: today's cheap block comes first.
  final nextMorning = placeDateUtc(day.year, day.month, day.day + 1, kOvernightUntilHour);
  final all = planHours(hours,
      nextHours: nextHours, day: day, nextDaytime: nextDaytime);
  final dataEnd = all.last.endUtc;
  final midnight =
      placeDateUtc(day.year, day.month, day.day + 1);

  PriceHour? hourAt(DateTime t) {
    for (final h in all) {
      if (!t.isBefore(h.startUtc) && t.isBefore(h.endUtc)) return h;
    }
    return null;
  }

  // u2price (D49): every hour that is known, also past the plan's horizon
  // (tomorrow's fixed bands after 07:00): a timer's step that runs into
  // tomorrow's dear hours is no "unknown, so fine".
  final known = [
    ...hours,
    if (nextHours.isNotEmpty && nextHours.first.startUtc == hours.last.endUtc)
      ...nextHours,
  ];
  PriceHour? knownAt(DateTime t) {
    for (final h in known) {
      if (!t.isBefore(h.startUtc) && t.isBefore(h.endUtc)) return h;
    }
    return null;
  }

  // The mean price over [start, end), per 15 minutes; null when a part
  // lies outside the prices, or touches an expensive hour. A relative
  // timer can start the run up to one step later ([timerSlackOf]): that
  // later run must not touch an expensive hour either ([slack]; past the
  // known prices is fine there).
  //
  // With [shapeOf] (an appliance id with a measured shape, [kRunShapes]),
  // each quarter weighs by the share of the run's kWh in it
  // ([runPieces]), as the pair search below weighs with [runPrice]: a
  // dear quarter on the heating part counts for more than one on the
  // rinse. The null rules stay the same.
  double? cost(DateTime start, DateTime end, Duration slack,
      {String? shapeOf}) {
    var sum = 0.0, n = 0;
    for (var t = start; t.isBefore(end); t = t.add(const Duration(minutes: 15))) {
      final h = hourAt(t);
      if (h == null || h.rank == PriceRank.expensive) return null;
      // a25fix3 (tariff-2): with the preference for a cheaper grid band.
      sum += h.cost + h.planBias;
      // 10 December 2026 (`Settings.sunCostsFeedIn`): a quarter in the sun weighs
      // as dearer than any other.
      if (sunCost != null && sunCost(t)) sum += kSunFeedInWeight;
      n++;
    }
    final last = end.add(slack);
    for (var t = end; t.isBefore(last); t = t.add(const Duration(minutes: 15))) {
      if (knownAt(t)?.rank == PriceRank.expensive) return null;
    }
    if (n == 0) return null;
    if (shapeOf != null && kRunShapes.containsKey(shapeOf)) {
      var w = 0.0;
      for (final p in runPieces(shapeOf, start, end.difference(start))) {
        final h = hourAt(p.fromUtc);
        if (h == null) return null;
        var v = h.cost + h.planBias;
        if (sunCost != null && sunCost(p.fromUtc)) v += kSunFeedInWeight;
        w += p.share * v;
      }
      return w;
    }
    return sum / n;
  }

  // The wall hour from which someone is home (today), or null: nobody.
  final homeFrom = someoneHome ? kAwakeFromHour : homecomingHour;

  // A-15 ([readyByEnabled]): each appliance's own end time
  // ([readyByDeadline]), filled below once its first start is known.
  final deadline = <String, DateTime>{};

  bool allowed(Appliance a, DateTime start, DateTime end, Duration slack) {
    // A-15: done before its own end time, also when the timer starts it
    // one step later, as in the sun ([pastReadyBy]).
    final by = deadline[a.id];
    if (by != null && end.add(timerSlackOf(a)).isAfter(by)) return false;
    // Not in the quiet hours, also not when the timer starts it one step
    // later (r4-b2): always with the step, also where the rest of the
    // search lets it go ([slack] zero).
    if (quiet != null &&
        quiet.touchesRun(start, end.add(timerSlackOf(a)))) {
      return false;
    }
    final byHand = a.timerKind == TimerKind.none;
    if (byHand || a.needsSomeoneHome) {
      final s = placeFields(start), e = placeFields(end.add(slack));
      // u2price (D53): with [nextDayHome] also the next day's daytime
      // (tomorrow cheap all day: a weekend or holiday on fixed hours),
      // someone home from getting up.
      final onDay = sameDate(s, day);
      final home = onDay
          ? homeFrom
          : nextDayHome &&
                  sameDate(s, DateTime(day.year, day.month, day.day + 1))
              ? kAwakeFromHour
              : null;
      if (home == null) return false;
      final startMin = s.hour * 60 + s.minute;
      if (startMin < home * 60 || startMin < kAwakeFromHour * 60) {
        return false;
      }
      // Switched on while awake; the dryer also runs while someone is up.
      // u2price (D51): a start at exactly [kAwakeUntilHour] counts as
      // awake (the "07:00–22:00" the app names), so a night block that
      // begins at 22:00 (Tempo, HP/HC) gets its hand start.
      if (startMin > kAwakeUntilHour * 60) return false;
      if (a.needsSomeoneHome &&
          (!sameDate(e, s) || e.hour * 60 + e.minute > kAwakeUntilHour * 60)) {
        return false;
      }
    }
    // R12 #1: [timers] false (the plan the user sees, as planTariffDay):
    // the timer's reach is no hard limit; the cheapest moment stays the
    // same all morning, and the run says from when the timer can be set
    // (TimerInstruction.settableFromUtc).
    if (timers &&
        !byHand &&
        a.maxTimerAhead != null &&
        start.isBefore(nextMorning)) {
      // The timer is set now: it must reach the start ("start in") or
      // the end ("ready in", an end time), as on the plan's cards. A run
      // tomorrow in the daytime is set tomorrow (the card says from when).
      final target = a.timerKind == TimerKind.startIn ? start : end;
      if (target.difference(nowUtc) > a.maxTimerAhead!) return false;
    }
    return true;
  }

  const halfHour = Duration(minutes: 30);
  // The first start: now, up to the next half hour.
  var first = roundToHalfHour(nowUtc, up: true);
  if (first.isBefore(all.first.startUtc)) first = all.first.startUtc;

  // SLOT-LOGICA-3: the one rule for a run of last night ([lastNight]: the
  // appliance and the start it was marked for, [ShiftLog.lastNightFor]):
  // that appliance gets no new start before getting up today (07:00 on
  // the town's clock), and nothing else. From 07:00 on it is planned as
  // any other: tonight's run and a run in today's daytime stay on the
  // plan, whenever the plan is made (the widget's run at 05:30, a morning
  // message for 06:30). Before, the appliance counted as started for the
  // whole plan made before 07:00, and tonight's run was gone with it.
  final wake = placeDateUtc(day.year, day.month, day.day, kAwakeFromHour);
  DateTime firstFor(Appliance a) =>
      lastNight.containsKey(a.id) && first.isBefore(wake) ? wake : first;
  for (final a in todo) {
    final by = readyByDeadline(a, firstFor(a));
    if (by != null) deadline[a.id] = by;
  }

  // When the washing machine is done, for the dryer (it needs the
  // laundry): as planned in the sun, as marked started (the saved start is
  // the real one), or at its cheapest moment below; plus its timer's step,
  // as in the plan ([washerDoneAt]).
  DateTime? washerDone;
  for (final r in plan.runs) {
    if (r.appliance.id == Appliance.washer.id &&
        !started.containsKey(r.appliance.id)) {
      washerDone = washerDoneAt(r);
    }
  }
  final washerStart = started[Appliance.washer.id];
  final washerAppliance =
      appliances.where((a) => a.id == Appliance.washer.id).firstOrNull;
  if (washerStart != null) {
    final w = washerAppliance;
    if (w != null) {
      washerDone = roundToHalfHour(washerStart.add(w.programDuration),
          up: true);
    }
  }
  // u2price (D23): last night's wash ([lastNight]) is laundry for the
  // dryer today: the dryer goes from when it was done, not after a new
  // wash tonight (which left it without a moment at all).
  final nightWash = lastNight[Appliance.washer.id];
  final dryerAfterNightWash = washerDone == null &&
      washerStart == null &&
      nightWash != null &&
      washerAppliance != null;
  if (dryerAfterNightWash) {
    washerDone = washerDoneAt(
        PlannedRun(appliance: washerAppliance, startUtc: nightWash));
  }

  // The best start of [a] from [earliest] on: first with room for the
  // timer's step; when nothing fits that way (a short cheap stretch), as
  // before: the moment itself is still right when the timer is set on the
  // step.
  //
  // R6-C (review 6, §1.10): not while another run on the price is heating
  // ([apart], [clear]), as in the sun ([nextStartAfter]): two machines
  // that heat at once raise the month's peak (Flanders' capacity tariff)
  // and can trip a small connection. Within a cheap block it costs
  // nothing.
  final placed = <PlannedRun>[];
  // With [exact] by the planned starts alone, without the timer's step: the
  // second best when a coarse timer (3-hour steps) leaves no room at all.
  bool clear(Appliance a, DateTime t, {bool exact = false}) {
    for (final p in placed) {
      if (p.appliance.id == a.id) continue;
      if (exact) {
        if (p.appliance.peakKw >= kSmallLoadKw &&
            a.peakKw >= kSmallLoadKw &&
            t.isBefore(p.startUtc.add(p.appliance.peakDuration)) &&
            p.startUtc.isBefore(t.add(a.peakDuration))) {
          return false;
        }
        continue;
      }
      if (!t.isBefore(p.startUtc)) {
        if (t.isBefore(nextStartAfter(p))) return false;
      } else if (p.startUtc.isBefore(
          nextStartAfter(PlannedRun(appliance: a, startUtc: t)))) {
        return false;
      }
    }
    return true;
  }

  DateTime? bestStart(Appliance a, DateTime earliest,
      {bool apart = true,
      bool exact = false,
      bool late = false,
      DateTime? latest}) {
    DateTime? best;
    for (final slack in {timerSlackOf(a), Duration.zero}) {
      double? bestCost;
      for (var t = earliest;
          !t.add(a.programDuration).isAfter(dataEnd) &&
              (latest == null || !t.isAfter(latest));
          t = t.add(halfHour)) {
        final end = t.add(a.programDuration);
        if (!allowed(a, t, end, slack)) continue;
        if (apart && !clear(a, t, exact: exact)) continue;
        final c = cost(t, end, slack, shapeOf: a.id);
        if (c == null) continue;
        if (bestCost == null || c < bestCost - 1e-9) {
          best = t;
          bestCost = c;
        } else if (late && (c - bestCost).abs() <= 1e-9) {
          // R3-D (review 6, §4.7): at the same price the latest start
          // that is still done before getting up: laundry done at 01:00
          // lies wet until the morning. Only for a run in the night.
          final st = placeFields(t), en = placeFields(end);
          final atNight =
              st.hour >= kAwakeUntilHour || st.hour < kAwakeFromHour;
          // SLOT-LOGICA-2: in the night of the cheapest start itself.
          // Seen after midnight the hours hold two nights (the rest of
          // this one and the next): the wash went to the night after
          // ("Start rond 05:00", really tomorrow's, under tonight's
          // head) while it fitted before getting up today.
          final b = placeFields(best!);
          final wake = placeDateUtc(b.year, b.month,
              b.hour < kAwakeFromHour ? b.day : b.day + 1, kAwakeFromHour);
          // u1price (C16): only when the best start itself is a night
          // run. A wash in the evening (19:00 on Italy's F23) is done
          // long before bed and does not lie wet: it stays there, not
          // moved to 05:00.
          // u2price (D23): also an evening start that is only done after
          // bedtime ([kAwakeUntilHour]): 21:30–23:22 lies wet all night.
          final bEnd = placeFields(best.add(a.programDuration));
          final bestAtNight =
              b.hour >= kAwakeUntilHour ||
              b.hour < kAwakeFromHour ||
              !sameDate(bEnd, b) ||
              bEnd.hour * 60 + bEnd.minute > kAwakeUntilHour * 60;
          if (atNight &&
              bestAtNight &&
              en.hour * 60 + en.minute <= kAwakeFromHour * 60 &&
              !end.isAfter(wake)) {
            best = t;
          }
        }
      }
      if (best != null) break;
    }
    return best;
  }

  // As [bestStart], but a timer in steps of over an hour never costs the
  // machine its cheap hours, except where two at once cost money
  // ([oneAtATime]): kept clear by a whole step of three hours, a
  // second machine started in the dear hours before a free block. Then by
  // the planned starts alone.
  DateTime? bestStartOf(Appliance a, DateTime earliest) {
    final clearBy = bestStart(a, earliest);
    if (debugCoarseTimersApart ||
        oneAtATime ||
        clearBy == null ||
        timerSlackOf(a) <= const Duration(hours: 1)) {
      return clearBy;
    }
    final exact = bestStart(a, earliest, exact: true);
    if (exact == null || exact == clearBy) return clearBy;
    double? at(DateTime t) =>
        cost(t, t.add(a.programDuration), Duration.zero, shapeOf: a.id);
    final now = at(clearBy), then = at(exact);
    final least = exchange ? kFlatDaySpread * hours.first.spreadScale : 0.1;
    return now != null && then != null && then < now - least ? exact : clearBy;
  }

  // The first start of [a] from [earliest] on that the rules allow (quiet
  // hours, someone home), whatever it costs: the dryer when no cheaper
  // moment lies within [kMaxWetLaundryWait] of the wash.
  DateTime? firstAllowed(Appliance a, DateTime earliest) {
    for (final apart in [true, false]) {
      for (var t = earliest;
          !t.add(a.programDuration).isAfter(dataEnd);
          t = t.add(halfHour)) {
        if (!allowed(a, t, t.add(a.programDuration), Duration.zero)) continue;
        if (apart && !clear(a, t)) continue;
        return t;
      }
    }
    return null;
  }

  // Washing machine and dryer together (product decision 4, 6 November
  // 2026): the pair of starts that costs least for both, the dryer after
  // the washer plus its timer's step. Around a short free or cheap block
  // (Solar Sharer's three free hours) the dryer, which uses about three
  // times as much, then gets the block, and the washer goes just before
  // it. Weighed by each run's kWh in its measured shape ([runPrice]),
  // with the real prices where known ([priceAt]). Only when it beats
  // planning one after the other.
  // What already heats: a run marked started today, and (SLOT-LOGICA-3)
  // a run of last night, while it heats. u1price (R6-C, audit dim 3):
  // before the pair search below, so the pair never puts the dryer on
  // top of a machine that heats right now.
  for (final a in appliances) {
    final at = started[a.id];
    if (at != null) placed.add(PlannedRun(appliance: a, startUtc: at));
    final night = lastNight[a.id];
    if (night != null && !started.containsKey(a.id)) {
      placed.add(PlannedRun(appliance: a, startUtc: night));
    }
  }
  // And the runs planned in the sun: a dryer on the price beside the
  // dishwasher in the sun heats with it just the same.
  for (final r in plan.runs) {
    if (!grey && !started.containsKey(r.appliance.id)) placed.add(r);
  }
  final preset = <String, DateTime>{};
  final washer =
      todo.where((a) => a.id == Appliance.washer.id).firstOrNull;
  final dryer = todo.where((a) => a.id == Appliance.dryer.id).firstOrNull;
  if (washer != null && dryer != null && !dryerAfterNightWash) {
    // Real prices only when every hour has one; else the hours' own order.
    final real = priceAt != null &&
        all.every((h) => h.rank == PriceRank.expensive ||
            priceAt(h.startUtc) != null);
    // a25fix3 (tariff-2): with [PriceHour.planBias], as [cost] above.
    double? priceOf(DateTime u) {
      final h = hourAt(u);
      final bias = h?.planBias ?? 0;
      if (real) {
        final p = priceAt(u);
        return p == null ? null : p + bias;
      }
      return h == null ? null : h.cost + bias;
    }
    double? pay(Appliance a, DateTime t) {
      final p = runPrice(a.id, t, a.programDuration, priceOf);
      return p == null ? null : p * planRunKwh(a);
    }

    List<DateTime> starts(Appliance a, DateTime earliest, Duration slack) => [
          for (var t = earliest;
              !t.add(a.programDuration).isAfter(dataEnd);
              t = t.add(halfHour))
            if (allowed(a, t, t.add(a.programDuration), slack) &&
                clear(a, t) &&
                cost(t, t.add(a.programDuration), slack) != null)
              t,
        ];

    DateTime dryerFrom(DateTime washerStart) {
      final done =
          washerDoneAt(PlannedRun(appliance: washer, startUtc: washerStart));
      final from = firstFor(dryer);
      return done.isAfter(from) ? done : from;
    }

    // One after the other, as for any two appliances.
    double? seqCost;
    final w0 = bestStart(washer, firstFor(washer));
    // Whether the dryer has a moment on the price at all (any wait): only
    // then the fallbacks below give it a dearer one within the wait. A
    // dryer with no moment at all stays without one, as before.
    final dryerHasMoment = w0 != null &&
        (bestStart(dryer, dryerFrom(w0)) ??
                bestStart(dryer, dryerFrom(w0), apart: false)) !=
            null;
    if (w0 != null) {
      final d0 = bestStart(dryer, dryerFrom(w0),
          latest: washerDoneAt(PlannedRun(appliance: washer, startUtc: w0))
              .add(kMaxWetLaundryWait));
      final pw = pay(washer, w0);
      final pd = d0 == null ? null : pay(dryer, d0);
      if (pw != null && pd != null) seqCost = pw + pd;
    }
    DateTime? bw, bd;
    double? bestCost;
    search:
    for (final sw in {timerSlackOf(washer), Duration.zero}) {
      for (final sd in {timerSlackOf(dryer), Duration.zero}) {
        for (final tw in starts(washer, firstFor(washer), sw)) {
          final pw = pay(washer, tw);
          if (pw == null) continue;
          // kMaxWetLaundryWait: the dryer within three hours of the wash
          // (a later washer start, its timer, keeps the pair close).
          final wetUntil = washerDoneAt(
                  PlannedRun(appliance: washer, startUtc: tw))
              .add(kMaxWetLaundryWait);
          for (final td in starts(dryer, dryerFrom(tw), sd)) {
            if (td.isAfter(wetUntil)) break;
            final pd = pay(dryer, td);
            if (pd == null) continue;
            if (bestCost == null || pw + pd < bestCost - 1e-9) {
              bw = tw;
              bd = td;
              bestCost = pw + pd;
            }
          }
        }
        if (bestCost != null) break search;
      }
    }
    if (bw != null &&
        bd != null &&
        (seqCost == null || bestCost! < seqCost - 1e-9)) {
      preset[washer.id] = bw;
      preset[dryer.id] = bd;
    }
    // kMaxWetLaundryWait, second choice: no pair within the wait on a
    // price that is not expensive. Then the washer ends later (its timer)
    // so the dryer can start at its first allowed moment within the wait,
    // even when that moment is dearer; the cheapest such pair.
    if (bw == null && dryerHasMoment) {
      double? best2;
      for (final tw in starts(washer, firstFor(washer), Duration.zero)) {
        final pw = pay(washer, tw);
        if (pw == null) continue;
        final td = firstAllowed(dryer, dryerFrom(tw));
        if (td == null) continue;
        final done =
            washerDoneAt(PlannedRun(appliance: washer, startUtc: tw));
        if (td.isAfter(done.add(kMaxWetLaundryWait))) continue;
        final c = pw + (pay(dryer, td) ?? double.maxFinite / 4);
        if (best2 == null || c < best2 - 1e-9) {
          best2 = c;
          preset[washer.id] = tw;
          preset[dryer.id] = td;
        }
      }
    }
  }

  // Fixed hours with a short cheap block (free from 11:00 to 14:00): the
  // washing machine alone takes the middle of it, and the dishwasher, kept
  // apart, was then sent to the dear hour before the block while both can
  // start in it. The two starts that cost least together, only when both
  // start in the cheap hours and that is really cheaper than one after the other (a
  // band, not the small preference to stay off the block's edge).
  final dish =
      todo.where((a) => a.id == Appliance.dishwasher.id).firstOrNull;
  final wash = washer;
  if (!exchange && wash != null && dish != null && dryer == null) {
    double? costOf(Appliance a, DateTime t) {
      final end = t.add(a.programDuration);
      if (!allowed(a, t, end, timerSlackOf(a))) return null;
      final c = cost(t, end, timerSlackOf(a), shapeOf: a.id);
      return c == null ? null : c * planRunKwh(a);
    }

    ({DateTime wash, DateTime dish, double cost})? withWashAt(DateTime w) {
      final cw = costOf(wash, w);
      if (cw == null) return null;
      placed.add(PlannedRun(appliance: wash, startUtc: w));
      final d = bestStart(dish, firstFor(dish));
      placed.removeLast();
      final cd = d == null ? null : costOf(dish, d);
      return cd == null ? null : (wash: w, dish: d!, cost: cw + cd);
    }

    // Started in cheap hours, by day: with a timer in whole hours the
    // last rinse may fall just after the block. A short cheap night keeps
    // its own rules (the wash done before getting up).
    bool inBlock(Appliance a, DateTime t) {
      final end = t.add(a.programDuration);
      final from = placeFields(t), to = placeFields(end);
      if (!sameDate(from, to) ||
          from.hour < kAwakeFromHour ||
          to.hour * 60 + to.minute > kAwakeUntilHour * 60) {
        return false;
      }
      return hourAt(t)?.rank == PriceRank.cheap;
    }

    final alone = bestStart(wash, firstFor(wash));
    final before = alone == null ? null : withWashAt(alone);
    if (before != null) {
      var best = before;
      for (var w = firstFor(wash);
          !w.add(wash.programDuration).isAfter(dataEnd);
          w = w.add(halfHour)) {
        final p = withWashAt(w);
        if (p != null &&
            p.cost < best.cost - 1e-9 &&
            inBlock(wash, p.wash) &&
            inBlock(dish, p.dish)) {
          best = p;
        }
      }
      if (best.cost < before.cost - 0.01) {
        preset[wash.id] = best.wash;
        preset[dish.id] = best.dish;
      }
    }
  }

  // The washer and dryer planned as a pair heat too.
  for (final a in todo) {
    final at = preset[a.id];
    if (at != null) placed.add(PlannedRun(appliance: a, startUtc: at));
  }

  final out = <CheapRun>[];
  for (final a in todo) {
    var earliest = firstFor(a);
    final w = washerDone;
    if (a.id == Appliance.dryer.id && w != null && w.isAfter(earliest)) {
      earliest = w;
    }
    // Apart from the others; only when nothing fits that way (hardly any
    // hours left) at the same time after all, rather than no advice.
    // kMaxWetLaundryWait: the dryer within three hours of the wash, else
    // at the first allowed moment after it, even when that is dearer.
    final wetUntil = a.id == Appliance.dryer.id && w != null
        ? w.add(kMaxWetLaundryWait)
        : null;
    // A dryer with no moment on the price at all keeps none.
    final any = preset[a.id] ??
        bestStartOf(a, earliest) ??
        bestStart(a, earliest, exact: true) ??
        bestStart(a, earliest, apart: false);
    final best = any == null || wetUntil == null || !any.isAfter(wetUntil)
        ? any
        : bestStart(a, earliest, latest: wetUntil) ??
            bestStart(a, earliest, exact: true, latest: wetUntil) ??
            bestStart(a, earliest, apart: false, latest: wetUntil) ??
            firstAllowed(a, earliest);
    if (best == null) continue;
    final end = best.add(a.programDuration);
    if (!preset.containsKey(a.id)) {
      placed.add(PlannedRun(appliance: a, startUtc: best));
    }
    if (a.id == Appliance.washer.id && !dryerAfterNightWash) {
      washerDone = washerDoneAt(PlannedRun(appliance: a, startUtc: best));
    }
    final same = out.indexWhere(
        (r) => r.startUtc == best && r.endUtc == end);
    if (same >= 0) {
      final r = out[same];
      out[same] = CheapRun([...r.applianceIds, a.id], r.startUtc, r.endUtc,
          overnight: r.overnight, nextDay: r.nextDay);
    } else {
      out.add(CheapRun([a.id], best, end,
          overnight: !best.isBefore(midnight) && best.isBefore(nextMorning),
          nextDay: !best.isBefore(nextMorning)));
    }
  }
  // R3-D (review 6, §4.7): the washing machine in the night, at one
  // price: the latest start that is still done before getting up (laundry
  // done at 01:00 lies wet until the morning). Done last and apart from
  // the runs placed above, so no other machine loses its cheap moment;
  // the dishwasher may stay early (dishes can wait in the machine). Not
  // with a dryer on the plan (it waits for the washing machine).
  //
  // GROUP-U (angle 209): "on the plan" is a dryer that really got a run
  // here. Before, a dryer in the house was enough, also when it had no
  // moment at all (switched on by hand, never in the night): the wash was
  // then done at about 01:00 and lay wet, with no dryer waiting for it.
  final dryerRuns = dryer != null &&
      out.any((r) => r.applianceIds.contains(dryer.id));
  if (washer != null &&
      !dryerRuns &&
      !preset.containsKey(washer.id) &&
      !started.containsKey(washer.id)) {
    // Takes [a] out of its run in [out] and gives it one at [start].
    void move(Appliance a, DateTime start) {
      final at = out.indexWhere((r) => r.applianceIds.contains(a.id));
      if (at >= 0) {
        final now = out[at];
        final rest = [
          for (final id in now.applianceIds)
            if (id != a.id) id
        ];
        if (rest.isEmpty) {
          out.removeAt(at);
        } else {
          out[at] = CheapRun(rest, now.startUtc, now.endUtc,
              overnight: now.overnight, nextDay: now.nextDay);
        }
      }
      out.add(CheapRun([a.id], start, start.add(a.programDuration),
          overnight: !start.isBefore(midnight) && start.isBefore(nextMorning),
          nextDay: !start.isBefore(nextMorning)));
      placed.removeWhere((p) => p.appliance.id == a.id);
      placed.add(PlannedRun(appliance: a, startUtc: start));
    }

    final old = out
        .where((r) => r.applianceIds.contains(washer.id))
        .firstOrNull
        ?.startUtc;
    if (old != null) {
      placed.removeWhere((p) => p.appliance.id == washer.id);
      final later = bestStart(washer, firstFor(washer), late: true);
      if (later == null || !later.isAfter(old)) {
        placed.add(PlannedRun(appliance: washer, startUtc: old));
      } else {
        move(washer, later);
        // The room the washing machine left early in the night: another
        // machine that stood behind it may come forward, at the same
        // price or less (never to a dearer moment).
        for (final a in todo) {
          if (a.id == washer.id || preset.containsKey(a.id)) continue;
          final was = out
              .where((r) => r.applianceIds.contains(a.id))
              .firstOrNull
              ?.startUtc;
          if (was == null) continue;
          final wasCost =
              cost(was, was.add(a.programDuration), Duration.zero,
                  shapeOf: a.id);
          placed.removeWhere((p) => p.appliance.id == a.id);
          final sooner = bestStart(a, firstFor(a));
          final soonerCost = sooner == null
              ? null
              : cost(sooner, sooner.add(a.programDuration), Duration.zero,
                  shapeOf: a.id);
          if (sooner != null &&
              sooner.isBefore(was) &&
              wasCost != null &&
              soonerCost != null &&
              soonerCost <= wasCost + 1e-9) {
            move(a, sooner);
          } else {
            placed.add(PlannedRun(appliance: a, startUtc: was));
          }
        }
      }
    }
  }
  out.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  // The room around each start: the same price, to what counts as no
  // difference ([kFlatDaySpread]; fixed hours: the same band).
  final same = exchange ? kFlatDaySpread * hours.first.spreadScale : 1e-3;
  final washRun = placed
      .where((p) =>
          p.appliance.id == Appliance.washer.id &&
          !started.containsKey(p.appliance.id))
      .firstOrNull;
  RunRoom? roomOf(Appliance a, DateTime at) {
    double? costAt(DateTime t) => cost(
        t, t.add(a.programDuration), Duration.zero, shapeOf: a.id);
    final base = costAt(at);
    final wash = a.id == Appliance.dryer.id ? washRun : null;
    final done = wash != null && wash.startUtc.isBefore(at)
        ? washerDoneAt(wash)
        : null;
    return roomAround(a, at,
        asGood: (t) {
          final c = costAt(t);
          return base != null && c != null && c <= base + same;
        },
        earlierOk: (t) =>
            !t.isBefore(all.first.startUtc) &&
            allowed(a, t, t.add(a.programDuration), Duration.zero) &&
            clear(a, t),
        notBeforeUtc: done == null || done.isAfter(at) ? null : done);
  }

  // A timer in steps of two or three hours: the price of the starts one
  // step either way. Before, it was always rounded up, out of the cheap
  // hours, also when the step before cost less. A difference of [same]
  // counts as the least the app shows.
  StepWorth? worthOf(Appliance a, DateTime at) {
    if (!a.longTimerSteps) return null;
    final from = at.subtract(a.timerStep);
    final costs = [
      for (var t = from;
          !t.isAfter(at.add(a.timerStep));
          t = t.add(const Duration(minutes: 15)))
        allowed(a, t, t.add(a.programDuration), Duration.zero) &&
                clear(a, t, exact: true)
            ? cost(t, t.add(a.programDuration), Duration.zero, shapeOf: a.id)
            : null,
    ];
    final most = costs.nonNulls.fold(double.negativeInfinity, max);
    return StepWorth(from, [
      for (final c in costs)
        c == null ? -1 : (most - c) / same * kTooLittleSunKwh,
    ], onPrice: true);
  }

  final byId = {for (final a in todo) a.id: a};
  return [
    for (final r in out)
      CheapRun(r.applianceIds, r.startUtc, r.endUtc,
          overnight: r.overnight,
          nextDay: r.nextDay,
          stepWorth: {
            for (final id in r.applianceIds)
              if (byId[id] case final a?) id: ?worthOf(a, r.startUtc),
          },
          room: {
            for (final id in r.applianceIds)
              if (byId[id] case final a?) id: ?roomOf(a, r.startUtc),
          }),
  ];
}

// r4-m3 (review 4, #44): the user's own all-in price for hourly prices.
// The exchange price alone is no price a customer pays, so the app shows
// money for hourly prices only when the user typed what comes on top
// (taxes and the supplier's markup per kWh, and the VAT), from the bill.

/// The currencies the own formula counts in ([Settings.allInHere]): the
/// exchange prices are in EUR, and Denmark's krone is pegged to it
/// (review 5, §2.18).
const allInCurrencies = {'EUR', 'DKK'};

/// The exchange price per kWh the formula screen's example uses, in [cur]
/// (a round number, not a price of today).
double allInExampleExchange(String cur) => cur == 'DKK' ? 1.0 : 0.10;

/// The largest tax or markup per kWh an own price formula keeps (in EUR
/// or DKK, the currencies it is used in). The screen refuses more, so
/// what it accepts is also what [AllInFormula.fromJson] reads back (core
/// batch, P020-0: 11,5 øre typed as kroner was kept for one session and
/// then lost without a word).
const kAllInMaxPerKwh = 2.0;

/// The user's own price formula: (exchange × [exchangeRate] + grid of the
/// hour + [taxPerKwh] + [markupPerKwh]) × (1 + [vatPercent] / 100), in
/// [currency] per kWh.
///
/// In EUR the rate is 1 and there is no grid part. In Denmark (review 5,
/// §2.18) the exchange price goes to DKK at the ERM II central rate
/// (`kDkkPerEur`, core/dk_grid.dart) and the picked grid company's tariff
/// of the hour ([gridAt], DKK per kWh without VAT) comes on top;
/// [Settings.allInHere] sets both. Only the three typed numbers are
/// stored.
class AllInFormula {
  final double taxPerKwh;
  final double markupPerKwh;
  final double vatPercent;
  final String currency;

  /// [currency] per EUR for the exchange price (1 in EUR).
  final double exchangeRate;

  /// The grid tariff of the hour that holds a UTC moment, in [currency]
  /// per kWh without VAT; null: no grid part. Returns null for an hour it
  /// does not know (then that hour has no price).
  final double? Function(DateTime utc)? gridAt;

  const AllInFormula(
      {required this.taxPerKwh,
      required this.markupPerKwh,
      required this.vatPercent,
      required this.currency,
      this.exchangeRate = 1,
      this.gridAt});

  /// The same typed numbers for a place: with its exchange rate and grid
  /// tariff (Denmark).
  AllInFormula forPlace(
          {required double exchangeRate,
          double? Function(DateTime utc)? gridAt}) =>
      AllInFormula(
          taxPerKwh: taxPerKwh,
          markupPerKwh: markupPerKwh,
          vatPercent: vatPercent,
          currency: currency,
          exchangeRate: exchangeRate,
          gridAt: gridAt);

  /// The price of a kWh at an exchange price of [eurMwh] (EUR per MWh),
  /// without a grid part (an example sum; [perKwhAt] for an hour).
  double perKwh(double eurMwh) => perKwhLocal(eurMwh / 1000 * exchangeRate);

  /// The price of a kWh at an exchange price of [exchangePerKwh] in
  /// [currency] per kWh, without a grid part (the example on the formula
  /// screen).
  double perKwhLocal(double exchangePerKwh) =>
      (exchangePerKwh + taxPerKwh + markupPerKwh) * (1 + vatPercent / 100);

  /// The price of a kWh in the hour that holds [utc] at an exchange price
  /// of [eurMwh], with the grid tariff of that hour; null when [gridAt]
  /// does not know the hour.
  double? perKwhAt(double eurMwh, DateTime utc) {
    final grid = gridAt == null ? 0.0 : gridAt!(utc);
    if (grid == null) return null;
    return (eurMwh / 1000 * exchangeRate + grid + taxPerKwh + markupPerKwh) *
        (1 + vatPercent / 100);
  }

  Map<String, dynamic> toJson() => {
        'c': currency,
        'tax': taxPerKwh,
        'markup': markupPerKwh,
        'vat': vatPercent,
      };

  /// Null for anything else than a whole formula with sane values (VAT
  /// 0–50 %, amounts 0–2 per kWh).
  static AllInFormula? fromJson(Object? j) {
    if (j is! Map || j['c'] is! String) return null;
    double? v(Object? x, double max) =>
        x is num && x.isFinite && x >= 0 && x <= max ? x.toDouble() : null;
    final tax = v(j['tax'], kAllInMaxPerKwh),
        markup = v(j['markup'], kAllInMaxPerKwh);
    final vat = v(j['vat'], 50);
    if (tax == null || markup == null || vat == null) return null;
    return AllInFormula(
        taxPerKwh: tax,
        markupPerKwh: markup,
        vatPercent: vat,
        currency: j['c'] as String);
  }

  @override
  bool operator ==(Object other) =>
      other is AllInFormula &&
      other.taxPerKwh == taxPerKwh &&
      other.markupPerKwh == markupPerKwh &&
      other.vatPercent == vatPercent &&
      other.currency == currency &&
      other.exchangeRate == exchangeRate &&
      identical(other.gridAt, gridAt);

  @override
  int get hashCode => Object.hash(
      taxPerKwh, markupPerKwh, vatPercent, currency, exchangeRate, gridAt);
}

/// The hour of [hours] that holds [utc], or null.
PriceHour? priceHourAt(Iterable<PriceHour> hours, DateTime utc) {
  for (final h in hours) {
    if (!utc.isBefore(h.startUtc) && utc.isBefore(h.endUtc)) return h;
  }
  return null;
}

/// The exchange price at [utc] in [h]: the price of its quarter when the
/// hour holds quarter-hour prices ([PriceHour.steps]), else the hour's
/// mean. A run from 13:30 in an hour at -40/+45/-40/+45 pays -40 and +45,
/// not the 2.5 of the hour.
double priceStepAt(PriceHour h, DateTime utc) {
  final n = h.steps.length;
  if (n < 2) return h.mean;
  final total = h.endUtc.difference(h.startUtc).inMicroseconds;
  if (total <= 0) return h.mean;
  final k = utc.difference(h.startUtc).inMicroseconds * n ~/ total;
  return h.steps[k.clamp(0, n - 1)];
}

/// What a run of [applianceId] from [startUtc] for [length] costs with
/// the own formula [f]: its [kwh], each piece at the all-in price of its
/// hour ([AllInFormula.perKwhAt]: in Denmark with the grid tariff of
/// that hour). Null when an hour of the run has no price.
double? allInRunCost(String applianceId, DateTime startUtc, Duration length,
    double kwh, Iterable<PriceHour> hours, AllInFormula f) {
  final p = runPrice(applianceId, startUtc, length, (u) {
    final h = priceHourAt(hours, u);
    return h == null ? null : f.perKwhAt(priceStepAt(h, u), u);
  });
  return p == null ? null : p * kwh;
}

/// The mean all-in price of [hours] with [f] (every hour counts the
/// same, or as much as [weight] says), or null without hours (an hour
/// without a grid tariff is left out).
double? allInMean(Iterable<PriceHour> hours, AllInFormula f,
    {num Function(PriceHour h)? weight}) {
  var sum = 0.0;
  var n = 0.0;
  for (final h in hours) {
    final w = weight == null ? 1 : weight(h);
    if (w <= 0) continue;
    // Per quarter when the hour has quarter-hour prices: the mean of
    // what each quarter costs, not the cost of the hour's mean.
    final parts = priceSteps([h]);
    for (final q in parts) {
      final v = f.perKwhAt(q.mean, q.startUtc);
      if (v == null) continue;
      sum += v * w / parts.length;
      n += w / parts.length;
    }
  }
  return n == 0 ? null : sum / n;
}

/// How many minutes of [startUtc, endUtc) lie in [h] (0 when none).
int runOverlapMinutes(PriceHour h, DateTime startUtc, DateTime endUtc) {
  final from = h.startUtc.isAfter(startUtc) ? h.startUtc : startUtc;
  final to = h.endUtc.isBefore(endUtc) ? h.endUtc : endUtc;
  return to.isAfter(from) ? to.difference(from).inMinutes : 0;
}

/// R3-C (review 6, §1.11, E-11; Germany and Denmark): what a kWh used at
/// home is worth more than one fed in, for a home that is paid per hour
/// for what it feeds in: the own all-in price of the hour ([f]) minus the
/// exchange price of that hour (what the kWh fed in brings, before any
/// fee of the supplier, which the app does not know), averaged over the
/// hours of [hours] that overlap [fromUtc, toUtc) (the day's sun window;
/// an hour only partly in it, at its edge, counts whole; without a window:
/// all hours; open points 16 Nov, L9: this said "start in"). In [AllInFormula.currency] per kWh. Null
/// without such hours or when an hour has no price.
///
/// R11B (review 11, #14): with [ordinaryFromUtc] and [ordinaryToUtc] (an
/// ordinary moment, 07:00–22:00, as the battery's saving counts it,
/// `kBatteryOrdinaryStep`) the run without the app would have bought at
/// the mean all-in price of those hours, not in the same sunny hour; and
/// with [sunKw] (the roof's power in an hour) the exchange price of the
/// sunny hours weighs as much as the sun that is fed in then.
///
/// EIGEN-PRIJS: with [exchangeHours] (the zone's exchange prices, EUR per
/// MWh) the hours of [hours] hold the user's own all-in price (Tibber),
/// not an exchange price: what goes back then follows the exchange price
/// of the zone hour that holds each hour's start; an hour without one
/// makes the gap unknown (null).
double? hourlyGapOf(Iterable<PriceHour> hours, AllInFormula f,
    {DateTime? fromUtc,
    DateTime? toUtc,
    DateTime? ordinaryFromUtc,
    DateTime? ordinaryToUtc,
    double Function(PriceHour h)? sunKw,
    Iterable<PriceHour>? exchangeHours}) {
  final ex = exchangeHours?.toList();
  // The exchange price (EUR per MWh) of the hour [h]: its own mean, or
  // the zone hour that holds its start.
  double? exchangeOf(PriceHour h) {
    if (ex == null) return h.mean;
    for (final e in ex) {
      if (!h.startUtc.isBefore(e.startUtc) && h.startUtc.isBefore(e.endUtc)) {
        return e.mean;
      }
    }
    return null;
  }

  final inWindow = fromUtc != null && toUtc != null;
  bool inSun(PriceHour h) =>
      !inWindow ||
      !(h.endUtc.isAfter(toUtc) && !h.startUtc.isBefore(toUtc) ||
          !h.endUtc.isAfter(fromUtc));
  if (ordinaryFromUtc != null && ordinaryToUtc != null) {
    var buySum = 0.0;
    var buyN = 0;
    var exSum = 0.0;
    var w = 0.0;
    for (final h in hours) {
      if (!h.startUtc.isBefore(ordinaryFromUtc) &&
          h.startUtc.isBefore(ordinaryToUtc)) {
        final buy = f.perKwhAt(h.mean, h.startUtc);
        if (buy == null) return null;
        buySum += buy;
        buyN++;
      }
      if (inSun(h)) {
        final weight = sunKw == null ? 1.0 : max(0.0, sunKw(h));
        final e = exchangeOf(h);
        if (e == null) return null;
        exSum += weight * e / 1000 * f.exchangeRate;
        w += weight;
      }
    }
    if (buyN == 0 || w <= 0) return null;
    return buySum / buyN - exSum / w;
  }
  var sum = 0.0;
  var n = 0;
  for (final h in hours) {
    if (!inSun(h)) continue;
    final buy = f.perKwhAt(h.mean, h.startUtc);
    final e = exchangeOf(h);
    if (buy == null || e == null) return null;
    sum += buy - e / 1000 * f.exchangeRate;
    n++;
  }
  return n == 0 ? null : sum / n;
}
