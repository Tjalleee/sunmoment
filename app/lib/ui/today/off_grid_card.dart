library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/off_grid.dart';
import '../../core/place_clock.dart' show hhmm, unitText;
import '../../l10n/strings.dart';
import '../theme.dart';
import '../why_sheet.dart';
import '../whole_words.dart';
import '../app_icon.dart';
import '../stepped_slider.dart';
import '../modal_motion.dart';
import '../section_heading.dart';
import '../icon_scale.dart' show scaledIconSize;

/// Off-grid (core/off_grid.dart): the battery instead of money. How full
/// it is now and tonight, what is over or short on the day shown, a word
/// about grey days ahead, and the coming days as +/− kWh and ±%.
class OffGridCard extends StatelessWidget {
  final OffGridOutlook outlook;

  /// 0 = today, 1 = tomorrow.
  final int tab;
  final VoidCallback onLevel;

  /// "Generator" (r4-m5): the user's generator run on the day shown.
  final VoidCallback? onGenerator;

  /// The day's card already says when it gets tight ([batteryBeforeWaiting]):
  /// not twice.
  final bool greyAheadSaid;

  /// update 4 (#18): a washing machine or dryer is in the plan; without
  /// one the card never says "de was" (GROUP-L).
  final bool laundry;

  /// P009-4 (open findings, 30 Nov 2026): the place the weather is for.
  /// A boat or camper moves and the app has no GPS, so "Meer details"
  /// and the sum say for which place the sun is counted.
  final String? placeName;
  const OffGridCard(
      {super.key, required this.outlook,
      required this.tab,
      required this.onLevel,
      this.onGenerator,
      this.greyAheadSaid = false,
      this.laundry = true,
      this.placeName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sun = SunColors.of(context);
    final note = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final days = outlook.days;
    final day = tab < days.length ? days[tab] : null;
    final isToday = tab == 0;
    final now = outlook.nowKwh;
    // Fixer 44 (r113): without a reading the level is a guess; no
    // percentage in large type that reads as measured (as the evening
    // message), but the estimate note as the first line.
    final levels = outlook.estimated
        ? ''
        : [
            if (isToday && now != null) S.ogNu(outlook.pct(now)),
            if (day != null)
              S.ogAvond(outlook.pct(day.endKwh), isToday: isToday),
          ].join('\u00A0· ');
    final String? status;
    final Color? statusColor;
    if (day == null) {
      status = null;
      statusColor = null;
    } else if (day.tight) {
      status = S.ogTekort(isToday: isToday);
      statusColor = sun.warn;
    } else if (day.surplus) {
      status = laundry
          ? S.ogOver(S.decimal(day.spareKwh), isToday: isToday)
          : S.ogOverApparaten(S.decimal(day.spareKwh), isToday: isToday);
      // Review 6, §16.2 (R3-E): good news in the colour of good; orange
      // words mean the sun and "beste" only.
      statusColor = sun.good;
    } else {
      status = S.ogGenoeg(isToday: isToday);
      statusColor = null;
    }
    // Grey days ahead: said in advance, from the day after tomorrow on
    // (tomorrow's own shortage is the line above, on its tab).
    final ahead = outlook.firstTightAhead;
    final greyAhead = isToday &&
        !greyAheadSaid &&
        day != null &&
        !day.tight &&
        ahead != null &&
        ahead >= 1
        ? days[ahead].day
        : null;
    return Card(
      key: const ValueKey('offgrid_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(Icons.battery_charging_full,
                  size: scaledIconSize(context, 20), color: sun.sunText),
              const SizedBox(width: 8),
              Expanded(
                child: SectionHeading(child: WholeWords(child: Text(S.ogKaartTitel,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600)))),
              ),
              // How the day's battery is counted (design §0b).
              if (day != null)
                SumInfoButton(
                    key: const ValueKey('som_offgrid'),
                    why: () {
                      String k(double v) => S.decimal(v, digits: 1);
                      return Why(
                        title: S.zoRekenenWe,
                        lines: [
                          if (placeName case final p? when p.isNotEmpty)
                            WhyLine(S.ogWeerVoor(p)),
                          WhyLine(S.ogSom(
                              k(day.pvKwh), k(day.baseKwh), k(day.loadKwh))),
                          WhyLine(S.ogSomBatterij(
                              k(day.startKwh), k(day.endKwh))),
                          if (day.generatorKwh > 0)
                            WhyLine(S.ogGenerator(k(day.generatorKwh))),
                          WhyLine(S.ogSomKrap(k(outlook.setup.reserveKwh))),
                        ],
                        uncertain: [
                          if (outlook.estimated) S.ogGeschat,
                          // R6-B (review 6, §1.13): the battery's loss,
                          // and where the figure comes from.
                          offGridRoundTripLine(outlook.setup.chem),
                        ],
                        sources: [S.weerdata],
                      );
                    }),
            ]),
            if (levels.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(levels, style: theme.textTheme.titleMedium),
            ],
            // Honest about the level: an estimate, until it is set.
            if (outlook.estimated) ...[
              const SizedBox(height: 8),
              Text(S.ogGeschat,
                  key: const ValueKey('offgrid_geschat'),
                  style: theme.textTheme.bodyMedium),
            ],
            // Review 7, fix 13: on the card only when it is tight; the
            // rest (status, the days, the unit) behind "Meer details".
            if (status != null && day!.tight) ...[
              const SizedBox(height: 8),
              Text(status,
                  key: const ValueKey('offgrid_status'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600, color: statusColor)),
            ],
            // The user's own generator run, counted in the day (r4-m5).
            if (day != null && day.generatorKwh > 0 && !day.generatorIdle) ...[
              const SizedBox(height: 8),
              Text(S.ogGenerator(S.decimal(day.generatorKwh)),
                  key: const ValueKey('offgrid_generator_regel'),
                  style: theme.textTheme.bodyMedium),
            ]
            // Open findings (30 Nov 2026): a run the user set that changes
            // nothing (the sun fills the battery anyway) is not silently
            // dropped: one calm line says why.
            else if (day != null && day.generatorIdle) ...[
              const SizedBox(height: 8),
              Text(S.ogGeneratorNietNodig(isToday: isToday),
                  key: const ValueKey('offgrid_generator_niet_nodig'),
                  style: theme.textTheme.bodyMedium),
            ],
            if (greyAhead != null) ...[
              const SizedBox(height: 8),
              Text(
                  ahead == 1
                      ? S.ogTekort(isToday: false)
                      : laundry
                          ? S.ogGrijsVanaf(greyAhead.weekday)
                          : S.ogKrapVanaf(greyAhead.weekday),
                  key: const ValueKey('offgrid_grijs'),
                  style: theme.textTheme.bodyMedium),
            ],
            _OffGridDetails(children: [
              if (placeName case final p? when p.isNotEmpty) ...[
                Text(S.ogWeerVoor(p),
                    key: const ValueKey('offgrid_weer_voor'), style: note),
                const SizedBox(height: 4),
              ],
              if (status != null && !day!.tight) ...[
                Text(status,
                    key: const ValueKey('offgrid_status'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600, color: statusColor)),
                const SizedBox(height: 4),
              ],
              if (days.length > 1) ...[
                const SizedBox(height: 12),
                // R3-B (review 6, §9.5, UI-19): six columns stood text
                // against text ("+8,3 kWh" with ± 2 dp of room). The unit
                // is out of the cells and stands once under the strip;
                // a cell is at least [kOffGridTileMinWidth] wide with 3 dp
                // of margin, and the strip scrolls sideways when the
                // screen is too narrow for that.
                LayoutBuilder(builder: (context, box) {
                  final tiles = [
                    for (final (i, d) in days.indexed)
                      _OffGridDayTile(
                          day: d,
                          pct: outlook.pct(d.endKwh),
                          lowPct: d.lowKwh == null
                              ? null
                              : outlook.pct(d.lowKwh!),
                          shortKwh: outlook.shortOf(d),
                          label:
                              i == 0 ? S.vandaag : S.weekdagKort(d.day.weekday),
                          selected: i == tab),
                  ];
                  // update 4 (a50 #36): the cell grows with large text, so
                  // at 200% the strip scrolls instead of shrinking the level
                  // back to ± 7 px (FittedBox) and cutting the day name.
                  final minW = max(
                      kOffGridTileMinWidth,
                      kOffGridTileMinWidth *
                          MediaQuery.textScalerOf(context).scale(14) /
                          14);
                  final fits = !box.maxWidth.isFinite ||
                      box.maxWidth >= minW * tiles.length;
                  if (fits) {
                    return Row(children: [
                      for (final t in tiles) Expanded(child: t),
                    ]);
                  }
                  return SingleChildScrollView(
                    key: const ValueKey('offgrid_strook_scroll'),
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final t in tiles)
                        SizedBox(width: minW, child: t),
                    ]),
                  );
                }),
                // The unit, once (kWh over "+" or short "−").
                // Visual only: each tile already says its kWh to a
                // screen reader, so this key is not read out.
                if (days.any((d) => d.tight || d.spareKwh >= 0.1))
                  ExcludeSemantics(child: Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2, start: 3),
                    child: Text('kWh: + / −',
                        key: const ValueKey('offgrid_strook_eenheid'),
                        textDirection: TextDirection.ltr,
                        style: note),
                  )),
              ],
            ]),
            Wrap(
              spacing: 16,
              children: [
                TextButton.icon(
                  key: const ValueKey('offgrid_stand'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: AppIcon(Icons.edit_outlined, size: scaledIconSize(context, 18)),
                  label: Text(S.ogStandKnop),
                  onPressed: onLevel,
                ),
                if (onGenerator != null && day != null)
                  TextButton.icon(
                    key: const ValueKey('offgrid_generator'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    icon: AppIcon(Icons.power_outlined, size: scaledIconSize(context, 18)),
                    label: Text(S.ogGeneratorKnop),
                    onPressed: onGenerator,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Review 7, fix 13: the battery's days, the unit and the day's status
/// behind "Meer details", so the card is one sentence for most people.
class _OffGridDetails extends StatefulWidget {
  final List<Widget> children;
  const _OffGridDetails({required this.children});

  @override
  State<_OffGridDetails> createState() => _OffGridDetailsState();
}

class _OffGridDetailsState extends State<_OffGridDetails> {
  // Fixer 43 (r115): the open state outlives the Vandaag/Morgen switch
  // (the day part is rebuilt per tab), kept in the route's PageStorage
  // under a fixed id.
  static const _id = 'offgrid_details_open';
  late bool _open =
      PageStorage.maybeOf(context)?.readState(context, identifier: _id)
              as bool? ??
          false;

  void _toggle() {
    setState(() => _open = !_open);
    PageStorage.maybeOf(context)
        ?.writeState(context, _open, identifier: _id);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.children.isEmpty) return const SizedBox.shrink();
    // Fixer 44 (r115): the toggle stays where it was tapped; the details
    // grow below it in 200 ms (none with reduce motion), and the chevron
    // turns instead of swapping.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final motion = still ? Duration.zero : const Duration(milliseconds: 200);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Open or closed, said by a screen reader (as an ExpansionTile).
        MergeSemantics(
            child: Semantics(
          expanded: _open,
          child: TextButton.icon(
          key: const ValueKey('offgrid_details'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: AnimatedRotation(
              turns: _open ? 0.5 : 0,
              duration: motion,
              curve: Curves.easeOutCubic,
              child: AppIcon(Icons.expand_more,
                  size: scaledIconSize(context, 18))),
          // 14 Dec 2026: its own name; "Meer details" stood twice, this
          // one and the day's own link right under the card.
          label: Text(S.ogBatterijPerDag),
          onPressed: _toggle,
        ))),
        // No AnimatedSize with less motion: one with a zero duration asserts.
        if (still)
          if (_open)
            Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [...widget.children, const SizedBox(height: 8)])
          else
            const SizedBox.shrink()
        else
          AnimatedSize(
            duration: motion,
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: _open
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [...widget.children, const SizedBox(height: 8)])
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// R3-B (review 6, §9.5): a day's cell in the battery strip is at least
/// this wide, dp.
const kOffGridTileMinWidth = 52.0;

/// One day under the battery card: its name, an icon (sun over, enough,
/// tight), what is over (+) in kWh, and ±% at night.
///
/// R6-B (review 6, §1.14, E-40): a tight day does not show the evening's
/// level (a warning next to "± 63%" reads as fine) but the lowest point
/// still to come and its hour: "leeg" / "rond 08:00", or "laagst ± 12%" /
/// "rond 08:00" ([BudgetDay.emptyHour], [BudgetDay.lowHour]). §1.28
/// (UI-21): the kWh value is isolated left-to-right, so Arabic and Hebrew
/// do not show "kWh 8.3+".
class _OffGridDayTile extends StatelessWidget {
  final BudgetDay day;
  final int pct;

  /// The lowest point still to come as a monitor's percent, or null.
  final int? lowPct;
  final double shortKwh;
  final String label;
  final bool selected;
  const _OffGridDayTile(
      {required this.day,
      required this.pct,
      this.lowPct,
      required this.shortKwh,
      required this.label,
      required this.selected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sun = SunColors.of(context);
    // As the line above says it: over, or short (never the raw sun).
    final rtl = Directionality.of(context) == TextDirection.rtl;
    String ltr(String t) => rtl && t.isNotEmpty ? '\u2066$t\u2069' : t;
    // The hour the battery runs empty, or else the end of the hour it is
    // lowest: only on a tight day with hours still to come.
    final lowAt = !day.tight
        ? null
        : day.emptyHour ?? (day.lowHour == null ? null : day.lowHour! + 1);
    final String kwh, level;
    if (lowAt != null) {
      kwh = day.emptyHour != null || lowPct == null
          ? S.ogTegelLeeg
          : S.ogTegelLaagst(lowPct!);
      level = S.ogTegelRond(hhmm(DateTime(2000, 1, 1, lowAt % 24)));
    } else {
      // R3-B (§9.5): the unit stands once under the strip.
      kwh = ltr(day.tight
          ? '−${S.decimal(max(0.1, shortKwh))}'
          : day.spareKwh >= 0.1
              ? '+${S.decimal(day.spareKwh)}'
              : '');
      level = S.approxPercent(pct);
    }
    // R3-B (review 6, §9.6, UI-20): battery icons only. A sun here meant
    // "power over", while the sun in the week strip means the weather:
    // two suns with another meaning on one screen.
    final (icon, color) = day.tight
        ? (Icons.battery_alert, sun.warn)
        : day.surplus
            ? (Icons.battery_full, sun.good)
            // Core batch (P014-0): a battery that is not full, so the
            // shape tells "genoeg" from "stroom over", not only the colour.
            : (Icons.battery_5_bar, theme.colorScheme.onSurfaceVariant);
    // Fixer 3 (review 3): the tile's own figures at 12 points, not 11.
    final small = theme.textTheme.labelMedium;
    // Review 7, fix 22: one label per day ("zo, laagst ongeveer 33%,
    // rond 08:00"), not loose figures.
    return Semantics(
      container: true,
      label: [label, lowAt == null && kwh.isNotEmpty ? S.withKwh(kwh) : kwh, level]
          .where((t) => t.isNotEmpty)
          .map((t) => t.replaceAll(RegExp('[\u2066-\u2069]'), ''))
          .join(S.listSeparator),
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: selected
            ? BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8))
            : null,
        child: Column(
          children: [
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            AppIcon(icon, size: scaledIconSize(context, 20), color: color),
            const SizedBox(height: 2),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(kwh, maxLines: 1, style: small)),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(level,
                    key: const ValueKey('offgrid_tegel_stand'),
                    maxLines: 1,
                    style: small)),
          ],
        ),
      ),
    );
  }
}

/// "Hoe vol is je batterij nu?": a slider in steps of 5%. For lead-acid
/// also in volt (r4-m5, review 4 #50b): the resting voltage of a 12, 24 or
/// 48 V system as percent ([leadAcidPct]). Returns the percent and the
/// system voltage when it was read in volt. P004-4 (open findings, 30
/// Nov 2026): [explanation] replaces the off-grid "batterijmonitor" line
/// for a home battery.
Future<({int pct, int? systemVolt})?> askBatteryLevel(
        BuildContext context, int start,
        {bool leadAcid = false, int? systemVolt, String? explanation}) =>
    showDialog<({int pct, int? systemVolt})>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) {
        var v = (start / 5).round() * 5;
        var inVolt = leadAcid && systemVolt != null;
        var sys = systemVolt ?? 12;
        var volt = leadAcidVolt(v, sys);
        // Fixer 44 (r111): 0,05 V per 12 V of system, so 12, 24 and 48 V
        // each have about 28 steps on the slider, not up to 114.
        double step() => 0.05 * sys / 12;
        double snap(double x) => (x / step()).round() * step();
        volt = snap(volt);
        return StatefulBuilder(builder: (context, setState) {
          final theme = Theme.of(context);
          final pct = inVolt ? leadAcidPct(volt, sys) : v;
          final (lo, hi) = (
            leadAcidCellVolts.last.$2 * sys / 2 - 0.1 * sys / 12,
            leadAcidCellVolts.first.$2 * sys / 2 + 0.1 * sys / 12
          );
          return AlertDialog(
            // GROUP-AP: the title scrolls with the rest: at 310 % text
            // (Japanese, 320 x 640) title, slider and buttons ran 22 px
            // past the screen.
            scrollable: true,
            title: WholeWordsText(S.ogStandVraag, maxWidth: dialogTitleWidth(context)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(explanation ?? S.ogStandUitleg),
                  if (leadAcid) ...[
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      key: const ValueKey('offgrid_stand_eenheid'),
                      // As in the set-up: no check mark pushed in, so the
                      // words stay under the finger.
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: false, label: Text(S.ogInProcent)),
                        ButtonSegment(value: true, label: Text(S.ogInVolt)),
                      ],
                      selected: {inVolt},
                      onSelectionChanged: (x) => setState(() {
                        inVolt = x.first;
                        if (inVolt) {
                          volt = snap(leadAcidVolt(v, sys));
                        } else {
                          v = (leadAcidPct(volt, sys) / 5).round() * 5;
                        }
                      }),
                    ),
                  ],
                  // Animation pass: switching percent and volt grows or
                  // shrinks the dialog smoothly instead of snapping
                  // (instant with less motion).
                  AnimatedSize(
                    duration: (MediaQuery.maybeDisableAnimationsOf(context) ??
                            false)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeInOutCubic,
                    alignment: Alignment.topCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                  if (inVolt) ...[
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      key: const ValueKey('offgrid_stand_systeem'),
                      showSelectedIcon: false,
                      segments: [
                        for (final s in OffGrid.systemVolts)
                          ButtonSegment(value: s, label: Text(unitText('$s V'))),
                      ],
                      selected: {sys},
                      onSelectionChanged: (x) => setState(() {
                        final p = leadAcidPct(volt, sys);
                        sys = x.first;
                        volt = snap(leadAcidVolt(p, sys));
                      }),
                    ),
                    const SizedBox(height: 12),
                    // update 4 (a50 #37): number left of the unit in ar/he.
                    Text(unitText('${S.decimal(volt, digits: 2)} V'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium),
                    Text(S.approxPercent(pct),
                        key: const ValueKey('offgrid_stand_volt_pct'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium),
                    // Group K (angle 102, gloves): steps of 0,05 V (per
                    // 12 V) are 6 dp apart on the slider; − and + beside it.
                    SteppedSlider(
                      id: 'offgrid_stand_volt',
                      value: volt.clamp(lo, hi),
                      min: lo,
                      max: hi,
                      divisions: ((hi - lo) / step()).round(),
                      label: unitText('${S.decimal(volt, digits: 2)} V'),
                      minusTip: '−${S.decimal(step(), digits: 2)} V',
                      plusTip: '+${S.decimal(step(), digits: 2)} V',
                      semanticFormatterCallback: (x) =>
                          unitText('${S.decimal(x, digits: 2)} V'),
                      onChanged: (x) => setState(() => volt = snap(x)),
                    ),
                    Text(S.ogVoltUitleg,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ] else ...[
                    const SizedBox(height: 16),
                    Text(S.percent(v),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium),
                    SteppedSlider(
                      id: 'offgrid_stand_slider',
                      value: v.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      label: S.percent(v),
                      minusTip: '−${S.percent(5)}',
                      plusTip: '+${S.percent(5)}',
                      semanticFormatterCallback: (x) => S.percent(x.round()),
                      onChanged: (x) => setState(() => v = x.round()),
                    ),
                  ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.annuleren)),
              FilledButton(
                  key: const ValueKey('offgrid_stand_opslaan'),
                  onPressed: () => Navigator.pop(context,
                      (pct: pct, systemVolt: inVolt ? sys : null)),
                  child: Text(S.opslaan)),
            ],
          );
        });
      },
    );

/// "Generator" (r4-m5, review 4 #50a): "Ik laat de generator … uur draaien
/// (… kW)" for the day shown. Returns the run, or [GeneratorRun] with 0
/// hours for "Weghalen"; null when cancelled.
///
/// Fixer 44 (r117): a new run on a tight day starts at the hours that
/// cover [shortKwh] (rounded up to half an hour, 0,5 to 24), not at 2.
///
/// impl3-12: kW from 0,1 (a charger while driving or on shore power gives
/// less than 0,5 kW) in steps of 0,1, and up to 24 hours (the model's
/// limit). The value shown is the value saved.
const _genKwMin = 0.1, _genKwMax = 10.0;

Future<GeneratorRun?> askGenerator(BuildContext context,
        {GeneratorRun? now, double? lastKw, double? shortKwh}) =>
    showDialog<GeneratorRun>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (context) {
        var kw = ((now?.kw ?? lastKw ?? 1.5).clamp(_genKwMin, _genKwMax) * 10)
                .round() /
            10;
        var hours = now?.hours ??
            (shortKwh != null && shortKwh > 0 && kw > 0
                ? ((shortKwh / kw * 2).ceil() / 2)
                    .clamp(0.5, OffGrid.maxGeneratorHours)
                : 2.0);
        return StatefulBuilder(builder: (context, setState) {
          final theme = Theme.of(context);
          return AlertDialog(
            title: WholeWordsText(S.ogGeneratorKnop, maxWidth: dialogTitleWidth(context)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      S.ogGeneratorZin(S.duurKort((hours * 60).round()),
                          S.decimal(kw)),
                      key: const ValueKey('offgrid_generator_zin'),
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Text(S.ogGeneratorUren),
                  SteppedSlider(
                    id: 'offgrid_generator_uren',
                    value: hours,
                    min: 0.5,
                    max: OffGrid.maxGeneratorHours,
                    divisions: (OffGrid.maxGeneratorHours * 2).round() - 1,
                    label: S.duurKort((hours * 60).round()),
                    minusTip: '−${S.duurKort(30)}',
                    plusTip: '+${S.duurKort(30)}',
                    semanticFormatterCallback: (x) =>
                        S.duurKort(((x * 2).round() / 2 * 60).round()),
                    onChanged: (x) =>
                        setState(() => hours = (x * 2).round() / 2),
                  ),
                  Text(S.ogGeneratorKw),
                  SteppedSlider(
                    id: 'offgrid_generator_kw',
                    value: kw,
                    min: _genKwMin,
                    max: _genKwMax,
                    divisions: ((_genKwMax - _genKwMin) * 10).round(),
                    label: unitText('${S.decimal(kw)} kW'),
                    minusTip: '−${S.decimal(0.1)} kW',
                    plusTip: '+${S.decimal(0.1)} kW',
                    semanticFormatterCallback: (x) =>
                        unitText('${S.decimal((x * 10).round() / 10)} kW'),
                    onChanged: (x) =>
                        setState(() => kw = (x * 10).round() / 10),
                  ),
                  Text(S.ogGeneratorUitleg(S.decimal(hours * kw)),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                  // P009-6 (open findings, 30 Nov 2026): a boat or camper
                  // charges on shore power or while driving; the same
                  // hours and kW work for that.
                  const SizedBox(height: 4),
                  Text(S.ogGeneratorOok,
                      key: const ValueKey('offgrid_generator_ook'),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            actions: [
              if (now != null)
                TextButton(
                    key: const ValueKey('offgrid_generator_weg'),
                    onPressed: () =>
                        Navigator.pop(context, const GeneratorRun(0, 0)),
                    child: Text(S.weghalen)),
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(S.annuleren)),
              FilledButton(
                  key: const ValueKey('offgrid_generator_opslaan'),
                  onPressed: () =>
                      Navigator.pop(context, GeneratorRun(hours, kw)),
                  child: Text(S.opslaan)),
            ],
          );
        });
      },
    );
