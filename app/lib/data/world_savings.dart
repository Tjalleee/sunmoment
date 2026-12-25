import '../core/regelboek.dart';
import 'countries.dart';
import 'regelboek_gen.dart';
import 'world_areas.dart';
import 'world_regions.dart';

/// What a kWh used at home is worth more than one exported, for the
/// countries outside the detailed ones. Since 13 November 2026 these are
/// rules of the rule book (core/regelboek.dart): the amounts, the old
/// schemes and the netting states live in app/regels/savings.json,
/// legacy.json and schemes.json, each with its source, the day it was
/// checked and a day to review it by. This file keeps the questions the
/// app asks of them.
///
/// Only countries with at least a fair confidence have an amount. Left
/// out on purpose: countries where exported power is netted against
/// bought power (MX, IN, KR, TR, RS, GE and more; Lithuania's netting has
/// a fee, so it is in), where export pays as much as buying or more (MT;
/// HK and UA: schemes.json), where it differs per region or emirate (ZA,
/// AE; US and CA per state or province), where sources conflict (PH),
/// where the market price for export is unknown (VN), and where the
/// figures were too weak (IL, CY, SI, HR, CO and more). A missing country
/// gets no amount: better none than a wrong one; the user can enter an
/// own tariff.

bool _isCountry(String where) => where.length == 2;

/// The ten countries with their own screens: their rules are asked
/// through [Country], not through a world town's code.
const _ownCountries = {'NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR', 'DK'};

bool _isWorldRegion(String where) =>
    where.length > 2 && !_ownCountries.contains(where.substring(0, 2));

SavingsGap _gapOf(SavingsRule r) => SavingsGap(r.low, r.high, r.currency);

/// The amounts per country code that hold on [now] (default: today).
/// The ten countries are in [Country.savingsGapIn].
Map<String, SavingsGap> worldSavingsGapsAt([DateTime? now]) {
  final day = ruleDay(now);
  return {
    for (final r in savingsRules)
      if (_isCountry(r.where) &&
          !_ownCountries.contains(r.where) &&
          // Cluster kappa: not a rule for some towns only (Cape Town).
          r.towns.isEmpty &&
          r.meta.shown(day))
        r.where: _gapOf(r),
  };
}

Map<String, SavingsGap> get worldSavingsGaps => worldSavingsGapsAt();

/// Countries with an amount above where an older, closed net-metering
/// scheme still runs for the households that got in before it closed: for
/// them running on the sun saves (almost) nothing extra, so the app asks
/// and then shows no amount. The value is the scheme's local name, used in
/// the question (app/regels/legacy.json).
Map<String, String> get legacyNettingSchemes {
  final day = ruleDay();
  return {
    for (final r in legacyRules)
      if (_isCountry(r.where) && r.towns.isEmpty && r.meta.inForce(day))
        r.where: r.name,
  };
}

/// Per state or province (ISO 3166-2, "US-CA"), for the countries where
/// one national amount would be wrong for most households (US, CA). A
/// region here overrides the national entry of [worldSavingsGaps]. US and
/// CA have no national entry: a state or province without a line here
/// gets no amount (the app invites the own tariff), or the netting note
/// of [worldRegionNetMetering]. Australia stays national, except Western
/// Australia and Tasmania, where one regulated price and export rate
/// apply.
Map<String, SavingsGap> get worldRegionSavingsGaps {
  final day = ruleDay();
  return {
    for (final r in savingsRules)
      if (_isWorldRegion(r.where) && r.towns.isEmpty && r.meta.shown(day))
        r.where: _gapOf(r),
  };
}

/// The old scheme per region of [worldRegionSavingsGaps], as in
/// [legacyNettingSchemes].
Map<String, String> get worldRegionLegacySchemes {
  final day = ruleDay();
  return {
    for (final r in legacyRules)
      if (_isWorldRegion(r.where) && r.towns.isEmpty && r.meta.inForce(day))
        r.where: r.name,
  };
}

/// States where every household with panels nets its exports (1:1 net
/// metering): timing saves little on the bill, so no amount and no
/// invitation, but the netting note (app/regels/schemes.json,
/// everyone_nets). Regions only; whole countries are in
/// [worldCountryNetMetering].
Set<String> get worldRegionNetMetering {
  final day = ruleDay();
  return {
    for (final r in schemeRules)
      if (r.kind == SchemeKind.everyoneNets &&
          _isWorldRegion(r.where) &&
          r.towns.isEmpty &&
          r.notTowns.isEmpty &&
          r.meta.inForce(day))
        r.where,
  };
}

/// Research of 29 November 2026: whole countries where every household
/// with panels nets (Mexico, Georgia until 2026 …). Never one of the ten
/// countries: their rules are asked through [Country].
Set<String> get worldCountryNetMetering {
  final day = ruleDay();
  return {
    for (final r in schemeRules)
      if (r.kind == SchemeKind.everyoneNets &&
          _isCountry(r.where) &&
          !_ownCountries.contains(r.where) &&
          r.towns.isEmpty &&
          r.notTowns.isEmpty &&
          r.meta.inForce(day))
        r.where,
  };
}

/// Whether every household nets on [now] in the state [adm] or, research
/// of 29 November 2026, in the whole country [cc] (where [adm] has no
/// rule of its own). [adm] may itself be a country code ("MX"). The ten
/// countries never count here: their netting is [Country.nettingEnds].
/// Cluster kappa (29 November 2026): [town] is the place name; a rule for
/// some towns only (Southern Nevada, the FortisBC area) holds there only.
bool worldRegionNets(String? adm,
    {String? cc, DateTime? now, String? town}) {
  final day = ruleDay(now);
  if (adm != null &&
      (_isWorldRegion(adm) || (_isCountry(adm) && !_ownCountries.contains(adm))) &&
      schemeAt(adm, SchemeKind.everyoneNets, day, town: town, adm: adm) != null) {
    return true;
  }
  final country = cc ?? (adm != null && adm.length > 2 ? adm.substring(0, 2) : null);
  return country != null &&
      _isCountry(country) &&
      !_ownCountries.contains(country) &&
      schemeAt(country, SchemeKind.everyoneNets, day, town: town, adm: adm) != null;
}

/// The gap for a world town of country [cc] in region [adm]: the region's
/// own line, nothing in a netting region, else the national one. Null
/// too once the rule was not reviewed for too long (its shelf life,
/// core/regelboek.dart): a region's stale line never falls back to the
/// country's.
/// Cluster kappa: [town] picks a rule for some towns only (Cape Town;
/// BC Hydro's amount not in the FortisBC area).
SavingsGap? worldGapFor(String? cc, String? adm,
    {DateTime? now, String? town}) {
  final day = ruleDay(now);
  final own = ruleAt(savingsRules, adm, day, town: town, adm: adm);
  if (own != null) return own.meta.stale(day) ? null : _gapOf(own);
  if (worldRegionNets(adm, cc: cc, now: now, town: town)) return null;
  final r = savingsRuleAt(cc, day, town: town, adm: adm);
  return r == null ? null : _gapOf(r);
}

/// The old scheme to ask about for a world town, with the same override.
String? worldLegacySchemeFor(String? cc, String? adm,
        {DateTime? now, String? town}) =>
    worldLegacyRuleFor(cc, adm, now: now, town: town)?.name;

/// The rule behind [worldLegacySchemeFor]. Research of 29 November 2026:
/// a state's own old scheme also where the state has no amount of its
/// own and the country's amount holds (Queensland, South Australia).
LegacyRule? worldLegacyRuleFor(String? cc, String? adm,
    {DateTime? now, String? town}) {
  final day = ruleDay(now);
  if (ruleAt(savingsRules, adm, day, town: town, adm: adm) != null) {
    return ruleAt(legacyRules, adm, day, town: town, adm: adm);
  }
  if (worldRegionNets(adm, cc: cc, now: now, town: town)) return null;
  return ruleAt(legacyRules, adm, day, town: town, adm: adm) ??
      ruleAt(legacyRules, cc, day, town: town, adm: adm);
}

/// The region code ("US-CA") of the world town [name] in country [cc]
/// (data/world_regions.dart), or null where the app has no regions.
///
/// Location facts (5 December 2026): [area], a village's GeoNames
/// admin-1 name ([Place.area]), gives the state in India, Malaysia, the
/// United Arab Emirates and Brazil (data/world_areas.dart), after the
/// town table and the state suffix.
String? worldRegionOf(String? cc, String? name, [String? area]) {
  if (cc == null || name == null) return null;
  final byName = _regionByName ??= {
    for (final e in worldPlaceRegions.entries)
      for (final n in e.value) '${e.key.substring(0, 2)}|$n': e.key,
  };
  final town = byName['$cc|$name'];
  if (town != null) return town;
  // PLACES (precision work): a world village of the US, Canada or
  // Australia carries its state ("Ansonia, CT"; tool/places_build.py
  // --world), only where the app knows that state.
  final m = _stateSuffix.firstMatch(name);
  if (m != null) {
    final code = '$cc-${m.group(1)}';
    if (worldPlaceRegions.containsKey(code)) return code;
  }
  return area == null ? null : worldAreaRegions['$cc|$area'];
}

final _stateSuffix = RegExp(r', ([A-Z]{2,3})$');

Map<String, String>? _regionByName;

/// Currencies whose amounts are written without decimals.
const wholeCurrencies = {'JPY', 'HUF', 'KRW', 'CLP', 'ISK', 'IDR', 'ARS'};
