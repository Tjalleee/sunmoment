// The day itself: the verdict, the chart and what is left of today.
library;

import 'live_line.dart';
import '../../config.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/place_clock.dart';
import '../../core/day_plan.dart';
import '../../core/live_reading.dart' show LiveReading;
import '../../core/price_advice.dart' show PriceHour;
import '../../data/brightsky.dart' show mostlyEstimated;
import '../../devices/live_service.dart';
import '../../l10n/strings.dart';
import '../content_width.dart';
import '../icon_scale.dart';
import '../sky_art.dart';
import '../theme.dart';
import '../whole_words.dart';
import 'today_model.dart';
import 'run_button.dart' show PlayOnce;
import '../app_icon.dart';
import '../modal_motion.dart';

/// The word for a day's verdict. Only the word: every caller drew its
/// own colour and icon, so none are handed out here.
String verdictLabel(DayVerdict v) => switch (v) {
      DayVerdict.zonnig => S.zonnig,
      DayVerdict.wisselend => S.wisselend,
      DayVerdict.weinigZon => S.weinigZon,
    };

SkyMood moodOf(DayVerdict v) => switch (v) {
      DayVerdict.zonnig => SkyMood.sunny,
      DayVerdict.wisselend => SkyMood.mixed,
      DayVerdict.weinigZon => SkyMood.grey,
    };

/// What the day's card says first when a run asks for a tap now (review
/// 4, item 7): the act in the morning message's words, and the clock time
/// after it.
class HeroAct {
  final String applianceId;

  /// "Zet de timer op 4 uur" (no full stop).
  final String act;

  /// "Klaar rond 11:40." or "Hij start zelf rond 10:40."; empty when the
  /// act has no clock time after it.
  final String after;

  /// Review 6, §4.3 (R6-D1): which button on the machine the act means
  /// ("Je kiest over hoeveel uur het programma klaar is."), one small
  /// line; null when the act needs none.
  final String? help;

  /// Review 10 #4: the act starts the run later (a timer, a clock time):
  /// the live line then says only what is over, not "a good moment".
  final bool later;
  const HeroAct(
      {required this.applianceId,
      required this.act,
      required this.after,
      this.help,
      this.later = false});
}

/// Review 10 #23: "2 uur" never breaks between the number and its unit:
/// the space after a number becomes a non-breaking one.
String keepNumberWithUnit(String t) =>
    t.replaceAllMapped(RegExp(r'(\d) '), (m) => '${m[1]}\u00A0');

String _capital(String t) => S.capitalFirst(t);

/// From this text scale the day's card leads with the clock time ("Klaar
/// rond 11:40"): a relative timer goes stale, the clock time does not, and
/// it is short in large letters (review 4, item 7).
const kHeroClockFirstScale = 1.3;

/// "09:00 – 16:00" for the day's card: each clock time isolated
/// left-to-right (U+2066 … U+2069), so an Arabic or Hebrew AM/PM mark stays
/// with its own time and the two times keep their order (review 4, item
/// 10). Non-breaking spaces: never over two lines.
String heroWindowText(DateTime fromUtc, DateTime toUtc) =>
    '${_ltrClock(clockAt(fromUtc))}\u00A0–\u00A0${_ltrClock(clockAt(toUtc))}';

/// [t] isolated left to right, once ([hhmm] isolates a time with an
/// Arabic or Hebrew mark already).
String _ltrClock(String t) => t.startsWith('\u2066') ? t : '\u2066$t\u2069';

/// The date of today on the town's clock (update 4).
DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

/// The day at a glance: its sky, the verdict, the best moment large, what
/// to do now, and the hours of sun under it.
class DayHero extends StatelessWidget {
  final DayData data;

  /// A run to act on now: its act is the big line, the window second.
  final HeroAct? act;

  /// Today: the chart marks "now".
  final bool showNow;

  /// One line: what to do now (today only).
  final Widget? next;

  /// alsogood1 (V4, [kAlsoGood]): one calm line under the main advice
  /// with a second good start ("Ook goed: starten om 13:30"); null: none.
  final String? also;

  /// E2 (moment group, [kMomentWord]): "Heel goed moment" or "Goed
  /// moment" for the act's planned moment, one small line under the act;
  /// null: none.
  final String? momentWord;
  /// wijziging (N8, [kAdviceShiftLine]): one quiet line when a new
  /// forecast moved today's start ("Nieuw weerbericht: de start is nu
  /// 13:00 (was 09:40)"); null: none.
  final String? shift;

  /// A grey day: the advice (which day to wait for) in the card itself.
  final Widget? advice;

  /// A good day before grey ones: "Pak vandaag: …".
  final Widget? grab;

  /// After a grey stretch: "Zo veel zon had je dak sinds … niet." Only
  /// without [grab] (advice goes first).
  final Widget? sunBack;

  /// "Deel met huisgenoot", in the card's head on every kind of day.
  final VoidCallback? onShare;

  /// Grafieken ([kCharts]): a small link under the live line to the
  /// charts; null: none.
  final VoidCallback? onCharts;

  /// The help page behind "Je panelen geven nu minder dan verwacht."
  final VoidCallback? onLowYieldHelp;

  /// R6-B (review 6, §9.2): only a balcony set ([Settings.plugInSolar]):
  /// "van je balkonset", not "van je dak".
  final bool balkon;

  /// R8 #7: no forecast (a normal day instead): a grey verdict would be
  /// a guess, so the title says there is no forecast.
  final bool noForecast;

  /// Verbeteringen E (E4): the lightest heating draw of the user's own
  /// appliances (kW), for the live line's "goed moment"; null: the
  /// built-in lightest.
  final double? adviseMinKw;

  /// K9 (advice step 5.10): the user's own appliances, for the live
  /// line's "genoeg voor: …"; null: [adviseMinKw] as before.
  final List<LiveFit>? adviseFits;

  /// E23: today's ranked price hours, for the live line's car sentence;
  /// null: none.
  final List<PriceHour>? pricesToday;
  const DayHero(
      {super.key, required this.data,
      this.showNow = false,
      this.balkon = false,
      this.noForecast = false,
      this.act,
      this.next,
      this.also,
      this.momentWord,
      this.shift,
      this.advice,
      this.grab,
      this.sunBack,
      this.onShare,
      this.onCharts,
      this.onLowYieldHelp,
      this.adviseMinKw,
      this.adviseFits,
      this.pricesToday});

  /// Animation implementer 5: the room for the shift line, empty without
  /// one.
  Widget _shiftSlot(ThemeData theme, Color muted) => shift == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(shift!,
              key: const ValueKey('advies_verschoven'),
              style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
        );

  @override
  Widget build(BuildContext context) {
    final plan = data.plan;
    // Masterplan batch 8 (P3): the window a linked meter measures in.
    if (showNow && measuredSavingsEnabled) {
      final (from, to) = (plan.windowStartUtc, plan.windowEndUtc);
      LiveService.instance.measureWindow =
          from == null || to == null ? null : (from, to);
    }
    final verdictWord = verdictLabel(plan.sky);
    final label = noForecast && plan.verdict == DayVerdict.weinigZon
        ? S.geenWeerbericht
        // R12 #10: sun estimated from cloud cover (a station without a
        // radiation forecast) can call a grey day "wisselend": say so.
        : mostlyEstimated(data.steps)
            ? S.verdictGeschat(verdictWord)
            : verdictWord;
    // Non-breaking spaces: "09:00 – 16:00" never breaks over two lines.
    final window = plan.windowStartUtc == null
        ? null
        : heroWindowText(plan.windowStartUtc!, plan.windowEndUtc!);
    // Group H (71): read aloud as words ("van 10:00 tot 16:00"), not as
    // two clock times around a dash.
    final spokenWindow = plan.windowStartUtc == null
        ? null
        : S.tijdVanTot(
            clockAt(plan.windowStartUtc!), clockAt(plan.windowEndUtc!));
    // The act first; in large letters the clock time leads ("Wasmachine:
    // Klaar rond 11:40."), the act follows.
    final a = act;
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) >= kHeroClockFirstScale;
    final clockFirst = a != null && a.after.isNotEmpty && largeText;
    String noStop(String t) => t.replaceFirst(RegExp(r'[.。]$'), '');
    final name = a == null ? '' : S.applianceName(a.applianceId);
    // Review 10 #23: a number keeps its unit on the line ("2 uur", "4
    // Stunden"): a non-breaking space after every number in the head.
    final head = a == null
        ? null
        : keepNumberWithUnit(clockFirst
            ? S.ochtendRegel(name, noStop(a.after), '')
            : S.ochtendRegel(name, a.act, ''));
    // The act on its own line starts with a capital (kernflow §1 writes
    // it small only after the appliance's name).
    final sub = a == null
        ? null
        : clockFirst
            ? _capital(a.act)
            : a.after;
    final spoken = head != null && sub != null && sub.isNotEmpty
        ? '$head${S.zinTussen}$sub'
        : null;
    final theme = Theme.of(context);
    final tones = SkyTones.of(moodOf(plan.sky), theme.brightness);
    final muted = theme.colorScheme.onSurfaceVariant;
    // Review 6, §1.25 (R6-D2): the sky is as high as the title row, and
    // only that row makes room for it.
    const art = 56.0;
    final extra = grab ?? sunBack;
    // r5-b (review 5, §2.14) and review 6, §1.25 (R6-D2): the act stands
    // under the sky at the card's full width at every text size (it kept
    // 72 dp free on every line for a sun that stands beside the title
    // only), and it never breaks inside a word.
    final headText = head == null
        ? null
        // Review 10 #6: read aloud, "zet de timer op 2 uur" sounds like a
        // clock time ("om twee uur"). The screen reader reads the head and
        // the clock time under it as one sentence ("… zet de timer op 2
        // uur. Hij start zelf rond 12:00."), so the time follows at once;
        // the screen keeps its two lines.
        // C49 (u1taal): a node of its own, so the heading is the act only
        // and the plan and the coming days keep their own headings.
        : Semantics(
            container: true,
            header: true,
            label: spoken,
            excludeSemantics: spoken != null,
            child: WholeWordsText(head,
                textKey: const ValueKey('hero_act'),
                // Review 6, §3.1 (R6-D2): 24 sp on a line of 30.
                // Review 6, §17.4 (R3-E): on a tablet (two columns) the
                // sentence is 28 sp: phone sizes looked small there.
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: ContentWidth.twoColumnsOf(context) ? 28 : null,
                    height: ContentWidth.twoColumnsOf(context)
                        ? 34 / 28
                        : 30 / 24)),
          );
    return _HeroSurface(
      tones: tones,
      // Fixer 100: no white wash on a light mixed day; it sat behind
      // the white front cloud of the picture and hid it (about 1.1:1).
      sunLit: switch (moodOf(plan.sky)) {
        SkyMood.sunny => true,
        SkyMood.mixed => Theme.of(context).brightness == Brightness.dark,
        SkyMood.grey => false,
      },
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The sky sits in the corner; the words start right under the
            // title instead of under the picture.
            Stack(
              // As wide as the card, so the sky sits in its corner.
              fit: StackFit.passthrough,
              children: [
                PositionedDirectional(
                  top: -6,
                  end: 0,
                  child: SkyArt(mood: moodOf(plan.sky), size: art),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.only(top: 4, end: art + 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            // Review 6, §3.1 (R6-D2): the title is the
                            // weather, the act is what to do: the title
                            // smaller and muted, so the act wins.
                            child: WholeWords(child: Text(label,
                                key: const ValueKey('hero_title'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: muted))),
                          ),
                          // Kernflow §7.1: on at launch ([kDayShare]).
                          if (onShare != null && dayShareEnabled)
                            IconButton(
                              // 14 Dec 2026: grows with large text,
                              // as the other icons do.
                              icon: AppIcon(shareIcon,
                                  size: scaledIconSize(context, 24)),
                              tooltip: S.deelKnop,
                              onPressed: onShare,
                            ),
                        ],
                      ),
                      // r5-a (review 5, §2.8): the label is the weather;
                      // what the heat pump takes off the sun, one line.
                      if (plan.heatPumpNoticeable)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          // Verbeteringen E (E24, owner): today, with a
                          // fresh reading of a linked heat pump, what it
                          // is measured to draw now follows the estimate.
                          child: ValueListenableBuilder<LiveReading?>(
                            valueListenable: LiveService.instance.reading,
                            builder: (context, r, _) {
                              final base = S.warmtepompRegel(
                                  S.decimal(plan.heatPumpKw, digits: 1),
                                  alles: plan.heatingTookTheSun,
                                  // update 4 (a50 #7): "morgen" on
                                  // tomorrow's card.
                                  isToday: data.day == _today());
                              final hp = showNow
                                  ? measuredHeatPumpKw(
                                      r, utcNow())
                                  : null;
                              return Text(
                                  hp == null
                                      ? base
                                      : '$base${S.zinTussen}'
                                          '${S.warmtepompNuGemeten(S.decimal(hp, digits: 1))}',
                                  key: const ValueKey('warmtepomp_regel'),
                                  // When the heat pump takes all the sun
                                  // it is the reason there is no plan:
                                  // normal text.
                                  style: plan.heatingTookTheSun
                                      ? theme.textTheme.bodyMedium
                                      : theme.textTheme.bodySmall
                                          ?.copyWith(color: muted));
                            },
                          ),
                        ),
                      // KOPPEL-1 (koppelen §1.4): what the linked meter
                      // or inverter measures now, only today and only
                      // fresh (nothing when no device is linked).
                      if (showNow)
                        LiveLine(
                            // Review 10 #4: no "goed moment" under a head
                            // that says to wait or to start later.
                            advise: advice == null && !(act?.later ?? false),
                            expectedKw: (t) =>
                                expectedKwAt(data.steps, data.acKw, t),
                            steps: data.steps,
                            onCharts: onCharts,
                            onLowHelp: onLowYieldHelp,
                            adviseMinKw: adviseMinKw,
                            adviseFits: adviseFits,
                            prices: pricesToday),
                      if (head != null)
                        // The act goes under the sky, at the card's full
                        // width (review 5, §2.14; review 6, §1.25).
                        const SizedBox(height: art - 52)
                      else if (window != null) ...[
                        const SizedBox(height: 8),
                        Text(S.besteMoment,
                            style: theme.textTheme.labelLarge
                                ?.copyWith(color: muted)),
                      ] else
                        const SizedBox(height: art - 48),
                    ],
                  ),
                ),
              ],
            ),
            // With an act: the clock time (or the act) under it, then the
            // window as the second line.
            if (head != null) ...[
              const SizedBox(height: 4),
              headText!,
              // Verbeteringen E (E19, owner: keep the head): a second line
              // while a fresh fault or much less sun than expected has
              // lasted 10 minutes (today, with a linked device only).
              if (showNow)
                LiveHeadNote(
                    expectedKw: (t) =>
                        expectedKwAt(data.steps, data.acKw, t)),
              if (sub != null && sub.isNotEmpty) ...[
                const SizedBox(height: 4),
                // Said with the head already (review 10 #6).
                ExcludeSemantics(
                  child: Text(sub,
                      key: const ValueKey('hero_act_sub'),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ],
              // E2 (moment group): one of two words for the moment.
              if (momentWord case final word?) ...[
                const SizedBox(height: 4),
                Text(word,
                    key: const ValueKey('moment_woord'),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: muted)),
              ],
              // Review 6, §4.3 (R6-D1): which button on the machine.
              if (a?.help case final help?) ...[
                const SizedBox(height: 4),
                Text(help,
                    key: const ValueKey('hero_act_help'),
                    style:
                        theme.textTheme.bodyMedium?.copyWith(color: muted)),
              ],
              if (window != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(S.besteMoment,
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: muted)),
                    Text(window,
                        key: const ValueKey('hero_window'),
                        semanticsLabel: spokenWindow,
                        textDirection: TextDirection.ltr,
                        // Review 6, §3.1 (R6-D2): next to an act the
                        // window is a detail, as large as its label.
                        style: theme.textTheme.labelLarge?.copyWith(
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ],
            ]
            // The moment is what matters most: it is the big line. Smaller
            // rather than cut off with the largest fonts.
            else if (window != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                // "09:00 – 16:00" as on the chart below: clock times read
                // left to right, also in Arabic and Hebrew.
                child: Text(window,
                    key: const ValueKey('hero_window'),
                    semanticsLabel: spokenWindow,
                    textDirection: TextDirection.ltr,
                    // Verfijning 2026-11: figures of one width, as on
                    // the axis, so the times do not shift day to day.
                    style: theme.textTheme.displaySmall?.copyWith(
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
              ),
            // wijziging (N8): the start moved with a new forecast, small
            // and muted as "Ook goed" under it.
            // Animation implementer 5: it comes one store answer after
            // the first build; the room for it opens in 200 ms instead of
            // the card below jumping. Still when the phone asks for it.
            // (No AnimatedSize then: a zero duration asserts.)
            if (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              _shiftSlot(theme, muted)
            else
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: kExpandCurve,
                alignment: AlignmentDirectional.topStart,
                child: _shiftSlot(theme, muted),
              ),
            // alsogood1 (V4): a second good start, small and muted
            // under the main advice; it wraps in large letters.
            if (also != null) ...[
              const SizedBox(height: 4),
              Text(also!,
                  key: const ValueKey('ook_goed'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ],
            if (next != null) ...[
              const SizedBox(height: 12),
              next!,
            ],
            if (advice != null) ...[
              const SizedBox(height: 4),
              advice!,
            ],
            if (extra != null) ...[
              SizedBox(height: next == null ? 12 : 8),
              extra,
            ],
            // Kernflow B14: with large letters (from [kHeroClockFirstScale])
            // the sun bar goes: the sentence and the window say it, and
            // the chart's labels no longer fit.
            if (!largeText) ...[
              const SizedBox(height: 16),
              _ProductionChart(data: data, showNow: showNow, balkon: balkon),
            ],
          ],
        ),
      ),
    );
  }
}

/// The day's card behind its words: the sky's gradient with its edge,
/// and (verfijning 2026-11) on a day with sun its light spilling softly
/// into the card from the corner where the sky stands, mirrored right to
/// left. A grey day has no sun to spill. Only lightens the light sky
/// (more contrast for the dark words, never less).
class _HeroSurface extends StatelessWidget {
  final SkyTones tones;
  final bool sunLit;
  final Widget child;
  const _HeroSurface(
      {required this.tones, required this.sunLit, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(SunRadii.l);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: tones.gradient,
        borderRadius: radius,
        border: Border.all(color: tones.edge),
      ),
      child: !sunLit
          ? child
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: RadialGradient(
                  center: const AlignmentDirectional(0.78, -0.82),
                  radius: 0.85,
                  // Light: the sky brightens near the sun (white light;
                  // amber over blue would turn it grey). Dark: a warm
                  // glow in the night sky.
                  colors: dark
                      ? [
                          tones.glow.withValues(alpha: 0.10),
                          tones.glow.withValues(alpha: 0),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.5),
                          Colors.white.withValues(alpha: 0),
                        ],
                ),
              ),
              child: child,
            ),
    );
  }
}

/// One line in the day's card: what to do now, or what comes next.
class NextLine extends StatelessWidget {
  final IconData icon;
  final String text;

  /// Something to do right now: the line stands out.
  final bool now;

  /// Aesthetic round (16 Nov 2026): everything of the day is started. The
  /// mark is a small sun with a check in the colour of "done", and its
  /// halo opens once (still when the phone asks for no animations): a
  /// quiet thank-you for the work done, no points, no streak.
  final bool done;

  /// Fixer 2: what the halo of [done] marks ([PlayOnce]).
  final String? once;
  const NextLine(
      {super.key,
      required this.icon,
      required this.text,
      this.now = false,
      this.done = false,
      this.once});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final colors = SunColors.of(context);
    final sun = colors.sun;
    final mark = scaledIconSize(context, 28);
    Widget circle = Container(
      width: mark,
      height: mark,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Accessibility review: the amber alone is 2:1 on the light card;
        // the darker rim brings the "now" disc to 3:1 (WCAG 1.4.11).
        border: now && colors.sunEdge != null
            ? Border.all(color: colors.sunEdge!, width: 1.5)
            : null,
        color: now
            ? sun
            : done
                // Batch UI (P075-1): the night's own card colour, not the
                // old #20242A.
                ? Color.alphaBlend(sun.withValues(alpha: dark ? 0.30 : 0.38),
                    dark ? theme.colorScheme.surfaceContainer : Colors.white)
                : theme.colorScheme.surfaceContainerHighest,
      ),
      child: AppIcon(icon,
          size: mark * 18 / 28,
          color: now
              ? Colors.black87
              : done
                  ? colors.good
                  : theme.colorScheme.onSurface),
    );
    if (done) circle = DoneGlow(size: mark, once: once, child: circle);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 16, 8),
      decoration: BoxDecoration(
        color: dark
            ? Colors.black.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(SunRadii.m),
      ),
      child: Row(
        children: [
          circle,
          const SizedBox(width: 12),
          Expanded(
            child: WholeWords(
              child: Text(text,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aesthetic round (16 Nov 2026): a soft sun-coloured halo that opens
/// once around [child] (about 0.9 s) and fades. Decoration only; nothing
/// moves when the phone asks for no animations, and it never repeats
/// while the line stays on the screen.
class DoneGlow extends StatelessWidget {
  final double size;
  final Widget child;

  /// Fixer 2: what the halo marks ([PlayOnce]); null opens it on every
  /// build.
  final String? once;
  const DoneGlow(
      {super.key, required this.size, required this.child, this.once});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) return child;
    final sun = SunColors.of(context).sun;
    return PlayOnce(
      id: once,
      builder: (play) => !play
          ? child
          : TweenAnimationBuilder<double>(
              key: const ValueKey('done_glow'),
              tween: Tween(begin: 0, end: 1),
              // Calm: no longer than the rest of the app's motion.
              duration: SunMotion.medium,
              curve: Curves.easeOutCubic,
              child: child,
              builder: (context, t, child) => CustomPaint(
                painter: _GlowPainter(t, sun),
                child: Transform.scale(
                    // A small nod: 0.85 → 1, settled in the first half,
                    // without overshoot (as PopIn in run_button.dart).
                    scale: 0.85 + 0.15 * SunMotion.enter.transform(
                        (t * 2).clamp(0.0, 1.0)),
                    child: child),
              ),
            ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  final double t;
  final Color sun;
  _GlowPainter(this.t, this.sun);

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * (1 + 0.9 * t);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - t) + 0.5
          ..color = sun.withValues(alpha: 0.55 * (1 - t)));
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.t != t || old.sun != sun;
}

/// "Pak vandaag": one quiet line with a small icon, under what to do now.
/// Also "De zon is terug", with a sun.
class GrabLine extends StatelessWidget {
  final String text;
  final IconData icon;
  const GrabLine({super.key, required this.text, this.icon = Icons.event_available});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: AppIcon(icon,
              size: scaledIconSize(context, 18),
              color: theme.colorScheme.onSurface),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// BACKLOG-UI (review 6, §16.13, kNewLook): a bar grows from the axis in
/// 300 ms when the chart first appears; still when the phone asks for no
/// animations, and as before without the switch.
/// Animation pass (27 Nov): only the first time; a Vandaag/Morgen switch
/// rebuilds the chart, and the bars no longer grow again after the fade.
/// Animation round (implementer 4): the height itself grows (no squashed
/// edge or corners), and a new forecast glides to its new height instead
/// of jumping.
bool _chartGrown = false;

/// For tests: let the bars grow again as on a fresh start.
@visibleForTesting
void resetChartGrowForTest() => _chartGrown = false;

Widget _growUp(BuildContext context, double height,
    Widget Function(double height) bar) {
  if (!newLookEnabled || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
    return bar(height);
  }
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: _chartGrown ? height : 0, end: height),
    duration: const Duration(milliseconds: 300),
    // The first grow eases out; later a new forecast glides in and out.
    curve: _chartGrown ? Curves.easeInOutCubic : Curves.easeOutCubic,
    onEnd: () => _chartGrown = true,
    builder: (_, v, _) => bar(v),
  );
}

/// Hour-by-hour production bars; the window with sun on the panels is a
/// light band behind its bars, with its start and end under it. On today
/// a line marks "now".
class _ProductionChart extends StatelessWidget {
  final DayData data;

  /// Mark the current hour (only on today's chart).
  final bool showNow;
  final bool balkon;
  const _ProductionChart(
      {required this.data, this.showNow = false, this.balkon = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final colors = SunColors.of(context);
    final sun = colors.sun;
    final sunLight = Color.lerp(sun, Colors.white, dark ? 0.25 : 0.4)!;
    // Hours outside the window: still clearly bars, in a paler sun.
    // R3-D (review 6, §3.27): on a grey day they were all but invisible
    // (1.2:1): 60% of the sun's colour, and on a grey day the cloud's.
    final grey = data.plan.sky == DayVerdict.weinigZon;
    // R11B (review 11, #9, WCAG 1.4.11): grey bars in the full cloud
    // colour (3:1 or more), sun bars with a thin edge in the sun text.
    final dim = grey
        ? colors.cloud
        // Review 10 #20: the dark gold is the theme's own (SunColors.dark
        // .mixed), no colour outside the palette.
        : (dark ? colors.mixed : sun).withValues(alpha: 0.60);
    // The day's kWh: under about 1 kWh the chart is a low strip.
    final dayTotal = dayKwh(data.steps, data.acKw);
    final maxKw = max(0.5, data.acKw.fold(0.0, max));
    final ws = data.plan.windowStartUtc;
    final we = data.plan.windowEndUtc;
    // A grey day has little to show: lower bars, no empty band of sky.
    final barHeight = dayTotal < 1
        ? 24.0
        : grey
            ? 40.0
            : ContentWidth.twoColumnsOf(context)
                // Review 6, §17.4 (R3-E): a higher chart on a tablet.
                ? 110.0
                : 76.0;
    final now = utcNow();
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final textScaler = MediaQuery.textScalerOf(context);
    // The hours with production, an hour either side, on even hours, and
    // at least 06-18: no empty evening, and nothing cut off on a long
    // Nordic summer day or an early sunrise.
    var firstHour = 6, lastHour = 18;
    for (var i = 0; i < data.steps.length; i++) {
      if (data.acKw[i] <= 0.05) continue;
      final h = placeFields(data.steps[i].startUtc).hour;
      firstHour = min(firstHour, max(0, h - 1) ~/ 2 * 2);
      lastHour = max(lastHour, min(23, (h + 2) ~/ 2 * 2));
    }
    final shown = [
      for (var i = 0; i < data.steps.length; i++)
        if (placeFields(data.steps[i].startUtc).hour >= firstHour &&
            placeFields(data.steps[i].startUtc).hour <= lastHour)
          i,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    bool inWindow(int i) =>
        ws != null &&
        we != null &&
        !data.steps[i].startUtc.isBefore(ws) &&
        data.steps[i].startUtc.isBefore(we);
    final firstIn = shown.indexWhere(inWindow);
    final lastIn = shown.lastIndexWhere(inWindow);
    final small = theme.textTheme.bodySmall?.copyWith(
        color: muted,
        fontFeatures: const [FontFeature.tabularFigures()]);
    final edge = theme.textTheme.bodySmall?.copyWith(
        color: colors.sunText,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()]);
    // The labels grow with the system font size; as high as one line of
    // bodySmall (14 pt at 20/14, was 18), so the times are never clipped.
    final bs = theme.textTheme.bodySmall;
    final labelHeight =
        textScaler.scale((bs?.fontSize ?? 14) * (bs?.height ?? 20 / 14));
    // "nu" sits above the bars, so the times under them stay free.
    final nowIndex = !showNow
        ? -1
        : shown.indexWhere((i) =>
            !now.isBefore(data.steps[i].startUtc) &&
            now.isBefore(data.steps[i].startUtc.add(data.steps[i].duration)));
    final topHeight = nowIndex < 0 ? 0.0 : labelHeight + 2;
    final bars = <Widget>[];
    for (final (n, i) in shown.indexed) {
      final step = data.steps[i];
      final best = inWindow(i);
      final h = (data.acKw[i] / maxKw).clamp(0.03, 1.0);
      final bar = _growUp(context, barHeight * h, (height) => Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          widthFactor: 0.62,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: best
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [sun, sunLight])
                  : null,
              color: best ? null : dim,
              // The bars of the sun: a thin darker edge (R11B: outside
              // the best hours too).
              border: grey ? null : Border.all(color: colors.sunText),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4), bottom: Radius.circular(1)),
            ),
          ),
        ),
      ));
      bars.add(Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: topHeight,
              child: n == nowIndex
                  ? OverflowBox(
                      maxWidth: textScaler.scale(90),
                      // Near the edges the word grows inwards
                      // ("maintenant" ran off the screen).
                      alignment: n >= shown.length - 3
                          ? Alignment.centerRight
                          : n < 2
                              ? Alignment.centerLeft
                              : Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: ShapeDecoration(
                            color: ink, shape: const StadiumBorder()),
                        child: Text(S.nuLabel,
                            maxLines: 1,
                            softWrap: false,
                            style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.surface)),
                      ),
                    )
                  : null,
            ),
            SizedBox(
              height: barHeight + 10,
              // Every bar sits in the same Stack (animation round,
              // implementer 4): when the hour turns only the line moves,
              // the bars do not grow again from the axis.
              child: Stack(
                children: [
                  Positioned.fill(child: bar),
                  // A line through the current hour, where in the hour it
                  // is now.
                  if (n == nowIndex)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment(
                            now.difference(step.startUtc).inMinutes /
                                    step.duration.inMinutes *
                                    2 -
                                1,
                            0),
                        child: Container(width: 2, color: ink),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            // The hour labels sit in the chart's own layer (below).
            SizedBox(height: labelHeight),
          ],
        ),
      ));
    }
    final chartHeight = topHeight + barHeight + 14 + labelHeight;
    return Column(
      children: [
        // The bars and hour numbers mean nothing read aloud: the window
        // above says it in words (review 7, fix 1: the day's kWh is under
        // "Meer details", not on the card).
        // Time runs left to right, also in Arabic and Hebrew: the axis is
        // a clock scale (like a media timeline), so it is not mirrored.
        ExcludeSemantics(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              height: chartHeight,
              child: LayoutBuilder(builder: (context, box) {
                final colW = box.maxWidth / shown.length;
                final bandLeft = firstIn * colW;
                final bandRight = (lastIn + 1) * colW;
                // Review 6, §1.27 (R6-D2): the axis writes a time as the
                // line above it does ("09:00", not "9:00").
                final startText = ws == null ? '' : _axisTime(placeFields(ws));
                final endText = we == null ? '' : _axisTime(placeFields(we));
                // Both times at the band's edges when they fit, measured
                // as written (review 15 A7: "10:00 AM" is longer than
                // "10:00"), with 8 dp between them; else one label in the
                // middle.
                double width(String t, [TextStyle? style]) {
                  final st = style ?? edge;
                  final p = TextPainter(
                      // Measured as drawn: bold with bold text.
                      text: TextSpan(
                          text: t,
                          style: st == null ? null : asShown(context, st)),
                      textDirection: TextDirection.ltr,
                      textScaler: textScaler,
                      maxLines: 1)
                    ..layout();
                  final w = p.width;
                  p.dispose();
                  return w;
                }
                final apart = bandRight - bandLeft >=
                    width(startText) + width(endText) + 8;
                // A grey day's hour labels, measured as drawn (the 12-hour
                // clock and large text are wider), kept inside the card,
                // and a label skipped when it would touch the one before.
                final greyLabels = <(double, double, String)>[];
                if (firstIn < 0) {
                  var lastRight = double.negativeInfinity;
                  for (final (n, i) in shown.indexed) {
                    final t = placeTime(data.steps[i].startUtc);
                    if (t.hour % 4 != 0 || t.minute != 0) continue;
                    final text = _axisTime(t);
                    final w = min(width(text, small), box.maxWidth);
                    final left = ((n + 0.5) * colW - w / 2)
                        .clamp(0.0, max(0.0, box.maxWidth - w))
                        .toDouble();
                    if (left < lastRight + 6) continue;
                    greyLabels.add((left, w, text));
                    lastRight = left + w;
                  }
                }
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (firstIn >= 0)
                      Positioned(
                        top: topHeight,
                        left: bandLeft,
                        width: bandRight - bandLeft,
                        height: barHeight + 10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            // Verfijning 2026-11: the band is fuller at
                            // the ground and thinner at the top, like
                            // light rising from the panels.
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: dark
                                  ? [
                                      Colors.white.withValues(alpha: 0.04),
                                      Colors.white.withValues(alpha: 0.09),
                                    ]
                                  : [
                                      Colors.white.withValues(alpha: 0.5),
                                      Colors.white.withValues(alpha: 0.85),
                                    ],
                            ),
                            border: Border.all(
                                color:
                                    sun.withValues(alpha: dark ? 0.3 : 0.35)),
                            borderRadius:
                                BorderRadius.circular(SunRadii.xs),
                          ),
                        ),
                      ),
                    // The ground line.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: topHeight + barHeight + 10,
                      child: Container(
                          height: 1, color: ink.withValues(alpha: 0.12)),
                    ),
                    Positioned.fill(child: Row(children: bars)),
                    // Without a window (a grey day) every fourth hour, to
                    // read the bars by.
                    for (final (left, w, text) in greyLabels)
                      Positioned(
                        left: left,
                        width: w,
                        top: topHeight + barHeight + 14,
                        height: labelHeight,
                        child: Text(text,
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: small),
                      ),
                    if (firstIn >= 0 && apart) ...[
                      Positioned(
                        left: bandLeft,
                        top: topHeight + barHeight + 14,
                        height: labelHeight,
                        child: Text(startText, maxLines: 1, style: edge),
                      ),
                      Positioned(
                        right: box.maxWidth - bandRight,
                        top: topHeight + barHeight + 14,
                        height: labelHeight,
                        child: Text(endText, maxLines: 1, style: edge),
                      ),
                    ] else if (firstIn >= 0)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: topHeight + barHeight + 14,
                        height: labelHeight,
                        child: Align(
                          alignment: Alignment(
                              ((bandLeft + bandRight) / box.maxWidth - 1)
                                  .clamp(-1.0, 1.0),
                              0),
                          // Both times stay readable with large text: the
                          // band shrinks a little rather than losing the end.
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('$startText–$endText',
                                  maxLines: 1, style: edge)),
                        ),
                      ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

/// A time on the chart's axis, written as everywhere else on the card
/// ("09:00", "16:30"; review 6, §1.27).
String _axisTime(DateTime wall) => hhmm(wall);

/// "Meer details": the small print of the day after one tap, so the
/// screen keeps one figure and one action per appliance
/// (internal notes §0). Nothing to tell: nothing shown.
class DetailsLink extends StatelessWidget {
  final List<String> lines;

  /// r5-g (review 5, §5.1): lines with a control of their own (the home
  /// battery's evening with its (i)), after [lines].
  final List<Widget> extras;

  /// The link's own words; null: "Meer details". The price part under a
  /// sun plan says "Stroom en prijs", so Today never shows two links
  /// that both read "Meer details" (14 December 2026).
  final String? label;
  const DetailsLink(
      {super.key, required this.lines, this.extras = const [], this.label});

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty && extras.isEmpty) return const SizedBox.shrink();
    return Container(
      // Spacing standard (21 Nov 2026): no margin: the 48 dp touch area
      // already leaves about 14 of air under the text, which reads as the
      // 12 between blocks (with 12 more it looked like a hole).
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const ValueKey('meer_details'),
        // R3-D (review 6, §3.26): no margin of its own: it starts where
        // the text around it starts; the touch area stays 48.
        style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(end: 12),
            minimumSize: const Size(48, 48)),
        // Not the (i) of "Zo rekenen we" right above it: another sheet.
        icon: const AppIcon(Icons.more_horiz),
        label: Text(label ?? S.meerDetails),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          sheetAnimationStyle: stillSheetStyle(context),
          showDragHandle: true,
          isScrollControlled: true,
          // Edge to edge: a tall sheet stops below the status bar.
          useSafeArea: true,
          builder: (context) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(l,
                          style: Theme.of(context).textTheme.bodyLarge),
                    ),
                  for (final e in extras)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: e),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
