import 'place_clock.dart';
import 'outage_windows.dart';
import 'price_advice.dart'
    show CheapRun, PriceHour, PriceRank, kFlatDaySpread;
import 'tariff.dart' show TariffSchedule, tariffQuarters;
import '../config.dart' show gridVoltsByCountryEnabled;
import '../ui/latin_digits.dart' show latinDigits;
import 'flex_load.dart' show kEvKwPerAmpPhase, kEvMinAmps, evVoltsPerPhase;

/// The electric car in the cheap hours, also without panels (top 10,
/// number 8 in internal notes §4.8). The app only
/// advises a time; the user sets it in the car's app or on the charger.
/// No amount: kWh only when the user said how much the car charges.

/// Charging power of a charger with [phases] phases at [amps] per phase,
/// in kW, at [evPhaseVolts] for the town's country code [cc]. [maxAmps]:
/// the charger's own setting when [amps] is a lower current advised on it.
double evChargeKw(int phases, int amps, {String? cc, int? maxAmps}) =>
    evPhaseVolts(cc, phases, amps, maxAmps: maxAmps) / 1000 * phases * amps;

/// The voltage one phase of a home charger gets, in V. In the United
/// States homes have 120/240 V split-phase service: Level 1 charges from
/// a 120 V plug (about 1.9 kW, so up to 16 A), Level 2 at 240 V
/// (source: U.S. DOE Alternative Fuels Data Center, "Developing
/// Infrastructure to Charge Electric Vehicles",
/// https://afdc.energy.gov/fuels/electricity-stations, checked
/// 2026-12-04). Elsewhere 230 V.
///
/// Only with [gridVoltsByCountryEnabled] (config.dart, kGridVoltsByCountry);
/// off, 230 V everywhere, as before. Without [cc] the voltage of the
/// settings' country ([useEvGridOf] in core/flex_load.dart) counts, so the
/// two places that count a charger's power agree.
///
/// The charger decides, not the current set on it: a Level 2 charger
/// ([maxAmps] above 16 A) turned down to 11 A still charges at 240 V.
double evPhaseVolts(String? cc, int phases, int amps, {int? maxAmps}) {
  if (!gridVoltsByCountryEnabled) return 230;
  if (cc == null) return kEvKwPerAmpPhase * 1000;
  if (phases != 1) return 230;
  if (cc == 'US' && (maxAmps ?? amps) <= 16) return 120;
  return evVoltsPerPhase(cc);
}

/// The currents Settings offers, in A: the limits chargers and cables are
/// often set to; in the United States also 40 and 48 A (Level 2 runs at
/// 40 to 80 A, same source as [evPhaseVolts]).
List<int> evAmpChoices(String? cc) => [
      6, 8, 10, 13, 16, 20, 25, 32,
      if (cc == 'US') ...[40, 48],
    ];

/// Whether a lower charging current than [amps] can be chosen at the place.
bool lowerAmpsThan(int amps, String? cc) =>
    evAmpChoices(cc).any((a) => a < amps);

/// The highest current Settings keeps (see [evAmpChoices]).
const kEvMaxAmps = 48;

/// Share of the power from the grid that ends up in the battery when
/// charging on AC (charger and on-board losses, usually 10-15 %). The
/// kWh the user enters come from the car's app: energy in the battery.
const evChargeEfficiency = 0.9;

/// How long charging [kwh] into the battery takes at [kw] from the grid,
/// with [evChargeEfficiency], in whole quarters (rounded up).
Duration evChargeTime(double kwh, double kw) {
  if (kw <= 0 || kwh <= 0) return Duration.zero;
  final quarters = (kwh / (kw * evChargeEfficiency) * 4 - 1e-9).ceil();
  return Duration(minutes: quarters * 15);
}

/// The kWh that charging for [time] at [kw] from the grid puts into the
/// battery, with [evChargeEfficiency]: the opposite of [evChargeTime].
double evKwhIn(Duration time, double kw) => time <= Duration.zero || kw <= 0
    ? 0
    : time.inMinutes / 60 * kw * evChargeEfficiency;

/// The kWh that fit, as the "te kort" line shows them: rounded down and
/// below the [kwh] asked (9.9 of 10 is not "ca. 10"), not under 0.
double evFitsShown(double fits, double kwh) {
  final v = fits.floorToDouble();
  final cap = kwh - 1;
  return (v < cap ? v : cap).clamp(0, double.infinity).toDouble();
}

/// The choices for "Hoeveel laad je meestal?" in kWh (Settings): from a
/// plug-in hybrid or a short trip (5) to a large battery (80). Settings
/// keeps any value from 1 to 200.
const evKwhChoices = [5, 10, 20, 30, 40, 50, 60, 80];

/// [kEvKwhFreeInput]: the kWh typed in the free field, whole and kept
/// within what Settings keeps (1 to 200); null when it is no number.
/// Review-N1935: a negative number is no amount either (null, as with km),
/// not a silent 1 kWh; 0 still becomes 1 (Review-N1938, by choice).
int? evKwhFromText(String text) {
  // Group S (round 4): "45 kWh" pasted along counts; "1e3" is no number
  // (it read as 1000, so 200 kWh).
  final v = evKmNumber(text, whole: false);
  if (v == null || v < 0) return null;
  return v.round().clamp(1, 200);
}

/// Group S (round 4): a number in the car's fields as typed: other
/// digits as 0–9, a unit after it ("120 km", "18 kWh/100 km", "45 kWh")
/// left out, a decimal comma or point. With [whole] (kilometres, a whole
/// number) "1.200" and "1,200" are thousands: "1.200 km" counted as 1,2
/// km. Null when it is no number (also "1e3").
double? evKmNumber(String text, {bool whole = true}) {
  var t = latinDigits(text).replaceAll(RegExp(r'[\s\u00A0\u202F]'), '');
  t = t.replaceFirst(RegExp(r'[a-zA-Z/]+(/?100[a-zA-Z]*)?$'), '');
  if (whole && RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(t)) {
    t = t.replaceAll(RegExp('[.,]'), '');
  }
  t = t.replaceAll(',', '.');
  if (!RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$').hasMatch(t)) return null;
  final v = double.tryParse(t);
  return v != null && v.isFinite ? v : null;
}

/// Afgewezen 1352 (18 Dec 2026): the kWh of [km] kilometres at the car's
/// own use of [per100] kWh per 100 km (as its screen shows it), 1 to 200;
/// null when either is not a positive number. No assumed use.
int? evKwhFromKm(String km, String per100) {
  final k = evKmNumber(km), c = evKmNumber(per100, whole: false);
  if (k == null || c == null) return null;
  if (k <= 0 || c <= 0 || c > 100) return null;
  return (k * c / 100).round().clamp(1, 200);
}

/// The moment the car must be full: the coming [readyHour]:00 on the
/// town's clock at least a quarter after the next quarter from [nowUtc] (late at night the same
/// morning, otherwise the next one); with [minute] ([kEvReadyQuarter])
/// at [readyHour]:[minute].
///
/// u1price (C17): [need] no longer moves it on. Before, a charge of up to
/// twelve hours that did not fit before the coming morning went to the
/// morning after (at 21:00 with 11 hours: two mornings ahead, past the
/// hourly prices, or a window past the hour the car must be full). Now
/// the coming morning stays and [evCheapAdvice] says the time is too
/// short ([EvCheapAdvice.tooShort]).
DateTime evReadyBy(DateTime nowUtc, int readyHour, {int minute = 0}) {
  final wall = placeTime(nowUtc);
  // Within the hour the time of today still counts (not silently the same
  // time tomorrow); [evCheapAdvice] then says the time is too short.
  final start = _nextQuarter(nowUtc);
  for (var d = 0; d < 3; d++) {
    final at =
        placeDateUtc(
        wall.year, wall.month, wall.day + d, readyHour, minute);
    if (at.isAfter(start)) return at;
  }
  return placeDateUtc(wall.year, wall.month, wall.day + 3, readyHour, minute);
}

/// A window to charge in.
class EvCheapAdvice {
  final DateTime fromUtc;
  final DateTime toUtc;

  /// Less time until the car must be full than charging needs: the whole
  /// time left is advised.
  final bool tooShort;
  const EvCheapAdvice(
      {required this.fromUtc, required this.toUtc, this.tooShort = false});
}

/// Whether the window [a] holds hours dearer than its cheapest one: with
/// fixed cheap hours ([evTariffSlots]) the charge does not fit in them.
bool evPartDear(List<PriceHour> slots, EvCheapAdvice a) {
  final costs = [
    for (final p in slots)
      if (p.startUtc.isBefore(a.toUtc) && p.endUtc.isAfter(a.fromUtc)) p.cost
  ];
  return costs.isNotEmpty &&
      costs.reduce((x, y) => x > y ? x : y) >
          costs.reduce((x, y) => x < y ? x : y) + 1e-9;
}

/// From this length on a window of one low price that starts now is no
/// moment to pick: "from 09:00 to 07:00" reads as a mistake.
const kEvAllAlongFrom = Duration(hours: 12);

/// Whether the window [a] is simply all the time left until [readyByUtc],
/// at one price and at least [kEvAllAlongFrom] long: a weekend or holiday
/// that is cheap all day on fixed hours.
bool evCheapAllAlong(List<PriceHour> slots, EvCheapAdvice a,
        {required DateTime nowUtc, required DateTime readyByUtc}) =>
    !a.tooShort &&
    !a.fromUtc.isAfter(_nextQuarter(nowUtc)) &&
    !a.toUtc.isBefore(readyByUtc) &&
    a.toUtc.difference(a.fromUtc) >= kEvAllAlongFrom &&
    !evPartDear(slots, a);

/// Why there is no window ([evCheapAdvice] returned null).
enum EvNoAdvice {
  /// Every hour costs the same: the time makes no difference.
  flat,

  /// The prices do not reach the moment the car must be full yet (hourly
  /// prices for tomorrow come out in the afternoon).
  noPricesYet,

  /// The prices reach that moment but miss an hour on the way: no window
  /// across it, and no promise that prices come later.
  gap,
}

/// The cheapest window to charge from [nowUtc] until [readyByUtc] on
/// [slots] (consecutive moments with a [PriceHour.cost]; quarters of fixed
/// hours, or hourly prices).
///
/// With [need] (from the kWh the user entered): the cheapest stretch of
/// that length; of equal ones the earliest, so a later hour is a margin.
/// Without: the longest cheap stretch around a cheapest moment ("van 23:00
/// tot 07:00"). Null when the time makes no difference or the prices do
/// not reach [readyByUtc] ([evNoAdviceReason]).
///
/// [off]: the hours without power on a schedule. The window then lies
/// between them: the cheapest stretch free of them that is long enough,
/// or the longest one, [EvCheapAdvice.tooShort].
EvCheapAdvice? evCheapAdvice({
  required List<PriceHour> slots,
  required DateTime nowUtc,
  required DateTime readyByUtc,
  Duration? need,
  Iterable<CheapRun> avoid = const [],
  OutageWindows? off,
}) {
  final plain = _evCheap(
      slots: slots,
      nowUtc: nowUtc,
      readyByUtc: readyByUtc,
      need: need,
      avoid: avoid);
  if (plain == null ||
      off == null ||
      !off.touches(plain.fromUtc, plain.toUtc)) {
    return plain;
  }
  final q = _quarters(slots, nowUtc, readyByUtc)!;
  const weight = 1e6;
  bool overRun(PriceHour p) => avoid.any(
      (r) => r.startUtc.isBefore(p.endUtc) && r.endUtc.isAfter(p.startUtc));
  final n = need == null || need <= Duration.zero
      ? null
      : (need.inMinutes / 15).ceil();
  double costOf(PriceHour p) => p.cost + (p.tariffPeak ? weight : 0);
  // Without [need]: only the quarters at the lowest price or ranked cheap.
  final open = [for (final p in q) !off.touches(p.startUtc, p.endUtc)];
  final lo = [
    for (var i = 0; i < q.length; i++)
      if (open[i]) costOf(q[i])
  ].fold(double.infinity, (double a, b) => a < b ? a : b);
  bool good(int i) =>
      open[i] &&
      (n != null ||
          costOf(q[i]) <= lo + 1e-9 ||
          (q[i].rank == PriceRank.cheap && !q[i].tariffPeak));
  int? at, len, longAt, longLen;
  var best = double.infinity;
  for (var i = 0; i < q.length;) {
    if (!good(i)) {
      i++;
      continue;
    }
    var j = i;
    while (j < q.length && good(j)) {
      j++;
    }
    if (longLen == null || j - i > longLen) {
      longAt = i;
      longLen = j - i;
    }
    if (n != null) {
      for (var k = i; k + n <= j; k++) {
        var sum = 0.0;
        for (var m = k; m < k + n; m++) {
          // Beside the appliances only when it costs the same.
          sum += costOf(q[m]) + (overRun(q[m]) ? 1e-6 : 0);
        }
        if (sum < best - 1e-9) {
          best = sum;
          at = k;
          len = n;
        }
      }
    }
    i = j;
  }
  if (longAt == null) return null;
  final from = at ?? longAt, count = len ?? longLen!;
  return EvCheapAdvice(
      fromUtc: q[from].startUtc,
      toUtc: q[from + count - 1].endUtc,
      tooShort: n != null && at == null);
}

EvCheapAdvice? _evCheap({
  required List<PriceHour> slots,
  required DateTime nowUtc,
  required DateTime readyByUtc,
  required Duration? need,
  required Iterable<CheapRun> avoid,
}) {
  final q = _quarters(slots, nowUtc, readyByUtc);
  if (q == null || q.isEmpty) return null;
  if (_flat(slots, nowUtc)) return null;
  // u2price (D24): hours that are dear only by Denmark's grid tariff
  // ([PriceHour.tariffPeak], 17–21) do not show in [PriceHour.cost]; the
  // appliances never go there, so neither does the car: such a quarter
  // weighs as dearer than any other, and is used only when nothing else
  // is left.
  const weight = 1e6;
  final costs = [for (final p in q) p.cost + (p.tariffPeak ? weight : 0)];
  final lo = costs.reduce((a, b) => a < b ? a : b);
  if (need != null && need > Duration.zero) {
    final n = (need.inMinutes / 15).ceil();
    if (n >= q.length) {
      // Exactly as long as charging takes is just enough, not too short.
      // Too short: start now, not at the next quarter; the minutes left
      // of this one count too.
      return EvCheapAdvice(
          fromUtc: n > q.length && nowUtc.isBefore(q.first.startUtc)
              ? nowUtc
              : q.first.startUtc,
          toUtc: q.last.endUtc,
          tooShort: n > q.length);
    }
    if (_sameUntilReady(q)) return null;
    int cheapest(List<double> c) {
      var sum = 0.0;
      for (var i = 0; i < n; i++) {
        sum += c[i];
      }
      var best = sum, bestI = 0;
      for (var i = n; i < q.length; i++) {
        sum += c[i] - c[i - n];
        if (sum < best - 1e-9) {
          best = sum;
          bestI = i - n + 1;
        }
      }
      return bestI;
    }

    var bestI = cheapest(costs);
    // The runs of the appliances on the price ([avoid]): a window next to
    // them, so "start after your appliances" is not needed, but only when
    // it costs no more than the plain window; otherwise the plain one,
    // and the card says to start after the appliances.
    if (avoid.isNotEmpty) {
      bool overRun(PriceHour p) => avoid.any(
          (r) => r.startUtc.isBefore(p.endUtc) && r.endUtc.isAfter(p.startUtc));
      final alt = cheapest([
        for (var i = 0; i < q.length; i++)
          costs[i] + (overRun(q[i]) ? weight : 0)
      ]);
      double sum(int from) =>
          costs.sublist(from, from + n).reduce((a, b) => a + b);
      if (sum(alt) <= sum(bestI) + 1e-9) bestI = alt;
    }
    return EvCheapAdvice(
        fromUtc: q[bestI].startUtc, toUtc: q[bestI + n - 1].endUtc);
  }
  if (_sameUntilReady(q)) return null;
  // The cheapest moment, and the stretch around it that is cheap too: the
  // same price (fixed hours), or ranked cheap (hourly prices). With more
  // stretches at that same price the longest: how long charging takes is
  // not known, and the last half hour of today's cheap hours is no
  // advice when tonight's cost the same.
  var at = 0, longest = 0;
  for (var i = 0; i < q.length; i++) {
    if (costs[i] > lo + 1e-9) continue;
    var j = i;
    while (j < q.length && costs[j] <= lo + 1e-9) {
      j++;
    }
    if (j - i > longest) {
      longest = j - i;
      at = i;
    }
    i = j;
  }
  // u2price (D24): apart from the grid tariff's dear hours the rest is
  // flat ([_flatApart]): the longest stretch outside them, not a time
  // picked from price noise.
  final apart = _flatApart(q);
  if (apart) {
    var bestLen = 0;
    for (var i = 0; i < q.length;) {
      if (q[i].tariffPeak) {
        i++;
        continue;
      }
      var j = i;
      while (j < q.length && !q[j].tariffPeak) {
        j++;
      }
      if (j - i > bestLen) {
        bestLen = j - i;
        at = i;
      }
      i = j;
    }
  }
  // Every quarter in the grid tariff's dear hours: the window on cost alone.
  final anyOffPeak = q.any((p) => !p.tariffPeak);
  bool cheap(int i) =>
      (!anyOffPeak || !q[i].tariffPeak) &&
      (apart ||
          costs[i] <= lo + 1e-9 ||
          (q[i].rank == PriceRank.cheap && q[at].rank == PriceRank.cheap));
  var from = at, to = at;
  while (from > 0 && cheap(from - 1)) {
    from--;
  }
  while (to < q.length - 1 && cheap(to + 1)) {
    to++;
  }
  return EvCheapAdvice(fromUtc: q[from].startUtc, toUtc: q[to].endUtc);
}

/// Until the car must be full every moment costs the same and none is
/// cheap (the free hours of today are over, tomorrow's come too late): no
/// moment is "the cheapest" then.
bool _sameUntilReady(List<PriceHour> q) =>
    q.every((p) =>
        p.rank != PriceRank.cheap &&
        !p.tariffPeak &&
        (p.cost - q.first.cost).abs() < 1e-9);

/// Every moment still to come costs the same: the time makes no
/// difference. (Not only until the car must be full: a night that is cheap
/// all through is still worth charging in.)
///
/// u2price (D24): the one flat-day rule of the appliances
/// ([priceDayFlat], [kFlatDaySpread]): hours that differ only by price
/// noise are all ranked "normal" ([rankHours]); then the time makes no
/// difference for the car either. Never while a dear hour of the grid
/// tariff ([PriceHour.tariffPeak]) is still to come: that one does make
/// a difference.
bool _flat(List<PriceHour> slots, DateTime nowUtc) {
  final left = [
    for (final s in slots)
      if (s.endUtc.isAfter(nowUtc)) s
  ];
  if (left.isEmpty) return true;
  if (left.any((s) => s.tariffPeak)) return false;
  final lo = left.map((s) => s.cost).reduce((a, b) => a < b ? a : b);
  final hi = left.map((s) => s.cost).reduce((a, b) => a > b ? a : b);
  if (hi - lo < 1e-9) return true;
  // Hourly prices: every hour "normal" and the whole stretch (also over
  // two days) within the spread.
  return left.every((s) => s.rank == PriceRank.normal) &&
      hi - lo < kFlatDaySpread * left.first.spreadScale;
}

/// The quarters outside the grid tariff's dear hours are all "normal"
/// (a flat day, apart from 17–21).
bool _flatApart(List<PriceHour> q) =>
    q.any((s) => s.tariffPeak) &&
    q.any((s) => !s.tariffPeak) &&
    q.where((s) => !s.tariffPeak).every((s) => s.rank == PriceRank.normal);

/// Why [evCheapAdvice] gave nothing for the same input.
EvNoAdvice evNoAdviceReason({
  required List<PriceHour> slots,
  required DateTime nowUtc,
  required DateTime readyByUtc,
}) {
  if (_quarters(slots, nowUtc, readyByUtc) != null) return EvNoAdvice.flat;
  if (slots.isEmpty) return EvNoAdvice.noPricesYet;
  final last =
      slots.map((s) => s.endUtc).reduce((a, b) => a.isAfter(b) ? a : b);
  final first =
      slots.map((s) => s.startUtc).reduce((a, b) => a.isBefore(b) ? a : b);
  if (last.isBefore(readyByUtc) || first.isAfter(_nextQuarter(nowUtc))) {
    return EvNoAdvice.noPricesYet;
  }
  return EvNoAdvice.gap;
}

/// Core batch (P021-0): with a capacity tariff (the month's highest
/// quarter hour costs money, as in Flanders) the car charged at full
/// power in the shortest cheap stretch makes that peak. When the
/// cheapest window ([evCheapAdvice] for [kwh] at [phases] x [maxAmps])
/// lies in a stretch of one price, the whole stretch costs the same, so
/// the car can charge there slowly: the stretch, and the lowest current
/// per phase that still charges [kwh] in it, with a tenth margin (at least [kEvMinAmps]).
/// Null when that is not lower than [maxAmps], the window is not of one
/// price (hourly prices), or there is no window.
({EvCheapAdvice window, int amps})? evSlowCharge({
  required List<PriceHour> slots,
  required DateTime nowUtc,
  required DateTime readyByUtc,
  required double kwh,
  required int phases,
  required int maxAmps,
  String? cc,
  int minAmps = kEvMinAmps,
  OutageWindows? off,
}) {
  if (minAmps < kEvMinAmps) minAmps = kEvMinAmps;
  if (kwh <= 0 || phases <= 0 || maxAmps <= minAmps) return null;
  final fast = evCheapAdvice(
      off: off,
      slots: slots,
      nowUtc: nowUtc,
      readyByUtc: readyByUtc,
      need: evChargeTime(kwh, evChargeKw(phases, maxAmps, cc: cc)));
  if (fast == null || fast.tooShort) return null;
  final q = _quarters(slots, nowUtc, readyByUtc);
  if (q == null) return null;
  var i = q.indexWhere((p) => p.startUtc == fast.fromUtc);
  var j = q.lastIndexWhere((p) => p.endUtc == fast.toUtc);
  if (i < 0 || j < i) return null;
  final price = q[i].cost;
  bool same(PriceHour p) =>
      !p.tariffPeak &&
      (p.cost - price).abs() < 1e-9 &&
      !(off?.touches(p.startUtc, p.endUtc) ?? false);
  for (var k = i; k <= j; k++) {
    if (!same(q[k])) return null;
  }
  while (i > 0 && same(q[i - 1])) {
    i--;
  }
  while (j < q.length - 1 && same(q[j + 1])) {
    j++;
  }
  final hours = q[j].endUtc.difference(q[i].startUtc).inMinutes / 60;
  if (hours <= 0) return null;
  // A tenth extra as margin on top of [evChargeEfficiency]: losses
  // (relatively large at 6-8 A), a lower grid voltage, plugging in a little
  // late and the car slowing down near full; the fast advice keeps a later
  // hour as margin for the same reason. The voltage is that of the advised
  // current ([evPhaseVolts]: 120 V up to 16 A in the United States), the
  // careful side here; a lower voltage asks a higher current.
  final volts = evPhaseVolts(cc, phases, maxAmps);
  var amps = (kwh / evChargeEfficiency * 1.1 / hours / (volts / 1000 * phases))
      .ceil()
      .clamp(minAmps, maxAmps);
  final window = Duration(minutes: (hours * 60).round());
  while (amps < maxAmps &&
      evKwhIn(window, evChargeKw(phases, amps, cc: cc)) < kwh * 1.1) {
    amps++;
  }
  if (amps >= maxAmps) return null;
  return (
    window: EvCheapAdvice(fromUtc: q[i].startUtc, toUtc: q[j].endUtc),
    amps: amps
  );
}

/// [slots] cut into quarters from the next quarter after [nowUtc] until
/// [readyByUtc]; null when the slots do not reach [readyByUtc].
List<PriceHour>? _quarters(
    List<PriceHour> slots, DateTime nowUtc, DateTime readyByUtc) {
  if (slots.isEmpty) return null;
  final last = slots
      .map((s) => s.endUtc)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  if (last.isBefore(readyByUtc)) return null;
  const quarter = Duration(minutes: 15);
  final start = _nextQuarter(nowUtc);
  // The prices do not begin at now (today's are missing): not "too short"
  // on what is left, but no prices yet.
  final first = slots
      .map((s) => s.startUtc)
      .reduce((a, b) => a.isBefore(b) ? a : b);
  if (first.isAfter(start)) return null;
  final out = <PriceHour>[];
  for (final s in slots) {
    for (var u = s.startUtc; u.isBefore(s.endUtc); u = u.add(quarter)) {
      final end = u.add(quarter);
      if (u.isBefore(start) || end.isAfter(readyByUtc)) continue;
      out.add(PriceHour(
          startUtc: u,
          endUtc: end,
          mean: s.mean,
          rank: s.rank,
          costValue: s.costValue,
          tariffPeak: s.tariffPeak,
          spreadScale: s.spreadScale,
          est: s.est));
    }
  }
  out.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  // A gap in the slots (a missing hour): no window across it.
  for (var k = 1; k < out.length; k++) {
    if (out[k].startUtc != out[k - 1].endUtc) return null;
  }
  return out;
}

DateTime _nextQuarter(DateTime utc) {
  final ms = utc.millisecondsSinceEpoch;
  const q = 15 * 60 * 1000;
  final up = (ms + q - 1) ~/ q * q;
  return DateTime.fromMillisecondsSinceEpoch(up, isUtc: true);
}

/// The quarters of fixed cheap hours from [nowUtc]'s day on, for four
/// days: enough to reach any [evReadyBy] (at most three days on).
List<PriceHour> evTariffSlots(TariffSchedule t, DateTime nowUtc) {
  final w = placeTime(nowUtc);
  return [
    for (var d = 0; d < 4; d++)
      ...tariffQuarters(t, DateTime(w.year, w.month, w.day + d)),
  ];
}

/// R6-C (review 6, §1.10): whether the charging window [a] and a run on
/// the price ([runs], the plan's cheapest moments) lie in the same hours:
/// then the card says to charge after the other appliances, not at the
/// same time.
bool evOverlapsRuns(EvCheapAdvice a, Iterable<CheapRun> runs) => runs.any(
    (r) => r.startUtc.isBefore(a.toUtc) && r.endUtc.isAfter(a.fromUtc));
