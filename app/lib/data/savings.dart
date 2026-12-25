import '../config.dart' show nlPricesEnabled;
import '../core/place_clock.dart';
import '../core/regelboek.dart';
import 'countries.dart';
import 'places.dart';
import 'regelboek_gen.dart';
import 'world_currencies.dart';
import 'world_savings.dart';

/// The money people pay their power in (ISO 4217) for a roof in [c]; for
/// [Country.world] that of the town's country code [cc] (Unicode CLDR,
/// data/world_currencies.dart). Null where there is none (Antarctica) or
/// no country is chosen yet.
String? currencyFor(Country c, String? cc) => c == Country.world
    ? worldCurrencies[cc]
    : c.currency.name.toUpperCase();

/// Decimals the currency is written with (CLDR), or none for a currency
/// without cents in daily use ([wholeCurrencies]: the forint).
int currencyDecimals(String iso) =>
    wholeCurrencies.contains(iso) ? 0 : (currencyDigits[iso] ?? 2);

/// The household's own tariff, as entered in Settings or the setup. Only
/// stored once the user enters something.
class OwnTariff {
  /// What a kWh from the grid costs, taxes included, in [currency].
  final double? price;

  /// What a kWh exported brings (0 allowed).
  final double? export;

  /// Exports are netted against what is bought (the meter runs back): then
  /// using it at once saves (almost) nothing, until [nettingEndsYear].
  final bool netMetering;

  /// The last year this household nets, if known ("tot en met"): the
  /// money counts from the year after.
  final int? nettingEndsYear;

  /// What the supplier charges per kWh exported ("terugleverkosten",
  /// internal notes §4.4), in [currency]; null when
  /// not entered (counts as 0). Only asked where [asksExportCost].
  final double? exportCost;

  /// R3-C (review 6, §1.42, E-37): the feed-in costs are a fixed amount
  /// per month or per band ("staffel"), not per kWh. One run on the sun
  /// then saves nothing of them, so they never count per kWh
  /// ([exportCost] stays null); the app only says that exporting less can
  /// bring a lower band. JSON `exportCostFixed`, stored only when true.
  final bool exportCostFixed;

  /// The currency the amounts were entered in.
  final String currency;

  const OwnTariff({
    this.price,
    this.export,
    this.netMetering = false,
    this.nettingEndsYear,
    this.exportCost,
    this.exportCostFixed = false,
    required this.currency,
  });

  /// Nothing entered: not worth storing.
  bool get isEmpty =>
      price == null &&
      export == null &&
      exportCost == null &&
      !netMetering &&
      !exportCostFixed;

  /// The same tariff without feed-in costs (where they are not asked).
  OwnTariff get withoutExportCost => exportCost == null && !exportCostFixed
      ? this
      : OwnTariff(
          price: price,
          export: export,
          netMetering: netMetering,
          nettingEndsYear: nettingEndsYear,
          currency: currency);

  /// R11B (review 11, #1): this tariff with [price] as the price of a
  /// kWh (the cheap band of a day/night contract).
  OwnTariff withPrice(double price) => OwnTariff(
      price: price,
      export: export,
      exportCost: exportCost,
      exportCostFixed: exportCostFixed,
      netMetering: netMetering,
      nettingEndsYear: nettingEndsYear,
      currency: currency);

  Map<String, dynamic> toJson() => {
        if (price != null) 'price': price,
        if (export != null) 'export': export,
        if (exportCost != null && !exportCostFixed) 'exportCost': exportCost,
        if (exportCostFixed) 'exportCostFixed': true,
        if (netMetering) 'netMetering': true,
        if (nettingEndsYear != null) 'nettingEndsYear': nettingEndsYear,
        'currency': currency,
      };

  /// Null for anything that is not a stored tariff (older versions have
  /// none): the app then simply has no own tariff.
  static OwnTariff? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final cur = raw['currency'];
    if (cur is! String || cur.isEmpty) return null;
    double? amount(Object? v) =>
        v is num && v.isFinite && v >= 0 ? v.toDouble() : null;
    final t = OwnTariff(
      price: amount(raw['price']),
      export: amount(raw['export']),
      // Older versions have none: null, as not entered.
      exportCost:
          raw['exportCostFixed'] == true ? null : amount(raw['exportCost']),
      exportCostFixed: raw['exportCostFixed'] == true,
      netMetering: raw['netMetering'] == true,
      nettingEndsYear: raw['nettingEndsYear'] is num
          ? (raw['nettingEndsYear'] as num).toInt()
          : null,
      currency: cur,
    );
    return t.isEmpty ? null : t;
  }

  /// Both amounts are there: the app can work out the gap. The feed-in
  /// costs are optional (empty = 0).
  bool get complete => price != null && export != null;

  /// What a kWh used at home is worth more than one exported, once it no
  /// longer nets: price − export + feed-in costs.
  double? get gap =>
      complete ? price! - export! + (exportCostFixed ? 0 : exportCost ?? 0) : null;

  /// What a kWh used at home saves while the household nets: the feed-in
  /// costs, which are charged on every kWh exported, netted or not
  /// (strategie-nl-2026-11.md §4.2). Null without them.
  double? get gapWhileNetting =>
      !exportCostFixed && exportCost != null && exportCost! > 0
          ? exportCost
          : null;
}

/// E8 (prijs1; internal notes, E8): a new
/// price per kWh (and export pay) from a date on, as entered under "Je
/// stroomprijs" ("Nieuwe prijs vanaf …"). Before [from] the own tariff's
/// amounts count, from [from] on these: the money of earlier years keeps
/// the price that held then (data/earn_back.dart values each year at its
/// last day, so a change on 1 January is exact; within a year the year
/// counts at the price of its end, as the current year counts today's).
///
/// [done] false: [price] and [export] are the NEW amounts, not in force
/// yet. [done] true: [from] has come ([Settings.applyPriceChange]): the
/// own tariff holds the new amounts and [price] and [export] are the OLD
/// ones, for the days before [from]. JSON `priceChange`.
class PriceChange {
  /// The first day of the new amounts, on the town's clock.
  final DateTime from;
  final double? price;
  final double? export;
  final String currency;
  final bool done;

  const PriceChange(
      {required this.from,
      this.price,
      this.export,
      required this.currency,
      this.done = false});

  /// Whether [day] (a local date) lies before [from].
  bool before(DateTime day) =>
      DateTime(day.year, day.month, day.day).isBefore(from);

  Map<String, dynamic> toJson() => {
        'from':
            '${from.year.toString().padLeft(4, '0')}-${from.month.toString().padLeft(2, '0')}-${from.day.toString().padLeft(2, '0')}',
        if (price != null) 'price': price,
        if (export != null) 'export': export,
        'currency': currency,
        if (done) 'done': true,
      };

  /// Null for anything that is not a stored change (no date, no
  /// currency, or no amount at all).
  static PriceChange? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final f = raw['from'], cur = raw['currency'];
    if (f is! String || cur is! String || cur.isEmpty) return null;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(f)) return null;
    final d = DateTime.tryParse(f);
    if (d == null) return null;
    double? amount(Object? v) =>
        v is num && v.isFinite && v >= 0 ? v.toDouble() : null;
    final price = amount(raw['price']), export = amount(raw['export']);
    if (price == null && export == null) return null;
    return PriceChange(
        from: DateTime(d.year, d.month, d.day),
        price: price,
        export: export,
        currency: cur,
        done: raw['done'] == true);
  }

  /// [own] with this change's amounts where it has them.
  OwnTariff applyTo(OwnTariff own) => OwnTariff(
      price: price ?? own.price,
      export: export ?? own.export,
      netMetering: own.netMetering,
      nettingEndsYear: own.nettingEndsYear,
      exportCost: own.exportCost,
      exportCostFixed: own.exportCostFixed,
      currency: own.currency);
}

/// Whether "Je stroomprijs" asks for feed-in costs in [c]: the
/// Netherlands only, for now (other countries once there is a source;
/// strategie-nl-2026-11.md §4.4).
bool asksExportCost(Country c) => c == Country.nl;

/// Why there is no amount to show.
enum NoMoney {
  /// No researched gap for the country and no own tariff: the app invites
  /// the user to enter the tariff.
  unknown,

  /// The household nets its exports (own answer, the country's old
  /// scheme, or a state where everyone nets): timing saves little on the
  /// bill now.
  netting,

  /// With the own tariff a kWh used at home is worth no more than one
  /// exported.
  noGain,

  /// A place where a kWh from the roof is paid more than a kWh from the
  /// grid costs (the rule book's export_pays_more, Hong Kong's feed-in
  /// tariff): using it at home earns no money, and the app says so
  /// (product decision 9 of 13 November 2026). No amount, no invitation.
  exportMore,

  /// Off-grid (no grid connection): nothing is bought or sold, so the app
  /// speaks of kWh and the battery, never of money.
  offGrid,

  /// R6-C (review 6, §1.11): a contract with a price per hour where the
  /// app has no hourly prices ([noMoneyOnHourly]). What a kWh is worth
  /// then differs per hour; one fixed gap would be a guess. kWh only.
  hourly,

  /// R6-B (review 6, §1.3): a home battery whose size the app does not
  /// know ([Settings.homeBatteryNeedsSize]). The battery had kept part of
  /// the same sun, and without its size the app cannot say how much: kWh
  /// only, no amount. Set by [Settings.savingsAt], never by
  /// [chooseSavings].
  battery,

  /// R11B (review 11, #1): a day/night contract ("Daluren") without its
  /// band prices. Without the app a run would often go in the cheap hours,
  /// so a single price per kWh would count too much: kWh only, until the
  /// cheap-hours price is entered. Set by [Settings.savingsAt] only.
  timeOfUse,
}

/// R6-C (review 6, §1.11): whether an hourly contract ([hourlyContract]:
/// "Elk uur een andere prijs") gets no amount in [c]: the Netherlands,
/// where the app has no hourly prices. (Germany and Denmark, with hourly
/// prices: the feed-in value per hour comes later; they keep the amount
/// for now.)
///
/// u2price (D50): not only the Netherlands: any hourly contract where the
/// app has no hourly prices ([hasHourlyPrices] false: no price zone; GB
/// Agile, Belgium, Spain, a world town). There the import price at midday
/// is often below what goes back, so the country's range would count too
/// much.
bool noMoneyOnHourly(Country c,
        {required bool hourlyContract, bool? hasHourlyPrices}) =>
    hourlyContract &&
    // Behind [kNlPrices] (off) the Netherlands has hourly prices like
    // Germany and Denmark; off, no amount there, as before.
    ((c == Country.nl && !nlPricesEnabled) || hasHourlyPrices == false);

/// The one answer to "what is a kWh on the sun worth here": the gap to
/// use, whether it is the user's own tariff, and else why there is none.
class SavingsChoice {
  final SavingsGap? gap;

  /// [gap] comes from the user's own tariff ("met jouw tarief"), not from
  /// the country's cautious range ("schatting").
  final bool own;

  /// Set when [gap] is null.
  final NoMoney? none;

  const SavingsChoice.gap(SavingsGap this.gap, {this.own = false})
      : none = null;
  const SavingsChoice.none(NoMoney this.none)
      : gap = null,
        own = false;

  /// No amount and nothing known that explains it: ask for the tariff.
  bool get invite => none == NoMoney.unknown;
}

/// The largest believable price per kWh in [iso]: 20 times the highest
/// researched gap in that currency, so a price typed in cents (30 for
/// €0.30) is caught. Without a researched gap any positive amount goes.
double maxPerKwh(String iso) {
  // Every amount of the rule book in this currency, whatever its dates
  // or shelf life: the guard against a slip of the keyboard stays.
  var high = 0.0;
  for (final r in savingsRules) {
    if (r.currency == iso && r.high > high) high = r.high;
  }
  if (high > 0) return 20 * high;
  // Group AO (round 7): a currency without a researched gap, but with an
  // official tariff in the rule book (Costa Rica, Uruguay, Sri Lanka,
  // Cambodia): 20 times its dearest price per kWh, so a slip of the
  // keyboard there is caught too. A price lies above any gap, so this
  // guard is looser than the gap's.
  for (final r in tariffRules) {
    if (r.priceCurrency != iso) continue;
    for (final p in r.prices) {
      if (p.price > high) high = p.price;
    }
  }
  return high > 0 ? 20 * high : 1e9;
}

/// An amount per kWh as typed: with a decimal comma or point. In a
/// currency without decimals a separator before three digits groups
/// thousands ("2.000" dong). Null when it is no number, negative, above
/// [maxPerKwh] or (unless [zeroOk]) zero.
double? parsePerKwh(String text, String iso, {bool zeroOk = false}) {
  final v = _perKwhNumber(text, iso);
  if (v == null || (v == 0 && !zeroOk) || v > maxPerKwh(iso)) return null;
  return v;
}

/// [text] as a number per kWh in [iso], without any limit; null when it
/// is no number.
double? perKwhNumber(String text, String iso) => _perKwhNumber(text, iso);

/// Currencies whose bills print the price per kWh in cents (pence,
/// c/kWh): the price fields also read "32" as 0.32 there. US, Canadian,
/// New Zealand and South African tariffs are in cents too (the sources
/// of their rules in regels/savings.json and tariffs.json).
const centsOnBill = {'GBP', 'AUD', 'NZD', 'USD', 'CAD', 'ZAR'};

/// What [text] probably meant when it is too high for an amount per kWh:
/// the same in whole units, typed in cents ("25" for 0.25). Null when
/// there is no such reading (the currency has no cents, or it is still
/// too high).
double? perKwhFromCents(String text, String iso) {
  if (currencyDecimals(iso) == 0) return null;
  final v = _perKwhNumber(text, iso);
  if (v == null || v <= maxPerKwh(iso)) return null;
  return v / 100 <= maxPerKwh(iso) ? v / 100 : null;
}

/// An export pay that cannot go with [price]: more than three times it,
/// as when it is typed in cents ("7" for 0.07) and the price is not.
/// Export paid above the price exists (old feed-in tariffs), but not that
/// far above. With the price empty, more than three times the highest
/// researched gap in [iso] ([maxPerKwh] / 20): a UK export rate typed in
/// pence ("4.1") was kept as £4.10 per kWh.
bool exportTooHigh(double? price, double? export, {String? iso}) {
  if (export == null) return false;
  if (price != null) return export > 3 * price;
  return iso != null && export > 3 * maxPerKwh(iso) / 20;
}

/// Feed-in costs that cannot go with [price]: more than the price itself,
/// as when typed in cents ("6" for 0.06) and the price is not.
/// update 4 (a50 #22): with the price empty, more than the highest
/// researched gap in [iso] ([maxPerKwh] / 20): "5" alone was counted as
/// €5 per kWh.
bool exportCostTooHigh(double? price, double? cost, {String? iso}) {
  if (cost == null) return false;
  if (price != null) return cost > price;
  return iso != null && cost > maxPerKwh(iso) / 20;
}

/// [text] as a number of [iso] per kWh, not yet checked against
/// [maxPerKwh]; null when it is no number or negative.
double? _perKwhNumber(String text, String iso) {
  var t = _asciiDigits(text).replaceAll(RegExp(r'[\s  ]'), '');
  // What the field shows next to it, typed along: "€0,25", "0,25 €/kWh".
  t = t.replaceAll(RegExp(r'/?kwh$', caseSensitive: false), '');
  final symbol = currencySymbols[iso];
  for (final u in [iso, ?symbol, ...?_localUnits[iso]]) {
    // The field has no spaces left, so neither may the unit ("F CFA").
    final unit = u.replaceAll(RegExp(r'\s'), '');
    if (t.startsWith(unit)) t = t.substring(unit.length);
    // "1,20 kr." as Danes write it.
    if (t.endsWith('$unit.')) t = t.substring(0, t.length - unit.length - 1);
    if (t.endsWith(unit)) t = t.substring(0, t.length - unit.length);
  }
  // Typed in cents with the word along ("25 ct", "25p", "30c" as in
  // Australia, "12¢", "30 øre" / "30 öre", "5 snt", "60 gr"): that is meant.
  // u2price (D86): also the Swiss "Rp." / "Rappen" / "ct." and
  // "centimes", the Romanian "bani" and the Czech "hal" / "haléřů", with
  // or without a full stop after the word.
  final centWord = RegExp(
          r'(?<=\d)(ct|cts|cents?|centimes?|c|p|¢|øre|öre|snt|gr|rp|rappen'
          r'|bani|hal|haléřů)\.?$',
          caseSensitive: false)
      .firstMatch(t);
  final cents = currencyDecimals(iso) > 0 && centWord != null;
  if (cents) t = t.substring(0, centWord.start);
  if (t.isEmpty) return null;
  if (currencyDecimals(iso) == 0) {
    t = t.replaceAll(RegExp(r'[.,](?=\d{3}(\D|$))'), '');
  }
  // R12 #14: more than one separator only as thousands ("1.234,5"):
  // every group after the first separator has three digits. "0,2,5" is
  // a typo, not 2.5.
  final groups = t.split(RegExp(r'[.,]'));
  if (groups.length > 2 &&
      groups.sublist(1, groups.length - 1).any((g) => g.length != 3)) {
    return null;
  }
  // "1.234,5" or "1,234.5": the last separator is the decimal one.
  final last = t.lastIndexOf(RegExp(r'[.,]'));
  if (last >= 0) {
    t = '${t.substring(0, last).replaceAll(RegExp(r'[.,]'), '')}'
        '.${t.substring(last + 1)}';
  }
  if (!RegExp(r'^\d*\.?\d+$|^\d+\.$').hasMatch(t)) return null;
  final v = double.tryParse(t);
  if (v == null || v < 0 || !v.isFinite) return null;
  return cents ? v / 100 : v;
}

/// How an amount is written where the app writes it so ("31円" in
/// Japanese, [Strings.money]), beside [currencySymbols].
const _localUnits = {
  'JPY': ['円'],
  'CNY': ['元'],
};

/// Whether the own tariff asks "Ik saldeer / mijn teller draait terug"
/// here: not where netting is asked already (the country's old scheme,
/// [legacySchemeFor]) or known (the Dutch end date). There an own
/// netting answer from before (another place) does not count either.
///
/// Update 2 (u2money, D47): not in the countries of [kNoOwnNettingQuestion]
/// either.
///
/// a25fix6 (money-1): [now] is the day the answer is for (default: today
/// in the town); a past year is judged by the scheme of that year.
bool asksOwnNetting(Country c, String? cc, Region? region,
        {String? adm, DateTime? now, String? town}) =>
    // Persona audit F4: an old scheme that pays (Germany's old EEG) is no
    // netting; the own netting question stays there.
    _noNettingLegacy(
        c, legacyRuleFor(c, cc, region, adm: adm, now: now, town: town)) &&
    c.nettingEnds == null &&
    !kNoOwnNettingQuestion.contains(cc?.toUpperCase());

bool _noNettingLegacy(Country c, LegacyRule? r) =>
    r == null || (c != Country.world && r.form != LegacyForm.netting);

/// Update 2 (u2money, D47): countries where the app never asks "Ik
/// saldeer": Romania's quantitative compensation only offsets the energy
/// part, and the researched amount (regels/savings.json, gap-ro) already
/// allows for it (internal notes, the legacy table:
/// "nee: het bedrag houdt daar al rekening mee"). A tick there wiped the
/// money. From the rule book: the amounts marked "netting_counted".
final kNoOwnNettingQuestion = {
  for (final r in savingsRules)
    if (r.nettingCounted) r.where.substring(0, 2),
};

/// [text] with the digits of a Japanese (full-width) or Arabic keyboard
/// as 0–9, and their decimal signs as "." and ","; without direction
/// marks.
String _asciiDigits(String text) {
  final out = StringBuffer();
  for (final r in text.runes) {
    // Group W (round 5): the direction marks an amount copied from the
    // app in Arabic or Hebrew carries ("\u20660,25 €\u2069"): no digit.
    if (r == 0x200E ||
        r == 0x200F ||
        r == 0x061C ||
        (r >= 0x202A && r <= 0x202E) ||
        (r >= 0x2066 && r <= 0x2069)) {
      continue;
    }
    if (r >= 0xFF10 && r <= 0xFF19) {
      out.writeCharCode(r - 0xFF10 + 0x30); // ０–９
    } else if (r >= 0x0660 && r <= 0x0669) {
      out.writeCharCode(r - 0x0660 + 0x30); // Arabic-Indic
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      out.writeCharCode(r - 0x06F0 + 0x30); // Persian
    } else if (r == 0xFF0E || r == 0x066B) {
      out.write('.'); // ． and the Arabic decimal sign
    } else if (r == 0xFF0C || r == 0x066C) {
      out.write(','); // ， and the Arabic thousands sign
    } else if (r == 0xFFE5) {
      out.write('¥'); // ￥ as a full-width keyboard gives it
    } else if (r == 0xFFE6) {
      out.write('₩'); // ￦
    } else if (r >= 0xFF01 && r <= 0xFF5E) {
      out.writeCharCode(r - 0xFF01 + 0x21); // full-width ／ｋＷｈ and the rest
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

/// Whether a kWh exported pays more than a kWh bought costs in the world
/// town's country or state (app/regels/schemes.json, export_pays_more).
bool exportPaysMoreHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.exportPaysMore],
            now: now, town: town) !=
        null;

/// Audit of 9 December 2026, error 3: how the feed-in that pays more than
/// the price is paid here ([ExportBasis]): the old scheme of the form
/// [LegacyForm.feedInAbovePrice] a household still has ([legacyNetting]),
/// else the world place's export_pays_more rule. Null where the rule book
/// does not say (Malta, Macau, Germany's old EEG payment) or exporting
/// does not pay more here.
ExportBasis? exportBasisFor(Country c, String? cc, Region? region,
    {String? adm, DateTime? now, String? town, bool legacyNetting = false}) {
  if (legacyNetting) {
    final old = legacyRuleFor(c, cc, region, adm: adm, now: now, town: town);
    if (old != null) {
      return old.form == LegacyForm.feedInAbovePrice ? old.exportBasis : null;
    }
  }
  if (c != Country.world) return null;
  return schemeFor(cc, adm, const [SchemeKind.exportPaysMore],
          now: now, town: town)
      ?.exportBasis;
}

/// Research of 29 November 2026: whether power fed back earns nothing in
/// the world town's country or state (schemes.json, export_earns_nothing).
bool exportEarnsNothingHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.exportEarnsNothing],
            now: now, town: town) !=
        null;

/// Research of 29 November 2026: whether power fed back is paid below the
/// price, without a known amount (schemes.json, net_billing).
bool netBillingHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.netBilling], now: now, town: town) !=
        null;

/// Persona audit F10: whether the buyback rate is the household's own
/// (schemes.json, buyback_own: Texas). No amount; the app asks for it.
bool buybackOwnHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.buybackOwn], now: now, town: town) !=
        null;

/// Cluster kappa (29 November 2026): whether exports are netted per time
/// block here (schemes.json, zone_netting: Kerala): power fed back by day
/// and taken back in the evening counts less. No amount.
bool zoneNettingHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.zoneNetting], now: now, town: town) !=
        null;

/// Whether the price here depends on the month's total, not on the hour
/// (schemes.json, monthly_blocks; product decision 8: the honest text only).
bool monthlyBlocksHere(Country c, String? cc,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world &&
    schemeFor(cc, adm, const [SchemeKind.monthlyBlocks], now: now, town: town) !=
        null;

/// The gap the whole app uses (onboarding card, week card, month card):
/// 1. the user's [own] tariff, when complete and in this country's
///    currency: price − export + feed-in costs; while it nets nothing, or
///    the feed-in costs alone when there are any;
/// 2. else the country's cautious range ([savingsGapFor], with its
///    end-of-netting year and old schemes);
/// 3. else nothing: netting where the town's state nets ([regionNets]),
///    elsewhere the app asks for the tariff.
/// [adm] is the world town's state or province ("US-CA").
/// [legacyNetting] (the old scheme of [legacySchemeFor]) means netting,
/// own tariff or not. [plugIn]: the household has a balcony set.
SavingsChoice chooseSavings(
  Country c,
  String? cc, {
  Region? region,
  String? adm,
  bool legacyNetting = false,
  bool plugIn = false,
  OwnTariff? own,
  DateTime? now,
  String? town,
}) {
  // a25fix6 (money-1): the scheme of the day valued ([now]), so the kWh of
  // a year that netted stay netted after the scheme ended.
  if (legacyNetting &&
      legacySchemeFor(c, cc, region, adm: adm, now: now, town: town) !=
          null) {
    // Research of 29 November 2026: an old scheme that pays a fixed
    // feed-in above the price: exporting earns more than using at home.
    return SavingsChoice.none(
        legacyPaysFeedIn(c, cc, region, adm: adm, now: now, town: town)
            ? NoMoney.exportMore
            : NoMoney.netting);
  }
  final year = (now ?? placeNow()).year;
  final currency = currencyFor(c, cc);
  if (own != null && currency != null && own.currency == currency) {
    // Netting without a known end, or before it: no money now; with an
    // end and both amounts, what it is worth from that year on. Feed-in
    // costs are money while it nets too (strategie-nl-2026-11.md §4.4).
    final nets =
        own.netMetering &&
        asksOwnNetting(c, cc, region, adm: adm, now: now, town: town);
    final ends = nets ? own.nettingEndsYear : null;
    final nettingNow = nets && (ends == null || year <= ends);
    // The country's own end of netting (the Netherlands, 2027) holds
    // for an own tariff too.
    final countryEnds = c.nettingEnds;
    final countryNets =
        countryEnds != null && (now ?? placeNow()).isBefore(countryEnds);
    final from = nettingNow
        ? (ends == null ? null : ends + 1)
        : countryNets
            ? countryEnds.year
            : null;
    final gap = own.gap;
    final cost = own.gapWhileNetting;
    // It nets now and pays feed-in costs, but there is no amount for
    // after (no end known, half a tariff, or no gain then): the costs
    // alone, for now.
    if ((nettingNow || countryNets) &&
        cost != null &&
        (gap == null || gap <= 0 || from == null)) {
      return SavingsChoice.gap(
          SavingsGap(cost, cost, currency, whileNetting: cost),
          own: true);
    }
    if (nettingNow && (gap == null || ends == null)) {
      return const SavingsChoice.none(NoMoney.netting);
    }
    if (gap != null) {
      if (gap <= 0) return const SavingsChoice.none(NoMoney.noGain);
      return SavingsChoice.gap(
          SavingsGap(gap, gap, currency,
              fromYear: from, whileNetting: from == null ? null : cost),
          own: true);
    }
  }
  // [plugIn]: a balcony set's own amount where the country has one
  // (advies-audit 2026-12, 4c).
  final g = savingsGapFor(c, cc,
      now: now, region: region, adm: adm, town: town, plugIn: plugIn);
  if (g != null) return SavingsChoice.gap(g);
  if (regionNets(c, adm, cc: cc, now: now, town: town)) {
    return const SavingsChoice.none(NoMoney.netting);
  }
  if (exportPaysMoreHere(c, cc, adm: adm, now: now, town: town)) {
    return const SavingsChoice.none(NoMoney.exportMore);
  }
  return const SavingsChoice.none(NoMoney.unknown);
}

/// What [kwh] used on the own sun is worth with [choice]: the kWh times
/// the low end of the range (with the own tariff: price − export + feed-in
/// costs). [fromYear] is set while the household still nets: [amount]
/// only counts from that year ([SavingsGap.fromYear]); [before] is what
/// it saves until then (the feed-in costs), if anything. Null without an
/// amount (no gap known, netting without an end, no gain, off-grid) or no
/// kWh.
({
  double amount,
  String currency,
  int? fromYear,
  bool own,
  double? before
})? worthOf(SavingsChoice choice, double kwh) {
  final g = choice.gap;
  if (g == null || !(kwh > 0)) return null;
  final w = g.whileNetting;
  return (
    amount: kwh * g.low,
    currency: g.currency,
    fromYear: g.fromYear,
    own: choice.own,
    before: g.fromYear != null && w != null ? kwh * w : null,
  );
}

/// What [kwh] used on the own sun is worth in [today]'s year: [worthOf]'s
/// amount, or before the end of netting what it saves now (the feed-in
/// costs). Null when nothing counts yet.
double? worthNow(SavingsChoice choice, double kwh, DateTime today) {
  final w = worthOf(choice, kwh);
  if (w == null) return null;
  final from = w.fromYear;
  return from == null || today.year >= from ? w.amount : w.before;
}
