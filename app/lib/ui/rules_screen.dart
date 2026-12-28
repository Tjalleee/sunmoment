// MASTERPLAN batch 5 (R3, internal notes): "Regels in
// jouw land". The rules of the rule book (app/regels/*.json) the app uses
// for the user's place, each with its source, the day it was checked and
// "Klopt dit niet?" (the existing feedback screen, with the rule's id).
// Behind [rulesScreenEnabled] (config.dart), a row in Privacy & bronnen.
library;

import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../core/holidays.dart' show HolidaySet, holidaysIn;
import '../core/place_clock.dart' show clockHour, placeNow;
import '../core/regelboek.dart';
import '../core/tariff.dart' show TariffPlace, TouPreset;
import '../data/countries.dart' show Country, SavingsGap;
import '../data/regelboek_gen.dart';
import '../data/world_savings.dart' show worldRegionNets;
import '../data/settings.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'contract_fields.dart' show presetSummary;
import 'app_icon.dart';
import 'icon_scale.dart' show scaledIconSize;
import 'open_link.dart';

/// The kinds of rule the screen names, in the screen's order.
enum RuleKind {
  savings,
  scheme,
  // V6: a fact of the law the app explains (app/regels/facts.json).
  fact,
  legacy,
  capacity,
  gridPeak,
  plugIn,
  tariff,
  holidays,
}

/// One rule on the screen. [name]: the tariff's own name ("2.0TD").
/// [future]: it holds only from [RuleMeta.validFrom] on.
/// V6: [rule] is the rule itself (what [ruleLines] says it holds);
/// [countsFrom]: the day a savings amount starts to count (the day after
/// national net metering ends, "yyyy-mm-dd"), or null: now.
class RuleEntry {
  final RuleKind kind;
  final RuleMeta meta;
  final String? name;
  final bool future;
  final Object? rule;
  final String? countsFrom;

  /// R9 (round 4): a holiday list with no day in this year (an official
  /// list per year that is not out yet): holidays count as working days.
  final bool noDaysThisYear;
  const RuleEntry(this.kind, this.meta,
      {this.name,
      this.future = false,
      this.rule,
      this.countsFrom,
      this.noDaysThisYear = false});
}

/// The rules for a place whose codes are [places] (state or region, then
/// the country: [Settings.rulePlaces]) and whose tariffs follow [place],
/// on [now]. Only rules in force and within their shelf life, or that
/// start later (Austria's monthly peak from 2027: shown with its date).
/// No rule is made up here: each comes with the source the rule book has.
///
/// Core batch (P059-0): of the place's tariffs only [tariffId], the one
/// the user's contract uses (and its holidays): the screen says "Geldt
/// nu", and a Dutch user with hourly prices has no "Dubbeltarief".
/// Cluster kappa (29 November 2026): the town for the rules of some towns
/// only ([PlaceRule.holdsIn]): a world town's name, as
/// [Settings.ruleTown]; null for the ten countries.
String? _town(TariffPlace place) =>
    place.country == Country.world ? place.placeName : null;

///
/// P059-3 (open findings, 30 Nov 2026): [legacyNetting] is the user's
/// "I still have the old scheme" ([Settings.legacyNettingOn]): the app
/// then shows no savings amount, so the screen does not list one either.
///
/// R1 (round 4): [plugIn] is a balcony set ([Settings.plugInSolar]): its
/// own savings line where the country has one, as the app counts it.
///
/// Review 21 (21.16.1): [onStale] is called once for each rule of these
/// places that is left out only because nobody checked it for too long
/// ([RuleMeta.stale]), so the screen does not say "no rules" for them.
List<RuleEntry> rulesFor(List<String> places, TariffPlace place,
    {DateTime? now,
    String? tariffId,
    bool legacyNetting = false,
    bool plugIn = false,
    void Function()? onStale}) {
  final day = ruleDay(now);
  final out = <RuleEntry>[];
  // A fact of the state or region replaces the country's fact of the same
  // kind (Northern Ireland has its own complaints body and grid company).
  bool replaced(FactRule f) => factRules.any((o) =>
      o.kind == f.kind &&
      places.contains(o.where) &&
      places.indexOf(o.where) < places.indexOf(f.where) &&
      o.meta.inForce(day) &&
      !o.meta.stale(day));
  void add<T extends PlaceRule>(RuleKind kind, List<T> rules) {
    for (final r in rules) {
      if (r is FactRule && places.contains(r.where) && replaced(r)) continue;
      // Cluster kappa (29 November 2026): a rule of some towns only.
      if (!places.contains(r.where) ||
          !r.holdsIn(_town(place), adm: place.adm)) {
        continue;
      }
      final m = r.meta;
      if (m.stale(day)) {
        onStale?.call();
        continue;
      }
      // a25fix7 (rules-2): a withdrawn rule is not shown as "later" either.
      final later = !m.withdrawn &&
          m.validFrom != null &&
          day.compareTo(m.validFrom!) < 0;
      if (!m.inForce(day) && !later) continue;
      out.add(RuleEntry(kind, m, future: later, rule: r));
    }
  }

  // The savings rule: only the most precise place's (as the app uses it).
  // V6: while national net metering holds here, the amount counts from
  // the day after it ends (Country.nettingEnds, savingsGapFor).
  String? nettingEnds;
  for (final s in schemeRules) {
    if (places.contains(s.where) &&
        s.kind == SchemeKind.nationalNetting &&
        s.meta.inForce(day)) {
      final e = s.meta.endsOn;
      if (e != null) nettingEnds = ruleDay(e);
    }
  }
  // R1 (round 4): the amount the app itself uses (savingsGapFor): a
  // balcony set's own line first ([plugIn], the ten countries only); the
  // most precise place's line, and when that one is too old no fall-back
  // to the country's (it counts as left out for its age); a world state
  // where everyone nets has no amount, not the country's.
  SavingsRule? used;
  if (!legacyNetting) {
    if (plugIn && place.country != Country.world) {
      for (final w in places) {
        final p = ruleAt(plugInSavingsRules, w, day);
        if (p == null) continue;
        if (p.meta.stale(day)) {
          onStale?.call();
        } else {
          used = p;
        }
        break;
      }
    }
    for (final (i, w) in (used == null ? places : const <String>[]).indexed) {
      if (i > 0 &&
          place.country == Country.world &&
          worldRegionNets(place.adm, cc: place.cc, now: now, town: _town(place))) {
        break;
      }
      final r = ruleAt(savingsRules, w, day, town: _town(place), adm: place.adm);
      if (r == null) continue;
      if (r.meta.stale(day)) {
        onStale?.call();
      } else {
        used = r;
      }
      break;
    }
  }
  if (used != null) {
    out.add(RuleEntry(RuleKind.savings, used.meta,
        rule: used, countsFrom: nettingEnds));
  }
  add(RuleKind.scheme, schemeRules);
  add(RuleKind.fact, factRules);
  add(RuleKind.legacy, legacyRules);
  add(RuleKind.capacity, capacityRules);
  add(RuleKind.gridPeak, gridPeakRules);
  // u2price (D29): the plug-in rule the app itself uses: the most precise
  // place's first, and no country rule for a region with rules of its own
  // (Northern Ireland is not under Great Britain's SI 2026/848).
  // R8 (round 4): as plugInRuleFor reads it: the place's rule in force
  // decides, also when it is too old to show (then the app says the
  // limit differs per country, so no country rule here either); a rule
  // that starts later is listed with its date while the country's still
  // holds (Virginia, California, New Jersey in 2027).
  for (final w in places) {
    add(RuleKind.plugIn, [
      for (final r in plugInRules)
        if (r.where == w) r
    ]);
    if (ruleAt(plugInRules, w, day) != null || plugInOwnRegion(w)) break;
  }
  final holidays = <String>{};
  for (final t in tariffRules) {
    // P059-1: a tariff without places of its own (Denmark's grid tariff,
    // dk_net) counts where the user's contract uses it.
    if (t.id != tariffId ||
        (t.where.isNotEmpty &&
            t.whereFor(place.iso, place.adm, place.region, place.placeName,
                    area: place.area, gridAreas: place.gridAreas) ==
                null) ||
        !t.meta.shown(day)) {
      continue;
    }
    // T1 (u1taal): the tariff in the app's language.
    out.add(RuleEntry(RuleKind.tariff, t.meta,
        name: S.tariefNaam(t.id, t.name), rule: t));
    if (t.holidays case final h?) holidays.add(h);
  }
  for (final h in holidayRules) {
    if (holidays.contains(h.id) && !h.meta.stale(day) && !h.meta.withdrawn) {
      final set = HolidaySet.byName(h.id);
      out.add(RuleEntry(RuleKind.holidays, h.meta,
          rule: h,
          noDaysThisYear: set != null &&
              holidaysIn(set, int.parse(day.substring(0, 4))).isEmpty));
    }
  }
  return out;
}

String _kindText(RuleEntry e) => switch (e.kind) {
      RuleKind.savings => S.regelBesparing,
      RuleKind.scheme => S.regelRegeling,
      RuleKind.fact => switch ((e.rule as FactRule?)?.kind) {
          FactKind.nettingEnds => S.regelFeitSalderenTitel,
          FactKind.feedInMinimum => S.regelFeitMinimumTitel,
          FactKind.feedInCosts || null => S.regelFeitKostenTitel,
          FactKind.batteryTax => S.regelFeitBatterijTitel,
          FactKind.timeVaryingOffer => S.regelFeitTijdTitel,
          FactKind.surplusCapped => S.regelFeitOverschotTitel,
          FactKind.negativePriceNoPayment => S.regelFeitNegatiefTitel,
          FactKind.exportCap => S.regelFeitExportgrensTitel,
          FactKind.exportCapHalf => S.regelFeitExportHelftTitel,
          FactKind.timeVariableGridFee => S.regelFeitNettariefTijdTitel,
          FactKind.exportCreditLocked => S.regelFeitExportVastTitel,
          FactKind.complaintHelp => S.regelFeitHulpTitel,
          FactKind.batteryRebateShrinks => S.regelFeitAccusubsidieTitel,
          FactKind.feedInTaxFree => S.regelFeitBelastingvrijTitel,
          FactKind.feedInCreditGone => S.regelFeitKortingWegTitel,
          FactKind.feedInTenYears => S.regelFeitTienJaarPrijsTitel,
          FactKind.oldSchemeTenYears => S.regelFeitTienJaarOudTitel,
          FactKind.panelSubsidy => S.regelFeitSubsidiePanelenTitel,
          FactKind.noVat => S.regelFeitGeenBtwTitel,
          FactKind.peakExportRebate => S.regelFeitPiekVergoedingTitel,
          FactKind.hourlyFeedInChoice => S.regelFeitUurprijsTitel,
          FactKind.panelTaxDeduction => S.regelFeitAftrekTitel,
          FactKind.shareSurplus => S.regelFeitDelenTitel,
          FactKind.creditsExpire => S.regelFeitVerlooptTitel,
          FactKind.creditsOtherHome => S.regelFeitAnderHuisTitel,
          FactKind.offsetSameMonth => S.regelFeitPerMaandTitel,
          FactKind.registerPanels => S.regelFeitAanmeldenTitel,
          FactKind.feedInNeedsContract => S.regelFeitContractTitel,
          FactKind.sellUpToHalf => S.regelFeitHelftTitel,
          FactKind.taxCreditLeft => S.regelFeitKortingOverTitel,
          FactKind.oldSchemeDate => S.regelFeitOudeDatumTitel,
          FactKind.registerAfter => S.regelFeitMeldNaTitel,
          FactKind.registerBefore => S.regelFeitMeldVoorTitel,
          FactKind.noVatHome => S.regelFeitNulBtwTitel,
          FactKind.smallSolarTaxFree => S.regelFeitKleinBelastingvrijTitel,
          FactKind.feedInTwentyYears => S.regelFeitTwintigJaarTitel,
          FactKind.feedInMarketHour => S.regelFeitUurMarktTitel,
          FactKind.remoteTurnDown => S.regelFeitOpAfstandTitel,
          FactKind.powerCutSocket => S.regelFeitStopcontactTitel,
          FactKind.panelSupport => S.regelFeitSteunTitel,
        },
      RuleKind.legacy => S.regelOudeRegeling,
      // Fixer 62 (finding 156): Luxembourg's reference power is no charge
      // on the highest use; its own title.
      RuleKind.capacity => (e.rule as CapacityRule?)?.form ==
              CapacityForm.referencePower
          ? S.regelPiekReferentie
          : S.regelPiek,
      RuleKind.gridPeak => S.regelSpitsuren,
      RuleKind.plugIn => S.regelStekker,
      // T1 (u1taal): the described name says what it is; "Tarief" before
      // it doubled ("Tarief Dubbeltarief").
      RuleKind.tariff => e.name ?? S.regelTarief(''),
      RuleKind.holidays => S.regelFeestdagen,
    };

// a25fix7 (l10n-2): the language's own order of day, month and year.
String _day(String iso) => S.datumMetJaar(DateTime.parse(iso));

/// V6: what the rule of [e] says, in plain words, from the rule's own
/// data: the amount, the hours, the watts, the kind of scheme, the fact.
/// Empty where the title says it all (a tariff's holidays). Fixer 57: a
/// tariff says its cheap hours (as the tariff picker does), the one thing
/// a user checks here against the bill or the meter.
List<String> ruleLines(RuleEntry e) {
  final r = e.rule;
  return switch (r) {
    SavingsRule() => [
        if (e.countsFrom != null) S.regelVanaf(_day(e.countsFrom!)),
        S.regelWaardeBesparing(
            S.gapText(SavingsGap(r.low, r.high, r.currency))),
        S.regelWaardeSchatting,
      ],
    SchemeRule() => [
        switch (r.kind) {
          SchemeKind.nationalNetting => S.regelSalderenUitleg,
          SchemeKind.everyoneNets =>
            '${S.regelIedereenSaldeert}${S.zinTussen}${S.tariefSaldeert}',
          SchemeKind.exportPaysMore => S.terugleverenLoontMeer,
          SchemeKind.monthlyBlocks => S.maandBlokken,
          SchemeKind.exportEarnsNothing => S.terugleverenLevertNiets,
          SchemeKind.netBilling => S.terugleverenMinder,
          SchemeKind.buybackOwn => S.terugkoopEigen,
          SchemeKind.zoneNetting => S.salderenPerTijdvak,
        },
      ],
    FactRule() => [
        switch (r.kind) {
          FactKind.nettingEnds => S.regelFeitSalderen,
          FactKind.feedInMinimum => S.regelFeitMinimum,
          FactKind.feedInCosts => S.regelFeitKosten,
          FactKind.batteryTax => S.regelFeitBatterij,
          FactKind.timeVaryingOffer => S.regelFeitTijd,
          FactKind.surplusCapped => S.regelFeitOverschot,
          FactKind.negativePriceNoPayment => S.regelFeitNegatief,
          FactKind.exportCap => S.regelFeitExportgrens,
          FactKind.exportCapHalf => S.regelFeitExportHelft,
          FactKind.timeVariableGridFee => S.regelFeitNettariefTijd,
          FactKind.exportCreditLocked => S.regelFeitExportVast,
          FactKind.complaintHelp => S.regelFeitHulp(r.name!),
          FactKind.batteryRebateShrinks => S.regelFeitAccusubsidie,
          FactKind.feedInTaxFree => S.regelFeitBelastingvrij,
          FactKind.feedInCreditGone => S.regelFeitKortingWeg,
          FactKind.feedInTenYears => S.regelFeitTienJaarPrijs,
          FactKind.oldSchemeTenYears => S.regelFeitTienJaarOud,
          FactKind.panelSubsidy => S.regelFeitSubsidiePanelen,
          FactKind.noVat => S.regelFeitGeenBtw,
          FactKind.peakExportRebate => S.regelFeitPiekVergoeding,
          FactKind.hourlyFeedInChoice => S.regelFeitUurprijs,
          FactKind.panelTaxDeduction => S.regelFeitAftrek,
          FactKind.shareSurplus => S.regelFeitDelen,
          FactKind.creditsExpire => S.regelFeitVerloopt(r.months!),
          FactKind.creditsOtherHome => S.regelFeitAnderHuis,
          FactKind.offsetSameMonth => S.regelFeitPerMaand,
          FactKind.registerPanels => S.regelFeitAanmelden,
          FactKind.feedInNeedsContract => S.regelFeitContract,
          FactKind.sellUpToHalf => S.regelFeitHelft,
          FactKind.taxCreditLeft => S.regelFeitKortingOver,
          FactKind.oldSchemeDate => S.regelFeitOudeDatum,
          // Great Britain's rule names no company, only the abbreviation.
          FactKind.registerAfter => S.regelFeitMeldNa(
              r.name == 'DNO' ? S.regelNetbeheerderDno : r.name!),
          FactKind.registerBefore => S.regelFeitMeldVoor(r.name!),
          FactKind.noVatHome => S.regelFeitNulBtw,
          FactKind.smallSolarTaxFree => S.regelFeitKleinBelastingvrij,
          FactKind.feedInTwentyYears => S.regelFeitTwintigJaar,
          FactKind.feedInMarketHour => S.regelFeitUurMarkt,
          FactKind.remoteTurnDown => S.regelFeitOpAfstand,
          FactKind.powerCutSocket => S.regelFeitStopcontact,
          FactKind.panelSupport => S.regelFeitSteun(r.name!),
        },
      ],
    LegacyRule() => [S.regelOudeRegelingWaarde(S.regelingNaam(r.name))],
    CapacityRule() => [
        switch (r.form) {
          CapacityForm.measuredPeak => S.regelPiekKwartier,
          CapacityForm.referencePower => S.regelPiekVermogen,
          CapacityForm.demandSteps => S.regelPiekNetbedrijf,
          CapacityForm.agreedPowerBlocks => S.regelPiekBlokken,
          CapacityForm.dailyPeaks => S.regelPiekPerDag,
          CapacityForm.powerCut => S.regelPiekAfschakelen,
        },
      ],
    GridPeakRule() => [S.netTip(clockHour(r.fromHour), clockHour(r.toHour))],
    // Fixer 59 (r147, r150): the Netherlands has no official limit
    // (research report only), so no "may"; the Flemish source sets when
    // to report, not a limit; Wallonia and Brussels: report the set
    // (research report BE-3, WA-8, BR-8).
    PlugInRule() => switch (e.meta.id) {
        'plug-nl' => [S.regelStekkerGeenGrens(r.watts)],
        'plug-be' => [S.regelStekkerVlaanderen(r.watts)],
        // The 800 W is from the research report; the CWaPE text only
        // names the declaration (plug-be-wal note), so no "may" here.
        'plug-be-wal' ||
        'plug-be-bru' =>
          [S.regelStekkerGeenGrens(r.watts), S.regelStekkerMelden],
        // Area 17: LKW asks for registration (plug-li note); E-Control
        // asks to notify the grid operator two weeks before start (plug-at).
        'plug-li' => [S.regelStekkerTot(r.watts), S.regelStekkerMelden],
        'plug-at' => [S.stekkerMinderDan(r.watts), S.regelStekkerMelden],
        _ => [
            !r.plug
                ? S.stekkerAlleenVast
                : r.register
                    ? S.stekkerAanmeldenVanaf(r.watts)
                    : r.below
                        ? S.stekkerMinderDan(r.watts)
                        : S.regelStekkerTot(r.watts),
          ],
      },
    TariffRule() => [
        if (presetSummary(TouPreset.fromRule(r)) case final t
            when t.isNotEmpty)
          t
      ],
    HolidayRule() => [if (e.noDaysThisYear) S.rFeestdagenJaarOntbreekt],
    _ => const <String>[],
  };
}

/// V6: the source as the screen names it. A rule with only the research
/// report behind it (no official page found; internal notes D5) says
/// so in the user's language, not with the rule book's English note.
String ruleSourceText(RuleMeta m) =>
    m.sourceUrl == null
        ? S.regelAlleenOnderzoek
        : m.sourceName.replaceAll(_calculationNote, '').replaceAll(' ()', '');

/// The rulebook's own English note in the name of a source. The rule's
/// text says in the user's language that the range was worked out here.
final _calculationNote = RegExp(
    r'(?:[;,] |(?<=\())(?:(?:main input|import price only)[;,] )?the range is a calculation');

/// Research of 24 November 2026 (§3): a rule's status as the screen says
/// it: "decided, not in force yet" for one that starts later, or a
/// savings amount that counts only once national net metering ends (the
/// day follows in [S.regelVanaf]); otherwise "applies now".
/// Fixer 66 (review 167, D5): a rule in force with only our research
/// behind it (no source link) gets no "applies now", so it does not
/// look certain next to "no official source found" (null: no line).
String? ruleStatusText(RuleEntry e) => e.future || e.countsFrom != null
    ? S.regelStatusBesloten
    : e.meta.sourceUrl == null
        ? null
        : S.regelStatusGeldt;

class RulesScreen extends StatefulWidget {
  /// Read from storage when not given (tests pass their own).
  final Settings? settings;
  const RulesScreen({super.key, this.settings});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  late final Future<Settings?> _settings = widget.settings != null
      ? Future.value(widget.settings)
      : Settings.load().then<Settings?>((s) => s, onError: (Object _) => null);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.regelsTitel)),
          readable: true),
      body: ContentWidth(
        readable: true,
        child: FutureBuilder<Settings?>(
          future: _settings,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox.shrink();
            }
            final s = snap.data;
            var stale = 0;
            final rules = s == null
                ? const <RuleEntry>[]
                : rulesFor(s.rulePlaces, s.tariffPlace,
                    now: placeNow(),
                    tariffId: s.ruleTariffId,
                    legacyNetting: s.legacyNettingOn || s.legacyFeedInOn,
                    plugIn: s.hasPanels && s.plugInSolar,
                    onStale: () => stale++);
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                // P059-5: settings that cannot be read are no "no rules
                // for your place".
                // Review 21 (21.16.1): rules left out only because they
                // are too old to trust are no "no rules for your place".
                if (s != null && stale > 0) ...[
                  Text(S.regelsVerouderd,
                      key: const ValueKey('regels_verouderd')),
                  const SizedBox(height: 8),
                ],
                if (s == null || rules.isNotEmpty || stale == 0)
                  Text(
                      s == null
                          ? S.instellingenOnleesbaarTitel
                          : rules.isEmpty
                              ? S.regelsGeen
                              : S.regelsUitleg,
                      key: const ValueKey('regels_uitleg')),
                // Spacing standard (21 Nov 2026): 4 + each rule's 8 = 12.
                const SizedBox(height: 4),
                for (final r in rules) _RuleTile(r),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  final RuleEntry rule;
  const _RuleTile(this.rule);

  @override
  Widget build(BuildContext context) {
    final m = rule.meta;
    final url = m.sourceUrl;
    return Padding(
      key: ValueKey('regel_${m.id}'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            // Review 21 (21.8.2): a heading for the screen reader.
            title: Semantics(header: true, child: Text(_kindText(rule))),
            // V6: first what the rule says, then where it comes from.
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Research of 24 November 2026 (§3): the status in a word,
                // from the rule's own days: in force, or decided and
                // starting later. The rule book holds no proposals
                // (only what a source confirms; decision D4).
                if (ruleStatusText(rule) case final status?)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      status,
                      key: ValueKey('regel_status_${m.id}'),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                // A rule that starts later says so first. Its end day
                // follows right under it, in the same style: the period
                // reads as one, not as source data (fixer 58, review 151).
                for (final line in [
                  if (rule.future && m.validFrom != null)
                    S.regelVanaf(_day(m.validFrom!)),
                  if (m.validUntil != null) S.regelTotEnMet(_day(m.validUntil!)),
                  ...ruleLines(rule),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(line,
                        style: Theme.of(context).textTheme.bodyMedium),
                  ),
                const SizedBox(height: 4),
                // Fixer 57: only the source opens its page, with its own
                // 48 dp link (as the weetjes do), not the whole rule: a
                // touch to read the text no longer leaves the app. The
                // dates below keep it apart from "Klopt dit niet?".
                if (url == null)
                  Text(ruleSourceText(m))
                else
                  // Group Z (round 5): a screen reader hears that the
                  // source opens in the browser, as on Privacy en bronnen.
                  Semantics(
                    onTapHint: S.opentInBrowser,
                    child: TextButton.icon(
                    key: ValueKey('regel_bron_${m.id}'),
                    style: TextButton.styleFrom(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        minimumSize: const Size(48, 48)),
                    icon: AppIcon(Icons.open_in_new, size: scaledIconSize(context, 16)),
                    label: Text(ruleSourceText(m)),
                    onPressed: () => openOrCopy(context, url),
                  )),
                Text(S.regelNagekeken(_day(m.checked))),
              ],
            ),
          ),
          NotUnderThirteen(child: TextButton(
            key: ValueKey('regel_klopt_niet_${m.id}'),
            // Group C, angle 25: 48 dp high (compact made it 40), for a
            // shaky hand; flush with the text above. Review (trust): the
            // button's own size and colour, as the source link above, no
            // longer small and grey.
            style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => FeedbackScreen(
                    initialKind: FeedbackKind.fout,
                    initialMessage: S.regelFeedback(m.id)))),
            // Review 21 (21.8.1): the screen reader names the rule; the
            // button keeps its own tap action.
            child: Text(S.regelKloptNiet,
                semanticsLabel: '${S.regelKloptNiet} ${_kindText(rule)}'),
          )),
        ],
      ),
    );
  }
}
