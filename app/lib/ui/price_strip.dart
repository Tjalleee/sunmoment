import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart' show priceStripHourTapEnabled;
import '../core/place_clock.dart';
import '../core/price_advice.dart';
import '../data/settings.dart';
import '../data/day_prices.dart' show priceZoneFor;
import '../data/tibber_prices.dart' show tibberActive;
import '../l10n/strings.dart';
import 'theme.dart';
import 'contract_fields.dart' show AllInFormulaScreen, perKwhMoney;
import 'app_icon.dart';
import 'price_estimate_info.dart' show EstimateBadge;
import 'icon_scale.dart';

// r4-m3 (review 4, #51b; users.md B2): the "stroomkaart" for hourly
// prices: one small bar per hour, low = cheap, high = expensive, from the
// day's ranking (core/price_advice.dart rankHours). No amounts, unless the
// user typed the own price formula (#44): then only the day's lowest and
// highest price per kWh with it.

/// The stretches of [hours] with [rank], as "02:00–05:00", in order.
/// [spoken]: as words ("van 02:00 tot 05:00") for a screen reader, as the
/// sun card says its window (Group H, 71).
List<String> rankSpans(List<PriceHour> hours, PriceRank rank,
    {bool spoken = false}) {
  String span(DateTime a, DateTime b) =>
      spoken ? S.tijdVanTot(clockAt(a), clockAt(b)) : windowText(a, b);
  final out = <String>[];
  DateTime? from;
  DateTime? to;
  for (final h in hours) {
    if (h.rank == rank) {
      if (from != null && to == h.startUtc) {
        to = h.endUtc;
      } else {
        if (from != null) out.add(span(from, to!));
        from = h.startUtc;
        to = h.endUtc;
      }
    }
  }
  if (from != null) out.add(span(from, to!));
  return out;
}

/// The day's lowest and highest price per kWh with [f], or null.
({double low, double high})? allInRange(
    List<PriceHour> hours, AllInFormula f) {
  if (hours.isEmpty) return null;
  var low = double.infinity, high = double.negativeInfinity;
  for (final h in hours) {
    final v = f.perKwhAt(h.mean, h.startUtc);
    if (v == null) continue;
    if (v < low) low = v;
    if (v > high) high = v;
  }
  return low.isFinite ? (low: low, high: high) : null;
}

class PriceStrip extends StatelessWidget {
  final Settings settings;
  final List<PriceHour> hours;
  final bool isToday;

  /// After the own formula was opened (the plan shows money with it).
  final VoidCallback onFormulaChanged;
  const PriceStrip(
      {super.key,
      required this.settings,
      required this.hours,
      required this.isToday,
      required this.onFormulaChanged});

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant);
    final nowUtc = utcNow();
    // Animation round (implementer 4): the hour that passes fades, new
    // prices glide to their height, as the sun chart beside it moves;
    // instant when the phone asks for no animations.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final barTime =
        still ? Duration.zero : const Duration(milliseconds: 200);
    final f = settings.allInHere;
    final cur = settings.currency;
    // Only for the spoken label: windows said in words.
    // fixer 76: today the spoken label names only the hours still to
    // come (past hours are faded on screen), and "geen" for none.
    final ahead = isToday
        ? [for (final h in hours) if (h.endUtc.isAfter(nowUtc)) h]
        : hours;
    // Review 8.17.1: the range too only over the hours still to come.
    final range = f == null ? null : allInRange(ahead, f);
    final cheap = rankSpans(ahead, PriceRank.cheap, spoken: true);
    final dear = rankSpans(ahead, PriceRank.expensive, spoken: true);
    final cheapShown = rankSpans(ahead, PriceRank.cheap);
    // r5-b (review 5, §5.7): the app's own colours: cheap in the sun
    // tone of the week strip's best day, dear a dark neutral (blue means
    // a link here, red an error).
    final sun = SunColors.of(context);
    // R3-C (review 6, §7.9, UI-25): cheap was the palest and the
    // smallest bar, so the eye went to the dear hours. Now cheap has a
    // soft field as high as the strip, normal the outline at half
    // strength, dear the full outline. Colours 2026-11: cheap in its own
    // twilight violet (SunColors.cheap), no longer the sun's text tone,
    // so "sun or cheap hours" tell apart (also with colour blindness).
    Color colorOf(PriceRank r) => priceRankColor(r, scheme, sun);
    // The hour going on now, for the "nu" tick (today only).
    bool isNow(PriceHour h) =>
        isToday && !h.startUtc.isAfter(nowUtc) && h.endUtc.isAfter(nowUtc);
    double heightOf(PriceRank r) => switch (r) {
          PriceRank.cheap => 10,
          PriceRank.normal => 18,
          PriceRank.expensive => 28,
        };
    Widget legend(PriceRank r, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Half the strip's scale, cheap with its soft field as in
            // the strip (it was a 5 dp sliver alone).
            Container(
              width: 10,
              height: 15,
              alignment: Alignment.bottomCenter,
              decoration: r == PriceRank.cheap
                  ? BoxDecoration(
                      color: sun.cheap.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(2))
                  : null,
              child: Container(
                  height: heightOf(r) / 2,
                  decoration: BoxDecoration(
                      color: colorOf(r),
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(width: 4),
            // Flexible: one long label at 200% wraps instead of
            // overflowing its row.
            Flexible(child: Text(label, style: muted)),
          ],
        );
    return Padding(
      key: const ValueKey('stroomkaart'),
      // Spacing standard (21 Nov 2026): no air of its own; the plan's card
      // above carries 12 (it was 24), else the price day puts 12.
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Semantics(
                    header: true,
                    child: Text(S.stroomkaartTitel,
                        style: theme.textTheme.titleSmall))),
            // Our own estimate ([PriceHour.est], [kPriceEstimate]): the
            // badge "Schatting", as on the price card.
            if (hours.first.est != null) ...[
              const SizedBox(width: 8),
              EstimateBadge(zoneCode: priceZoneFor(settings)?.code),
            ],
          ]),
          // Hours run left to right, also in Arabic and Hebrew, as on the
          // sun chart (r5-b, review 5, §5.7).
          _HourTap(
            enabled: priceStripHourTapEnabled,
            hours: hours,
            nowStart: hours.where(isNow).firstOrNull?.startUtc,
            describe: (h, {bool spoken = false}) {
              final v = f?.perKwhAt(h.mean, h.startUtc);
              return [
                // Verbeteringen I: a screen reader hears the hour in
                // words ("van 13:00 tot 14:00"), as the strip's label.
                spoken
                    ? S.tijdVanTot(clockAt(h.startUtc), clockAt(h.endUtc))
                    : windowText(h.startUtc, h.endUtc),
                switch (h.rank) {
                  PriceRank.cheap => S.bandDal,
                  PriceRank.normal => S.bandMidden,
                  PriceRank.expensive => S.bandPiek,
                },
                if (v != null && cur != null) perKwhMoney(cur, v),
              ].join(' · ');
            },
            style: muted,
            // The spoken label stays in the app's own direction (Arabic,
            // Hebrew); only the drawn hours run left to right.
            builder: (picked) => Semantics(
            // Review 975: the hour going on now is said too (it was only
            // seen as the "nu" tick), with the legend's own words.
            label: S.stroomkaartSem(
                    cheap.isEmpty ? S.stroomkaartGeen : S.joinNames(cheap),
                    dear.isEmpty ? S.stroomkaartGeen : S.joinNames(dear)) +
                switch (hours.where(isNow).firstOrNull?.rank) {
                  PriceRank.cheap =>
                      '${S.zinTussen}${S.veld(S.nuLabel, S.bandDal)}${S.zinPunt}',
                  PriceRank.normal =>
                      '${S.zinTussen}${S.veld(S.nuLabel, S.bandMidden)}${S.zinPunt}',
                  PriceRank.expensive =>
                      '${S.zinTussen}${S.veld(S.nuLabel, S.bandPiek)}${S.zinPunt}',
                  _ => '',
                },
            child: Directionality(
            textDirection: TextDirection.ltr,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 30,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final h in hours)
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 1),
                              // "Nu": a thin line through the hour going
                              // on now, behind its bar.
                              child: Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  AnimatedOpacity(
                                    opacity:
                                        h.rank == PriceRank.cheap ? 1 : 0,
                                    duration: barTime,
                                    curve: kExpandCurve,
                                    child: Container(
                                        height: 30,
                                        decoration: BoxDecoration(
                                            color: sun.cheap
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(2))),
                                  ),
                                  if (isNow(h))
                                    Container(
                                        key: const ValueKey('stroomkaart_nu'),
                                        width: 2,
                                        height: 30,
                                        color: scheme.onSurface),
                                  // The tapped hour, outlined: a bar is
                                  // narrow, so the line under the bars
                                  // says which one it is about.
                                  if (picked == h.startUtc)
                                    Container(
                                        key: const ValueKey(
                                            'stroomkaart_gekozen'),
                                        height: 30,
                                        decoration: BoxDecoration(
                                            border: Border.all(
                                                color: scheme.onSurface,
                                                width: 1.5),
                                            borderRadius:
                                                BorderRadius.circular(2))),
                                  AnimatedContainer(
                                key: ValueKey(h.startUtc),
                                duration: barTime,
                                curve: kExpandCurve,
                                height: heightOf(h.rank),
                                decoration: BoxDecoration(
                                  // The hours gone by, faded.
                                  color: colorOf(h.rank).withValues(
                                      alpha: colorOf(h.rank).a *
                                          (isToday &&
                                                  !h.endUtc.isAfter(nowUtc)
                                              ? 0.3
                                              : 1)),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  // The hour under every sixth bar (0, 6, 12, 18), and
                  // "nu" under the hour going on now.
                  // update 4 (a50 #36): "nu" has its own measured place.
                  // A long word ("maintenant", "jetzt", or "nu" at 200%)
                  // ran over the next hour label ("jetz12") and off the
                  // right edge late in the day. Now it stays on screen and
                  // an hour label it would cover is left out.
                  LayoutBuilder(builder: (context, box) {
                    final n = hours.length;
                    final width = box.maxWidth;
                    final colW = n == 0 ? 0.0 : width / n;
                    final nowStyle = muted?.copyWith(
                        color: scheme.onSurface, fontWeight: FontWeight.w600);
                    final scaler = MediaQuery.textScalerOf(context);
                    Size measure(String t, TextStyle? st) {
                      final tp = TextPainter(
                          text: TextSpan(text: t, style: st),
                          textDirection: TextDirection.ltr,
                          textScaler: scaler,
                          maxLines: 1)
                        ..layout();
                      final size = tp.size;
                      tp.dispose();
                      return size;
                    }

                    final nowIdx = hours.indexWhere(isNow);
                    double? nowLeft;
                    var nowW = 0.0;
                    if (nowIdx >= 0) {
                      nowW = measure(S.nuLabel, nowStyle).width;
                      nowLeft = (nowIdx * colW + (colW - nowW) / 2)
                          .clamp(0.0, (width - nowW).clamp(0.0, width))
                          .toDouble();
                    }
                    final labels = <Widget>[];
                    for (final (i, h) in hours.indexed) {
                      if (i == nowIdx) continue;
                      final hour = placeTime(h.startUtc).hour;
                      if (hour % 6 != 0) continue;
                      final t = axisHour(hour);
                      final w = measure(t, muted).width;
                      // Centred under its bar (as in the day card) and
                      // clamped like 'nu': the last columns' label must
                      // not run past the right edge on a narrow screen.
                      final left = (i * colW + (colW - w) / 2)
                          .clamp(0.0, (width - w).clamp(0.0, width))
                          .toDouble();
                      if (nowLeft != null &&
                          left < nowLeft + nowW + 4 &&
                          left + w + 4 > nowLeft) {
                        continue;
                      }
                      labels.add(Positioned(
                          left: left,
                          top: 0,
                          child: Text(t,
                              maxLines: 1,
                              softWrap: false,
                              style: muted)));
                    }
                    final lineH = measure('0', nowStyle).height;
                    return SizedBox(
                      height: lineH,
                      width: width,
                      child: Stack(clipBehavior: Clip.none, children: [
                        ...labels,
                        if (nowLeft != null)
                          Positioned(
                              left: nowLeft,
                              top: 0,
                              child: Text(S.nuLabel,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: nowStyle)),
                      ]),
                    );
                  }),
                ],
              ),
            ),
          ),
          ),
          ),
          const SizedBox(height: 4),
          // The spoken label above names the bands already.
          ExcludeSemantics(
            child: Wrap(spacing: 12, runSpacing: 4, children: [
              legend(PriceRank.cheap, S.bandDal),
              legend(PriceRank.normal, S.bandMidden),
              legend(PriceRank.expensive, S.bandPiek),
            ]),
          ),
          // When it is cheap, as words on screen too (the spoken label
          // says it already).
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Text(
                S.stroomkaartGoedkoop(cheapShown.isEmpty
                    ? S.stroomkaartGeen
                    : S.joinNames(cheapShown)),
                key: const ValueKey('stroomkaart_goedkoop'),
                style: muted),
          ),
          if (range != null && cur != null) ...[
            const SizedBox(height: 4),
            Text(
                S.stroomkaartBereik(perKwhMoney(cur, range.low),
                    perKwhMoney(cur, range.high)),
                key: const ValueKey('stroomkaart_bereik'),
                style: muted),
          ],
          // The own price per kWh: in EUR, as the exchange prices, and in
          // DKK with the grid tariff (review 5, §2.18). Words, not a bare
          // € icon (r5-b, review 5, §5.7).
          // EIGEN-PRIJS: not with the own Tibber price (that is all in; the
          // formula counts for nothing then, as in Settings).
          if (allInCurrencies.contains(cur) && !tibberActive(settings))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('stroomkaart_formule'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: AppIcon(Icons.edit_outlined,
                    size: scaledIconSize(context, 18)),
                label: Text(S.allInTitel),
                onPressed: () async {
                  await Navigator.of(context).push<void>(MaterialPageRoute(
                      builder: (_) =>
                          AllInFormulaScreen(settings: settings)));
                  onFormulaChanged();
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// [kPriceStripHourTap]: a tap on [child] (the bars, hours left to
/// right) shows that hour as [describe] says it, under the bars; a second
/// tap on it hides it. [builder] draws the bars with the tapped hour.
/// Until a tap a muted hint says the bars can be tapped. Off: the bars
/// alone. A screen reader does not get the tap (its double tap lands in
/// the middle, always on the same hour); the spoken label names the
/// cheap and dear hours already.
class _HourTap extends StatefulWidget {
  final bool enabled;
  final List<PriceHour> hours;
  /// The start of the hour going on now, where a screenreader's first
  /// step begins (else the first hour).
  final DateTime? nowStart;
  /// The hour as text; [spoken]: its window in words, for the
  /// screen reader's value.
  final String Function(PriceHour h, {bool spoken}) describe;
  final TextStyle? style;
  final Widget Function(DateTime? picked) builder;
  const _HourTap(
      {required this.enabled,
      required this.hours,
      this.nowStart,
      required this.describe,
      required this.style,
      required this.builder});

  @override
  State<_HourTap> createState() => _HourTapState();
}

class _HourTapState extends State<_HourTap> {
  DateTime? _picked;

  /// The hour was picked with a screen reader's own step (swipe up or
  /// down): it reads the new value itself.
  bool _stepped = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.hours.isEmpty) return widget.builder(null);
    final picked =
        widget.hours.where((h) => h.startUtc == _picked).firstOrNull;
    // Screenreader (23.8.1): a double tap lands in the middle, so
    // swipe up/down steps through the hours one by one instead.
    final n = widget.hours.length;
    final idx = picked == null ? -1 : widget.hours.indexOf(picked);
    final nowIdx = widget.hours.indexWhere((h) => h.startUtc == widget.nowStart);
    int next(int step) => idx < 0
        ? (nowIdx < 0 ? 0 : nowIdx)
        : (idx + step).clamp(0, n - 1);
    void go(int step, {bool reader = false}) => setState(() {
          _picked = widget.hours[next(step)].startUtc;
          _stepped = reader;
        });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
            builder: (context, box) => Semantics(
                  // Both value and increasedValue, or neither: before any pick
                  // the strip's title stands in.
                  value: picked == null
                      ? S.stroomkaartTitel
                      : widget.describe(picked, spoken: true),
                  increasedValue:
                      widget.describe(widget.hours[next(1)], spoken: true),
                  decreasedValue:
                      widget.describe(widget.hours[next(-1)], spoken: true),
                  onIncrease: () => go(1, reader: true),
                  onDecrease: () => go(-1, reader: true),
                  // GROUP-AP (round 7): a keyboard or a switch reaches the
                  // strip with Tab and steps through the hours with the
                  // arrow keys (in reading direction: right is later,
                  // in Arabic and Hebrew left), as a screen reader's
                  // swipe does; Escape hides the hour again.
                  child: Focus(
                  key: const ValueKey('stroomkaart_toets'),
                  onKeyEvent: (node, e) {
                    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
                      return KeyEventResult.ignored;
                    }
                    final rtl =
                        Directionality.of(context) == TextDirection.rtl;
                    final k = e.logicalKey;
                    if (k == LogicalKeyboardKey.arrowRight ||
                        k == LogicalKeyboardKey.arrowLeft) {
                      go((k == LogicalKeyboardKey.arrowRight) != rtl ? 1 : -1);
                      return KeyEventResult.handled;
                    }
                    if (k == LogicalKeyboardKey.escape && _picked != null) {
                      setState(() => _picked = null);
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: GestureDetector(
                  key: const ValueKey('stroomkaart_tik'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) {
                    final n = widget.hours.length;
                    final i = (d.localPosition.dx / box.maxWidth * n)
                        .floor()
                        .clamp(0, n - 1);
                    final at = widget.hours[i].startUtc;
                    setState(() {
                      _picked = _picked == at ? null : at;
                      _stepped = false;
                    });
                  },
                  child: widget.builder(picked?.startUtc),
                )))),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: picked != null
              ? Semantics(
                  // Not again after a reader's own step: every swipe
                  // was read twice.
                  liveRegion: !_stepped,
                  child: Text(widget.describe(picked),
                      key: const ValueKey('stroomkaart_uur'),
                      semanticsLabel: widget.describe(picked, spoken: true),
                      style: widget.style))
              : ExcludeSemantics(
                  child: Text(S.stroomkaartTikHint,
                      key: const ValueKey('stroomkaart_hint'),
                      style: widget.style)),
        ),
      ],
    );
  }
}

/// The colour of a bar of rank [r] in the price strip and its legend.
/// Core batch (P011-0): normal was the outline at half strength (1.9:1
/// in light, 2.3:1 in dark), almost invisible; now the outline at 80 %
/// on the card's colour, at least 3:1 (WCAG 1.4.11), and still
/// lighter than dear.
Color priceRankColor(PriceRank r, ColorScheme scheme, SunColors sun) =>
    switch (r) {
      PriceRank.cheap => sun.cheap,
      PriceRank.normal => Color.alphaBlend(
          scheme.outline.withValues(alpha: 0.8), scheme.surfaceContainerLow),
      PriceRank.expensive => scheme.outline,
    };
