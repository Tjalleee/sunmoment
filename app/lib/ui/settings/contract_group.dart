/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../today/contract_end_card.dart' show contractEndNear, contractEndPast;
import '../../core/contract_check.dart'
    show CompareKind, compareKindFor, showsContractCompare, showsExportCompare;
import '../../core/dk_grid.dart';
import '../../core/place_clock.dart';
import '../../core/price_advice.dart'
    show allInCurrencies, allInExampleExchange;
import '../../core/tariff.dart';
import '../../data/countries.dart';
import '../../data/day_prices.dart';
import '../../data/dk_grid_store.dart';
import '../../data/savings.dart';
import '../../l10n/strings.dart';
import '../calm_column.dart';
import '../place_picker.dart';
import '../setup_fields.dart';
import '../cheap_hours_note.dart';
import '../contract_fields.dart';
import '../grid_company_screen.dart';
import '../keep_height.dart';
import 'settings_group.dart';
import '../savings_screen.dart' show ContractCompareScreen;
import '../top10_cards.dart' show GridPeakLine, showsGridPeak;
import '../icon_scale.dart';
import '../whole_words.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';
import '../../config.dart'
    show
        contractEndCardEnabled,
        energinetPricesEnabled,
        priceChangeEnabled,
        tibberOn;
import '../../data/tibber_prices.dart' show tibberActive;
import '../own_price_screen.dart';
import 'epsilon_fields.dart' show ContractEndRow;
import 'price_change.dart';
import 'grid_hours_screen.dart';
import '../theme.dart';

class ContractGroup extends SettingsGroup {
  const ContractGroup(super.host);

  /// "Stroom en prijs" (review 4, #22): "Hoe betaal je je stroom?", the
  /// same as in the setup, with the optional prices per period, and with
  /// panels "Je stroomprijs" ([_tariffSection]) as a second part of the
  /// same card. Without panels this is where "Vul je prijzen in" leads.
  @override
  Widget build() {
    final c = s.dynamicContract
        ? (s.contract ?? const Contract(kind: ContractKind.dynamic))
            .copyWith(kind: ContractKind.dynamic)
        : s.contract;
    final withTariff = s.hasPanels;
    final tariff = withTariff ? _tariffSummary() : null;
    // Review 5, §7 (r5-f): "€ 0,28 · terug € 0,05 · kosten € 0,03"; the
    // contract before it only when it says something ("Weet ik niet" and
    // the figures did not fit on one line).
    final contract = c == null || c.kind == ContractKind.unknown
        ? null
        : contractSummary(c, s.tariffPlace);
    return SettingsGroupCard(
      key: const ValueKey('groep_contract'),
      // P051-5: a price tag (app_icon.dart), as the main group.
      icon: Icons.euro_outlined,
      title: S.stroomEnPrijs,
      // Round C1 (A3): the own weekend and season hours on a second line.
      summary: [
        tariff == null
            ? contractSummary(c, s.tariffPlace)
            : [?contract, tariff].join(' · '),
        ?contractSummaryMore(c, s.tariffPlace),
      ].join('\n'),
      initiallyExpanded: toContract ||
          (openTariff && withTariff),
      children: [
        // Spacing standard (21 Nov 2026): a mark to scroll to, no space.
        if (toContract) SizedBox(key: tariffKey, height: 0),
        SettingsPartTitle(S.contractVraag),
        ContractFields(
          // The one price moves between here and "Je stroomprijs".
          key: ValueKey('contract_velden|${s.hasPanels}'),
          value: c,
          place: s.tariffPlace,
          currency: s.currency,
          offersDynamic: offersDynamicPrices(s),
          pricesStopped: energinetPricesStopped(s),
          showPrices: true,
          hasPanels: s.hasPanels,
          // One price per kWh, one place: with panels it is in "Je
          // stroomprijs" below.
          onePrice: s.ownPrice,
          onOnePrice: s.hasPanels
              ? null
              : (p) {
                  setState(() => s.setOwnPrice(p));
                  priceCtrl.text = amountText(s.ownPrice);
                  save();
                },
          onChanged: (v) async {
            // Review 6, §12.1 (R3-E): another kind of contract changes
            // the plan: asked first, and "Ongedaan maken" after it.
            final before = s.contract;
            final beforeDynamic = s.dynamicContract;
            final beforeEnd = s.contractEnd;
            final otherKind = (v?.kind ?? ContractKind.unknown) !=
                (c?.kind ?? ContractKind.unknown);
            // LUX-3: a first choice (nothing or "Weet ik niet" before)
            // changes no plan the user had: no question, the undo stays.
            final first =
                before == null || before.kind == ContractKind.unknown;
            if (otherKind && !first) {
              if (!await confirmPlanChange(context)) return;
              if (!mounted) return;
            }
            setState(() {
              s.contract = v;
              s.dynamicContract = v?.kind == ContractKind.dynamic &&
                  offersDynamicPrices(s);
              // Another contract around the day the old one ends: that
              // day was the old one's, so Today no longer speaks of it.
              if (otherKind && !first && beforeEnd != null) {
                final today = placeNow();
                if (contractEndNear(beforeEnd, today) ||
                    contractEndPast(beforeEnd, today)) {
                  s.contractEnd = null;
                }
              }
            });
            unawaited(save());
            if (otherKind) {
              settingsChanged(host, contractSummary(v, s.tariffPlace), () {
                s.contract = before;
                s.dynamicContract = beforeDynamic;
                s.contractEnd = beforeEnd;
              });
            }
          },
        ),
        // Legal review 23-12-2026, section 3.5 ([kIesoPrices]): most
        // households in Ontario pay a regulated time-of-use rate (RPP), not
        // the zonal price: the hourly prices only for who really has them.
        if (offersDynamicPrices(s) && iesoZoneFor(s) != null)
          Padding(
            key: const ValueKey('ontario_rpp'),
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(S.prijsOntarioRpp,
                style: Theme.of(context).textTheme.bodySmall),
          ),
        // GROUP-W (angle 228, behind kCheapHoursNote): the fixed cheap
        // hours of the week as text, to share or print.
        CheapHoursNoteButton(settings: s),
        // Persona audit F3 (§ 14a EnWG Modul 3): Germany, the grid
        // operator's cheap hours next to a fixed price; no default hours.
        if (s.gridHoursOffered)
          ListTile(
            key: const ValueKey('net_uren'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.schedule),
            title: Text(S.netUrenTitel),
            subtitle: Text(gridHoursSummary(s)),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => GridHoursScreen(settings: s, save: save)));
              if (mounted) setState(() {});
            },
          ),
        // Cluster epsilon (E19, kContractEndCard): "Contract loopt tot".
        if (contractEndCardEnabled)
          ContractEndRow(
              settings: s,
              onChanged: () {
                setState(() {});
                save();
              }),
        // Denmark: the grid company's own hourly tariff (not with own
        // cheap hours: those are what the user pays).
        if (DkGridStore.offered(s) &&
            s.contract?.kind != ContractKind.timeOfUse)
          ListTile(
            key: const ValueKey('netbedrijf'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.electrical_services_outlined),
            title: Text(S.netbedrijfVraag),
            subtitle: Text([
              s.dkGridName ?? S.tariefWeetNiet,
              ?_gridZoneWarning,
            ].join('\n')),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: _pickGridCompany,
          ),
        // EIGEN-PRIJS (21 Dec 2026, test builds only): "Je eigen
        // stroomprijs" with the user's own Tibber account, for a dynamic
        // contract (also where the app has no zone prices, as in the
        // Netherlands).
        if (tibberOn &&
            s.offGrid == null &&
            (s.contract?.kind == ContractKind.dynamic ||
                s.tibberHomeId != null))
          ListTile(
            key: const ValueKey('instellingen_eigen_prijs'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.bolt),
            title: Text(S.eigenPrijsTitel),
            // When Tibber no longer takes the login: "log in again".
            subtitle: s.tibberHomeId != null
                ? TibberSourceText(settings: s)
                : Text(S.eigenPrijsNiet),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => OwnPriceScreen(settings: s, save: save)));
              if (mounted) setState(() {});
            },
          ),
        // r4-d: "Je eigen prijs per kWh" (all-in), as from the price strip
        // and the contract check: only for hourly prices, in EUR (the
        // exchange prices are in EUR) or DKK (review 5, §2.18).
        // Fixer 21 (review r49): only where the app shows hourly prices,
        // as the hint under "Je stroomprijs" ([_priceHint]).
        // EIGEN-PRIJS: not with the own Tibber price (that is all in).
        if (s.dynamicContract &&
            !tibberActive(s) &&
            compareKindFor(s) == CompareKind.hourly &&
            allInCurrencies.contains(s.currency))
          ListTile(
            key: const ValueKey('instellingen_allin'),
            contentPadding: EdgeInsets.zero,
            // A euro sign only for EUR; DKK gets a neutral money icon.
            leading: AppIcon(s.currency == 'EUR'
                ? Icons.euro_outlined
                : Icons.payments_outlined),
            title: Text(S.allInTitel),
            subtitle: Text(_allInSummary()),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => AllInFormulaScreen(settings: s)));
              if (mounted) setState(() {});
            },
          ),
        // R3-C (review 6, §1.11, E-11; Germany and Denmark): paid per
        // hour for what goes back? Then the feed-in value follows the
        // exchange price of the hour.
        // EIGEN-PRIJS: with the own Tibber price only where the place has
        // a price zone ([Settings.exportHourlyAsked]).
        if (s.exportHourlyAsked)
          // Review 9 #12 (R9B): the same large switch as the others.
          SunSwitchTile(
            key: const ValueKey('export_per_uur'),
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(S.exportPerUur),
            subtitle: Text(S.exportPerUurUitleg),
            value: s.exportHourly,
            onChanged: (v) {
              setState(() => s.exportHourly = v);
              save();
            },
          ),
        if (withTariff) ...[
          const Divider(height: 48),
          _tariffSection(),
        ],
        // Kernflow round A, A3 (§6, §7.1): off Today, here: "Past je
        // contract bij je?" (without panels) and "Fijn voor het net"
        // (only where an official source names the evening peak).
        // u1price (C21): the link only when there is something to
        // compare ([compareKindFor], as the overview): else the screen
        // was empty (Spain 2.0TD, own hours, Denmark with one price).
        // 8 Dec 2026: own cheap hours with panels have only the export
        // part ([showsExportCompare]): the link says so.
        if (showsContractCompare(s) ||
            showsExportCompare(s) ||
            showsGridPeak(s)) ...[
          const Divider(height: 48),
          if (showsContractCompare(s) || showsExportCompare(s))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('contract_vergelijk_open'),
                style: startEdgeLink(),
                icon: const AppIcon(Icons.compare_arrows),
                label: Text(showsContractCompare(s)
                    ? S.contractCheckTitel
                    : S.contractKijkTerugOpen),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => ContractCompareScreen(
                            settings: s,
                            toExport: !showsContractCompare(s)))),
              ),
            ),
          if (showsGridPeak(s)) GridPeakLine(country: s.country, region: s.region),
        ],
      ],
    );
  }

  /// r4-d: the all-in row's line: the example sum when filled in.
  String _allInSummary() {
    // As typed (in Denmark it counts once a grid company is picked).
    final f =
        s.allInFormula?.currency == s.currency ? s.allInFormula : null;
    final cur = s.currency;
    if (f == null || cur == null) return S.tariefWeetNiet;
    final x = allInExampleExchange(cur);
    final line = S.allInVoorbeeld(
        perKwhMoney(cur, x), perKwhMoney(cur, f.perKwhLocal(x)));
    // 9.6: in Denmark without the grid tariff, as the formula screen says.
    return cur == 'DKK' ? '$line\n${S.allInZonderNettarief}' : line;
  }

  /// The grid company lies in another price zone than the town: say so
  /// (the app uses the grid company's, [priceZoneFor]).
  String? get _gridZoneWarning {
    // Without Danish hourly prices (24 December 2026, [kEnerginetPrices]
    // off) there are no prices to take from either zone.
    if (!energinetPricesEnabled) return null;
    final grid = s.dkGridId == null ? null : s.dkGridZone;
    final town = townZoneFor(s)?.code;
    if (grid == null || town == null || grid == town) return null;
    return S.netbedrijfAndereZone(oost: grid == 'DK2');
  }

  Future<void> _pickGridCompany() async {
    final picked = await Navigator.of(context).push<GridCompany>(
        MaterialPageRoute(
            builder: (_) => GridCompanyScreen(current: s.dkGridId)));
    if (picked == null || !mounted) return;
    if (picked.id.isEmpty) {
      setState(() {
        s.dkGridId = null;
        s.dkGridName = null;
        s.dkGridZone = null;
        s.dkGridTariff = null;
      });
      await save();
      try {
        await DkGridStore.clear();
      } catch (e) {
        await logError('settings.dkgrid', e, typeOnly: true);
      }
      return;
    }
    setState(() {
      s.dkGridId = picked.id;
      s.dkGridName = picked.name;
      s.dkGridZone = picked.zone;
    });
    await save();
    final t = await DkGridStore.refresh(picked.id);
    if (!mounted || s.dkGridId != picked.id) return;
    setState(() => s.dkGridTariff = t);
  }

  /// Stores what the tariff fields hold now (nothing: no own tariff).
  void _saveTariff(
      {bool? netMetering,
      int? endsYear,
      bool keepEnds = true,
      bool? costFixed}) {
    final cur = s.currency;
    if (cur == null) return;
    final old = ownHere;
    final nets = netMetering ?? old?.netMetering ?? false;
    final change = s.priceChange;
    // Typed again: the planned price of before is back, in view below.
    final dropped = host.droppedPriceChange;
    var back = false;
    setState(() {
      s.ownTariff = tariffFromFields(priceCtrl.text, exportCtrl.text, cur,
          netMetering: nets,
          nettingEndsYear: keepEnds ? old?.nettingEndsYear : endsYear,
          exportCost: asksExportCost(s.country) ? costCtrl.text : null,
          // R3-C (review 6, §1.42): a fixed amount never counts per kWh.
          exportCostFixed: costFixed ?? old?.exportCostFixed ?? false);
      // Fixer 21 (review r51): every field emptied by hand is "Wissen"
      // too: a planned price goes with it (it would come back later and
      // replace a new price on its day).
      // Review 3-5: a change that came stays (it only counts with a
      // price again, priceChangeHere), so typing never loses the old
      // price of earlier years.
      if (s.ownTariff == null && !(s.priceChange?.done ?? false)) {
        s.planPriceChange(null);
        host.droppedPriceChange = change;
      } else if (dropped != null &&
          s.ownTariff?.price != null &&
          !identical(s.priceChange, dropped)) {
        if (s.ownTariff!.currency == dropped.currency &&
            (s.priceChange?.done ?? true)) {
          s.planPriceChange(dropped);
          back = true;
        }
        host.droppedPriceChange = null;
      }
    });
    save();
    if (back) {
      // Its "Ongedaan maken" has nothing left to undo.
      hideSettingsUndo();
      return;
    }
    // 9.3: a field empty for a moment while typing must not lose the
    // planned price for good: it can be undone, as "Weghalen".
    if (change != null && !identical(s.priceChange, change)) {
      settingsChanged(
          host, S.prijsVanafKnop, () => s.planPriceChange(change));
    }
  }

  /// "Je stroomprijs" in short, for the card's summary: only when filled
  /// in ("Niet ingevuld" next to the contract would read as missing).
  String? _tariffSummary() {
    final cur = s.currency;
    final own = ownHere;
    if (cur == null || own?.complete != true) return null;
    final cost = asksExportCost(s.country) ? own!.gapWhileNetting : null;
    return cost != null
        ? S.tariefKortKaalKosten(
            S.moneyIso(cur, S.perKwhInput(own!.price!, cur)),
            S.moneyIso(cur, S.perKwhInput(own.export!, cur)),
            S.moneyIso(cur, S.perKwhInput(cost, cur)))
        : S.tariefKortKaal(S.moneyIso(cur, S.perKwhInput(own!.price!, cur)),
            S.moneyIso(cur, S.perKwhInput(own.export!, cur)));
  }

  /// update 4 (u4settings, a50 #25): the line under "Je stroomprijs" that
  /// says which price to fill in, or null.
  String? _priceHint() {
    if (s.dynamicContract &&
        compareKindFor(s) == CompareKind.hourly &&
        allInCurrencies.contains(s.currency)) {
      return S.tariefUurUitleg;
    }
    if (!s.hasPanels || s.contract?.kind != ContractKind.timeOfUse) {
      return null;
    }
    return s.otherwiseBandPrice != null
        ? S.tariefBandUitleg
        : S.tariefBandLeeg;
  }

  /// Whether [gap] is a balcony set's own amount ([plugInSavingsRules],
  /// gap-de-plug-in): it differs from the roof's at this place.
  bool _balconyAmount(SavingsGap gap) {
    if (!s.hasPanels || !s.plugInSolar) return false;
    final roof = chooseSavings(s.country, s.placeCc,
            region: s.region,
            adm: s.placeAdm,
            town: s.ruleTown,
            legacyNetting: s.legacyNetting)
        .gap;
    return roof == null || roof.low != gap.low || roof.high != gap.high;
  }

  /// The own price per kWh and export pay, and whether the household
  /// nets. Optional: without it the country's range counts, if any. The
  /// second part of "Stroom en prijs" (key 'groep_prijs', as when it was
  /// a card of its own).
  Widget _tariffSection() {
    final cur = s.currency!;
    final own = ownHere;
    final countryChoice = chooseSavings(s.country, s.placeCc,
        region: s.region,
        adm: s.placeAdm,
        town: s.ruleTown,
        legacyNetting: s.legacyNetting,
        plugIn: s.hasPanels && s.plugInSolar);
    final countryGap = countryChoice.gap;
    // Netting is asked already (the old scheme) or known (the Dutch end
    // date): no second switch for it.
    final asksNetting =
        asksOwnNetting(s.country, s.placeCc, s.region,
            adm: s.placeAdm, town: s.ruleTown);
    final year = placeNow().year;
    // Feed-in costs ("terugleverkosten", strategie-nl-2026-11.md §4.4).
    final asksCost = asksExportCost(s.country);
    final ends = s.country.nettingEnds;
    // While it nets, with feed-in costs: what a kWh saves now and later.
    final ownGap = s.savings.own ? s.savings.gap : null;
    final costNow = ownGap?.whileNetting;
    // An emptied price takes the result lines and buttons under it away:
    // the page stays where it is while the user types the new one.
    return KeepHeight(
        child: CalmColumn(
      key: const ValueKey('groep_prijs'),
      children: [
        // Spacing standard (21 Nov 2026): a mark to scroll to, no space.
        if (!toContract) SizedBox(key: tariffKey, height: 0),
        SettingsPartTitle(S.tariefTitel),
        // update 4 (u4settings, a50 #25): which price goes here, by the
        // contract: with a day/night contract the savings count with the
        // cheap hours' price; with hourly prices this is the average with
        // everything, not the part on top of the exchange price.
        if (_priceHint() case final hint?) ...[
          Text(hint,
              key: const ValueKey('tarief_welke_prijs'),
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
        ],
        TariffFields(
          price: priceCtrl,
          export: exportCtrl,
          currency: cur,
          onChanged: _saveTariff,
          exportCost: asksCost ? costCtrl : null,
          // R3-C (review 6, §1.42): per kWh, or a fixed amount.
          costFixed: own?.exportCostFixed ?? false,
          onCostFixed: asksCost ? (v) => _saveTariff(costFixed: v) : null,
        ),
        // E8 (prijs1): a new price from a date on ("vanaf 1 januari").
        // Fixer 99 (r261): with band prices of a day/night contract this
        // price does not count (the hint above says so), so no new one
        // to plan; a change planned before stays, to take away.
        if (priceChangeEnabled && own?.price != null)
          if (switch (s.priceChangeHere) {
                final c? when !c.done => c,
                _ => null,
              }
              case final pending
              when pending != null || s.otherwiseBandPrice == null) ...[
          const SizedBox(height: 8),
          PriceChangeRow(
            key: const ValueKey('prijs_vanaf'),
            settings: s,
            own: own!,
            pending: pending,
            onChanged: (c) {
              final before = s.priceChange;
              final beforeTariff = s.ownTariff;
              final beforeHistory = s.priceHistory;
              final texts = (priceCtrl.text, exportCtrl.text);
              host.droppedPriceChange = null;
              setState(() {
                if (c == null) return s.planPriceChange(null);
                final now = placeNow();
                s.takePriceChange(c, DateTime(now.year, now.month, now.day));
              });
              // Its day has come already: the fields show the new price.
              if (c != null && (s.priceChange?.done ?? false)) {
                priceCtrl.text = amountText(s.ownTariff?.price);
                exportCtrl.text = amountText(s.ownTariff?.export);
                save();
                settingsChanged(host, S.tariefTitel, () {
                  s.ownTariff = beforeTariff;
                  s.priceChange = before;
                  s.priceHistory = beforeHistory;
                  priceCtrl.text = texts.$1;
                  exportCtrl.text = texts.$2;
                });
                return;
              }
              save();
              // Fixer 21 (review r48): "Weghalen" can be undone, as a
              // new contract.
              if (c == null && before != null) {
                settingsChanged(
                    host, S.prijsVanafKnop, () => s.planPriceChange(before));
              }
            },
          ),
        ],
        // R5-B (user test, 1): what to fill in while the household still
        // nets (the country's known end date).
        if (ends != null && placeNow().isBefore(ends)) ...[
          const SizedBox(height: 12),
          Text(S.tariefTerugSaldeert(ends.year),
              key: const ValueKey('tarief_terug_saldeert'),
              style: Theme.of(context).textTheme.bodyMedium),
        ],
        // R3-C (review 6, §7.8, UX-39): the result at once, when the
        // amounts count now (not while the household still nets).
        if (ownGap != null && ownGap.fromYear == null && ownGap.low > 0) ...[
          const SizedBox(height: 12),
          Text(
              // Group W (round 5): a worked-out amount as every other
              // sum writes it ([perKwhMoney]: "€0,23", not "€0,2263"),
              // as the calculator and "Zo rekenen we" do.
              S.tariefResultaat(perKwhMoney(cur, ownGap.low)),
              key: const ValueKey('tarief_resultaat'),
              style: Theme.of(context).textTheme.bodyMedium),
        ],
        if (costNow != null && ownGap!.fromYear != null) ...[
          const SizedBox(height: 12),
          Text(
              S.besparingEigenKosten(
                  S.moneyIso(cur, S.perKwhInput(costNow, cur)),
                  perKwhMoney(cur, ownGap.low),
                  ownGap.fromYear!),
              key: const ValueKey('tarief_kosten_nu'),
              style: Theme.of(context).textTheme.bodySmall),
        ],
        // Fixer 21 (review r52): not next to the own result above: one
        // figure for one question.
        if (countryGap != null) ...[
          if (!(ownGap != null &&
              ownGap.fromYear == null &&
              ownGap.low > 0)) ...[
            const SizedBox(height: 12),
            Text(S.tariefSchatting(S.gapText(countryGap)),
                style: Theme.of(context).textTheme.bodySmall),
            // Open punten A9 (10 December 2026): the balcony set's own
            // amount assumes no feed-in payment; the rare set that gets
            // one fills in the fields above instead. No new choice.
            if (_balconyAmount(countryGap)) ...[
              const SizedBox(height: 4),
              Text(S.balkonVergoedingEigenTarief,
                  key: const ValueKey('balkon_vergoeding_eigen_tarief'),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ] else if (regionNets(s.country, s.placeAdm,
                cc: s.placeCc, town: s.ruleTown) &&
            countryChoice.none == NoMoney.netting) ...[
          // A state where everyone nets (Florida): honest about it.
          const SizedBox(height: 12),
          Text(S.tariefSaldeert,
              key: const ValueKey('tarief_staat_saldeert'),
              style: Theme.of(context).textTheme.bodySmall),
        ] else if (countryChoice.none == NoMoney.exportMore) ...[
          // The rule book: export pays more than power costs here.
          const SizedBox(height: 12),
          Text(S.terugleverenLoontMeer,
              key: const ValueKey('tarief_teruglevering_meer'),
              style: Theme.of(context).textTheme.bodySmall),
        ] else if (monthlyBlocksHere(s.country, s.placeCc,
            adm: s.placeAdm, town: s.ruleTown)) ...[
          const SizedBox(height: 12),
          Text(S.maandBlokken,
              key: const ValueKey('tarief_maandblokken'),
              style: Theme.of(context).textTheme.bodySmall),
        ],
        if (asksNetting) ...[
          const SizedBox(height: 8),
          SunSwitchTile(
            key: const ValueKey('tarief_saldeer'),
            contentPadding: EdgeInsets.zero,
            title: WholeWords(child: Text(S.tariefSaldeerVraag)),
            subtitle: WholeWords(child: Text(S.tariefSaldeerUitleg)),
            // a25fix6 (e2e-3): where everyone nets, "Klopt" is this
            // answer too ([Settings.nettingQuiet]); both change together.
            value: (own?.netMetering ?? false) || s.nettingQuiet,
            onChanged: (v) {
              if (s.everyoneNetsHere) s.nettingSaid = v;
              _saveTariff(netMetering: v);
            },
          ),
          // The year menu goes with the switch as shown: where "Klopt"
          // reads as on ([Settings.nettingQuiet]) the year is asked too,
          // and picking one stores the netting with it.
          if ((own?.netMetering ?? false) || s.nettingQuiet)
            DropdownMenu<int?>(
              key: const ValueKey('tarief_saldeer_tot'),
              width: double.infinity,
              expandedInsets: EdgeInsets.zero,
              label: Text(S.tariefSaldeerTot),
              trailingIcon: menuArrow(context),
              selectedTrailingIcon: menuArrow(context, open: true),
              initialSelection: own?.nettingEndsYear,
              dropdownMenuEntries: [
                DropdownMenuEntry<int?>(value: null, label: S.tariefWeetNiet),
                // A year chosen before that has passed by now stays shown.
                if ((own?.nettingEndsYear ?? year) < year)
                  DropdownMenuEntry<int?>(
                      value: own!.nettingEndsYear,
                      label: '${own.nettingEndsYear}'),
                for (var y = year; y <= year + 15; y++)
                  DropdownMenuEntry<int?>(value: y, label: '$y'),
              ],
              onSelected: (y) =>
                  _saveTariff(netMetering: true, endsYear: y, keepEnds: false),
            ),
        ],
        if (s.ownTariff != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: startEdgeLink(),
              icon: const AppIcon(Icons.close),
              // 14 Dec 2026: says what it clears (all the prices above).
              label: Text(S.prijzenWissen),
              onPressed: () {
                // Fixer 20 (r47): one tap clears several answers, so
                // "Ongedaan maken" after it, as for the contract.
                final beforeTariff = s.ownTariff;
                final beforeChange = s.priceChange;
                final beforeHistory = s.priceHistory;
                final texts = (priceCtrl.text, exportCtrl.text, costCtrl.text);
                priceCtrl.clear();
                exportCtrl.clear();
                costCtrl.clear();
                host.droppedPriceChange = null;
                setState(() {
                  s.ownTariff = null;
                  // E8 (prijs1): a planned price goes with it.
                  s.priceChange = null;
                  s.priceHistory = [];
                });
                save();
                settingsChanged(host, S.tariefTitel, () {
                  s.ownTariff = beforeTariff;
                  s.priceChange = beforeChange;
                  s.priceHistory = beforeHistory;
                  priceCtrl.text = texts.$1;
                  exportCtrl.text = texts.$2;
                  costCtrl.text = texts.$3;
                });
              },
            ),
          ),
        ],
        // r4-d (review 4, #41, NL): last year's export, as on the savings
        // screen; optional.
        if (s.country == Country.nl) ...[
          // Spacing standard (21 Nov 2026): 12 between fields.
          const SizedBox(height: 12),
          ExportedKwhField(
              key: const ValueKey('instellingen_teruggeleverd'),
              settings: s,
              onChanged: () => setState(() {})),
        ],
      ],
    ));
  }
}
