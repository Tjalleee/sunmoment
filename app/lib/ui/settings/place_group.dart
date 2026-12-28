/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../background/notifications.dart';
import '../../core/dk_grid.dart' show GridCompany, GridTariff;
import '../../core/outage_windows.dart' show OutageSlot;
import '../../core/place_clock.dart';
import '../../core/price_advice.dart' show AllInFormula;
import '../../core/tariff.dart' show Contract, HourBlock;
import '../../data/countries.dart';
import '../../data/dk_grid_store.dart';
import '../../data/earn_back.dart' show freezeSunWorth;
import '../../data/places.dart';
import '../../data/savings.dart' show OwnTariff, PriceChange;
import '../../data/price_notices.dart' show reopenHourlyNoPrices;
import '../../data/settings.dart';
import '../../data/yield_log.dart' show YieldLog;
import '../../devices/cloud_http.dart' show deviceProtocolCloud;
import '../../devices/device_config.dart' show DeviceConfig;
import '../../devices/moved_links.dart';
import '../../devices/smart_plug.dart' show SmartPlugs, smartPlugAvailable;
import '../../l10n/strings.dart';
import '../adaptive.dart';
import '../devices_screen.dart' show deviceMakerName;
import '../grid_company_screen.dart';
import '../place_picker.dart';
import '../whole_words.dart';
import 'settings_group.dart';
import '../icon_scale.dart';
import '../announce.dart' show keepBar;
import '../modal_motion.dart';
import '../theme.dart';
import '../bar_action.dart';

/// Update 2 (u2settings, D60): a move to the other half of the world with
/// the panels still facing the equator as set up (south in the north,
/// north in the south): they turn along, as in the setup. Also each roof
/// part (a roof with a balcony set, two sides with their own tilt): before,
/// only a roof without parts turned, and a balcony set then faced the pole
/// (Perth, Scotland to Perth, Australia: 72% less). Parts set to any other
/// direction stay as they are. True when something turned.
@visibleForTesting
bool turnToHemisphere(Settings s, {required bool toSouth}) {
  final wasSouth = s.lat < 0;
  if (wasSouth == toSouth) return false;
  final oldEquator = wasSouth ? 0.0 : 180.0;
  final newEquator = toSouth ? 0.0 : 180.0;
  final parts = s.roofParts;
  if (parts != null && parts.isNotEmpty) {
    if (!parts.any((p) => p.azimuthDeg == oldEquator)) return false;
    s.roofParts = [
      for (final p in parts)
        p.azimuthDeg == oldEquator
            ? p.copyWith(azimuthDeg: newEquator)
            // impl3-3: the side that faced the pole turns along, as the
            // simple setup's opposite side does.
            : p.azimuthDeg == newEquator
                ? p.copyWith(azimuthDeg: oldEquator)
                : p
    ];
    return true;
  }
  if (s.azimuthDeg != oldEquator) return false;
  s.azimuthDeg = newEquator;
  if (s.azimuth2Deg == s.azimuthDeg) s.azimuth2Deg = null;
  return true;
}

/// update 4 (a50 #33): what decides the rules and the worth of a kWh at
/// a place: the state or region, the country, the old scheme. A new town
/// with another key is a move "like a country change" for the answers
/// and the worth of the past years ([applyRuleMove]).
@visibleForTesting
String moveRuleKey(Settings s) =>
    '${s.rulePlaces.join(',')}|${s.region?.name}|${s.legacyScheme}';

/// update 4 (a50 #33): after a move ([s] already at the new place) to
/// another state or region in the same country: the past years keep
/// [frozen], the worth they had before the move ([freezeSunWorth]), and
/// the answers about the old place's contract go
/// ([Settings.forgetCountryAnswers]), as on a change of country. Nothing
/// happens when [keyBefore] ([moveRuleKey]) still holds.
@visibleForTesting
void applyRuleMove(Settings s, String keyBefore,
    Map<int, ({double? perKwh, String? currency})> frozen) {
  if (moveRuleKey(s) == keyBefore) return;
  s.frozenWorth = frozen;
  s.forgetCountryAnswers();
}

/// Batch UI (P029-1): "Nee, zelfde panelen": the panels move along, but
/// the shade (a tree or a building at the old address) and what the app
/// learned from the old place's days ("Klopte gisteren?") stay behind.
/// The panels, their power, the battery and the inverter size stay; the
/// feed-in limit and the fuse or agreed power go with the old address.
@visibleForTesting
void samePanelsNewPlace(Settings s) {
  s.calibration = 1.0;
  s.clearShade();
  // E14: a feed-in limit belongs to the old address's connection. The
  // suggested one for a new German system belongs to the panels, which
  // move along: it stays with the answer it came from.
  if (s.deCapLimitW == null || s.exportLimitW != s.deCapLimitW) {
    s.exportLimitW = null;
  }
  // A-14 (cluster gamma): so does the fuse or agreed power, and the
  // schedule of hours without power.
  s.powerLimitKw = null;
  s.outages = const [];
  _forgetYieldFactor(s);
}

/// Fixer 11 (review r33): what the entered day yields taught
/// ([Settings.yieldFactor]) goes with the old roof or place too. It was
/// only dropped when [Settings.baselineFingerprint] changed, which a move
/// within the same 0.1 degree (or the same town) does not do.
void _forgetYieldFactor(Settings s) {
  s.yieldFactor = null;
  s.yieldFactorDays = 0;
  s.yieldFactorFor = null;
}

/// Fixer 11 (review r33): the yield log's yardstick as it was, for
/// "Ongedaan maken" ([forgetLearnedYield]).
typedef LearnedYieldBefore = ({
  double? k,
  String? forFp,
  Map<String, double> expected,
  Map<String, double> shown,
  Map<String, double> measured,
  String? measuredSince,
  String? measuredFor,
  Map<String, Map<String, List<double>>> counters
});

/// Fixer 11 (review r33): the log's yardstick and expectations go, so
/// the old days teach nothing more ([updateYieldFactor] waits for the
/// morning run to set a new yardstick). The entered yields stay. What the
/// app said it expected goes too: next to a yield it speaks of "your
/// panels", and today's figure was made for the old roof.
/// Days a linked device measured were not typed: they go with the place.
/// Returns what was there.
@visibleForTesting
LearnedYieldBefore forgetLearnedYield(YieldLog log) {
  final before = (
    k: log.baselineK,
    forFp: log.baselineFor,
    expected: {...log.expected},
    shown: {...log.shown},
    measured: {...log.measured},
    measuredSince: log.measuredSince,
    measuredFor: log.measuredFor,
    counters: {...log.counters}
  );
  log
    ..baselineK = null
    ..baselineFor = null
    ..expected.clear()
    ..shown.clear()
    ..forgetMeasured();
  return before;
}

/// Puts [before] back, only while no new yardstick was set since.
@visibleForTesting
void restoreLearnedYield(YieldLog log, LearnedYieldBefore before) {
  if (log.baselineK != null || log.baselineFor != null) return;
  log
    ..baselineK = before.k
    ..baselineFor = before.forFp
    ..expected.addAll(before.expected)
    ..shown.addAll(before.shown);
  if (log.measured.isEmpty && log.counters.isEmpty) {
    log
      ..measured.addAll(before.measured)
      ..measuredSince = before.measuredSince
      ..measuredFor = before.measuredFor
      ..counters.addAll(before.counters);
  }
}

/// "Ja, ander dak": the roof starts over. The correction back to 1, the
/// yearly yield and the shade empty, and (update 4, a50 #33) the old
/// installation's inverter limit too: it capped the new roof.
@visibleForTesting
void startRoofOver(Settings s) {
  s.calibration = 1.0;
  s.yearlyKwh = null;
  s.clearShade();
  s.inverterKw = null;
  s.exportLimitW = null;
  // "Since 25 February 2025?" was about the old roof's system.
  s.deNewSystem = null;
  s.deFrom2027 = false;
  // So was the old scheme, the kWh fed in last year and who installed it.
  s
    ..legacyNetting = false
    ..exportedKwhLastYear = null
    ..yourSystem = null;
  // impl3-3: the fuse or agreed power belongs to the old address too,
  // and so does the schedule of hours without power.
  s.powerLimitKw = null;
  s.outages = const [];
  _forgetYieldFactor(s);
}

/// The town a change of country in this Settings screen filled in: the
/// next pick of a town completes that change, and its "Ongedaan maken"
/// takes back both.
final _countryTown = Expando<(String, double, double, _CountryUndo)>();

class PlaceGroup extends SettingsGroup {
  const PlaceGroup(super.host);

  /// Country and town together: one list with every country.
  @override
  Widget build() => SettingsGroupCard(
      key: const ValueKey('groep1'),
      icon: Icons.place_outlined,
      title: S.grpPlaats,
      summary: s.placeName,
      children: [
        const SizedBox(height: 4),
        CountryPicker(
          code: s.country == Country.world
              ? s.placeCc
              : codeOf(s.country),
          onChanged: _countryPicked,
        ),
        const SizedBox(height: 12),
        // Review 6, §2.5 (R4-A): the same picker as the introduction;
        // §12.9 (R3-E): the field's name is in the field.
        PlacePicker(
          key: ValueKey(s.country),
          country: s.country,
          countryCode: s.country == Country.world ? s.placeCc : null,
          selected: s.country == Country.world
              ? Place(s.placeName, s.lat, s.lon, null, s.placeCc, s.placeTz)
              : s.country.places
                      .where((p) => p.name == s.placeName)
                      .firstOrNull ??
                  Place(s.placeName, s.lat, s.lon, s.placeRegion, null, null,
                      null, null, s.placeArea),
          onSelected: _placePicked,
          onElsewhere: (code, p) => unawaited(_countryPicked(code, p)),
        ),
        // Batch UI (P029-0): most moves stay in the same town; picking it
        // again changed nothing, so the old roof's shade and correction
        // stayed. With panels: the same question as for another town.
        if (s.hasPanels)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: startEdgeLink(),
              key: const ValueKey('verhuisd'),
              onPressed: () => _moved(null),
              child: Text(S.verhuisdZelfdePlaats),
            ),
          ),
        // Lux-8: without panels the scheme does nothing ([legacyNettingOn]).
        if (s.asksLegacyNetting && s.hasPanels && s.offGrid == null) ...[
          const SizedBox(height: 8),
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWords(child: Text(S.oudeRegelingVraag(S.regelingNaam(s.legacyScheme!)))),
            // Review (round 3): where the old scheme hides no amount a
            // yes only pauses the money advice ([Settings.legacyNettingOn]
            // stays false): say so under the switch.
            subtitle: WholeWords(child: Text(s.legacyNetting && !s.legacyHidesAmount
                ? '${S.oudeRegelingUitleg}${S.zinTussen}${S.oudeRegelingAlleenGeld}'
                : S.oudeRegelingUitleg)),
            value: s.legacyNetting,
            onChanged: (v) {
              setState(() => s.legacyNetting = v);
              save();
            },
          ),
        ],
      ],
    );

  /// Another country, with its largest town for now, or with [town] (a
  /// town abroad typed in the search field).
  Future<void> _countryPicked(String code, [Place? town]) async {
    // The country's largest town below comes from the town list.
    if (countryForCode(code) == Country.world) await loadWorldPlaces();
    if (!mounted) return;
    // Review 6, §12.1 (R3-E): another country changes the plan
    // (and may take the prices): asked first.
    final now =
        s.country == Country.world ? s.placeCc : codeOf(s.country);
    if (code == now) return;
    // update 4 (a50 #33): with panels the same question as for a
    // new town, "Ook een ander dak?" (it was only "Je plan
    // verandert", and the old roof's shade and correction moved
    // along abroad).
    final to = town ?? (countryForCode(code) == Country.world
        ? searchWorldPlaces('', cc: code, limit: 1).firstOrNull
        : countryForCode(code).defaultPlace);
    bool? otherRoof;
    if (s.hasPanels && to != null) {
      otherRoof = await _askOtherRoof(to.name,
          extra: _pricesFilledIn ? S.verhuisPrijzenWeg : null);
      if (otherRoof == null) {
        if (mounted) setState(() {});
        return;
      }
    // ignore: use_build_context_synchronously
    } else if (!await confirmPlanChange(context,
        // Fixer 11 (review r32): what goes, said before.
        what: _pricesFilledIn ? S.verhuisPrijzenWeg : null)) {
      // The list shows the country that stays.
      if (mounted) setState(() {});
      return;
    }
    if (!mounted) return;
    final links = await _askLinksGo();
    if (!mounted) return;
    // Review 6, §1.9 (R6-D2): one wrong tap in the list wiped the
    // prices for good. What the change takes away is kept for
    // "Ongedaan maken".
    final undo = _CountryUndo.of(this);
    var wiped = false;
    var turned = false;
    setState(() {
      final before =
          s.country == Country.world ? s.placeCc : codeOf(s.country);
      final c = countryForCode(code);
      // Update 2 (u2settings, D89): the own sun's kWh so far keep
      // the old country's worth and currency.
      if (code != before) {
        s.frozenWorth = freezeSunWorth(s, placeNow());
      }
      s.country = c;
      if (town != null) {
        turned = _setPlace(town);
      } else if (c == Country.world) {
        // The country's largest town for now; the field below
        // shows its other towns.
        final towns = searchWorldPlaces('', cc: code, limit: 1);
        if (towns.isNotEmpty) turned = _setPlace(towns.first);
      } else {
        turned = _setPlace(c.defaultPlace);
      }
      // SCEN #7: the answers about the old country's contract.
      if (code != before) {
        s
          ..forgetCountryAnswers()
          ..forgetCountryContract();
      }
      // Fixer 12: own cheap hours and own prices of the old
      // country's contract go too, so the contract is asked
      // again (as the tariff below; "Ongedaan maken" keeps it).
      final ct = s.contract;
      if (code != before &&
          ct != null &&
          (ct.blocks.isNotEmpty ||
              ct.weekendCheap ||
              ct.weekendBlocks.isNotEmpty ||
              ct.seasonBlocks.isNotEmpty ||
              ct.prices.isNotEmpty ||
              ct.price != null)) {
        wiped = true;
        s.contract = null;
      }
      if (code != before) host.droppedPriceChange = null;
      // The tariff belongs to the old country (as in the setup),
      // also where the currency is the same.
      if (s.ownTariff != null && code != before) {
        wiped = true;
        s.ownTariff = null;
        priceCtrl.clear();
        exportCtrl.clear();
        costCtrl.clear();
      }
      if (otherRoof == true) {
        startRoofOver(s);
        yearlyCtrl.clear();
      } else if (otherRoof == false) {
        samePanelsNewPlace(s);
      } else if (code != before) {
        // Without panels: the old address's fuse or agreed power
        // goes too ("Ongedaan maken" keeps it).
        s.powerLimitKw = null;
        s.outages = const [];
      }
      links?.remove(s);
      undo.links = links;
    });
    unawaited(save());
    unawaited(reopenHourlyNoPrices());
    if (town == null) {
      _countryTown[host] = (s.placeName, s.lat, s.lon, undo);
    }
    if (otherRoof != null) unawaited(_forgetLearned(undo));
    // Fixer 11 (review r29): "Plaats" stays open after a change of
    // country: the town is the country's default one, and the
    // user picks their own next (that pick opens the panels).
    // No line about panels a home without them does not have.
    final turnedLine = _barExtra(turned, links);
    if (wiped) {
      _offerUndo(undo, extra: turnedLine);
    } else {
      settingsChanged(host, s.placeName, () => undo.restore(this),
          extra: turnedLine);
    }
    await _askGridCompanyAgain(undo);
  }

  /// Another town. Review 6 (R3-E): §12.5 moving house did not exist:
  /// with panels one question, "Ook een ander dak?". "Ja, ander dak"
  /// starts the roof over (the correction back to 1, the yearly yield and
  /// the shade empty, the panels' group open); "Nee, zelfde panelen"
  /// keeps the panels (batch UI, P029-1: the shade and the correction
  /// stay behind, [samePanelsNewPlace]). The saving stays either way. §12.1: without panels the
  /// question "Je plan verandert. Doorgaan?", and after either one
  /// "Ongedaan maken".
  Future<void> _placePicked(Place p) async {
    if (p.lat == s.lat && p.lon == s.lon && p.name == s.placeName) return;
    await _moved(p);
  }

  /// A move to [p], or (null) within the same place (batch UI, P029-0).
  Future<void> _moved(Place? p) async {
    bool? otherRoof;
    // The own town right after another country: the change of country
    // asked the question and applied the answer; not asked twice, and
    // what was filled in since stays.
    final change = _countryTown[host];
    final asked = p != null &&
        change != null &&
        (change.$1, change.$2, change.$3) == (s.placeName, s.lat, s.lon);
    final undo = asked ? change.$4 : _CountryUndo.of(this);
    if (asked) {
      otherRoof = null;
    } else if (s.hasPanels) {
      otherRoof = await _askOtherRoof(p?.name ?? s.placeName);
      // Closed without an answer: the place stays as it was.
      if (otherRoof == null) {
        if (mounted) setState(() {});
        return;
      }
    } else if (p == null) {
      return;
    } else if (!await confirmPlanChange(context, what: p.name)) {
      if (mounted) setState(() {});
      return;
    }
    if (!mounted) return;
    final links = asked ? null : await _askLinksGo();
    if (!mounted) return;
    // update 4 (a50 #33): another state or region in the same country
    // (Wallonia to Flanders, Florida to California): the worth of the
    // past years stays, and the old place's answers go, as on a change of
    // country ([applyRuleMove]).
    final ruleKey = moveRuleKey(s);
    final frozen = freezeSunWorth(s, placeNow());
    var turned = false;
    setState(() {
      if (p != null) {
        turned = _setPlace(p);
        applyRuleMove(s, ruleKey, frozen);
      }
      if (otherRoof == true) {
        startRoofOver(s);
        yearlyCtrl.clear();
      } else if (otherRoof == false) {
        samePanelsNewPlace(s);
      } else if (p != null && !asked) {
        // A move without panels: the fuse or agreed power belongs to the
        // old address, as with panels ("Ongedaan maken" keeps it).
        s.powerLimitKw = null;
        s.outages = const [];
      }
      if (links != null) {
        links.remove(s);
        undo.links = links;
      }
    });
    unawaited(save());
    if (otherRoof != null) unawaited(_forgetLearned(undo));
    if (otherRoof != null || asked && s.hasPanels) {
      // Batch UI (P029-1): "Nee" too: check the side and tilt.
      // ignore: use_build_context_synchronously
      SettingsAccordion.maybeOf(context)?.value = const ValueKey('groep2');
    }
    settingsChanged(host, p?.name ?? s.placeName, () => undo.restore(this),
        extra: _barExtra(turned, links));
    await _askGridCompanyAgain(undo);
  }

  /// What the undo bar says besides: the panels turned, and a cloud key
  /// that was wiped here still works in the user's account.
  String? _barExtra(bool turned, MovedLinks? gone) {
    final said = [
      if (turned && s.hasPanels) S.panelenNaar(s.lat < 0),
      for (final m in {
        for (final d in gone?.devices ?? const <DeviceConfig>[])
          if (deviceProtocolCloud(d.protocol)) deviceMakerName(d)
      })
        S.koppelCloudSleutelIntrekken(m),
    ];
    return said.isEmpty ? null : said.join(S.zinTussen);
  }

  /// Linked devices (a meter, an inverter, a battery, a charger, machines):
  /// do they come along? The links to remove, or null to keep them all:
  /// nothing linked (then nothing is asked), "keep", or closed without an
  /// answer.
  Future<MovedLinks?> _askLinksGo() async {
    if (smartPlugAvailable) await SmartPlugs.load();
    if (!mounted) return null;
    final links = MovedLinks.of(s);
    if (links == null) return null;
    final names = {
      for (final d in links.devices) d.label,
      if (!links.homeConnect.isEmpty) S.onlineHomeConnect,
      if (links.plugs.isNotEmpty) S.stekkerTitel,
    };
    final remove = await showDialog<bool>(
      // ignore: use_build_context_synchronously
      context: context,
      // ignore: use_build_context_synchronously
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog.adaptive(
        scrollable: true,
        title: WholeWords(child: Text(S.verhuisKoppelVraag)),
        content: Text(
            S.verhuisKoppelUitleg(S.joinNames(names), S.koppelTitel),
            key: const ValueKey('verhuis_koppel_uitleg')),
        actions: [
          dialogAction(c,
              key: const ValueKey('verhuis_koppel_weg'),
              label: S.verhuisKoppelWeg,
              onPressed: () => Navigator.pop(c, true)),
          dialogAction(c,
              key: const ValueKey('verhuis_koppel_houd'),
              label: S.verhuisKoppelHoud,
              primary: true,
              onPressed: () => Navigator.pop(c, false)),
        ],
      ),
    );
    return remove == true ? links : null;
  }

  /// Something a change of country takes away was entered: the prices, or
  /// answers about the contract. Else the question does not claim it.
  bool get _pricesFilledIn =>
      s.ownTariff != null ||
      s.contract != null ||
      s.countryAnswers.isNotEmpty ||
      s.nettingSaid != null ||
      s.priceChange != null ||
      s.contractEnd != null ||
      s.allInFormula != null ||
      s.gridCheapBlocks.isNotEmpty ||
      s.gridFeeId != null;

  /// The limits of the old address that both answers clear
  /// ([startRoofOver], [samePanelsNewPlace]), by the names of their
  /// fields; null when none is filled in. Then what only "Ja, ander dak"
  /// clears besides what its explanation names.
  String? _limitsGone() {
    final names = [
      if (s.powerLimitKw != null) S.eigenGrens,
      if (s.outages.isNotEmpty) S.stroomuitvalTitel,
      if (s.exportLimitW != null && s.exportLimitW != s.deCapLimitW)
        S.terugleverGrens,
    ];
    final roofOnly = [
      if (s.yourSystem != null) S.systeemTitel,
      if (s.exportedKwhLastYear != null) S.voorproefVeld,
      if (s.legacyNetting && s.legacyScheme != null)
        S.regelingNaam(s.legacyScheme!),
    ];
    if (names.isEmpty && roofOnly.isEmpty) return null;
    return [
      '',
      if (names.isNotEmpty) S.verhuisOokGewist(S.joinNames(names)),
      if (roofOnly.isNotEmpty)
        S.verhuisDakOokGewist(s.plugInSolar ? S.anderBalkonJa : S.anderDakJa,
            S.joinNames(roofOnly)),
    ].join('\n\n');
  }

  /// "Ook een ander dak?" with [name], the new place. True: "Ja, ander
  /// dak"; false: "Nee, zelfde panelen"; null: closed without an answer.
  /// Fixer 11 (reviews r31, r32): also what "Nee" clears, and [extra]
  /// (a change of country: the prices and contract answers go too).
  Future<bool?> _askOtherRoof(String name, {String? extra}) =>
      showDialog<bool>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (c) => AlertDialog.adaptive(
          scrollable: true,
          // P029-3: what each answer keeps and clears ([startRoofOver]);
          // a balcony kit is asked about its balcony.
          title: WholeWords(child: Text(s.plugInSolar ? S.anderBalkonVraag : S.anderDakVraag)),
          // Fixer 10 (r29): and what "Nee" clears ([samePanelsNewPlace]).
          content: Text(
              '${S.anderDakUitleg(name, balkon: s.plugInSolar)}\n\n'
              '${S.zelfdePanelenUitleg(batterij: s.battery != BatteryKind.none || s.offGrid != null)}'
              '${_limitsGone() ?? ''}'
              '${extra == null ? '' : '\n\n$extra'}',
              key: const ValueKey('ander_dak_uitleg')),
          actions: [
            dialogAction(c,
                key: const ValueKey('zelfde_panelen'),
                label: S.zelfdePanelen,
                onPressed: () => Navigator.pop(c, false)),
            dialogAction(c,
                key: const ValueKey('ander_dak'),
                label: s.plugInSolar ? S.anderBalkonJa : S.anderDakJa,
                primary: true,
                onPressed: () => Navigator.pop(c, true)),
          ],
        ),
      );

  /// Logic cycle 2, round 2 (decision E2): moved within Denmark with a
  /// grid company picked. The move forgot it ([Settings.setPlace]: the
  /// company is where the meter is, and the list knows no places), so the
  /// list is shown once more. Left without a pick: "Weet ik niet". An
  /// "Ongedaan maken" in the meantime brings the old company back; then
  /// the pick is not used.
  Future<void> _askGridCompanyAgain(_CountryUndo undo) async {
    if (undo.dkGridId == null ||
        s.dkGridId != null ||
        !DkGridStore.offered(s)) {
      return;
    }
    final picked = await Navigator.of(context).push<GridCompany>(
        MaterialPageRoute(
            builder: (_) => const GridCompanyScreen(moved: true)));
    if (!mounted ||
        picked == null ||
        picked.id.isEmpty ||
        s.dkGridId != null ||
        !DkGridStore.offered(s)) {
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

  /// "Land gewijzigd. Je prijzen zijn gewist." with "Ongedaan maken".
  /// Fixer 11 (review r33): the yield log's old days teach nothing more
  /// ([forgetLearnedYield]); kept in [undo] for "Ongedaan maken".
  Future<void> _forgetLearned(_CountryUndo undo) async {
    try {
      await YieldLog.change((log) => undo.logBefore = forgetLearnedYield(log));
    } catch (_) {
      // Not stored: the learned factor is gone from the settings already.
    }
  }

  void _offerUndo(_CountryUndo undo, {String? extra}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      // Animation pass: swapped in place, one entry, not out-then-in.
      ..removeCurrentSnackBar();
    // Update 2 (u2settings, D38): ten seconds, and gone with Settings.
    showSettingsUndo(
        messenger,
        SnackBar(
          key: const ValueKey('land_gewijzigd'),
          duration: const Duration(seconds: 10),
          persist: keepBar(context),
          content: Text(extra == null
              ? S.landGewijzigdPrijzen
              : '${S.landGewijzigdPrijzen} $extra'),
          action: BarAction(
              label: S.ongedaanMaken,
              onPressed: () {
                if (!mounted) return;
                setState(() => undo.restore(this));
                save();
              }),
        ));
  }

  /// Moves to [p]; true when the panels turned to the other half of the
  /// world. Batch UI (P029-2): that sentence goes into the one undo bar
  /// (a bar of its own was cleared at once by it).
  bool _setPlace(Place p) {
    // A Sunday 'beste wasdag' message about the old place must go.
    if (p.lat != s.lat || p.lon != s.lon) {
      unawaited(Notifications.dismissWeekly());
    }
    // To the other half of the world with the panels still as set up
    // (south in the north, north in the south): they turn along, as in
    // the setup.
    // Update 2 (u2settings, D60): roof parts (a roof with a balcony set,
    // two sides with their own tilt) turn along too ([turnToHemisphere]).
    final turned = turnToHemisphere(s, toSouth: p.lat < 0);
    s.setPlace(p);
    usePlaceZone(s.tzName);
    return turned;
  }
}

/// Review 6, §1.9 (R6-D2): what a change of country takes away (the
/// country, the town, the prices and what follows from them), to put back
/// with "Ongedaan maken".
class _CountryUndo {
  final Country country;
  final Place place;
  final String? placeAdm;
  final bool legacyNetting;
  final OwnTariff? ownTariff;
  final double azimuthDeg;
  final double? azimuth2Deg;
  // Update 2 (u2settings, D60): the parts turn along with a move.
  final List<RoofPart>? roofParts;
  // Update 2 (u2settings, D89): the worth frozen at the change.
  final Map<int, ({double? perKwh, String? currency})> frozenWorth;
  final String price, export, cost;
  // The roof ("Ja, ander dak", §12.5).
  final double calibration;
  final double? yearlyKwh;
  final int? shadeUntilMin, shadeFromMin;
  // schaduw: the days the shade times were filled in.
  final String? shadeUntilOn, shadeFromOn;
  // update 4 (a50 #33): "Ja, ander dak" empties the inverter limit too.
  final double? inverterKw;
  // E14: the feed-in limit, emptied with the roof.
  final int? exportLimitW;
  final bool? deNewSystem;
  final bool deFrom2027;
  // A-14 (cluster gamma): the own power limit, emptied with a move.
  final double? powerLimitKw;
  final List<OutageSlot> outages;
  final String yearly;
  // SCEN #7: the old country's answers.
  final Map<String, ({String answer, String day})> countryAnswers;
  final bool? nettingSaid;
  final Contract? contract;
  // Logica-ronde 4: a move can switch the hourly prices off (setPlace).
  final bool dynamicContract;
  // Logic cycle 2, round 2 (E2): a move forgets the grid company.
  final String? dkGridId, dkGridName, dkGridZone;
  final GridTariff? dkGridTariff;
  // Fixer 11 (reviews r28, r33): the panels and place the yearly yield
  // was entered for, what the entered yields taught, and the yield log's
  // yardstick (set once it was cleared).
  final double? yearlyKwhKwp;
  final List<double>? yearlyKwhAt;
  final double? yieldFactor;
  final String? yieldFactorFor;
  final int yieldFactorDays;
  LearnedYieldBefore? logBefore;
  /// The device links the user let go with the move.
  MovedLinks? links;
  // What [Settings.forgetCountryContract] takes.
  final PriceChange? priceChange;
  final List<PriceChange> priceHistory;
  final DateTime? contractEnd;
  final bool exportHourly;
  final AllInFormula? allInFormula;
  final List<HourBlock> gridCheapBlocks;
  final String? gridFeeId;
  // What else belongs to the old installation ([startRoofOver]).
  final YourSystem? yourSystem;
  final int? exportedKwhLastYear;
  _CountryUndo._(
      this.country,
      this.place,
      this.placeAdm,
      this.legacyNetting,
      this.ownTariff,
      this.azimuthDeg,
      this.azimuth2Deg,
      this.roofParts,
      this.frozenWorth,
      this.price,
      this.export,
      this.cost,
      this.calibration,
      this.yearlyKwh,
      this.shadeUntilMin,
      this.shadeFromMin,
      this.shadeUntilOn,
      this.shadeFromOn,
      this.inverterKw,
      this.exportLimitW,
      this.deNewSystem,
      this.deFrom2027,
      this.yearly,
      this.countryAnswers,
      this.nettingSaid,
      this.contract,
      this.dynamicContract,
      this.dkGridId,
      this.dkGridName,
      this.dkGridZone,
      this.dkGridTariff,
      {this.priceChange,
      this.priceHistory = const [],
      this.contractEnd,
      this.exportHourly = false,
      this.allInFormula,
      this.gridCheapBlocks = const [],
      this.gridFeeId,
      this.yourSystem,
      this.exportedKwhLastYear,
      this.powerLimitKw,
      this.outages = const [],
      this.yearlyKwhKwp,
      this.yearlyKwhAt,
      this.yieldFactor,
      this.yieldFactorFor,
      this.yieldFactorDays = 0});

  factory _CountryUndo.of(PlaceGroup g) {
    final s = g.s;
    return _CountryUndo._(
        s.country,
        Place(s.placeName, s.lat, s.lon, s.placeRegion, s.placeCc,
            s.placeTz, null, null, s.placeArea),
        s.placeAdm,
        s.legacyNetting,
        s.ownTariff,
        s.azimuthDeg,
        s.azimuth2Deg,
        s.roofParts,
        s.frozenWorth,
        g.priceCtrl.text,
        g.exportCtrl.text,
        g.costCtrl.text,
        s.calibration,
        s.yearlyKwh,
        s.shadeUntilMin,
        s.shadeFromMin,
        s.shadeUntilOn,
        s.shadeFromOn,
        s.inverterKw,
        s.exportLimitW,
        s.deNewSystem,
        s.deFrom2027,
        g.yearlyCtrl.text,
        s.countryAnswers,
        s.nettingSaid,
        s.contract,
        s.dynamicContract,
        s.dkGridId,
        s.dkGridName,
        s.dkGridZone,
        s.dkGridTariff,
        priceChange: s.priceChange,
        priceHistory: s.priceHistory,
        contractEnd: s.contractEnd,
        exportHourly: s.exportHourly,
        allInFormula: s.allInFormula,
        gridCheapBlocks: s.gridCheapBlocks,
        gridFeeId: s.gridFeeId,
        yourSystem: s.yourSystem,
        exportedKwhLastYear: s.exportedKwhLastYear,
        powerLimitKw: s.powerLimitKw,
        outages: s.outages,
        yearlyKwhKwp: s.yearlyKwhKwp,
        yearlyKwhAt: s.yearlyKwhAt,
        yieldFactor: s.yieldFactor,
        yieldFactorFor: s.yieldFactorFor,
        yieldFactorDays: s.yieldFactorDays);
  }

  void restore(PlaceGroup g) {
    final s = g.s;
    if (place.lat != s.lat || place.lon != s.lon) {
      unawaited(Notifications.dismissWeekly());
    }
    s.country = country;
    s.setPlace(place);
    s.placeAdm = placeAdm;
    s.legacyNetting = legacyNetting;
    s.ownTariff = ownTariff;
    s.azimuthDeg = azimuthDeg;
    s.azimuth2Deg = azimuth2Deg;
    s.roofParts = roofParts;
    s.frozenWorth = frozenWorth;
    g.priceCtrl.text = price;
    g.exportCtrl.text = export;
    g.costCtrl.text = cost;
    s.calibration = calibration;
    s.restoreYearlyKwh(yearlyKwh, yearlyKwhKwp, yearlyKwhAt);
    s.yieldFactor = yieldFactor;
    s.yieldFactorFor = yieldFactorFor;
    s.yieldFactorDays = yieldFactorDays;
    final before = logBefore;
    if (before != null) {
      unawaited(YieldLog.change((log) => restoreLearnedYield(log, before))
          .then((_) {}, onError: (Object _) {}));
    }
    s.shadeUntilMin = shadeUntilMin;
    s.shadeFromMin = shadeFromMin;
    s.shadeUntilOn = shadeUntilOn;
    s.shadeFromOn = shadeFromOn;
    s.inverterKw = inverterKw;
    s.exportLimitW = exportLimitW;
    s
      ..powerLimitKw = powerLimitKw
      ..outages = outages
      ..priceChange = priceChange
      ..priceHistory = priceHistory
      ..contractEnd = contractEnd
      ..exportHourly = exportHourly
      ..allInFormula = allInFormula
      ..gridCheapBlocks = gridCheapBlocks
      ..gridFeeId = gridFeeId
      ..yourSystem = yourSystem
      ..exportedKwhLastYear = exportedKwhLastYear
      ..deNewSystem = deNewSystem
      ..deFrom2027 = deFrom2027;
    g.yearlyCtrl.text = yearly;
    s.countryAnswers = countryAnswers;
    s.nettingSaid = nettingSaid;
    s.contract = contract;
    s.dynamicContract = dynamicContract;
    s.dkGridId = dkGridId;
    s.dkGridName = dkGridName;
    s.dkGridZone = dkGridZone;
    s.dkGridTariff = dkGridTariff;
    usePlaceZone(s.tzName);
    links?.restore(s);
    links = null;
  }
}
