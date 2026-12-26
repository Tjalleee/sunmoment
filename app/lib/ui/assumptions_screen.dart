// R3-B (review 6, §10.1, E-48; §25.7): "Waar rekent de app mee?", one
// reading screen under "Hulp en info". The assumptions stood in ten
// places, each behind its own (i). Here they are in one list: per line
// whether it is the app's own assumption, a number with a source, or
// what the user filled in, and where it can be changed. Nothing can be
// changed here; a tap on the line opens that place in Settings.
library;

import 'package:flutter/material.dart';

import '../core/day_plan.dart';
import '../core/flex_load.dart';
import '../core/off_grid.dart' show OffGrid, offGridRoundTripLine;
import '../core/place_clock.dart';
import '../core/regelboek.dart' show plugInUsualMaxWatts;
import '../core/sun_gain.dart'
    show
        kDishwasherRunKwh,
        kOrdinaryFromHour,
        kOrdinaryUntilHour,
        kWasherRunKwh;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'detail_number_field.dart' show trimmedDecimal;
import 'icon_scale.dart';
import 'kwh_info.dart';
import 'safe_start_card.dart' show settingsPath;
import 'settings/car_boiler_group.dart' show CarBoilerGroup;
import 'settings_screen.dart' show SettingsSpot, openSettingsAt;
import 'whole_words.dart';
import 'why_text.dart' show hourText, ownRoundTripPct; // fixer 47

/// One line of the screen.
class AssumptionRow {
  final String text;

  /// The user filled it in (else: the app's own assumption, or a number
  /// whose source [text] names: [sourced]).
  final bool own;
  final bool sourced;

  /// Where it can be changed ("Panelen en batterij → Meer details"), or
  /// null.
  final String? where;

  /// What a tap on the line opens in Settings; with [where].
  final SettingsSpot? spot;
  const AssumptionRow(this.text,
      {this.own = false, this.sourced = false, this.where, this.spot});
}

/// The lines for [s]: only what counts for this household.
List<AssumptionRow> assumptionRows(Settings s) {
  final house = s.batteryHouse;
  final pv = s.toPvSystem();
  // P051-3: the way from Settings' main groups, with settingsPath's
  // arrow (it turns in right-to-left languages).
  final roof = _roofGroup(s);
  final roofDetails = settingsPath(roof, S.meerDetails);
  final battery = settingsPath(roof, S.meerOverBatterij);
  final flex = settingsPath(S.grpApparaten, CarBoilerGroup.titleFor(s));
  final offGrid = settingsPath(S.grpPlaatsPanelen, S.ogTitel);
  final boiler = s.boilerProfileNow;
  final heatPump = s.heatingLoadKwOn(placeNow());
  String w(double kw) => S.watt((kw * 1000).round());
  return [
    if (s.offGrid == null)
      AssumptionRow(
          S.aannameHuis(
              w(houseLoadKw(someoneHome: true) + house.deltaKw),
              w(houseLoadKw(someoneHome: false) + house.deltaKw)),
          own: s.baseLoadW != null,
          where: s.hasPanels ? roofDetails : null,
          spot: s.hasPanels ? SettingsSpot.panelDetails : null),
    // Batch UI (P002-0): the start asks only how many panels; the side
    // (facing the equator), the power per panel and the tilt are the
    // app's own until changed. For a timing app this matters most.
    if (s.hasPanels) _panelsRow(s),
    // P002-1 (open findings, 30 Nov 2026): "Weet ik niet" for the count
    // at the start, and not changed since.
    if (s.panelsGuessed) AssumptionRow(S.aannamePanelenGeschat,
          where: roof, spot: SettingsSpot.panels),
    if (s.hasPanels) ...[
      if (s.offGrid == null && !s.plugInSolar)
        AssumptionRow(
            S.aannameOmvormer(s.inverterKw == null
                ? null
                : trimmedDecimal(s.inverterKw!)),
            own: s.inverterKw != null,
            where: roofDetails,
            spot: SettingsSpot.panelDetails),
      // Review 21 (21.2.1): a balcony set without its own power counts
      // with the limit for balcony sets ([Settings.plugInCapWatts]).
      // 24 December 2026: "the limit" only where a rule says so; else the
      // usual size (plugInUsualMaxWatts), and the limit differs per
      // country.
      if (s.plugInSolar)
        AssumptionRow(
            s.plugInWatts == null && !s.plugInLimitKnown
                ? S.aannameStekkersetOnbekend(S.watt(s.plugInCapWatts),
                    usual: s.plugInCapWatts == plugInUsualMaxWatts)
                : S.aannameStekkerset(S.watt(s.plugInCapWatts),
                    limit: s.plugInWatts == null),
            own: s.plugInWatts != null,
            where: roofDetails,
            spot: SettingsSpot.panelDetails),
      AssumptionRow(
          S.aannameVerlies(((1 - pv.systemEfficiency) * 100).round()),
          sourced: true),
      // Fixer 47 (review 121): what counts as saved, as [sunSavingWhy].
      if (s.offGrid == null && s.estimateBattery == null)
        AssumptionRow(S.zonVergelijk),
    ],
    // Review 21 (21.12.2): the battery's saving line also without panels,
    // as the battery lines below.
    if (s.offGrid == null && s.estimateBattery != null)
      AssumptionRow(s.homeBatterySpec != null
          ? S.accuBesparing(
              hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour))
          : S.accuStekkerBesparing(
              hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour))),
    // Fixer 34: the user's own kWh per wash, when entered, as the
    // planner and the sun log count it.
    // Review 21 (21.12.1): only with a washing machine.
    if (s.applianceIds.contains(Appliance.washer.id))
      AssumptionRow(
          S.kwhUitleg(
              S.decimal(s.washerRunKwh ?? kWasherRunKwh, digits: 2)),
          own: s.washerRunKwh != null,
          where: S.grpApparaten,
          spot: SettingsSpot.appliances),
    // Review 21 (21.11.1): the dishwasher's kWh per run, as the planner
    // counts it.
    if (s.applianceIds.contains(Appliance.dishwasher.id))
      AssumptionRow(
          S.kwhVaatwasser(S.decimal(
              s.dishwasherRunKwh ?? kDishwasherRunKwh,
              digits: 2)),
          own: s.dishwasherRunKwh != null,
          where: S.grpApparaten,
          spot: SettingsSpot.appliances),
    // Review 21 (21.6.1): the dryer's kWh per run, as the planner counts
    // it (own value, or the condenser dryer's for its program).
    if (s.applianceIds.contains(Appliance.dryer.id))
      AssumptionRow(
          S.kwhDroger(S.decimal(
              s.planContext().runKwh(Appliance.dryer.id),
              digits: 2)),
          own: s.dryerRunKwh != null,
          where: S.grpApparaten,
          spot: SettingsSpot.appliances),
    // Review 21 (21.3.1): someone home in the daytime sets the starts;
    // the app's own answer until changed.
    _homeRow(s),
    // P056-5 (open findings, 30 Nov 2026): how long a program runs for
    // the app; it sets the start behind "Klaar over … uur".
    for (final (a, minutes) in [
      (Appliance.washer, s.washerProgramMinutes),
      (Appliance.dishwasher, s.dishwasherProgramMinutes),
      (Appliance.dryer, s.dryerProgramMinutes),
    ])
      if (s.applianceIds.contains(a.id))
        AssumptionRow(
            S.aannameProgramma(S.applianceName(a.id), S.duurKort(minutes)),
            own: minutes != a.programDuration.inMinutes,
            where: S.grpApparaten,
          spot: SettingsSpot.appliances),
    // Group Z (round 5): the user's own appliances run as long as they
    // said; the planner fits them in with that length too.
    for (final c in s.customAppliances)
      AssumptionRow(
          S.aannameProgramma(
              isolateOwnName(c.name, rtl: appLanguage.value.isRtl),
              S.duurKort(c.minutes)),
          own: true, where: S.grpApparaten,
          spot: SettingsSpot.appliances),
    // c5pkg5 (p7): the plug-in battery of a known size counts the same.
    if (s.estimateBattery != null) ...[
      // Group Z (round 5): an evening use the user filled in is not
      // "Gekozen door de app" (the night still is).
      AssumptionRow(
          (house.eveningKw != null ? S.zAccuAannamesEigen : S.accuAannames)(
              trimmedDecimal(house.shownEveningKw),
              trimmedDecimal(house.shownNightKw),
              heatPump > 0.05 ? S.decimalShort(heatPump) : null),
          own: s.eveningLoadW != null,
          // The evening use sits under "Meer over je batterij".
          where: battery,
          spot: SettingsSpot.battery),
      // Group Z (round 5): the home battery's own round trip, as the
      // estimate counts it, not one maker's 89 % with its source.
      if (ownRoundTripPct(s.homeBatterySpec) case final pct?)
        AssumptionRow(S.zAccuRendementEigen(pct), own: true, where: battery,
          spot: SettingsSpot.battery)
      else
        AssumptionRow(S.batterijWhyRendement, sourced: true),
      // c5pkg5 (p7): how the plug-in battery gives back is the app's own
      // assumption; its power too until the user changes it.
      if (s.estimateIsPlug)
        AssumptionRow(
            S.accuStekkerAanname(
                s.plugBatteryKw == Settings.defaultPlugBatteryKw
                    ? S.decimalShort(s.plugBatteryKw)
                    : null),
            // 7.12.1: the power sits under "Meer over je batterij".
            where: battery,
          spot: SettingsSpot.battery),
    ],
    // Not off-grid: the car and boiler group is hidden there.
    if (s.hasPanels && s.boiler != BoilerKind.none && s.offGrid == null)
      AssumptionRow(
          S.aannameBoiler(trimmedDecimal(boiler.kw),
              S.duurKort(boiler.duration.inMinutes)),
          own: s.boilerKw != null || s.boilerHours != null,
          where: flex,
          spot: SettingsSpot.carBoiler),
    // Fixer 43 (r112, r113): off-grid, the figures the battery plan
    // rests on; the user's own once changed.
    if (s.offGrid case final og?) ...[
      AssumptionRow(S.aannameOgVerbruik(S.decimalShort(og.baseKwhPerDay)),
          own: og.baseKwhPerDay != OffGrid.defaultBaseKwh, where: offGrid,
          spot: SettingsSpot.offGrid),
      AssumptionRow(S.ogBruikbaar(og.usablePct),
          own: og.usablePct != og.chem.defaultUsablePct,
          where: offGrid,
          spot: SettingsSpot.offGrid),
      AssumptionRow(
          S.aannameOgReserve((OffGrid.reserveShare * 100).round())),
      AssumptionRow(S.aannameOgStart),
      AssumptionRow(S.aannameOgWeg(S.decimalShort(og.awayKwhPerDay)),
          own: og.awayBaseKwh != null, where: offGrid,
          spot: SettingsSpot.offGrid),
      AssumptionRow(
          offGridRoundTripLine(og.chem),
          sourced: true),
    ],
    if (s.heatPumpKw != null && s.offGrid == null)
      // Update 1 (u1money, low of dim 23): the user's own figure, as
      // Settings shows it; the month's share is in the battery row above.
      AssumptionRow(S.warmtepompKort(S.decimalShort(s.heatPumpKw!)),
          own: true, where: flex,
          spot: SettingsSpot.carBoiler),
    // The car's phases and charging current: the app's own assumption
    // (1 phase, 16 A: Settings' defaults) until the user changes them.
    if (s.evPhases > 0 && s.offGrid == null)
      AssumptionRow(S.autoKort(s.evPhases, s.evMaxAmps),
          own: s.evPhases != 1 || s.evMaxAmps != 16, where: flex,
          spot: SettingsSpot.carBoiler),
  ];
}

/// "Plaats en panelen → Panelen en batterij" (without panels the group
/// is called "Zonnepanelen: geen", roof_group.dart).
String _roofGroup(Settings s) => settingsPath(
    S.grpPlaatsPanelen, s.hasPanels ? S.grpDak : S.zonnepanelenGeen);

/// "Overdag thuis: ja." The home-coming hour only when nobody is home.
AssumptionRow _homeRow(Settings s) {
  final r = s.rhythm;
  final hour = r.homecomingHour;
  return AssumptionRow(
      S.aannameOverdagThuis(r.weekHome != null ? null : r.someoneHome,
          r.weekHome == null && !r.someoneHome && hour != null
              ? hourText(hour)
              : null),
      own: !r.someoneHome || hour != null || r.weekHome != null,
      where: settingsPath(S.grpMeldingenThuis, S.grpThuisWeg),
      spot: SettingsSpot.home);
}

/// The tilt the start fills in: upright for a balcony set alone, else
/// [Settings.defaultTiltDeg].
double startTiltDeg(Settings s) =>
    s.plugInSolar ? RoofPart.uprightTiltDeg : Settings.defaultTiltDeg;

/// The panels' side, tilt and power are still what the start fills in
/// (one side facing the equator, [startTiltDeg],
/// [Settings.defaultWpPerPanel] per panel): the
/// app's own assumption. Also read by Today's assumption chips (advies N7).
bool panelDetailsAssumed(Settings s) =>
    !s.hasRoofParts &&
    !s.hasTwoSides &&
    s.azimuthDeg == s.equatorAzimuthDeg &&
    s.tiltDeg == startTiltDeg(s) &&
    s.wpPerPanel == Settings.defaultWpPerPanel;

/// "Panelen: 10 panelen, zuid, 430 W per paneel, 35 graden schuin."
/// The user's own once anything differs from what the start fills in.
AssumptionRow _panelsRow(Settings s) {
  final directions = s.hasRoofParts
      ? [for (final p in s.roofParts!) p.azimuthDeg]
      : [s.azimuthDeg, if (s.hasTwoSides) s.side2AzimuthDeg];
  final names = {
    for (final a in directions) S.compassLong[Strings.compassIndex(a)]
  }.join('/');
  final tilts = s.hasRoofParts
      ? {for (final p in s.roofParts!) p.tiltDeg.round()}
      : {s.tiltDeg.round()};
  final asStarted = panelDetailsAssumed(s);
  return AssumptionRow(
      S.aannamePanelen(S.dakKort(s.totalPanels, names),
          // Verbeteringen I: watt-peak, as Settings and the setup write
          // the power of a panel ("430 Wp", French "Wc"), not plain watts.
          S.wp(s.wpPerPanel), tilts.length == 1 ? tilts.first : null),
      own: !asStarted,
      where: _roofGroup(s),
      spot: SettingsSpot.panelDetails);
}

/// The grey line under [r]: own, sourced or the app's, and the way from
/// Settings; null when there is nothing to say.
String? assumptionLabel(AssumptionRow r) {
  final parts = [
    if (r.own)
      S.aannameZelf
    else if (r.sourced)
      S.aannameBron
    else
      S.aannameEigen,
    if (r.where != null)
      S.veld(S.voorstelAanpassen, settingsPath(S.instellingen, r.where!)),
  ];
  final text = parts.join(' · ');
  return text.isEmpty ? null : text;
}

class AssumptionsScreen extends StatefulWidget {
  final Settings settings;

  /// Settings opened from a line may have changed something.
  final VoidCallback? onChanged;
  const AssumptionsScreen({super.key, required this.settings, this.onChanged});

  @override
  State<AssumptionsScreen> createState() => _AssumptionsScreenState();
}

class _AssumptionsScreenState extends State<AssumptionsScreen> {
  Settings get settings => widget.settings;

  Future<void> _open(SettingsSpot spot) async {
    await openSettingsAt(context, settings, spot);
    if (!mounted) return;
    setState(() {});
    widget.onChanged?.call();
  }

  /// One line; with a [AssumptionRow.spot] the whole of it is a button.
  Widget _row(int i, AssumptionRow r, ThemeData theme, TextStyle? muted) {
    final spot = r.spot;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WholeWords(child: Text(r.text, style: theme.textTheme.bodyLarge)),
        // Review 21 (21.12.1, 21.1.1): every line says what kind it is,
        // and where from Settings it changes.
        if (assumptionLabel(r) case final label?) ...[
          const SizedBox(height: 4),
          WholeWords(child: Text(label, style: muted)),
        ],
      ],
    );
    if (spot == null) {
      return Padding(
          key: ValueKey('aanname_$i'),
          padding: const EdgeInsets.only(bottom: 12),
          child: text);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('aanname_$i'),
          onTap: () => _open(spot),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Expanded(child: text),
                const SizedBox(width: 8),
                AppIcon(Icons.chevron_right,
                    size: scaledIconSize(context, 24)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final rows = assumptionRows(settings);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.aannamesTitel)),
          readable: true),
      body: ContentWidth(
        readable: true,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            for (final (i, r) in rows.indexed) _row(i, r, theme, muted),
            const Divider(height: 24),
            // §10.2 (E-49): which number the user can check.
            SelfCheckLines(offGrid: settings.offGrid != null),
          ],
        ),
      ),
    );
  }
}
