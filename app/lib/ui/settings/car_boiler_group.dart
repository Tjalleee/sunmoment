/// One group of Settings (lib/ui/settings_screen.dart), split off in
/// review 4, nr. 53. Review 5, §8.8: a widget with explicit inputs (the
/// settings and [SettingsEdit]), no longer built through [SettingsHost];
/// the keys and texts are those of the screen.
library;

import '../../core/ev_charge.dart' show evAmpChoices, evChargeKw;
import '../../devices/live_service.dart' show LiveService;
import 'package:flutter/material.dart';

import '../../config.dart'
    show
        italyLimitHintEnabled,
        ownEvMinAmpsEnabled,
        ownPowerLimitEnabled,
        secondCarEnabled,
        solarBoilerEnabled;
import '../../core/flex_load.dart';
// Group AF (round 6): the amp chips left to right in Arabic and Hebrew.
import '../../core/place_clock.dart' show unitText;
import '../../l10n/strings.dart';
import '../contract_fields.dart' show weekendDaysText;
import '../setup_fields.dart';
import '../detail_number_field.dart';
import '../move_and_shade.dart';
import '../../data/settings.dart';
import 'settings_group.dart';
import '../calm_column.dart';
import '../choice_mark.dart';
import '../safe_start_card.dart' show carSettingsPath;
import '../modal_motion.dart' show FoldInView;

/// The title of the car group in Settings, as [CarBoilerGroup] shows it:
/// texts elsewhere point to it by this name.
String carGroupTitle(Settings s) => carBoilerTitle(s);

/// What the app assumes for a newly ticked car, and where to change it.
String carAssumption(Settings s) => S.autoAanname(
    s.evMaxAmps, carSettingsPath(s),
    phases: s.placeCc != 'US');

/// Verbeteringen E (E22): the phases and amps (as Settings offers them)
/// whose charge power is nearest to [kw]; null when none is.
(int, int)? nearestEvSetting(Settings s, double kw) {
  (int, int)? best;
  var gap = double.infinity;
  for (final p in [1, if (s.placeCc != 'US' || s.evPhases == 3) 3]) {
    for (final a in evAmpChoices(s.placeCc)) {
      final d = (evChargeKw(p, a, cc: s.placeCc) - kw).abs();
      if (d < gap) {
        gap = d;
        best = (p, a);
      }
    }
  }
  return best;
}

/// E22: how far (kW) the measured charge power must lie from the chosen
/// phases and amps before it is offered.
const kEvMeasuredGapKw = 1.0;

/// E22 (owner): "Gemeten door je laadpaal: 7,2 kW" with "Overnemen",
/// while a linked charger's steady power ([LiveService.measuredEvKw])
/// lies [kEvMeasuredGapKw] or more from the chosen phases × amps and
/// another choice comes nearer. Nothing otherwise.
class MeasuredEvLine extends StatelessWidget {
  const MeasuredEvLine(
      {super.key, required this.s, required this.edit, this.measured});
  final Settings s;
  final SettingsEdit edit;

  /// Tests pass their own.
  final ValueNotifier<double?>? measured;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double?>(
        valueListenable: measured ?? LiveService.instance.measuredEvKw,
        builder: (context, kw, _) {
          if (kw == null || s.evPhases <= 0) return const SizedBox.shrink();
          final set = evChargeKw(s.evPhases, s.evMaxAmps, cc: s.placeCc);
          final near = nearestEvSetting(s, kw);
          if ((kw - set).abs() < kEvMeasuredGapKw ||
              near == null ||
              near == (s.evPhases, s.evMaxAmps)) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(S.autoGemeten(S.decimal(kw, digits: 1)),
                    key: const ValueKey('auto_gemeten')),
                TextButton(
                  key: const ValueKey('auto_gemeten_overnemen'),
                  onPressed: () => edit(() {
                    s.evPhases = near.$1;
                    s.evMaxAmps = near.$2;
                  }),
                  child: Text(S.autoGemetenOvernemen),
                ),
              ],
            ),
          );
        },
      );
}

class CarBoilerGroup extends StatelessWidget {
  const CarBoilerGroup(
      {super.key,
      required this.s,
      required this.edit,
      this.host,
      this.locked = false});

  /// The settings shown and changed.
  final Settings s;

  /// Applies a change on the screen and saves it.
  final SettingsEdit edit;

  /// For "Gewijzigd: … · Ongedaan maken" after another kind of boiler
  /// (Review-100 #20); without one (tests), no message.
  final SettingsHost? host;

  /// Group BR: the full version is closed: said first, so nobody fills in
  /// a car for a plan that does not come.
  final bool locked;

  /// The group's title, as Settings shows it: also the way to it in
  /// the texts that point here (the car's assumption on Today).
  static String titleFor(Settings s) => carBoilerTitle(s);

  /// Car and boiler: long, steady loads, advised separately.
  @override
  Widget build(BuildContext context) => SettingsGroupCard(
      key: const ValueKey('groep4'),
      icon: Icons.electric_car_outlined,
      // r5-a (review 5, §6.3): with the heat pump where it is asked.
      title: titleFor(s),
      summary: _carBoilerSummary(),
      children: [
        if (locked)
          FullVersionLine(
              key: const ValueKey('auto_volledig'),
              text: S.autoBoilerVolledig,
              onOpen: () => host?.openFullGroup()),
        QuestionText(S.autoVraag),
        const SizedBox(height: 8),
        // Review 6, §1.46 (R3-E): long answers under each other instead
        // of shrunk chips ("Ja, krachtstroom (3 fasen)").
        Choices<int>(
          choices: [
            (S.autoGeen, 0),
            (S.auto1Fase, 1),
            // Homes in the US charge on single (split) phase: no
            // three-phase answer there, unless it was chosen before.
            if (s.placeCc != 'US' || s.evPhases == 3) (S.auto3Fasen, 3),
            // R3-C (review 6, §8.3, E-23): the charger picks its own
            // hours: no car line on Today. A new answer to this question,
            // not a new question.
            (S.autoZelf, -1),
          ],
          selected: s.evSelf ? -1 : s.evPhases,
          onSelected: (phases) {
            final was = (s.evPhases, s.ev2Phases);
            edit(() {
              // Answered here: Today does not ask it again.
              s.openAsks.remove(Settings.askBigUsers);
              s.evSelf = phases < 0;
              s.evPhases = phases < 0 ? 0 : phases;
              // No car: no second one either, or it would come back
              // unasked with the next car.
              if (phases == 0) s.ev2Phases = 0;
            });
            final h = host;
            if (h != null && phases == 0 && was.$2 > 0) {
              final self = was.$1 == 0;
              settingsChanged(h, S.autoGeen, () {
                s
                  ..evSelf = self
                  ..evPhases = was.$1
                  ..ev2Phases = was.$2;
              });
            }
          },
        ),
        // LUX-3: the car's questions slide in and out instead of
        // jumping in one frame.
        CalmColumn(
              children: [
              // Fixer 39: the phases are the charging's, not the meter box's;
              // and what "the charger handles it itself" means for Today.
              if (s.evSelf || s.evPhases > 0) ...[
                const SizedBox(height: 4),
                // A row of its own for each text: a longer one opens calmly.
                KeyedSubtree(
                    key: ValueKey(('auto_uitleg', s.evSelf)),
                    child: Text(s.evSelf ? S.autoZelfUitleg : S.autoFaseUitleg(
                            noordAmerika: const {'US', 'CA'}.contains(s.placeCc)),
                        key: const ValueKey('auto_uitleg'),
                        style: Theme.of(context).textTheme.bodySmall)),
              ],
              if (s.evPhases > 0) ...[
                const SizedBox(height: 16),
                QuestionText(S.ampVraag),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // P005-5: the limits chargers and cables are often set to
                    // (granny cables, small main fuses), within the 6–48 A that
                    // Settings accepts ([evAmpChoices]).
                    for (final a in _ampChoices(s.evMaxAmps))
                      ChoiceChip(
                        label: Text(unitText('$a\u00A0A'),
                            semanticsLabel: S.ampSpoken(a)),
                        avatar: ChoiceMark(selected: s.evMaxAmps == a),
                        selected: s.evMaxAmps == a,
                        onSelected: (_) {
                          edit(() => s.evMaxAmps = a);
                        },
                      ),
                  ],
                ),
                // Fixer 39: where the number is found.
                const SizedBox(height: 4),
                Text(S.ampUitleg,
                    key: const ValueKey('amp_uitleg'),
                    style: Theme.of(context).textTheme.bodySmall),
                // Verbeteringen E (E22, owner): what a linked charger
                // measured, once, with a button; never changed by itself.
                MeasuredEvLine(s: s, edit: edit),
                // Review (car, [ownEvMinAmpsEnabled]): some cars start charging
                // only at 8-10 A, not at the 6 A minimum of IEC 61851.
                if (ownEvMinAmpsEnabled) ...[
                  const SizedBox(height: 16),
                  QuestionText(S.ampMinVraag),
                  const SizedBox(height: 8),
                  Wrap(
                    key: const ValueKey('amp_min'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // The highest current too: a charger or a plug lead
                      // whose current cannot be changed.
                      for (final a in {
                        kEvMinAmps,
                        8,
                        10,
                        s.evMinAmpsUsed,
                        s.evMaxAmps
                      }.toList()
                        ..sort())
                        if (a <= s.evMaxAmps)
                          ChoiceChip(
                            label: Text(unitText('$a\u00A0A'),
                                semanticsLabel: S.ampSpoken(a)),
                            avatar: ChoiceMark(selected: s.evMinAmpsUsed == a),
                            selected: s.evMinAmpsUsed == a,
                            onSelected: (_) {
                              edit(() => s.evMinAmps = a);
                            },
                          ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(S.ampMinUitleg,
                      key: const ValueKey('amp_min_uitleg'),
                      style: Theme.of(context).textTheme.bodySmall),
                ],
                // u2price (D26): "Wanneer staat de auto overdag thuis?" was only
                // asked once (the first plan's card); here it can be changed.
                // About the sun window, so only with panels.
                if (s.hasPanels) ...[
                  settingsGap,
                  QuestionText(S.autoThuisVraag),
                  const SizedBox(height: 8),
                  Choices<EvHome>(
                    key: const ValueKey('settings_auto_thuis'),
                    choices: [
                      (S.ritmeElkeDag, EvHome.daily),
                      (
                        '${S.autoAlleenWeekend} '
                            '(${weekendDaysText(s.tariffPlace.iso)})',
                        EvHome.weekend
                      ),
                      (S.thuiskomWisselt, EvHome.varies),
                    ],
                    selected: s.evHome,
                    onSelected: (h) => edit(() => s.evHome = h),
                  ),
                ],
                // For the cheap hours (not off-grid: no prices there).
                if (s.offGrid == null) ...[
                  settingsGap,
                  EvChargeFields(
                    readyHour: s.evReadyHour,
                    readyMinute: s.evReadyMinuteUsed,
                    kwh: s.evKwh,
                    onReadyHour: (h) {
                      edit(() => s.evReadyHour = h);
                    },
                    onReadyMinute: (m) {
                      edit(() => s.evReadyMinute = m);
                    },
                    onKwh: (k) {
                      edit(() => s.evKwh = k);
                    },
                  ),
                ],
              ],
              // kSecondCar (18 Dec 2026): a second car, only with a first
              // one and with panels (it gets the sun the first leaves).
              if (secondCarEnabled &&
                  s.hasPanels &&
                  (s.evPhases > 0 || s.evSelf)) ...[
                settingsGap,
                QuestionText(S.auto2Vraag),
                const SizedBox(height: 8),
                Choices<int>(
                  key: const ValueKey('auto2_fasen'),
                  choices: [
                    (S.autoGeen, 0),
                    (S.auto1Fase, 1),
                    if (s.placeCc != 'US' || s.ev2Phases == 3)
                      (S.auto3Fasen, 3),
                  ],
                  selected: s.ev2Phases,
                  onSelected: (phases) => edit(() => s.ev2Phases = phases),
                ),
                if (s.ev2Phases > 0) ...[
                  const SizedBox(height: 4),
                  Text(S.auto2Uitleg,
                      key: const ValueKey('auto2_uitleg'),
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 16),
                  QuestionText(S.ampVraag),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in _ampChoices(s.ev2MaxAmps))
                        ChoiceChip(
                          key: ValueKey('auto2_amp_$a'),
                          label: Text(unitText('$a\u00A0A'),
                              semanticsLabel: S.ampSpoken(a)),
                          avatar: ChoiceMark(selected: s.ev2MaxAmps == a),
                          selected: s.ev2MaxAmps == a,
                          onSelected: (_) {
                            edit(() => s.ev2MaxAmps = a);
                          },
                        ),
                    ],
                  ),
                  settingsGap,
                  QuestionText(S.auto2ThuisVraag),
                  const SizedBox(height: 8),
                  Choices<EvHome>(
                    key: const ValueKey('auto2_thuis'),
                    choices: [
                      (S.ritmeElkeDag, EvHome.daily),
                      (
                        '${S.autoAlleenWeekend} '
                            '(${weekendDaysText(s.tariffPlace.iso)})',
                        EvHome.weekend
                      ),
                    ],
                    selected: s.ev2Home == EvHome.weekend
                        ? EvHome.weekend
                        : EvHome.daily,
                    onSelected: (h) => edit(() => s.ev2Home = h),
                  ),
                ],
              ],
              ],
            ),
        // Group A (24 Dec 2026): also without panels with a price that
        // changes in the day ([Settings.boilerOnPriceNoPanels]).
        if (boilerAsked(s)) ...[
        settingsGap,
        QuestionText(S.boilerVraag),
        const SizedBox(height: 8),
        Choices<BoilerKind>(
          choices: [
            (S.boilerGeen, BoilerKind.none),
            (S.boilerElektrisch, BoilerKind.electric),
            (S.boilerWarmtepomp, BoilerKind.heatPump),
            // A kind chosen before the switch went off stays shown.
            if (solarBoilerEnabled || s.boiler == BoilerKind.solarElectric)
              (S.boilerZonne, BoilerKind.solarElectric),
          ],
          selected: s.boiler,
          // Update 1 (u1money, low of dim 23): the own kW and hours
          // belong to one kind of boiler; another kind starts from its own
          // assumption (3 kW of an electric boiler is no heat-pump boiler).
          onSelected: (kind) {
            final was = (s.boiler, s.boilerKw, s.boilerHours);
            edit(() {
              s.openAsks.remove(Settings.askBigUsers);
              s.chooseBoiler(kind);
            });
            // Review-100 #20: the own kW and hours went with the old kind;
            // one tap puts all three back.
            final h = host;
            if (h != null &&
                kind != was.$1 &&
                (was.$2 != null || was.$3 != null)) {
              settingsChanged(h, _boilerName(kind), () {
                s.boiler = was.$1;
                s.boilerKw = was.$2;
                s.boilerHours = was.$3;
              });
            }
          },
        ),
        // R3-B (review 6, §8.4, §25.7, product decision of 12 November
        // 2026): the boiler's own power and heat-up hours for who knows
        // them; empty = the app's assumption for this kind.
        // LUX-3: "Meer details" slides too. The fold has its own motion;
        // no second one around it.
        CalmColumn(children: [
            if (s.boiler != BoilerKind.none)
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
                    key: const ValueKey('boiler_details'),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text(S.meerDetails,
                        style: Theme.of(context).textTheme.titleSmall),
                    children: [
                      DetailNumberField(
                        // The assumption differs per kind: a fresh field.
                        key: ValueKey('detail_boiler_kw_${s.boiler.name}'),
                        label: S.boilerVermogen,
                        helper: S.leegIsAanname(
                            '${S.decimalShort(boilerProfile(s.boiler).kw)}\u00A0kW'),
                        suffix: 'kW',
                        value: s.boilerKw,
                        min: Settings.minBoilerKw,
                        max: Settings.maxBoilerKw,
                        onChanged: (v) => edit(() => s.boilerKw = v),
                      ),
                      settingsGap,
                      DetailNumberField(
                        key: ValueKey('detail_boiler_uren_${s.boiler.name}'),
                        // P007-5: how long heating up takes, not "Uren per dag".
                        label: S.boilerOpwarmUren,
                        helper: S.leegIsAanname(S.duurKort(
                            boilerProfile(s.boiler).duration.inMinutes)),
                        suffix: S.uurEenheid,
                        value: s.boilerHours,
                        min: Settings.minBoilerHours,
                        max: Settings.maxBoilerHours,
                        onChanged: (v) => edit(() => s.boilerHours = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                  )),
                ),
        ]),
        ],
        // r4-m2 (review 4, #35): a heat pump takes sun in winter. r5-a
        // (review 5, §6.3): asked here, "Weet ik niet" by default.
        if (_heatPumpAsked) ...[
          settingsGap,
          HeatPumpFields(
            kw: s.heatPumpKw,
            none: s.heatPumpNone,
            onChanged: (kw, {required none}) {
              edit(() {
                s.heatPumpKw = kw;
                s.heatPumpNone = kw == null && none;
              });
            },
          ),
        ],
        // A-14 (cluster gamma, kOwnPowerLimit): the house's own limit (a
        // main fuse or an agreed power); empty = none. On the grid only.
        if (ownPowerLimitEnabled && s.offGrid == null) ...[
          settingsGap,
          DetailNumberField(
            key: const ValueKey('detail_eigen_grens'),
            label: S.eigenGrens,
            // Review (Dec 2026, [italyLimitHintEnabled]): in Italy most
            // homes have 3 kW (ARERA), so say so.
            helper: italyLimitHintEnabled && s.tariffPlace.iso == 'IT'
                ? '${S.eigenGrensUitleg}${S.zinTussen}${S.eigenGrensIt}'
                : S.eigenGrensUitleg,
            suffix: 'kW',
            value: s.powerLimitKw,
            min: Settings.minPowerLimitKw,
            max: Settings.maxPowerLimitKw,
            onChanged: (v) => edit(() => s.powerLimitKw = v),
          ),
        ],
      ],
    );

  /// The limits to choose from here, and the one in use when it comes from
  /// elsewhere (40 A from before a move): it counted without a chip.
  List<int> _ampChoices(int now) =>
      {...evAmpChoices(s.placeCc), now}.toList()..sort();

  /// The heat pump is asked with panels on the grid: the plans take it
  /// off the sun (off-grid the battery plans).
  bool get _heatPumpAsked => heatPumpAsked(s);

  String _carBoilerSummary() {
    final parts = [
      // Ronde 8 (AF23): with a second car (asked with panels, beside a
      // first one) the line says "2 auto's" for both.
      if (twoCarsInSummary(s))
        S.tweeAutos
      else ...[
        if (s.evPhases > 0) S.autoKort(s.evPhases, s.evMaxAmps),
        // R3-C (§8.3): the charger that picks its own hours.
        if (s.evPhases == 0 && s.evSelf) S.autoZelf,
      ],
      if (boilerAsked(s) && s.boiler == BoilerKind.electric) S.boilerElektrisch,
      if (boilerAsked(s) && s.boiler == BoilerKind.heatPump) S.boilerWarmtepomp,
      if (boilerAsked(s) && s.boiler == BoilerKind.solarElectric) S.boilerZonne,
      // Review 5, §7 (r5-f): the heat pump too, once its size is known.
      if (_heatPumpAsked && s.heatPumpKw != null)
        S.warmtepompKort(S.decimalShort(s.heatPumpKw!)),
    ];
    // Without panels the boiler is not asked: "Geen auto", not "Geen
    // auto of boiler" under "Elektrische auto" (review 4, #22); group A
    // (24 Dec 2026): unless the price changes in the day.
    return parts.isEmpty
        ? (boilerAsked(s) ? S.geenAutoBoiler : S.geenAuto)
        : S.joinNames(parts);
  }
}

/// Ronde 8 (AF23): whether the summary of the car and boiler group names
/// two cars: a second car as the plan counts it ([Settings.ev2LoadPhases])
/// where Settings asks it (with panels).
bool twoCarsInSummary(Settings s) => s.hasPanels && s.ev2LoadPhases > 0;

/// Whether Settings asks about the boiler: with panels, or (group A, 24
/// December 2026) without them on a price that changes in the day
/// ([Settings.boilerOnPriceNoPanels]).
bool boilerAsked(Settings s) => s.hasPanels || s.boilerOnPriceNoPanels;

/// r5-a (review 5, §6.3): the heat pump is asked with panels on the grid.
bool heatPumpAsked(Settings s) => s.hasPanels && s.offGrid == null;

/// The title of the car and boiler group in Settings, so texts elsewhere
/// can name the way to it.
String carBoilerTitle(Settings s) => heatPumpAsked(s)
    ? S.autoBoilerWarmtepompTitel
    : S.autoBoilerTitel(car: true, boiler: boilerAsked(s));

/// The name of [kind] as its choice says it.
String _boilerName(BoilerKind kind) => switch (kind) {
      BoilerKind.none => S.boilerGeen,
      BoilerKind.electric => S.boilerElektrisch,
      BoilerKind.heatPump => S.boilerWarmtepomp,
      BoilerKind.solarElectric => S.boilerZonne,
    };
