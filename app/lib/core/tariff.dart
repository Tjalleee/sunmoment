import '../config.dart'
    show cheapEdgeMarginEnabled, meterOnGmtEnabled,
        seasonBlocksEnabled, weekendBlocksEnabled;
import '../data/countries.dart';
import '../data/places.dart';
import '../data/regelboek_gen.dart';
import '../data/savings.dart' show maxPerKwh;
import 'day_plan.dart';
import 'dk_grid.dart';
import 'grid_areas.dart';
import 'holidays.dart';
import 'place_clock.dart';
import 'price_advice.dart';
import 'regelboek.dart';
import 'run_shape.dart';

/// What a kWh costs at each moment, for households with any contract
/// (internal notes, §1–3). Hours only from a source
/// (internal notes, §2) or from the
/// user; prices only from a source (OEB, PG&E) or from the user.

/// "Hoe betaal je je stroom?"
enum ContractKind {
  /// One price all day (fixed or variable single rate).
  single,

  /// Cheaper at fixed hours (night/day, HP/HC, Economy 7, 2.0TD, TOU …).
  timeOfUse,

  /// A price per hour (dynamic): as built (data/day_prices.dart).
  dynamic,

  /// "Weet ik niet": treated as [single], except in Denmark (grid tariff).
  unknown,
}

/// "Wanneer was je meestal?" (Settings, optional; design §5): the savings
/// are then counted against the mean price of those hours instead of
/// 07:00–22:00. Hours are the app's own split of the waking day; no
/// source says when people wash.
enum WashHabit {
  morning(7, 12),
  afternoon(12, 17),
  evening(17, 22);

  const WashHabit(this.fromHour, this.toHour);
  final int fromHour;
  final int toHour;
}

/// A tariff period, cheap to dear.
enum Band {
  /// Free (Solar Sharer) or ultra-low (Ontario ULO overnight).
  low,
  offPeak,
  mid,
  peak;

  bool get cheap => this == low || this == offPeak;
}

/// A cheap stretch of the day the user typed: [fromMin] to [toMin]
/// minutes after midnight, over midnight when [toMin] <= [fromMin].
/// EIGEN KEUZE: at most this many hour blocks per list of a contract
/// read from a file (Contract.fromJson). Real contracts have a few.
/// Same bound as [kMaxStoredBlocks] (review 3-5), so one limit holds.
const kMaxContractBlocks = kMaxStoredBlocks;

class HourBlock {
  final int fromMin;
  final int toMin;
  const HourBlock(this.fromMin, this.toMin);

  /// Whether [minute] (after midnight) lies in the block. The start
  /// counts, the end does not. A block that ends at or before its start
  /// runs over midnight (23:00–07:00 holds 23:30 and 06:59, not 07:00).
  /// from == to is no block: [fromJson] refuses it and the settings do
  /// not save it.
  bool contains(int minute) => fromMin < toMin
      ? minute >= fromMin && minute < toMin
      : minute >= fromMin || minute < toMin;

  Map<String, dynamic> toJson() => {'from': fromMin, 'to': toMin};

  static HourBlock? fromJson(Object? j) {
    if (j is! Map) return null;
    final f = j['from'], t = j['to'];
    if (f is! int || t is! int) return null;
    if (f < 0 || f >= 1440 || t < 0 || t > 1440 || f == t) return null;
    return HourBlock(f, t);
  }

  @override
  bool operator ==(Object other) =>
      other is HourBlock && other.fromMin == fromMin && other.toMin == toMin;
  @override
  int get hashCode => Object.hash(fromMin, toMin);
}

/// E3 (prijs1; internal notes, E3): a
/// stretch of one day the user typed from a message of the supplier or
/// grid company: "liever niet tussen … en …" ([avoid]: a request to use
/// less, a red Tempo day) or "juist tussen … en …" (free or extra cheap
/// hours). [fromMin] to [toMin] minutes after midnight of [day] on the
/// town's clock, never over midnight. Counts that day only
/// ([Settings.specialToday]); nothing is fetched. JSON `specialWindow`.
class SpecialWindow {
  /// The local date it holds on.
  final DateTime day;
  final int fromMin;
  final int toMin;
  final bool avoid;
  const SpecialWindow(
      {required this.day,
      required this.fromMin,
      required this.toMin,
      required this.avoid});

  /// Whether the wall time [w] (the town's clock) lies in the window. The
  /// start counts, the end does not.
  bool holds(DateTime w) {
    if (w.year != day.year || w.month != day.month || w.day != day.day) {
      return false;
    }
    final m = w.hour * 60 + w.minute;
    return m >= fromMin && m < toMin;
  }

  /// The window as moments (UTC).
  DateTime get startUtc =>
      placeDateUtc(day.year, day.month, day.day, fromMin ~/ 60, fromMin % 60);
  DateTime get endUtc =>
      placeDateUtc(day.year, day.month, day.day, toMin ~/ 60, toMin % 60);

  Map<String, dynamic> toJson() => {
        'day': isoDay(day),
        'from': fromMin,
        'to': toMin,
        if (avoid) 'avoid': true,
      };

  static SpecialWindow? fromJson(Object? j) {
    if (j is! Map) return null;
    final d = j['day'], f = j['from'], t = j['to'];
    if (d is! String || f is! int || t is! int) return null;
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) return null;
    final day = DateTime.tryParse(d);
    if (day == null || f < 0 || t > 1440 || f >= t) return null;
    return SpecialWindow(
        day: DateTime(day.year, day.month, day.day),
        fromMin: f,
        toMin: t,
        avoid: j['avoid'] == true);
  }
}

/// The answer to "Hoe betaal je je stroom?" with what goes with it.
/// Stored only once answered (Settings.contract, JSON `priceContract`;
/// the old key `contract` stays ignored).
/// Review 3-5: at most this many blocks per list are read from JSON (a
/// contract also comes in over the household link). Far above what the
/// screens let anyone enter, so no real contract or preset loses one;
/// the plan walks every block for each quarter.
const kMaxStoredBlocks = 48;

class Contract {
  final ContractKind kind;

  /// [TouPreset.id] for [ContractKind.timeOfUse] where the hours are known
  /// for the whole country or region.
  final String? preset;

  /// Own cheap hours (elsewhere, or instead of a preset).
  final List<HourBlock> blocks;

  /// The whole weekend is cheap (own hours).
  final bool weekendCheap;

  /// [kWeekendBlocks]: own cheap hours on weekend days instead of
  /// [blocks] (a weekend that is only partly cheap).
  final List<HourBlock> weekendBlocks;

  /// [kSeasonBlocks]: own cheap hours in the months [seasonMonths]
  /// instead of [blocks] (a contract with summer and winter hours).
  final List<HourBlock> seasonBlocks;

  /// The months (1-12) [seasonBlocks] hold in.
  final List<int> seasonMonths;

  /// [kMeterOnGmt]: the meter keeps GMT all year (Great Britain), so the
  /// own hours start an hour later by the clock in British Summer Time.
  final bool meterOnGmt;

  /// What a kWh costs per period (optional), in [currency].
  final Map<Band, double> prices;

  /// One price all day (optional), in [currency].
  final double? price;
  final String? currency;

  const Contract({
    required this.kind,
    this.preset,
    this.blocks = const [],
    this.weekendCheap = false,
    this.weekendBlocks = const [],
    this.seasonBlocks = const [],
    this.seasonMonths = const [],
    this.meterOnGmt = false,
    this.prices = const {},
    this.price,
    this.currency,
  });

  Contract copyWith({
    ContractKind? kind,
    String? preset,
    bool clearPreset = false,
    List<HourBlock>? blocks,
    bool? weekendCheap,
    List<HourBlock>? weekendBlocks,
    List<HourBlock>? seasonBlocks,
    List<int>? seasonMonths,
    bool? meterOnGmt,
    Map<Band, double>? prices,
    double? price,
    bool clearPrice = false,
    String? currency,
  }) =>
      Contract(
        kind: kind ?? this.kind,
        preset: clearPreset ? null : preset ?? this.preset,
        blocks: blocks ?? this.blocks,
        weekendCheap: weekendCheap ?? this.weekendCheap,
        weekendBlocks: weekendBlocks ?? this.weekendBlocks,
        seasonBlocks: seasonBlocks ?? this.seasonBlocks,
        seasonMonths: seasonMonths ?? this.seasonMonths,
        meterOnGmt: meterOnGmt ?? this.meterOnGmt,
        prices: prices ?? this.prices,
        price: clearPrice ? null : price ?? this.price,
        currency: currency ?? this.currency,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        if (preset != null) 'preset': preset,
        if (blocks.isNotEmpty) 'blocks': [for (final b in blocks) b.toJson()],
        if (weekendCheap) 'weekend': true,
        if (weekendBlocks.isNotEmpty)
          'weekendBlocks': [for (final b in weekendBlocks) b.toJson()],
        if (seasonBlocks.isNotEmpty)
          'seasonBlocks': [for (final b in seasonBlocks) b.toJson()],
        if (seasonMonths.isNotEmpty) 'seasonMonths': seasonMonths,
        if (meterOnGmt) 'gmt': true,
        if (prices.isNotEmpty)
          'prices': {for (final e in prices.entries) e.key.name: e.value},
        if (price != null) 'price': price,
        if (currency != null) 'currency': currency,
      };

  static Contract? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = ContractKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    if (kind == null) return null;
    // The same upper limit as the input screen ([maxPerKwh]): a file
    // from a move or a housemate with cents typed as euros, or 1e308,
    // does not turn into an absurd or infinite saving.
    final cur = j['currency'] is String ? j['currency'] as String : null;
    final cap = cur == null ? 1e9 : maxPerKwh(cur);
    double? amount(Object? v) => v is num && v.isFinite && v >= 0 && v <= cap
        ? v.toDouble()
        : null;
    // At most [kMaxContractBlocks] blocks per list: a file is not
    // trusted, and every quarter walks all blocks.
    List<HourBlock> blocksOf(Object? l) => [
          if (l is List)
            for (final b in l.take(kMaxContractBlocks))
              if (HourBlock.fromJson(b) case final HourBlock h) h,
        ];
    final prices = <Band, double>{};
    if (j['prices'] is Map) {
      for (final e in (j['prices'] as Map).entries) {
        final b = Band.values.where((b) => b.name == e.key).firstOrNull;
        final v = amount(e.value);
        if (b != null && v != null) prices[b] = v;
      }
    }
    return Contract(
      kind: kind,
      preset: j['preset'] is String ? j['preset'] as String : null,
      blocks: blocksOf(j['blocks']),
      weekendCheap: j['weekend'] == true,
      weekendBlocks: blocksOf(j['weekendBlocks']),
      seasonBlocks: blocksOf(j['seasonBlocks']),
      seasonMonths: [
        if (j['seasonMonths'] is List)
          for (final m in {...(j['seasonMonths'] as List).take(100)})
            if (m is int && m >= 1 && m <= 12) m,
      ],
      meterOnGmt: j['gmt'] == true,
      prices: prices,
      price: amount(j['price']),
      currency: cur,
    );
  }
}

/// Cluster kappa (A-19, 29 November 2026): presets split by state. A
/// choice stored under the old id ([Contract.preset]) in that state now
/// names the new one: Queensland's Solar Sharer has its own hours since
/// 29 November 2026 (au_sharer_qld; before, au_sharer_nsw held there).
const kPresetMoved = <String, Map<String, String>>{
  'au_sharer_nsw': {'AU-QLD': 'au_sharer_qld'},
  // Its own holidays since 25 December 2026.
  'us_unitil_tou': {'US-MA': 'us_unitil_ma'},
};

/// [c] with its preset moved for the state [adm] ([kPresetMoved]).
Contract? withMovedPreset(Contract? c, String? adm) {
  final to = kPresetMoved[c?.preset]?[adm];
  return to == null ? c : c!.copyWith(preset: to);
}

/// Where the user lives, as far as the tariff presets care.
class TariffPlace {
  final Country country;

  /// ISO code of a world town's country ("ES").
  final String? cc;

  /// State or province ("CA-ON").
  final String? adm;
  final Region? region;
  final String placeName;

  /// Location facts (5 December 2026): the place's GeoNames admin-1 name
  /// ([Place.area]: "Madeira", "North Brabant"), or null.
  final String? area;

  /// Where the home is, for its grid company; null when not known.
  final double? lat, lon;
  const TariffPlace(this.country,
      {this.cc,
      this.adm,
      this.region,
      this.placeName = '',
      this.area,
      this.lat,
      this.lon});

  /// The names of the grid companies around the home
  /// ([gridCompaniesAt]), or null when the app cannot know them.
  List<String>? get gridAreas => lat == null || lon == null
      ? null
      : [for (final c in gridCompaniesAt(iso, lat, lon)) c.name];

  /// The ISO country code, also for the ten countries the app knows.
  String get iso =>
      country == Country.world ? (cc ?? '') : country.name.toUpperCase();
}

/// Fixed hours that hold for a whole country or region, with the source.
class TouPreset {
  final String id;

  /// Its name on the bill or in the contract (not translated).
  final String name;

  /// Where the hours come from, shown with them.
  final String source;

  /// The holidays that are cheap all day, if any.
  final HolidaySet? holidays;

  /// The period at a wall-clock time [w] (the town's clock); [holiday]:
  /// [w]'s date is one of [holidays].
  final Band Function(DateTime w, bool holiday) bandAt;

  /// Prices that come with the hours (a regulated price), else none.
  final double? Function(Band b, DateTime w)? priceOf;
  final String? priceCurrency;

  /// The source of [priceOf].
  final String? priceSource;

  /// The periods this preset uses (for the price fields).
  final List<Band> bands;

  /// Hours that hold "meestal": the user confirms them (Netherlands).
  final bool proposal;

  /// A short summary of the cheap hours ("22:00–08:00"), weekend and
  /// holidays as flags.
  final String cheapHours;
  final bool weekendCheap;

  /// The rule of the rule book this preset was made from
  /// (app/regels/tariffs.json): its source, dates and shelf life.
  final TariffRule? rule;

  const TouPreset({
    required this.id,
    required this.name,
    required this.source,
    required this.bandAt,
    required this.bands,
    required this.cheapHours,
    this.holidays,
    this.priceOf,
    this.priceCurrency,
    this.priceSource,
    this.proposal = false,
    this.weekendCheap = false,
    this.rule,
  });

  /// The preset of a [rule] of the rule book.
  factory TouPreset.fromRule(TariffRule r) => TouPreset(
        id: r.id,
        name: r.name,
        source: r.label,
        holidays: r.holidays == null
            ? null
            : HolidaySet.byName(r.holidays!),
        bandAt: r.bandAt,
        priceOf: r.prices.isEmpty ? null : r.priceOf,
        priceCurrency: r.priceCurrency,
        priceSource: r.priceLabel,
        bands: r.bands,
        proposal: r.proposal,
        cheapHours: r.cheapHours,
        weekendCheap: r.weekendCheap,
        rule: r,
      );

  /// R7 (round 4): only where the holiday rows are cheap all day
  /// ([TariffRule.holidaysAllCheap]).
  bool get holidaysCheap =>
      holidays != null && (rule?.holidaysAllCheap ?? true);

  /// u1price (C42): [cheapHours] as they hold on [now] (a period of the
  /// rule may have its own: Portugal 22:30 from July 2027).
  String cheapHoursOn([DateTime? now]) =>
      rule?.cheapHoursOn(ruleDay(now)) ?? cheapHours;

  /// What the reader must know with the hours ("freeCap24"), or null.
  String? get remark => rule?.remark;

  /// Whether the hours hold on [now] and were reviewed in time.
  bool shownOn(DateTime? now) => rule?.meta.shown(ruleDay(now)) ?? true;

  /// Whether the hours start on a later day than [now].
  bool startsAfter(DateTime now) {
    final from = rule?.meta.validFrom;
    return from != null && ruleDay(now).compareTo(from) < 0;
  }
}

/// u2price (D26): the countries where the weekend is Friday and Saturday
/// (Israel and most Arab states; the UAE moved to Saturday–Sunday in
/// 2022). Elsewhere Saturday and Sunday.
/// update 3 (u3bron): checked against the Unicode CLDR 49 week data
/// (cldr-json, supplemental/weekData.json, weekendStart/weekendEnd, read
/// 21 November 2026): these 14 match it one for one. CLDR lacks two
/// countries that also rest on Friday and Saturday: Bangladesh (the
/// government's holiday list for 2026 counts "weekends (Fridays and
/// Saturdays)", Prothom Alo, 6 November 2025) and the Maldives (Friday
/// and Saturday are the public weekly holidays; the President's Office
/// names a Saturday as a working day only as an exception). Sources in
/// internal notes.
const _friSatWeekend = {
  'IL', 'SA', 'EG', 'JO', 'KW', 'QA', 'BH', 'OM', 'IQ', 'DZ', 'SY', 'YE',
  'LY', 'SD', 'BD', 'MV',
};

/// update 3 (u3bron): the other weekends of CLDR 49 (same file):
/// Afghanistan Thursday and Friday, Iran Friday only, India and Uganda
/// Sunday only. Nepal has rested on Saturday and Sunday since April 2026
/// (government decision, published in the Gazette), so the default.
const _otherWeekends = <String, List<int>>{
  'AF': [DateTime.thursday, DateTime.friday],
  'IR': [DateTime.friday],
  'IN': [DateTime.sunday],
  'UG': [DateTime.sunday],
};

/// The weekend days of the country [iso] ([DateTime.weekday] numbers,
/// in order; one or two days): one rule for the car's "only at the
/// weekend" and own hours that are cheap at the weekend, and for the
/// days their texts name.
List<int> weekendDaysFor(String iso) =>
    _otherWeekends[iso] ??
    (_friSatWeekend.contains(iso)
        ? const [DateTime.friday, DateTime.saturday]
        : const [DateTime.saturday, DateTime.sunday]);

/// Whether [day] is a weekend day in the country [iso] ([weekendDaysFor]).
bool isWeekendIn(DateTime day, String iso) =>
    weekendDaysFor(iso).contains(day.weekday);

/// The fixed hours the app knows, with their sources: the rules of
/// app/regels/tariffs.json (core/regelboek.dart), in the file's order.
/// Spain 2.0TD (BOE, Circular 3/2020), Italy F1/F2/F3 and F1/F23 (ARERA),
/// Portugal bi-horária (ERSE; new hours in the second half of 2027),
/// Wallonia bihoraire (CWaPE), Ontario TOU and ULO with the OEB's prices,
/// Australia's Solar Sharer (free midday hours), PG&E E-TOU-C with its
/// prices, and the Dutch dubbeltarief as a proposal. Every preset, also
/// one that does not hold today: [presetsFor] looks at the dates.
final tariffPresets = <TouPreset>[
  for (final r in tariffRules)
    if (r.listed) TouPreset.fromRule(r),
];

/// The grid fees per time of day of the rule book ([TariffRule.gridFee]:
/// Germany, § 14a EnWG Modul 3, one per grid company), by their name.
final gridFeePresets = <TouPreset>[
  for (final r in tariffRules)
    if (r.gridFee) TouPreset.fromRule(r),
]..sort((a, b) => a.source.toLowerCase().compareTo(b.source.toLowerCase()));

/// How long before its first day a grid fee can be picked: the companies
/// publish the hours of a year in the last months of the year before.
const kGridFeeAheadDays = 45;

/// The [gridFeePresets] that hold in the country of [p] on [now] or start
/// within [kGridFeeAheadDays]: the companies around the home first
/// ([gridCompaniesAt]), then those of the town, then by name. Which one
/// counts is never guessed: the user picks the grid company.
List<TouPreset> gridFeesFor(TariffPlace p, {DateTime? now}) {
  final d = now ?? placeNow();
  final ahead = DateTime(d.year, d.month, d.day + kGridFeeAheadDays);
  final here = [
    for (final t in gridFeePresets)
      if ((t.shownOn(d) || (t.startsAfter(d) && t.shownOn(ahead))) &&
          t.rule!.where.any((w) => w.cc == p.iso))
        t,
  ];
  final near = [for (final c in gridCompaniesAt(p.iso, p.lat, p.lon)) c.ruleId];
  int rank(TouPreset t) {
    final i = near.indexOf(t.id);
    if (i >= 0) return i;
    return t.rule!.where.any((w) => w.towns.contains(p.placeName))
        ? near.length
        : near.length + 1;
  }

  // Sorted by rank; within a rank the order by name stays.
  return [
    for (var r = 0; r <= near.length + 1; r++) ...here.where((t) => rank(t) == r),
  ];
}

/// Whether some hour of [day] or the day after differs from the others in
/// [t]: a grid fee may be the same all day in some quarters of the year.
bool gridFeeVaries(TouPreset t, DateTime day) {
  final first = t.bandAt(DateTime(day.year, day.month, day.day), false);
  for (var q = 0; q < 2 * 96; q++) {
    final w = DateTime(day.year, day.month, day.day, 0, q * 15);
    if (t.bandAt(w, false) != first) return true;
  }
  return false;
}

/// The first day after [day] on which the hours of [t] differ, for a grid
/// fee that is the same all day on [day] (a quarter of the year without
/// hours, or a fee picked before it begins). Null when [day] itself
/// differs by the hour, or when no such day comes in the fee's dates.
DateTime? gridFeeVariesFrom(TouPreset t, DateTime day) {
  bool varies(DateTime d) {
    final first = t.bandAt(DateTime.utc(d.year, d.month, d.day), false);
    for (var q = 1; q < 96; q++) {
      if (t.bandAt(DateTime.utc(d.year, d.month, d.day, 0, q * 15), false) !=
          first) {
        return true;
      }
    }
    return false;
  }

  if (varies(day)) return null;
  for (var i = 1; i <= 366; i++) {
    final d = DateTime(day.year, day.month, day.day + i);
    if (varies(d)) return d;
  }
  return null;
}

/// Denmark's grid tariff (not a contract the user picks): almost every
/// grid company charges per hour, highest 17–21, lowest 0–6. Also for a
/// fixed supplier price, so this is what "Weet ik niet" means there.
final dkGridSchedule =
    TouPreset.fromRule(tariffRules.firstWhere((r) => r.id == 'dk_net'));

/// u1price (C20): whether Denmark's common grid hours ([dkGridSchedule])
/// hold on [now]: in force and reviewed in time, as every preset
/// ([presetsFor]). Past its shelf life (or revoked) the hours are no
/// longer used: one price, until the rule is looked at again.
bool dkGridShown([DateTime? now]) => dkGridSchedule.shownOn(now);

/// The common grid hours, or one price ([Band.mid]) once they no longer
/// hold ([dkGridShown]).
Band _dkGrid(DateTime w, bool holiday) =>
    dkGridShown() ? dkGridSchedule.bandAt(w, holiday) : Band.mid;

/// The presets for [p] on [now]: only where the research found the hours
/// fixed for the whole country or region (§2), while the rule holds and
/// was reviewed in time (core/regelboek.dart). Elsewhere, and after a
/// rule's shelf life: own hours.
List<TouPreset> presetsFor(TariffPlace p, {DateTime? now}) {
  final gridAreas = p.gridAreas;
  final out = [
    for (final t in tariffPresets)
      if (t.rule?.whereFor(p.iso, p.adm, p.region, p.placeName,
                  area: p.area, gridAreas: gridAreas) !=
              null &&
          t.shownOn(now))
        t,
  ];
  // Location facts (5 December 2026): in Noord-Brabant and Limburg the
  // grid is almost all Enexis Zuid's (cheap from 21:00): its hours come
  // first there. Only the order: the user still chooses (both stay).
  if (p.iso == 'NL' && _enexisZuidAreas.contains(p.area)) {
    final i = out.indexWhere((t) => t.id == 'nl_dubbel_zuid');
    if (i > 0) out.insert(0, out.removeAt(i));
  }
  return out;
}

/// The provinces of Enexis Zuid, as GeoNames names them ([Place.area]).
const _enexisZuidAreas = {'North Brabant', 'Limburg'};

/// The preset chosen at once when "Goedkoper op vaste uren" is picked:
/// only where one set of hours holds for everyone there (not a proposal,
/// not one of several plans, not a tariff of one company:
/// [TariffWhere.auto]). A plan that must be asked for (Wallonia's Impact)
/// stands in the list too, but does not take that choice away.
TouPreset? defaultPresetFor(TariffPlace p, {DateTime? now}) {
  final l = [
    for (final t in presetsFor(p, now: now))
      if (t.rule
              ?.whereFor(p.iso, p.adm, p.region, p.placeName,
                  area: p.area, gridAreas: p.gridAreas)
              ?.auto ??
          false)
        t,
  ];
  return l.length == 1 && !l.first.proposal ? l.first : null;
}

/// Fixer 64 (review 170): Danish VAT (moms) is 25 % (momsloven § 33,
/// stk. 1); the grid companies' Nettarif C ([GridTariff]) is without it,
/// as the hourly-price path adds it too ([AllInFormula.perKwhAt]).
const kDkVatFactor = 1.25;

/// What a moment costs, for one household.
class TariffSchedule {
  /// The preset, or null for own hours.
  final TouPreset? preset;
  final List<HourBlock> blocks;
  final bool weekendCheap;

  /// [Contract.weekendBlocks]: the own cheap hours on [weekendDays].
  final List<HourBlock> weekendBlocks;

  /// [Contract.seasonBlocks]: the own cheap hours in [seasonMonths].
  final List<HourBlock> seasonBlocks;
  final List<int> seasonMonths;

  /// Own prices per period, in [currency] (they go before a preset's).
  final Map<Band, double> ownPrices;

  /// One own price all day (the [Band.mid] hours of Solar Sharer).
  final double? ownPrice;
  final String? currency;

  /// u2price (D26): the days [weekendCheap] means ([weekendDaysFor]).
  final List<int> weekendDays;

  /// [Contract.meterOnGmt]: the own [blocks] are GMT hours.
  final bool meterOnGmt;

  const TariffSchedule({
    this.preset,
    this.blocks = const [],
    this.weekendCheap = false,
    this.weekendBlocks = const [],
    this.seasonBlocks = const [],
    this.seasonMonths = const [],
    this.weekendDays = const [DateTime.saturday, DateTime.sunday],
    this.meterOnGmt = false,
    this.ownPrices = const {},
    this.ownPrice,
    this.currency,
    this.grid,
    this.special,
    this.restMid = false,
  });

  /// Persona audit F3 (§ 14a EnWG Modul 3, [Settings.gridCheapBlocks]):
  /// outside [blocks] the hours are normal, not expensive: the grid
  /// operator's cheap hours next to a fixed price.
  final bool restMid;

  /// E3 (prijs1): today's own window ([SpecialWindow]), or null. It
  /// changes the period the plan sees ([bandAt]), never a price
  /// ([priceAt]): a request to use less is no price, and free hours have
  /// no price the app knows.
  final SpecialWindow? special;

  /// This schedule with [w] as its [special] window.
  TariffSchedule withSpecial(SpecialWindow? w) => w == special
      ? this
      : TariffSchedule(
          preset: preset,
          blocks: blocks,
          weekendCheap: weekendCheap,
          weekendBlocks: weekendBlocks,
          seasonBlocks: seasonBlocks,
          seasonMonths: seasonMonths,
          weekendDays: weekendDays,
          meterOnGmt: meterOnGmt,
          ownPrices: ownPrices,
          ownPrice: ownPrice,
          currency: currency,
          grid: grid,
          special: w,
          restMid: restMid);

  /// Denmark: the tariff of the grid company the user picked (null:
  /// "Weet ik niet", then [dkGridSchedule]).
  final GridTariff? grid;

  /// Denmark's grid tariff (the company's, or the common 17–21 rule).
  bool get isDkGrid => grid != null || preset?.id == dkGridSchedule.id;

  Band bandAt(DateTime wall) {
    final w = special;
    if (w != null && w.holds(wall)) return w.avoid ? Band.peak : Band.low;
    return _baseBand(wall);
  }

  /// The period at [wall] without [special].
  Band _baseBand(DateTime wall) {
    final g = grid;
    if (g != null) {
      final day = g.dayPrices(wall);
      // Outside the file's days: the common rule, as "Weet ik niet".
      if (day == null) return _dkGrid(wall, false);
      final lo = day.reduce((a, b) => a < b ? a : b);
      final hi = day.reduce((a, b) => a > b ? a : b);
      final v = day[wall.hour];
      // One price all day: every hour the same (a flat day).
      if (hi - lo < 1e-6) return Band.mid;
      if (v <= lo + 1e-6) return Band.offPeak;
      if (v >= hi - 1e-6) return Band.peak;
      return Band.mid;
    }
    final p = preset;
    if (p != null) {
      final h = p.holidays;
      return p.bandAt(wall, h != null && isHoliday(h, wall));
    }
    // A meter on GMT: in British Summer Time the clock is an hour ahead.
    // Its day counts too (00:30 on Saturday is still Friday on the meter).
    final clock = meterOnGmt && isBritishSummerTime(wall)
        ? DateTime(wall.year, wall.month, wall.day, wall.hour - 1,
            wall.minute)
        : wall;
    if (weekendCheap && weekendDays.contains(clock.weekday)) {
      return Band.offPeak;
    }
    final m = clock.hour * 60 + clock.minute;
    // kWeekendBlocks: a weekend that is only partly cheap has its own hours.
    List<HourBlock> setOn(DateTime day) => weekendBlocksEnabled &&
            weekendBlocks.isNotEmpty &&
            weekendDays.contains(day.weekday)
        ? weekendBlocks
        // kSeasonBlocks: other own hours in some months (summer/winter).
        : seasonBlocksEnabled &&
                seasonBlocks.isNotEmpty &&
                seasonMonths.contains(day.month)
            ? seasonBlocks
            : blocks;
    // A block over midnight belongs to the day it starts: Friday's
    // 23:00–07:00 still holds at 03:00 on Saturday.
    final yesterday = DateTime(clock.year, clock.month, clock.day - 1);
    final cheap = setOn(clock).any((b) => b.contains(m)) ||
        setOn(yesterday)
            .any((b) => b.toMin <= b.fromMin && m < b.toMin);
    return cheap
        ? Band.offPeak
        : restMid
            ? Band.mid
            : Band.peak;
  }

  /// The price of a kWh at [wall] in [currency], or null when unknown.
  /// Denmark with a grid company: only the grid tariff (DKK), with the
  /// 25 % moms the household pays on it ([kDkVatFactor]); the rest of the
  /// price is the same at every hour, so differences between hours are
  /// right and never too large.
  double? priceAt(DateTime wall) {
    final g = grid;
    if (g != null) {
      if (currency != 'DKK') return null;
      final p = g.priceAt(wall);
      return p == null ? null : p * kDkVatFactor;
    }
    final b = _baseBand(wall);
    final own = ownPrices[b];
    if (own != null) return own;
    final p = preset;
    // 9.17: the preset's own prices (without taxes) only when no own
    // price is typed: one typed price next to a preset's would mix prices
    // with and without tax. Prices that hold in any currency (Solar
    // Sharer's free hours) always count.
    if (p?.priceOf != null &&
        (p!.priceCurrency == null ||
            (p.priceCurrency == currency && ownPrices.isEmpty))) {
      final v = p.priceOf!(b, wall);
      if (v != null) return v;
    }
    // Solar Sharer: the hours that are not free cost the one own price.
    // Cluster kappa (A-19, 29 November 2026): also the evening peak of
    // Queensland (16–21) without a typed peak price. That price is lower
    // than the real one, so a run moved out of the evening never saves
    // more in the sum than it does on the bill.
    if (b != Band.low && ownPrice != null) return ownPrice;
    // A tariff that got its cheapest period later: whoever typed prices
    // before had no field for it. The off-peak price holds until then; the
    // real one is lower, so no sum says too much.
    if (b == Band.low && _lowAddedLater.contains(p?.id)) {
      return ownPrices[Band.offPeak];
    }
    return null;
  }

  /// Cluster kappa (A-19): Solar Sharer's daily cap on the free hours
  /// ([TouPreset.remark] "freeCap24"): at most [kFreeCapKwh] a day free.
  bool get freeCap => preset?.remark == 'freeCap24';

  /// What a kWh above the cap costs: "the cheapest rate charged for usage
  /// at other times of the day" (Energy Made Easy; QCA: the day rate):
  /// the lowest price the household typed for another period, or null.
  double? get freeCapPrice {
    final known = [
      for (final e in ownPrices.entries)
        if (e.key != Band.low) e.value,
      ?ownPrice,
    ];
    return known.isEmpty ? null : known.reduce((a, b) => a < b ? a : b);
  }
}

/// Presets of 1.0.34 that had no [Band.low] there and have one now.
const _lowAddedLater = {'us_aps_tou_4_7'};

/// Cluster kappa (A-19, 29 November 2026): the most a Solar Sharer
/// household uses free per day in the free hours (AER, Energy Made Easy:
/// "the first 24 kilowatt-hours (kWh) of electricity you use is free";
/// QCA tariff 12F: "up to 24 kWh of electricity per day free of charge").
const kFreeCapKwh = 24.0;

/// Whether the UK clock at [wall] (UK wall time) is on British Summer
/// Time: gov.uk, the clocks go forward "at 1am on the last Sunday in
/// March" and back "at 2am on the last Sunday in October".
bool isBritishSummerTime(DateTime wall) {
  DateTime lastSunday(int month) {
    var d = DateTime(wall.year, month + 1, 0);
    while (d.weekday != DateTime.sunday) {
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return d;
  }

  // On the fields, not with a Duration: on the day the clocks change a
  // day is not 24 hours long in a local DateTime.
  final m = lastSunday(3), o = lastSunday(10);
  final on = DateTime(m.year, m.month, m.day, 2);
  final off = DateTime(o.year, o.month, o.day, 2);
  final t = DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute);
  return !t.isBefore(on) && t.isBefore(off);
}

/// The periods [c] has prices for: its preset's ([TouPreset.bands]) or,
/// with own hours, cheap and dear. Prices of other periods (left from
/// another preset) do not count.
List<Band> contractBands(Contract c, TariffPlace place) =>
    presetsFor(place).where((p) => p.id == c.preset).firstOrNull?.bands ??
    const [Band.offPeak, Band.peak];

/// Whether the clocks of [iso] follow the UK's (Great Britain and the
/// Crown Dependencies Jersey, Guernsey and the Isle of Man).
bool usesBritishClock(String iso) =>
    const {'GB', 'JE', 'GG', 'IM'}.contains(iso);

/// The schedule for a household, or null where the hour makes no
/// difference to the price (one price, or "weet ik niet" outside
/// Denmark), for dynamic contracts (data/day_prices.dart) and off-grid.
TariffSchedule? scheduleFor(Contract? c, TariffPlace place,
    {required String? currency, bool offGrid = false, GridTariff? dkGrid}) {
  if (offGrid) return null;
  final kind = c?.kind ?? ContractKind.unknown;
  if (kind == ContractKind.dynamic) return null;
  final own = c != null && c.currency == currency ? c : null;
  final prices = own?.prices ?? const <Band, double>{};
  if (kind == ContractKind.timeOfUse) {
    final p = presetsFor(place).where((p) => p.id == c!.preset).firstOrNull;
    if (p != null) {
      return TariffSchedule(
          preset: p,
          ownPrices: prices,
          // The one price is Solar Sharer's price outside the free hours;
          // elsewhere it is only there to compare (contract check).
          ownPrice: p.id.startsWith('au_') ? own?.price : null,
          currency: currency);
    }
    if (c!.blocks.isNotEmpty ||
        c.weekendCheap ||
        (weekendBlocksEnabled && c.weekendBlocks.isNotEmpty) ||
        (seasonBlocksEnabled && c.seasonBlocks.isNotEmpty)) {
      return TariffSchedule(
          blocks: c.blocks,
          weekendCheap: c.weekendCheap,
          weekendBlocks: c.weekendBlocks,
          seasonBlocks: c.seasonBlocks,
          seasonMonths: c.seasonMonths,
          weekendDays: weekendDaysFor(place.iso),
          meterOnGmt: meterOnGmtEnabled && usesBritishClock(place.iso) && c.meterOnGmt,
          ownPrices: prices,
          currency: currency);
    }
  }
  // Denmark: the grid tariff counts whatever the supplier's price; the
  // grid company's own tariff when the user picked it.
  if (place.iso == 'DK') {
    if (dkGrid != null) return TariffSchedule(grid: dkGrid, currency: currency);
    // u1price (C20): the common hours only while that rule holds.
    if (dkGridShown()) return TariffSchedule(preset: dkGridSchedule);
  }
  return null;
}

/// The quarters of [day] (a local date) ranked for the planner
/// ([priceAdvice]): peak is "expensive" (never planned), cheap periods
/// "cheap". [PriceHour.mean] is the period's order, not a price.
List<PriceHour> tariffQuarters(TariffSchedule t, DateTime day) {
  final start = placeDateUtc(day.year, day.month, day.day);
  final end = placeDateUtc(day.year, day.month, day.day + 1);
  const q = Duration(minutes: 15);
  final out = <PriceHour>[];
  for (var u = start; u.isBefore(end); u = u.add(q)) {
    // R12 #21: the fields on the town's clock, also on a night the
    // phone's own clock skips an hour.
    final b = t.bandAt(placeFields(u));
    out.add(PriceHour(
        startUtc: u,
        endUtc: u.add(q),
        mean: b.index.toDouble(),
        rank: switch (b) {
          Band.peak => PriceRank.expensive,
          Band.mid => PriceRank.normal,
          _ => PriceRank.cheap,
        }));
  }
  return out;
}

/// E4 (internal notes, E4; flag
/// [cheapEdgeMarginEnabled]): how far from the edge of the cheap hours
/// the plan keeps a run when it can. The meter's clock can differ a bit
/// from the real time (complaints about meter clocks and Economy 7
/// meters, same note). OWN CHOICE, not from a source: two quarters.
const kCheapEdgeMargin = Duration(minutes: 30);

/// E4: what a quarter in that margin adds to the planner's cost
/// ([PriceHour.planBias]). Far smaller than any difference between two
/// prices (band numbers or the user's own prices), far larger than the
/// planner's rounding (1e-9): it only picks between moments that cost
/// the same, so a run never goes to a dearer moment for it. OWN CHOICE.
const kCheapEdgeBias = 1e-4;

/// E4: whether the quarter that starts at [u] is cheap but lies within
/// [margin] of a quarter that is not cheap (the edge of the cheap hours)
/// on [t]'s clock.
bool nearCheapEdge(TariffSchedule t, DateTime u,
    {Duration margin = kCheapEdgeMargin}) {
  const q = Duration(minutes: 15);
  if (!t.bandAt(placeFields(u)).cheap) return false;
  final n = margin.inMinutes ~/ q.inMinutes;
  for (var k = 1; k <= n; k++) {
    if (!t.bandAt(placeFields(u.subtract(q * k))).cheap) return true;
    if (!t.bandAt(placeFields(u.add(q * k))).cheap) return true;
  }
  return false;
}

/// E4: whether a run from [startUtc] for [length] touches the margin at
/// the edge of the cheap hours ([nearCheapEdge]): it did not fit with the
/// margin, and "Waarom?" says so.
bool runAtCheapEdge(TariffSchedule t, DateTime startUtc, Duration length,
    {Duration margin = kCheapEdgeMargin}) {
  const q = Duration(minutes: 15);
  final end = startUtc.add(length);
  // The quarters the run lies in, from the quarter of its start.
  final m = startUtc.toUtc().minute % 15;
  var u = startUtc.subtract(Duration(
      minutes: m,
      seconds: startUtc.second,
      milliseconds: startUtc.millisecond,
      microseconds: startUtc.microsecond));
  for (; u.isBefore(end); u = u.add(q)) {
    if (nearCheapEdge(t, u, margin: margin)) return true;
  }
  return false;
}

/// E4: [hours] ([tariffQuarters]) with [kCheapEdgeBias] on each quarter
/// near the edge of the cheap hours. The rank and the band stay: what
/// the card names as the cheap hours does not change.
List<PriceHour> withCheapEdge(TariffSchedule t, List<PriceHour> hours,
        {Duration margin = kCheapEdgeMargin}) =>
    [
      for (final h in hours)
        nearCheapEdge(t, h.startUtc, margin: margin)
            ? PriceHour(
                startUtc: h.startUtc,
                endUtc: h.endUtc,
                mean: h.mean,
                rank: h.rank,
                costValue: h.costValue,
                tariffPeak: h.tariffPeak,
                planBias: h.planBias + kCheapEdgeBias,
                steps: h.steps)
            : h,
    ];

/// E3 (prijs1): hourly prices ([rankHours]) with today's own window
/// [w]: an hour that touches a "liever niet" window is dear (never
/// planned); an hour wholly inside a "juist" window is cheap and, for
/// the choice only ([PriceHour.costValue]), [kNoticeableSpread] below
/// the cheapest hour of [hours], so the plan picks it. The exchange price
/// itself ([PriceHour.mean]) stays: what the card says an hour costs on
/// the exchange does not change. Null [w]: [hours] as they are.
List<PriceHour> withSpecialWindow(List<PriceHour> hours, SpecialWindow? w) {
  if (w == null || hours.isEmpty) return hours;
  final from = w.startUtc, to = w.endUtc;
  final lo = hours.map((h) => h.cost).reduce((a, b) => a < b ? a : b);
  return [
    for (final h in hours)
      if (w.avoid && h.startUtc.isBefore(to) && h.endUtc.isAfter(from))
        PriceHour(
            startUtc: h.startUtc,
            endUtc: h.endUtc,
            mean: h.mean,
            rank: PriceRank.expensive,
            costValue: h.costValue,
            tariffPeak: h.tariffPeak,
            planBias: h.planBias,
            steps: h.steps,
            spreadScale: h.spreadScale,
            est: h.est)
      else if (!w.avoid &&
          !h.startUtc.isBefore(from) &&
          !h.endUtc.isAfter(to))
        PriceHour(
            startUtc: h.startUtc,
            endUtc: h.endUtc,
            mean: h.mean,
            rank: PriceRank.cheap,
            costValue: lo - kNoticeableSpread * h.spreadScale,
            // Not dear for the plan any more (Denmark's 17-21).
            tariffPeak: false,
            planBias: 0,
            steps: h.steps,
            spreadScale: h.spreadScale,
            est: h.est)
      else
        h,
  ];
}

/// update 4 (a50 #20): which quarters of a day ([tariffQuarters]) a line
/// that names "the cheap hours" counts. Normally every cheap one (both
/// cheap bands). A day that is cheap in every quarter but at two prices
/// (Ontario ULO at the weekend: 23:00–07:00 ultra-low, the rest
/// off-peak) is no "cheap all day": then only its cheapest band counts.
bool Function(PriceHour) cheapIn(List<PriceHour> day) {
  if (day.isEmpty || !day.every((q) => q.rank == PriceRank.cheap)) {
    return (q) => q.rank == PriceRank.cheap;
  }
  final lo = day.map((q) => q.mean).reduce((a, b) => a < b ? a : b);
  return (q) => q.mean == lo;
}

/// The cheap stretch of [t] that a run from [startUtc] for [length] runs
/// into, when it begins outside the cheap hours; else null.
Span? cheapPartOf(TariffSchedule t, DateTime startUtc, Duration length) {
  const q = Duration(minutes: 15);
  bool cheap(DateTime u) => t.bandAt(placeFields(u)).cheap;
  if (cheap(startUtc)) return null;
  final ms = startUtc.millisecondsSinceEpoch;
  final end = startUtc.add(length);
  for (var u = DateTime.fromMillisecondsSinceEpoch(
              ms - ms % q.inMilliseconds, isUtc: true)
          .add(q);
      u.isBefore(end);
      u = u.add(q)) {
    if (!cheap(u)) continue;
    var to = u;
    for (var n = 0; n < 96 && cheap(to); n++) {
      to = to.add(q);
    }
    return (fromUtc: u, toUtc: to);
  }
  return null;
}

/// Hand-started runs and the price of "a normal moment": the mean price
/// over 07:00–22:00 of that day (design §5), or over the hours of the
/// user's own [habit]. Null when a price in those hours is unknown.
double? normalPrice(TariffSchedule t, DateTime day, {WashHabit? habit}) {
  final start = placeDateUtc(day.year, day.month, day.day, habit?.fromHour ?? 7);
  final end = placeDateUtc(day.year, day.month, day.day, habit?.toHour ?? 22);
  var sum = 0.0;
  var n = 0;
  for (var u = start;
      u.isBefore(end);
      u = u.add(const Duration(minutes: 15))) {
    // Update 1 (u1msg): fields only ([placeFields], as tariffQuarters).
    final p = t.priceAt(placeFields(u));
    if (p == null) return null;
    sum += p;
    n++;
  }
  return n == 0 ? null : sum / n;
}

/// What one run at [startUtc] saves against a normal moment of its day
/// (or of the user's [habit]): kWh × (normal − what the run pays). The
/// washer, dishwasher and dryer pay per quarter as their kWh spread over
/// the run ([runPieces], from REFIT) when [applianceId] and [length] are
/// given; own appliances evenly over the run (update 4, #14). Never
/// below zero. Null
/// without the prices.
double? runSaving(TariffSchedule t, DateTime startUtc, double kwh,
    {String? applianceId, Duration? length, WashHabit? habit}) {
  final w = placeFields(startUtc);
  final normal = normalPrice(t, DateTime(w.year, w.month, w.day), habit: habit);
  var at = applianceId != null && length != null
      ? runPrice(applianceId, startUtc, length, (u) => t.priceAt(placeFields(u)))
      : t.priceAt(w);
  if (normal == null || at == null) return null;
  // Cluster kappa (A-19): Solar Sharer's 24 kWh a day. What one run uses
  // in the free hours above the cap costs the cheapest other price. One
  // run of the app's appliances stays far below it, and the rest of the
  // house is not known: so this only keeps the sum from counting more
  // than 24 kWh free for one run, never less.
  if (t.freeCap) {
    final share = applianceId != null && length != null
        ? runPieces(applianceId, startUtc, length)
            .where((p) => t.bandAt(placeFields(p.fromUtc)) == Band.low)
            .fold(0.0, (a, p) => a + p.share)
        : (t.bandAt(w) == Band.low ? 1.0 : 0.0);
    final over = kwh * share - kFreeCapKwh;
    if (over > 0) {
      final capPrice = t.freeCapPrice;
      if (capPrice == null) return null;
      at += over * capPrice / kwh;
    }
  }
  final d = normal - at;
  // A hair above zero on a flat day is rounding of the mean, not a saving.
  return d > 1e-9 ? kwh * d : 0;
}

/// One day's plan on the price: when each appliance is cheapest.
class TariffDay {
  final List<CheapRun> runs;

  /// Every moment of the day costs the same: no time advice.
  final bool flat;

  /// The period of a flat day.
  final Band? flatBand;

  /// The longest dear stretch still to come.
  final Span? expensive;

  /// R8 #4: from [planTariffDay]'s `nowUtc` to the day's end every
  /// quarter costs the same, and no run goes to a cheaper hour after it:
  /// the time does not matter any more today. No runs then.
  final bool restFlat;

  /// The first cheap stretch of the next day, if any: with [restFlat],
  /// and for an appliance that has no moment left today.
  final Span? nextCheap;

  /// A-15: what the own end times do on the price
  /// ([PriceAdvice.readyBy]).
  final Map<String, ReadyByPrice> readyBy;

  const TariffDay(
      {this.readyBy = const {},
      this.runs = const [],
      this.flat = false,
      this.flatBand,
      this.expensive,
      this.restFlat = false,
      this.nextCheap});
}

/// The plan on the price for [day]. [nowUtc]: from when (today: now;
/// another day: its morning). [sunPlan]: with panels the sun goes first
/// (only what does not fit in the sun, or a grey day); null without
/// panels. [timers]: false for a day other than today (a timer is set
/// that morning, its reach is not known yet). [quiet]: hours no run may
/// touch ([QuietHours], r4-b2).
TariffDay planTariffDay(
  TariffSchedule t,
  DateTime day, {
  required DateTime nowUtc,
  required List<Appliance> appliances,
  required bool someoneHome,
  int? homecomingHour,
  DayPlan? sunPlan,
  Map<String, DateTime?> started = const {},
  Map<String, DateTime> lastNight = const {},
  bool timers = true,
  QuietHours? quiet,
  bool nextDayOk = true,
  bool? tomorrowHome,
  bool oneAtATime = false,
  bool? edgeMargin,
  bool Function(DateTime utc)? sunCost,
}) {
  // E4 ([edgeMargin], default [cheapEdgeMarginEnabled]): runs kept away
  // from the edge of the cheap hours when that costs nothing.
  final margin = edgeMargin ?? cheapEdgeMarginEnabled;
  final plain = tariffQuarters(t, day);
  final hours = margin ? withCheapEdge(t, plain) : plain;
  final bands = {for (final h in hours) h.mean};
  final tomorrow = DateTime(day.year, day.month, day.day + 1);
  final nextPlain = tariffQuarters(t, tomorrow);
  final next = margin ? withCheapEdge(t, nextPlain) : nextPlain;
  // u2price (D53): fixed hours are not always "the same tomorrow". Before
  // a weekend or holiday that is cheap all day (Spain's P3, Italy's F23
  // Saturday, F3 Sunday, own hours with a cheap weekend), the plan looks
  // at tomorrow's daytime too, as on hourly prices: not the washer and
  // dryer in today's mid band while tomorrow is cheap from morning on.
  // [nextDayOk]: not into a day of the away period
  // ([Settings.planIntoNextDay]); [tomorrowHome]: someone home then.
  bool cheapDaytime(List<PriceHour> qs, DateTime d) {
    final from = placeDateUtc(d.year, d.month, d.day, kAwakeFromHour);
    final to = placeDateUtc(d.year, d.month, d.day, kAwakeUntilHour);
    return qs
        .where((h) => !h.startUtc.isBefore(from) && h.startUtc.isBefore(to))
        .every((h) => h.rank == PriceRank.cheap);
  }

  final nextDaytime =
      nextDayOk && cheapDaytime(next, tomorrow) && !cheapDaytime(hours, day);
  // update 4 (a50 #20): one price all day is "the time does not matter",
  // unless that price is not cheap and tomorrow's daytime is (own hours
  // with only a cheap weekend, on a Friday): then the plan waits for it.
  // The last day of a season with one price, before one with a cheap
  // night (a grid fee per quarter of the year): the coming night is
  // already cheaper, so a run may wait for it as on any other evening.
  final nextNight = bands.length == 1 &&
      next.any((h) =>
          h.rank == PriceRank.cheap &&
          h.startUtc.isBefore(placeDateUtc(tomorrow.year, tomorrow.month,
              tomorrow.day, kAwakeFromHour)));
  if (bands.length == 1) {
    final band = Band.values[bands.first.toInt()];
    if (band.cheap || !(nextDaytime || nextNight)) {
      return TariffDay(flat: true, flatBand: band);
    }
  }
  final plan = sunPlan ??
      const DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
  // u1plan (C14, S3): without the timer's reach, every other field as it
  // is ([Appliance.copyWith]); the hand-written copy lost the user's own
  // kWh per run, so the pair search weighed the washer at 0.65 kWh.
  final list = timers
      ? appliances
      : [for (final a in appliances) a.copyWith(noTimerReach: true)];
  final advice = priceAdvice(
    hours: hours,
    nextHours: next,
    plan: plan,
    appliances: list,
    day: day,
    nowUtc: nowUtc,
    isToday: true,
    someoneHome: someoneHome,
    homecomingHour: homecomingHour,
    started: started,
    lastNight: lastNight,
    priceAt: (u) => t.priceAt(placeFields(u)),
    quiet: quiet,
    nextDaytime: nextDaytime,
    nextDayHome: tomorrowHome ?? someoneHome,
    oneAtATime: oneAtATime,
    // update 4 (a50 #19): band numbers, no exchange prices.
    exchange: false,
    // 10 December 2026: a net feed-in above the price
    // (`Settings.sunCostsFeedIn`).
    sunCost: sunCost,
  );
  // update 4 (a50 #20): nothing to wait for after all: one price today.
  if (bands.length == 1 &&
      (advice.cheapest.isEmpty ||
          (!nextDaytime &&
              advice.cheapest.every((r) =>
                  r.endUtc.isBefore(next.first.startUtc))))) {
    return TariffDay(flat: true, flatBand: Band.values[bands.first.toInt()]);
  }
  // R8 #4: the rest of the day has one price, and every run stays in it
  // (none waits for a cheaper night): any hour is "the least dear", so
  // none is picked.
  final rest = {
    for (final h in hours)
      if (h.endUtc.isAfter(nowUtc)) h.mean
  };
  final restMean = rest.length == 1 ? rest.first : null;
  double? meanAt(DateTime u) {
    for (final h in [...hours, ...next]) {
      if (!u.isBefore(h.startUtc) && u.isBefore(h.endUtc)) return h.mean;
    }
    return null;
  }

  Span? cheapNext() {
    Span? cheap;
    for (final h in next) {
      if (h.rank != PriceRank.cheap) {
        if (cheap != null) break;
        continue;
      }
      cheap = (fromUtc: cheap?.fromUtc ?? h.startUtc, toUtc: h.endUtc);
    }
    return cheap;
  }

  // u2price (D1): only when that one price is NOT a cheap band. A cheap
  // block that runs past midnight (22:00–06:00, 23:00–07:00) is "one
  // price" from its start to midnight too; there the planned runs (the
  // dishwasher now, the washer done before getting up) are the advice,
  // not "the time no longer matters, cheap tomorrow 00:00".
  if (restMean != null &&
      !Band.values[restMean.toInt()].cheap &&
      advice.cheapest.isNotEmpty &&
      advice.cheapest.every((r) => meanAt(r.startUtc) == restMean)) {
    return TariffDay(restFlat: true, nextCheap: cheapNext());
  }
  return TariffDay(
      runs: advice.cheapest,
      expensive: advice.expensive,
      nextCheap: nextDayOk ? cheapNext() : null,
      readyBy: advice.readyBy);
}
