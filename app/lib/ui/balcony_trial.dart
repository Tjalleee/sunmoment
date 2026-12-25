import 'dart:async';

import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../core/pv_model.dart';
import '../core/pv_system.dart';
import '../data/brightsky.dart' show coversDaylight;
import '../data/forecast_cache.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'contract_fields.dart' show PanelAnswer;
import 'kwh_info.dart';
import 'savings_screen.dart' show kwhText;
import 'plug_in_rules_link.dart';
import 'save_or_say.dart';
import 'settings/settings_group.dart' show confirmPlanChange;
import 'settings_screen.dart'
    show applyPanelAnswer, replanAfterSettings, settingsReplanned;
import 'setup_fields.dart'
    show CompassPicker, PlugInWattsChips, QuestionText;
import 'announce.dart';
import 'choice_mark.dart';

// r4-m3 (review 4, #51a; users.md B7): "Wat geeft 800 W op mijn balkon?"
// for a household without panels, as a trial: the same model the app uses
// for roofs and plug-in sets (core/pv_model.dart, the country's limit
// from Country.plugInMaxWatts), without changing any setting. kWh only.

/// The trial set: panels of 430 Wp (the app's default panel), behind the
/// set's own inverter. It starts at two; one to four can be chosen.
const balconyPanels = 2;
const balconyMaxPanels = 4;
const balconyPanelWp = Settings.defaultWpPerPanel;

/// The directions offered (S, SE, SW, E, W, then NE, NW, N), as compass
/// indices ([S.compassLong]), on the northern hemisphere. Batch UI
/// (P010-1): a renter cannot turn the building, so the poleward sides are
/// offered too, last; the yield line then shows how little they give.
const balconyDirections = [4, 3, 5, 2, 6, 1, 7, 0];

/// The directions offered at latitude [lat], the first one facing the
/// equator: S, SE, SW, E, W in the north, mirrored to N, NE, NW, E, W in
/// the south (update 1, C39; as the onboarding's start direction), with
/// the poleward sides last. Since 24 December 2026 the balcony question
/// shows all eight on the compass of Settings ([CompassPicker]): the
/// first one here is the side it starts at.
List<int> balconyDirectionsFor(double lat) =>
    lat < 0 ? const [0, 1, 7, 2, 6, 3, 5, 4] : balconyDirections;

/// Upright on a railing, or tilted (on the ground or a flat roof).
const balconyUprightTilt = 90.0;
/// P008-6: the same tilt as "Schuin" in Settings (RoofTypeChips), so the
/// same word gives the same year figure.
const balconyTiltedTilt = 35.0;

/// P008-2: the size the trial starts at (and its title on Today and the
/// overview): the country's limit, or where a set must stay below it
/// (Austria, Flanders: from the limit on paperwork is needed) the largest
/// usual size under it.
int balconyStartWatts(Settings s) {
  final max = s.plugInMaxWatts;
  if (!s.plugInLimitBelow) return max;
  final under = [
    for (final w in Settings.plugInWattSteps)
      if (w < max) w
  ];
  return under.isEmpty ? max : under.last;
}

/// The trial set as the model takes it.
PvSystem balconySystem(
        {required int watts,
        required double azimuthDeg,
        required double tiltDeg,
        int panels = balconyPanels}) =>
    PvSystem(planes: [
      RoofPlane(
          azimuthDeg: azimuthDeg,
          tiltDeg: tiltDeg,
          kwp: panels * balconyPanelWp / 1000,
          plugIn: true),
    ], plugInLimitKw: watts / 1000);

/// What [system] gives on the local day [day] with the forecast [steps],
/// in kWh; null when the steps do not cover that day's daylight.
double? balconyDayKwh(PvSystem system, List<WeatherStep> steps, DateTime day,
    double lat, double lon) {
  final mine = [
    for (final w in steps)
      if (sameDate(placeTime(w.startUtc), day)) w
  ];
  // A day needs its daylight, from the morning to late afternoon (the
  // same check as the rest of the app; a whole day, so no "now").
  if (!coversDaylight(mine, day)) return null;
  final kw = acPowerSeries(system, mine, lat, lon);
  var kwh = 0.0;
  for (var i = 0; i < mine.length; i++) {
    kwh += kw[i] * mine[i].duration.inMinutes / 60;
  }
  return kwh;
}

/// Makes the trial set the household's own panels ("Ik heb deze set"), as
/// choosing "Ja" and only a balcony set in Settings and filling it in.
void applyBalconySet(Settings s,
    {required int panels,
    required int watts,
    required double azimuthDeg,
    required double tiltDeg}) {
  applyPanelAnswer(s, PanelAnswer.yes);
  s
    ..plugInSolar = true
    ..roofParts = null
    ..twoSided = false
    ..panels = panels
    ..guessedPanels = null
    ..wpPerPanel = balconyPanelWp
    ..azimuthDeg = azimuthDeg
    ..tiltDeg = tiltDeg
    ..plugInWatts = watts;
}

class BalconyTrialScreen extends StatefulWidget {
  final Settings settings;
  const BalconyTrialScreen({super.key, required this.settings});

  @override
  State<BalconyTrialScreen> createState() => _BalconyTrialScreenState();
}

class _BalconyTrialScreenState extends State<BalconyTrialScreen> {
  late int _watts = balconyStartWatts(widget.settings);
  late int _direction = balconyDirectionsFor(widget.settings.lat).first;
  bool _upright = true;
  int _panels = balconyPanels;
  bool _saving = false;
  ForecastCache? _forecast;

  Settings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final f = await ForecastCache.load();
    if (!mounted || f == null || !f.isUsable) return;
    // The forecast of this place only.
    if ((f.lat - s.lat).abs() > 0.25 || (f.lon - s.lon).abs() > 0.25) return;
    setState(() => _forecast = f);
  }

  PvSystem get _system => balconySystem(
      watts: _watts,
      azimuthDeg: Strings.azimuthOfIndex(_direction),
      tiltDeg: _upright ? balconyUprightTilt : balconyTiltedTilt,
      panels: _panels);

  /// "Ik heb deze set": asked first (the whole plan changes), then stored,
  /// and back to Today, which draws its plan on these panels.
  Future<void> _take() async {
    if (_saving) return;
    if (!await confirmPlanChange(context, what: S.balkonOvernemenUitleg)) {
      return;
    }
    if (!mounted || _saving) return;
    setState(() => _saving = true);
    applyBalconySet(s,
        panels: _panels,
        watts: _watts,
        azimuthDeg: Strings.azimuthOfIndex(_direction),
        tiltDeg: _upright ? balconyUprightTilt : balconyTiltedTilt);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!await saveOrSay(context, s, where: 'balcony.take', retry: _take)) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    // Today hears it whichever way this screen was opened, and the
    // messages and the widget follow, as after a change in Settings.
    settingsReplanned.value++;
    unawaited(replanAfterSettings());
    if (!mounted) return;
    final said = S.kanAltijdBij(S.grpPlaatsPanelen);
    announce(context, said, alsoShown: true);
    navigator.popUntil((r) => r.isFirst);
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(
          key: const ValueKey('balkon_overgenomen'),
          duration: const Duration(seconds: 10),
          content: Text(said)));
  }

  /// After a choice: the new year figure is out of focus, so a screen
  /// reader says it once.
  void _choose(VoidCallback change) {
    setState(change);
    announce(context,
        S.balkonJaar(kwhText(typicalYearKwh(_system, s.lat, s.lon))));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final system = _system;
    final year = typicalYearKwh(system, s.lat, s.lon);
    final f = _forecast;
    final today = f == null
        ? null
        : balconyDayKwh(system, f.steps, placeNow(), s.lat, s.lon);
    final strong = theme.textTheme.bodyLarge
        ?.copyWith(fontWeight: FontWeight.w600);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.balkonTitel(_watts)))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.balkonUitleg, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            QuestionText(S.aantalPanelen),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var n = 1; n <= balconyMaxPanels; n++)
                ChoiceChip(
                  key: ValueKey('balkon_panelen_$n'),
                  label: Text('$n'),
                  tooltip: S.panelenAantal(n),
                  avatar: ChoiceMark(selected: _panels == n),
                  selected: _panels == n,
                  onSelected: (_) => _choose(() => _panels = n),
                ),
            ]),
            const SizedBox(height: 16),
            PlugInWattsChips(
                watts: _watts,
                maxWatts: s.plugInMaxWatts,
                below: s.plugInLimitBelow,
                onChanged: (w) => _choose(() => _watts = w)),
            // Owner (24 December 2026): the plug-in rules of the place.
            const SizedBox(height: 8),
            PlugInRulesLink(settings: s),
            const SizedBox(height: 16),
            // Owner (24 December 2026): the same compass as the roof's
            // direction in Settings; it starts at the side facing the
            // equator ([balconyDirectionsFor]).
            QuestionText(S.richting),
            const SizedBox(height: 8),
            CompassPicker(
              keyPrefix: 'balkon_richting',
              selected: _direction,
              onSelected: (i) => _choose(() => _direction = i),
            ),
            const SizedBox(height: 16),
            QuestionText(S.stekkerStand),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(
                key: const ValueKey('balkon_rechtop'),
                label: Text(S.balkonRechtop),
                avatar: ChoiceMark(selected: _upright),
                selected: _upright,
                onSelected: (_) => _choose(() => _upright = true),
              ),
              ChoiceChip(
                key: const ValueKey('balkon_schuin'),
                label: Text(S.balkonSchuin),
                avatar: ChoiceMark(selected: !_upright),
                selected: !_upright,
                onSelected: (_) => _choose(() => _upright = false),
              ),
            ]),
            const SizedBox(height: 24),
            Text(S.balkonJaar(kwhText(year)),
                key: const ValueKey('balkon_jaar'), style: strong),
            const SizedBox(height: 4),
            Text(S.balkonZelfGebruik,
                key: const ValueKey('balkon_zelf_gebruik'),
                style: theme.textTheme.bodyMedium),
            if (today != null) ...[
              const SizedBox(height: 4),
              Text(S.balkonVandaag(kwhText(today)),
                  key: const ValueKey('balkon_vandaag'),
                  style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            Text(S.balkonNietOpgeslagen, style: muted),
            if (!s.hasPanels && s.offGrid == null) ...[
              const SizedBox(height: 16),
              Text(S.balkonOvernemenUitleg,
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  key: const ValueKey('balkon_overnemen'),
                  onPressed: _saving ? null : _take,
                  child: Text(S.balkonOvernemen, textAlign: TextAlign.center),
                ),
              ),
            ],
            KwhInfoLink(washerRunKwh: s.washerRunKwh),
          ],
        ),
      ),
    );
  }
}
