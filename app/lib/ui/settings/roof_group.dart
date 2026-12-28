/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Built by the screen's state through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import 'car_boiler_group.dart' show boilerAsked;
import '../../config.dart'
    show
        batteryGridAdviceEnabled,
        ownBatteryRoundTripEnabled,
        exportLimitBatteryEnabled,
        exportLimitPlanEnabled,
        plugBatteryEstimateEnabled,
        seasonalShadeEnabled,
        systemCardEnabled,
        yesterdayInSettingsEnabled;
import '../../core/off_grid.dart' show OffGrid;
import '../../core/place_clock.dart'
    show clockAt, placeFields, placeNow, unitText, utcNow;
import '../../core/tariff.dart';
import '../../data/countries.dart' show Country;
import '../../data/day_prices.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../calm_column.dart';
import '../setup_fields.dart';
import '../faq_screen.dart' show PanelsUnknownLink;
import '../onboarding.dart' show kMaxStartKwp, kMinStartKwp, panelsForKwp;
import '../plug_in_rules_link.dart';
import '../detail_number_field.dart';
import '../night_meter_dialog.dart';
import '../../core/day_plan.dart' show houseLoadKw;
import '../../core/battery.dart' show kBatteryRoundTrip;
import '../today/off_grid_card.dart' show askBatteryLevel;
import '../today/battery_line.dart' show homeBatteryStartPct;
import '../../devices/live_service.dart' show LiveService;
import '../whole_words.dart';
import '../why_text.dart' show batteryExplanation, ownRoundTripPct;
import '../contract_fields.dart';
import '../move_and_shade.dart';
import '../announce.dart' show announce, keepBar;
import 'settings_group.dart';
import 'epsilon_fields.dart' show YourSystemSection;
import '../today/extras.dart' show YesterdayCard;
import '../icon_scale.dart';
import '../app_icon.dart';
import '../choice_mark.dart';
import '../modal_motion.dart' show FoldInView;

class RoofGroup extends SettingsGroup {
  const RoofGroup(super.host);

  /// Review-N161 (15 December 2026): the own inverter number is far from
  /// the panels' total ([Settings.inverterCheck]): a question, not an
  /// error; the number is used as typed. Read out when it appears.
  Widget _inverterNote(InverterCheck check) {
    final kwp = '${S.decimal(s.inverterPanelsKwp, digits: 1)}\u00A0kWp';
    return Semantics(
      key: const ValueKey('omvormer_check'),
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
              child: AppIcon(Icons.help_outline,
                  size: scaledIconSize(context, 20))),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              check == InverterCheck.muchMore
                  ? S.omvormerVeelMeer(kwp)
                  : S.omvormerVeelMinder(kwp),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build() {
    if (!s.hasPanels) {
      // Not "Je panelen" for a home without them (review 4, #22).
      return SettingsGroupCard(
        key: const ValueKey('groep2'),
        icon: Icons.solar_power_outlined,
        title: S.zonnepanelenGeen,
        children: [
          _panelsQuestion(),
          // 7.12.2: a home battery without panels (it charges from the
          // grid in the cheap hours) is asked here too; the plan reckons
          // it without sun (core/day_inputs.dart).
          if (s.offGrid == null) ...[
            settingsGap,
            _batteryChips(),
            if (s.battery.hasHome) ...[
              const SizedBox(height: 8),
              Text(S.accuZonderPanelen),
              settingsGap,
              _homeBatteryFields(),
            ],
          ],
        ],
      );
    }
    // Two sides from the setup show as two parts too.
    final showParts = s.hasRoofParts || s.hasTwoSides;
    final parts = s.currentRoofParts();
    final severalDirections = parts.where((p) => !p.plugIn).length > 1;
    return SettingsGroupCard(
      key: const ValueKey('groep2'),
      icon: Icons.solar_power_outlined,
      title: S.grpDak,
      summary: _roofSummary(),
      children: [
        _panelsQuestion(),
        const Divider(height: 32),
        // Spacing standard (21 Nov 2026): 24 on both sides of the line
        // (the answers above end on their own 8).
        const SizedBox(height: 8),
        // How many panels first; the rest has a value already and sits
        // under "Meer details", as in the setup (usability review of 6
        // November 2026, point 3).
        if (showParts)
          // Review 6, §15.2 (R3-E): without "± 6,0 kWp" (jargon in
          // the first visible line; Wp per panel is under "Meer details").
          QuestionText(S.panelenAantal(s.totalPanels))
        else ...[
          QuestionText(S.aantalPanelen),
          const SizedBox(height: 8),
          // Review 6, §12.2 (R3-E): in Settings only − and + (holding
          // one keeps stepping): the slider went from 12 to 19 panels
          // under a thumb that was scrolling. After a change the new
          // number with "Ongedaan maken", back to the number of before
          // the first step.
          PanelCountField(
            slider: false,
            panels: s.panels,
            onChanged: (n) {
              // Fixer 12: only while this run's bar still shows.
              final before = (stepsUndoShowing('panels')
                      ? host.panelsBeforeSteps
                      : null) ??
                  s.panels;
              host.panelsBeforeSteps = before;
              setState(() => s.panels = n);
              save();
              settingsChanged(host, S.panelenAantal(n), () {
                s.panels = before;
                host.panelsBeforeSteps = null;
              }, steps: 'panels');
            },
          ),
        ],
        // R6-B (review 6, §6.1, UX-30): "Heb je een thuisbatterij?" right
        // under the number of panels, not at the bottom of "Meer
        // details": the group is called "Panelen en batterij". Off-grid,
        // the battery is asked under "Off-grid en batterij" (the plan
        // ignores this answer there).
        if (s.offGrid == null) ...[
          settingsGap,
          _batteryChips(),
          // r4-p (review 4, #55): its size, for the estimate "uit je
          // batterij" on Today.
          if (s.battery.hasHome) ...[
            settingsGap,
            _homeBatteryFields(),
          ],
          // c5pkg5 (concurrentie p7): the plug-in battery's size, for
          // "Je stekkerbatterij is rond 12:30 vol" on Today.
          if (plugBatteryEstimateEnabled &&
              s.battery == BatteryKind.plug) ...[
            settingsGap,
            _PlugBatteryFields(
              settings: s,
              onChanged: () {
                setState(() {});
                save();
              },
            ),
          ],
        ],
        // Fixer 13 (r34): after a battery block (which ends on its own
        // "Meer details" or button) the roof's "Meer details" stands
        // apart, as between questions; else 8 as before.
        if (s.offGrid == null &&
            (s.battery.hasHome ||
                (plugBatteryEstimateEnabled && s.battery == BatteryKind.plug)))
          settingsGap
        else
          const SizedBox(height: 8),
        Theme(
          // No lines above and below the open part.
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
            key: const ValueKey('panelen_details'),
            // Fixer 99 (r254): open when Today's chips led here.
            initiallyExpanded: host.openPanelDetails,
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(S.meerDetails,
                style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text('${_directionsInLine()} · ${S.wp(s.wpPerPanel)}'),
            children: [
              PanelPlaceChips(
                place: _panelPlace,
                onChanged: _setPanelPlace,
                maxWatts: s.plugInMaxWatts,
                general: !s.plugInLimitKnown,
                byPlug: s.plugInByPlug,
                below: s.plugInLimitBelow,
                register: s.plugInRegister,
                roofAndPlugInEnabled:
                    s.hasPlugInParts || parts.length < Settings.maxRoofParts,
              ),
              // One set per household: one inverter power for all plug-in
              // panels, never above the country's limit.
              if (s.usesPlugIn) ...[
                settingsGap,
                PlugInWattsChips(
                  watts: s.plugInCapWatts,
                  maxWatts: s.plugInMaxWatts,
                  below: s.plugInLimitBelow,
                  onChanged: (w) {
                    setState(() => s.plugInWatts = w);
                    save();
                  },
                ),
                // Owner (24 December 2026): the plug-in rules of the place.
                const SizedBox(height: 8),
                PlugInRulesLink(settings: s),
              ],
              const Divider(height: 48),
              if (showParts)
                RoofPartsEditor(
                  parts: parts,
                  onChanged: (next) {
                    // A tap on what is already chosen (or a slider let go at the
                    // same value) changes nothing: two sides stay two sides.
                    if (listEquals(next, parts)) return;
                    setState(() {
                      // Two sides become parts on the first change here.
                      if (!s.hasRoofParts) s.twoSided = false;
                      s.roofParts = next;
                    });
                    // Batch UI (P012-0): a part's count, as the single
                    // count: the new number with "Ongedaan maken", back
                    // to the parts of before the first step.
                    if (_onlyCountsDiffer(parts, next)) {
                      // Fixer 12: only while this run's bar still shows.
                      final before = (stepsUndoShowing('parts')
                              ? host.partsBeforeSteps
                              : null) ??
                          parts;
                      host.partsBeforeSteps = before;
                      final total = next.fold(0, (n, p) => n + p.panels);
                      settingsChanged(host, S.panelenAantal(total), () {
                        s.roofParts = before;
                        host.partsBeforeSteps = null;
                      }, steps: 'parts');
                    } else {
                      host.partsBeforeSteps = null;
                      // Fixer 14 (r30): a part taken away loses its
                      // direction, tilt and panels; offer the parts back.
                      if (next.length < parts.length) {
                        settingsChanged(host, S.dakvlakWeghalen, () {
                          s.roofParts = parts;
                        });
                      }
                    }
                  },
                  onChangeEnd: save,
                  plugInOnly: s.plugInSolar,
                  canAdd: severalDirections,
                  newPartAzimuthDeg: s.equatorAzimuthDeg,
                )
              else ...[
                QuestionText(S.richting),
                const SizedBox(height: 8),
                CompassPicker(
                  selected: Strings.compassIndex(s.azimuthDeg),
                  onSelected: (i) {
                    setState(() {
                      s.azimuthDeg = Strings.azimuthOfIndex(i);
                      // The second side never faces the same way.
                      if (s.azimuth2Deg == s.azimuthDeg) s.azimuth2Deg = null;
                    });
                    save();
                  },
                ),
                PanelsUnknownLink(country: s.country),
                settingsGap,
                RoofTypeChips(
                  tiltDeg: s.tiltDeg,
                  plugIn: s.plugInSolar,
                  onChanged: (t) {
                    setState(() => s.tiltDeg = t);
                    save();
                  },
                ),
                const SizedBox(height: 12),
              ],
              // One way to have panels facing several ways (east and west, or a
              // flat roof next to a pitched one): parts, each with its own
              // direction, tilt and panels.
              SunSwitchTile(
                contentPadding: EdgeInsets.zero,
                title: WholeWords(child: Text(S.meerDakvlakken)),
                subtitle: Text(S.meerDakvlakkenUitleg),
                value: severalDirections,
                onChanged: severalDirections ||
                        parts.length < Settings.maxRoofParts
                    ? _setSeveralDirections
                    : null,
              ),
              settingsGap,
              // The total power, as the quote or the inverter's app says
              // it: count and power per panel follow, as in the setup.
              // Not with several parts (each has its own count) or a
              // balcony set.
              if (!showParts && !s.plugInSolar) ...[
                DetailNumberField(
                  key: const ValueKey('instellingen_kwp'),
                  label: S.iKwpVeld,
                  helper: S.iKwpUitleg,
                  suffix: S.iKwpEenheid,
                  value: _kwpShown(s),
                  min: kMinStartKwp,
                  max: kMaxStartKwp,
                  onChanged: (v) {
                    if (v == null) return;
                    final (panels, wp) = panelsForKwp(v);
                    _kwpTyped[s] = (kwp: v, panels: panels, wp: wp);
                    setState(() {
                      s.panels = panels;
                      s.wpPerPanel = wp;
                    });
                    save();
                  },
                ),
                settingsGap,
              ],
              QuestionText(S.wattPerPaneelKort),
              const SizedBox(height: 8),
              ValueStepper(
                text: S.wp(s.wpPerPanel),
                minusTip: '−10\u00A0Wp',
                plusTip: '+10\u00A0Wp',
                onMinus: s.wpPerPanel > s.minWpPerPanel
                    ? () {
                        setState(() => s.wpPerPanel = (s.wpPerPanel - 10)
                            .clamp(s.minWpPerPanel, Settings.maxWpPerPanel));
                        save();
                      }
                    : null,
                onPlus: s.wpPerPanel < Settings.maxWpPerPanel
                    ? () {
                        setState(() => s.wpPerPanel = (s.wpPerPanel + 10)
                            .clamp(s.minWpPerPanel, Settings.maxWpPerPanel));
                        save();
                      }
                    : null,
              ),
              // §12.2: no slider here; − and + (hold to go on).
              const Divider(height: 48),
              // Shade on the roof (top 10, 7): optional, two times.
              ShadeFields(
                key: const ValueKey('schaduw'),
                seasonal: seasonalShadeEnabled,
                // A balcony set without a roof: the shade is the set's own.
                balkon: shadeOnBalcony(s),
                untilMin: s.shadeUntilMin,
                fromMin: s.shadeFromMin,
                onChanged: (until, from) {
                  // schaduw (MG): each changed time keeps the day it was
                  // chosen on, for the seasonal shade.
                  setState(() => s.setShade(until, from, placeNow()));
                  save();
                },
              ),
              const Divider(height: 48),
              YearlyYieldField(
                controller: yearlyCtrl,
                // GROUP-N (angle 134): entered for other panels.
                otherPanels:
                    s.yearlyKwh != null && !s.yearlyKwhForThesePanels,
                // Update 2 (u2settings, D89): because of a move.
                otherPlace: !s.yearlyKwhForThisPlace,
                // A zero too many or too few for these panels: a hint.
                kwp: s.totalKwp,
                onChanged: (t) {
                  final v = parseYearlyKwh(t);
                  final wasOther =
                      s.yearlyKwh != null && !s.yearlyKwhForThesePanels;
                  // A new yearly yield is a new starting point for the daily
                  // answers; never stack an old correction on top of it.
                  // Fixer 12: not after a move, which started it over.
                  s.calibration = v == yearlyAtOpen && host.placeAsAtOpen
                      ? calibrationAtOpen
                      : 1.0;
                  s.yearlyKwh = v;
                  // Typed for these panels: the hint goes.
                  if (wasOther) setState(() {});
                  save();
                },
              ),
              // Kernflow round A, A3 (§6, §7.1): "Klopte gisteren?" and
              // the yield watchdog, off Today: here, with the yield.
              // update 4 (a50 #35): not off-grid (a full battery throttles
              // the roof: the day's yield says nothing about the roof),
              // and the way to enter kWh always here.
              if (s.hasPanels && s.offGrid == null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: YesterdayCard(
                      key: const ValueKey('klopt_schatting'),
                      alwaysEntry: true,
                      // c5pkg3 (concurrentie p4, step 2a): "Gisteren:
                      // verwacht …, echt …" where the user goes on purpose.
                      compare: yesterdayInSettingsEnabled,
                      settings: s,
                      onChanged: () {
                        if (mounted) setState(() {});
                      }),
                ),
              // R3-B (review 6, §25.7, product decision of 12 November
              // 2026): two detail fields for who knows them; empty = the
              // app's own assumption. On the grid only (off-grid has its
              // own inverter and fixed use).
              if (s.offGrid == null) ...[
                const Divider(height: 48),
                if (!s.plugInSolar) ...[
                  DetailNumberField(
                    key: const ValueKey('detail_omvormer'),
                    label: S.omvormerGrens,
                    helper: S.omvormerGrensUitleg,
                    suffix: 'kW',
                    value: s.inverterKw,
                    min: Settings.minInverterKw,
                    max: Settings.maxInverterKw,
                    onChanged: (v) {
                      // Review-N161: the note below follows the number.
                      setState(() => s.inverterKw = v);
                      save();
                    },
                  ),
                  if (s.inverterCheck case final check?) ...[
                    const SizedBox(height: 8),
                    _inverterNote(check),
                  ],
                  // Spacing standard (21 Nov 2026): 12 between fields.
                  const SizedBox(height: 12),
                  // Persona audit F1 (6 December 2026): Germany, the
                  // system since 25 February 2025 (EEG § 51, Today's
                  // negative-price notice).
                  if (s.country == Country.de) ...[
                    SunSwitchTile(
                      key: const ValueKey('de_nieuwe_installatie'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(S.deNieuwVraag),
                      subtitle: Text(S.deNieuwUitleg),
                      value: s.deNewSystem == true,
                      // Persona audit F2: a yes fills an empty feed-in
                      // limit with 60 % (shown below, editable).
                      onChanged: (v) {
                        setState(() => s.answerDeNewSystem(v));
                        save();
                      },
                    ),
                    // A system from 2027 has a lower limit (50 %).
                    if (s.asksDeFrom2027)
                      SunSwitchTile(
                        key: const ValueKey('de_vanaf_2027'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(S.deVanaf2027Vraag),
                        subtitle: Text(S.deVanaf2027Uitleg),
                        value: s.deFrom2027,
                        onChanged: (v) {
                          setState(() => s.answerDeFrom2027(v));
                          save();
                        },
                      ),
                    const SizedBox(height: 12),
                  ],
                  // A-12 (cluster gamma, kExportLimitPlan): the feed-in
                  // limit for the planner too, so here for everyone with
                  // panels (with the switch on it is not repeated under
                  // the home battery).
                  if (exportLimitPlanEnabled) ...[
                    // Persona audit F2: built anew when the German
                    // answer fills the limit in.
                    KeyedSubtree(
                      key: ValueKey(
                          'teruglevergrens|${s.deNewSystem}|${s.deFrom2027}'),
                      child: DetailNumberField(
                      key: const ValueKey('detail_teruglevergrens_plan'),
                      label: S.terugleverGrens,
                      helper: switch (s.deCapLimitW) {
                        null => S.terugleverGrensUitlegPlan,
                        final w when !s.deFrom2027 => S.de60Voorstel(S.watt(w)),
                        final w when s.deCapStays =>
                          S.de50VoorstelGroot(S.watt(w)),
                        final w => S.de50Voorstel(S.watt(w)),
                      },
                      suffix: 'W',
                      whole: true,
                      value: s.exportLimitW?.toDouble(),
                      min: Settings.minExportLimitW.toDouble(),
                      max: Settings.maxExportLimitW.toDouble(),
                      onChanged: (v) {
                        s.exportLimitW = v?.round();
                        save();
                      },
                    )),
                    const SizedBox(height: 12),
                  ],
                ],
                DetailNumberField(
                  key: const ValueKey('detail_basis'),
                  label: S.basisVerbruik,
                  helper: S.leegIsAanname(S.watt(
                      (houseLoadKw(someoneHome: false) * 1000).round())),
                  suffix: 'W',
                  whole: true,
                  value: s.baseLoadW?.toDouble(),
                  min: Settings.minBaseLoadW.toDouble(),
                  max: Settings.maxBaseLoadW.toDouble(),
                  onChanged: (v) {
                    s.baseLoadW = v?.round();
                    save();
                  },
                ),
                // Two readings of the meter. Not with a home battery: it
                // feeds the house at night, and the meter stands still.
                if (!s.battery.hasHome && s.offGrid == null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('nacht_meten'),
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(48, 48)),
                      onPressed: () async {
                        final w = await askNightMeter(context);
                        if (w == null || !mounted) return;
                        setState(() => s.baseLoadW = w);
                        unawaited(save());
                      },
                      child: Text(S.nachtMeten, textAlign: TextAlign.start),
                    ),
                  ),
              ],
              // R6-B (review 6, §6.1): the home battery stands above
              // "Meer details" now, right under the number of panels.
              // r5-a (review 5, §6.3): the heat pump moved to "Auto,
              // boiler en warmtepomp" (car_boiler_group.dart).
            ],
          )),
        ),
        // Cluster epsilon (E20, kSystemCard): "Jouw systeem", optional.
        if (systemCardEnabled) ...[
          const Divider(height: 48),
          YourSystemSection(
              settings: s,
              onChanged: () {
                setState(() {});
                save();
              }),
        ],
      ],
    );
  }

  /// Batch UI (P012-0): [a] and [b] differ only in their panel counts.
  static bool _onlyCountsDiffer(List<RoofPart> a, List<RoofPart> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].copyWith(panels: b[i].panels) != b[i]) return false;
    }
    return true;
  }

  /// Where the panels are, as set now.
  PanelPlace get _panelPlace => s.plugInSolar
      ? PanelPlace.plugInOnly
      : s.hasPlugInParts
          ? PanelPlace.roofAndPlugIn
          : PanelPlace.roof;

  void _setPanelPlace(PanelPlace place) {
    if (place == _panelPlace) return;
    setState(() {
      // Fixer 12: the counts change here: a next − or + starts anew.
      host.panelsBeforeSteps = null;
      host.partsBeforeSteps = null;
      // Batch UI (P008-1): from roof + plug-in panels to only the set: the
      // set stays as the user entered it (its side, upright, its count),
      // instead of taking over the roof's.
      final set = place == PanelPlace.plugInOnly && s.hasPlugInParts
          ? s.roofParts!.firstWhere((p) => p.plugIn)
          : null;
      if (place != PanelPlace.roofAndPlugIn) s.removePlugInParts();
      if (set != null) {
        final roofPanels = s.totalPanels;
        _setPlugInOnly(true, roofParts: false);
        s.roofParts = null;
        azimuthBeforePlugIn = s.azimuthDeg;
        panelsBeforePlugIn = roofPanels;
        s.azimuthDeg = set.azimuthDeg;
        s.tiltDeg = set.tiltDeg;
        s.panels = set.panels;
      } else {
        _setPlugInOnly(place == PanelPlace.plugInOnly);
      }
      if (place == PanelPlace.roofAndPlugIn) s.addPlugInPart();
    });
    save();
  }

  /// Same rule as in onboarding: a balcony set has few panels, and hangs
  /// upright (update 2, D60; batch UI, P008-1). [roofParts]: false when
  /// the caller drops the extended setup itself.
  void _setPlugInOnly(bool v, {bool roofParts = true}) {
    if (s.plugInSolar == v) return;
    s.plugInSolar = v;
    if (v && (!roofParts || !s.hasRoofParts)) {
      tiltBeforePlugIn = s.tiltDeg;
      s.tiltDeg = RoofPart.uprightTiltDeg;
    } else if (!v && tiltBeforePlugIn != null) {
      if (s.tiltDeg == RoofPart.uprightTiltDeg) s.tiltDeg = tiltBeforePlugIn!;
      tiltBeforePlugIn = null;
    } else if (!v &&
        !(roofParts && s.hasRoofParts) &&
        s.tiltDeg == RoofPart.uprightTiltDeg) {
      // Fixer 13 (r33): back to a roof after Settings was closed (the
      // old tilt is gone with the screen): not upright, which the roof
      // chips do not offer and which hides most of the yield, but the
      // default sloped roof (Settings.tiltDeg, "Schuin").
      s.tiltDeg = 35;
    }
    if (!v && azimuthBeforePlugIn != null) {
      s.azimuthDeg = azimuthBeforePlugIn!;
      azimuthBeforePlugIn = null;
    }
    if (roofParts && s.hasRoofParts) {
      // The extended setup keeps its own panel counts.
    } else if (v) {
      // A balcony set has no east and west roof sides.
      if (s.twoSided) {
        twoSidedBeforePlugIn = true;
        s.twoSided = false;
      }
      if (s.panels > 4) {
        panelsBeforePlugIn = s.panels;
        s.panels = 2;
      }
    } else {
      // Chosen back by mistake: the old count and sides return.
      if (panelsBeforePlugIn != null) {
        s.panels = panelsBeforePlugIn!;
        panelsBeforePlugIn = null;
      }
      if (twoSidedBeforePlugIn) {
        s.twoSided = true;
        twoSidedBeforePlugIn = false;
      }
    }
  }

  /// Panels in more than one direction: two halves facing opposite ways
  /// to start with (east and west for a roof facing the equator); back to one direction keeps the first
  /// part's direction and roof type with all the roof's panels. Plug-in
  /// panels next to the roof stay as they are.
  void _setSeveralDirections(bool v) {
    final parts = s.currentRoofParts();
    final plugIn = [for (final p in parts) if (p.plugIn) p];
    final roof = [for (final p in parts) if (!p.plugIn) p];
    if (roof.isEmpty) return;
    final total = roof.fold(0, (sum, r) => sum + r.panels);
    if (!v && total > Settings.maxPanels) {
      // One direction cannot take them all: the switch stays on rather
      // than losing panels without a word.
      // Fixer 13 (r30, r34): an instruction, so ten seconds (P011-1),
      // and right away: an open "Gewijzigd" bar goes first, as in
      // settingsChanged.
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      announce(context, S.teVeelVoorEenRichting(Settings.maxPanels),
          alsoShown: true);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(
            duration: const Duration(seconds: 10),
            persist: keepBar(context),
            content: Text(S.teVeelVoorEenRichting(Settings.maxPanels))));
      return;
    }
    // Fixer 14 (r30): one direction merges the parts; offer them back.
    final before = (s.roofParts, s.panels, s.azimuthDeg, s.tiltDeg,
        s.twoSided, s.azimuth2Deg, s.panelsSide2);
    setState(() {
      // Fixer 12: the counts change here: a next − or + starts anew.
      host.panelsBeforeSteps = null;
      host.partsBeforeSteps = null;
      if (v) {
        final p = roof.first;
        // P003-2: a roof still facing the equator (where every setup
        // starts) becomes east and west, the case the switch names; the
        // east gets the odd panel ([RoofPartsEditor.eastWest]). Another
        // direction gets its opposite.
        final toEquator = p.azimuthDeg == s.equatorAzimuthDeg;
        final first = toEquator ? 90.0 : p.azimuthDeg;
        final other = toEquator ? 270.0 : (p.azimuthDeg + 180) % 360;
        final half = p.panels ~/ 2;
        s.roofParts = [
          if (p.panels >= 2) ...[
            p.copyWith(azimuthDeg: first, panels: p.panels - half),
            p.copyWith(azimuthDeg: other, panels: half),
          ] else ...[
            p.copyWith(azimuthDeg: first),
            p.copyWith(azimuthDeg: other),
          ],
          ...roof.skip(1),
          ...plugIn,
        ];
      } else {
        final p = roof.first;
        s.panels = total;
        // P003-2: just east and west (as the switch makes them from a
        // roof facing the equator) go back to the equator, so on and off
        // again leaves the roof as it was.
        final eastWest = roof.length == 2 &&
            {roof[0].azimuthDeg, roof[1].azimuthDeg}
                .containsAll(const [90.0, 270.0]);
        s.azimuthDeg = eastWest ? s.equatorAzimuthDeg : p.azimuthDeg;
        s.tiltDeg = p.tiltDeg;
        s.roofParts = null;
        s.twoSided = false;
        if (plugIn.isNotEmpty) {
          s.roofParts = [...s.currentRoofParts(), ...plugIn];
        }
      }
    });
    save();
    if (!v) {
      settingsChanged(host, S.meerDakvlakken, () {
        s.roofParts = before.$1;
        s.panels = before.$2;
        s.azimuthDeg = before.$3;
        s.tiltDeg = before.$4;
        s.twoSided = before.$5;
        s.azimuth2Deg = before.$6;
        s.panelsSide2 = before.$7;
      });
    }
  }

  /// The roof: where the panels are, how many, direction, tilt, yield and
  /// battery.
  /// "Heb je zonnepanelen?" Ja / Nee / off-grid, as in the setup: no
  /// panels keeps the roof's values, but the plan goes on the price only.
  /// Off-grid has panels and a battery; the battery's details are in the
  /// group "Off-grid en batterij".
  Widget _batteryChips() => BatteryChips(
        battery: s.battery,
        onChanged: (b) {
          setState(() => s.battery = b);
          // Answered here: Today does not ask it again.
          s.openAsks.remove(Settings.askBattery);
          save();
          // Fixer 13 (r34): no snackbar "Vul de grootte in" here any
          // more: the line under the size stepper (accuZonderGrootte,
          // accuStekkerZonderGrootte) already says it, in sight, and
          // a second message for one tap waited behind an open
          // "Gewijzigd" bar.
        },
      );

  Widget _homeBatteryFields() => _HomeBatteryFields(
        settings: s,
        onChanged: () {
          setState(() {});
          save();
        },
      );

  Widget _panelsQuestion() => PanelsQuestion(
        value: s.offGrid != null
            ? PanelAnswer.offGrid
            : s.hasPanels
                ? PanelAnswer.yes
                : PanelAnswer.no,
        onChanged: (a) async {
          // Review 6, §12.1 (R3-E): one tap on "Nee" made the whole app
          // another: asked first, and "Ongedaan maken" after it.
          final hadPanels = s.hasPanels;
          final offGrid = s.offGrid;
          final dynamicContract = s.dynamicContract;
          final now = offGrid != null
              ? PanelAnswer.offGrid
              : hadPanels
                  ? PanelAnswer.yes
                  : PanelAnswer.no;
          if (a == now) return;
          if (!await confirmPlanChange(context)) return;
          if (!mounted) return;
          final guessed = s.guessedPanels;
          final asks = {...s.openAsks};
          setState(() {
            applyPanelAnswer(s, a);
            if (!hadPanels) _panelsStillAGuess(s);
          });
          unawaited(save());
          settingsChanged(
              host,
              '${S.panelenVraag} ${switch (a) {
                PanelAnswer.yes => S.ja,
                PanelAnswer.no => S.nee,
                PanelAnswer.offGrid => S.ogVraag,
              }}',
              () {
            s.hasPanels = hadPanels;
            s.guessedPanels = guessed;
            s.offGrid = offGrid;
            s.dynamicContract = dynamicContract;
            s.openAsks = asks;
          });
        },
      );

  /// "12 panelen, zuid", or with plug-in panels next to the roof "12 op
  /// het dak + 2 stekker, zuid".
  String _roofSummary() {
    // R6-B (review 6, §6.1): "12 panelen, zuid · batterij 5 kWh".
    final battery = s.battery.hasHome && s.offGrid == null
        ? ' · ${S.batterijKort(s.homeBatteryKwh == null ? null : S.decimalShort(s.homeBatteryKwh!))}'
        // c5pkg5 (p7): the plug-in battery of a known size too.
        : s.plugBatterySpec != null
            ? ' · ${S.batterijKort(S.decimalShort(s.plugBatteryKwh!))}'
            : '';
    if (!s.hasPlugInParts) {
      return '${S.dakKort(s.totalPanels, _directions())}$battery';
    }
    final plugIn = s.roofParts!
        .where((p) => p.plugIn)
        .fold(0, (sum, p) => sum + p.panels);
    return '${S.dakStekkerKort(s.totalPanels - plugIn, plugIn, _directions())}'
        '$battery';
  }

  /// The directions the panels face, for the roof's summary: "Zuid", or
  /// "Oost/West" with several.
  String _directions() {
    final azimuths = s.hasRoofParts
        ? [for (final p in s.roofParts!) p.azimuthDeg]
        : [s.azimuthDeg, if (s.hasTwoSides) s.side2AzimuthDeg];
    return {for (final a in azimuths) S.compassLong[Strings.compassIndex(a)]}
        .join('/');
  }

  /// [_directions] written the way the group's summary writes it
  /// ([S.dakKort]): small letters where the language does that mid-line
  /// ("νότια", "zuid"), a capital where it keeps one ("Süd").
  String _directionsInLine() {
    final d = _directions();
    return S.dakKort(1, 'X').endsWith('x') ? d.toLowerCase() : d;
  }
}

/// The total power as typed in Settings, with the panels it gave.
final _kwpTyped = Expando<({double kwp, int panels, int wp})>('kwp');

/// The total power of [s]'s panels in kWp: as typed while they are still
/// the panels it gave, else their sum to two decimals.
double _kwpShown(Settings s) {
  final t = _kwpTyped[s];
  return t != null && t.panels == s.panels && t.wp == s.wpPerPanel
      ? t.kwp
      : (s.panels * s.wpPerPanel / 10).round() / 100;
}

/// "Ja" to the panels in Settings where the setup had "Nee": the count is
/// the app's own until the user changes it, and "Waar rekent de app mee?"
/// says so ([Settings.guessedPanels]), as after "Weet ik niet" there. Not
/// once anything about the panels was filled in.
void _panelsStillAGuess(Settings s) {
  if (s.guessedPanels == null &&
      !s.hasRoofParts &&
      !s.plugInSolar &&
      s.yearlyKwh == null &&
      s.panels == Settings.defaultPanels &&
      s.wpPerPanel == Settings.defaultWpPerPanel &&
      s.tiltDeg == Settings.defaultTiltDeg &&
      s.azimuthDeg == s.equatorAzimuthDeg) {
    s.guessedPanels = s.totalPanels;
  }
}

/// "Heb je zonnepanelen?" answered with [a] in Settings. Off-grid buys
/// nothing, so the hourly prices go off; leaving off-grid brings them back
/// as the contract says (the contract itself is kept meanwhile).
void applyPanelAnswer(Settings s, PanelAnswer a) {
  final wasOffGrid = s.offGrid != null;
  final askedBoiler = boilerAsked(s);
  s.hasPanels = a != PanelAnswer.no;
  s.offGrid = a == PanelAnswer.offGrid ? (s.offGrid ?? const OffGrid()) : null;
  if (s.offGrid != null) {
    s.dynamicContract = false;
  } else if (wasOffGrid) {
    s.dynamicContract =
        s.contract?.kind == ContractKind.dynamic && offersDynamicPrices(s);
  }
  // The first panels: the car and the boiler can now run on the sun. A
  // question about them closed before was not about that (and the boiler
  // was not in it), so Today asks it again.
  if (!wasOffGrid && s.offGrid == null && !askedBoiler && boilerAsked(s)) {
    s.migrateBigUsersAsk();
  }
}

/// r5-d (review 5, the home battery developed further): "Thuisbatterij".
/// The question above, then value-only steppers (size, usable part,
/// charging and discharging power), each "Weet ik niet" with the value
/// the app counts with; the level now ("Hoe vol is hij nu?") when the
/// size is known; one explanation sheet with the assumptions and the
/// source. Without a size: no estimate, and the screen says why.
/// Fixer 12: the home battery's size and level before "Weet ik niet"
/// was chosen, so a second tap on the chip brings them back.
final _homeBeforeUnknown =
    Expando<({double kwh, int? pct, DateTime? at})>('homeBattery');

/// Fixer 12: the plug-in battery's size before "Weet ik niet".
final _plugBeforeUnknown = Expando<double>('plugBattery');

class _HomeBatteryFields extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const _HomeBatteryFields({required this.settings, required this.onChanged});

  /// Where the size starts at the first tap (as before: 5 kWh).
  static const _startKwh = 5.0;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final kwh = s.homeBatteryKwh;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    // u2a11y: isolated in Arabic and Hebrew ([unitText]).
    String kwText(double v) => unitText('${S.decimalShort(v)} kW');
    String kwhText(double v) => unitText('${S.decimalShort(v)} kWh');
    // update 4 (a50 #42): as every other percent ("90%", "%90" in tr).
    String pctText(int v) => S.percent(v);
    Widget label(String t) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(t, style: theme.textTheme.labelMedium));
    final level = s.homeBatteryLevelAt(utcNow());
    return CalmColumn(
      stretch: false,
      children: [
        QuestionWithInfo(
          key: const ValueKey('thuisbatterij_vraag'),
          question: S.accuGrootteVraag,
          infoTitle: S.accuUitlegTitel,
          info: batteryExplanation(
              s.batteryHouse, null, ownRoundTripPct(s.homeBatterySpec)),
          style: QuestionText.styleOf(context),
        ),
        // R3-B (review 6, §6.8, UX-31): the stepper at once, with the
        // chip "Weet ik niet" under it (the pattern of the other
        // questions), not an own "Weet ik niet / Ik weet het" switch.
        // The first tap on − or + starts from [_startKwh].
        ValueStepper(
          key: const ValueKey('thuisbatterij_kwh'),
          text: kwh == null ? '–\u00A0kWh' : kwhText(kwh),
          minusTip: '−${kwhText(0.5)}',
          plusTip: '+${kwhText(0.5)}',
          onMinus: (kwh ?? _startKwh) > Settings.minHomeBatteryKwh
              ? () {
                  s.homeBatteryKwh = kwh == null ? _startKwh : kwh - 0.5;
                  onChanged();
                }
              : null,
          onPlus: (kwh ?? _startKwh) < Settings.maxHomeBatteryKwh
              ? () {
                  s.homeBatteryKwh = kwh == null ? _startKwh : kwh + 0.5;
                  onChanged();
                }
              : null,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            key: const ValueKey('thuisbatterij_weetniet'),
            label: Text(S.accuWeetNiet),
            avatar: ChoiceMark(selected: kwh == null, multi: true),
            selected: kwh == null,
            onSelected: (v) {
              // Fixer 12: a second tap brings back the size and level of
              // before the first one (a mistaken tap cost them).
              final was = _homeBeforeUnknown[s];
              if (v && kwh != null) {
                _homeBeforeUnknown[s] = (
                  kwh: kwh,
                  pct: s.homeBatteryLevelPct,
                  at: s.homeBatteryLevelAtUtc
                );
              }
              s.homeBatteryKwh = v ? null : (was?.kwh ?? _startKwh);
              if (v) {
                s.homeBatteryLevelPct = null;
                s.homeBatteryLevelAtUtc = null;
              } else if (was != null) {
                s.homeBatteryLevelPct = was.pct;
                s.homeBatteryLevelAtUtc = was.at;
              }
              if (!v) _homeBeforeUnknown[s] = null;
              onChanged();
            },
          ),
        ),
        if (kwh == null) ...[
          const SizedBox(height: 8),
          Text(S.accuZonderGrootte,
              key: const ValueKey('thuisbatterij_zonder'), style: small),
        ] else ...[
          // R6-B (review 6, §6.1): the two steppers with a default are
          // folded in; the size stays in sight.
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
              key: const ValueKey('thuisbatterij_details'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(S.meerOverBatterij, style: theme.textTheme.titleSmall),
              subtitle: Text('${pctText(s.homeBatteryUsablePct)} · '
                  '${kwText(s.homeBatteryKw)}'),
              children: [
          label(S.accuBruikbaar),
          ValueStepper(
            key: const ValueKey('thuisbatterij_bruikbaar'),
            text: pctText(s.homeBatteryUsablePct),
            hint: s.homeBatteryUsablePct ==
                    Settings.defaultHomeBatteryUsablePct
                ? S.accuStandaard(
                    pctText(Settings.defaultHomeBatteryUsablePct))
                : null,
            minusTip: '−${S.percent(5)}',
            plusTip: '+${S.percent(5)}',
            onMinus: s.homeBatteryUsablePct > 50
                ? () {
                    s.homeBatteryUsablePct -= 5;
                    onChanged();
                  }
                : null,
            onPlus: s.homeBatteryUsablePct < 100
                ? () {
                    s.homeBatteryUsablePct += 5;
                    onChanged();
                  }
                : null,
          ),
          // 7.18.1: how the usable part relates to the reserve in the
          // battery's own app.
          Text(S.accuBruikbaarHulp,
              key: const ValueKey('thuisbatterij_bruikbaar_hulp'),
              style: small),
          label(S.accuVermogen),
          ValueStepper(
            key: const ValueKey('thuisbatterij_kw'),
            text: kwText(s.homeBatteryKw),
            // 7.6.1: "standaard" only while nobody chose the power.
            hint: !s.homeBatteryKwSet
                ? S.accuStandaard(kwText(Settings.defaultHomeBatteryKw))
                : null,
            minusTip: '−${kwText(0.5)}',
            plusTip: '+${kwText(0.5)}',
            onMinus: s.homeBatteryKw > Settings.minHomeBatteryKw
                ? () {
                    s.homeBatteryKw -= 0.5;
                    s.homeBatteryKwSet = true;
                    onChanged();
                  }
                : null,
            onPlus: s.homeBatteryKw < Settings.maxHomeBatteryKw
                ? () {
                    s.homeBatteryKw += 0.5;
                    s.homeBatteryKwSet = true;
                    onChanged();
                  }
                : null,
          ),
          // kOwnBatteryRoundTrip: the battery's own round trip instead of
          // one manufacturer's 89 % (kBatteryRoundTrip).
          if (ownBatteryRoundTripEnabled) ...[
            label(S.accuRendement),
            ValueStepper(
              key: const ValueKey('thuisbatterij_rendement'),
              text: pctText(s.homeBatteryRoundTripPct ?? _defaultRoundTripPct),
              hint: s.homeBatteryRoundTripPct == null
                  ? S.accuStandaard(pctText(_defaultRoundTripPct))
                  : null,
              minusTip: '−${S.percent(1)}',
              plusTip: '+${S.percent(1)}',
              onMinus: (s.homeBatteryRoundTripPct ?? _defaultRoundTripPct) >
                      Settings.minHomeBatteryRoundTripPct
                  ? () {
                      s.homeBatteryRoundTripPct =
                          (s.homeBatteryRoundTripPct ?? _defaultRoundTripPct) -
                              1;
                      onChanged();
                    }
                  : null,
              onPlus: (s.homeBatteryRoundTripPct ?? _defaultRoundTripPct) <
                      Settings.maxHomeBatteryRoundTripPct
                  ? () {
                      s.homeBatteryRoundTripPct =
                          (s.homeBatteryRoundTripPct ?? _defaultRoundTripPct) +
                              1;
                      onChanged();
                    }
                  : null,
            ),
          ],
          // R3-B (review 6, §6.9, §25.7): the evening's use decides
          // "genoeg tot"; empty = the app's assumption.
          const SizedBox(height: 12),
          DetailNumberField(
            key: const ValueKey('detail_avond'),
            label: S.avondVerbruik,
            helper: S.leegIsAanname(
                S.watt((s.batteryHouse.deltaKw * 1000 +
                        houseLoadKw(someoneHome: true) * 1000)
                    .round())),
            suffix: 'W',
            whole: true,
            value: s.eveningLoadW?.toDouble(),
            min: Settings.minEveningLoadW.toDouble(),
            max: Settings.maxEveningLoadW.toDouble(),
            onChanged: (v) {
              s.eveningLoadW = v?.round();
              onChanged();
            },
          ),
          const SizedBox(height: 12),
          // E14 (schaduw group, kExportLimitBattery): the inverter's
          // feed-in limit, for "Laat je batterij pas rond … laden" on
          // Today. Empty = no limit.
          if (exportLimitBatteryEnabled &&
              !exportLimitPlanEnabled &&
              !s.plugInSolar) ...[
            DetailNumberField(
              key: const ValueKey('detail_teruglevergrens'),
              label: S.terugleverGrens,
              helper: S.terugleverGrensUitleg,
              suffix: 'W',
              whole: true,
              value: s.exportLimitW?.toDouble(),
              min: Settings.minExportLimitW.toDouble(),
              max: Settings.maxExportLimitW.toDouble(),
              onChanged: (v) {
                s.exportLimitW = v?.round();
                onChanged();
              },
            ),
            const SizedBox(height: 12),
          ],
              ],
            )),
          ),
          // "Hoe vol is hij nu?": optional, one quiet button; the
          // estimate then starts from it (core/battery.dart). Owner's
          // list 27 Nov, item 2: a step of the spacing scale between it
          // and "Meer details", not glued to the folded row.
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('thuisbatterij_stand'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const AppIcon(Icons.battery_std_outlined),
              label: Text(level == null
                  ? S.accuStandVraag
                  : batteryLevelText(
                      s.homeBatteryLevelPct!, s.homeBatteryLevelAtUtc!,
                      utcNow())),
              onPressed: () async {
                final got = await askBatteryLevel(
                    // 7.6.2: from Today's estimate of now.
                    context,
                    homeBatteryStartPct(s, utcNow(),
                        live: LiveService.instance.reading.value),
                    explanation: S.accuStandHuisUitleg);
                if (got == null) return;
                s.homeBatteryLevelPct = got.pct;
                s.homeBatteryLevelAtUtc = utcNow();
                onChanged();
              },
            ),
          ),
        ],
        // R6-B (review 6, §6.4, P-27): with hourly prices or cheap hours
        // people charge the battery from the grid; the app does not count
        // that yet, and says so.
        // Review (Dec 2026): not with fixed cheap hours while Today gives
        // its advice to charge from the grid ([batteryGridAdviceEnabled]).
        if ((s.dynamicContract ||
                s.contract?.kind == ContractKind.dynamic ||
                s.tariffSchedule != null) &&
            !(batteryGridAdviceEnabled &&
                s.tariffSchedule != null &&
                !s.dynamicContract &&
                s.contract?.kind != ContractKind.dynamic)) ...[
          const SizedBox(height: 8),
          Text(S.batterijNetLaden,
              key: const ValueKey('thuisbatterij_net'), style: small),
          // 7.1.1: what to do: the level button counts from a reading.
          Text(S.batterijNetLadenStand,
              key: const ValueKey('thuisbatterij_net_stand'), style: small),
        ],
      ],
    );
  }
}

/// c5pkg5 (concurrentie p7): "Stekkerbatterij", a slim copy of
/// [_HomeBatteryFields]: the size (stepper and "Weet ik niet"), and under
/// "Meer details" how fast it charges and gives back (the app's own
/// assumption [Settings.defaultPlugBatteryKw] until changed). No level
/// ("Hoe vol is hij nu?"): nothing is read from the battery. Without a
/// size the screen says what the size gives.
class _PlugBatteryFields extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const _PlugBatteryFields({required this.settings, required this.onChanged});

  /// Where the size starts at the first tap.
  static const _startKwh = 2.0;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final kwh = s.plugBatteryKwh;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    // u2a11y: isolated in Arabic and Hebrew ([unitText]).
    String kwText(double v) => unitText('${S.decimalShort(v)} kW');
    String kwhText(double v) => unitText('${S.decimalShort(v)} kWh');
    // Steps of 0.5 kWh and 0.1 kW, kept on the grid against float drift
    // ([per] steps per unit: 2 or 10).
    double round(double v, int per) => (v * per).round() / per;
    return CalmColumn(
      stretch: false,
      children: [
        QuestionWithInfo(
          key: const ValueKey('stekkerbatterij_vraag'),
          question: S.accuStekkerGrootteVraag,
          infoTitle: S.accuUitlegTitel,
          info: batteryExplanation(s.batteryHouse, s.plugBatteryKw),
          style: QuestionText.styleOf(context),
        ),
        ValueStepper(
          key: const ValueKey('stekkerbatterij_kwh'),
          text: kwh == null ? '–\u00A0kWh' : kwhText(kwh),
          minusTip: '−${kwhText(0.5)}',
          plusTip: '+${kwhText(0.5)}',
          onMinus: (kwh ?? _startKwh) > Settings.minPlugBatteryKwh
              ? () {
                  s.plugBatteryKwh =
                      kwh == null ? _startKwh : round(kwh - 0.5, 2);
                  onChanged();
                }
              : null,
          onPlus: (kwh ?? _startKwh) < Settings.maxPlugBatteryKwh
              ? () {
                  s.plugBatteryKwh =
                      kwh == null ? _startKwh : round(kwh + 0.5, 2);
                  onChanged();
                }
              : null,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            key: const ValueKey('stekkerbatterij_weetniet'),
            label: Text(S.accuWeetNiet),
            avatar: ChoiceMark(selected: kwh == null, multi: true),
            selected: kwh == null,
            onSelected: (v) {
              // Fixer 12: a second tap brings back the size of before.
              final was = _plugBeforeUnknown[s];
              if (v && kwh != null) _plugBeforeUnknown[s] = kwh;
              s.plugBatteryKwh = v ? null : (was ?? _startKwh);
              if (!v) _plugBeforeUnknown[s] = null;
              onChanged();
            },
          ),
        ),
        if (kwh == null) ...[
          const SizedBox(height: 8),
          Text(S.accuStekkerZonderGrootte,
              key: const ValueKey('stekkerbatterij_zonder'), style: small),
        ] else
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
              key: const ValueKey('stekkerbatterij_details'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              title: Text(S.meerOverBatterij, style: theme.textTheme.titleSmall),
              subtitle: Text(kwText(s.plugBatteryKw)),
              children: [
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.accuVermogen,
                        style: theme.textTheme.labelMedium)),
                ValueStepper(
                  key: const ValueKey('stekkerbatterij_kw'),
                  text: kwText(s.plugBatteryKw),
                  hint: s.plugBatteryKw == Settings.defaultPlugBatteryKw
                      ? S.accuStandaard(
                          kwText(Settings.defaultPlugBatteryKw))
                      : null,
                  minusTip: '−${kwText(0.1)}',
                  plusTip: '+${kwText(0.1)}',
                  onMinus: s.plugBatteryKw > Settings.minPlugBatteryKw + 1e-9
                      ? () {
                          s.plugBatteryKw = round(s.plugBatteryKw - 0.1, 10);
                          onChanged();
                        }
                      : null,
                  onPlus: s.plugBatteryKw < Settings.maxPlugBatteryKw - 1e-9
                      ? () {
                          s.plugBatteryKw = round(s.plugBatteryKw + 0.1, 10);
                          onChanged();
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                // Fixer 11 (review r31): the evening's use counts for the
                // plug-in battery too (Settings.batteryHouse), and the
                // assumptions screen sends the user here for it.
                DetailNumberField(
                  key: const ValueKey('detail_avond_stekker'),
                  label: S.avondVerbruik,
                  helper: S.leegIsAanname(S.watt(
                      (s.batteryHouse.deltaKw * 1000 +
                              houseLoadKw(someoneHome: true) * 1000)
                          .round())),
                  suffix: 'W',
                  whole: true,
                  value: s.eveningLoadW?.toDouble(),
                  min: Settings.minEveningLoadW.toDouble(),
                  max: Settings.maxEveningLoadW.toDouble(),
                  onChanged: (v) {
                    s.eveningLoadW = v?.round();
                    onChanged();
                  },
                ),
                const SizedBox(height: 12),
              ],
            )),
          ),
        // Fixer 13 (r32): as for the home battery. The day plan does not
        // count charging from the grid for a plug-in battery either
        // (BatteryLine.timingText, the same plan.battery), and many of
        // them do charge at cheap hours.
        if (s.dynamicContract ||
            s.contract?.kind == ContractKind.dynamic ||
            s.tariffSchedule != null) ...[
          const SizedBox(height: 8),
          Text(S.batterijNetLaden,
              key: const ValueKey('stekkerbatterij_net'), style: small),
        ],
      ],
    );
  }
}

/// P004-6: "Stand: 80% (om 14:00)" for a reading of today; from an
/// earlier day (a reading counts for 36 hours) with its day: "gisteren
/// 14:00", or the date before that. Days on the town's clock.
String batteryLevelText(int pct, DateTime atUtc, DateTime nowUtc) {
  final at = placeFields(atUtc), now = placeFields(nowUtc);
  final day = DateTime.utc(at.year, at.month, at.day);
  final days =
      DateTime.utc(now.year, now.month, now.day).difference(day).inDays;
  final time = clockAt(atUtc);
  if (days <= 0) return S.accuStand(pct, time);
  return S.accuStandOp(
      pct, days == 1 ? S.gisterenOm(time) : '${S.datumKort(day)} $time');
}

/// kOwnBatteryRoundTrip: the app's round trip as a whole percent.
final int _defaultRoundTripPct = (kBatteryRoundTrip * 100).round();
