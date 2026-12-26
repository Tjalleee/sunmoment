// The timer question before the first plan.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/appliance_spec.dart';
import '../../core/day_plan.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../calm_column.dart';
import '../setup_fields.dart';
import '../timer_help.dart';
import '../icon_scale.dart';
import '../app_icon.dart';
import '../whole_words.dart';
import 'ask_cards.dart' show noteTimersAnswered;
import '../choice_mark.dart';
import '../save_or_say.dart';
import '../announce.dart';
import '../theme.dart';

/// The one question before the first plan (review 6, §1.8 and §4.2,
/// R6-D1): which appliances, and which kind of timer each machine has.
/// While the appliances question is still open ([Settings.askAppliances])
/// both stand on this one card, with one button "Toon mijn plan"; later
/// only the timers.
///
/// Nothing is chosen beforehand (product decision, 12 November 2026): a
/// guessed "Klaar over … uur" gives a machine with a start delay a wrong
/// number. The answers are kept on the card and stored with the button;
/// until then the plan shows no timer settings. The first machine's
/// choices stand under each other with a line of explanation each; the
/// rest (the timer's steps, its longest time, the programme's length)
/// keeps its defaults and is asked in Settings.
class TimerQuestionCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const TimerQuestionCard(
      {super.key, required this.settings, required this.onChanged});

  @override
  State<TimerQuestionCard> createState() => _TimerQuestionCardState();
}

class _TimerQuestionCardState extends State<TimerQuestionCard> {
  Settings get s => widget.settings;

  /// The built-in appliances ticked on the card.
  late final Set<String> _ids = {
    for (final id in s.applianceIds)
      if (ApplianceSpec.isBuiltIn(id)) id,
  };

  /// The kind of timer chosen per machine; empty at first.
  final Map<ApplianceId, TimerKind> _kind = {};

  /// Kernflow B2: "Weet ik niet" chosen (stored as no timer, with a clock
  /// time as the act).
  final Set<ApplianceId> _unknown = {};

  void _pick(ApplianceId a, TimerKind k, {bool unknown = false}) =>
      setState(() {
        _kind[a] = k;
        unknown ? _unknown.add(a) : _unknown.remove(a);
      });

  /// R3-D (review 6, §4.5): the length of the program the user mostly
  /// runs, asked once here for the first machine (an eco program takes
  /// over three hours; the app counted with one length). Only what was
  /// changed is saved.
  final Map<ApplianceId, int> _program = {};

  /// "Vaatwasser heeft dezelfde timer" (as the washing machine). Core
  /// batch (P055-0): not ticked beforehand. The same brand has both kinds
  /// of timer, and a "start in" dishwasher set as "ready in" starts a whole
  /// program late. The dishwasher gets its own question; the same answer
  /// is still stored as "follows the washer".
  bool _dishSame = false;

  bool _has(ApplianceId a) => _ids.contains(a.id);

  /// The dishwasher follows the washing machine's answer.
  bool get _dishFollows => _has(ApplianceId.washer) && _dishSame;

  /// The machine whose question shows its choices in full.
  ApplianceId? get _lead =>
      ApplianceId.values.where(_has).firstOrNull;

  bool get _noAppliance => _ids.isEmpty && s.customAppliances.isEmpty;

  /// Every ticked machine has an answer.
  bool get _complete =>
      !_noAppliance &&
      ApplianceId.values.where(_has).every((a) =>
          _kind[a] != null ||
          (a == ApplianceId.dishwasher && _dishFollows));

  /// The button was tapped with a machine still without an answer.
  bool _missing = false;

  /// A second tap while saving does nothing (no double save and replan).
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    _busy = true;
    try {
      await _saveOnce();
    } finally {
      _busy = false;
    }
  }

  Future<void> _saveOnce() async {
    if (!_complete) {
      // Say what is missing instead of a dead button.
      setState(() => _missing = true);
      // Round 6 (AD12): and show which machine: its question can be far
      // above the button (three machines with their choices), and the
      // red line beside the button did not say which one. VoiceOver does
      // not read the live line reliably: said too.
      if (!_noAppliance) {
        announce(context, S.kiesEerstTimer, alsoShown: true);
        final open = ApplianceId.values.where((a) =>
            _has(a) &&
            _kind[a] == null &&
            !(a == ApplianceId.dishwasher && _dishFollows));
        final c = open.isEmpty ? null : _questionKeys[open.first]?.currentContext;
        if (c != null && c.mounted) {
          unawaited(Scrollable.ensureVisible(c,
              duration: SunMotion.of(c, SunMotion.medium),
              curve: SunMotion.move,
              alignment: 0.1));
        }
      }
      return;
    }
    for (final id in ApplianceSpec.builtInIds) {
      _ids.contains(id) ? s.applianceIds.add(id) : s.applianceIds.remove(id);
    }
    final washer = _has(ApplianceId.washer);
    if (washer) s.washerTimerKind = _kind[ApplianceId.washer]!;
    if (_has(ApplianceId.dishwasher)) {
      final k = _dishFollows ? s.washerTimerKind : _kind[ApplianceId.dishwasher]!;
      // The washer's timer until the user picks another.
      if (washer &&
          k == s.washerTimerKind &&
          s.dishwasherMaxAheadHours == null) {
        s.dishwasherTimerKind = null;
      } else {
        s.dishwasherTimerKind = k;
        s.dishwasherMaxAheadHours ??= s.timerMaxAheadHours;
      }
    }
    if (_has(ApplianceId.dryer)) {
      if (washer && s.dryerSameAsWasher) {
        s.dryerMaxAheadHours = s.timerMaxAheadHours;
      }
      s.dryerSameAsWasher = false;
      s.dryerTimerKind = _kind[ApplianceId.dryer]!;
    }
    for (final e in _program.entries) {
      if (!_has(e.key)) continue;
      switch (e.key) {
        case ApplianceId.washer:
          s.washerProgramMinutes = e.value;
        case ApplianceId.dishwasher:
          s.dishwasherProgramMinutes = e.value;
        case ApplianceId.dryer:
          s.dryerProgramMinutes = e.value;
      }
    }
    // Kernflow B2: "Weet ik niet" per machine; the dishwasher that
    // follows the washing machine follows its answer.
    for (final a in ApplianceId.values) {
      final unknown = _has(a) &&
          (_unknown.contains(a) ||
              (a == ApplianceId.dishwasher &&
                  _dishFollows &&
                  _unknown.contains(ApplianceId.washer)));
      unknown ? s.timerUnknownIds.add(a.id) : s.timerUnknownIds.remove(a.id);
    }
    s.timersConfirmed = true;
    s.openAsks.remove(Settings.askAppliances);
    // Round 6 (AD4): a phone that cannot store says so, with "Opnieuw";
    // the card stays (the answers on it), instead of an error nobody saw
    // and a plan that never came.
    if (!mounted) return;
    if (!await saveOrSay(context, s, where: 'timers.save', retry: _save)) {
      return;
    }
    if (!mounted) return;
    // c5pkg2: no second question card on the day of this answer.
    unawaited(noteTimersAnswered());
    widget.onChanged();
  }

  String _question(ApplianceId a) => switch (a) {
        ApplianceId.washer => S.timerVraag,
        ApplianceId.dishwasher => S.timerVraagVaatwasser,
        ApplianceId.dryer => S.timerVraagDroger,
      };

  /// Each machine's question, to bring the first one without an answer
  /// into view ([_saveOnce]).
  final Map<ApplianceId, GlobalKey> _questionKeys = {
    for (final a in ApplianceId.values) a: GlobalKey(),
  };

  /// The timer question of machine [a].
  Widget _timerOf(ApplianceId a) {
    final lead = a == _lead;
    final followable = a == ApplianceId.dishwasher && _has(ApplianceId.washer);
    return Padding(
      key: ValueKey('timer_${a.id}'),
      padding: const EdgeInsets.only(bottom: 16),
      child: CalmColumn(
        key: _questionKeys[a],
        stretch: false,
        children: [
          if (followable)
            CheckboxListTile(
              checkboxScaleFactor: ScaledControl.scaleOf(context),
              key: const ValueKey('timer_zelfde_vaatwasser'),
              contentPadding: EdgeInsets.zero,
              // Alignment round (30 Nov 2026): the box at the end, as the
              // machines' boxes above it, so the words start at the
              // card's text edge (the box in front put them 56 dp in).
              title: WholeWords(child: Text(S.zelfdeTimerVaatwasser)),
              value: _dishSame,
              onChanged: (v) => setState(() => _dishSame = v ?? false),
            ),
          // Core batch (P055-1): a dishwasher that follows the washer's
          // timer still has a program of its own.
          if (followable &&
              _dishSame &&
              _kind[ApplianceId.washer] != null)
            _programRow(a),
          if (!(followable && _dishSame)) ...[
            QuestionText(_question(a)),
            const SizedBox(height: 8),
            _KindChoices(
              applianceId: a.id,
              kind: _kind[a],
              unknown: _unknown.contains(a),
              // The explanations once, under the first machine.
              explained: lead,
              onKind: (k, {bool unknown = false}) =>
                  _pick(a, k, unknown: unknown),
            ),
            if (lead)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: startEdgeLink(),
                  key: const ValueKey('timer_hulp_knop'),
                  icon: const AppIcon(Icons.help_outline),
                  label: Text(S.timerHulpKnop),
                  onPressed: () => unawaited(openTimerHelp(context)),
                ),
              ),
            // R3-D (review 6, §4.5): once the kind of timer is known.
            // Core batch (P055-1): for every machine, not only the first:
            // the timer fixes one end of the run, the program the other.
            growSmooth(
                context,
                _kind[a] == null
                    ? const SizedBox(width: double.infinity)
                    : _programRow(a)),
          ],
        ],
      ),
    );
  }

  /// The program length of machine [a] ("Hoe lang duurt …"); the first
  /// machine's row keeps its old key.
  Widget _programRow(ApplianceId a) => KeyedSubtree(
        key: ValueKey(a == _lead
            ? 'timer_programma_duur'
            : 'timer_programma_duur_${a.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          // Verbeteringen E (E15): the eco line once, at the first
          // machine, not three times in a row.
          children: TimerFields.programRow(
              _program[a] ?? s.settingsOf(a).programMinutes,
              (m) => setState(() => _program[a] = m),
              ecoHint: a == _lead),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Still open: the appliances are asked here too.
    final withAppliances = s.openAsks.contains(Settings.askAppliances);
    return Card(
      key: const ValueKey('vraag_timers'),
      child: BigQuestions(
        child: Padding(
          // Button spacing (13 Dec 2026): 16 dp round the main button.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (withAppliances) ...[
                QuestionText(S.vraagApparatenTimer),
                for (final a in ApplianceId.values) ...[
                  ApplianceBox(
                    id: a.id,
                    value: _has(a),
                    onChanged: (v) => setState(
                        () => v ? _ids.add(a.id) : _ids.remove(a.id)),
                  ),
                  // Its questions open and close under the box.
                  growSmooth(
                      context,
                      _has(a)
                          ? _timerOf(a)
                          : const SizedBox(width: double.infinity)),
                ],
                // Read out when it appears, not only shown in red.
                if (_noAppliance)
                  Semantics(
                    liveRegion: true,
                    child: Text(S.kiesMinstensEen,
                        style: TextStyle(color: theme.colorScheme.error)),
                  ),
              ] else
                for (final a in ApplianceId.values)
                  if (_has(a)) growSmooth(context, _timerOf(a)),
              // The two side by side; under each other with large text.
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (_missing && !_complete && !_noAppliance)
                      Semantics(
                        liveRegion: true,
                        child: Text(S.kiesEerstTimer,
                            key: const ValueKey('timer_nog_kiezen'),
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: theme.colorScheme.error)),
                      ),
                    FilledButton(
                      key: const ValueKey('timers_opslaan'),
                      onPressed: _noAppliance ? null : _save,
                      child: Text(
                          withAppliances ? S.toonMijnPlan : S.opslaan),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The four kinds of timer and "Weet ik niet" (kernflow B2: apart from
/// "Geen timer"). [explained]: under each other, each with one line in
/// plain words (review 6, §4.2); else as chips.
class _KindChoices extends StatelessWidget {
  final String applianceId;
  final TimerKind? kind;
  final bool unknown;
  final bool explained;
  final void Function(TimerKind, {bool unknown}) onKind;
  const _KindChoices(
      {required this.applianceId,
      required this.kind,
      required this.unknown,
      required this.explained,
      required this.onKind});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choices = [
      (S.timerKlaarOver, S.timerKlaarOverUitleg, TimerKind.readyIn, false),
      (S.timerStartOver, S.timerStartOverUitleg, TimerKind.startIn, false),
      (S.timerEindtijd, S.timerEindtijdUitleg, TimerKind.endTime, false),
      (S.timerGeen, S.timerGeenUitleg, TimerKind.none, false),
      (S.tariefWeetNiet, S.timerWeetNietUitleg, TimerKind.none, true),
    ];
    bool on(TimerKind k, bool u) => kind == k && unknown == u;
    String keyOf(TimerKind k, bool u) =>
        'timer_${applianceId}_${u ? 'weetniet' : k.name}';
    if (!explained) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (label, _, k, u) in choices)
            ChoiceChip(
              key: ValueKey(keyOf(k, u)),
              // Read aloud without the quote marks and "…"; the chip
              // keeps its own button, state and tap action.
              label: Semantics(
                label: spokenLabel(label),
                excludeSemantics: true,
                child: ChipText(label),
              ),
              avatar: ChoiceMark(selected: on(k, u)),
              selected: on(k, u),
              onSelected: (_) => onKind(k, unknown: u),
            ),
        ],
      );
    }
    return Column(
      children: [
        for (final (label, why, k, u) in choices)
          Semantics(
            // One full stop: "Fertig in Std." already ends in one.
            label: '${spokenLabel(label).replaceFirst(RegExp(r'\.$'), '')}${S.zinPunt}${S.zinTussen}'
                '$why',
            inMutuallyExclusiveGroup: true,
            checked: on(k, u),
            button: true,
            onTap: () => onKind(k, unknown: u),
            excludeSemantics: true,
            child: ListTile(
              key: ValueKey(keyOf(k, u)),
              contentPadding: EdgeInsets.zero,
              leading: AppIcon(
                  on(k, u)
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: on(k, u)
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant),
              title: Text(label),
              subtitle: Text(why),
              onTap: () => onKind(k, unknown: u),
            ),
          ),
      ],
    );
  }
}
