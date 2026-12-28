/// The rule book ("regelboek", internal notes §4,
/// spoor 1): what the app knows about a country or state is data, not
/// code. The rules live in app/regels/*.json, one file per kind of rule;
/// tool/regelboek.py checks them and writes data/regelboek_gen.dart, the
/// tables this file reads. The app works without internet: the rules are
/// in it.
///
/// Every rule carries its source (a name with a link or the research
/// report in the repository), the day the source was opened, a day to
/// review it by, and optionally the days it holds from and until. Two
/// things follow from the dates (product decision of 13 November 2026,
/// internal notes):
/// - a rule with dates switches on and off by itself: the rule of
///   1 January is in the app of December already;
/// - an amount or an hour whose review day is more than six months past
///   is no longer shown: the app falls back to kWh and "fill in your own
///   price". The app gets more careful, never wrong. A kind of scheme
///   ("everyone nets here", the old scheme's name) never expires: it only
///   carries its dates.
library;

import 'package:flutter/foundation.dart';

import '../data/countries.dart';
import '../data/places.dart';
import '../data/regelboek_gen.dart';
import '../data/rule_revocations.dart' show revokedRuleIds;
import 'place_clock.dart';
import 'tariff.dart' show Band;

/// What every rule carries besides its content. Dates are local days as
/// "2027-01-01" (they sort as text).
class RuleMeta {
  final String id;
  final String sourceName;

  /// The page the rule comes from, or null when only [sourceDoc] has it.
  final String? sourceUrl;

  /// The research report in the repository with the opened sources.
  final String? sourceDoc;

  /// The day the source was opened.
  final String checked;

  /// "Nakijken vóór": until when the app stands for the rule.
  final String reviewBy;

  /// The last day an amount or hour is shown: six months after
  /// [reviewBy] (written by the tool). Null for a kind of scheme.
  final String? hideAfter;

  /// The first and the last day the rule holds, or null: open.
  final String? validFrom;
  final String? validUntil;

  const RuleMeta(
    this.id, {
    required this.sourceName,
    this.sourceUrl,
    this.sourceDoc,
    required this.checked,
    required this.reviewBy,
    this.hideAfter,
    this.validFrom,
    this.validUntil,
  });

  /// Whether the rule holds on [day] (its dates only).
  /// Masterplan R4: a rule on the signed withdrawn list never holds.
  bool inForce(String day) =>
      !withdrawn &&
      (validFrom == null || day.compareTo(validFrom!) >= 0) &&
      (validUntil == null || day.compareTo(validUntil!) <= 0);

  /// Masterplan R4 / a25fix7 (rules-2): whether the rule is on the signed
  /// withdrawn list (data/rule_revocations.dart). Readers that keep a
  /// rule past its dates (an end date, a list of holidays, a rule that
  /// starts later) ask this, so the emergency stop holds everywhere.
  bool get withdrawn => revokedRuleIds.contains(id);

  /// Whether the rule was not reviewed for too long on [day]: then its
  /// amount or hours are not shown.
  bool stale(String day) =>
      !debugIgnoreShelfLife && hideAfter != null && day.compareTo(hideAfter!) > 0;

  /// In force and not stale.
  bool shown(String day) => inForce(day) && !stale(day);

  /// The first day after the rule ([validUntil] + 1), or null.
  DateTime? get endsOn {
    final u = validUntil;
    if (u == null) return null;
    final d = DateTime.parse(u);
    return DateTime(d.year, d.month, d.day + 1);
  }
}

/// Tests only: every rule counts as reviewed, so a test can look at the
/// rules of a far day (the record of regelboek_snapshot_test.dart).
@visibleForTesting
bool debugIgnoreShelfLife = false;

/// GROUP-N (angle 140): whether a shelf life counts (always, except in
/// tests that look at a far day); also for the weetjes
/// (data/weetjes_bronnen.dart).
bool get shelfLifeCounts => !debugIgnoreShelfLife;

/// [now] (the town's clock; default: now there) as a rule day.
String ruleDay([DateTime? now]) {
  final d = now ?? placeNow();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// A rule for one place: a country ("IT"), a state or province ("US-CA")
/// or a region of one of the ten countries ("BE-VLG").
///
/// Cluster kappa (29 November 2026): a rule may hold in some towns of
/// that place only ([towns]: Southern Nevada, the FortisBC area, Cape
/// Town) or in all but some ([notTowns]: BC Hydro without the FortisBC
/// area), as a tariff's [TariffWhere]. The town is the place name the
/// user chose ([Settings.placeName]); see [holdsIn].
abstract class PlaceRule {
  const PlaceRule();
  RuleMeta get meta;
  String get where;

  /// Only in these towns of [where] (empty: everywhere there).
  List<String> get towns => const [];

  /// Not in these towns of [where].
  List<String> get notTowns => const [];

  /// Location facts (5 December 2026): not in these states of [where]
  /// ("MY-12": Sabah), by the place's state ([Settings.placeAdm]), so a
  /// village there is left out as its towns are.
  List<String> get notAdm => const [];

  /// Whether the rule holds in [town] (null: the town is not known; a
  /// rule for named towns only then does not hold) in state [adm].
  bool holdsIn(String? town, {String? adm}) =>
      (towns.isEmpty || (town != null && towns.contains(town))) &&
      (town == null || !notTowns.contains(town)) &&
      (adm == null || !notAdm.contains(adm));
}

/// What a kWh used at home is worth more than one exported.
class SavingsRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final double low;
  final double high;
  final String currency;

  /// The amount already allows for the country's own netting, so the app
  /// never asks "Ik saldeer" there ("netting_counted", Romania).
  final bool nettingCounted;
  @override
  final List<String> towns;
  @override
  final List<String> notTowns;
  @override
  final List<String> notAdm;
  const SavingsRule(this.meta, this.where, this.low, this.high, this.currency,
      {this.nettingCounted = false,
      this.towns = const [],
      this.notTowns = const [],
      this.notAdm = const []});
}

/// The kinds of scheme the app knows without an amount (level 1).
enum SchemeKind {
  /// National net metering, with its end ([RuleMeta.validUntil]).
  nationalNetting,

  /// Every household with panels nets its exports: timing saves little.
  everyoneNets,

  /// A kWh exported pays more than a kWh bought costs: using it at home
  /// earns no money (product decision 9 of 13 November 2026).
  exportPaysMore,

  /// The price depends on the month's total, not on the hour (decision 8).
  monthlyBlocks,

  /// Research of 29 November 2026: power fed back earns nothing (Solomon
  /// Islands): a kWh used at home saves the whole price. No amount.
  exportEarnsNothing,

  /// Research of 29 November 2026: net billing without a known amount:
  /// power fed back is paid below the price of power from the grid
  /// (Jamaica, Antigua and Barbuda). Using it at home pays; no amount.
  netBilling,

  /// Persona audit F10 (6 December 2026): no rule for the whole state; the
  /// buyback rate is part of each household's contract (Texas). No
  /// amount: the app asks for the own rate (the own tariff).
  buybackOwn,

  /// Cluster kappa (29 November 2026): netting per time block (Kerala,
  /// KSERC 2025): power fed back by day and taken back in the evening
  /// counts less. Using it at home by day pays; no amount.
  zoneNetting,
}

/// Audit of 9 December 2026, error 3 (internal notes
/// §1): how a feed-in above the price is paid. Rules leave it out where
/// it is not known (Malta, Macau, Germany's old EEG payment).
enum ExportBasis {
  /// On all generation; what the home uses comes from the grid (Hong
  /// Kong, Taiwan, Israel's old scheme): the time of day does not matter.
  gross,

  /// On what is left over (Qatar, Queensland's and South Australia's
  /// 44 c): each kWh used at home in the sun hours misses the feed-in.
  net,

  /// On the month's surplus (Ukraine's green tariff): within the month
  /// the time of day hardly matters.
  monthlyNet,
}

class SchemeRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final SchemeKind kind;
  @override
  final List<String> towns;
  @override
  final List<String> notTowns;
  @override
  final List<String> notAdm;

  /// Research of 29 November 2026: [RuleMeta.validUntil] closes the scheme
  /// for new households only; who got in before keeps it (Georgia until
  /// 2033, Serbia). Then the app never says "netting has stopped" to a
  /// household that said "Klopt" (data/price_notices.dart).
  final bool endsForNewOnly;

  /// [SchemeKind.exportPaysMore] only: how it pays, where known.
  final ExportBasis? exportBasis;
  const SchemeRule(this.meta, this.where, this.kind,
      {this.endsForNewOnly = false,
      this.exportBasis,
      this.towns = const [],
      this.notTowns = const [],
      this.notAdm = const []});
}

/// Research of 29 November 2026: what an old scheme does with exported
/// power.
enum LegacyForm {
  /// Exports are netted against power bought (the usual old scheme).
  netting,

  /// A fixed feed-in above the price of power from the grid (Israel
  /// 2008–2014, Queensland's and South Australia's 44 c): exporting
  /// earns more than using at home.
  feedInAbovePrice,
}

/// The closed scheme some households still have, by its local name.
class LegacyRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final String name;
  final LegacyForm form;

  /// [LegacyForm.feedInAbovePrice] only: how it pays, where known.
  final ExportBasis? exportBasis;
  @override
  final List<String> towns;
  @override
  final List<String> notTowns;
  @override
  final List<String> notAdm;
  const LegacyRule(this.meta, this.where, this.name,
      {this.form = LegacyForm.netting,
      this.exportBasis,
      this.towns = const [],
      this.notTowns = const [],
      this.notAdm = const []});
}

enum CapacityForm {
  /// A charge on the month's highest quarter-hour (Flanders).
  measuredPeak,

  /// Use above the reference power costs more per kWh (Luxembourg).
  referencePower,

  /// Research of 29 November 2026: part of the grid fee follows the
  /// household's demand for power, and each grid company decides how it
  /// is measured (Norway, forskrift om kontroll av nettvirksomhet
  /// § 14-2). Stacking runs makes it dearer.
  demandSteps,

  /// Research of 29 November 2026: an agreed power per time block, set
  /// from the five highest quarter-hours of each block over twelve
  /// months (Slovenia, URO). Stacking runs raises it.
  agreedPowerBlocks,

  /// Cluster kappa (29 November 2026): each day's highest quarter-hour,
  /// summed over the bill (Southern Nevada from 1 January 2027, NV
  /// Energy's daily demand). Stacking runs raises it every day.
  dailyPeaks,

  /// Above the contracted power the meter cuts the supply (Spain,
  /// Circular 3/2020 art. 9.4: potencia contratada). Stacking runs can
  /// trip it.
  powerCut,
}

/// The forms of [CapacityForm] whose rule can turn on the advice not to
/// stack runs ([CapacityRule.advice]).
const stackingForms = {
  CapacityForm.measuredPeak,
  CapacityForm.demandSteps,
  CapacityForm.agreedPowerBlocks,
  CapacityForm.dailyPeaks,
  CapacityForm.powerCut,
};

class CapacityRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final CapacityForm form;

  /// Whether the plan reminds people not to stack runs.
  final bool advice;
  @override
  final List<String> towns;
  @override
  final List<String> notTowns;
  @override
  final List<String> notAdm;
  const CapacityRule(this.meta, this.where, this.form,
      {required this.advice,
      this.towns = const [],
      this.notTowns = const [],
      this.notAdm = const []});
}

class GridPeakRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final int fromHour;
  final int toHour;
  const GridPeakRule(this.meta, this.where, this.fromHour, this.toHour);
}

class PlugInRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final int watts;

  /// False where a plug-in set may not go into a socket with a plug: only
  /// fixed, connected by an installer (Denmark, Sikkerhedsstyrelsen).
  final bool plug;

  /// Masterplan batch 4: the set must stay BELOW [watts] ("weniger als
  /// 800 W", Austria, E-Control); false: up to and including [watts].
  final bool below;

  /// Fixer 58 (review 146): [watts] is where registration starts, not a
  /// ban: a smaller set needs none, a bigger one is registered with the
  /// grid operator (Flanders, Vlaanderen.be).
  final bool register;
  const PlugInRule(this.meta, this.where, this.watts,
      {this.plug = true, this.below = false, this.register = false});
}

/// V6: the facts "Regels in jouw land" explains (app/regels/facts.json),
/// each one sentence in lib/l10n (regelFeit...). The app does not compute
/// with them.
enum FactKind {
  /// Net metering ends; energy tax and VAT on all power from the grid.
  nettingEnds,

  /// The supplier pays at least half the agreed price for power fed in.
  feedInMinimum,

  /// Feed-in costs may be charged; on the bill per kWh fed in.
  feedInCosts,

  /// The supplier may (need not) prevent energy tax twice on power a home
  /// battery stores and feeds back (Netherlands, from 2027).
  batteryTax,

  /// Large retailers must offer a time-varying price plan to homes with
  /// a smart meter (New Zealand, Electricity Authority).
  timeVaryingOffer,

  /// Surplus is settled per month (at most) and is never worth more than
  /// the power drawn from the grid (Spain, RD 244/2019 art. 14.3).
  surplusCapped,
  /// Newer solar panels get no feed-in payment while the market price is
  /// negative (Germany, EEG § 51, Solarspitzengesetz).
  negativePriceNoPayment,

  /// Until a smart meter is in, panels with a feed-in tariff may feed in
  /// at most 60% of their power (Germany, EEG § 9 Abs. 2).
  exportCap,

  /// The same limit for panels from 2027: 50%, up to 20 kWp until a smart
  /// meter with a control box is in, from 20 kWp also after that (Germany,
  /// EEG 2027 § 9 Abs. 2 and 2b).
  exportCapHalf,

  /// A grid fee that changes with the time of day for a controllable
  /// heat pump, wallbox or battery with a smart meter (Germany, § 14a
  /// EnWG, Modul 3, since April 2025).
  timeVariableGridFee,

  /// PG&E and SCE homes that apply before the end of 2027 get slightly
  /// higher export credits for nine years (California, CPUC NBT).
  exportCreditLocked,

  /// An independent body helps for free with a dispute; [FactRule.name]
  /// says which.
  complaintHelp,

  /// The battery rebate goes down in steps (Australia).
  batteryRebateShrinks,

  /// Pay for power fed in is free of income tax, up to a limit (Ireland).
  feedInTaxFree,

  /// The tax credit for power fed in ended (Sweden, from 2026).
  feedInCreditGone,

  /// The fixed feed-in price lasts 10 years (Japan).
  feedInTenYears,

  /// The old netting scheme lasts 10 years from the start of the panels
  /// (Hungary, Croatia).
  oldSchemeTenYears,

  /// A government subsidy for panels on a home (India).
  panelSubsidy,

  /// No VAT on panels and batteries that are installed (United Kingdom).
  noVat,

  /// Grid companies pay for power fed in at peak times (New Zealand).
  peakExportRebate,

  /// Homes on a monthly feed-in price may choose hourly ones (Poland).
  hourlyFeedInChoice,

  /// Income tax deduction for panels installed in 2026 (Spain).
  panelTaxDeduction,

  /// Surplus may be shared with other addresses (Spain, Czechia).
  shareSurplus,

  /// Credits for power fed in expire after [FactRule.months] months
  /// (Brazil, Mexico).
  creditsExpire,

  /// Left-over credit also counts for another home of the same person
  /// (Brazil, Chile, Romania).
  creditsOtherHome,

  /// Power fed in is offset within the same month (Romania).
  offsetSameMonth,

  /// Panels must be registered; free with Eskom for now (South Africa).
  registerPanels,

  /// No contract, no pay for power fed in (Portugal).
  feedInNeedsContract,

  /// At most half of the power may be sold (Vietnam).
  sellUpToHalf,

  /// What is left of the federal tax credit carries over (US).
  taxCreditLeft,

  /// The old scheme ends for everyone on [RuleMeta.validUntil] (Latvia).
  oldSchemeDate,

  /// New panels: report them to [FactRule.name] soon after the start
  /// (Germany, Flanders).
  registerAfter,

  /// Report panels to [FactRule.name] before they start (Ireland, France,
  /// Quebec).
  registerBefore,

  /// No VAT on panels on a home, with no end date (Netherlands, Ireland).
  noVatHome,

  /// No income tax on power sold from a small home system (Germany, France,
  /// United Kingdom, Estonia).
  smallSolarTaxFree,

  /// The legal feed-in payment lasts 20 years (Germany, France).
  feedInTwentyYears,

  /// Without another agreement, power fed in is paid at the market price of
  /// that moment (Switzerland).
  feedInMarketHour,

  /// New panels can be turned down remotely in an emergency on the grid
  /// (Australian states).
  remoteTurnDown,

  /// Panels with an emergency mode and a socket of its own (Japan).
  powerCutSocket,

  /// Support for panels on a home, [FactRule.name].
  panelSupport,
}

class FactRule extends PlaceRule {
  @override
  final RuleMeta meta;
  @override
  final String where;
  final FactKind kind;

  /// The name of the body, register or scheme the sentence fills in
  /// ([FactKind.complaintHelp], [FactKind.registerAfter],
  /// [FactKind.registerBefore], [FactKind.panelSupport]).
  final String? name;

  /// [FactKind.creditsExpire] only.
  final int? months;
  const FactRule(this.meta, this.where, this.kind, {this.name, this.months});
}

/// One holiday of a [HolidayRule]: [kind] with its numbers.
/// - fixed: month [a], day [b];
/// - easter: Easter Sunday plus [a] days;
/// - nthWeekday: in month [a] the [c]th weekday [b] (1 = Monday);
/// - weekdayBefore: the last weekday [c] before day [b] of month [a];
/// - date: one day of one year: year [a], month [b], day [c] (research of
///   29 November 2026: holidays by the moon, from the official list of
///   that year).
enum HolidayKind { fixed, easter, nthWeekday, weekdayBefore, date }

class HolidayDay {
  final HolidayKind kind;
  final int a;
  final int b;
  final int c;
  final int? fromYear;
  final int? untilYear;
  const HolidayDay(this.kind, this.a,
      [this.b = 0, this.c = 0, this.fromYear, this.untilYear]);
}

class HolidayRule {
  final RuleMeta meta;

  /// The name of the set ("nl", "ontario"): [HolidaySet.name].
  final String id;
  final List<HolidayDay> days;

  /// A holiday in the weekend moves to the next weekday (Ontario).
  final bool shiftToWeekday;
  const HolidayRule(this.meta, this.id, this.days,
      {this.shiftToWeekday = false});
}

/// Where a tariff holds: a country [cc], optionally one state [adm], one
/// region of Belgium, or only (not) in the named towns.
/// Location facts (5 December 2026): or only (not) in the named areas, a
/// village's GeoNames admin-1 name ([Place.area]: "Madeira"), and not in
/// the states [notAdm] ("MY-12").
class TariffWhere {
  final String cc;
  final String? adm;
  final Region? region;
  final List<String> towns;
  final List<String> notTowns;
  final List<String> areas;
  final List<String> notAreas;
  final List<String> notAdm;

  /// Only where this company runs the grid (core/grid_areas.dart).
  final String? gridArea;

  /// Whether the tariff may be chosen at once where it is the only one:
  /// false where it holds for a part of the households only.
  final bool auto;
  const TariffWhere(this.cc,
      {this.adm,
      this.region,
      this.towns = const [],
      this.notTowns = const [],
      this.areas = const [],
      this.notAreas = const [],
      this.notAdm = const [],
      this.gridArea,
      this.auto = true});
}

/// [band] from [fromMin] up to [toMin] (minutes after midnight).
class TariffHours {
  final int fromMin;
  final int toMin;
  final Band band;
  const TariffHours(this.fromMin, this.toMin, this.band);
}

/// The hours of the days named in [days] ("weekday", "weekend", "fri",
/// "sat", "sun", "holiday", "all"), in [months] when given: the first
/// matching [hours], else [orElse]. "weekend" is Saturday and Sunday; a
/// country that rests on Friday and Saturday (Israel) names "fri" and
/// "sat" in a row before the one with "sun" and "weekday" (research of
/// 29 November 2026).
class TariffRow {
  final List<String> days;
  final List<int>? months;
  final List<TariffHours> hours;
  final Band orElse;
  const TariffRow(this.days, this.orElse,
      {this.months, this.hours = const []});

  /// Whether this row is about the wall time [w]: its month (when the
  /// row names months) and one of its day names. "weekday" is Monday to
  /// Friday by the calendar, also on a public holiday; the row that names
  /// "holiday" must stand before it to win (the first matching row counts).
  bool matches(DateTime w, bool holiday) {
    final m = months;
    if (m != null && !m.contains(w.month)) return false;
    final wd = w.weekday;
    for (final d in days) {
      final hit = switch (d) {
        'all' => true,
        'holiday' => holiday,
        'weekend' => wd == DateTime.saturday || wd == DateTime.sunday,
        'weekday' => wd <= DateTime.friday,
        'fri' => wd == DateTime.friday,
        'sat' => wd == DateTime.saturday,
        'sun' => wd == DateTime.sunday,
        _ => false,
      };
      if (hit) return true;
    }
    return false;
  }
}

/// The rows that hold from [from] until [until] (local days, or open).
class TariffPeriod {
  final String? from;
  final String? until;
  final List<TariffRow> rows;

  /// u1price (C42): the summary of this period's cheap hours when it
  /// differs from the rule's ([TariffRule.cheapHours]; Portugal from July
  /// 2027). tool/regelboek.py checks it against the rows.
  final String? cheapHours;
  const TariffPeriod(this.rows, {this.from, this.until, this.cheapHours});
}

/// The price of [band], in [months] when given.
class TariffPrice {
  final Band band;
  final List<int>? months;
  final double price;
  const TariffPrice(this.band, this.price, {this.months});
}

/// Fixed cheap hours with their source, as data.
class TariffRule {
  final RuleMeta meta;
  final String id;
  final String name;

  /// The short source shown with the hours ("OEB").
  final String label;
  final List<TariffWhere> where;
  final String? holidays;
  final List<Band> bands;
  final String cheapHours;
  final bool weekendCheap;
  final bool proposal;

  /// False for a tariff the user does not pick (Denmark's grid tariff).
  final bool listed;

  /// A grid fee per time of day that the user picks next to a fixed price
  /// (Germany, § 14a EnWG Modul 3): not a contract ([listed] is false).
  final bool gridFee;
  final List<TariffPeriod> periods;
  final String? priceCurrency;
  final String? priceLabel;
  final List<TariffPrice> prices;

  /// u2price (low, dim 10): the last day the [prices] hold (JJJJ-MM-DD),
  /// when they have their own end (Ontario: the OEB sets them again on
  /// 1 May and 1 November). After it only the hours stay.
  final String? priceUntil;

  /// What the reader must know with the hours ("freeCap24": at most
  /// 24 kWh a day is free), or null.
  final String? remark;

  const TariffRule(
    this.meta, {
    required this.id,
    required this.name,
    required this.label,
    required this.where,
    required this.bands,
    required this.cheapHours,
    required this.periods,
    this.holidays,
    this.weekendCheap = false,
    this.proposal = false,
    this.listed = true,
    this.gridFee = false,
    this.priceCurrency,
    this.priceLabel,
    this.prices = const [],
    this.priceUntil,
    this.remark,
  });

  /// The period at wall-clock time [w]; [holiday]: its date is a holiday
  /// of [holidays].
  Band bandAt(DateTime w, bool holiday) {
    final day = ruleDay(w);
    // A grid fee is next to a fixed price: outside its dates one price.
    if (gridFee && !meta.inForce(day)) return Band.mid;
    final minute = w.hour * 60 + w.minute;
    for (final p in periods) {
      if (p.from != null && day.compareTo(p.from!) < 0) continue;
      if (p.until != null && day.compareTo(p.until!) > 0) continue;
      for (final r in p.rows) {
        if (!r.matches(w, holiday)) continue;
        for (final h in r.hours) {
          if (minute >= h.fromMin && minute < h.toMin) return h.band;
        }
        return r.orElse;
      }
    }
    // No row for this moment: the dear side, never a promise.
    return bands.last;
  }

  /// R7 (round 4): whether every row for a holiday is cheap all day, so
  /// the summary may say "and on holidays". Uruguay's TRT drops only the
  /// peak on a holiday: the day hours stay "Llano", not cheap.
  bool get holidaysAllCheap => periods.every((p) => p.rows
      .where((r) => r.days.contains('holiday'))
      .every((r) => r.orElse.cheap && r.hours.every((h) => h.band.cheap)));

  /// u1price (C42): the summary of the cheap hours on [day] (a
  /// [ruleDay]): the period's own when it has one, else [cheapHours].
  /// Where the hours of a workday differ per season, those of [day]'s
  /// month: the summary then only holds what is cheap all year.
  String cheapHoursOn(String day) {
    for (final p in periods) {
      if (p.from != null && day.compareTo(p.from!) < 0) continue;
      if (p.until != null && day.compareTo(p.until!) > 0) continue;
      return _seasonHours(p, day) ?? p.cheapHours ?? cheapHours;
    }
    return cheapHours;
  }

  /// The cheap hours of a workday in [day]'s month ("02:00–04:00,
  /// 11:00–15:00"), or null where [p] has one set
  /// of hours for all months, or no dear hour in this one.
  static String? _seasonHours(TariffPeriod p, String day) {
    final month = int.parse(day.substring(5, 7));
    TariffRow? row;
    for (final r in p.rows) {
      if (!r.days.contains('weekday') && !r.days.contains('all')) continue;
      final m = r.months;
      if (m != null && !m.contains(month)) continue;
      row = r;
      break;
    }
    if (row == null || row.months == null) return null;
    final cheap = List.filled(24 * 60, row.orElse.cheap);
    for (final h in row.hours) {
      cheap.fillRange(h.fromMin, h.toMin, h.band.cheap);
    }
    if (!cheap.contains(true) || !cheap.contains(false)) return null;
    String hm(int m) => '${'${m ~/ 60}'.padLeft(2, '0')}:'
        '${'${m % 60}'.padLeft(2, '0')}';
    final out = <String>[];
    for (var i = 0; i < cheap.length; i++) {
      // A stretch starts here: cheap, and dear the minute before.
      if (!cheap[i] || cheap[(i - 1) % cheap.length]) continue;
      var end = i;
      while (cheap[end % cheap.length]) {
        end++;
      }
      out.add('${hm(i)}–${hm(end % cheap.length)}');
    }
    return out.join(', ');
  }

  /// The price of [b] at [w], or null without one.
  double? priceOf(Band b, DateTime w) {
    final until = priceUntil;
    if (until != null && ruleDay(w).compareTo(until) > 0) return null;
    for (final p in prices) {
      if (p.band != b) continue;
      final m = p.months;
      if (m != null && !m.contains(w.month)) continue;
      return p.price;
    }
    return null;
  }

  /// The entry of [where] that covers this place, or null.
  /// Location facts (5 December 2026): [area], the place's GeoNames
  /// admin-1 name: a tariff of named towns or areas holds in either.
  TariffWhere? whereFor(String iso, String? adm, Region? region, String town,
      {String? area, List<String>? gridAreas}) {
    for (final w in where) {
      if (w.cc != iso) continue;
      if (w.adm != null && w.adm != adm) continue;
      if (w.region != null && w.region != region) continue;
      if ((w.towns.isNotEmpty || w.areas.isNotEmpty) &&
          !w.towns.contains(town) &&
          !(area != null && w.areas.contains(area))) {
        continue;
      }
      if (w.notTowns.contains(town)) continue;
      if (area != null && w.notAreas.contains(area)) continue;
      if (adm != null && w.notAdm.contains(adm)) continue;
      // Not left out where the grid companies are not known.
      if (w.gridArea != null &&
          gridAreas != null &&
          !gridAreas.contains(w.gridArea)) {
        continue;
      }
      return w;
    }
    return null;
  }
}

/// The place code of one of the ten countries, per [region] where the
/// rules differ ("BE-VLG"), else the country ("NL"). Null for
/// [Country.world]: its towns carry their own codes.
String? ruleWhere(Country c, [Region? region]) {
  if (c == Country.world) return null;
  final cc = c.name.toUpperCase();
  return switch (region) {
    Region.flanders => '$cc-VLG',
    Region.wallonia => '$cc-WAL',
    Region.brussels => '$cc-BRU',
    // u1price (C20): Northern Ireland has rules of its own (plug-in).
    Region.northernIreland => '$cc-NIR',
    _ => cc,
  };
}

/// Persona audit F1/F2: whether a fact of [kind] for [where] is in force
/// on [now] (and not past its shelf life).
bool factInForce(String where, FactKind kind, [DateTime? now]) {
  final day = ruleDay(now);
  return factRules.any((r) =>
      r.where == where &&
      r.kind == kind &&
      r.meta.inForce(day) &&
      !r.meta.stale(day));
}

/// The rule of [rules] for [where] that is in force on [day], or null.
/// Stale rules count too: the caller decides with [RuleMeta.stale].
/// Cluster kappa: only a rule that holds in [town] ([PlaceRule.holdsIn]).
/// [adm]: the place's state, for a rule not in some states ([PlaceRule.notAdm]).
T? ruleAt<T extends PlaceRule>(List<T> rules, String? where, String day,
    {String? town, String? adm}) {
  if (where == null) return null;
  for (final r in rules) {
    if (r.where == where &&
        r.meta.inForce(day) &&
        r.holdsIn(town, adm: adm)) {
      return r;
    }
  }
  return null;
}

/// The savings rule for [where] (and [town]) on [day]: in force, and null
/// once stale.
SavingsRule? savingsRuleAt(String? where, String day,
    {String? town, String? adm}) {
  final r = ruleAt(savingsRules, where, day, town: town, adm: adm);
  return r == null || r.meta.stale(day) ? null : r;
}

/// The scheme of kind [kind] for [where] (and [town]) on [day], or null.
SchemeRule? schemeAt(String? where, SchemeKind kind, String day,
    {String? town, String? adm}) {
  if (where == null) return null;
  for (final r in schemeRules) {
    if (r.where == where &&
        r.kind == kind &&
        r.meta.inForce(day) &&
        r.holdsIn(town, adm: adm)) {
      return r;
    }
  }
  return null;
}

/// The first of [kinds] the place has on [day]: the town's state [adm]
/// first, then its country [cc]; only rules that hold in [town].
SchemeRule? schemeFor(String? cc, String? adm, List<SchemeKind> kinds,
    {DateTime? now, String? town}) {
  final day = ruleDay(now);
  for (final w in [adm, cc]) {
    for (final k in kinds) {
      final r = schemeAt(w, k, day, town: town, adm: adm);
      if (r != null) return r;
    }
  }
  return null;
}

/// The plug-in solar rule of a place: the state's, else the country's.
/// Masterplan R2: the watts are an amount, so a rule past its shelf life
/// is not used ([RuleMeta.stale]): the app then says the limit differs per
/// country ([plugInUsualMaxWatts]). Whether a plug may be used at all is a
/// safety rule and stays ([plugInByPlugAllowed]).
PlugInRule? plugInRuleFor(Country c,
    {String? cc, String? adm, Region? region, DateTime? now}) {
  final r = _plugInRuleAt(c, cc: cc, adm: adm, region: region, now: now);
  return r == null || r.meta.stale(ruleDay(now)) ? null : r;
}

/// u1price (C20): regions whose plug-in rule is not the country's: no
/// fall-back to the country there. Northern Ireland is not under Great
/// Britain's SI 2026/848 ("Not in Northern Ireland", plug-gb's note), so
/// its limit is "not known" until a rule of its own is found.
const _plugInOwnRegions = {'GB-NIR'};

/// u2price (D29): whether [where] has plug-in rules of its own (no
/// fall-back to the country), for the rule-book screen's list.
bool plugInOwnRegion(String where) => _plugInOwnRegions.contains(where);

PlugInRule? _plugInRuleAt(Country c,
    {String? cc, String? adm, Region? region, DateTime? now}) {
  final day = ruleDay(now);
  if (c != Country.world) {
    // u1price (C20): the region's rule first, then the country's (as
    // [savingsGapIn]).
    final own = ruleWhere(c, region);
    return ruleAt(plugInRules, own, day) ??
        (_plugInOwnRegions.contains(own)
            ? null
            : ruleAt(plugInRules, ruleWhere(c), day));
  }
  return ruleAt(plugInRules, adm, day) ?? ruleAt(plugInRules, cc, day);
}

/// Whether a plug-in set may be plugged into a socket here (true where no
/// rule is known). Also from a rule past its shelf life: a "no" for
/// safety is never dropped by itself.
bool plugInByPlugAllowed(Country c,
        {String? cc, String? adm, Region? region, DateTime? now}) =>
    _plugInRuleAt(c, cc: cc, adm: adm, region: region, now: now)?.plug ??
    true;

/// The watts the plug-in picker goes up to where no rule is known: the
/// usual European set. The text then says the limit differs per country.
const plugInUsualMaxWatts = 800;

/// The most a plug-in (balcony) solar set may deliver in this place, in
/// watts: the rule's, or [plugInUsualMaxWatts] where none is known.
///
/// u2price (low, dim 10): a rule past its shelf life never makes the
/// limit higher than it last was (Switzerland and Liechtenstein: 600 W):
/// the usual 800 W only where that is not more than the old rule's.
int plugInMaxWattsFor(Country c,
    {String? cc, String? adm, Region? region, DateTime? now}) {
  final shown = plugInRuleFor(c, cc: cc, adm: adm, region: region, now: now);
  if (shown != null) return shown.watts;
  final old = _plugInRuleAt(c, cc: cc, adm: adm, region: region, now: now);
  return old != null && old.watts < plugInUsualMaxWatts
      ? old.watts
      : plugInUsualMaxWatts;
}

/// Whether the set must stay below [plugInMaxWattsFor] (not reach it).
bool plugInLimitBelowFor(Country c,
        {String? cc, String? adm, Region? region, DateTime? now}) =>
    plugInRuleFor(c, cc: cc, adm: adm, region: region, now: now)?.below ??
    false;

/// Kernflow B8 (§5): what a country question asks.
enum QuestionAsk {
  /// "Heb je het tarief {naam}? Goedkoop: {uren}." [Ja] chooses that
  /// tariff ([QuestionRule.tariffs], one of tariffs.json).
  tariff,

  /// After "Bij mij is het anders" where everyone nets: "Kost stroom bij
  /// jou meer op vaste uren?" [Ja] opens the own hours.
  dearHours,
}

/// Kernflow B8: the answer a question waits for.
enum QuestionAfter {
  /// "Bij mij is het anders" (Settings.nettingSaid false).
  nettingDifferent,
}

/// Kernflow B8 (§5): a question Today asks in one place (or, with
/// [scheme], wherever that scheme holds), from day [day] of use.
class QuestionRule {
  final RuleMeta meta;
  final String? where;
  final SchemeKind? scheme;
  final QuestionAsk ask;
  final int day;
  final List<String> tariffs;
  final QuestionAfter? after;
  const QuestionRule(this.meta, this.where, this.ask,
      {required this.day,
      this.scheme,
      this.tariffs = const [],
      this.after});
}

/// How long an answer to a country question holds: then it is asked
/// again (the owner's six months, as a rule's shelf life).
const kQuestionAnswerMonths = 6;

/// Kernflow B8 (§5): the first question of [questionRules] for a place
/// whose codes are [places] (state, region, country: "US-CA", "US"),
/// on [day] ("2026-11-14") and day [useDay] of use. [schemes]: the kinds
/// of scheme the place has; [nettingDifferent]: "Bij mij is het anders"
/// was said. [answered]: the question was answered and the answer still
/// holds. [applies]: the household's side (no contract chosen yet, the
/// tariff shown here). One at a time, in the file's order.
QuestionRule? nextQuestion({
  required List<String> places,
  required String day,
  required int useDay,
  Set<SchemeKind> schemes = const {},
  bool nettingDifferent = false,
  bool Function(QuestionRule q)? answered,
  bool Function(QuestionRule q)? applies,
}) {
  for (final q in questionRules) {
    if (!q.meta.inForce(day) || useDay < q.day) continue;
    final here = q.scheme != null
        ? schemes.contains(q.scheme)
        : places.contains(q.where);
    if (!here) continue;
    if (q.after == QuestionAfter.nettingDifferent && !nettingDifferent) {
      continue;
    }
    if (answered?.call(q) ?? false) continue;
    if (!(applies?.call(q) ?? true)) continue;
    return q;
  }
  return null;
}

/// F8 (persona audit, 6 December 2026): the ids of the rules whose
/// "nakijken vóór" ([RuleMeta.reviewBy]) lies before [day] (a rule day,
/// "2027-01-01"), sorted. For the test that fails when the rule book was
/// not reviewed in time (test/regels_nakijken_test.dart); the app itself
/// hides an amount only after [RuleMeta.hideAfter] or [RuleMeta.validUntil].
List<String> rulesPastReview(String day) => [
      for (final m in allRuleMetas)
        if (m.reviewBy.compareTo(day) < 0) m.id
    ]..sort();

/// Every rule's meta, for the tests and the tool's counterpart in Dart.
List<RuleMeta> get allRuleMetas => [
      for (final r in savingsRules) r.meta,
      for (final r in schemeRules) r.meta,
      for (final r in legacyRules) r.meta,
      for (final r in capacityRules) r.meta,
      for (final r in gridPeakRules) r.meta,
      for (final r in plugInRules) r.meta,
      for (final r in holidayRules) r.meta,
      for (final r in tariffRules) r.meta,
      for (final r in questionRules) r.meta,
      for (final r in factRules) r.meta,
    ];
