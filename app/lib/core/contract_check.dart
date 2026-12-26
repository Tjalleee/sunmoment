import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show contractCheckAllEnabled, contractCheckBigLoadsEnabled, kExportYearMoney;
import '../data/savings.dart'
    show NoMoney, OwnTariff, SavingsChoice, currencyDecimals, zoneNettingHere;
import '../data/settings.dart';
import '../data/shift_log.dart';
import 'appliance_spec.dart';
import 'place_clock.dart';
import 'run_shape.dart';
import 'tariff.dart';
import '../feedback/error_log.dart';

/// "Past je contract bij je?" (internal notes §7): once
/// a month, in the overview, what last month's logged runs of the washing
/// machine, dishwasher and dryer cost with the user's cheap and dear hours,
/// and what they would have cost at the one price the user typed to
/// compare. Only with the user's own prices; no supplier, no advice to
/// switch; only these appliances (the rest of the household's power is not
/// known to the app).
class ContractCheck {
  /// Runs counted (last month, with a start time).
  final int runs;

  /// What they cost with the own hours and prices, in [currency].
  final double own;

  /// What they would have cost at the one price.
  final double single;
  final String currency;

  /// The runs' kWh in all, and the one price compared with ("Zo rekenen
  /// we").
  final double kwh;
  final double singlePrice;

  /// The day the runs are counted from when the contract changed during
  /// that month ([Settings.contractSince]); null: the whole month.
  final DateTime? since;
  const ContractCheck(this.runs, this.own, this.single, this.currency,
      {this.kwh = 0, this.singlePrice = 0, this.since});

  /// The two sums differ by less than a twentieth of a cent per kWh, as
  /// the price comparison's "about the same" (S.vergelijkGelijk): no
  /// verdict either way on a difference that small.
  ///
  /// Group AO (round 7): or by less than the smallest amount the card
  /// writes in [currency] (half a cent; half a yen or forint, which have
  /// no cents): "¥ 1.240" against "¥ 1.240" with "the one price is
  /// cheaper" said nothing true.
  bool get aboutEqual {
    final d = (single - own).abs();
    return d < 0.0005 * kwh || d < 0.5 / pow(10, currencyDecimals(currency));
  }

  /// The one price would have been cheaper.
  bool get singleCheaper => !aboutEqual && single < own;
}

/// Whether the check speaks for [applianceId] (its text names them;
/// [ApplianceSpec.inContractCheck]).
bool inContractCheck(String applianceId) =>
    ApplianceSpec.of(applianceId)?.inContractCheck ?? false;

/// Whether the card says a home battery or a heat pump is not in the sum
/// ([contractCheckBigLoadsEnabled]): neither has logged hours, and either
/// can move far more kWh than the three appliances counted.
bool contractCheckNamesBigLoads(Settings s) =>
    contractCheckBigLoadsEnabled &&
    (s.battery.hasHome || (s.heatPumpKw != null && !s.heatPumpNone));

/// Fewer runs than this say too little (own choice, no source).
const contractCheckMinRuns = 3;

/// The check for the month before [today] (a local date), or null: not a
/// contract with cheap hours, prices missing (each period's own price and
/// the one price to compare), fewer than [contractCheckMinRuns] runs with a
/// start time (since the contract changed, [Settings.contractSince]), or a
/// run in an hour without a price. With [minRuns] lower (the hint "x of
/// [contractCheckMinRuns] runs" on the card's place), the same check with
/// fewer runs.
ContractCheck? contractCheck(Settings s, ShiftLog log, DateTime today,
    {int minRuns = contractCheckMinRuns}) {
  final c = s.contract;
  final cur = s.currency;
  if (c == null || cur == null || c.currency != cur) return null;
  if (c.kind != ContractKind.timeOfUse || s.dynamicContract) return null;
  final single = c.price;
  final t = s.tariffSchedule;
  if (single == null || t == null || t.isDkGrid) return null;
  // Free hours (Solar Sharer, Midday Power Saver: a price of 0 in the
  // rule book): the one price is its price outside the free hours. Other
  // time-of-use presets (also in Australia) are checked as usual.
  if (t.preset?.rule?.prices.any((p) => p.price == 0) ?? false) return null;
  var first = DateTime(today.year, today.month - 1, 1);
  final last = DateTime(today.year, today.month, 0);
  // SLOT-LOGICA-2 (group N, angle 136): after a switch in that month only
  // the runs since ([Settings.contractSince]): the ones before were made
  // on other hours, and counted at the new ones they said nothing. A
  // switch after that month: no runs left, so no check this time.
  final since = DateTime.tryParse(s.contractSince ?? '');
  DateTime? from;
  if (since != null && since.isAfter(first)) {
    first = from = DateTime(since.year, since.month, since.day);
  }
  if (first.isAfter(last)) return null;
  final lengths = {for (final a in s.toAppliances()) a.id: a.programDuration};
  var own = 0.0, one = 0.0, n = 0, kwh = 0.0;
  for (final e in log.between(first, last)) {
    if (!e.isRun || !inContractCheck(e.id)) continue;
    // The moment itself: a night run after midnight is on the next day.
    final startUtc = e.startAt;
    // The length logged with the run, else the one in the settings now.
    final logged = e.minutes;
    final length =
        logged != null ? Duration(minutes: logged) : lengths[e.id];
    if (startUtc == null || length == null) continue;
    // a25fix3 (time-1): fields only ([placeFields], as tariffQuarters).
    final p = runPrice(
        e.id, startUtc, length, (u) => t.priceAt(placeFields(u)));
    if (p == null) return null;
    own += e.kwh * p;
    one += e.kwh * single;
    kwh += e.kwh;
    n++;
  }
  if (n < minRuns) return null;
  return ContractCheck(n, own, one, cur,
      kwh: kwh, singlePrice: single, since: from);
}

/// Round C1 (A8): whether [contractCheck] cannot count for this contract
/// by design, not for want of a price or of runs: cheap hours together
/// with hourly prices, Danish grid tariffs (only the grid part has a
/// price per hour) and free hours (Solar Sharer, Midday Power Saver).
/// The card then says so in one line ([Strings.contractCheckKanNiet]),
/// without an amount.
bool contractCheckCannot(Settings s) {
  final c = s.contract;
  if (c == null || c.kind != ContractKind.timeOfUse) return false;
  if (s.dynamicContract) return true;
  final t = s.tariffSchedule;
  if (t == null) return false;
  if (t.isDkGrid) return true;
  return t.preset?.rule?.prices.any((p) => p.price == 0) ?? false;
}

// "Past je contract bij je?" for one price all day and for hourly prices
// (review-4 #2): no logged runs to count there, so the check compares
// prices only, and only with numbers the user typed. No supplier, no
// advice to switch, no own guess of how much power is used when.

/// Which comparison a home gets, or null: none (off-grid, cheap hours of
/// its own: those get [contractCheck]).
enum CompareKind {
  /// One price all day, compared with an offer with cheap hours.
  onePrice,

  /// Hourly prices, compared with one fixed price.
  hourly,
}

CompareKind? compareKindFor(Settings s) {
  if (s.offGrid != null) return null;
  if (s.dynamicContract || s.contract?.kind == ContractKind.dynamic) {
    return CompareKind.hourly;
  }
  if (s.tariffSchedule == null) return CompareKind.onePrice;
  return null;
}

/// A-20 (cluster gamma, R14, [contractCheckAllEnabled]): whether
/// "Past je contract bij je?" with typed prices is offered: a home with
/// one price or hourly prices ([compareKindFor]) without panels, and with
/// the switch on also with panels: the sum is about the power taken from
/// the grid, which a home with panels buys too (the card says so,
/// S.vergelijkMetPanelen). Tester gamma (30 Nov 2026): not while the
/// home nets its export (also per time block): then what is bought in an
/// hour is netted against what went back, and a price per kWh bought says
/// nothing about the bill.
bool showsContractCompare(Settings s) =>
    compareKindFor(s) != null &&
    (!s.hasPanels || (contractCheckAllEnabled && !_netsExport(s)));

/// Whether the home nets its export, without end or per time block
/// (tester gamma, 30 Nov 2026): then neither the price per kWh bought nor
/// a price per kWh fed in says anything about the bill.
bool _netsExport(Settings s) =>
    s.savings.none == NoMoney.netting ||
    zoneNettingHere(s.country, s.placeCc, adm: s.placeAdm, town: s.ruleTown);

/// The prices typed for the comparison, in [currency]; kept on the phone
/// only ([load], [save]).
class ComparePrices {
  /// An offer with cheap hours: its price in the cheap and the dear hours.
  final double? cheap;
  final double? dear;

  /// Hourly prices: what a kWh cost on average, all in (from the bill),
  /// and one fixed price to compare with.
  final double? averageAllIn;
  final double? fixed;

  /// Round C2 (B1, [exportCompare]): the other offer's export pay and
  /// feed-in costs per kWh, its feed-in costs as an amount per year (a
  /// fixed amount or bands), and the own feed-in costs per year when the
  /// own tariff has them as a fixed amount or bands
  /// ([OwnTariff.exportCostFixed]). All typed by the user; JSON `xPay`,
  /// `xCost`, `xFixed`, `ownXFixed` in the same stored value.
  final double? exportPay;
  final double? exportCost;
  final double? exportFixed;
  final double? ownExportFixed;
  final String currency;
  const ComparePrices(
      {this.cheap,
      this.dear,
      this.averageAllIn,
      this.fixed,
      this.exportPay,
      this.exportCost,
      this.exportFixed,
      this.ownExportFixed,
      required this.currency});

  static const _key = 'contract_compare_v1';

  Map<String, dynamic> toJson() => {
        'c': currency,
        'cheap': ?cheap,
        'dear': ?dear,
        'avg': ?averageAllIn,
        'fixed': ?fixed,
        'xPay': ?exportPay,
        'xCost': ?exportCost,
        'xFixed': ?exportFixed,
        'ownXFixed': ?ownExportFixed,
      };

  static ComparePrices? fromJson(Object? j) {
    if (j is! Map || j['c'] is! String) return null;
    double? v(Object? x) => x is num && x.isFinite && x >= 0 ? x.toDouble() : null;
    return ComparePrices(
        cheap: v(j['cheap']),
        dear: v(j['dear']),
        averageAllIn: v(j['avg']),
        fixed: v(j['fixed']),
        exportPay: v(j['xPay']),
        exportCost: v(j['xCost']),
        exportFixed: v(j['xFixed']),
        ownExportFixed: v(j['ownXFixed']),
        currency: j['c'] as String);
  }

  /// The stored prices when they are in [currency]; else empty ones.
  static Future<ComparePrices> load(String currency) async {
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      final p = raw == null ? null : fromJson(jsonDecode(raw));
      if (p != null && p.currency == currency) return p;
    } catch (_) {
      // Unreadable or none: empty prices below.
    }
    return ComparePrices(currency: currency);
  }

  Future<void> save() async {
    try {
      await SharedPreferencesAsync().setString(_key, jsonEncode(toJson()));
    } catch (e) {
      await logError('keep.compare', e, typeOnly: true);
    }
  }
}

/// One price against cheap hours: what share of the kWh must fall in the
/// cheap hours before they cost less than [one] price. Pure arithmetic on
/// the three prices: at share x the mean price is
/// x × cheap + (1 − x) × dear, equal to [one] at
/// x = (dear − one) / (dear − cheap).
sealed class OnePriceResult {
  const OnePriceResult();
}

/// The one price is never dearer (cheap ≥ one, dear above it).
class OnePriceAlwaysCheaper extends OnePriceResult {
  const OnePriceAlwaysCheaper();
}

/// All three prices (about) the same: no difference either way.
class OnePriceSame extends OnePriceResult {
  const OnePriceSame();
}

/// The cheap-hours offer is never dearer (dear ≤ one).
class CheapHoursAlwaysCheaper extends OnePriceResult {
  const CheapHoursAlwaysCheaper();
}

/// The cheap hours win above [share] (0..1) of the kWh in them.
class CheapHoursAbove extends OnePriceResult {
  final double share;
  const CheapHoursAbove(this.share);
}

OnePriceResult? onePriceCompare(
    {required double? one, required double? cheap, required double? dear}) {
  if (one == null || cheap == null || dear == null) return null;
  if (cheap > dear) return null;
  // Equal prices are not "cheaper" (review: "altijd goedkoper" for a tie);
  // a twentieth of a cent apart counts as equal, as [hourlyCompare]'s
  // "about the same" on the screen.
  const tie = 0.0005;
  if ((cheap - one).abs() < tie && (dear - one).abs() < tie) {
    return const OnePriceSame();
  }
  if (cheap > one - tie) return const OnePriceAlwaysCheaper();
  if (dear < one - tie) return const CheapHoursAlwaysCheaper();
  if (dear < one + tie) return const CheapHoursAbove(0);
  return CheapHoursAbove((dear - one) / (dear - cheap));
}

// Round C2 (B1): the export side of "Past je contract bij je?". After
// netting, what feeding in brings or costs differs per contract (export
// pay, feed-in costs per kWh, or a fixed amount or bands). Only with the
// user's own numbers: last year's export from the bill, the own tariff,
// and the other offer's amounts as typed. No supplier, no advice to
// switch.

/// Whether "Past je contract bij je?" has its export part: with panels,
/// on the grid, with the switch on ([contractCheckAllEnabled]), not while
/// the home nets its export ([_netsExport], as [showsContractCompare]),
/// and not when the export is paid at the hourly price
/// ([Settings.exportHourlyHere]: the own export pay is no one number;
/// [showsExportHourlyLine]). Round 8 Dec 2026: apart from the import
/// comparison. Export pay and feed-in costs do not depend on one price,
/// cheap hours or hourly prices, so homes with own cheap hours (they have
/// no [compareKindFor]) get this part too.
bool showsExportCompare(Settings s) =>
    _exportPartHere(s) && !s.exportHourlyHere;

/// Instead of the export part, one line that the hourly export price
/// cannot be compared with a fixed export pay (no fields, no amount).
bool showsExportHourlyLine(Settings s) =>
    _exportPartHere(s) && s.exportHourlyHere;

bool _exportPartHere(Settings s) =>
    s.hasPanels &&
    s.offGrid == null &&
    contractCheckAllEnabled &&
    !_netsExport(s);

/// The export side of the own contract and of another offer, over one
/// year of [kwh] exported (last year's, from the bill), in [currency]:
/// what each brings in after feed-in costs (negative: it costs).
class ExportCompare {
  final int kwh;
  final double own;
  final double other;
  final String currency;
  const ExportCompare(this.kwh, this.own, this.other, this.currency);

  /// Positive: the other offer brings more (or costs less) in a year.
  double get difference => other - own;
}

/// The comparison, or null without everything it needs: [exportedKwh]
/// above 0, an own tariff in [currency] with its export pay, and the
/// other offer's export pay ([otherPay]). Feed-in costs count only with
/// [withCosts] (where the own tariff asks for them, [asksExportCost]);
/// empty costs count as 0, as in the own tariff. Own costs as a fixed
/// amount or bands ([OwnTariff.exportCostFixed]) need their amount a year
/// ([ownFixedPerYear]); they never count per kWh. Any amount below 0:
/// null.
ExportCompare? exportCompare({
  required int? exportedKwh,
  required OwnTariff? own,
  required String? currency,
  required double? otherPay,
  double? otherCost,
  double? otherFixedPerYear,
  double? ownFixedPerYear,
  bool withCosts = true,
}) {
  if (exportedKwh == null || exportedKwh <= 0) return null;
  if (own == null || currency == null || own.currency != currency) {
    return null;
  }
  final ownPay = own.export;
  if (ownPay == null || otherPay == null) return null;
  for (final v in [ownPay, otherPay, otherCost, otherFixedPerYear,
      ownFixedPerYear]) {
    if (v != null && (!v.isFinite || v < 0)) return null;
  }
  var ownCost = 0.0, ownFixed = 0.0, cost = 0.0, fixed = 0.0;
  if (withCosts) {
    if (own.exportCostFixed) {
      if (ownFixedPerYear == null) return null;
      ownFixed = ownFixedPerYear;
    } else {
      ownCost = own.exportCost ?? 0;
    }
    cost = otherCost ?? 0;
    fixed = otherFixedPerYear ?? 0;
  }
  final k = exportedKwh.toDouble();
  return ExportCompare(exportedKwh, k * (ownPay - ownCost) - ownFixed,
      k * (otherPay - cost) - fixed, currency);
}

/// An amount a year as typed ("120", "85,50", "1.200"): a decimal comma
/// or point, or groups of three after a dot or comma as thousands; null
/// when it is no number, below 0 or not believable (above 10 million).
double? parseYearAmount(String text) {
  // Group W (round 5): also the direction marks an amount copied from
  // the app in Arabic or Hebrew carries ("\u2066120 €\u2069").
  var t = text.replaceAll(
      RegExp(r'[\s\u00A0\u202F\u200E\u200F\u061C\u202A-\u202E'
          r'\u2066-\u2069]'),
      '');
  // Group S (round 4): the currency typed or pasted along ("€120",
  // "120 kr.", "CHF 85.50"), as the price fields allow it. Group W: a
  // name with a middle dot too ("デンマーク・クローネ", as Japanese
  // writes the krone).
  t = t
      .replaceFirst(RegExp(r'^[\p{Sc}\p{L}・]+\.?', unicode: true), '')
      .replaceFirst(RegExp(r'[\p{Sc}\p{L}・]+\.?$', unicode: true), '');
  if (t.isEmpty) return null;
  // Group W (round 5): thousands as Switzerland writes them ("1’200",
  // "1'200.50"), as the app itself shows a Swiss amount.
  if (RegExp(r"^\d{1,3}(['’]\d{3})+(\.\d+)?$").hasMatch(t)) {
    t = t.replaceAll(RegExp("['’]"), '');
  }
  if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(t)) {
    t = t.replaceAll(RegExp('[.,]'), '');
  } else if (RegExp(r'^\d{1,3}((\.\d{3})+,|(,\d{3})+\.)\d+$').hasMatch(t)) {
    // "1.234,50" or "1,234.50": the last mark is the decimal one.
    final cut = t.lastIndexOf(RegExp('[.,]'));
    t = '${t.substring(0, cut).replaceAll(RegExp('[.,]'), '')}'
        '.${t.substring(cut + 1)}';
  } else {
    t = t.replaceAll(',', '.');
  }
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(t)) return null;
  final v = double.tryParse(t);
  return v == null || !v.isFinite || v > 1e7 ? null : v;
}

/// Hourly prices against one fixed price: the fixed price minus what a kWh
/// cost on average (positive: the hourly prices were cheaper), or null
/// without both.
double? hourlyCompare({required double? averageAllIn, required double? fixed}) =>
    averageAllIn == null || fixed == null ? null : fixed - averageAllIn;

// r4-m3 (review 4, #41): the yearly export from the bill, and what the
// runs on the own sun take off it. An estimate: every kWh of a run on the
// own sun is counted as one kWh less exported.

/// How many days of logged runs the rate is taken from (own choice).
const exportPreviewDays = 28;

/// Fewer days of logging than this give no rate yet (own choice).
const exportPreviewMinDays = 7;

class ExportPreview {
  /// What the user typed (last year's bill).
  final int exportedKwh;

  /// Runs on the own sun per week, rounded; 0 when there is no rate yet.
  final int runsPerWeek;

  /// What that many runs take off the export in a year, in kWh (never
  /// more than [exportedKwh]).
  final double lessKwhPerYear;
  const ExportPreview(this.exportedKwh, this.runsPerWeek, this.lessKwhPerYear);
}

/// The preview from [exportedKwh] and the runs on the own sun in the last
/// [days] days ([runs], [kwh]); null without an export. Fewer than
/// [exportPreviewMinDays] days, or no runs: no rate (0 runs a week).
///
/// c5pkg4 (concurrentie p5-A): with [windowShare] (the share of a typical
/// year's sun on this roof that falls in those days, season.dart
/// [windowSunShare]) the year is the own-sun kWh divided by that share,
/// not the days times 365/[days]: four sunny weeks in June are not taken
/// for every week of the year. Capped twice: never more than the runs
/// would use with all their kWh on the sun ([fullKwh], those runs' whole
/// kWh, times 365/[days]: a dark window cannot blow up), and never more
/// than [exportedKwh].
ExportPreview? exportPreview(
    {required int? exportedKwh,
    required int runs,
    required double kwh,
    required int days,
    double? windowShare,
    double? fullKwh}) {
  if (exportedKwh == null || exportedKwh <= 0) return null;
  if (days < exportPreviewMinDays || runs <= 0 || kwh <= 0) {
    return ExportPreview(exportedKwh, 0, 0);
  }
  final perWeek = (runs * 7 / days).round();
  if (perWeek < 1) return ExportPreview(exportedKwh, 0, 0);
  var year = kwh / days * 365;
  if (windowShare != null && windowShare > 0) {
    year = kwh / windowShare;
    if (fullKwh != null && fullKwh > 0) {
      year = min(year, max(fullKwh, kwh) / days * 365);
    }
  }
  final less = year.clamp(0.0, exportedKwh.toDouble());
  return ExportPreview(exportedKwh, perWeek, less);
}

/// c5pkg4 (concurrentie p5-A, flag [kExportYearMoney]): what [p]'s kWh
/// less a year are worth with the user's own tariff ([choice], from
/// [Settings.savings]), in whole units rounded down, with the year it
/// counts from while the household still nets ([SavingsGap.fromYear]).
/// The whole gap of after netting (price − export + feed-in costs per
/// kWh; a fixed amount or bands never count per kWh). Null without an
/// own tariff (the country's range gives no amount here), without a gap
/// for after netting (only the feed-in costs while it nets), without kWh
/// less, or below one whole unit.
({int amount, String currency, int? fromYear})? exportPreviewWorth(
    ExportPreview p, SavingsChoice choice) {
  final g = choice.gap;
  if (!choice.own || g == null) return null;
  // While it nets with no amount for after: the feed-in costs alone.
  if (g.whileNetting != null && g.fromYear == null) return null;
  if (!(g.low > 0) || !(p.lessKwhPerYear > 0)) return null;
  final cap = p.exportedKwh * g.low;
  // A hair of slack: 100 kWh at 0.29 is 28.999999999999996 as a double.
  final amount =
      (min(p.lessKwhPerYear * g.low, cap) + 1e-9).floor();
  if (amount < 1) return null;
  return (amount: amount, currency: g.currency, fromYear: g.fromYear);
}
