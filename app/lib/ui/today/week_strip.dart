// The coming days at a glance ("Komende dagen").
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/day_plan.dart' show DayVerdict;
import '../../core/habits.dart';
import '../../core/place_clock.dart' show clockAt, windowText;
import '../../core/season.dart' show isPolarNight;
import '../../core/week_ahead.dart';
import '../../core/temp_unit.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../appliance_icons.dart';
import '../icon_scale.dart';
import '../sky_art.dart';
import '../theme.dart';
import 'day_cards.dart';
import 'extras.dart';
import '../whole_words.dart';
import '../app_icon.dart';
import '../today.dart' show awayText;
import '../section_heading.dart';
import '../modal_motion.dart';

/// The coming days at a glance, with the day worth waiting for marked.
/// Hidden when the forecast does not reach far enough to compare.
class WeekStrip extends StatelessWidget {
  final WeekOutlook week;

  /// The tab shown: on Morgen, tomorrow's cell is "you are here".
  final int tab;

  /// Tapping tomorrow opens its plan.
  final VoidCallback onTomorrow;

  /// The week's proposal (core/habits.dart): its appliances as small icons
  /// under the days, and the counts per week under the strip. Null: none.
  final (WeekProposal, Map<String, Habit>)? proposal;
  final Settings settings;

  /// After the counts per week changed ("Aanpassen").
  final VoidCallback onHabitsChanged;

  /// Without panels (the sun card, sky_card.dart): only the weather. No
  /// day "worth waiting for" (nothing is saved by waiting), each day's
  /// highest temperature under its bar, and no title of its own (the
  /// card has one).
  final bool weatherOnly;

  /// After the first week (review 4, nr. 18): what the bars mean and how
  /// sure the days are sit behind an (i) by the title, not under the strip.
  final bool legendFolded;

  /// Fixer 6 (R10): whether the advice above the strip is to wait. False
  /// when known cheap hours, the least dear moment or the battery (off-grid)
  /// go first (kernflow B6): then no later day is marked "beste".
  final bool headWaits;
  const WeekStrip(
      {super.key, required this.week,
      required this.tab,
      required this.onTomorrow,
      this.proposal,
      required this.settings,
      required this.onHabitsChanged,
      this.weatherOnly = false,
      this.legendFolded = false,
      this.headWaits = true});

  /// The legend behind the (i): the same two lines.
  void _showLegend(BuildContext context) => showDialog<void>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (context) => AlertDialog(
          title: WholeWordsText(S.komendeDagen, maxWidth: dialogTitleWidth(context)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(
                        width: 28,
                        child: _SunBar(fraction: 0.6, legend: true)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(S.zonBalkUitleg)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(S.weekOnzeker),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(S.begrepen)),
          ],
        ),
      );

  /// R5-B (user test): a later day, tapped: its word, the hours with the
  /// most sun (when the forecast has them) and when its plan comes.
  Future<void> _showDay(BuildContext context, DayOutlook d) {
    final picks = _picks(d);
    // A day away: nothing is planned then, so no "plan komt".
    final away = settings.awayOn(d.day);
    final until = away ? settings.awayPeriod(d.day)?.until : null;
    return showDialog<void>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (context) => AlertDialog(
          key: ValueKey('dag_uitleg_${d.index}'),
          title: WholeWordsText(
              S.veld(_capitalised(S.weekdagLang(d.day.weekday)),
                  _verdictText(d)),
              maxWidth: dialogTitleWidth(context)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (picks.isNotEmpty) ...[
                  Text(_capitalised(S.voorstelLabel(
                      S.joinNames(picks.map(S.applianceName))))),
                  const SizedBox(height: 8),
                ],
                if (away && until != null) ...[
                  Text(awayText(until, offGrid: settings.offGrid != null)),
                  const SizedBox(height: 8),
                ] else ...[
                  if (d.usable && d.blockKwh > 0) ...[
                    Text(S.dagMeesteZon(windowText(d.fromUtc!, d.toUtc!)),
                        semanticsLabel: S.dagMeesteZon(S.tijdVanTot(
                            clockAt(d.fromUtc!), clockAt(d.toUtc!)))),
                    const SizedBox(height: 8),
                  ],
                  Text(S.dagPlanKomt),
                  const SizedBox(height: 8),
                ],
                Text(S.weekOnzeker),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(S.begrepen)),
          ],
        ),
      );
  }

  /// A day's word, "(geschat)" when estimated from the clouds: the same
  /// in the dialog's title as on the tile and in the spoken label.
  String _verdictText(DayOutlook d) {
    final w = verdictLabel(d.sky);
    return d.estimated ? S.verdictGeschat(w) : w;
  }

  /// A day's highest temperature, whole degrees, when shown: °C, or °F
  /// for a place in the United States ([usesFahrenheit]).
  int? _temp(DayOutlook d) => weatherOnly && d.maxTempC != null
      ? shownTemp(d.maxTempC!, fahrenheit: usesFahrenheit(settings.placeCc))
      : null;

  /// The appliances proposed on day [d], in the order of the settings.
  List<String> _picks(DayOutlook d) {
    final p = proposal?.$1;
    if (p == null) return const [];
    return [
      for (final a in p.items)
        if (!a.done && a.days.any((x) => x.index == d.index)) a.applianceId
    ];
  }

  @override
  Widget build(BuildContext context) {
    final coming = week.coming;
    if (coming.length < 3) return const SizedBox.shrink();
    // Update 1, C32 (u1today): counted from the day shown, as the advice
    // above the strip (lowSunAdvice(tab)): on Morgen from tomorrow, so
    // both name the same day.
    // update 4 (a50 #8): "beste" only where the advice above is to wait:
    // the day shown is grey (no window or "weinig zon"). On a good day
    // the card says to run today; a "beste" tile on a later day pulled
    // the other way (the app never says to wait from a good day).
    final shown = tab < week.days.length ? week.days[tab] : null;
    final waits = headWaits &&
        shown != null &&
        (shown.verdict == DayVerdict.weinigZon || !shown.windowed);
    final best = weatherOnly || !waits ? null : week.bestAfter(tab);
    // How much sun each day has, as a bar: its length follows the day's
    // word first ([sunBarFraction]; review 6, §3.8), and within one word
    // the sunniest day shown, so days with the same word still look
    // different (brainstorm §3.1).
    final most = coming.map((d) => d.blockKwh).reduce(max);
    // r5-a (review 5, §2.9): never "beste" or "meeste zon" on a day
    // away (core/day_inputs.dart leaves those out of the best day).
    // Picked among the days at home, so the mark moves on to the
    // sunniest of those (as [bestWashDay]).
    final top = best == null
        ? standsOut([
            for (final d in coming)
              if (d.index > tab && !settings.awayOn(d.day)) d
          ], floorKwh: week.floorKwh)
        : null;
    // R5-B (user test: "is maandag nu goed of niet?"): never "beste" or
    // "meeste zon" on a day whose own word is "weinig zon". The advice
    // above the strip still names the day worth waiting for.
    bool marked(DayOutlook d) => d.verdict != DayVerdict.weinigZon;
    final bestMark = best != null && marked(best) ? best : null;
    final topMark = top != null && marked(top) ? top : null;
    // Fixer 6 (R14): a "meeste zon" mark beyond the days the advice may
    // wait for ([kWaitMaxDays]) keeps "Hoe verder weg, hoe onzekerder."
    // in view, also after the first week.
    // V14 (ronde 6, AC): counted from the forecast's own day.
    final farMark = topMark != null && !withinWait(topMark, tab);
    // Fixer 6 (R14): sunlight estimated from clouds for a coming day: said
    // under the strip, as the day's card says "(geschat)".
    final estimated = coming.any((d) => d.estimated);
    final theme = Theme.of(context);
    // update 4 (a50 #8): not when the advice names a day ([best], also
    // a "weinig zon" day without its mark): its longer bar backs it up.
    final same = !weatherOnly &&
        best == null &&
        bestMark == null &&
        topMark == null &&
        coming.every((d) =>
            d.sky == coming.first.sky && _picks(d).isEmpty);
    // With the largest system fonts seven narrow columns cannot hold the
    // words: one row per day instead.
    // R3-D (review 6, §3.11): from about 118% already (was 143%): the
    // words under the days stay readable instead of touching.
    final largeText = MediaQuery.textScalerOf(context).scale(14) >= 16.5;
    Widget cell(DayOutlook d, bool rows) {
      final here = tab == 1 && d.index == 1;
      final child = rows
          ? _dayRow(context, d, d == bestMark, here, d == topMark, most)
          : _dayCell(context, d, d == bestMark, here,
              bestMark != null || topMark != null, d == topMark, most);
      // P012-6: the gap between the tiles stays outside the tap area,
      // so a shaky tap on one day does not open the next.
      Widget gap(Widget w) => rows
          ? w
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2), child: w);
      if (here || (weatherOnly && d.index != 1)) return gap(child);
      // R5-B (user test): every day can be tapped. Tomorrow opens its
      // plan; a later day says what is known about it and when its plan
      // comes.
      return gap(InkWell(
        key: ValueKey('dag_tik_${d.index}'),
        borderRadius: BorderRadius.circular(SunRadii.m),
        onTap: d.index == 1 ? onTomorrow : () => _showDay(context, d),
        child: child,
      ));
    }

    return Padding(
      // Spacing standard (21 Nov 2026): the title 24 under the block above
      // (which carries 12), and 12 below, as every block.
      padding: weatherOnly
          ? const EdgeInsets.only(top: 12)
          : const EdgeInsets.only(top: 12, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!weatherOnly && legendFolded)
            Row(
              children: [
                Expanded(
                    child: SectionHeading(
                        child: Text(S.komendeDagen,
                            style: theme.textTheme.titleMedium))),
                IconButton(
                  key: const ValueKey('zon_balk_info'),
                  tooltip: S.balkUitlegKnop,
                  icon: const AppIcon(Icons.info_outline),
                  onPressed: () => _showLegend(context),
                ),
              ],
            )
          else if (!weatherOnly) ...[
            SectionHeading(
                child: Text(S.komendeDagen,
                    style: theme.textTheme.titleMedium)),
            const SizedBox(height: 8),
          ],
          // Review 7, fix 2: days that all say the same word get one
          // line ("Vanaf morgen: wisselend tot en met donderdag.", SCEN
          // #10). Owner, 28 Nov 2026: the day pictures stay under it, so
          // the coming days are always visible at a glance.
          if (same)
            Padding(
              key: const ValueKey('week_een_regel'),
              padding: const EdgeInsets.only(bottom: 8),
              // Polar night on every coming day: say the sun does not
              // rise, not "weinig zon tot en met …" (as if it would).
              child: Text(
                  coming.every((d) => isPolarNight(d.day, settings.lat))
                      ? S.zonKomtNietOpRegel(
                          goedkoop: settings.priceVariesInDay)
                      : S.gelijkeDagen(S.dagKort(coming.first.sky),
                          coming.last.day.weekday),
                  style: theme.textTheme.bodyLarge),
            ),
          // On a small phone a long word ("wisselend", "vaihtelevaa") was
          // drawn at 7 or 8 points to fit its narrow tile: rows there too.
          LayoutBuilder(
            builder: (context, box) => largeText ||
                    !_wordsFit(context, coming, box.maxWidth / coming.length)
                ? Column(children: [for (final d in coming) cell(d, true)])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final d in coming) Expanded(child: cell(d, false)),
                    ],
                  ),
          ),
          // R3-D (review 6, §3.14): not in a week without one usable
          // day (today counts too): counts per week say nothing then.
          if (proposal != null &&
              week.days.any((d) =>
                  d.verdict != DayVerdict.weinigZon || _picks(d).isNotEmpty))
            _perWeek(context),
          // Weather only (one price), after the first week: the key behind
          // (i), as with panels (r5-b, review 5, §5.5).
          if (weatherOnly && legendFolded && most > 0)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                key: const ValueKey('zon_balk_info'),
                tooltip: S.balkUitlegKnop,
                icon: const AppIcon(Icons.info_outline),
                onPressed: () => _showLegend(context),
              ),
            ),
          // What the bars mean (usability review of 6 November 2026,
          // point 5): a bar of its own as the key, then the words.
          if (most > 0 && !legendFolded && !same) ...[
            const SizedBox(height: 8),
            Row(
              key: const ValueKey('zon_balk_uitleg'),
              children: [
                const SizedBox(
                    width: 28, child: _SunBar(fraction: 0.6, legend: true)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(S.zonBalkUitleg,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ),
              ],
            ),
          ],
          if (!legendFolded || farMark) ...[
            const SizedBox(height: 8),
            Text(S.weekOnzeker,
                key: const ValueKey('week_onzeker'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
          if (estimated) ...[
            const SizedBox(height: 8),
            Text(S.schattingBewolking,
                key: const ValueKey('week_geschat'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }

  /// The day with the most sun, named "meeste zon" when no day is the
  /// best one to wait for and it clearly stands out from the others (as
  /// the weekly message does, [kStandOutFactor] × the median). Null when
  /// the days are about the same, or when even the sunniest day stays
  /// under [floorKwh] (as [bestWashDay] and the weekly message: never
  /// marked when no advice calls the day worth it).
  @visibleForTesting
  static DayOutlook? standsOut(List<DayOutlook> days,
      {double floorKwh = 0}) {
    if (days.length < 2) return null;
    final most = days.map((d) => d.blockKwh).reduce(max);
    if (most <= 0 || most < floorKwh) return null;
    final sorted = [for (final d in days) d.blockKwh]..sort();
    final mid = sorted.length ~/ 2;
    final median = sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
    if (most < kStandOutFactor * median) return null;
    final pick = days.firstWhere((d) => d.blockKwh == most);
    // update 4 (a50 #8): never on a day next to one with a better word
    // ("meeste zon" on "Wisselend" beside "Zonnig", with the shorter
    // bar): the word comes first, as in [bestWashDay].
    // a25fix1 (week-1): ranked by [DayOutlook.useVerdict], so a day
    // without a window (the heat pump takes the sun) never stands out
    // over one with a window.
    if (days.any((d) => d.useVerdict.index < pick.useVerdict.index)) {
      return null;
    }
    return pick;
  }

  /// "Per week" with each appliance's icon and count, so the line is
  /// also the key to the icons under the days; then "Aanpassen". Each
  /// appliance stays in one piece when the line wraps.
  Widget _perWeek(BuildContext context) {
    final theme = Theme.of(context);
    final habits = proposal!.$2;
    final shown = [
      for (final h in habits.values)
        if (h.perWeek > 0) h
    ];
    final learned =
        shown.any((h) => h.source == HabitSource.learned);
    // R5-B (user test: "dat heb ik nooit gezegd"): the usual numbers,
    // never asked: say that they are an assumption.
    final assumed = shown.isNotEmpty &&
        shown.every((h) => h.source == HabitSource.standard);
    final style = theme.textTheme.bodyMedium;
    final Widget text = shown.isEmpty
        ? Text(S.geenVoorstel, style: style)
        : Semantics(
            container: true,
            label: S.voorstelPerWeek(
                S.joinNames(shown.map((h) =>
                    '${S.applianceName(h.applianceId)} ${h.perWeek}×')),
                geleerd: false),
            excludeSemantics: true,
            child: Wrap(
              spacing: 16,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final h in shown)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _icon(context, h.applianceId),
                      const SizedBox(width: 4),
                      // On a narrow screen a long name wraps inside.
                      Flexible(
                        child: Text(
                            '${S.applianceName(h.applianceId)} ${h.perWeek}×',
                            style: style),
                      ),
                    ],
                  ),
              ],
            ),
          );
    final button = TextButton(
      onPressed: () =>
          adjustHabits(context, habits, settings, onHabitsChanged),
      child: Text(S.voorstelAanpassen),
    );
    // "Per week" and "Aanpassen" on one row; the appliances below it
    // with the full width (a long name never pushes the button away).
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(S.perWeekKop,
                  style: style?.copyWith(fontWeight: FontWeight.w600)),
            ),
            button,
          ]),
          text,
          if (assumed) ...[
            const SizedBox(height: 4),
            Text(S.perWeekAanname,
                key: const ValueKey('per_week_aanname'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
          if (learned) ...[
            const SizedBox(height: 4),
            Text(S.perWeekGeleerd,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }

  /// One appliance's icon, as under the days. Grows with the system
  /// font, as the words around it.
  Widget _icon(BuildContext context, String id) => AppIcon(applianceIcon(id),
      size: min(32.0, MediaQuery.textScalerOf(context).scale(22)),
      color: Theme.of(context).colorScheme.onSurface);

  /// The proposed appliances of a day as icons (read aloud with the day,
  /// see [_semantics]; the "Per week" line under the strip is their key).
  /// At most three icons wide: with many appliances the Wrap breaks to a
  /// next line instead of squeezing the day's column beside it.
  Widget _icons(BuildContext context, List<String> ids) => ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth:
                3 * min(32.0, MediaQuery.textScalerOf(context).scale(22)) + 4),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 2,
          runSpacing: 2,
          children: [for (final id in ids) _icon(context, id)],
        ),
      );

  /// Tomorrow keeps its name, also on the Morgen tab.
  String _label(DayOutlook d) =>
      d.index == 1 ? S.morgen : S.weekdagKort(d.day.weekday);

  /// The look of a day (R3-D, review 6, §3.10): every tile has the same
  /// form. Only the best day carries colour (a sun edge and tint); the
  /// day shown (Morgen tab) is a flat, slightly darker field without an
  /// edge; tomorrow, the one day that can be tapped, has a small arrow
  /// under its name instead of a card of its own.
  BoxDecoration _box(
      BuildContext context, DayOutlook d, bool isBest, bool here) {
    final scheme = Theme.of(context).colorScheme;
    final sun = SunColors.of(context);
    return BoxDecoration(
      color: isBest
          ? Color.alphaBlend(
              sun.sun.withValues(alpha: 0.16), scheme.surfaceContainerLow)
          : here
              ? scheme.surfaceContainerHighest
              : null,
      borderRadius: BorderRadius.circular(SunRadii.m),
      border: isBest
          ? Border.all(color: sun.sunText, width: 2)
          // The same room as a border, so every icon lines up.
          : Border.all(color: Colors.transparent, width: 2),
    );
  }

  /// The word under a day (R3-D, review 6, §3.11: never under 12 sp).
  /// Uncertainty is told by the footnote.
  TextStyle? _wordStyle(BuildContext context, DayOutlook d) =>
      Theme.of(context).textTheme.labelMedium;

  /// What a tile takes off its column at the sides: 2 dp between the
  /// tiles, its edge of 2 and its padding of 1 on both sides.
  static const _tileSides = 2 * (2.0 + 2.0 + 1.0);

  /// The smallest a tile's word may get before the days become rows.
  static const _smallestWord = 10.5;

  /// Whether every day's word fits a tile [column] wide without getting
  /// smaller than [_smallestWord].
  bool _wordsFit(
      BuildContext context, List<DayOutlook> days, double column) {
    for (final d in days) {
      final style = asShown(
          context,
          DefaultTextStyle.of(context)
              .style
              .merge(_wordStyle(context, d)));
      final size = wholeWordsFontSize(
          S.dagKortTegel(d.sky), style, column - _tileSides,
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context));
      if ((size ?? 12) < _smallestWord) return false;
    }
    return true;
  }

  Widget _semantics(BuildContext context, DayOutlook d, bool isBest,
      bool here, Widget child, {bool isTop = false}) {
    final picks = _picks(d);
    return Semantics(
      // Fixer 77 (r202): tomorrow's spoken name holds the shown word
      // "Morgen" (WCAG 2.5.3, label in name), then the weekday.
      label: '${d.index == 1 ? '${S.morgen}${S.listSeparator}' : ''}'
          '${S.veld(S.weekdagLang(d.day.weekday), _verdictText(d))}'
          '${isBest ? '${S.listSeparator}${S.besteLabel}' : ''}'
          '${isTop ? '${S.listSeparator}${S.meesteZon}' : ''}'
          '${_temp(d) == null ? '' : '${S.listSeparator}${S.tempTot(_temp(d)!, fahrenheit: usesFahrenheit(settings.placeCc))}'}'
          '${picks.isEmpty ? '' : '${S.listSeparator}${S.voorstelLabel(S.joinNames(picks.map(S.applianceName)))}'}',
      // Tomorrow opens its plan; on the Morgen tab it is the day shown.
      button: !here && (d.index == 1 || !weatherOnly),
      selected: here,
      excludeSemantics: true,
      child: child,
    );
  }

  Widget _dayCell(BuildContext context, DayOutlook d, bool isBest, bool here,
      bool anyLabel, bool isTop, double most) {
    final textScaler = MediaQuery.textScalerOf(context);
    final picks = _picks(d);
    return _semantics(
      context,
      d,
      isBest,
      here,
      isTop: isTop,
      Column(children: [
      Container(
        // P012-6: the 2 dp beside the tile sit outside its tap area
        // (`cell` in build).
        padding: const EdgeInsets.fromLTRB(1, 8, 1, 8),
        decoration: _box(context, d, isBest, here),
        child: Column(
          children: [
            // One word ("Tomorrow"): smaller rather than cut off, and
            // never against the tile's edge (UX review 3, idea 11).
            // The same height on every day: a shrunk "Morgen" pulled its
            // sky and bar 2 dp above the others.
            Container(
              height: textScaler.scale(20),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_label(d),
                    maxLines: 1,
                    style: here
                        ? const TextStyle(fontWeight: FontWeight.w700)
                        : null),
              ),
            ),
            // R3-D (review 6, §3.10): tomorrow can be tapped: a small
            // arrow under its name. The same room on every day.
            SizedBox(
              height: 12,
              child: d.index == 1 && !here
                  // Fixer 6 (R12): a tap goes to the Morgen tab, not
                  // open below: a sideways chevron, as a link.
                  ? AppIcon(Icons.chevron_right,
                      key: const ValueKey('morgen_pijl'),
                      // Fits its 12-high room, not 2 over.
                      size: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)
                  : null,
            ),
            // Aesthetic round (16 Nov): the sky grows with large text.
            SkyArt(
                mood: moodOf(d.sky),
                size: scaledIconSize(context, 34),
                onCard: true),
            // Two lines for every day, so the icons stay in one row.
            SizedBox(
              height: textScaler.scale(16) * 2,
              // One long word shrinks a little instead of breaking in
              // the middle; words with a space take two lines (R3-D,
              // §3.11). Review 9 #6/#15 (R9B): no soft hyphens (Flutter
              // draws no hyphen there); a short word per language
              // ([Strings.dagKortTegel]).
              child: S.dagKortTegel(d.sky).contains(' ') ||
                      // Japanese on two lines; on one line "partly sunny"
                      // shrank to 6 points.
                      breaksAnywhere(S.dagKortTegel(d.sky))
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(S.dagKortTegel(d.sky),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: _wordStyle(context, d)))
                  : Padding(
                      padding: EdgeInsets.zero,
                      child: Align(
                      alignment: Alignment.topCenter,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(S.dagKortTegel(d.sky),
                            maxLines: 1,
                            style: _wordStyle(context, d)),
                      ),
                    )),
            ),
            if (most > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
                child: _SunBar(
                    fraction: dayBarFraction(d, most)),
              ),
            if (_temp(d) case final t?)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                // "7°" keeps its order in Arabic and Hebrew too.
                child: Text('$t°',
                    key: ValueKey('temp_${d.index}'),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium),
              ),
            // The "beste" or "meeste zon" row only when some day has one;
            // two lines for a long word, the same height on every day.
            if (anyLabel)
              SizedBox(
                height: textScaler.scale(16) * 2,
                child: Text(
                  isBest
                      ? S.besteLabel
                      : isTop
                          ? S.meesteZon
                          : '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: SunColors.of(context).sunText,
                      fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
      if (picks.isNotEmpty) ...[
        const SizedBox(height: 8),
        _icons(context, picks),
      ],
      ]),
    );
  }

  Widget _dayRow(BuildContext context, DayOutlook d, bool isBest, bool here,
      bool isTop, double most) {
    final theme = Theme.of(context);
    final mark = isBest
        ? S.besteLabel
        : isTop
            ? S.meesteZon
            : null;
    return _semantics(
      context,
      d,
      isBest,
      here,
      isTop: isTop,
      Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        decoration: _box(context, d, isBest, here),
        // The icon first, then the day and its word under each other:
        // a long day name keeps the full width.
        child: Row(
          children: [
            // Aesthetic round (16 Nov): the sky grows with large text.
            SkyArt(
                mood: moodOf(d.sky),
                size: scaledIconSize(context, 34),
                onCard: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      d.index == 1
                          ? S.morgen
                          : _capitalised(S.weekdagLang(d.day.weekday)),
                      style: here
                          ? const TextStyle(fontWeight: FontWeight.w700)
                          : null),
                  Text(
                  [
                    d.estimated
                        ? S.verdictGeschat(S.dagKort(d.sky))
                        : S.dagKort(d.sky),
                    ?mark,
                    if (_temp(d) case final t?) '\u2066$t°\u2069',
                  ].join(' · '),
                  style: mark != null
                      ? theme.textTheme.bodyMedium?.copyWith(
                          color: SunColors.of(context).sunText,
                          fontWeight: FontWeight.w600)
                      : null),
                  if (most > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 2),
                      // At most 160 wide: narrower on a small screen with
                      // large text, never past the column.
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: _SunBar(
                    fraction: dayBarFraction(d, most))),
                    ),
                ],
              ),
            ),
            if (_picks(d).isNotEmpty) ...[
              const SizedBox(width: 8),
              _icons(context, _picks(d)),
            ],
            // Tomorrow can be tapped, as in the tile ([_dayCell]): the
            // same sideways chevron, here at the row's end.
            if (d.index == 1 && !here) ...[
              const SizedBox(width: 8),
              AppIcon(Icons.chevron_right,
                  key: const ValueKey('morgen_pijl'),
                  size: scaledIconSize(context, 24),
                  color: theme.colorScheme.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}

/// "donderdag" → "Donderdag": a day name that starts a line.
String _capitalised(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// Review 6, §3.8 (R6-D2): the length of a day's sun bar, 0 to 1. The bar
/// was relative to the sunniest day shown, so in a grey week five days of
/// "weinig zon" had five full bars: the picture said "much" where the word
/// said "little". Now the word sets the range (little sun: a short bar,
/// mixed: about half, sunny: long) and [blockKwh] against the sunniest
/// day shown ([most]) the place within it: a bar never contradicts its
/// word, and days with the same word still differ.
double sunBarFraction(DayVerdict verdict, double blockKwh, double most) {
  if (most <= 0 || blockKwh <= 0) return 0;
  final rel = (blockKwh / most).clamp(0.0, 1.0);
  final (from, to) = switch (verdict) {
    DayVerdict.weinigZon => (0.06, 0.30),
    DayVerdict.wisselend => (0.40, 0.65),
    DayVerdict.zonnig => (0.75, 1.0),
  };
  return from + (to - from) * rel;
}

/// [sunBarFraction] of [d]. A sunny day on a set too small for the
/// appliances has no block of its own ([DayOutlook.skyVerdict]): the
/// shortest bar of its word, never an empty one under "zonnig".
double dayBarFraction(DayOutlook d, double most) =>
    d.skyVerdict != null && d.blockKwh <= 0 && most > 0
        ? sunBarFraction(d.sky, most * 1e-9, most)
        : sunBarFraction(d.sky, d.blockKwh, most);

/// How much sun a day has ([sunBarFraction]): a filled part on a track.
/// The length tells it, not the colour (colour-blind safe); the words and
/// "beste" say the rest.
class _SunBar extends StatelessWidget {
  final double fraction;

  /// The key under the strip, not a day's bar.
  final bool legend;
  const _SunBar({required this.fraction, this.legend = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A day with a little sun still shows a sliver.
    final f = fraction <= 0 ? 0.0 : fraction.clamp(0.06, 1.0);
    final sun = SunColors.of(context);
    // Review 6, §3.8 (UI-15): the sun's own colour with a darker edge on a
    // quiet track; rust-brown on a grey outline read as a warning.
    // Colours 2026-11: the light edge is SunColors.sunEdge (3:1 on the
    // paper); the dark sun is firm enough and keeps its light rim.
    return Container(
      key: ValueKey(legend ? 'zon_balk_sleutel' : 'zon_balk'),
      // R3-D (review 6, §3.9): 6 dp high.
      height: 6,
      decoration: BoxDecoration(
        color: scheme.outlineVariant,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: f,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: sun.sun,
              border: Border.all(color: sun.sunEdge ?? sun.sunText),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      ),
    );
  }
}
