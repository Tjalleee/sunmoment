// The plan as a timeline of the day: one card, a dot per run on a line,
// the start time first, and a small chip with where the run stands.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../../config.dart' show newLookEnabled;
import '../../data/day_skips.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../icon_scale.dart';
import '../run_calendar.dart' show calendarActionLabel;
import '../why_sheet.dart';
import '../app_icon.dart';
import '../whole_words.dart';
import '../menu_node.dart';
import '../modal_motion.dart';

/// Where a run stands, for its chip and its dot.
enum RunStatus {
  /// Something to do right now (start it, or set its timer).
  now,

  /// Later today, or on tomorrow's plan.
  later,

  /// Its moment passed without a tap.
  over,

  /// Marked "Aangezet".
  logged,

  /// "Vandaag niet" or "Al gedaan (niet op zon)" (r4-a1): quiet, as over.
  skipped,
}

class PlanTimeline extends StatelessWidget {
  final List<Widget> rows;
  const PlanTimeline({super.key, required this.rows});

  @override
  Widget build(BuildContext context) => Card(
        // Spacing standard (21 Nov 2026): 12 below, as every card (the
        // link or line under the plan stood right against it).
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        ),
      );
}

class PlanRow extends StatelessWidget {
  final RunStatus status;

  /// Show the chip (today only: on tomorrow every run is "later").
  final bool chip;

  /// The first run to act on now: only it gets the sun-coloured chip and
  /// dot.
  final bool loud;

  /// Its act now is setting a timer ("Timer nu zetten").
  final bool timer;

  /// The clock time that leads the row; null for a run with a timer (its
  /// timer is set now, not at a clock time).
  final String? time;
  final IconData icon;
  final String name;
  final Widget body;
  final bool isLast;

  /// At the end of the header line: the "Waarom?" icon (review 4, item 17).
  final Widget? trailing;

  /// How wide [trailing] is: 48 for each of its icon buttons.
  final double trailingWidth;

  /// R3-D (review 6, §3.4): the colour of the dot and of the field of the
  /// row that is due; null: the sun's. A plan on the price (no panels)
  /// uses the theme's primary: it is not the sun that says "now".
  final Color? tone;

  /// G26 (23 Dec 2026): the row of the day's headline has no line of its
  /// own (the headline says the act); its name then also says "Zet nu
  /// aan" / "Zet nu de timer" to a screen reader, which the sun field and
  /// the bigger dot show only to the eye.
  final bool sayNow;
  const PlanRow({
    this.trailing,
    this.trailingWidth = 48,
    this.tone,
    this.sayNow = false,
    super.key,
    required this.status,
    required this.chip,
    this.loud = true,
    this.timer = false,
    required this.time,
    required this.icon,
    required this.name,
    required this.body,
    required this.isLast,
  });

  /// Whether the icon and the longest word of [name] fit [room] at the
  /// phone's own text size.
  bool _nameFits(BuildContext context, TextStyle? title, double room) {
    final icon = scaledIconSize(context, newLookEnabled ? 28 : 20);
    final style = asShown(
        context,
        DefaultTextStyle.of(context)
            .style
            .merge(title?.copyWith(fontWeight: FontWeight.w500)));
    final size = wholeWordsFontSize(name, style, room - icon - 8,
        scaler: MediaQuery.textScalerOf(context),
        direction: Directionality.of(context));
    return size == style.fontSize;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final faded =
        status == RunStatus.over || status == RunStatus.skipped;
    final muted = scheme.onSurfaceVariant;
    final textScaler = MediaQuery.textScalerOf(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // The dot sits on the first line of the header, at any font size.
    final lineHeight = max(24.0, textScaler.scale(24));
    final title = theme.textTheme.titleMedium?.copyWith(
        color: faded ? muted : null);
    final timeText = time == null
        ? null
        : Text(time!,
            style: title?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()]));
    // Group C, angle 22: beyond Android's largest text (iOS goes to about
    // 3.1x) the time and the name no longer fit on one line of a small
    // phone: the time then stands on its own, the name wraps under it.
    // LAUNCH-FLAGS (16 November 2026): with the new look the appliance
    // stands in a disc that grows with the text (42 dp at 200 %); on a
    // narrow pane (split screen, landscape half) time, disc and name no
    // longer fit on one line and the row overflowed. Measured: when the
    // time and the icon leave the name less than [_minName], the time
    // stands on its own line, as beyond 200 %.
    final spokenNow = sayNow && status == RunStatus.now
        ? S.veld(name, timer ? S.statusTimerNu : S.statusAanNu)
        : null;
    Widget headerFor(double maxWidth) {
    final iconWidth = newLookEnabled
        ? scaledIconSize(context, 28)
        : scaledIconSize(context, 20);
    var timeApart = timeText != null && textScaler.scale(1) > 2.0;
    if (timeText != null && !timeApart && maxWidth.isFinite) {
      final painter = TextPainter(
          text: TextSpan(text: time, style: timeText.style),
          textDirection: Directionality.of(context),
          textScaler: textScaler,
          maxLines: 1)
        ..layout();
      final rest = maxWidth - painter.width - 10 - iconWidth - 6;
      painter.dispose();
      if (rest < textScaler.scale(_minName)) timeApart = true;
    }
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (timeApart && timeText != null) timeText,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (timeText != null && !timeApart) ...[
              timeText,
              const SizedBox(width: 12),
            ],
            // Aesthetic round (16 Nov): grows with large text, as the name.
            // With kNewLook (on at launch) in a soft sun-tinted circle,
            // like the settings' group icons.
            if (newLookEnabled)
              _ApplianceDisc(icon: icon, faded: faded)
            else
              AppIcon(icon,
                  size: scaledIconSize(context, 20),
                  color: faded ? muted : scheme.onSurface),
            const SizedBox(width: 8),
            // Batch UI (P015-0): never broken inside the word
            // ("Vaatwasse/r") with large text (r5-b, §2.14).
            Flexible(
              child: Semantics(
                label: spokenNow,
                excludeSemantics: spokenNow != null,
                child: WholeWordsText(name,
                    style: title?.copyWith(fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
        // "Nu" is said by the bold line under it already: a chip only for
        // what is not now ("Straks", "Voorbij").
        if (chip &&
            (status == RunStatus.later || status == RunStatus.over))
          _StatusChip(status: status, loud: loud, timer: timer),
      ],
    );
    }

    final header = LayoutBuilder(
        builder: (context, box) => headerFor(box.maxWidth));
    // C49 (u1taal): each run is its own node (name, time, chip and lines
    // together, then its buttons), so a screen reader never runs one
    // appliance's name into the next one's act.
    return Semantics(
      container: true,
      child: Stack(
      clipBehavior: Clip.none,
      children: [
        // R3-D (review 6, §4.6): the row that is due on a soft field of
        // sun, so more than the bigger dot says "now".
        if (status == RunStatus.now && loud)
          PositionedDirectional(
            key: const ValueKey('rij_nu_vlak'),
            start: 28,
            end: -8,
            top: -8,
            bottom: isLast ? -8 : 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: (tone ?? SunColors.of(context).sun)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        // The line to the next run.
        if (!isLast)
          PositionedDirectional(
            start: 11,
            top: lineHeight / 2 + 12,
            bottom: 0,
            child: Container(width: 2, color: scheme.outlineVariant),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: lineHeight,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: still
                        ? Duration.zero
                        // GROUP-Y (angle 241): 300 ms at most (was 380).
                        // Animation pass: 200 ms like Today's other
                        // switchers; a soft cross-fade from 85 % scale, so
                        // the dot never collapses to nothing or overshoots.
                        : const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(
                            scale: Tween(begin: 0.85, end: 1.0).animate(a),
                            child: child)),
                    child: _Dot(
                        key: ValueKey((status, loud)),
                        status: status,
                        loud: loud,
                        tone: tone),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: trailing == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [header, body],
                      )
                    // The icons sit centred on the header's first line, in
                    // the room the header leaves at its end. Without room
                    // for the whole name beside them (large letters on a
                    // small phone: the icons lay over "Wasmachine"), on a
                    // line of their own under it.
                    : LayoutBuilder(builder: (context, box) {
                        final beside = _nameFits(
                            context, title, box.maxWidth - trailingWidth + 4);
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                      end: beside ? trailingWidth - 4 : 0),
                                  child: header,
                                ),
                                if (!beside)
                                  Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Transform.translate(
                                        // The "?" in one line with the
                                        // other rows'.
                                        offset: Offset(
                                            Directionality.of(context) ==
                                                    TextDirection.rtl
                                                ? -8
                                                : 8,
                                            0),
                                        child: trailing!),
                                  ),
                                body,
                              ],
                            ),
                            if (beside)
                              PositionedDirectional(
                                top: (lineHeight - 48) / 2,
                                end: -8,
                                child: trailing!,
                              ),
                          ],
                        );
                      }),
              ),
            ],
          ),
        ),
      ],
    ),
    );
  }
}

class _Dot extends StatelessWidget {
  final RunStatus status;

  /// The first run to act on: the dot with a halo. A second one is plain.
  final bool loud;
  final Color? tone;
  const _Dot({super.key, required this.status, this.loud = true, this.tone});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = SunColors.of(context);
    final sun = tone ?? c.sun;
    // R11B (review 11, #9, WCAG 1.4.11): the sun's orange on white is
    // 2.2:1; an edge in the darker sun text (5:1) makes the dot stand out.
    final edge = tone ?? c.sunText;
    return switch (status) {
      RunStatus.now when !loud => Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sun,
              border: Border.all(color: edge, width: 1.5)),
        ),
      RunStatus.now => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: sun,
            border: Border.all(color: edge, width: 1.5),
            // Refinement 2026-11: a halo that fades out like light, not a
            // flat ring: a firm inner ring and a soft glow beyond it.
            boxShadow: [
              BoxShadow(color: sun.withValues(alpha: 0.30), spreadRadius: 3),
              BoxShadow(
                  color: sun.withValues(alpha: 0.22),
                  blurRadius: 8,
                  spreadRadius: 3),
            ],
          ),
        ),
      RunStatus.later => Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surfaceContainerLow,
            // Sun-tinted: a run in the sun, later.
            border: Border.all(color: edge, width: 2.5),
          ),
        ),
      RunStatus.over => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: scheme.outlineVariant),
        ),
      // Skipped: a hollow ring, so it does not look like "voorbij".
      RunStatus.skipped => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outline, width: 2)),
        ),
      RunStatus.logged => Container(
          // Grows with large text, as the other icons do.
          width: scaledIconSize(context, 22),
          height: scaledIconSize(context, 22),
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.good),
          child: AppIcon(Icons.check,
              size: scaledIconSize(context, 15),
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : Colors.white),
        ),
    };
  }
}

class _StatusChip extends StatelessWidget {
  final RunStatus status;

  /// Sun-coloured (the first run to act on), or quiet.
  final bool loud;

  /// "Timer nu zetten" rather than "Nu aanzetten".
  final bool timer;
  const _StatusChip(
      {required this.status, this.loud = true, this.timer = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nowText = timer ? S.statusTimerNu : S.statusAanNu;
    final (text, bg, fg) = switch (status) {
      RunStatus.now when loud =>
        (nowText, SunColors.of(context).sun, Colors.black),
      RunStatus.now => (
          nowText,
          scheme.surfaceContainerHighest,
          scheme.onSurface
        ),
      RunStatus.later => (
          S.statusStraks,
          scheme.secondaryContainer,
          scheme.onSecondaryContainer
        ),
      _ => (
          S.statusVoorbij,
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      // A badge: stadium-shaped.
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Text(text,
          style: theme.textTheme.labelMedium
              ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
    );
  }
}

/// "Waarom?" as a small icon at the end of a plan row (review 4, item 17):
/// the tooltip says "Waarom?", a screen reader hears which appliance.
class WhyIcon extends StatelessWidget {
  final String label;
  final Why Function() why;
  const WhyIcon({super.key, required this.label, required this.why});

  @override
  Widget build(BuildContext context) => Semantics(
        // Owner items 17 Nov: a button is its own node (see WhyButton).
        container: true,
        label: label,
        button: true,
        // Cycle 2, round 6: excludeSemantics drops the button's own tap
        // action; without onTap a screen reader cannot press it.
        onTap: () => showWhy(context, why()),
        excludeSemantics: true,
        child: IconButton(
          tooltip: S.waarom,
          icon: AppIcon(Icons.help_outline,
              size: scaledIconSize(context, 20),
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          onPressed: () => showWhy(context, why()),
        ),
      );
}

/// "Vandaag niet" and "Al gedaan (niet op zon)" for one run (review 4,
/// item 1; r4-a1), behind a small menu next to its act.
/// What the run's ⋯ menu offers.
enum _RunPick {
  notToday,
  doneOffSun,
  otherTime,
  quick,
  calendar,
  away,
  snow,
  special
}

/// Alignment round (30 Nov 2026): where a run's words start in a
/// [PlanRow]: the dot's column (24) and the gap after it. A line in the
/// plan's card that belongs to no run starts here too.
const double kPlanTextStart = 24 + SunSpace.m;

class SkipMenu extends StatelessWidget {
  final String applianceId;
  final ValueChanged<SkipKind> onPick;

  /// "Toevoegen aan agenda" (r4-m5, review 4 #50c); null: not offered.
  final VoidCallback? onCalendar;

  /// A run on the price, not in the sun (r5-b, review 5, §3.3): "Al
  /// gedaan" without "(niet op zon)".
  final bool sun;

  /// Review 6, §12.7 (R3-E): "Ik ben een paar dagen weg…"; null: not
  /// offered.
  final VoidCallback? onAway;

  /// R5-B (user test): "Op een ander moment aangezet": the run is
  /// logged with a start the user picks; null: not offered.
  final VoidCallback? onOtherTime;

  /// R11B (review 11, #11): "Panelen onder sneeuw" (today, when snow is
  /// a real chance: core/snow_chance.dart); null: not offered.
  final VoidCallback? onSnow;

  /// advies N10 (kQuickAnswers): "Kan het nu, of later?", the quick
  /// answers for this run; null: not offered.
  final VoidCallback? onQuick;

  /// E3 (prijs1): "Speciale uren vandaag" (today, where the plan looks at
  /// the price); null: not offered.
  final VoidCallback? onSpecial;

  /// Alignment round (30 Nov 2026): the word starts a line of its own
  /// (no button before it): it stands at the text edge, not 12 dp in.
  final bool atStart;
  const SkipMenu(
      {super.key,
      this.atStart = false,
      required this.applianceId,
      required this.onPick,
      this.onCalendar,
      this.onAway,
      this.onSnow,
      this.onSpecial,
      this.onOtherTime,
      this.onQuick,
      this.sun = true});

  /// A menu item with what it does under it (r5-b, review 5, §3.9: the
  /// two ways to leave a run differ in more than their words). R3-D
  /// (review 6, §3.17): an icon per line, the explanation in the normal
  /// text size.
  static Widget _item(BuildContext context, IconData icon, String title,
      [String? what]) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 2, end: 12),
          child: AppIcon(icon, size: scaledIconSize(context, 20), color: muted),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title),
              if (what != null)
                Text(what,
                    style:
                        theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = S.applianceName(applianceId);
    final theme = Theme.of(context);
    // u2a11y: a node of its own, the tooltip not said twice ([MenuNode]).
    return MenuNode(menu: PopupMenuButton<_RunPick>(
      tooltip: S.runKeuzes(name),
      popUpAnimationStyle: stillMenuStyle(context),
      // R3-D (review 6, §3.17): a word ("Andere tijd", SCEN #13) instead of a small ⋯,
      // so the menu says that there is a choice behind it.
      child: Semantics(
        label: S.runKeuzes(name),
        button: true,
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: atStart
                ? const EdgeInsetsDirectional.only(end: 12)
                : const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Text(S.andersMenu,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary)),
            ),
          ),
        ),
      ),
      onSelected: (pick) => switch (pick) {
        _RunPick.notToday => onPick(SkipKind.notToday),
        _RunPick.doneOffSun => onPick(SkipKind.doneOffSun),
        _RunPick.otherTime => onOtherTime?.call(),
        _RunPick.quick => onQuick?.call(),
        _RunPick.calendar => onCalendar?.call(),
        _RunPick.away => onAway?.call(),
        _RunPick.snow => onSnow?.call(),
        _RunPick.special => onSpecial?.call(),
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          key: ValueKey('vandaag_niet_$applianceId'),
          value: _RunPick.notToday,
          child: _item(context, Icons.event_busy, S.vandaagNiet,
              S.vandaagNietUitleg),
        ),
        PopupMenuItem(
          key: ValueKey('al_gedaan_$applianceId'),
          value: _RunPick.doneOffSun,
          child: _item(context, Icons.done_all,
              sun ? S.alGedaanNietOpZon : S.alGedaan, S.alGedaanUitleg),
        ),
        if (onOtherTime != null)
          PopupMenuItem(
            key: ValueKey('ander_moment_$applianceId'),
            value: _RunPick.otherTime,
            child: _item(context, Icons.schedule, S.anderMoment,
                S.anderMomentUitleg),
          ),
        if (onQuick != null)
          PopupMenuItem(
            key: ValueKey('snel_vragen_$applianceId'),
            value: _RunPick.quick,
            child: _item(context, Icons.help_outline, S.snelVragen,
                S.snelVragenUitleg),
          ),
        if (onCalendar != null) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            key: ValueKey('agenda_$applianceId'),
            value: _RunPick.calendar,
            // u1surf (C33): on iOS the share sheet, not the calendar.
            child: _item(context, Icons.event_outlined, calendarActionLabel()),
          ),
        ],
        if (onAway != null)
          PopupMenuItem(
            key: ValueKey('paar_dagen_weg_$applianceId'),
            value: _RunPick.away,
            child: _item(context, Icons.luggage_outlined, S.paarDagenWeg),
          ),
        if (onSnow != null)
          PopupMenuItem(
            key: ValueKey('sneeuw_$applianceId'),
            value: _RunPick.snow,
            child: _item(context, Icons.ac_unit, S.sneeuwKeuze,
                S.sneeuwUitleg),
          ),
        if (onSpecial != null)
          PopupMenuItem(
            key: ValueKey('speciaal_$applianceId'),
            value: _RunPick.special,
            child: _item(context, Icons.more_time, S.specialMenu),
          ),
      ],
    ));
  }
}

/// Aesthetic round (kNewLook): an appliance's icon on a soft sun tint, the
/// same look as the icons of the settings' groups.
/// LAUNCH-FLAGS: the least room the appliance's name keeps beside the
/// time and the icon (at text size 1), before the time goes on its own line.
const _minName = 56.0;

class _ApplianceDisc extends StatelessWidget {
  final IconData icon;
  final bool faded;
  const _ApplianceDisc({required this.icon, required this.faded});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final c = SunColors.of(context);
    final d = scaledIconSize(context, 28);
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: faded
            ? theme.colorScheme.surfaceContainerHighest
            : c.sun.withValues(alpha: dark ? 0.20 : 0.18),
        // Refinement 2026-11: the hairline ring of the Settings groups'
        // discs, so the two families of medallions are one.
        border: faded
            ? null
            : Border.all(
                color: c.sun.withValues(alpha: dark ? 0.30 : 0.32), width: 1),
      ),
      child: AppIcon(icon,
          size: d * 18 / 28,
          color: faded ? theme.colorScheme.onSurfaceVariant : c.sunText),
    );
  }
}
