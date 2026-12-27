import '../core/place_clock.dart';
import '../core/regelboek.dart';
import '../l10n/language.dart';
import 'places.dart';
import 'regelboek_gen.dart';
import 'world_savings.dart';

/// Currencies of the supported countries.
enum Currency { eur, chf, gbp, dkk }

/// What a kWh used at home is worth more than one exported: a cautious
/// range in [currency] (ISO 4217, "EUR", "SEK") per kWh.
class SavingsGap {
  final double low;
  final double high;
  final String currency;

  /// Set while self-use saves nothing yet (net metering until then): the
  /// range is what it is worth from that year on.
  final int? fromYear;

  /// What a kWh used at home saves while the household still nets: its
  /// feed-in costs ("terugleverkosten", own tariff only; internal notes
  /// strategie-nl-2026-11.md §4.4). Before [fromYear] (when set) this is
  /// the amount that counts now; without [fromYear] the range itself is it.
  final double? whileNetting;
  const SavingsGap(this.low, this.high, this.currency,
      {this.fromYear, this.whileNetting});

  /// What a kWh used at home is worth in [year] (the low end): [low], or
  /// before [fromYear] [whileNetting]; null while nothing counts yet.
  double? lowIn(int year) =>
      fromYear == null || year >= fromYear! ? low : whileNetting;
}

/// The local name of the closed net-metering scheme some households here
/// still have, or null where there is none to ask about: for
/// [Country.world] the town's country code [placeCc] in
/// [legacyNettingSchemes]; in Belgium Wallonia's compensation (the meter
/// that runs backwards), which installations from before 2024 keep until
/// the end of 2030 (research 25-10-2026, internal notes).
/// [adm] is the world town's state or province ("US-CA"): its own scheme
/// overrides the country's ([worldLegacySchemeFor]).
String? legacySchemeFor(Country c, String? placeCc, Region? region,
        {String? adm, DateTime? now, String? town}) =>
    legacyRuleFor(c, placeCc, region, adm: adm, now: now, town: town)?.name;

/// The rule behind [legacySchemeFor]: with its form (research of
/// 29 November 2026: netting, or a fixed feed-in above the price).
/// Cluster kappa (29 November 2026): [town] is the place name, for the
/// rules of some towns only (data/world_savings.dart).
LegacyRule? legacyRuleFor(Country c, String? placeCc, Region? region,
        {String? adm, DateTime? now, String? town}) =>
    c == Country.world
        ? worldLegacyRuleFor(placeCc, adm, now: now, town: town)
        // Persona audit F4: a whole country too (Germany's old EEG
        // payment), not only a region (Wallonia).
        : ruleAt(legacyRules, ruleWhere(c, region), ruleDay(now));

/// Decision of 29 November 2026: whether the place has an amount that a
/// yes to its old scheme hides. Where it has none, a yes pauses only the
/// money advice; the sun times stay. [plugIn]: a balcony set, with its
/// own amount where the country has one (10 December 2026).
bool legacyHidesAmountFor(Country c, String? placeCc,
        {Region? region,
        String? adm,
        DateTime? now,
        String? town,
        bool plugIn = false}) =>
    savingsGapFor(c, placeCc,
        now: now, region: region, adm: adm, town: town, plugIn: plugIn) !=
    null;

/// Research of 29 November 2026: whether the old scheme a household says
/// it still has pays a fixed feed-in above the price (Israel 2008–2014,
/// Queensland's and South Australia's 44 c) instead of netting: then
/// exporting earns more than using at home ([NoMoney.exportMore]).
bool legacyPaysFeedIn(Country c, String? placeCc, Region? region,
        {String? adm, DateTime? now, String? town}) =>
    legacyRuleFor(c, placeCc, region, adm: adm, now: now, town: town)?.form ==
    LegacyForm.feedInAbovePrice;

/// The savings gap for a roof: the detailed country's (per [region] where
/// it differs), or for [Country.world] that of the town's country code
/// [placeCc], or of its state or province [adm] where that has its own
/// ([worldGapFor]). Null where it was not researched or the region nets
/// ([regionNets]), and with [legacyNetting] where [legacySchemeFor] names
/// a scheme: that household still nets its exports, so no amount applies.
SavingsGap? savingsGapFor(Country c, String? placeCc,
    {DateTime? now,
    bool legacyNetting = false,
    bool plugIn = false,
    Region? region,
    String? adm,
    String? town}) {
  if (legacyNetting &&
      legacySchemeFor(c, placeCc, region, adm: adm, now: now, town: town) !=
          null) {
    return null;
  }
  if (c == Country.world) {
    final g = worldGapFor(placeCc, adm, now: now, town: town);
    if (g == null || g.fromYear == null) return g;
    // A known end of net metering that has passed: worth it now.
    return (now ?? placeNow()).year >= g.fromYear!
        ? SavingsGap(g.low, g.high, g.currency)
        : g;
  }
  final g = c.savingsGapIn(region, now: now, plugIn: plugIn);
  if (g == null) return null;
  final ends = c.nettingEnds;
  final later = ends != null && (now ?? placeNow()).isBefore(ends);
  return SavingsGap(g.low, g.high, c.currency.name.toUpperCase(),
      fromYear: later ? ends.year : null);
}

/// Whether every household with panels in the world town's state [adm]
/// (or, research of 29 November 2026, its whole country [cc]) nets its
/// exports ([worldRegionNets]): then timing saves little.
bool regionNets(Country c, String? adm,
        {String? cc, DateTime? now, String? town}) =>
    c == Country.world && worldRegionNets(adm, cc: cc, now: now, town: town);

/// The capacity rule that asks not to stack runs here ([stackingForms],
/// [CapacityRule.advice]), or null. The ten countries by [region]; a
/// world town (research of 29 November 2026: Norway, Slovenia) by its
/// state [adm], else its country [cc].
/// Cluster kappa (29 November 2026): [town], for a rule of some towns only
/// (Southern Nevada's daily demand).
///
/// [adm] for Austria: the state with a start day of its own
/// ([austrianState]), before the country's rule.
CapacityRule? peakChargeRuleFor(Country c,
    {Region? region, String? cc, String? adm, DateTime? now, String? town}) {
  final day = ruleDay(now);
  final r = c == Country.world
      ? (ruleAt(capacityRules, adm, day, town: town, adm: adm) ??
          ruleAt(capacityRules, cc, day, town: town, adm: adm))
      : (ruleAt(capacityRules, adm, day) ??
          ruleAt(capacityRules, ruleWhere(c, region), day, adm: adm));
  return r != null && r.advice && stackingForms.contains(r.form) ? r : null;
}

/// The Austrian states with rules of their own, by a village's
/// [Place.area] and for the towns of [placesAt], which carry no area.
const _austrianAreas = {'Carinthia': 'AT-2', 'Salzburg': 'AT-5'};
const _austrianTowns = {
  'Klagenfurt': 'AT-2',
  'Villach': 'AT-2',
  'Wolfsberg': 'AT-2',
  'Salzburg': 'AT-5',
  'Zell am See': 'AT-5',
};

/// The villages of the Kleinwalsertal (the municipality of Mittelberg in
/// Vorarlberg), a grid area of its own: the app's code is AT-KWT.
const _kleinwalsertal = {
  'Baad', 'Hirschegg', 'Höfle', 'Mittelberg', 'Riezlern', 'Schwende',
  'Westegg', //
};

/// The code of the Austrian state (ISO 3166-2) or grid area [placeName] is
/// in, for those with rules of their own; null in the others. The [area]
/// goes first: there is a Wolfsberg in four states. Two other villages in
/// Vorarlberg are called Mittelberg, both west of 10° E ([lon]).
String? austrianState(String placeName, String? area, double lon) =>
    area == 'Vorarlberg' && lon > 10 && _kleinwalsertal.contains(placeName)
        ? 'AT-KWT'
        : area != null
            ? _austrianAreas[area]
            : _austrianTowns[placeName];

/// European countries by ISO code (outside the ten detailed ones too).
const europeCodes = {
  'AD', 'AL', 'AT', 'BA', 'BE', 'BG', 'BY', 'CH', 'CY', 'CZ', 'DE', 'DK',
  'EE', 'ES', 'FI', 'FO', 'FR', 'GB', 'GI', 'GR', 'HR', 'HU', 'IE', 'IM',
  'IS', 'IT', 'JE', 'GG', 'LI', 'LT', 'LU', 'LV', 'MC', 'MD', 'ME', 'MK',
  'MT', 'NL', 'NO', 'PL', 'PT', 'RO', 'RS', 'SE', 'SI', 'SK', 'SM', 'UA',
  'VA', 'XK', 'TR', 'AX', 'SJ',
};

/// Countries the app supports. Each researched country is a single-time-zone
/// country, so it also fixes the roof's time zone for notifications.
/// [world] covers every other country: its places carry their own country
/// code and time zone, and its facts are general (no amounts).
enum Country {
  nl('Europe/Amsterdam', '🇳🇱', AppLanguage.nl, 'Utrecht'),
  be('Europe/Brussels', '🇧🇪', AppLanguage.nl, 'Brussel / Bruxelles'),
  de('Europe/Berlin', '🇩🇪', AppLanguage.de, 'Frankfurt am Main'),
  at('Europe/Vienna', '🇦🇹', AppLanguage.de, 'Wien'),
  ch('Europe/Zurich', '🇨🇭', AppLanguage.de, 'Zürich'),
  li('Europe/Vaduz', '🇱🇮', AppLanguage.de, 'Vaduz'),
  lu('Europe/Luxembourg', '🇱🇺', AppLanguage.de, 'Luxembourg'),
  gb('Europe/London', '🇬🇧', AppLanguage.en, 'London'),
  fr('Europe/Paris', '🇫🇷', AppLanguage.fr, 'Paris'),
  dk('Europe/Copenhagen', '🇩🇰', AppLanguage.da, 'København'),
  world('UTC', '🌍', AppLanguage.en, 'Tokyo');

  const Country(
      this.tzName, this.flag, this.defaultLanguage, this.defaultPlaceName);

  final String tzName;
  final String flag;
  final AppLanguage defaultLanguage;
  final String defaultPlaceName;

  List<Place> get places => switch (this) {
        Country.nl => placesNl,
        Country.be => placesBe,
        Country.de => placesDe,
        Country.at => placesAt,
        Country.ch => placesCh,
        Country.li => placesLi,
        Country.lu => placesLu,
        Country.gb => placesGb,
        Country.fr => placesFr,
        Country.dk => placesDk,
        Country.world => placesWorld,
      };

  Place get defaultPlace =>
      places.firstWhere((p) => p.name == defaultPlaceName);

  /// Five large towns of the country, largest first, as the place picker
  /// offers them before anything is typed (review 6, §2.5). Names from
  /// [places]; empty for [world] (the town list is sorted by size there).
  List<Place> get largeTowns {
    final names = switch (this) {
      Country.nl => const ['Amsterdam', 'Rotterdam', 'Den Haag', 'Utrecht', 'Eindhoven'],
      Country.be => const ['Antwerpen', 'Gent', 'Charleroi', 'Luik / Liège', 'Brussel / Bruxelles'],
      Country.de => const ['Berlin', 'Hamburg', 'München', 'Köln', 'Frankfurt am Main'],
      Country.at => const ['Wien', 'Graz', 'Linz', 'Salzburg', 'Innsbruck'],
      Country.ch => const ['Zürich', 'Genève', 'Basel', 'Lausanne', 'Bern'],
      Country.li => const ['Schaan', 'Vaduz', 'Triesen', 'Balzers', 'Eschen'],
      Country.lu => const ['Luxembourg', 'Esch-sur-Alzette', 'Differdange', 'Dudelange', 'Ettelbruck'],
      Country.gb => const ['London', 'Birmingham', 'Glasgow', 'Manchester', 'Leeds'],
      Country.fr => const ['Paris', 'Marseille', 'Lyon', 'Toulouse', 'Nice'],
      Country.dk => const ['København', 'Aarhus', 'Odense', 'Aalborg', 'Esbjerg'],
      Country.world => const <String>[],
    };
    return [
      for (final n in names) ...places.where((p) => p.name == n).take(1),
    ];
  }

  // Energy rules per country. A new country fills these in; the screens
  // follow without further code.

  /// The local date on which national net metering (salderen) ends, or null
  /// when the country has no such date. The countdown on the Today screen
  /// follows it. Only the Netherlands has one: 1 January 2027.
  DateTime? get nettingEnds {
    final where = ruleWhere(this);
    for (final r in schemeRules) {
      // a25fix7 (rules-2): a withdrawn rule gives no end date. Only the
      // withdrawal counts here, not the dates: the end date stays known
      // after it has passed.
      if (r.where == where &&
          r.kind == SchemeKind.nationalNetting &&
          !r.meta.withdrawn) {
        return r.meta.endsOn;
      }
    }
    return null;
  }

  /// The money people pay their power bill in.
  Currency get currency => switch (this) {
        Country.ch || Country.li => Currency.chf,
        Country.gb => Currency.gbp,
        Country.dk => Currency.dkk,
        _ => Currency.eur,
      };

  /// Swiss francs in Switzerland and Liechtenstein.
  bool get paysInFrancs => currency == Currency.chf;

  /// What a kWh used at home is worth more than a kWh exported, for a
  /// typical household on a fixed-price contract now, in [currency] per
  /// kWh (a cautious range). The first screen turns it into a yearly
  /// estimate. Sources: internal notes, checked
  /// against the primary sources on 25 October 2026:
  /// internal notes.
  ({double low, double high})? get savingsGap => savingsGapIn(null);

  /// [savingsGap] for a [region]. Belgium differs per region: in Flanders
  /// most grid costs are in the capacity charge (per kW), in Wallonia and
  /// Brussels they are per kWh, so a kWh there costs some 8–10 cents more.
  /// Without a region (the first screen, before the town) Belgium's range
  /// spans all three.
  ///
  /// The amounts are rules of the rule book (app/regels/savings.json):
  /// null once a rule was not reviewed for too long, and for [world]
  /// (per country code: data/world_savings.dart).
  ///
  /// With [plugIn] (a balcony set) the country's own amount for such a
  /// set where it has one ([plugInSavingsRules]; advies-audit 2026-12,
  /// 4c: in Germany a Steckersolargerät gets no EEG payment, so a kWh used
  /// at home saves the whole price). A stale one hides the amount too.
  ({double low, double high})? savingsGapIn(Region? region,
      {DateTime? now, bool plugIn = false}) {
    final day = ruleDay(now);
    if (plugIn) {
      final p = (region == null
              ? null
              : ruleAt(plugInSavingsRules, ruleWhere(this, region), day)) ??
          ruleAt(plugInSavingsRules, ruleWhere(this), day);
      if (p != null) {
        return p.meta.stale(day) ? null : (low: p.low, high: p.high);
      }
    }
    // The region's own line where it has one (Belgium); a stale line
    // never falls back to the country's.
    final own = region == null
        ? null
        : ruleAt(savingsRules, ruleWhere(this, region), day);
    final r = own ?? ruleAt(savingsRules, ruleWhere(this), day);
    return r == null || r.meta.stale(day) ? null : (low: r.low, high: r.high);
  }

  /// A charge on the month's highest quarter-hour (the Flemish
  /// capaciteitstarief; Liechtenstein's LKW from 1 January 2027): then
  /// the plan reminds people not to stack runs. In Belgium it applies in
  /// Flanders only: Belgium without a region has no rule ('BE').
  bool hasPeakChargeIn(Region? region, {String? adm, DateTime? now}) =>
      peakChargeRuleFor(this, region: region, adm: adm, now: now) != null;

  /// The most a plug-in (balcony) solar set may deliver here, in watts
  /// (app/regels/plug_in.json): Switzerland and Liechtenstein 600 W, the
  /// other eight countries 800 W. For [world] the usual 800 W; a world
  /// town's own rule (a US state) comes from [plugInMaxWattsFor].
  int get plugInMaxWatts => plugInMaxWattsFor(this);

  /// Whether there is a worked-out savings model for an average household
  /// (internal notes, "Besparing per jaar"). Without one the
  /// first screen shows a general, kWh-based estimate.
  ///
  /// u2price (D74): only while the Dutch savings rule (gap-nl) holds
  /// ([savingsGapIn], [savingsRuleAt]): the model's amounts ("€10–70 per
  /// jaar") are numbers of the same research, with the same shelf life.
  bool get hasSavingsModel =>
      this == Country.nl && savingsGapIn(null) != null;

  /// Best guess from the device locale; the user confirms it on the first
  /// screen. A device in a country the app has no own list for gets [world];
  /// without a country code the language decides, and the Netherlands
  /// (home market) is the default.
  static Country fromLocale(String? countryCode, String languageCode) {
    final cc = countryCode?.toLowerCase();
    for (final c in Country.values) {
      if (c.name == cc && c != Country.world) return c;
    }
    // A country the app knows only in general.
    if (cc != null && cc.length == 2) return Country.world;
    // A region like es-419 (Latin America) is no country of its own.
    if (cc != null && cc.isNotEmpty) return Country.world;
    // No usable region: guess from the language. The other app languages
    // (sv, pl, ja …) belong to countries outside the ten: [Country.world],
    // with the code from suggestedCountryCode (ui/place_picker.dart).
    return switch (languageCode.toLowerCase()) {
      'nl' => Country.nl,
      'de' => Country.de,
      'fr' => Country.fr,
      'da' => Country.dk,
      _ => Country.world,
    };
  }
}
