// "Hoe zet ik de timer?" (review 6, §4.4, R6-D1): how to set a timer on
// the machine and how to tell the kinds of timer apart. Opened from the
// timer question on Today and from Settings, so it can be read again.
library;

import 'package:flutter/material.dart';

import '../config.dart' show timerBrandsEnabled;
import '../core/day_plan.dart' show TimerKind;
import '../data/timer_brands.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'section_heading.dart';
import 'info_screens.dart' show NumberBadge;
import 'modal_motion.dart' show FoldInView;
import 'whole_words.dart';
import 'why_text.dart' show oneStop;

/// The steps at the machine, then each kind of timer in the words of the
/// timer question, with how to recognise it. Text only.
class TimerHelpScreen extends StatelessWidget {
  const TimerHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kinds = [
      (S.timerKlaarOver, '${S.timerKlaarOverUitleg}${S.zinTussen}${S.timerHerkenKlaarOver}'),
      (S.timerStartOver, '${S.timerStartOverUitleg}${S.zinTussen}${S.timerHerkenStartOver}'),
      (S.timerEindtijd, S.timerEindtijdUitleg),
      (S.timerGeen, S.timerGeenUitleg),
      // P055-2 and P054-5 (open findings, 30 Nov 2026): a start clock
      // time only, and a timer that cannot be set as short as the app
      // says.
      (S.timerAndersKop, S.timerAndersUitleg(S.timerGeen)),
    ];
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.timerHulpTitel)),
          readable: true),
      // Group Z (round 5): the steps can be selected and copied, as on
      // the word list and the questions (P018-6): a hard sentence goes
      // into a translator, a step into a note next to the machine.
      body: SelectionArea(
        child: ContentWidth(
        readable: true,
        child: ListView(
          key: const ValueKey('timer_hulp'),
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, step) in S.timerHulpStappen.indexed)
                      Padding(
                        // Spacing standard (21 Nov 2026): 8 between the
                        // steps; the last one's 8 + 8 make the 16.
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NumberBadge(i + 1, size: 24),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(step,
                                    style: theme.textTheme.bodyLarge)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            for (final (label, text) in kinds)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeading(child: Text(label, style: theme.textTheme.titleMedium)),
                      const SizedBox(height: 4),
                      Text(text, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
            // What to check when the machine does not wait as expected
            // (internal notes).
            Card(
              key: const ValueKey('timer_let_op'),
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeading(
                        child: Text(S.timerLetOpKop,
                            style: theme.textTheme.titleMedium)),
                    const SizedBox(height: 4),
                    for (final line in [
                      S.timerLetOpStart,
                      S.timerLetOpMeteen,
                      S.timerLetOpUit,
                      S.timerLetOpSlot,
                      S.timerLetOpWasmiddel,
                      S.timerLetOpSchakelklok,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: WholeWords(
                            child: Text(line,
                                style: theme.textTheme.bodyLarge)),
                      ),
                  ],
                ),
              ),
            ),
            // c5pkg7 (concurrentie p6): what the manuals we read call it.
            if (timerBrandsEnabled) const TimerBrandList(),
            Text(
                timerBrandsEnabled ? S.timerHulpMerkNiet : S.timerHulpMerk,
                style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
      ),
    );
  }
}

/// The brands read, with chips to show one kind of machine only. The chips
/// filter this list and choose nothing in the app.
class TimerBrandList extends StatefulWidget {
  const TimerBrandList({super.key});

  @override
  State<TimerBrandList> createState() => _TimerBrandListState();
}

class _TimerBrandListState extends State<TimerBrandList> {
  TimerMachine? _only;
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = [
      for (final brand in timerBrandsFor(_query))
        if (timerBrandModels(brand)
            .any((e) => _only == null || e.appliance == _only))
          brand,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // Spacing standard (21 Nov 2026): a section title, 24
          // above (12 + the card's 12), its line 4 under it, then 8.
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Semantics(
            header: true,
            child: Text(S.timerMerkKop, style: theme.textTheme.titleMedium),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(S.timerMerkIntro, style: theme.textTheme.bodyMedium),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            key: const ValueKey('timer_zoek_merk'),
            controller: _search,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            enableSuggestions: false,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: InputDecoration(
              labelText: S.koppelZoekMerk,
              prefixIcon: const AppIcon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('timer_zoek_wis'),
                      tooltip:
                          MaterialLocalizations.of(context).clearButtonTooltip,
                      icon: const AppIcon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final m in <TimerMachine?>[null, ...timerMachines])
                ChoiceChip(
                  key: ValueKey('timer_soort_${m?.name ?? 'alle'}'),
                  label: Text(m == null ? S.timerMerkAlle : timerMachineName(m)),
                  selected: _only == m,
                  onSelected: (_) => setState(() => _only = m),
                ),
            ],
          ),
        ),
        // How many brands are left, read out as the user types.
        if (_query.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                  shown.isEmpty
                      ? S.koppelZoekGeen
                      : S.koppelZoekAantal(shown.length),
                  key: const ValueKey('timer_zoek_aantal'),
                  style: theme.textTheme.bodyMedium),
            ),
          ),
        if (shown.isNotEmpty)
        Card(
          key: const ValueKey('timer_merken'),
          margin: const EdgeInsets.only(bottom: 12),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final brand in shown)
                TimerBrandTile(brand: brand, only: _only),
            ],
          ),
        ),
      ],
    );
  }
}

/// The name of a kind of machine in the active language.
String timerMachineName(TimerMachine m) => switch (m) {
      TimerMachine.washer => S.wasmachine,
      TimerMachine.washerDryer => S.voorbeeldWasDroog,
      TimerMachine.dishwasher => S.vaatwasser,
      TimerMachine.dryer => S.wasdroger,
      TimerMachine.waterHeater => S.autoBoilerTitel(car: false, boiler: true),
      TimerMachine.airco => S.apparaatAirco,
      TimerMachine.car => S.autoBoilerTitel(car: true, boiler: false),
      TimerMachine.charger => S.koppelGroepLaadpaal,
      TimerMachine.poolPump => S.voorbeeldZwembadpomp,
      TimerMachine.dehumidifier => S.voorbeeldOntvochtiger,
      TimerMachine.riceCooker => S.apparaatRijstkoker,
      TimerMachine.slowCooker => S.voorbeeldSlowcooker,
      TimerMachine.breadMaker => S.voorbeeldBroodbakmachine,
    };

/// c5pkg7 (concurrentie p6): one brand, folded; open, per appliance and
/// model what its manual says and which choice of the timer question
/// matches. Text only: nothing is chosen or stored here.
class TimerBrandTile extends StatelessWidget {
  const TimerBrandTile({super.key, required this.brand, this.only});

  final String brand;

  /// Show only this kind of machine; null shows all.
  final TimerMachine? only;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
      key: ValueKey('timer_merk_$brand'),
      title: Text(brand, style: theme.textTheme.titleMedium),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        for (final e in timerBrandModels(brand))
          if (only == null || e.appliance == only)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    [
                      timerMachineName(e.appliance),
                      if (e.model != null) e.model!,
                    ].join(' · '),
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(timerBrandLines(e).join(S.zinTussen),
                    style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        Text(S.timerMerkBron, style: theme.textTheme.bodyMedium),
      ],
    ));
  }
}

/// The sentences for one model in the active language: the manual's name
/// for the button only in the manual's own language, then what the timer
/// counts and the matching choice in the app, then the steps and limits
/// the manual names.
///
/// Last come how to cancel, what a power cut does and what the manual
/// forbids. A known fault stands alone: that page says nothing else.
List<String> timerBrandLines(TimerBrandEntry e) {
  if (e.faultModels case final models?) return [S.timerMerkFout(models)];
  final (choice, meaning) = switch (e.kind) {
    TimerKind.readyIn => (S.timerKlaarOver, S.timerKlaarOverUitleg),
    TimerKind.startIn => (S.timerStartOver, S.timerStartOverUitleg),
    TimerKind.endTime => (S.timerEindtijd, S.timerEindtijdUitleg),
    TimerKind.none => (S.timerGeen, S.timerGeenUitleg),
  };
  return [
    if (appLanguage.value.languageCode == e.manualLanguage)
      S.timerMerkNaam(e.buttonName),
    if (e.clockWindow)
      S.timerMerkVenster
    else if (e.startClock)
      S.timerMerkVensterStart
    else if (e.startPlusHours)
      S.timerMerkVensterUren
    else ...[
      meaning,
      S.timerMerkKies(choice),
    ],
    if (e.stepMinutes == 10) S.timerMerkStap10,
    if (e.stepMinutes == 30) S.timerMerkStapHalf,
    if (e.stepMinutes == 60) S.timerMerkStapUur,
    if (e.stepMinutes case final m? when m > 60)
      S.timerMerkStapVan(S.halveUren(m)),
    if (e.halfHoursUpTo case final m?)
      S.timerMerkStapEerstHalf(S.halveUren(m), S.halveUren(60)),
    if (e.minHours != null) S.timerMerkMin(S.urenKort(e.minHours!)),
    if (e.maxHours != null) S.timerMerkMax(S.urenKort(e.maxHours!)),
    if (e.maxVaries) S.timerMerkMaxVerschilt,
    if (e.shortStartsNow) S.timerMerkTeKort,
    if (e.cancel case final c?)
      switch (c) {
        TimerCancel.switchOff => S.timerMerkStopUit,
        TimerCancel.pressToZero => S.timerMerkStopNul,
        TimerCancel.pauseThenZero => S.timerMerkStopPauze,
        TimerCancel.holdStart => S.timerMerkStopStart,
        TimerCancel.holdTimer => S.timerMerkStopTimer,
        TimerCancel.pressTimer => S.timerMerkStopKnop,
        TimerCancel.otherProgramme => S.timerMerkStopProgramma,
      },
    if (e.extraPressStarts) S.timerMerkStopMeteen,
    if (e.powerCut case final p?)
      switch (p) {
        TimerPowerCut.timerLost => S.timerMerkStroomWeg,
        TimerPowerCut.setClock => S.timerMerkStroomKlok,
        TimerPowerCut.clockKeeps => S.timerMerkStroomBlijft,
      },
    if (e.oneScheduleOnly) S.timerMerkEenSchema,
    if (e.unlockFirst) S.timerMerkSlotOpen,
    if (e.flapButton) S.timerMerkLaadklep,
    if (e.noTimerPlug) S.timerMerkGeenSchakelaar,
    // An hour written as an abbreviation ("3 t.") brings its own stop.
  ].map(oneStop).toList();
}

/// Opens [TimerHelpScreen].
Future<void> openTimerHelp(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const TimerHelpScreen()));
