import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kLongPressTimeout, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart'
    show
        attendedRunsEnabled,
        dryerAwayChoiceEnabled,
        newLookEnabled,
        readyByEnabled;
import '../core/appliance_spec.dart';
import '../core/day_plan.dart';
import '../core/place_clock.dart'
    show hhmm, placeNow, rtlText, stepTip, unitText;
import '../core/sun_gain.dart' show kDishwasherRunKwh, kWasherRunKwh;
import '../core/when_away.dart' show leaveAdvicePossible;
import '../data/savings.dart';
import '../data/settings.dart';
import '../data/world_currencies.dart';
import '../data/yield_log.dart' show YieldLog;
import '../l10n/strings.dart';
import 'calm_column.dart';
import 'announce.dart';
import 'appliance_icons.dart';
import 'contract_fields.dart' show BigChoice;
import 'icon_scale.dart';
import 'theme.dart';
import 'section_heading.dart';
import 'whole_words.dart';
import 'latin_digits.dart';
import 'app_icon.dart';
import 'stepped_slider.dart';
import 'choice_mark.dart';
import 'modal_motion.dart';
import 'timer_help.dart' show openTimerHelp;
import 'while_typing.dart';

/// Controls shared by onboarding and settings, so both always offer the
/// same choices.

/// A question above its choices: firm and in the text colour, so the
/// questions stand apart from the answers and the explanations.
class QuestionText extends StatelessWidget {
  final String text;
  const QuestionText(this.text, {super.key});

  /// Firm and as large as the answers under it, everywhere (review 6,
  /// §16.5, R3-E: "Heb je zonnepanelen?" was 14 sp above "Ja" in 16 sp).
  static TextStyle? styleOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface);
  }

  @override
  Widget build(BuildContext context) =>
      // Group Y (round 5): a heading for a screen reader, as it looks:
      // Settings asks some twenty questions and heading navigation found
      // none of them (only the groups), so "Welke timer heeft je
      // wasdroger?" could only be reached field by field.
      SectionHeading(
          // With large letters a long word ("Warmwasserspeicher,")
          // shrinks a little instead of breaking in two (review 7, fix
          // 20: the groups of Settings open fully there now).
          child: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? WholeWordsText(text, style: styleOf(context))
              : Text(text, style: styleOf(context)));
}

/// Around a question card on Today: there the question is the main thing
/// on the card, so [QuestionText] is bigger (titleMedium; UX review 3,
/// idea 3). The answers under it stay as they are.
class BigQuestions extends InheritedWidget {
  const BigQuestions({super.key, required super.child});

  @override
  bool updateShouldNotify(BigQuestions oldWidget) => false;
}

/// A chip's label. With large text on a narrow screen it wraps onto a
/// second line instead of shrinking back to a small size (the user chose
/// the large text).
class ChipText extends StatelessWidget {
  final String text;
  const ChipText(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      WholeWords(
          child: Text(text, textAlign: TextAlign.center, softWrap: true));
}

/// Review 6, §1.46 and §16.6 (R3-E): the answers to one question. Short
/// answers are chips next to each other; long ones (over 20 characters, or
/// four and more that do not fit a line or two) are tiles under each
/// other, which wrap onto two lines instead of shrinking or breaking
/// raggedly.
class Choices<T> extends StatelessWidget {
  final List<(String, T)> choices;
  final T? selected;
  final ValueChanged<T>? onSelected;

  /// Read aloud without quote marks and "…" ([spokenLabel]).
  final bool plainSpeech;
  const Choices(
      {super.key,
      required this.choices,
      required this.selected,
      required this.onSelected,
      this.plainSpeech = false});

  /// Whether [labels] go under each other as tiles.
  static bool asTiles(Iterable<String> labels) {
    final longest = labels.fold(0, (m, l) => _width(l) > m ? _width(l) : m);
    final total = labels.fold(0, (sum, l) => sum + _width(l));
    return longest > 20 || (labels.length >= 4 && total > 40);
  }

  /// P062-4: [l]'s width in Latin letters: an East Asian wide or
  /// full-width character (Hangul, CJK, kana, full-width forms) counts as
  /// two, so a Japanese answer wraps as a tile when an English one as wide
  /// would.
  static int _width(String l) => l.characters.fold(0, (s, c) {
        // Per letter as seen (a grapheme), so combining marks add nothing.
        final r = c.runes.first;
        final wide = r >= 0x1100 &&
            (r <= 0x115F ||
                (r >= 0x2E80 && r <= 0xA4CF) ||
                (r >= 0xAC00 && r <= 0xD7A3) ||
                (r >= 0xF900 && r <= 0xFAFF) ||
                (r >= 0xFE30 && r <= 0xFE4F) ||
                (r >= 0xFF00 && r <= 0xFF60) ||
                (r >= 0xFFE0 && r <= 0xFFE6));
        return s + (wide ? 2 : 1);
      });

  @override
  Widget build(BuildContext context) {
    if (asTiles([for (final (l, _) in choices) l])) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, v) in choices)
            BigChoice(
              label: label,
              spoken: plainSpeech ? spokenLabel(label) : null,
              compact: true,
              selected: selected == v,
              onTap: onSelected == null ? null : () => onSelected!(v),
            ),
        ],
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, v) in choices)
          ChoiceChip(
            label: plainSpeech
                ? Semantics(
                    label: spokenLabel(label),
                    excludeSemantics: true,
                    child: ChipText(label))
                : ChipText(label),
            avatar: ChoiceMark(selected: selected == v),
            // Animation round (implementer 4): fill and mark on one clock.
            chipAnimationStyle: chipMotion(context),
            selected: selected == v,
            onSelected: onSelected == null ? null : (_) => onSelected!(v),
          ),
      ],
    );
  }
}

/// Which questions of [TimerFields] show (review 5, §7, r5-f): all of
/// them; only "Welke timer?" ([kind]); or the rest ([details]: the steps,
/// the reach and the programme), which Settings folds under each
/// appliance's "Meer details".
enum TimerPart { all, kind, details }

/// Which timer an appliance has, and how far ahead it reaches.
class TimerFields extends StatelessWidget {
  final String question;
  final TimerKind kind;
  final int maxAheadHours;
  final ValueChanged<TimerKind> onKind;
  final ValueChanged<int> onMaxAhead;

  /// The steps a "ready in" / "start in" timer goes in, in minutes (30 or
  /// 60). Asked only for those timers, and only when [onStep] is given.
  final int? stepMinutes;
  final ValueChanged<int>? onStep;

  /// How long the program runs, in minutes, with the choices to offer.
  /// Asked only when [onProgram] is given.
  final int? programMinutes;
  final List<int> programChoices;
  final ValueChanged<int>? onProgram;

  final TimerPart part;

  /// Fixer 17 (r40): with [onUnknown], a fifth choice "Weet ik niet" as
  /// on Today's card (kernflow B2); [unknown]: that answer is stored
  /// ([TimerKind.none] plus [Settings.timerUnknownIds]), so it shows
  /// picked instead of "Geen timer".
  final bool unknown;
  final VoidCallback? onUnknown;

  const TimerFields({
    super.key,
    required this.question,
    required this.kind,
    required this.maxAheadHours,
    required this.onKind,
    required this.onMaxAhead,
    this.stepMinutes,
    this.onStep,
    this.programMinutes,
    this.programChoices = const [],
    this.onProgram,
    this.part = TimerPart.all,
    this.unknown = false,
    this.onUnknown,
  });

  /// One row of choice chips under a short question.
  static List<Widget> _chipRow<T>(String question, List<(String, T)> choices,
          T? selected, ValueChanged<T> onSelected) =>
      [
        const SizedBox(height: 16),
        QuestionText(question),
        const SizedBox(height: 8),
        Choices<T>(
            choices: choices, selected: selected, onSelected: onSelected),
      ];

  /// Fixer 14 (r37): as [Appliance.usableTimerKind], the reach is not
  /// longer than the programme (a "ready in" timer rounded to its step).
  bool get _reachTooShort {
    final program = programMinutes;
    if (program == null) return false;
    final reach = maxAheadHours * 60;
    final step = (stepMinutes ?? 30) < 1 ? 1 : (stepMinutes ?? 30);
    return switch (kind) {
      TimerKind.readyIn => (program + step - 1) ~/ step * step >= reach,
      TimerKind.endTime => program >= reach,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final details = part != TimerPart.kind;
    return CalmColumn(
      stretch: false,
      children: [
        if (part != TimerPart.details) ...[
        QuestionText(question),
        const SizedBox(height: 8),
        // Read aloud without the quote marks and "…".
        // The bool: "Weet ik niet" (fixer 17, r40).
        Choices<(TimerKind, bool)>(
          plainSpeech: true,
          choices: [
            (S.timerKlaarOver, (TimerKind.readyIn, false)),
            (S.timerStartOver, (TimerKind.startIn, false)),
            (S.timerEindtijd, (TimerKind.endTime, false)),
            (S.timerGeen, (TimerKind.none, false)),
            if (onUnknown != null) (S.tariefWeetNiet, (TimerKind.none, true)),
          ],
          selected: (kind, onUnknown != null && unknown),
          onSelected: (v) => v.$2 ? onUnknown!() : onKind(v.$1),
        ),
        ],
        // Only a timer that counts from now goes in steps.
        if (details &&
            onStep != null &&
            (kind == TimerKind.readyIn || kind == TimerKind.startIn)) ...[
          ..._chipRow(
              S.timerStapVraag,
              [for (final m in Settings.timerStepChoices) (S.halveUren(m), m)],
              stepMinutes,
              onStep!),
          // Many timers go in half hours for the first hours only: whole
          // hours can always be set on those.
          const SizedBox(height: 4),
          Text(S.timerStapHint(S.halveUren(60)),
              key: const ValueKey('timer_stap_hint'),
              style: Theme.of(context).textTheme.bodySmall),
        ],
        // Without a timer the reach does not matter.
        if (details && kind != TimerKind.none) ...[
          const SizedBox(height: 16),
          QuestionText(S.timerBereik),
          // A timer that counts hours: the highest number on its display.
          if (kind == TimerKind.readyIn || kind == TimerKind.startIn) ...[
            // Spacing standard (21 Nov 2026): 4 to the line under it.
            const SizedBox(height: 4),
            Text(S.timerBereikHint,
                style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // a25fix6 (appliances-3): 18 and 20 too, for the timers
              // of 19 and 20 hours (data/timer_brands.dart); never one
              // chosen for the user by brand (decision 15 Nov).
              // 8 and 10 too: timers that stop there would otherwise get
              // 9 or 12, more than they can take.
              for (final h in [3, 6, 8, 9, 10, 12, 18, 20, 24])
                ChoiceChip(
                  label: Text(
                    S.urenKort(h),
                    // Screen readers say the full word, not the letter h.
                    semanticsLabel: S.uren(Duration(hours: h)),
                  ),
                  avatar: ChoiceMark(selected: maxAheadHours == h),
                  selected: maxAheadHours == h,
                  onSelected: (_) => onMaxAhead(h),
                ),
            ],
          ),
          // Fixer 14 (r37): a reach not longer than the programme is no
          // timer for the plans (Appliance.usableTimerKind); say so.
          if (_reachTooShort) ...[
            const SizedBox(height: 8),
            Text(S.timerReiktTeKort,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
        if (details && onProgram != null && programChoices.isNotEmpty)
          ...programRow(programMinutes, onProgram!),
      ],
    );
  }

  /// "Hoe lang duurt het programma?": free, in quarters of an hour (r4-b2,
  /// review 4, #12: an eco program of 3½ hours), − value +.
  ///
  /// Verbeteringen E: [ecoHint] false leaves out the eco line (E15: the
  /// timer card asks it once, for its first machine). The line and its
  /// "3½ uur" chip show only below 3 hours (E16): a long programme is
  /// already set; the chip sets 3½ hours in one tap (E14), not six.
  static List<Widget> programRow(int? minutes, ValueChanged<int> onProgram,
      {bool ecoHint = true}) {
    final m = minutes ?? Appliance.washer.programDuration.inMinutes;
    return [
      const SizedBox(height: 16),
      QuestionText(S.programmaDuurVraag),
      // Review AW-01 (20 Dec 2026): the default is a normal programme; an eco
      // programme runs longer. Say so, so the user enters the display time.
      if (ecoHint && m < kEcoHintBelowMinutes) ...[
        const SizedBox(height: 4),
        Builder(
            builder: (context) => Text(S.programmaDuurEco,
                style: Theme.of(context).textTheme.bodySmall)),
        const SizedBox(height: 4),
        ActionChip(
          key: const ValueKey('programma_eco_chip'),
          label: Text(S.halveUren(kEcoProgramMinutes)),
          onPressed: () => onProgram(kEcoProgramMinutes),
        ),
      ],
      // Spacing standard (21 Nov 2026): 8 from a question to its answer.
      const SizedBox(height: 8),
      ValueStepper(
        key: const ValueKey('programma_duur'),
        // The calibrated default (112 minutes) reads as "2 uur".
        text: m % Settings.programStepMinutes == 0
            ? S.duurKort(m)
            : S.halveUren(m),
        // 4.8.1: in words for a screen reader, the shown (rounded) value.
        spokenText: S.duurVoluit(m % Settings.programStepMinutes == 0
            ? m
            : (m + 15) ~/ 30 * 30),
        // update 4 (a50 #37): the unit in the user's language.
        minusTip: '−${S.duurKort(15)}',
        plusTip: '+${S.duurKort(15)}',
        onMinus: m > Settings.minProgramMinutes
            ? () => onProgram(Settings.programStep(m, up: false))
            : null,
        onPlus: m < Settings.maxProgramMinutes
            ? () => onProgram(Settings.programStep(m, up: true))
            : null,
      ),
    ];
  }
}

/// Verbeteringen E (E14, E16): the eco line under the programme length
/// shows below this many minutes.
const kEcoHintBelowMinutes = 180;

/// E14: what the eco chip sets: 3½ hours, the middle of "3 tot 4 uur".
const kEcoProgramMinutes = 210;

/// The dishwasher's timer: the same as the washing machine's unless the user
/// says otherwise. Without a washing machine it is asked directly.
class DishwasherTimerFields extends StatelessWidget {
  final bool hasWasher;
  final TimerKind? kind;
  final int? maxAheadHours;
  final TimerKind washerKind;
  final int washerMaxAheadHours;
  final void Function(TimerKind? kind, int? maxAheadHours) onChanged;

  /// As in [TimerFields]; the programme length is asked also while the
  /// timer is the washer's (the step follows the washer then).
  final int? stepMinutes;
  final ValueChanged<int>? onStep;
  final int? programMinutes;
  final List<int> programChoices;
  final ValueChanged<int>? onProgram;
  final TimerPart part;

  /// As in [TimerFields] (fixer 17, r40).
  final bool unknown;
  final VoidCallback? onUnknown;

  const DishwasherTimerFields({
    super.key,
    required this.hasWasher,
    required this.kind,
    required this.maxAheadHours,
    required this.washerKind,
    required this.washerMaxAheadHours,
    required this.onChanged,
    this.stepMinutes,
    this.onStep,
    this.programMinutes,
    this.programChoices = const [],
    this.onProgram,
    this.part = TimerPart.all,
    this.unknown = false,
    this.onUnknown,
  });

  @override
  Widget build(BuildContext context) {
    final same = hasWasher && kind == null;
    return CalmColumn(
      stretch: false,
      children: [
        if (hasWasher && part != TimerPart.details)
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(S.zelfdeTimerVaatwasser),
            value: same,
            onChanged: (v) => v
                ? onChanged(null, null)
                : onChanged(washerKind, washerMaxAheadHours),
          ),
        if (!same)
          TimerFields(
            question: S.timerVraagVaatwasser,
            kind: kind ?? washerKind,
            maxAheadHours: maxAheadHours ?? washerMaxAheadHours,
            onKind: (k) => onChanged(k, maxAheadHours ?? washerMaxAheadHours),
            onMaxAhead: (h) => onChanged(kind ?? washerKind, h),
            stepMinutes: stepMinutes,
            onStep: onStep,
            programMinutes: programMinutes,
            programChoices: programChoices,
            onProgram: onProgram,
            part: part,
            unknown: unknown,
            onUnknown: onUnknown,
          )
        else if (part != TimerPart.kind &&
            onProgram != null &&
            programChoices.isNotEmpty)
          ...TimerFields.programRow(programMinutes, onProgram!),
      ],
    );
  }
}

/// The dryer's timer. By default it has none (the app gives a clock time);
/// with a washing machine it can simply use the same timer.
class DryerTimerFields extends StatelessWidget {
  final bool hasWasher;
  final bool sameAsWasher;
  final TimerKind kind;
  final int maxAheadHours;
  final void Function(bool same, TimerKind kind, int maxAheadHours) onChanged;

  /// As in [TimerFields]; the programme length is asked also while the
  /// timer is the washer's (the step follows the washer then).
  final int? stepMinutes;
  final ValueChanged<int>? onStep;
  final int? programMinutes;
  final List<int> programChoices;
  final ValueChanged<int>? onProgram;
  final TimerPart part;

  /// As in [TimerFields] (fixer 17, r40).
  final bool unknown;
  final VoidCallback? onUnknown;

  const DryerTimerFields({
    super.key,
    required this.hasWasher,
    required this.sameAsWasher,
    required this.kind,
    required this.maxAheadHours,
    required this.onChanged,
    this.stepMinutes,
    this.onStep,
    this.programMinutes,
    this.programChoices = const [],
    this.onProgram,
    this.part = TimerPart.all,
    this.unknown = false,
    this.onUnknown,
  });

  @override
  Widget build(BuildContext context) {
    final same = hasWasher && sameAsWasher;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasWasher && part != TimerPart.details)
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: WholeWordsText(S.zelfdeTimerDroger),
            value: same,
            onChanged: (v) => onChanged(v, kind, maxAheadHours),
          ),
        if (!same)
          TimerFields(
            question: S.timerVraagDroger,
            kind: kind,
            maxAheadHours: maxAheadHours,
            onKind: (k) => onChanged(false, k, maxAheadHours),
            onMaxAhead: (h) => onChanged(false, kind, h),
            stepMinutes: stepMinutes,
            onStep: onStep,
            programMinutes: programMinutes,
            programChoices: programChoices,
            onProgram: onProgram,
            part: part,
            unknown: unknown,
            onUnknown: onUnknown,
          )
        else if (part != TimerPart.kind &&
            onProgram != null &&
            programChoices.isNotEmpty)
          ...TimerFields.programRow(programMinutes, onProgram!),
      ],
    );
  }
}


/// A checkbox for one of the built-in appliances (setup and settings).
class ApplianceBox extends StatelessWidget {
  final String id;
  final bool value;
  final ValueChanged<bool> onChanged;
  const ApplianceBox(
      {super.key,
      required this.id,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        // Review 6, §14.3 (R3-E): the box grows with large text.
        checkboxScaleFactor: ScaledControl.scaleOf(context),
        title: WholeWords(child: Text(S.applianceName(id))),
        value: value,
        onChanged: (v) => onChanged(v!),
      );
}

/// The timer questions for the chosen appliances of [s]: the washing
/// machine, the dishwasher and the dryer. One form for the card on Today
/// and for Settings. [set] applies a change and stores it. Each appliance
/// shows the step the planner really uses ([Settings.dishwasherTimerStep],
/// [Settings.dryerTimerStep]).
///
/// [gap] goes before each appliance's questions; before the washing
/// machine's only with [leadingGap] (in Settings it follows the boxes).
///
/// With [foldDetails] (Settings; review 5, §7, r5-f) only "Welke timer?"
/// shows under each name; the steps, the reach, the programme, the kWh
/// per run and the dryer's kind sit under that appliance's own "Meer
/// details" (key `'details_<id>'`), closed.
class ApplianceTimerFields extends StatelessWidget {
  final Settings s;
  final Future<void> Function(void Function() change) set;
  final double gap;
  final bool leadingGap;
  final bool foldDetails;

  /// c5pkg6 (concurrentie p3-A): "Alleen als er iemand thuis is" under
  /// the washing machine's and the dishwasher's timer, when given
  /// (Settings only, never the start: decision of 8 November) and
  /// [attendedRunsEnabled]. Called with the appliance and the new value.
  final void Function(String id, bool on)? onAttended;

  /// "Mag hij aan als er niemand thuis is?" in place of [onAttended]'s
  /// switch for the dishwasher without a timer, when given (Settings
  /// only). Called with the appliance and the answer.
  final void Function(String id, bool yes)? onAway;

  /// A-15 (cluster gamma, [readyByEnabled]): "Klaar vóór …" under each
  /// appliance's timer, when given (Settings only). Called with the
  /// appliance and the minutes after midnight, or null to clear it.
  final void Function(String id, int? minutes)? onReadyBy;
  const ApplianceTimerFields(
      {super.key,
      required this.s,
      required this.set,
      this.gap = 24,
      this.leadingGap = true,
      this.foldDetails = false,
      this.onAttended,
      this.onAway,
      this.onReadyBy});

  @override
  Widget build(BuildContext context) {
    final ids = s.applianceIds;
    final washer = ids.contains(ApplianceId.washer.id);
    // Fixer 17 (r39): the help under the first machine, as on Today.
    final lead =
        ApplianceId.values.where((a) => ids.contains(a.id)).firstOrNull;
    // Fixer 17 (r43): the switch comes and goes with the timer, so the
    // rows under it slide instead of jumping (not with less motion: a
    // zero-length AnimatedSize asserts).
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Widget sized(Widget? child) {
      final c = child ?? const SizedBox(width: double.infinity);
      return still
          ? c
          : AnimatedSize(
              duration: kExpandDuration,
              curve: kExpandCurve,
              alignment: Alignment.topCenter,
              child: c,
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in ApplianceId.values)
          if (ids.contains(a.id)) ...[
            if (a != ApplianceId.washer || leadingGap) SizedBox(height: gap),
            ApplianceHeading(a.id),
            if (!foldDetails)
              ..._fields(a, washer, TimerPart.all)
            else ...[
              ..._fields(a, washer, TimerPart.kind),
              if (a == lead)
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
              sized(_attendedSwitch(context, a) ?? _awayQuestion(context, a)),
              ?_readyByTile(context, a),
              const SizedBox(height: 4),
              MoreDetailsTile(
                key: ValueKey('details_${a.id}'),
                spoken: _ofAppliance(a, S.meerDetails),
                subtitle: _detailsSummary(a),
                children: _fields(a, washer, TimerPart.details),
              ),
            ],
          ],
      ],
    );
  }

  /// Three appliances have the same rows: a screen reader that lands on
  /// one hears whose it is, and the time picker says it to everyone.
  static String _ofAppliance(ApplianceId a, String words) =>
      S.veld(S.applianceName(a.id), words);

  /// c5pkg6 (p3-A): the switch "Alleen als er iemand thuis is", with what
  /// it does in its subtitle and the safety advice ([S.brandveilig])
  /// under it. Only for the washing machine and the dishwasher with a
  /// timer: without one the machine already waits for someone to switch
  /// it on. Off by default ([Settings.attendedOnly] empty).
  Widget? _attendedSwitch(BuildContext context, ApplianceId a) {
    final set = onAttended;
    // Review round 3: the dryer too, with [dryerAwayChoiceEnabled]; on
    // by default for it ([Settings.dryerMayRunAway]).
    final dryer = a == ApplianceId.dryer && dryerAwayChoiceEnabled;
    if (set == null ||
        !attendedRunsEnabled ||
        !(dryer || Settings.attendedChoices.contains(a.id))) {
      return null;
    }
    // The timer the plans really use (u2plan, D14: a reach shorter than
    // the program is a start by hand).
    final kind = s
        .toAppliances()
        .where((x) => x.id == a.id)
        .firstOrNull
        ?.timerKind;
    if (kind == null || kind == TimerKind.none) return null;
    final on = dryer ? !s.dryerMayRunAway : s.attendedOnly.contains(a.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          key: ValueKey('alleen_thuis_${a.id}'),
          contentPadding: EdgeInsets.zero,
          title: Text(S.thuisAlleenTitel,
              semanticsLabel: _ofAppliance(a, S.thuisAlleenTitel)),
          subtitle: WholeWords(child: Text(on ? S.thuisAlleenAan : S.thuisAlleenUit)),
          value: on,
          onChanged: (v) => set(a.id, v),
        ),
        Text(S.brandveilig,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }

  /// The question Today asks once ([AwayQuestion]), here to change the
  /// answer: only without a timer, where [leaveStarts] can use it.
  Widget? _awayQuestion(BuildContext context, ApplianceId a) {
    final set = onAway;
    if (set == null || !Settings.awayChoices.contains(a.id)) return null;
    final timer = s
        .toAppliances()
        .any((x) => x.id == a.id && x.timerKind != TimerKind.none);
    if (timer ||
        (s.awayAnswer(a.id) == null && !leaveAdvicePossible(s, placeNow()))) {
      return null;
    }
    return Column(
      key: ValueKey('weg_vraag_${a.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        QuestionText(S.eigenWegVraag),
        const SizedBox(height: 8),
        Choices<bool>(
          choices: [(S.ja, true), (S.nee, false)],
          selected: s.awayAnswer(a.id),
          onSelected: (yes) => set(a.id, yes),
        ),
        const SizedBox(height: 4),
        Text(S.brandveilig,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }

  /// A-15 (cluster gamma, [readyByEnabled]): "Klaar vóór …": one row with
  /// the time (or "Geen vaste tijd"), a tap opens the time picker, a
  /// cross clears it. Null without [onReadyBy] or with the switch off.
  Widget? _readyByTile(BuildContext context, ApplianceId a) {
    final set = onReadyBy;
    if (set == null || !readyByEnabled) return null;
    final m = s.readyBy[a.id];
    return ListTile(
      key: ValueKey('klaar_voor_${a.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(S.klaarVoor,
          semanticsLabel: _ofAppliance(a, S.klaarVoor)),
      subtitle: Text(m == null
          ? '${S.klaarVoorGeen} · ${S.klaarVoorUitleg}'
          : hhmm(DateTime(2000, 1, 1, m ~/ 60, m % 60))),
      trailing: m == null
          ? const AppIcon(Icons.schedule)
          : IconButton(
              key: ValueKey('klaar_voor_weg_${a.id}'),
              // Weghalen in context, as the date clear in epsilon_fields
              // does; not the empty state's label.
              tooltip: S.veld(S.weghalen, S.klaarVoor),
              icon: AppIcon(Icons.close,
                  semanticLabel: S.applianceName(a.id)),
              onPressed: () => set(a.id, null),
            ),
      onTap: () async {
        final t = await showStillTimePicker(
          context: context,
          initialTime: m == null
              ? const TimeOfDay(hour: 18, minute: 0)
              : TimeOfDay(hour: m ~/ 60, minute: m % 60),
          // Batch UI (P011-2) opened the fields to type in with large text;
          // GROUP-AP: now the dial, also with large text: the SDK's fields to
          // type in have a fixed height and cut off "OK" from 130 % text
          // (35-509 px over); the fields stay one tap away.
          helpText: _ofAppliance(a, S.klaarVoor),
        );
        if (t == null) return;
        set(a.id, t.hour * 60 + t.minute);
      },
    );
  }

  /// Under "Meer details" while it is closed: how long the programme
  /// runs and the kWh per run ("2 uur · 0,90 kWh").
  String _detailsSummary(ApplianceId a) {
    final (minutes, kwh) = switch (a) {
      ApplianceId.washer => (
          s.washerProgramMinutes,
          s.washerRunKwh ?? kWasherRunKwh
        ),
      ApplianceId.dishwasher => (
          s.dishwasherProgramMinutes,
          s.dishwasherRunKwh ?? kDishwasherRunKwh
        ),
      ApplianceId.dryer => (
          s.dryerProgramMinutes,
          s.dryerRunKwh ??
              double.parse(condenserDryerKwh(s.dryerProgramMinutes)
                  .toStringAsFixed(2))
        ),
    };
    return [
      minutes % Settings.programStepMinutes == 0
          ? S.duurKort(minutes)
          : S.halveUren(minutes),
      S.withKwh(S.decimal(kwh, digits: 2)),
    ].join(' · ');
  }

  /// Fixer 17 (r40): "Weet ik niet" is stored for [a] ([kind] none and
  /// its id in [Settings.timerUnknownIds]).
  bool _unknown(ApplianceId a, TimerKind? kind) =>
      kind == TimerKind.none && s.timerUnknownIds.contains(a.id);

  /// Fixer 17 (r40): "Weet ik niet" for [a] on or off, as Today's card
  /// stores it (kernflow B2); a dishwasher that follows the washing
  /// machine follows its answer.
  void _markUnknown(ApplianceId a, bool unknown) {
    final follows = a == ApplianceId.washer &&
        s.dishwasherTimerKind == null &&
        s.applianceIds.contains(ApplianceId.dishwasher.id);
    // The dryer with "Zelfde timer" follows it too.
    final dryer = a == ApplianceId.washer &&
        s.dryerSameAsWasher &&
        s.applianceIds.contains(ApplianceId.dryer.id);
    for (final id in [
      a.id,
      if (follows) ApplianceId.dishwasher.id,
      if (dryer) ApplianceId.dryer.id,
    ]) {
      unknown ? s.timerUnknownIds.add(id) : s.timerUnknownIds.remove(id);
    }
  }

  /// The questions of one appliance under its heading, or a [part] of
  /// them; the kWh per run (and the dryer's kind) belong to the details.
  /// A new built-in appliance gets its case here (the compiler asks for
  /// it); without settings of its own: `const []`.
  List<Widget> _fields(ApplianceId a, bool washer, TimerPart part) {
    final kwh = part != TimerPart.kind;
    return switch (a) {
        ApplianceId.washer => [
            TimerFields(
              part: part,
              question: S.timerVraag,
              kind: s.washerTimerKind,
              maxAheadHours: s.timerMaxAheadHours,
              onKind: (k) => set(() {
                s.washerTimerKind = k;
                _markUnknown(ApplianceId.washer, false);
              }),
              unknown: _unknown(ApplianceId.washer, s.washerTimerKind),
              onUnknown: () => set(() {
                s.washerTimerKind = TimerKind.none;
                _markUnknown(ApplianceId.washer, true);
              }),
              // update 4 (#13): the reach is now the user's own.
              onMaxAhead: (h) => set(() {
                s.timerMaxAheadHours = h;
                s.timerReachConfirmed = true;
              }),
              stepMinutes: s.washerTimerStepMinutes,
              onStep: (m) => set(() => s.washerTimerStepMinutes = m),
              programMinutes: s.washerProgramMinutes,
              programChoices: Settings.washerProgramChoices,
              onProgram: (m) => set(() => s.washerProgramMinutes = m),
            ),
            if (kwh)
            RunKwhField(
              key: const ValueKey('kwh_wasmachine'),
              value: s.washerRunKwh,
              standard: kWasherRunKwh,
              onChanged: (k) => set(() => s.washerRunKwh = k),
            ),
          ],
        ApplianceId.dishwasher => [
            DishwasherTimerFields(
              part: part,
              hasWasher: washer,
              kind: s.dishwasherTimerKind,
              maxAheadHours: s.dishwasherMaxAheadHours,
              washerKind: s.washerTimerKind,
              washerMaxAheadHours: s.timerMaxAheadHours,
              onChanged: (k, h) => set(() {
                // update 4 (#13): a reach chip keeps the kind.
                // a25fix6 (appliances-2): with a washer, a call before
                // the dishwasher had a kind of its own is the switch
                // "Zelfde timer" going off, not a chip.
                if (h != null &&
                    (s.dishwasherTimerKind != null || !washer) &&
                    h != s.dishwasherMaxAheadHours &&
                    k == (s.dishwasherTimerKind ?? s.washerTimerKind)) {
                  s.timerReachConfirmed = true;
                }
                s.dishwasherTimerKind = k;
                s.dishwasherMaxAheadHours = h;
                // Fixer 17 (r40): following the washer, its answer.
                _markUnknown(
                    ApplianceId.dishwasher,
                    k == null &&
                        _unknown(ApplianceId.washer, s.washerTimerKind));
              }),
              unknown: _unknown(
                  ApplianceId.dishwasher, s.dishwasherTimerKind),
              onUnknown: () => set(() {
                s.dishwasherMaxAheadHours ??= s.timerMaxAheadHours;
                s.dishwasherTimerKind = TimerKind.none;
                _markUnknown(ApplianceId.dishwasher, true);
              }),
              stepMinutes: s.dishwasherTimerStep,
              onStep: (m) => set(() => s.dishwasherTimerStepMinutes = m),
              programMinutes: s.dishwasherProgramMinutes,
              programChoices: Settings.dishwasherProgramChoices,
              onProgram: (m) => set(() => s.dishwasherProgramMinutes = m),
            ),
            if (kwh)
            RunKwhField(
              key: const ValueKey('kwh_vaatwasser'),
              value: s.dishwasherRunKwh,
              standard: kDishwasherRunKwh,
              onChanged: (k) => set(() => s.dishwasherRunKwh = k),
            ),
          ],
        ApplianceId.dryer => [
            DryerTimerFields(
              part: part,
              hasWasher: washer,
              sameAsWasher: s.dryerSameAsWasher,
              kind: s.dryerTimerKind,
              maxAheadHours: s.dryerMaxAheadHours,
              onChanged: (same, k, h) => set(() {
                // update 4 (#13): a reach chip keeps the kind.
                if (!same &&
                    h != s.dryerMaxAheadHours &&
                    k == s.dryerTimerKind) {
                  s.timerReachConfirmed = true;
                }
                s.dryerSameAsWasher = same;
                s.dryerTimerKind = k;
                s.dryerMaxAheadHours = h;
                _markUnknown(ApplianceId.dryer,
                    same && _unknown(ApplianceId.washer, s.washerTimerKind));
              }),
              unknown: _unknown(ApplianceId.dryer, s.dryerTimerKind),
              onUnknown: () => set(() {
                s.dryerSameAsWasher = false;
                s.dryerTimerKind = TimerKind.none;
                _markUnknown(ApplianceId.dryer, true);
              }),
              stepMinutes: s.dryerTimerStep,
              onStep: (m) => set(() => s.dryerTimerStepMinutes = m),
              programMinutes: s.dryerProgramMinutes,
              programChoices: Settings.dryerProgramChoices,
              onProgram: (m) => set(() => s.dryerProgramMinutes = m),
            ),
            if (kwh)
            DryerKwhFields(
              value: s.dryerRunKwh,
              programMinutes: s.dryerProgramMinutes,
              onChanged: (k) => set(() => s.dryerRunKwh = k),
            ),
          ],
      };
  }
}

/// "Meer details" inside a Settings group: closed, a line under it with
/// what is set, the questions when opened (as the roof's details). No
/// lines above and below while open.
class MoreDetailsTile extends StatelessWidget {
  final String? subtitle;

  /// The title for a screen reader, where several such tiles stand on one
  /// screen; null: as shown.
  final String? spoken;
  final List<Widget> children;
  const MoreDetailsTile(
      {super.key, this.subtitle, this.spoken, required this.children});

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(S.meerDetails,
              semanticsLabel: spoken,
              style: Theme.of(context).textTheme.titleSmall),
          subtitle: subtitle == null ? null : Text(subtitle!),
          children: children,
        )),
      );
}

/// "Hoeveel stroom gebruikt één beurt?" (r4-b2, review 4, #12): − kWh +,
/// in steps of 0.05 kWh, with the app's own figure ([standard]) as the
/// hint. Null: the app's own figure.
class RunKwhField extends StatelessWidget {
  final double? value;
  final double standard;
  final ValueChanged<double?> onChanged;
  final double step;
  const RunKwhField(
      {super.key,
      required this.value,
      required this.standard,
      required this.onChanged,
      this.step = 0.05});

  @override
  Widget build(BuildContext context) {
    final v = value ?? standard;
    double next(bool up) {
      final n = ((v / step).round() + (up ? 1 : -1)) * step;
      final r = double.parse(n.toStringAsFixed(2))
          .clamp(Settings.minRunKwh, Settings.maxRunKwh)
          .toDouble();
      // Back on the app's own figure: as if never changed.
      return (r - standard).abs() < 1e-9 ? standard : r;
    }

    void set(double k) =>
        onChanged((k - standard).abs() < 1e-9 ? null : k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        QuestionText(S.kwhPerBeurtVraag),
        // Spacing standard (21 Nov 2026): 8 from a question to its answer.
        const SizedBox(height: 8),
        ValueStepper(
          // A normal space: at 200% the stepper may put the unit on its own line
          // (r6_d2), which beats breaking "kWh".
          text: unitText('${S.decimal(v, digits: 2)} kWh'),
          minusTip: '−${S.withKwh(S.decimal(step, digits: 2))}',
          plusTip: '+${S.withKwh(S.decimal(step, digits: 2))}',
          onMinus: v > Settings.minRunKwh + 1e-9 ? () => set(next(false)) : null,
          onPlus: v < Settings.maxRunKwh - 1e-9 ? () => set(next(true)) : null,
          hint: S.kwhStandaard(S.withKwh(S.decimal(standard, digits: 2))),
        ),
      ],
    );
  }
}

/// The dryer: which kind (condenser: the app's own 0.8 kW for its whole
/// program; heat pump: [Settings.heatPumpDryerKwh], an estimate said as
/// one), then the kWh per run to adjust ([RunKwhField]).
class DryerKwhFields extends StatelessWidget {
  final double? value;
  final int programMinutes;
  final ValueChanged<double?> onChanged;
  const DryerKwhFields(
      {super.key,
      required this.value,
      required this.programMinutes,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // The condenser or vented dryer: as the app always counted it, or as
    // the label counts it (GROUP-L, angle 120, [condenserDryerKwh]).
    final condenser = condenserDryerKwh(programMinutes);
    final heatPump = value != null &&
        (value! - Settings.heatPumpDryerKwh).abs() < 1e-9;
    final theme = Theme.of(context);
    return CalmColumn(
      children: [
        const SizedBox(height: 16),
        QuestionText(S.drogerSoortVraag),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const ValueKey('droger_condens'),
              label: ChipText(S.drogerCondens),
              avatar: ChoiceMark(selected: value == null),
              selected: value == null,
              onSelected: (_) => onChanged(null),
            ),
            ChoiceChip(
              key: const ValueKey('droger_warmtepomp'),
              label: ChipText(S.drogerWarmtepomp),
              avatar: ChoiceMark(selected: heatPump),
              selected: heatPump,
              onSelected: (_) => onChanged(Settings.heatPumpDryerKwh),
            ),
          ],
        ),
        if (heatPump) ...[
          const SizedBox(height: 8),
          Text(
              S.drogerWarmtepompSchatting(
                  S.withKwh(S.decimal(Settings.heatPumpDryerKwh, digits: 1))),
              key: const ValueKey('droger_schatting'),
              style: theme.textTheme.bodySmall),
        ],
        RunKwhField(
          key: const ValueKey('kwh_wasdroger'),
          value: value,
          standard: double.parse(condenser.toStringAsFixed(2)),
          step: 0.1,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// A field's name above the field, not in its border: there a long name
/// is cut off at large text ("Terugleververgoeding …"; r4-b2, review 4,
/// #24). Read aloud together with the field.
class LabelAbove extends StatelessWidget {
  final String label;
  final Widget child;

  /// Group Y (round 5): the unit at the end of the field ("€/kWh"), said
  /// with the name. As a node of its own it was read last, after the line
  /// under the field ("Staat op je jaarafrekening.", €/kWh): out of
  /// context and back up the screen. The field then hides its own unit
  /// from the screen reader.
  final String? unit;
  const LabelAbove(
      {super.key, required this.label, required this.child, this.unit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // One node with the name, the field inside it (a merge with a text
    // field's own node is not allowed).
    return Semantics(
      container: true,
      label: unit == null ? label : '$label${S.listSeparator}$unit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // Refinement 2026-11: on the field's own edge, as every
            // question above it (it stood 4 dp in, on no line).
            padding: const EdgeInsetsDirectional.only(bottom: 4),
            child: ExcludeSemantics(
              child: WholeWords(
                  child: Text(label,
                      style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant))),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// P015-2 (open findings, 30 Nov 2026): a field whose label is a whole
/// question. A floating label is one line, so with large text (above
/// 130%) it is cut off; then the label stands above the field
/// ([LabelAbove]) and [builder] gets null for its labelText. At normal
/// sizes the field keeps its own label, as before.
class LabelAboveWhenLarge extends StatelessWidget {
  final String label;
  final Widget Function(String? labelText) builder;

  /// What the page or the dialog keeps free beside the field, both sides
  /// together.
  final double margins;
  const LabelAboveWhenLarge(
      {super.key,
      required this.label,
      required this.builder,
      this.margins = 32});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) <= 1.3 && _fits(context)) {
      return builder(label);
    }
    return LabelAbove(label: label, child: builder(null));
  }

  /// Whether [label] fits on the field's one line: the screen (or the
  /// column, at most 640) less the margins of the page and the field and
  /// some room for a unit. A long question on a small phone was cut off
  /// at the normal text size too.
  bool _fits(BuildContext context) {
    final room = math.min(MediaQuery.sizeOf(context).width, 640.0) - margins - 56;
    final words = TextPainter(
      text: TextSpan(
          text: label,
          style: asShown(
              context,
              DefaultTextStyle.of(context)
                  .style
                  .merge(Theme.of(context).textTheme.bodyLarge))),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = words.width;
    words.dispose();
    return width <= room;
  }
}

/// The line under a field, in whole words: under a field that shares its
/// row with an (i), a long word broke at 200 % ("Löytyy vuosil/laskustasi").
Widget? _fieldHelp(BuildContext context, String? text) => text == null
    ? null
    : WholeWords(
        child: Text(text,
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)));

/// A unit at the end of a text field, always in view (a suffixText shows
/// only once something is typed): "kWh", "€/kWh". Use it as the field's
/// suffixIcon, with `suffixIconConstraints` of zero.
class UnitSuffix extends StatelessWidget {
  final String unit;
  const UnitSuffix(this.unit, {super.key});

  // Group Y (round 5): not read on its own (after the line under the
  // field, back up the screen); [LabelAbove.unit] says it with the name.
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 12),
        child: ExcludeSemantics(
          child: Text(unit,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
      );
}

/// A short instruction of a reason and an act ("Nog te ver weg voor je
/// timer. Stel hem in vanaf 13:00."): only the act (the last sentence) in
/// [actStyle], the reason in [style] (r4-b2, review 4, #24: four bold
/// lines at large text). One sentence: all of it is the act.
class ActionText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextStyle? actStyle;
  const ActionText(this.text, {super.key, this.style, this.actStyle});

  /// Where the last sentence of [text] starts, or 0 for one sentence. A
  /// sentence ends on . ! ? ؟ followed by a space, or on 。 (Japanese);
  /// "13.00" (a Danish clock time) is no end.
  static int actStart(String text) {
    final t = text.trimRight();
    var at = 0;
    for (var i = 0; i < t.length - 1; i++) {
      final c = t[i];
      final next = t[i + 1];
      if ((c == '。') ||
          ('.!?؟'.contains(c) && (next == ' ' || next == '\u00A0'))) {
        var j = i + 1;
        while (j < t.length && (t[j] == ' ' || t[j] == '\u00A0')) {
          j++;
        }
        if (j < t.length) at = j;
      }
    }
    return at;
  }

  @override
  Widget build(BuildContext context) {
    final at = actStart(text);
    if (at == 0) return Text(text, style: actStyle);
    return WholeWords(child: Text.rich(
      TextSpan(children: [
        TextSpan(text: text.substring(0, at), style: style),
        TextSpan(text: text.substring(at), style: actStyle),
      ]),
    ));
  }
}

/// The name of an appliance above its timer questions, so every question
/// below it ("how long does the programme take?") is clearly about it.
class ApplianceHeading extends StatelessWidget {
  final String id;
  const ApplianceHeading(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            // Aesthetic round (16 Nov): grows with large text.
            AppIcon(applianceIcon(id),
                size: scaledIconSize(context, 22),
                color: SunColors.of(context).sunText),
            const SizedBox(width: 8),
            Expanded(
              child: WholeWords(child: Text(S.applianceName(id),
                  style: theme.textTheme.titleMedium)),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the plug-in set's micro-inverter may deliver: chips in watts, up
/// to the country's limit ([Settings.plugInWattChoices]). One value for all
/// plug-in panels.
class PlugInWattsChips extends StatelessWidget {
  /// The cap in use now ([Settings.plugInCapWatts]).
  final int watts;

  /// The highest choice: the country's limit.
  final int maxWatts;

  /// P025-0: the set must stay below [maxWatts] (Austria): the top chip
  /// then reads "onder 800 W", as the rule says ([Settings.plugInLimitBelow]).
  final bool below;
  final ValueChanged<int> onChanged;
  const PlugInWattsChips(
      {super.key,
      required this.watts,
      required this.maxWatts,
      this.below = false,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuestionText(S.omvormerVraag),
        Text(S.omvormerUitleg, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in Settings.plugInWattChoices(maxWatts))
              ChoiceChip(
                label: Text(below && w == maxWatts
                    ? S.stekkerOnderWatt(w)
                    : '$w\u00A0W'),
                avatar: ChoiceMark(selected: watts == w),
                selected: watts == w,
                onSelected: (_) => onChanged(w),
              ),
          ],
        ),
      ],
    );
  }
}

class RoofTypeChips extends StatelessWidget {
  final double tiltDeg;
  final ValueChanged<double> onChanged;

  /// Plug-in panels: asked as how they hang, with an upright choice (a
  /// balcony railing).
  final bool plugIn;

  /// The question above the chips; "Soort dak" when null.
  final String? question;
  const RoofTypeChips(
      {super.key,
      required this.tiltDeg,
      required this.onChanged,
      this.plugIn = false,
      this.question});

  /// Panels lying (almost) flat on a flat roof (r4-m2, owner 9 Nov):
  /// "Plat liggend (± 0–5°)", counted at 3°.
  static const lyingFlatTiltDeg = 3.0;

  /// A flat roof with panels on low frames: "Plat (± 12°)", also each
  /// side of an east-west setup ([RoofPartsEditor]).
  static const flatTiltDeg = 12.0;

  /// Whether [tiltDeg] is one of the flat choices (0–15°).
  static bool isFlat(double tiltDeg) => tiltDeg <= 15;

  @override
  Widget build(BuildContext context) {
    return CalmColumn(
      stretch: false,
      children: [
        QuestionText(question ?? (plugIn ? S.stekkerStand : S.soortDak)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, tilt) in [
              if (plugIn || tiltDeg == RoofPart.uprightTiltDeg)
                (S.dakRechtop, RoofPart.uprightTiltDeg),
              (S.dakSteil, 45.0),
              (S.dakSchuin, 35.0),
              (S.dakPlat, flatTiltDeg),
              if (!plugIn) (S.dakPlatLiggend, lyingFlatTiltDeg),
              // A slope set elsewhere (a shared file, an older version):
              // shown as it is and chosen, so one chip always reads as
              // the answer.
              if (!{35.0, flatTiltDeg, 45.0, RoofPart.uprightTiltDeg}
                      .contains(tiltDeg) &&
                  (plugIn || tiltDeg != lyingFlatTiltDeg))
                (Strings.degrees(tiltDeg.round()), tiltDeg),
            ])
              ChoiceChip(
                label: ChipText(label),
                avatar: ChoiceMark(selected: tiltDeg == tilt),
                selected: tiltDeg == tilt,
                onSelected: (_) => onChanged(tilt),
              ),
          ],
        ),
        // R5-B (user test): "Plat" and "Plat liggend" in one line each.
        if (!plugIn) ...[
          const SizedBox(height: 8),
          Text(S.dakPlatUitleg,
              key: const ValueKey('dak_plat_uitleg'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}

/// The second roof side, shown while "two sides" is on: which way it faces
/// (opposite the first unless chosen) and how the panels are split.
class SecondSideFields extends StatelessWidget {
  /// The first side's direction and the total number of panels.
  final double azimuthDeg;
  final int panels;

  /// The second side as the settings resolve it.
  final double side2AzimuthDeg;
  final int side2Panels;

  /// Null when the chosen direction is simply opposite the first side, so
  /// it keeps following the first side.
  final ValueChanged<double?> onAzimuth2;
  final ValueChanged<int> onPanels2;

  /// When the user lets go of the split slider (the settings screen saves
  /// then).
  final VoidCallback? onPanels2End;

  const SecondSideFields({
    super.key,
    required this.azimuthDeg,
    required this.panels,
    required this.side2AzimuthDeg,
    required this.side2Panels,
    required this.onAzimuth2,
    required this.onPanels2,
    this.onPanels2End,
  });

  @override
  Widget build(BuildContext context) {
    final first = Strings.compassIndex(azimuthDeg);
    final second = Strings.compassIndex(side2AzimuthDeg);
    final opposite = (azimuthDeg + 180) % 360;
    return CalmColumn(
      stretch: false,
      children: [
        QuestionText(S.tweedeKant),
        const SizedBox(height: 8),
        CompassPicker(
          selected: second,
          // Both sides the same way is one side.
          disabled: first,
          onSelected: (i) {
            final a = Strings.azimuthOfIndex(i);
            onAzimuth2(a == opposite ? null : a);
          },
        ),
        if (panels >= 2) ...[
          const SizedBox(height: 16),
          QuestionText(S.verdelingVraag),
          // Two panels can only be split one way: no slider then.
          // Group K (angle 102, gloves): − and + move one panel.
          if (panels >= 3)
            SteppedSlider(
              id: 'verdeling',
              value: (panels - side2Panels).toDouble(),
              min: 1,
              max: panels - 1.0,
              divisions: panels - 2,
              label: '${S.compassLong[first]} ${panels - side2Panels}',
              minusTip: '${S.compassLong[first]} −1',
              plusTip: '${S.compassLong[first]} +1',
              semanticFormatterCallback: (v) => S.verdeling(
                  S.compassLong[first], v.round(),
                  S.compassLong[second], panels - v.round()),
              onChanged: (v) => onPanels2(panels - v.round()),
              onChangeEnd:
                  onPanels2End == null ? null : (_) => onPanels2End!(),
            ),
          Text(S.verdeling(S.compassLong[first], panels - side2Panels,
              S.compassLong[second], side2Panels)),
        ],
      ],
    );
  }
}

/// Where the panels are. One question in the setup and in Settings.
enum PanelPlace { roof, roofAndPlugIn, plugInOnly }

/// "Waar liggen je panelen?": on the roof, the roof with plug-in panels
/// next to it ([RoofPart.plugIn]), or only plug-in panels
/// ([Settings.plugInSolar]).
class PanelPlaceChips extends StatelessWidget {
  final PanelPlace place;
  final ValueChanged<PanelPlace> onChanged;

  /// The country's plug-in limit for the ⓘ; [general] where it differs by
  /// country.
  final int maxWatts;
  final bool general;

  /// False where a plug-in set may not use a plug (Denmark): the ⓘ says
  /// so instead of a limit ([Settings.plugInByPlug]).
  final bool byPlug;

  /// Masterplan batch 4: the set must stay below [maxWatts] (Austria):
  /// the ⓘ says "less than" ([Settings.plugInLimitBelow]).
  final bool below;

  /// Fixer 58 (review 146): from [maxWatts] the set is registered, not
  /// forbidden (Flanders): the ⓘ names that step ([Settings.plugInRegister]).
  final bool register;

  /// Hides "roof + plug-in panels" where it cannot be set (the setup) and
  /// greys it out when the roof has no room for one more part.
  final bool offerRoofAndPlugIn;
  final bool roofAndPlugInEnabled;

  const PanelPlaceChips({
    super.key,
    required this.place,
    required this.onChanged,
    required this.maxWatts,
    this.general = false,
    this.byPlug = true,
    this.below = false,
    this.register = false,
    this.offerRoofAndPlugIn = true,
    this.roofAndPlugInEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuestionWithInfo(
          question: S.waarPanelen,
          infoTitle: S.infoStekkerTitel,
          info: !byPlug
              ? '${S.infoStekker(maxWatts, general: true)}\n\n'
                  '${S.stekkerAlleenVast}'
              : below && !general
                  ? '${S.infoStekker(maxWatts, general: true)}\n\n'
                      '${register ? S.stekkerAanmeldenVanaf(maxWatts) : S.stekkerMinderDan(maxWatts)}'
                  : S.infoStekker(maxWatts, general: general),
          style: QuestionText.styleOf(context),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, p) in [
              (S.panelenOpDak, PanelPlace.roof),
              if (offerRoofAndPlugIn)
                (S.panelenDakStekker, PanelPlace.roofAndPlugIn),
              (S.alleenStekker, PanelPlace.plugInOnly),
            ])
              ChoiceChip(
                label: ChipText(label),
                avatar: ChoiceMark(selected: place == p),
                selected: place == p,
                onSelected: p == PanelPlace.roofAndPlugIn &&
                        !roofAndPlugInEnabled &&
                        place != p
                    ? null
                    : (_) => onChanged(p),
              ),
          ],
        ),
      ],
    );
  }
}

/// The number of panels: the value between − and +, a slider under it for
/// big jumps. [onChangeEnd] after a tap or when the slider is let go.
class PanelCountField extends StatelessWidget {
  final int panels;
  final ValueChanged<int> onChanged;
  final VoidCallback? onChangeEnd;

  /// The slider under the value, for big jumps; not in Settings (review
  /// 6, §12.2: there − and + only).
  final bool slider;
  const PanelCountField(
      {super.key,
      required this.panels,
      required this.onChanged,
      this.onChangeEnd,
      this.slider = true});

  void _step(int n) {
    onChanged(n);
    onChangeEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueStepper(
          text: S.panelenAantal(panels),
          // Review 6, §14.7 (R3-E): not "−1" and "+1" for a screen
          // reader.
          minusTip: S.paneelMinder,
          plusTip: S.paneelMeer,
          onMinus: panels > 1 ? () => _step(panels - 1) : null,
          onPlus: panels < Settings.maxPanels ? () => _step(panels + 1) : null,
        ),
        if (slider)
        Slider(
          value: panels.toDouble().clamp(1, Settings.maxPanels.toDouble()),
          min: 1,
          max: Settings.maxPanels.toDouble(),
          divisions: Settings.maxPanels - 1,
          semanticFormatterCallback: (v) => S.panelenAantal(v.round()),
          onChanged: (v) => onChanged(v.round()),
          onChangeEnd: onChangeEnd == null ? null : (_) => onChangeEnd!(),
        ),
      ],
    );
  }
}

/// The extended roof setup: up to [Settings.maxRoofParts] parts, each with
/// its own direction, roof type and number of panels. Plug-in panels next
/// to the roof are the part marked [RoofPart.plugIn]: it comes and goes
/// with [PanelPlaceChips], so it has no remove button here.
class RoofPartsEditor extends StatelessWidget {
  final List<RoofPart> parts;
  final ValueChanged<List<RoofPart>> onChanged;

  /// After each finished change: a tap, or letting go of a panel slider
  /// (the settings screen saves then, not on every slider step).
  final VoidCallback? onChangeEnd;

  /// Only plug-in panels ([Settings.plugInSolar]): the parts are "Deel 1",
  /// "Deel 2", asked as how they hang.
  final bool plugInOnly;

  /// Whether another part can be added (panels in more than one direction).
  final bool canAdd;

  /// Which way a new part faces: towards the sun at noon, so south in the
  /// north and north in the south ([Settings.equatorAzimuthDeg]).
  final double newPartAzimuthDeg;

  const RoofPartsEditor({
    super.key,
    required this.parts,
    required this.onChanged,
    this.onChangeEnd,
    this.plugInOnly = false,
    this.canAdd = true,
    this.newPartAzimuthDeg = 180,
  });

  void _change(List<RoofPart> next, {bool done = true}) {
    onChanged(next);
    if (done) onChangeEnd?.call();
  }

  /// Whether part [i] of [parts] can become an east-west setup
  /// ([eastWest]): a flat roof part, not facing east or west yet, with
  /// panels for both sides and room for one more part.
  static bool splitsEastWest(List<RoofPart> parts, int i) {
    final p = parts[i];
    return !p.plugIn &&
        RoofTypeChips.isFlat(p.tiltDeg) &&
        p.azimuthDeg != 90 &&
        p.azimuthDeg != 270 &&
        p.panels >= 2 &&
        parts.length < Settings.maxRoofParts;
  }

  /// Part [i] of [parts] as two parts on low frames ([RoofTypeChips
  /// .flatTiltDeg]), one to the east and one to the west, its panels
  /// split between them (the east gets the odd one).
  static List<RoofPart> eastWest(List<RoofPart> parts, int i) {
    final p = parts[i];
    final west = p.panels ~/ 2;
    return [...parts]..replaceRange(i, i + 1, [
        RoofPart(
            azimuthDeg: 90,
            tiltDeg: RoofTypeChips.flatTiltDeg,
            panels: p.panels - west),
        RoofPart(
            azimuthDeg: 270,
            tiltDeg: RoofTypeChips.flatTiltDeg,
            panels: west),
      ]);
  }

  void _set(int i, RoofPart p, {bool done = true}) =>
      _change([...parts]..[i] = p, done: done);

  String _title(int i, int no, int roofCount) {
    if (parts[i].plugIn) return S.stekkerDeel;
    if (plugInOnly) return S.deel(no);
    return roofCount == 1 ? S.dakEnkel : S.dakvlak(no);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roofCount = parts.where((p) => !p.plugIn).length;
    // A new part goes before the plug-in panels: they stay last.
    final firstPlugIn = parts.indexWhere((p) => p.plugIn);
    var no = 0;
    final titles = [
      for (var i = 0; i < parts.length; i++)
        _title(i, parts[i].plugIn ? no : ++no, roofCount),
    ];
    return CalmColumn(
      stretch: false,
      children: [
        for (var i = 0; i < parts.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SunRadii.m),
                side: BorderSide(color: theme.colorScheme.outlineVariant)),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(titles[i],
                              style: theme.textTheme.titleMedium),
                        ),
                        if (!parts[i].plugIn && roofCount > 1)
                          IconButton(
                            icon: const AppIcon(Icons.delete_outline),
                            // Names the surface for screen readers.
                            tooltip: S.veld(S.dakvlakWeghalen, titles[i]),
                            onPressed: () =>
                                _change([...parts]..removeAt(i)),
                          ),
                      ],
                    ),
                  ),
                  QuestionText(S.richting),
                  const SizedBox(height: 8),
                  CompassPicker(
                    selected: Strings.compassIndex(parts[i].azimuthDeg),
                    onSelected: (k) => _set(
                        i,
                        parts[i]
                            .copyWith(azimuthDeg: Strings.azimuthOfIndex(k))),
                  ),
                  const SizedBox(height: 16),
                  RoofTypeChips(
                    tiltDeg: parts[i].tiltDeg,
                    plugIn: parts[i].plugIn || plugInOnly,
                    onChanged: (t) => _set(i, parts[i].copyWith(tiltDeg: t)),
                  ),
                  // r4-m2 (owner 9 Nov): a flat roof often has its panels
                  // on low frames to the east and the west: two parts.
                  if (splitsEastWest(parts, i))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 8),
                      child: TextButton.icon(
                        icon: const AppIcon(Icons.call_split),
                        label: Text(S.dakOostWest),
                        onPressed: () => _change(eastWest(parts, i)),
                      ),
                    ),
                  const SizedBox(height: 16),
                  QuestionText(S.aantalPanelen),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    // Batch UI (P012-0): − and + only (review 6, §12.2);
                    // this editor is used in Settings only.
                    child: PanelCountField(
                      slider: false,
                      panels: parts[i].panels,
                      onChanged: (n) => _set(
                          i, parts[i].copyWith(panels: n),
                          done: false),
                      onChangeEnd: onChangeEnd,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (canAdd && parts.length < Settings.maxRoofParts)
          OutlinedButton.icon(
            icon: const AppIcon(Icons.add),
            label: Text(S.dakvlakToevoegen),
            onPressed: () => _change([...parts]..insert(
                firstPlugIn < 0 ? parts.length : firstPlugIn,
                RoofPart(
                    azimuthDeg: newPartAzimuthDeg,
                    tiltDeg: plugInOnly
                        ? RoofPart.uprightTiltDeg
                        : Settings.defaultTiltDeg,
                    panels: plugInOnly ? 2 : 4))),
          ),
      ],
    );
  }
}

class BatteryChips extends StatelessWidget {
  final BatteryKind battery;
  final ValueChanged<BatteryKind> onChanged;
  const BatteryChips(
      {super.key, required this.battery, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QuestionWithInfo(
          question: S.batterijVraag,
          infoTitle: S.infoBatterijTitel,
          info: S.infoBatterij,
          style: QuestionText.styleOf(context),
        ),
        // Spacing standard (21 Nov 2026): the (i) row is 48 high; 4 more
        // so a question of two lines does not touch its chips.
        const SizedBox(height: 4),
        // "No" excludes the others; a home and a plug-in battery can go
        // together.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(S.batterijNee),
              avatar: ChoiceMark(selected: battery == BatteryKind.none),
              selected: battery == BatteryKind.none,
              onSelected: (_) => onChanged(BatteryKind.none),
            ),
            FilterChip(
              label: Text(S.batterijThuis),
              avatar: ChoiceMark(selected: battery.hasHome, multi: true),
              selected: battery.hasHome,
              onSelected: (v) => onChanged(
                  BatteryKind.of(home: v, plug: battery.hasPlug)),
            ),
            FilterChip(
              label: WholeWords(child: Text(S.batterijStekker)),
              avatar: ChoiceMark(selected: battery.hasPlug, multi: true),
              selected: battery.hasPlug,
              onSelected: (v) => onChanged(
                  BatteryKind.of(home: battery.hasHome, plug: v)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(S.batterijStekkerUitleg,
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// r4-m2 (review 4, #35): "Warmtepomp voor verwarming", and about how
/// many kW it draws in the daytime in winter: an estimate with (i). The
/// plans take it off the sun ([Settings.heatPumpKw]). [kw] null: none.
///
/// r5-a (review 5, §6.3): three answers, "Weet ik niet" first and the
/// default ([kw] null, [none] false); "Nee" ([none]); "Ja" with the kW.
/// "Weet ik niet" and "Nee" both plan without one.
class HeatPumpFields extends StatefulWidget {
  final double? kw;
  final bool none;
  final void Function(double? kw, {required bool none}) onChanged;
  const HeatPumpFields(
      {super.key, required this.kw, this.none = false, required this.onChanged});

  /// Where the value starts when switched on, and its step, kW.
  static const startKw = 1.0, stepKw = 0.5;

  @override
  State<HeatPumpFields> createState() => _HeatPumpFieldsState();
}

class _HeatPumpFieldsState extends State<HeatPumpFields> {
  static const startKw = HeatPumpFields.startKw,
      stepKw = HeatPumpFields.stepKw;

  bool get none => widget.none;
  void Function(double? kw, {required bool none}) get onChanged =>
      widget.onChanged;

  /// The power before "Nee" or "Weet ik niet" was tapped: "Ja" again
  /// brings it back, not [startKw].
  double? _before;

  @override
  Widget build(BuildContext context) {
    final v = widget.kw;
    if (v != null) _before = v;
    final step = '${S.decimalShort(stepKw)}\u00A0kW';
    Widget chip(String key, String label, bool selected, VoidCallback on) =>
        ChoiceChip(
          key: ValueKey('warmtepomp_$key'),
          label: ChipText(label),
          avatar: ChoiceMark(selected: selected),
          selected: selected,
          onSelected: (_) => on(),
        );
    return CalmColumn(
      stretch: false,
      children: [
        QuestionWithInfo(
            question: S.warmtepompVraag,
            infoTitle: S.warmtepompVraag,
            // R3-C (review 6, §8.6): by the day's temperature, said as
            // the app's own assumption.
            info: '${S.warmtepompInfo}\n\n${S.warmtepompTemperatuur}',
            style: QuestionText.styleOf(context)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // BACKLOG-UI (review 6, §12.13, kNewLook): one order
            // everywhere, "Ja · Nee · Weet ik niet".
            if (!newLookEnabled)
              chip('weet_niet', S.tariefWeetNiet, v == null && !none,
                  () => onChanged(null, none: false)),
            if (!newLookEnabled)
              chip('nee', S.nee, v == null && none,
                  () => onChanged(null, none: true)),
            chip('ja', S.ja, v != null,
                () => onChanged(v ?? _before ?? startKw, none: false)),
            if (newLookEnabled) ...[
              chip('nee', S.nee, v == null && none,
                  () => onChanged(null, none: true)),
              chip('weet_niet', S.tariefWeetNiet, v == null && !none,
                  () => onChanged(null, none: false)),
            ],
          ],
        ),
        if (v != null) ...[
          const SizedBox(height: 8),
          ValueStepper(
            text: S.warmtepompKw(S.decimalShort(v)),
            minusTip: '−$step',
            plusTip: '+$step',
            onMinus: v > Settings.minHeatPumpKw
                ? () => onChanged(v - stepKw, none: false)
                : null,
            onPlus: v < Settings.maxHeatPumpKw
                ? () => onChanged(v + stepKw, none: false)
                : null,
          ),
        ],
      ],
    );
  }
}

/// A question with a small ⓘ next to it that explains why it is asked and
/// what the answer changes.
class QuestionWithInfo extends StatelessWidget {
  final String question;
  final String infoTitle;
  final String info;
  final TextStyle? style;
  const QuestionWithInfo(
      {super.key,
      required this.question,
      required this.infoTitle,
      required this.info,
      this.style});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Group Y (round 5): a heading, as [QuestionText].
        Expanded(child: SectionHeading(child: WholeWords(child: Text(question, style: style)))),
        InfoButton(title: infoTitle, body: info),
      ],
    );
  }
}

/// ⓘ that opens a short explanation.
class InfoButton extends StatelessWidget {
  final String title;
  final String body;
  const InfoButton({super.key, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    // u2a11y (audit 100, dim 89): spoken as "Uitleg: <field>", not the
    // field's name a second time; the tooltip on screen stays the name.
    // u2fix: the Tooltip's own excludeFromSemantics (a theme's left the
    // tooltip without its message for finders and tools).
    return Tooltip(
      message: title,
      excludeFromSemantics: true,
      child: IconButton(
      icon: Semantics(
          label: S.infoOver(title), child: const AppIcon(Icons.info_outline)),
      onPressed: () => showDialog<void>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (context) => AlertDialog.adaptive(
          scrollable: true,
          title: WholeWords(child: Text(title)),
          content: FirstThenMore(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.begrepen),
            ),
          ],
        ),
      ),
    ));
  }
}

/// A long explanation (review 14 #13): its first paragraph, the rest
/// behind "Zo rekenen we". A short one, or one without paragraphs, as it
/// is.
class FirstThenMore extends StatelessWidget {
  final String text;
  const FirstThenMore(this.text, {super.key});

  /// Longer than this (characters) and with a paragraph break: folded.
  static const foldFrom = 400;

  @override
  Widget build(BuildContext context) {
    final cut = text.indexOf('\n\n');
    if (text.length <= foldFrom || cut < 0) return Text(text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text.substring(0, cut)),
        FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
          key: const ValueKey('uitleg_meer'),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          shape: const Border(),
          collapsedShape: const Border(),
          expandedAlignment: AlignmentDirectional.centerStart,
          title: Text(S.zoRekenenWe),
          children: [Text(text.substring(cut + 2))],
        )),
      ],
    );
  }
}

/// Last year's yield in kWh from what the user typed, or null. '3.500' and
/// '3,500' are thousands (as written in NL/DE), not 3.5; anything below
/// 100 kWh a year is never a real yield and is ignored.
double? parseYearlyKwh(String text) {
  final v = yearlyKwhNumber(text);
  // GROUP-V (angle 212): "1e999" pasted in read as infinity, which the
  // settings could not store; nothing above [maxYearlyKwh] is a roof.
  return v != null && v >= 100 && v <= maxYearlyKwh ? v : null;
}

/// Group S (round 4): what [parseYearlyKwh] reads in [text] before its
/// range, so a field can tell "no number" from "a number outside the
/// range" ([yearlyKwhError]). Only digits and marks: "1e3" pasted in is no
/// number (it read as 1000).
double? yearlyKwhNumber(String text) {
  // P024-4: "3'500" and "3’500 kWh" (the Swiss way, and as inverter
  // portals paste it) too; a trailing "kWh" as [parseDayKwh] allows.
  final t = text
      .replaceAll(RegExp('kwh', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s'), '');
  final grouped = RegExp("^\\d{1,3}([.,'\u2019]\\d{3})+\$").hasMatch(t);
  // Review: thousands and decimals together ("3.512,4", "3,512.4",
  // "3'512.4"): the last mark is the decimal one, the others group.
  final both = RegExp(
          "^\\d{1,3}(([.'\u2019]\\d{3})+,|([,'\u2019]\\d{3})+\\.)\\d+\$")
      .hasMatch(t);
  final cut = t.lastIndexOf(RegExp('[.,]'));
  final plain = both
      ? '${t.substring(0, cut).replaceAll(RegExp("[.,'\u2019]"), '')}'
          '.${t.substring(cut + 1)}'
      : grouped
          ? t.replaceAll(RegExp("[.,'\u2019]"), '')
          : t.replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$|^\.\d+$').hasMatch(plain)) return null;
  final v = double.tryParse(plain);
  return v != null && v.isFinite ? v : null;
}

/// A yield entered that cannot come from [kwp] of panels: more than
/// [maxKwhPerKwp] or less than [minKwhPerKwp] a year per kWp. Most often a
/// zero too many or too few (3500 typed as 35000); only a hint, the
/// number still counts. Null kWp (no panels yet): never.
bool yearlyKwhLooksOff(double? kwh, double? kwp) {
  if (kwh == null || kwp == null || kwp <= 0) return false;
  final perKwp = kwh / kwp;
  return perKwp > maxKwhPerKwp || perKwp < minKwhPerKwp;
}

/// Bounds for [yearlyKwhLooksOff], wide on purpose: a kWp gives its kW
/// only in full sun (1000 W/m2), and no place on earth gets more than
/// about 3000 kWh/m2 of sun a year, so above that a typo is certain;
/// below 100 even a much shaded roof seldom ends up.
const maxKwhPerKwp = 3000.0, minKwhPerKwp = 100.0;

/// The most a year's yield can be when entered: far above what the
/// largest roof the settings allow can give.
const maxYearlyKwh = 1000000.0;

/// Group S (round 4): what is wrong with a yearly kWh as typed, or null
/// when it counts or the field is empty. A number outside 100 ..
/// [maxYearlyKwh] says its range; before, "50" heard "Vul het hele getal
/// in", which it already was.
String? yearlyKwhError(String text) {
  if (text.trim().isEmpty || parseYearlyKwh(text) != null) return null;
  if (yearlyKwhNumber(text) == null) return S.jaarOpbrengstFout;
  return S.detailBereik(
      '100', S.groupThousands(maxYearlyKwh.round().toString()), 'kWh');
}

/// A day's yield as typed: "12,5", "12.5" or "12,5 kWh"; "850 Wh" is
/// 0.85 kWh. Null when it is not a number from 0 to [max] kWh (200).
double? parseDayKwh(String text, {double max = YieldLog.maxDayKwh}) {
  var t = text.replaceAll(RegExp(r'\s'), '').toLowerCase();
  // "850 Wh" (no k): watt-hours, as some inverter apps show a day.
  var scale = 1.0;
  if (t.endsWith('kwh')) {
    t = t.substring(0, t.length - 3);
  } else if (t.endsWith('wh')) {
    t = t.substring(0, t.length - 2);
    scale = 1000;
    // "1.250 Wh" / "1,250 Wh": a thousands mark, not a decimal one (no
    // inverter shows a fraction of a watt-hour).
    if (RegExp(r'^\d{1,3}[.,]\d{3}$').hasMatch(t)) {
      t = t.replaceAll(RegExp('[.,]'), '');
    }
  }
  final n = double.tryParse(t.replaceAll(',', '.'));
  final v = n == null ? null : n / scale;
  return v != null && v >= 0 && v <= max ? v : null;
}

/// The currency in a price field's unit ("€/kWh"): the symbol where only
/// this currency has it (€, ₹), else the code ("\$" is also the Australian
/// and Mexican one, "kr" four crowns). Update 2 (u2settings, low of dim
/// 58): the Swiss franc as its code, as every amount writes it ("CHF
/// 0.27" in Switzerland, P024-1; [Strings.money]); before, the own tariff said "Fr./kWh" beside
/// "CHF/kWh" on the contract. One rule for both fields.
/// P061-0: a unit without digits ("€/kWh", "₪/kWh") as one left-to-right
/// isolate in Arabic and Hebrew, so it never reads "kWh/₪" ([ltrIsolate]
/// only wraps text with digits); unchanged in the other languages.
String unitLtr(String s) => rtlText ? '\u2066$s\u2069' : s;

String priceUnitOf(String currency) {
  if (currency == 'CHF') return currency;
  final symbol = currencySymbols[currency];
  final unique = symbol != null &&
      currencySymbols.values.where((v) => v == symbol).length == 1;
  return unique ? symbol : currency;
}

/// Last year's yield: a short label that fits, the full question below it.
class YearlyYieldField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  /// GROUP-N (angle 134): the number shown was entered for other panels
  /// than the ones set now and does not count; the hint says so.
  final bool otherPanels;

  /// Update 2 (u2settings, D89): entered at another place (a move): the
  /// hint says that instead.
  final bool otherPlace;

  /// The panels' kWp now, for the hint when the number cannot come from
  /// them ([yearlyKwhLooksOff]); null: no such hint.
  final double? kwp;
  const YearlyYieldField(
      {super.key,
      required this.controller,
      this.onChanged,
      this.otherPanels = false,
      this.otherPlace = false,
      this.kwp});

  @override
  Widget build(BuildContext context) {
    return WhileTyping(
        builder: (context, typing) => ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final number = yearlyKwhNumber(value.text);
        final error = typing && number != null && number < 100
            ? null
            : yearlyKwhError(value.text);
        final bad = yearlyKwhError(value.text) != null;
        final odd = !bad && yearlyKwhLooksOff(parseYearlyKwh(value.text), kwp);
        // The name above the box and the unit always in view (review 5,
        // §3.2, r5-f), as the price fields.
        return LabelAbove(
          label: S.jaarOpbrengstKort,
          unit: 'kWh',
          child: TextField(
            textInputAction: TextInputAction.done,
            // The number pad has no return key on iOS, and Flutter does not
            // close the keyboard on a tap beside a field on phones: do so here.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: const [latinDigitsFormatter],
            onChanged: onChanged,
            decoration: InputDecoration(
              helperText: odd
                  ? S.jaarOpbrengstVreemd
                  : otherPanels && value.text.trim().isNotEmpty
                  ? otherPlace
                      ? S.jaarOpbrengstAnderePlek
                      : S.jaarOpbrengstAnderePanelen
                  : S.jaarOpbrengst,
              // Enough for the whole question at the largest system font.
              errorText: error,
              suffixIcon: UnitSuffix('kWh'),
              suffixIconConstraints:
                  const BoxConstraints(minWidth: 0, minHeight: 0),
            ),
          ),
        );
      },
    ));
  }
}

/// The two amounts of the own tariff: what a kWh costs and what an
/// exported one brings, in [currency] per kWh, and where asked a third:
/// the feed-in costs ([exportCost]). All optional; a value that is no
/// believable amount per kWh gets an error and is not used.
class TariffFields extends StatelessWidget {
  final TextEditingController price;
  final TextEditingController export;
  final String currency;
  final VoidCallback? onChanged;

  /// The feed-in costs per kWh ("terugleverkosten"): only where
  /// [asksExportCost] (Settings, not the setup); null: no such field.
  final TextEditingController? exportCost;

  /// Small fields, without the long questions under them (the setup).
  final bool compact;

  /// R3-C (review 6, §1.42, E-37): the feed-in costs are a fixed amount
  /// per month or per band, not per kWh ([OwnTariff.exportCostFixed]):
  /// then no amount is asked. [onCostFixed] null: the choice is not shown.
  final bool costFixed;
  final ValueChanged<bool>? onCostFixed;
  const TariffFields(
      {super.key,
      required this.price,
      required this.export,
      required this.currency,
      this.onChanged,
      this.exportCost,
      this.compact = false,
      this.costFixed = false,
      this.onCostFixed});

  @override
  Widget build(BuildContext context) {
    // The symbol where only this currency has it (€, ₹), else the code
    // ("\$" is also the Australian and Mexican one, "kr" four crowns).
    final unit = unitLtr('${priceUnitOf(currency)}/kWh');
    // What is wrong with the amount in [c], and what was probably meant
    // (typed in cents: "25" for 0.25). The export field also looks at
    // the price: 7 next to 0,30 is 7 cents.
    // Group S (round 4): one reading with [tariffFromFields]
    // ([ownTariffAmount]), so what the field says is what is saved.
    OwnTariffAmount check(TextEditingController c, bool zeroOk) =>
        ownTariffAmount(c.text, currency,
            kind: c == export
                ? OwnAmountKind.export
                : c == exportCost
                    ? OwnAmountKind.cost
                    : OwnAmountKind.price,
            priceText: price.text);

    // R3-C (review 6, §7.8, UX-39): one line under each field ("Staat op
    // je jaarafrekening."); the long question behind an (i).
    Widget field(TextEditingController c, String label, String help,
            {required bool zeroOk, required Key key, String? info}) =>
        ListenableBuilder(
          listenable: Listenable.merge([price, export, ?exportCost]),
          builder: (context, _) {
            final read = check(c, zeroOk);
            final bad = read.bad;
            final meant = read.meant;
            // The name above the box, not in its border: there the longer
            // names were cut off at large text ("Terugleververgoeding …",
            // review 4, #24).
            return LabelAbove(
              label: label,
              unit: unit,
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Expanded(child: WhileTyping(
                    builder: (context, typing) => TextField(
              textInputAction: TextInputAction.done,
              // The number pad has no return key on iOS, and Flutter does not
              // close the keyboard on a tap beside a field on phones: do so here.
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              key: key,
              controller: c,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [latinDigitsFormatter],
              onChanged: (_) => onChanged?.call(),
              decoration: InputDecoration(
                // Group S (round 4): pence typed without the "p" ("24.5"
                // from a UK bill) count, and the field says how.
                helper: _fieldHelp(
                    context,
                    read.pence && read.value != null
                        ? S.geteldAls(S.perKwhInput(read.value!, currency))
                        : info == null
                            ? help
                            : S.tariefStaatOp),
                isDense: compact,
                errorText: !bad || typing && priceBegun(c.text)
                    ? null
                    : meant != null
                        ? (c == exportCost &&
                                parsePerKwh(c.text, currency, zeroOk: true) !=
                                    null &&
                                // update 4 (a50 #22): no price to compare.
                                parsePerKwh(price.text, currency) != null
                            ? S.tariefKostenBedoelJe(
                                S.perKwhInput(meant, currency))
                            : S.tariefBedoelJe(S.perKwhInput(meant, currency)))
                        : S.tariefFout,
                // Always in view (a suffixText shows only once typed in).
                // Said with the name ([LabelAbove.unit]), not after the
                // help line.
                suffixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: ExcludeSemantics(
                    child: Text(unit,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                ),
                suffixIconConstraints:
                    const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
            ))),
                if (info != null)
                  InfoButton(
                      key: ValueKey('${(key as ValueKey).value}_info'),
                      title: label,
                      body: info),
              ]),
            );
          },
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field(price, S.tariefPrijsKort, S.tariefPrijsVraag,
            zeroOk: false,
            key: const ValueKey('tarief_prijs'),
            info: compact ? null : S.tariefPrijsVraag),
        SizedBox(height: compact ? 8 : 12),
        field(export, S.tariefTerugKort, S.tariefTerugVraag,
            zeroOk: true,
            key: const ValueKey('tarief_terug'),
            info: compact ? null : S.tariefTerugVraag),
        if (exportCost case final cost?) ...[
          SizedBox(height: compact ? 8 : 12),
          // R3-C (review 6, §1.42, E-37): per kWh, or a fixed amount per
          // month or band? "Deel het door het aantal kWh" made a fixed
          // amount count per run, a saving that is not there.
          if (onCostFixed case final onFixed?) ...[
            QuestionText(S.tariefKostenHoe),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (label, fixed, name) in [
                (S.tariefKostenPerKwh, false, 'kwh'),
                (S.tariefKostenVast, true, 'vast'),
              ])
                ChoiceChip(
                  key: ValueKey('tarief_kosten_$name'),
                  label: ChipText(label),
                  avatar: ChoiceMark(selected: costFixed == fixed),
                  selected: costFixed == fixed,
                  onSelected: (_) => onFixed(fixed),
                ),
            ]),
            const SizedBox(height: 8),
          ],
          if (costFixed)
            Text(S.tariefKostenVastUitleg,
                key: const ValueKey('tarief_kosten_vast_uitleg'),
                style: Theme.of(context).textTheme.bodySmall)
          else
            // Empty is fine: nothing to pay (strategie-nl-2026-11.md §4.4).
            field(cost, S.tariefKostenKort, S.tariefKostenVraag,
                zeroOk: true,
                key: const ValueKey('tarief_kosten'),
                info: compact ? null : S.tariefKostenVraag),
        ],
      ],
    );
  }
}

/// Which own-tariff field an amount is from ([ownTariffAmount]).
enum OwnAmountKind { price, export, cost }

/// An own-tariff amount as read: [value] counts (null: empty or wrong),
/// [bad] gets an error with [meant] as the probable amount, [pence]: read
/// as cents per kWh.
typedef OwnTariffAmount = ({
  double? value,
  bool bad,
  double? meant,
  bool pence
});

/// Group S (round 4): one reading of an own-tariff field for the field's
/// error and for what is saved. Where bills print pence or cents per kWh
/// ([centsOnBill]) a number too high for whole pounds counts as
/// pence ("24.5" is £0.245, "4.1" export next to it £0.041), as the
/// contract's price fields and the savings card already read it; before,
/// the own tariff refused it with "Bedoel je …?" and saved nothing.
/// Elsewhere such a number stays an error with what was probably meant.
OwnTariffAmount ownTariffAmount(String text, String currency,
    {required OwnAmountKind kind, String priceText = ''}) {
  const none = (value: null, bad: false, meant: null, pence: false);
  if (text.trim().isEmpty) return none;
  final cents = centsOnBill.contains(currency);
  final zeroOk = kind != OwnAmountKind.price;
  final v = parsePerKwh(text, currency, zeroOk: zeroOk);
  if (v == null) {
    final meant = perKwhFromCents(text, currency);
    if (cents && meant != null) {
      return (value: meant, bad: false, meant: null, pence: true);
    }
    return (value: null, bad: true, meant: meant, pence: false);
  }
  if (kind == OwnAmountKind.price) {
    return (value: v, bad: false, meant: null, pence: false);
  }
  final paid = priceText.trim().isEmpty
      ? null
      : ownTariffAmount(priceText, currency, kind: OwnAmountKind.price).value;
  bool tooHigh(double x) => kind == OwnAmountKind.export
      ? exportTooHigh(paid, x, iso: currency)
      : exportCostTooHigh(paid, x, iso: currency);
  if (!tooHigh(v)) return (value: v, bad: false, meant: null, pence: false);
  // Typed in cents ("7" for 0,07, "6" costs for 0,06).
  final meant = currencyDecimals(currency) > 0 ? v / 100 : null;
  if (cents && meant != null && !tooHigh(meant)) {
    return (value: meant, bad: false, meant: null, pence: true);
  }
  return (value: null, bad: true, meant: meant, pence: false);
}

/// The own tariff from the fields: only what is filled in and believable;
/// null when nothing is ([OwnTariff.isEmpty]).
OwnTariff? tariffFromFields(String price, String export, String currency,
    {bool netMetering = false,
    int? nettingEndsYear,
    String? exportCost,
    bool exportCostFixed = false}) {
  final paid = ownTariffAmount(price, currency, kind: OwnAmountKind.price)
      .value;
  final back = ownTariffAmount(export, currency,
          kind: OwnAmountKind.export, priceText: price)
      .value;
  final cost = exportCost == null
      ? null
      : ownTariffAmount(exportCost, currency,
              kind: OwnAmountKind.cost, priceText: price)
          .value;
  final t = OwnTariff(
    price: paid,
    // Shown as an error ([TariffFields]): not used.
    export: back,
    netMetering: netMetering,
    nettingEndsYear: netMetering ? nettingEndsYear : null,
    exportCost: exportCostFixed ? null : cost,
    // R3-C (§1.42): only where the costs are asked ([exportCost] given).
    exportCostFixed: exportCost != null && exportCostFixed,
    currency: currency,
  );
  return t.isEmpty ? null : t;
}

/// The eight directions laid out like a compass, around the house: north
/// on top, east on the right. Every button keeps its place and size, so
/// nothing moves when you pick one.
class CompassPicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  /// A direction that cannot be picked (the first side, for the second).
  final int? disabled;

  /// 24 December 2026: each chip gets the key `'${keyPrefix}_$i'` (the
  /// balcony set's direction, as its chips had before), when given.
  final String? keyPrefix;
  const CompassPicker(
      {super.key,
      required this.selected,
      required this.onSelected,
      this.disabled,
      this.keyPrefix});

  /// Grid rows, as indexes into [Strings.compass] (null: the house).
  static const _rows = [
    [7, 0, 1],
    [6, null, 2],
    [5, 4, 3],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Room for the chip at the user's text size, without clipping it.
    final cellWidth =
        (84 * MediaQuery.textScalerOf(context).scale(14) / 14).clamp(84.0, 110.0);
    Widget cell(int? i) {
      if (i == null) {
        return AppIcon(Icons.home_outlined,
            size: 28, color: theme.colorScheme.onSurfaceVariant);
      }
      return ChoiceChip(
        key: keyPrefix == null ? null : ValueKey('${keyPrefix}_$i'),
        showCheckmark: false,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SunRadii.m)),
        // At least as wide as "NO", wider with large text. Read aloud in
        // full; the chip keeps its own button, state and tap action.
        label: Semantics(
          label: S.compassLong[i],
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 30),
            // P014-3 (open findings, 30 Nov 2026): the chosen side in
            // bold too, not only a fill and an edge of nearly the same
            // lightness (no check mark: it would not fit at 200%).
            child: Text(S.compass[i],
                textAlign: TextAlign.center,
                style: selected == i
                    ? const TextStyle(fontWeight: FontWeight.w800)
                    : null),
          ),
        ),
        selected: selected == i,
        onSelected: i == disabled ? null : (_) => onSelected(i),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite
            ? cellWidth.clamp(0.0, box.maxWidth / 3)
            : cellWidth;
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final row in _rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    // A map: east stays on the right, also right to left.
                    textDirection: TextDirection.ltr,
                    children: [
                      for (final i in row)
                        SizedBox(width: w, child: Center(child: cell(i))),
                    ],
                  ),
                ),
              // The chosen side in full ("Zuidwest", not only "ZW"); the
              // chip already says it aloud.
              if (selected >= 0 && selected < S.compassLong.length)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ExcludeSemantics(
                    child: Text(S.compassLong[selected],
                        key: const ValueKey('kompas_voluit'),
                        style: theme.textTheme.bodyMedium),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// [label] as a screen reader should say it: without quote marks and "…".
String spokenLabel(String label) => label
    .replaceAll(RegExp('[“”„"«»‹›…]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Sliders without the row of tick marks: with many steps they are noise.
class PlainSliders extends StatelessWidget {
  final Widget child;
  const PlainSliders({super.key, required this.child});

  @override
  Widget build(BuildContext context) => SliderTheme(
        data: SliderTheme.of(context)
            .copyWith(tickMarkShape: SliderTickMarkShape.noTickMark),
        child: child,
      );
}

/// A value between a step down and a step up: min · value · plus.
///
/// Review 6 (R3-E): §12.8 the buttons are tonal and easy to see (they were
/// thin 24 dp outlines in Settings); §14.3 they grow with large text;
/// §12.2 holding a button keeps stepping, so Settings needs no slider;
/// §14.7 [minusTip] and [plusTip] are what a screen reader says ("Eén
/// paneel minder"), and after a step the new value is spoken.
class ValueStepper extends StatefulWidget {
  final String text;
  final String minusTip;
  final String plusTip;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// A short line under the value, such as a usual value.
  final String? hint;

  /// Big buttons and a big value: the one question on a screen.
  final bool large;

  /// What a screen reader says for the value, when [text] is short
  /// ("2 h"): the value in words ([S.duurVoluit]). Null: [text].
  final String? spokenText;
  const ValueStepper({
    super.key,
    required this.text,
    required this.minusTip,
    required this.plusTip,
    required this.onMinus,
    required this.onPlus,
    this.hint,
    this.large = false,
    this.spokenText,
  });

  @override
  State<ValueStepper> createState() => _ValueStepperState();
}

class _ValueStepperState extends State<ValueStepper> {
  // A step was just made here: the new value is said aloud once.
  bool _stepped = false;
  Timer? _hold;

  @override
  void didUpdateWidget(ValueStepper old) {
    super.didUpdateWidget(old);
    if (_stepped && old.text != widget.text) {
      _stepped = false;
      announce(context, widget.spokenText ?? widget.text);
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _step(bool up) {
    final f = up ? widget.onPlus : widget.onMinus;
    if (f == null) {
      _stop();
      return;
    }
    _stepped = true;
    // BACKLOG-UI (review 6, §17.5, kNewLook): a click per step.
    if (newLookEnabled) unawaited(HapticFeedback.selectionClick());
    f();
  }

  // Held down: after half a second a step every 150 ms, until let go or
  // the end of the range.
  // update 4 (a50 #36): the first hold step comes at the long-press moment
  // itself. Before, a press of 0.5 to 0.75 s did nothing: the tooltip took
  // the long press (no tap) and the repeat had not started yet.
  /// Batch UI (P012-2): where the finger came down. A finger that slides
  /// off (a scroll that starts on the button, a tremor) stops the repeat;
  /// a Listener is not in the gesture arena, so the scroll did not.
  Offset? _downAt;

  void _start(bool up) {
    _hold?.cancel();
    _hold = Timer(kLongPressTimeout, () {
      _step(up);
      if (_hold == null) return;
      _hold = Timer.periodic(
          const Duration(milliseconds: 150), (_) => _step(up));
    });
  }

  void _stop() {
    _hold?.cancel();
    _hold = null;
    _downAt = null;
  }

  Widget _button(bool up) {
    final f = up ? widget.onPlus : widget.onMinus;
    final size = scaledIconSize(context, widget.large ? 36 : 28);
    return Listener(
      onPointerDown: f == null
          ? null
          : (e) {
              _start(up);
              _downAt = e.position;
            },
      onPointerMove: (e) {
        final at = _downAt;
        if (at != null && (e.position - at).distance > kTouchSlop) _stop();
      },
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: IconButton.filledTonal(
          icon: AppIcon(up ? Icons.add : Icons.remove),
          iconSize: size,
          constraints: BoxConstraints(
              minWidth: widget.large ? 56 : 48,
              minHeight: widget.large ? 56 : 48),
          tooltip: stepTip(up ? widget.plusTip : widget.minusTip),
          onPressed: f == null ? null : () => _step(up)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        _button(false),
        Expanded(
          // Free of the round buttons, also when the hint fills its line.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
            children: [
              // "10 panelen" between the two round buttons: smaller with
              // large letters instead of "10 pa" and "nelen".
              WholeWords(
                child: Text(widget.text,
                    semanticsLabel: widget.spokenText,
                    textAlign: TextAlign.center,
                    style: (widget.large
                            ? theme.textTheme.headlineMedium
                            : theme.textTheme.titleLarge)
                        ?.copyWith(fontFeatures: const [
                      FontFeature.tabularFigures()
                    ])),
              ),
              if (widget.hint != null)
                Text(widget.hint!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall),
            ],
            ),
          ),
        ),
        _button(true),
      ],
    );
  }
}

/// "Is someone home in the daytime?": yes/no, with what the answer does to
/// the plan right under it. The same in the setup and in Settings.
class SomeoneHomeField extends StatelessWidget {
  final bool someoneHome;
  final ValueChanged<bool> onChanged;

  /// With panels. Without, the question stays (the dryer and the hours a
  /// run is started by hand), but the answer and the info speak of the sun:
  /// they stay away (usability review of 6 November 2026).
  final bool withSun;

  /// Review 5, §4.3 (r5-e): a third answer "Wisselt per dag" (the ask card
  /// on Today); [varies] marks it chosen (then neither yes nor no is).
  final VoidCallback? onVaries;
  final bool varies;
  const SomeoneHomeField(
      {super.key,
      required this.someoneHome,
      required this.onChanged,
      this.withSun = true,
      this.onVaries,
      this.varies = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CalmColumn(
      children: [
        if (withSun)
          QuestionWithInfo(
            question: S.thuisVraag,
            infoTitle: S.infoThuisTitel,
            info: S.infoThuis,
            style: QuestionText.styleOf(context),
          )
        else
          QuestionText(S.thuisVraag),
        // Spacing standard (21 Nov 2026): as under every question (the
        // (i) row is 48 high itself).
        SizedBox(height: withSun ? 4 : 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
                label: Text(S.ja),
                avatar: ChoiceMark(selected: someoneHome && !varies),
                selected: someoneHome && !varies,
                onSelected: (_) => onChanged(true)),
            ChoiceChip(
                label: Text(S.nee),
                avatar: ChoiceMark(selected: !someoneHome && !varies),
                selected: !someoneHome && !varies,
                onSelected: (_) => onChanged(false)),
            if (onVaries != null)
              ChoiceChip(
                  key: const ValueKey('thuis_wisselt'),
                  label: Text(S.thuisWisselt),
                  avatar: ChoiceMark(selected: varies),
                  selected: varies,
                  onSelected: (_) => onVaries!()),
          ],
        ),
        if (withSun) ...[
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(SunRadii.m),
          ),
          // Review 6, §14.5 (R3-E): with large letters the icon beside
          // the text left a column of three or four words: then the icon
          // goes above the text and the margin is smaller.
          child: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppIcon(
                          someoneHome
                              ? Icons.home_outlined
                              : Icons.timer_outlined,
                          size: scaledIconSize(context, 24),
                          color: SunColors.of(context).sunText),
                      const SizedBox(height: 4),
                      Text(S.thuisAntwoord(someoneHome)),
                    ],
                  ),
                )
              : Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(someoneHome ? Icons.home_outlined : Icons.timer_outlined,
                    color: SunColors.of(context).sunText),
                const SizedBox(width: 12),
                Expanded(child: Text(S.thuisAntwoord(someoneHome))),
              ],
            ),
          ),
        ),
        ],
        // Nobody home: runs on a timer while away, so the fire-safety tip
        // goes with the answer (internal notes, M1).
        if (!someoneHome) ...[
          const SizedBox(height: 8),
          Text(S.brandveilig,
              key: const ValueKey('brandveilig_thuis'),
              style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}
