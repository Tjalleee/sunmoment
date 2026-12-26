// Grafieken (owner, 21 Dec 2026: "Ik denk dat mensen ook grafieken van
// inkomende stroom, stroomprijzen en batterij niveaus willen, en ook wat
// apparaten gebruiken aan stroom wanneer daar actuele gegevens van zijn"):
// one screen, under "Meer" on Today and under the live line, with a
// section only where there is something to show:
//
//  * Stroom: per hour the sun as measured and the grid (taken above the
//    zero line, fed in below it), the house as a thin line when it can be
//    worked out and the forecast dotted; today or yesterday.
//  * Stroomprijzen: the prices per hour of today and, when known,
//    tomorrow, ranked as the price strip ranks them. No amount without
//    the own price formula (the app never shows the bare exchange price):
//    then the bars only say higher or lower.
//  * Batterij: the charge, yesterday and today from midnight.
//  * Apparaten: the car chargers and the heat pump today, per hour.
//  * Per dag: the kWh of the last 7 or 30 days.
//
// New design (owner, 21 Dec 2026: "Die grafieken zijn echt mega lelijk.
// Kijk hoe andere succesvolle apps dat doen"; the study is
// internal notes): one number at the top of each
// card, hourly columns like the Home Assistant energy dashboard and the
// price apps (the same 24 columns for power, prices and appliances), the
// grid fed in below a labelled zero, the forecast as a thin dotted line,
// totals beside a colour key instead of a legend, a recessive grid with
// round ticks at the right, and a tap or a drag showing the values of
// that moment. An hour measured only in part is drawn faint and says so;
// a gap is never filled in.
//
// The colours per flow passed the colour check of the data-viz method
// (OKLab ΔE under protan and deutan simulation, every pair, light on the
// white card and dark on #18202A): sun, grid in, grid out; car and heat
// pump; the battery alone.
//
// The measured parts come from data/measure_log.dart (only while Today
// was open, as the live line). Every chart says its content in one spoken
// line; time runs left to right in every language, on the town's clock.
// No network, no new package: CustomPainter only.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../config.dart' show deviceLinkOn;
import '../core/measure_history.dart';
import '../core/place_clock.dart';
import '../core/price_advice.dart';
import '../data/measure_log.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'announce.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'contract_fields.dart' show perKwhMoney;
import 'price_strip.dart' show rankSpans;
import 'price_estimate_info.dart' show EstimateBadge;
import '../data/day_prices.dart' show priceZoneFor;
import 'section_heading.dart';
import 'theme.dart';
import 'today/live_line.dart' show expectedKwAt;
import 'today/today_model.dart' show DayData;

/// "3,2 kW" for [w] watts.
/// Under 50 W "0 kW": a reading of a few watts is noise, and "0,0 kW"
/// reads as a measured zero to one decimal.
String chartKw(double w) => unitText(w.abs() < 50
    ? '0\u00A0kW'
    : '${S.decimal(w / 1000, digits: 1)}\u00A0kW');

/// "4,1 kWh".
String chartKwh(double kwh) =>
    unitText(S.withKwh(S.decimal(kwh, digits: 1)));

/// Where a label of [width] that starts at [left] goes so that it does
/// not touch [otherLeft]..[otherRight] (with 4 dp of air): unchanged when
/// clear, else beside it ([toRight] or left of it), kept inside
/// [minX]..[maxX]; if it cannot fit on that side, on the other.
double chartLabelBeside(double left, double width, double otherLeft,
    double otherRight, double minX, double maxX,
    {required bool toRight}) {
  const air = 4.0;
  if (left + width + air <= otherLeft || left >= otherRight + air) return left;
  final right = otherRight + air, before = otherLeft - air - width;
  final okRight = right + width <= maxX, okLeft = before >= minX;
  if (toRight ? okRight : !okLeft && okRight) return right;
  if (okLeft) return before;
  return left;
}

/// The bin with the highest mean of [s] in [bins], or null.
MeasureBin? peakBin(List<MeasureBin> bins, MeasureSeries s) {
  MeasureBin? best;
  for (final b in bins) {
    final v = b.mean(s);
    if (v == null) continue;
    if (best == null || v > best.mean(s)!) best = b;
  }
  return best;
}

/// The spoken line of the power chart: the sun's peak, the day's grid.
String powerSummary(List<MeasureBin> bins, MeasureDay? day) {
  final parts = <String>[];
  final peak = _sunPeak(bins);
  if (peak != null) parts.add(peak);
  if (day != null && day.hasGrid) {
    parts.add(S.grafiekSemNet(chartKwh(day.gridIn), chartKwh(day.gridOut)));
  }
  return parts.join(S.zinTussen);
}

/// "Zon: hoogste 3,0 kW om 13:10."; null without sun.
String? _sunPeak(List<MeasureBin> bins) {
  final peak = peakBin(bins, MeasureSeries.pv);
  if (peak == null || peak.mean(MeasureSeries.pv)! < 1) return null;
  return S.grafiekSemZon(
      chartKw(peak.mean(MeasureSeries.pv)!), clockAt(peak.startUtc));
}

/// The spoken line of the battery chart; null without a charge. Round 7
/// (group AJ): [at], the time of a last reading that is not fresh, is
/// said in place of "nu" (the header said 14:30, the spoken line "nu").
String? batterySummary(List<MeasureBin> bins, {String? at}) {
  final socs = [for (final b in bins) ?b.soc];
  if (socs.isEmpty) return null;
  String p(double v) => S.percent(v.round());
  final lo = p(socs.reduce(math.min)), hi = p(socs.reduce(math.max));
  return at == null
      ? S.grafiekSemBatterij(p(socs.last), lo, hi)
      : S.ajGrafiekSemBatterijOm(at, p(socs.last), lo, hi);
}

/// A round top for an axis from 0 to at least [v].
double niceCeil(double v) {
  if (!(v > 0)) return 1;
  final mag = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
  for (final m in const [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (m * mag >= v - 1e-9) return m * mag;
  }
  return 10 * mag;
}

/// Round ticks for an axis over [lo]..[hi] that always holds 0, with at
/// most [maxSteps] steps of 1, 2 or 5 times a power of ten.
({double lo, double hi, double step}) chartAxis(
    double lo, double hi, int maxSteps) {
  lo = math.min(lo, 0);
  hi = math.max(hi, 0);
  if (!(hi - lo > 0)) hi = lo + 1;
  final n = math.max(1, maxSteps);
  final raw = (hi - lo) / n;
  var mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  while (true) {
    for (final m in const [1.0, 2.0, 5.0]) {
      final step = m * mag;
      final a = (lo / step + 1e-9).floor(), b = (hi / step - 1e-9).ceil();
      if (b - a <= n) {
        // Below zero only as deep as the data needs (a little more, and
        // at least a sixth of the top), not down to a whole step: the
        // grid fed in is mostly small.
        final bottom = lo < 0
            ? math.max(a * step, math.min(lo * 1.25, -0.15 * b * step))
            : 0.0;
        return (lo: bottom, hi: b * step, step: step);
      }
    }
    mag *= 10;
  }
}

/// The colours of the charts, one per flow, for this brightness.
class ChartColors {
  final Color sun, forecast, gridIn, gridOut, house, battery, ev, heatPump;
  final Color cheap, normal, expensive;
  final Color grid, axis, ink, muted, card;

  /// Reference lines (a day's mean price): the secondary text colour,
  /// never a series colour (data-viz method, mark specs).
  final Color reference;

  /// A span without readings: a neutral wash a step off the card.
  final Color gap;

  /// How much of its colour a faint column keeps (partly measured, or a
  /// past price): validated on the card, about 1.7–2.2:1 in the light
  /// and 2.6–3.0:1 in the dark, against 3–6:1 for a measured column.
  final double fade;

  /// How much of its colour a column keeps while another hour is picked.
  /// Round 8: 0.45 in the dark left a faint column near 1.3:1 (the blue
  /// of 09:00 all but gone); 0.6 there keeps the shape.
  final double stepBack;

  /// The best hours behind the power chart: a wash of the sun, with a
  /// firm strip of the sun along its top (round 5: in the dark the wash
  /// alone read as a muddy block).
  final Color band, bandEdge;

  const ChartColors._({
    required this.sun,
    required this.forecast,
    required this.gridIn,
    required this.gridOut,
    required this.house,
    required this.battery,
    required this.ev,
    required this.heatPump,
    required this.cheap,
    required this.normal,
    required this.expensive,
    required this.grid,
    required this.axis,
    required this.ink,
    required this.muted,
    required this.card,
    required this.reference,
    required this.band,
    required this.bandEdge,
    required this.fade,
    required this.gap,
    required this.stepBack,
  });

  factory ChartColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sun = SunColors.of(context);
    final dark = theme.brightness == Brightness.dark;
    final card = scheme.surfaceContainerLow;
    Color over(Color c, double a) =>
        Color.alphaBlend(c.withValues(alpha: a), card);
    return ChartColors._(
      // Checked with the data-viz palette validator, every pair, in both
      // modes (internal notes). Round 3: the light
      // sun one step deeper (#E88A00 was 2.6:1 on white, now 3.1:1), so
      // every mark reaches 3:1 on its card.
      sun: dark ? const Color(0xFFD98A1C) : const Color(0xFFD97B00),
      forecast: sun.sunText,
      gridIn: dark ? const Color(0xFF4F8BE3) : const Color(0xFF2563C9),
      gridOut: dark ? const Color(0xFF20A89B) : const Color(0xFF0E9F8E),
      house: over(scheme.onSurface, dark ? 0.75 : 0.7),
      battery: dark ? const Color(0xFF3FB35A) : const Color(0xFF2F9E44),
      ev: dark ? const Color(0xFFE0609F) : const Color(0xFFC43D8F),
      // Round 8: the heat pump terracotta, not violet: the violet of
      // #5B55D6 was the cheap hours' #5B3FC4 to the eye (OKLab ΔE 5.4,
      // under the floor of 15) on the same screen. Terracotta passes
      // against the car (light ΔE 16.4, dark 15.8; CVD 13.7/13.6) and is
      // never in one chart with the sun.
      heatPump: dark ? const Color(0xFFC24A2C) : const Color(0xFFA8431F),
      cheap: sun.cheap,
      // Round 3: the ordinary hours a step firmer in the dark (at 0.34
      // they melted into the card).
      normal: over(scheme.onSurfaceVariant, dark ? 0.42 : 0.3),
      expensive: over(scheme.onSurfaceVariant, dark ? 0.7 : 0.58),
      grid: over(scheme.outlineVariant, dark ? 0.55 : 0.6),
      axis: over(scheme.onSurfaceVariant, 0.45),
      ink: scheme.onSurface,
      muted: scheme.onSurfaceVariant,
      card: card,
      reference: scheme.onSurfaceVariant,
      band: over(sun.sun, dark ? 0.07 : 0.14),
      bandEdge: sun.sun,
      // Final polish: in the dark 0.4 left a faint column at 1.9:1, all
      // but invisible on the card.
      fade: dark ? 0.6 : 0.5,
      gap: over(scheme.onSurfaceVariant, dark ? 0.045 : 0.045),
      stepBack: dark ? 0.6 : 0.45,
    );
  }

  Color rank(PriceRank r) => switch (r) {
        PriceRank.cheap => cheap,
        PriceRank.normal => normal,
        PriceRank.expensive => expensive,
      };
}

class ChartsScreen extends StatefulWidget {
  final Settings settings;

  /// Today's forecast and plan (the dotted sun, the best hours); null:
  /// none.
  final DayData? today;

  /// The ranked hours of today and tomorrow (empty: not known).
  final List<PriceHour> pricesToday;
  final List<PriceHour> pricesTomorrow;

  /// Tests: this history instead of [MeasureLog.history].
  final MeasureHistory? history;

  /// Tests: whether [history] holds a housemate's measurements (else
  /// [MeasureLog.hasMates]).
  final bool? withMates;

  const ChartsScreen(
      {super.key,
      required this.settings,
      this.today,
      this.pricesToday = const [],
      this.pricesTomorrow = const [],
      this.history,
      this.withMates});

  /// Whether the screen has anything to show: prices today, or anything
  /// measured.
  static bool hasContent(
          {required List<PriceHour> pricesToday, MeasureHistory? history}) =>
      pricesToday.isNotEmpty ||
      !(history ?? MeasureLog.history.value).isEmpty;

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  int _day = 0;
  int _span = 7;

  /// The shared width of the y labels, per text size (see [_GutterScope]).
  final _gutters = <double, ValueNotifier<double>>{};
  final _taps = _TapScope();

  /// Round 7 (group AJ): the screen follows the clock. It was built anew
  /// only when a reading came in; with nothing linked (prices only) or
  /// the readings stopped, "nu", the past price hours, the price now and
  /// the cheapest hour still to come stood still at the minute it opened.
  Timer? _minute;

  void _tick() {
    final now = utcNow();
    _minute = Timer(
        Duration(seconds: 60 - now.second, milliseconds: -now.millisecond),
        () {
      if (!mounted) return;
      setState(() {});
      _tick();
    });
  }

  @override
  void dispose() {
    _minute?.cancel();
    _taps.dispose();
    for (final g in _gutters.values) {
      g.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.history == null) MeasureLog.load();
    _tick();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.grafiekTitel))),
      body: ContentWidth(
        child: ValueListenableBuilder<MeasureHistory>(
          valueListenable: MeasureLog.history,
          builder: (context, stored, _) =>
              _body(context, widget.history ?? stored),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MeasureHistory h) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final now = utcNow();
    final today = placeTime(now);
    DateTime dayStart(int back) =>
        placeDateUtc(today.year, today.month, today.day - back);
    final yesterdayBins = h.binsBetween(dayStart(1), dayStart(0));
    bool power(List<MeasureBin> bs) => bs.any((b) =>
        b.mean(MeasureSeries.pv) != null ||
        b.mean(MeasureSeries.grid) != null);
    final hasYesterday = power(yesterdayBins);
    final todayBins = h.binsBetween(dayStart(0), dayStart(-1));
    final hasToday = power(todayBins);
    final day = !hasToday ? 1 : (hasYesterday ? _day : 0);
    final measured = !h.isEmpty;
    // Round 7 (group AJ): past midnight with the screen still open,
    // tomorrow's prices are today's (they stood under "Morgen", today's
    // under "Vandaag" with yesterday's date, every hour past).
    var pricesToday = widget.pricesToday, pricesTomorrow = widget.pricesTomorrow;
    // Without tomorrow's, yesterday's prices go (never "Vandaag" over a
    // day that is over).
    if (pricesToday.isNotEmpty &&
        !now.isBefore(priceDaySpan(pricesToday).to)) {
      pricesToday = pricesTomorrow;
      pricesTomorrow = const [];
    }
    final batteryFrom = yesterdayBins.any((b) => b.soc != null)
        ? dayStart(1)
        : dayStart(0);
    final batteryBins = h.binsBetween(batteryFrom, dayStart(-1));
    final devices = [
      for (final (s, name, kwh) in [
        (MeasureSeries.ev, S.grafiekAuto, h.days[isoDay(today)]?.ev),
        (MeasureSeries.heatPump, S.grafiekWarmtepomp,
            h.days[isoDay(today)]?.heatPump),
      ])
        if (todayBins.any((b) => (b.mean(s) ?? 0) > 0)) (s, name, kwh ?? 0.0),
    ];
    final sections = <Widget>[
      if (hasToday || hasYesterday)
        _section(
          key: const ValueKey('grafiek_stroom'),
          title: S.grafiekStroom,
          action: hasToday && hasYesterday
              ? _Segmented(
                  key: const ValueKey('grafiek_dag_keuze'),
                  labels: [S.vandaag, S.grafiekGisteren],
                  selected: day,
                  onChanged: (v) => setState(() => _day = v))
              : null,
          child: _PowerChart(
            key: ValueKey('grafiek_stroom_$day'),
            from: dayStart(day),
            to: dayStart(day - 1),
            bins: day == 0 ? todayBins : yesterdayBins,
            day: h.days[isoDay(placeTime(dayStart(day)))],
            // Round 7 (group AJ): only today's plan. The screen follows
            // the clock now; past midnight yesterday's forecast was drawn
            // squeezed against the left edge of the new day.
            plan: day == 0 &&
                    widget.today != null &&
                    isoDay(widget.today!.day) == isoDay(today)
                ? widget.today
                : null,
            nowUtc: day == 0 ? now : null,
          ),
        ),
      if (pricesToday.isNotEmpty)
        _section(
          key: const ValueKey('grafiek_prijzen'),
          title: S.grafiekPrijzen,
          child: _PriceCharts(
              settings: widget.settings,
              today: pricesToday,
              tomorrow: pricesTomorrow,
              nowUtc: now),
        ),
      // Round 7 (group AJ): only when yesterday or today holds a charge.
      // The 48 hours kept reach into the day before yesterday: a charge
      // only there gave a card with an empty chart.
      if (batteryBins.any((b) => b.soc != null))
        _section(
          key: const ValueKey('grafiek_batterij'),
          title: S.grafiekBatterij,
          // Round 8: yesterday only when it holds a charge (an empty half
          // of the plot told nothing and halved today's width).
          child: _BatteryChart(
              from: batteryFrom,
              to: dayStart(-1),
              today: dayStart(0),
              bins: batteryBins,
              nowUtc: now),
        ),
      if (devices.isNotEmpty)
        _section(
          key: const ValueKey('grafiek_apparaten'),
          title: S.grafiekApparaten,
          child: _DeviceChart(
              devices: devices,
              from: dayStart(0),
              to: dayStart(-1),
              bins: todayBins,
              nowUtc: now),
        ),
      // Round 7 (group AJ): only for totals in the 30 days the chart can
      // show; the 35 kept reach five days further back, which gave a card
      // without a single column.
      if (_daysShown(h.days, today, 30).any((d) => d.hasSun || d.hasGrid))
        _section(
          key: const ValueKey('grafiek_dagen'),
          title: S.grafiekPerDag,
          action: _Segmented(
              key: const ValueKey('grafiek_dagen_keuze'),
              labels: [S.grafiek7Dagen, S.grafiek30Dagen],
              selected: _span == 7 ? 0 : 1,
              onChanged: (v) => setState(() => _span = v == 0 ? 7 : 30)),
          child: _DaysChart(
              key: ValueKey('grafiek_dagen_$_span'),
              days: h.days,
              today: today,
              span: _span),
        ),
    ];
    // Round 7 (group AJ): "while the app was open" is also a housemate's
    // app: hours this phone was closed did show, under a note that said
    // they could not.
    final note = measured
        ? ((widget.withMates ?? MeasureLog.hasMates)
            ? S.ajGrafiekAlleenOpenHuisgenoot
            : S.grafiekAlleenOpen)
        : deviceLinkOn
            ? S.grafiekGeenMeting
            : (sections.isEmpty ? S.grafiekNogNiets : null);
    // Round 3: a plain scrolling column instead of a lazy list: five
    // cards at most, and a card scrolled back into view keeps its state
    // (its picked hour, its open table) instead of growing in again.
    final scale = MediaQuery.textScalerOf(context).scale(100);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(SunSpace.l, SunSpace.m, SunSpace.l,
          SunSpace.l + MediaQuery.viewPaddingOf(context).bottom),
      child: Listener(
        onPointerDown: (e) => _taps.pointerDown(e.position),
        child: _TapScopeWidget(
        scope: _taps,
        child: _GutterScope(
        gutter: _gutters[scale] ??= ValueNotifier(0),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...sections,
          if (note != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SunSpace.xs),
              child: Text(note,
                  key: const ValueKey('grafiek_noot'), style: muted),
            ),
        ],
      ),
      ),
      ),
      ),
    );
  }

  Widget _section(
      {required Key key,
      required String title,
      Widget? action,
      required Widget child}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: SunSpace.m),
      // Round 8: each card its own layer. The screen is a plain scrolling
      // column (no list that adds boundaries), so every frame of a scroll
      // repainted all five charts, their axis texts laid out again.
      child: RepaintBoundary(
        child: DecoratedBox(
        // Lighter than the app's cards: no shadow, a faint hairline.
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(SunRadii.m),
          border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45)),
        ),
        child: Padding(
          // Round 3: less air at the bottom; the last row is mostly the
          // table button, which brings its own 48 dp.
          padding: const EdgeInsets.fromLTRB(
              SunSpace.l, SunSpace.m, SunSpace.l, SunSpace.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: SunSpace.s,
                runSpacing: SunSpace.s,
                children: [
                  SectionHeading(
                      child: Text(title,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600))),
                  ?action,
                ],
              ),
              const SizedBox(height: SunSpace.s),
              child,
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// Round 8: one width for the y labels of every chart on the screen, so
/// the hours of the power, price and appliance charts stand under each
/// other (13:00 of the sun above 13:00 of the price, as the price apps
/// stack usage over price). Each chart measures its own labels and
/// widens the shared width when it needs more; the width never shrinks
/// while the screen is open (per text size).
class _GutterScope extends InheritedWidget {
  final ValueNotifier<double> gutter;
  const _GutterScope({required this.gutter, required super.child});

  static ValueNotifier<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GutterScope>()?.gutter;

  @override
  bool updateShouldNotify(_GutterScope old) => old.gutter != gutter;
}

/// Two choices side by side ("Vandaag" / "Gisteren", "7 dagen" / "30
/// dagen"), as a quiet pill: the chosen one raised on the card's colour.
class _Segmented extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const _Segmented(
      {super.key,
      required this.labels,
      required this.selected,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(SunSpace.xs - 1),
      decoration: BoxDecoration(
        color: dark ? scheme.surfaceContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SunRadii.s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, l) in labels.indexed)
            Flexible(
              child: Semantics(
                button: true,
                selected: i == selected,
                inMutuallyExclusiveGroup: true,
                child: Material(
                  color: i == selected
                      ? (dark
                          ? scheme.surfaceContainerHighest
                          : scheme.surfaceContainerLowest)
                      : const Color(0x00000000),
                  elevation: i == selected && !dark ? 1 : 0,
                  shadowColor: scheme.shadow.withValues(alpha: 0.3),
                  // The chosen one has an edge: the fill alone differs
                  // 1.2:1 from the pill, too little to see for many.
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SunRadii.xs + 1),
                      side: i == selected
                          ? BorderSide(color: scheme.outline)
                          : BorderSide.none),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(SunRadii.xs + 1),
                    // Never switched off: a keyboard's focus would leave
                    // the choice that was just made.
                    onTap: () {
                      if (i != selected) onChanged(i);
                    },
                    child: ConstrainedBox(
                      // The button itself 48 dp: the pill's edge around
                      // it takes no touch.
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: SunSpace.m, vertical: SunSpace.xs),
                        // Round 7 (group AJ): at 320 dp and twice the
                        // text "Vandaag" broke into "Vandaa" and "g"; a
                        // word now shrinks a little instead of breaking.
                        child: Center(
                          widthFactor: 1,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(l,
                              maxLines: 1,
                              style: theme.textTheme.labelLarge?.copyWith(
                                  color: i == selected
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant,
                                  fontWeight: i == selected
                                      ? FontWeight.w600
                                      : FontWeight.w500)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The one number at the top of a card: a small label, a large value and
/// an optional quiet addition.
class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String? extra;
  const _Stat(this.label, this.value, {this.extra, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Round 8: a short addition ("69% zelf gebruikt") wraps as a whole,
    // not after "zelf" at a large text size.
    final add = extra == null
        ? null
        : extra!.length <= 28
            ? extra!.replaceAll(' ', '\u00A0')
            : extra;
    // Round 8: label and number read as one ("Nu, € 0,34"), not as two
    // stops for a screen reader.
    return MergeSemantics(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant)),
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: value,
                // A large standalone number: proportional figures.
                style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [],
                    color: scheme.onSurface)),
            if (add != null)
              TextSpan(
                  text: '  $add',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant)),
          ]),
        ),
      ],
      ),
    );
  }
}

enum _KeyMark { bar, line, dotted, dashed, band, wash }

/// One entry of a colour key: its mark, its name, perhaps its total.
class _KeyItem {
  final _KeyMark mark;
  final Color color;
  final String label;
  final String? value;
  final Key? valueKey;

  /// The hairline round a [_KeyMark.wash] swatch.
  final Color? edge;
  const _KeyItem(this.mark, this.color, this.label,
      {this.value, this.valueKey, this.edge});
}

/// The colour key of a chart, with the totals beside the names (instead
/// of a legend and a separate line of totals).
class _Keys extends StatelessWidget {
  final List<_KeyItem> items;

  /// A secondary row (what the shading means, not a series): smaller
  /// text and marks, so the series keys lead.
  final bool small;
  const _Keys(this.items, {this.small = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base = small ? theme.textTheme.labelSmall : theme.textTheme.bodySmall;
    final label = base?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: small ? FontWeight.w400 : null);
    final value = base?.copyWith(
        color: scheme.onSurface, fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    final markH = scaler.scale(small ? 8 : 10).clamp(8.0, 16.0);
    // Round 3: the mark beside the first line of its name, also when a
    // long name wraps at a large text size (it sat at the middle).
    final fontSize = label?.fontSize ?? 12;
    final lineH = scaler.scale(fontSize) * (label?.height ?? 1.33);
    final markTop = math.max(0.0, (lineH - markH) / 2);
    return Wrap(
      spacing: SunSpace.l,
      runSpacing: SunSpace.xs,
      children: [
        for (final it in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.only(top: markTop),
                  child: CustomPaint(
                      size: Size(markH * 1.4, markH),
                      painter: _KeyPainter(it.mark, it.color, edge: it.edge)),
                ),
              ),
              const SizedBox(width: SunSpace.xs + 2),
              // Name and total in one text, so a long name wraps with
              // its total at large text sizes.
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: it.label, style: label),
                    if (it.value != null) ...[
                      const TextSpan(text: ' '),
                      TextSpan(text: it.value, style: value),
                    ],
                  ]),
                  key: it.valueKey,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _KeyPainter extends CustomPainter {
  final _KeyMark mark;
  final Color color;
  final Color? edge;
  _KeyPainter(this.mark, this.color, {this.edge});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final fill = Paint()..color = color;
    switch (mark) {
      case _KeyMark.bar:
        final w = size.height * 0.8;
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH((size.width - w) / 2, 0, w, size.height),
                const Radius.circular(2)),
            fill);
      case _KeyMark.band:
        // As drawn in the chart: a wash with a firm strip on top.
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Offset.zero & size, const Radius.circular(2)),
            Paint()..color = color.withValues(alpha: 0.22));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(0, 0, size.width, 2.5),
                const Radius.circular(1.25)),
            fill);
      case _KeyMark.wash:
        // A wash a step off the card: with a hairline, or the swatch
        // would vanish.
        final r = RRect.fromRectAndRadius(
            (Offset.zero & size).deflate(0.5), const Radius.circular(2));
        canvas.drawRRect(r, fill);
        canvas.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = edge ?? color);
      case _KeyMark.line:
        canvas.drawLine(
            Offset(1, y),
            Offset(size.width - 1, y),
            Paint()
              ..color = color
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round);
      case _KeyMark.dotted:
        for (var x = 1.5; x < size.width; x += 5) {
          canvas.drawCircle(Offset(x, y), 1.2, fill);
        }
      case _KeyMark.dashed:
        final dash = Paint()
          ..color = color
          ..strokeWidth = 1.5;
        for (var x = 0.0; x < size.width; x += 10) {
          canvas.drawLine(Offset(x, y),
              Offset(math.min(size.width, x + 6), y), dash);
        }
    }
  }

  @override
  bool shouldRepaint(_KeyPainter old) =>
      old.mark != mark || old.color != color || old.edge != edge;
}

// ---------------------------------------------------------------------
// The chart: columns per slot (an hour, a day), lines over them, a
// recessive grid with its ticks at the right, a tap or a drag for the
// values of one slot.

typedef _Seg = ({double from, double to, Color color});

/// The columns of one slot side by side; each column one or more
/// segments from the zero line (up, or down below it).
class _Slot {
  final List<List<_Seg>> cols;

  /// Measured only in part (or already past): drawn faint, at [fade]
  /// of its colour.
  final bool faint;
  final double? fade;
  const _Slot(this.cols, {this.faint = false, this.fade});
}

enum _Stroke { solid, dotted }

/// A line through points (x in slots, y in values), cut at gaps.
class _Line {
  final List<List<Offset>> segs;
  final Color color;
  final _Stroke stroke;
  final bool wash;

  /// A dot (r 4, a ring of card around it) on the last point: the value
  /// now (Apple Weather, the battery apps).
  final bool endDot;
  const _Line(this.segs, this.color,
      {this.stroke = _Stroke.solid, this.wash = false, this.endDot = false});
}

/// A reference line across the plot at [value] (a day's mean price):
/// 1.5 dp, dashed, in the secondary text colour (data-viz mark specs).
typedef _Ref = ({double value, Color color});

/// A direct label above the column of [slot] whose top is [value]: used
/// sparingly, for the one value the card is about (the cheapest hour).
typedef _Mark = ({int slot, double value, String text});

/// A label under the chart at slot position [pos]; [level] 0 always
/// shows, deeper levels only where they fit; [align] -1 starts at [pos],
/// 0 centres on it, 1 ends at it.
typedef _XLabel = ({double pos, String text, int level, int align});

class _TipRow {
  final _KeyMark mark;
  final Color color;
  final String label;
  final String value;

  /// Rows of one [group] stand in one place in [_template] (the price's
  /// row, named after its hour's class); null: grouped by [label].
  final String? group;
  const _TipRow(this.mark, this.color, this.label, this.value, {this.group});
}

class _Tip {
  final String title;
  final List<_TipRow> rows;
  final String? note;
  const _Tip(this.title, this.rows, {this.note});
}

/// Round 8: a tap anywhere off a chart lets its picked slot go. The
/// screen's Listener tells every chart where a pointer went down ([at]);
/// a chart it missed lets its slot go.
class _TapScope extends ChangeNotifier {
  Offset? at;

  void pointerDown(Offset position) {
    at = position;
    notifyListeners();
  }

  static _TapScope? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_TapScopeWidget>()
      ?.scope;
}

class _TapScopeWidget extends InheritedWidget {
  final _TapScope scope;
  const _TapScopeWidget({required this.scope, required super.child});

  @override
  bool updateShouldNotify(_TapScopeWidget old) => old.scope != scope;
}

/// The slot a chart of a card has picked, and its values.
typedef _Picked = ({Object owner, _Tip tip});

/// A tooltip as large as any of [tips] may make it: the longest title,
/// every row (by name) with its longest value, the longest note. The
/// header reserves its height, so nothing below moves as the finger goes
/// from hour to hour.
_Tip _template(Iterable<_Tip> tips) {
  var title = '';
  String? note;
  final rows = <String, _TipRow>{};
  var longest = -1;
  for (final t in tips) {
    final n = t.title.length + (t.note?.length ?? 0);
    if (n > longest) {
      longest = n;
      title = t.title;
      note = t.note;
    }
    for (final r in t.rows) {
      final k = r.group ?? r.label;
      final o = rows[k];
      if (o == null ||
          r.value.length + r.label.length > o.value.length + o.label.length) {
        rows[k] = r;
      }
    }
  }
  return _Tip(title, [...rows.values], note: note);
}

/// Round 7 (group AJ): one [_template] per kind of slot (the same rows),
/// not one for all: an hour has either the grid in or out, a past hour
/// no forecast, an hour to come only the forecast. The union of every
/// row reserved a header two or three rows taller than any hour shows,
/// most of all at 320 dp and large text. The head takes the height of
/// the largest of these, so still nothing moves.
List<_Tip> _templates(Iterable<_Tip> tips) {
  final kinds = <String, List<_Tip>>{};
  for (final t in tips) {
    final k = [for (final r in t.rows) r.group ?? r.label].join('\u0000');
    kinds.putIfAbsent(k, () => []).add(t);
  }
  return kinds.isEmpty
      ? [const _Tip('', [])]
      : [for (final k in kinds.values) _template(k)];
}

/// A picked slot in one sentence, as a screen reader says it.
String _spoken(_Tip t) => [
      t.title,
      for (final r in t.rows)
        r.label.isEmpty ? r.value : S.veld(r.label, r.value),
      ?t.note,
    ].join("${S.zinPunt}${S.zinTussen}");

/// Holds the picked slot of one card ([_Chart.pick]).
class _PickHost extends StatefulWidget {
  final Widget Function(BuildContext context, ValueNotifier<_Picked?> pick)
      builder;
  const _PickHost({required this.builder});

  @override
  State<_PickHost> createState() => _PickHostState();
}

/// The picked slot of a card; [gone] once the card is.
class _PickNote extends ValueNotifier<_Picked?> {
  _PickNote() : super(null);
  bool gone = false;

  @override
  void dispose() {
    gone = true;
    super.dispose();
  }
}

class _PickHostState extends State<_PickHost> {
  final _pick = _PickNote();

  @override
  void dispose() {
    _pick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _pick);
}

/// The head of a card: its [headline], or while a slot is picked that
/// slot's values (round 8, in place of a floating box that covered the
/// plot). Both are laid out, with [templates] as the largest readouts, so
/// the head keeps one height and nothing below it moves.
class _Headed extends StatelessWidget {
  final ValueNotifier<_Picked?> pick;
  final Widget headline;
  final List<_Tip> templates;
  const _Headed(
      {required this.pick, required this.headline, required this.templates});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<_Picked?>(
        valueListenable: pick,
        builder: (context, p, _) => IndexedStack(
          alignment: AlignmentDirectional.topStart,
          index: p == null ? 0 : 1,
          children: [
            headline,
            // A live region: a screen reader says the values as they
            // change under the finger.
            Semantics(
              liveRegion: true,
              container: true,
              child: _Readout(p?.tip ?? templates.first,
                  key: const ValueKey('grafiek_uitlezing')),
            ),
            for (final t in templates) ExcludeSemantics(child: _Readout(t)),
          ],
        ),
      );
}

/// The values of one slot, as a header: the time, then each series with
/// its mark as in the key, the value leading.
class _Readout extends StatelessWidget {
  final _Tip tip;
  const _Readout(this.tip, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final value = theme.textTheme.titleSmall
        ?.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w700);
    final scaler = MediaQuery.textScalerOf(context);
    final markH = scaler.scale(10).clamp(8.0, 16.0);
    // The note beside the time, not on a line of its own: the head keeps
    // the height of the largest readout, so each line it saves is air the
    // headline does not have to carry.
    final head = small?.copyWith(
        color: scheme.onSurfaceVariant, fontWeight: FontWeight.w500);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The note beside the time, not on a line of its own: the head
        // keeps the height of the largest readout, so each line it saves
        // is air the headline does not have to carry.
        Wrap(
          spacing: SunSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tip.title, style: head),
            if (tip.note != null) ...[
              ExcludeSemantics(child: Text('·', style: head)),
              Text(tip.note!,
                  style: head?.copyWith(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w400)),
            ],
          ],
        ),
        const SizedBox(height: SunSpace.xs),
        Wrap(
          spacing: SunSpace.l,
          runSpacing: SunSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final r in tip.rows)
              Row(mainAxisSize: MainAxisSize.min, children: [
                CustomPaint(
                    size: Size(markH * 1.4, markH),
                    painter: _KeyPainter(r.mark, r.color)),
                const SizedBox(width: SunSpace.xs + 2),
                // Values lead, names follow.
                Text(r.value, style: value),
                if (r.label.isNotEmpty) ...[
                  const SizedBox(width: SunSpace.xs),
                  Flexible(
                    child: Text(r.label,
                        style:
                            small?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                ],
              ]),
          ],
        ),
      ],
    );
  }
}

/// The y axis: from the data's range, round ticks (always 0), labelled
/// by [label] (null: no labels, no grid, only the zero line).
class _YAxis {
  final double dataMin, dataMax;
  final List<double>? fixed;
  final String Function(double v, double step, bool top)? label;
  const _YAxis(this.dataMin, this.dataMax, {this.fixed, this.label});
}

class _Chart extends StatefulWidget {
  final int slots;
  final List<_Slot?> bars;
  final List<_Line> lines;
  final _YAxis y;
  final List<_XLabel> x;

  /// A second line under the hours: day names at their midnight.
  final List<_XLabel> days;

  /// Vertical hairlines (midnight in a two-day chart), in slots.
  final List<double> dividers;
  final (double, double)? band;
  final Color? bandColor;
  final List<_Ref> refs;
  final List<_Mark> marks;

  /// Spans without readings between measured parts (in slots): a quiet
  /// neutral wash, named "Niet gemeten" in the key.
  final List<(double, double)> gaps;

  /// Where now is, in slots; null: not in this chart.
  final double? now;
  final double plotHeight;

  /// How many places the tooltip snaps to (default: one per slot).
  final int? tipSlots;
  final _Tip? Function(int i)? tip;

  /// Round 8 (the coordinator's choice over a floating box): the values
  /// of the picked slot go to the card's header through this, which
  /// shows them in place of the headline ([_Headed]).
  final ValueNotifier<_Picked?> pick;

  const _Chart(
      {super.key,
      required this.slots,
      this.bars = const [],
      this.lines = const [],
      required this.y,
      this.x = const [],
      this.days = const [],
      this.dividers = const [],
      this.band,
      this.bandColor,
      this.refs = const [],
      this.marks = const [],
      this.gaps = const [],
      this.now,
      this.plotHeight = 150,
      this.tipSlots,
      this.tip,
      required this.pick});

  @override
  State<_Chart> createState() => _ChartState();
}

TextPainter _text(String t, TextStyle style, TextScaler scaler) =>
    TextPainter(
        text: TextSpan(text: t, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1)
      ..layout();

class _ChartState extends State<_Chart> {
  int? _picked;

  int get _tipSlots => widget.tipSlots ?? widget.slots;

  _TapScope? _taps;

  @override
  void initState() {
    super.initState();
    widget.pick.addListener(_onPick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final t = _TapScope.of(context);
    if (t != _taps) {
      _taps?.removeListener(_onTap);
      _taps = t?..addListener(_onTap);
    }
  }

  /// A pointer went down on the screen: off this chart, the picked slot
  /// goes and the headline comes back.
  void _onTap() {
    final box = _area.currentContext?.findRenderObject() as RenderBox?;
    final at = _taps?.at;
    if (box == null || !box.attached || at == null) return;
    if (!(Offset.zero & box.size).contains(box.globalToLocal(at))) _clear();
  }

  final _area = GlobalKey();

  @override
  void didUpdateWidget(_Chart old) {
    super.didUpdateWidget(old);
    if (old.pick != widget.pick) {
      old.pick.removeListener(_onPick);
      widget.pick.addListener(_onPick);
    }
    if (old.slots != widget.slots || old.tipSlots != widget.tipSlots) {
      _clear();
    }
  }

  @override
  void dispose() {
    _taps?.removeListener(_onTap);
    widget.pick.removeListener(_onPick);
    if (widget.pick.value?.owner == this) {
      // After this frame: the header may be building right now.
      final pick = widget.pick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (pick is _PickNote && !pick.gone && pick.value?.owner == this) {
          pick.value = null;
        }
      });
    }
    super.dispose();
  }

  /// Another chart of the card took the header (prices: today and
  /// tomorrow): this one lets its slot go.
  void _onPick() {
    if (_picked != null && widget.pick.value?.owner != this && mounted) {
      setState(() => _picked = null);
    }
  }

  /// The finger left (or a tap outside): the headline comes back.
  void _clear() {
    if (_picked != null && mounted) setState(() => _picked = null);
    if (widget.pick.value?.owner == this) widget.pick.value = null;
  }

  void _pick(double dx, Rect plot, {required bool toggle}) {
    if (widget.tip == null || plot.width <= 0) return;
    final i = ((dx - plot.left) / plot.width * _tipSlots)
        .floor()
        .clamp(0, _tipSlots - 1);
    final before = _picked;
    setState(() {
      if (widget.tip!(i) == null) {
        _picked = null;
      } else {
        _picked = toggle && _picked == i ? null : i;
      }
    });
    final p = _picked;
    if (p == null) {
      if (widget.pick.value?.owner == this) widget.pick.value = null;
    } else {
      final t = widget.tip!(p)!;
      widget.pick.value = (owner: this, tip: t);
      // VoiceOver hears the new values once; TalkBack reads the header
      // by itself (a live region, see [_Headed]).
      if (p != before) announce(context, _spoken(t), alsoShown: true);
    }
    // A light tick at each new hour while dragging, as Stocks and Health
    // do when scrubbing.
    if (!toggle && _picked != null && _picked != before) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ChartColors.of(context);
    // Round 3: the axis labels grow with the text size up to 1.5 times
    // (at 2.0 the kW gutter took a third of the plot); the values stay
    // readable at full size in the tooltip, the keys and the table.
    final full = MediaQuery.textScalerOf(context);
    final scaler = full.clamp(maxScaleFactor: 1.5);
    final grow = (full.scale(10) / 10).clamp(1.0, 1.3);
    final plotHeight = widget.plotHeight * grow;
    final animate = !MediaQuery.disableAnimationsOf(context);
    final style = (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12))
        .copyWith(
            color: colors.muted,
            fontFeatures: const [FontFeature.tabularFigures()]);
    final probe = _text('0', style, scaler);
    final lineH = probe.height;
    probe.dispose();
    final top = lineH + 6;
    final height = top +
        plotHeight +
        SunSpace.xs +
        lineH +
        (widget.days.isEmpty ? 0 : lineH + 2);
    final shared = _GutterScope.of(context);
    Widget layout(double minGutter) => LayoutBuilder(builder: (context, c) {
      final width = c.maxWidth;
      // The axis: as many round steps as fit the plot's height.
      final y = widget.y;
      final maxSteps =
          (plotHeight / math.max(24, lineH * 1.1)).floor().clamp(2, 6);
      final ax = y.fixed != null
          ? (lo: y.fixed!.first, hi: y.fixed!.last, step: 0.0)
          : chartAxis(y.dataMin, y.dataMax, maxSteps);
      final ticks = y.fixed ??
          [
            for (var k = (ax.lo / ax.step - 1e-9).ceil();
                k <= (ax.hi / ax.step).round();
                k++)
              k * ax.step
          ];
      final labels = <(double, String)>[
        if (y.label != null)
          for (final t in ticks)
            (t, y.label!(t, ax.step, t == ticks.last && t > 0)),
      ];
      var gutter = 0.0;
      for (final (_, s) in labels) {
        final tp = _text(s, style, scaler);
        gutter = math.max(gutter, tp.width);
        tp.dispose();
      }
      if (gutter > 0) gutter += SunSpace.s;
      if (shared != null && gutter > shared.value) {
        final need = gutter;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (need > shared.value) shared.value = need;
        });
      }
      gutter = math.max(gutter, minGutter);
      final plot =
          Rect.fromLTWH(0, top, math.max(1, width - gutter), plotHeight);
      final picked = _picked;
      final tipX = picked == null
          ? null
          : plot.left + (picked + 0.5) * plot.width / _tipSlots;
      // Round 8: a tap shows the slot until a second tap or a tap
      // elsewhere; a drag shows each slot under the finger until it lets
      // go (Stocks, Health).
      return KeyedSubtree(
        key: _area,
        child: SizedBox(
        height: height,
        width: width,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // For fingers and a mouse: a screen reader has the chart's
          // sentence and its table, and met a stop without words here.
          excludeFromSemantics: true,
          onTapDown: (d) => _pick(d.localPosition.dx, plot, toggle: true),
          onHorizontalDragStart: (d) =>
              _pick(d.localPosition.dx, plot, toggle: false),
          onHorizontalDragUpdate: (d) =>
              _pick(d.localPosition.dx, plot, toggle: false),
          onHorizontalDragEnd: (_) => _clear(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  // Time runs left to right in every language (a clock
                  // scale).
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    // Round 3: the marks grow from the zero line once, when
                    // the chart appears or its day changes (Health,
                    // Fitness); not when the phone asks for no animation.
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: animate ? 0.0 : 1.0, end: 1.0),
                      duration: animate
                          // Final review: 300 ms, the app's longest
                          // movement (test 241), not 450.
                          ? const Duration(milliseconds: 300)
                          : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => CustomPaint(
                      painter: _ChartPainter(
                        t: t,
                        slots: widget.slots,
                        bars: widget.bars,
                        lines: widget.lines,
                        lo: ax.lo,
                        hi: ax.hi,
                        ticks: ticks,
                        labels: labels,
                        grid: y.label != null,
                        x: widget.x,
                        days: widget.days,
                        dividers: widget.dividers,
                        band: widget.band,
                        bandColor: widget.bandColor,
                        refs: widget.refs,
                        marks: widget.marks,
                        gaps: widget.gaps,
                        now: widget.now,
                        pickedX: tipX,
                        pickedSlot: picked == null
                            ? null
                            : (picked * widget.slots ~/ _tipSlots),
                        plot: plot,
                        colors: colors,
                        label: style,
                        scaler: scaler,
                      ),
                    ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      );
    });
    if (shared == null) return layout(0);
    return ValueListenableBuilder<double>(
        valueListenable: shared, builder: (context, v, _) => layout(v));
  }
}

/// The table twin of a chart (WCAG; the data-viz method: "every chart has
/// a table view"): closed by default, one row per slot with values, one
/// column per series, the same rows as the tooltip.
class _Table extends StatefulWidget {
  final List<_Tip> rows;

  /// The name of the first column ("Tijd", "Dag"): round 8, a screen
  /// reader announced an empty header cell.
  final String head;

  /// The card's title, for a screen reader: round 7 (group AJ), five
  /// buttons "Toon als tabel" in a row did not say which chart they open.
  final String name;
  const _Table(this.rows,
      {super.key, required this.head, required this.name});

  @override
  State<_Table> createState() => _TableState();
}

class _TableState extends State<_Table> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final rows = [for (final r in widget.rows) if (r.rows.isNotEmpty) r];
    if (rows.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final cols = <String, _TipRow>{};
    // Round 7 (group AJ): a column whose rows wear more than one colour
    // (the prices: cheap, ordinary, dear) gets no mark in its head; it
    // wore the colour of the first hour, as if every price were cheap.
    final mixed = <String>{};
    for (final r in rows) {
      for (final c in r.rows) {
        final o = cols.putIfAbsent(c.label, () => c);
        if (o.color != c.color || o.mark != c.mark) mixed.add(c.label);
      }
    }
    Widget cell(Widget child, {bool end = false}) => Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: SunSpace.s, vertical: SunSpace.xs),
          child: Align(
              alignment: end
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              child: child),
        );
    final head = small?.copyWith(
        color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600);
    final value = small?.copyWith(
        color: scheme.onSurface,
        fontFeatures: const [FontFeature.tabularFigures()]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Round 8: the button says whether its table is open.
        Semantics(
          expanded: _open,
          child: TextButton.icon(
          key: const ValueKey('grafiek_tabel_knop'),
          style: TextButton.styleFrom(
              padding: const EdgeInsetsDirectional.only(end: SunSpace.s),
              minimumSize: const Size(48, 48),
              alignment: AlignmentDirectional.centerStart),
          onPressed: () => setState(() => _open = !_open),
          icon: AppIcon(_open ? Icons.expand_less : Icons.table_rows_outlined,
              size: MediaQuery.textScalerOf(context).scale(18).clamp(18, 30)),
          label: Text(_open ? S.grafiekVerbergTabel : S.grafiekToonTabel,
              semanticsLabel: S.veld(
                  _open ? S.grafiekVerbergTabel : S.grafiekToonTabel,
                  widget.name)),
        ),
        ),
        if (_open)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              key: const ValueKey('grafiek_tabel'),
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                  horizontalInside: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.6))),
              children: [
                TableRow(children: [
                  cell(Text(widget.head, style: head)),
                  for (final c in cols.values)
                    cell(
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          if (!mixed.contains(c.label)) ...[
                            ExcludeSemantics(
                              child: CustomPaint(
                                  size: const Size(12, 10),
                                  painter: _KeyPainter(c.mark, c.color)),
                            ),
                            const SizedBox(width: SunSpace.xs),
                          ],
                          Text(c.label, style: head),
                        ]),
                        end: true),
                ]),
                // Round 7 (group AJ): a screen reader read a row cell by
                // cell ("13:00–14:00", "1,2 kW", "0,3 kW") without saying
                // which value was which; now each row is one sentence,
                // as the header says a picked hour.
                for (final r in rows)
                  TableRow(children: [
                    cell(Semantics(
                      label: _spoken(r),
                      child: ExcludeSemantics(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: r.title, style: value),
                          if (r.note != null)
                            TextSpan(
                                text: '\n${r.note}',
                                style: small?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic)),
                        ])),
                      ),
                    )),
                    for (final c in cols.keys)
                      cell(
                          ExcludeSemantics(
                            child: Text(
                                r.rows
                                        .where((x) => x.label == c)
                                        .firstOrNull
                                        ?.value ??
                                    '–',
                                style: value),
                          ),
                          end: true),
                  ]),
              ],
            ),
          ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  /// How far the marks have grown from the zero line (0..1).
  final double t;
  final int slots;
  final List<_Slot?> bars;
  final List<_Line> lines;
  final double lo, hi;
  final List<double> ticks;
  final List<(double, String)> labels;
  final bool grid;
  final List<_XLabel> x, days;
  final List<double> dividers;
  final (double, double)? band;
  final Color? bandColor;
  final List<_Ref> refs;
  final List<_Mark> marks;
  final List<(double, double)> gaps;
  final double? now;
  final double? pickedX;
  final int? pickedSlot;
  final Rect plot;
  final ChartColors colors;
  final TextStyle label;
  final TextScaler scaler;

  _ChartPainter(
      {this.t = 1,
      required this.slots,
      required this.bars,
      required this.lines,
      required this.lo,
      required this.hi,
      required this.ticks,
      required this.labels,
      required this.grid,
      required this.x,
      required this.days,
      required this.dividers,
      required this.band,
      required this.bandColor,
      this.refs = const [],
      this.marks = const [],
      this.gaps = const [],
      required this.now,
      required this.pickedX,
      required this.pickedSlot,
      required this.plot,
      required this.colors,
      required this.label,
      required this.scaler});

  double get _slotW => plot.width / slots;
  double _x(double slot) => plot.left + slot.clamp(0, slots) * _slotW;
  double _y(double v) =>
      plot.bottom - ((v - lo) / (hi - lo)).clamp(0.0, 1.0) * plot.height;

  /// [v] grown [t] of the way from zero (the entry animation).
  double _g(double v) => v * t;

  @override
  void paint(Canvas canvas, Size size) {
    final b = band;
    if (b != null && bandColor != null) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(_x(b.$1), plot.top, _x(b.$2), plot.bottom),
              const Radius.circular(3)),
          Paint()..color = bandColor!);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(_x(b.$1), plot.top, _x(b.$2), plot.top + 3),
              const Radius.circular(1.5)),
          Paint()..color = colors.bandEdge);
    }
    for (final (a, z) in gaps) {
      canvas.drawRect(Rect.fromLTRB(_x(a), plot.top, _x(z), plot.bottom),
          Paint()..color = colors.gap);
    }
    final hair = Paint()
      ..color = colors.grid
      ..strokeWidth = 1;
    if (grid) {
      for (final t in ticks) {
        if (t == 0) continue;
        canvas.drawLine(
            Offset(plot.left, _y(t)), Offset(plot.right, _y(t)), hair);
      }
    }
    for (final d in dividers) {
      canvas.drawLine(
          Offset(_x(d), plot.top), Offset(_x(d), plot.bottom), hair);
    }
    // The picked slot, a soft column behind the bars.
    final ps = pickedSlot;
    if (ps != null && bars.isNotEmpty) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTRB(
                  _x(ps.toDouble()), plot.top, _x(ps + 1.0), plot.bottom),
              const Radius.circular(3)),
          Paint()..color = colors.ink.withValues(alpha: 0.07));
    }
    if (pickedX != null && bars.isNotEmpty) {
      canvas.drawLine(Offset(pickedX!, plot.top), Offset(pickedX!, plot.bottom),
          Paint()
            ..color = colors.ink.withValues(alpha: 0.6)
            ..strokeWidth = 1);
    }
    final n0 = now;
    if (n0 != null && n0 >= 0 && n0 <= slots && bars.isNotEmpty) {
      canvas.drawLine(Offset(_x(n0), plot.top), Offset(_x(n0), plot.bottom),
          Paint()
            ..color = colors.ink.withValues(alpha: 0.7)
            ..strokeWidth = 1);
    }
    _paintBars(canvas);
    // The zero line: the axis the bars grow from.
    canvas.drawLine(Offset(plot.left, _y(0)), Offset(plot.right, _y(0)),
        Paint()
          ..color = colors.axis
          ..strokeWidth = 1);
    // Reference lines over the bars, under the data lines.
    _paintRefs(canvas);
    for (final l in lines) {
      _paintLine(canvas, l);
    }
    final n = now;
    Rect? nowLabel;
    if (n != null && n >= 0 && n <= slots) {
      final nx = _x(n);
      // Round 3: a thinner line with a dot at its top (the weather and
      // price apps), so "now" reads as a moment, not as a bar.
      final ink = colors.ink.withValues(alpha: 0.7);
      // Round 8: with columns the line is drawn behind them (above, in
      // _paintBars' turn), as Swift Charts puts its rule behind the data:
      // over the column of this hour it read as a dark stripe in the bar.
      if (bars.isEmpty) {
        canvas.drawLine(Offset(nx, plot.top), Offset(nx, plot.bottom),
            Paint()
              ..color = ink
              ..strokeWidth = 1);
      }
      canvas.drawCircle(Offset(nx, plot.top), 3, Paint()..color = ink);
      final tp = _text(S.nuLabel, label.copyWith(color: colors.ink,
          fontWeight: FontWeight.w600), scaler);
      final left = (nx - tp.width / 2)
          .clamp(plot.left, math.max(plot.left, plot.right - tp.width))
          .toDouble();
      nowLabel =
          Rect.fromLTWH(left, plot.top - tp.height - 4, tp.width, tp.height);
      tp.paint(canvas, nowLabel.topLeft);
      tp.dispose();
    }
    final px = pickedX;
    if (px != null && bars.isEmpty) {
      canvas.drawLine(Offset(px, plot.top), Offset(px, plot.bottom),
          Paint()
            ..color = colors.ink.withValues(alpha: 0.6)
            ..strokeWidth = 1);
    }
    // Round 8: with columns the crosshair rises from the picked column to
    // the top (drawn under the columns, like the now line), so the hour
    // read in the header stays marked in the plot.
    _paintMarks(canvas, nowLabel);
    _paintYLabels(canvas);
    _paintXLabels(canvas, x, plot.bottom + SunSpace.xs);
    if (days.isNotEmpty) {
      final probe = _text('0', label, scaler);
      final h = probe.height;
      probe.dispose();
      _paintXLabels(canvas, days, plot.bottom + SunSpace.xs + h + 2,
          strong: true);
    }
  }

  void _paintBars(Canvas canvas) {
    final slotW = _slotW;
    for (final (i, s) in bars.indexed) {
      if (s == null || s.cols.isEmpty) continue;
      final c = s.cols.length;
      const colGap = 1.0;
      // A 2 dp gap of card between slots; bars at most 24 dp.
      final barW = ((slotW - 2 - colGap * (c - 1)) / c).clamp(1.0, 24.0);
      final total = barW * c + colGap * (c - 1);
      final left0 = plot.left + i * slotW + (slotW - total) / 2;
      final r = math.min(3.0, barW / 2);
      for (final (k, col) in s.cols.indexed) {
        final left = left0 + k * (barW + colGap);
        // Only the outer end of a column (each way) is rounded.
        final upEnd = col.fold(0.0, (m, g) => math.max(m, g.to));
        final downEnd = col.fold(0.0, (m, g) => math.min(m, g.to));
        for (final seg in col) {
          if (seg.to == seg.from) continue;
          var a = _y(_g(seg.from)), z = _y(_g(seg.to));
          final up = seg.to > seg.from;
          // A segment stacked on another: a 2 dp gap of card between.
          if (seg.from != 0 && (a - z).abs() > 3) a += up ? -2 : 2;
          // At least 1.5 dp, so an hour at about zero still shows.
          if ((a - z).abs() < 1.5) z = up ? a - 1.5 : a + 1.5;
          final rect = Rect.fromLTRB(
              left, math.min(a, z), left + barW, math.max(a, z));
          final outer = seg.to == (up ? upEnd : downEnd);
          final rr = outer ? Radius.circular(r) : Radius.zero;
          canvas.drawRRect(
              RRect.fromRectAndCorners(rect,
                  topLeft: up ? rr : Radius.zero,
                  topRight: up ? rr : Radius.zero,
                  bottomLeft: up ? Radius.zero : rr,
                  bottomRight: up ? Radius.zero : rr),
              Paint()
                ..color = seg.color.withValues(
                    alpha: seg.color.a *
                        (s.faint ? (s.fade ?? colors.fade) : 1) *
                        // Round 3: while one hour is picked, the others
                        // step back (emphasis), as Health and Fitness do.
                        (pickedSlot != null && pickedSlot != i
                            ? colors.stepBack
                            : 1)));
        }
      }
    }
  }

  void _paintLine(Canvas canvas, _Line l) {
    for (final seg in l.segs) {
      if (seg.isEmpty) continue;
      final pts = [for (final p in seg) Offset(_x(p.dx), _y(_g(p.dy)))];
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, 2, Paint()..color = l.color);
        continue;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (l.wash) {
        final base = _y(math.max(lo, 0));
        final fill = Path.from(path)
          ..lineTo(pts.last.dx, base)
          ..lineTo(pts.first.dx, base)
          ..close();
        canvas.drawPath(fill, Paint()..color = l.color.withValues(alpha: 0.1));
      }
      // Round 8: over columns a line wears a ring of card (the data-viz
      // method: a 2 dp surface ring on overlapping marks), so the house
      // line does not melt into a column of the grid. Final review: a
      // ring of 0.75 dp, not 1.5: the wider ring cut a steep line's
      // column (the car charging at 9:00) into a thin spike.
      final cased = bars.isNotEmpty;
      switch (l.stroke) {
        case _Stroke.solid:
          if (cased) {
            canvas.drawPath(
                path,
                Paint()
                  ..color = colors.card
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3.5
                  ..strokeJoin = StrokeJoin.round
                  ..strokeCap = StrokeCap.round);
          }
          canvas.drawPath(
              path,
              Paint()
                ..color = l.color
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2
                ..strokeJoin = StrokeJoin.round
                ..strokeCap = StrokeCap.round);
        case _Stroke.dotted:
          final dot = Paint()..color = l.color;
          final ring = Paint()..color = colors.card;
          for (final m in path.computeMetrics()) {
            final at = [
              for (var d = 0.0; d <= m.length; d += 5)
                ?m.getTangentForOffset(d)?.position
            ];
            if (cased) {
              for (final p in at) {
                canvas.drawCircle(p, 2.4, ring);
              }
            }
            for (final p in at) {
              canvas.drawCircle(p, 1.2, dot);
            }
          }
      }
    }
    final last = l.segs.lastWhere((s) => s.isNotEmpty,
        orElse: () => const <Offset>[]);
    if (l.endDot && last.isNotEmpty) {
      final p = Offset(_x(last.last.dx), _y(_g(last.last.dy)));
      canvas.drawCircle(p, 6, Paint()..color = colors.card);
      canvas.drawCircle(p, 4, Paint()..color = l.color);
    }
  }

  void _paintRefs(Canvas canvas) {
    for (final r in refs) {
      final y = _y(_g(r.value));
      final dash = Paint()
        ..color = r.color
        ..strokeWidth = 1.5;
      for (var x = plot.left; x < plot.right; x += 10) {
        canvas.drawLine(
            Offset(x, y), Offset(math.min(plot.right, x + 6), y), dash);
      }
    }
  }

  void _paintMarks(Canvas canvas, Rect? nowLabel) {
    for (final m in marks) {
      final tp = _text(m.text,
          label.copyWith(color: colors.ink, fontWeight: FontWeight.w700),
          scaler);
      final cx = _x(m.slot + 0.5);
      var left = (cx - tp.width / 2)
          .clamp(plot.left, math.max(plot.left, plot.right - tp.width))
          .toDouble();
      // Final polish: never on a bar or on a reference line. Above the
      // highest column the label spans, then above any reference line it
      // would touch; a hairline leads down to its own column.
      final own = _y(_g(math.max(0, m.value)));
      double topFor(double left) {
        var bottom = own - 4;
        final first =
            ((left - plot.left) / _slotW).floor().clamp(0, slots - 1);
        final lastSlot = ((left + tp.width - plot.left) / _slotW)
            .floor()
            .clamp(0, slots - 1);
        for (var j = first; j <= lastSlot && j < bars.length; j++) {
          final b = bars[j];
          if (b == null) continue;
          for (final col in b.cols) {
            final up = col.fold(0.0, (a, g) => math.max(a, g.to));
            bottom = math.min(bottom, _y(_g(up)) - 4);
          }
        }
        for (final r in refs) {
          final ry = _y(_g(r.value));
          if (bottom + 3 > ry && bottom - tp.height - 3 < ry) {
            bottom = math.min(bottom, ry - 5);
          }
        }
        return math.max(plot.top - tp.height - 2, bottom - tp.height);
      }

      var top = topFor(left);
      // Round 8: the cheapest hour right after now put its price on the
      // "nu" above the plot; it steps aside, its hairline still leads to
      // its own column.
      if (nowLabel != null &&
          nowLabel.overlaps(Rect.fromLTWH(left, top, tp.width, tp.height))) {
        left = chartLabelBeside(left, tp.width, nowLabel.left,
            nowLabel.right, plot.left, plot.right,
            toRight: cx >= nowLabel.center.dx);
        top = topFor(left);
      }
      if (own - (top + tp.height) > 6) {
        canvas.drawLine(Offset(cx, top + tp.height + 1), Offset(cx, own - 2),
            Paint()
              ..color = colors.ink.withValues(alpha: 0.5)
              ..strokeWidth = 1);
      }
      // Final review: on a patch of card, so the picked hour's line,
      // which rises to the top of the plot, does not run through it.
      canvas.drawRect(
          Rect.fromLTWH(left - 2, top, tp.width + 4, tp.height),
          Paint()..color = colors.card);
      tp.paint(canvas, Offset(left, top));
      tp.dispose();
    }
  }

  void _paintYLabels(Canvas canvas) {
    if (labels.isEmpty) return;
    // Zero first, then the others where they do not touch a drawn one.
    final order = [
      ...labels.where((l) => l.$1 == 0),
      ...labels.where((l) => l.$1 != 0).toList().reversed,
    ];
    final drawn = <Rect>[];
    for (final (v, s) in order) {
      final tp = _text(s, label, scaler);
      final top = _y(v) - tp.height / 2;
      final r = Rect.fromLTWH(plot.right + SunSpace.s, top, tp.width, tp.height);
      if (drawn.every((d) => !d.inflate(1).overlaps(r))) {
        tp.paint(canvas, r.topLeft);
        drawn.add(r);
      }
      tp.dispose();
    }
  }

  void _paintXLabels(Canvas canvas, List<_XLabel> all, double top,
      {bool strong = false}) {
    if (all.isEmpty) return;
    final style = strong
        ? label.copyWith(fontWeight: FontWeight.w600, color: colors.ink)
        : label;
    final maxLevel = all.map((l) => l.level).reduce(math.max);
    List<(Rect, TextPainter)> place(int level) {
      final out = <(Rect, TextPainter)>[];
      for (final l in all.where((l) => l.level <= level)) {
        final tp = _text(l.text, style, scaler);
        final x0 = _x(l.pos);
        final left = switch (l.align) {
          -1 => x0,
          1 => x0 - tp.width,
          _ => x0 - tp.width / 2,
        }
            .clamp(plot.left, math.max(plot.left, plot.right - tp.width))
            .toDouble();
        out.add((Rect.fromLTWH(left, top, tp.width, tp.height), tp));
      }
      return out;
    }

    bool fits(List<(Rect, TextPainter)> ps) {
      for (var i = 1; i < ps.length; i++) {
        // Round 4: a finer level only with clear air between labels (at
        // 8 dp "12 15 18 21" ran together at large text).
        if (ps[i].$1.left < ps[i - 1].$1.right + SunSpace.m) return false;
      }
      return true;
    }

    for (var level = maxLevel; level >= 0; level--) {
      final ps = place(level);
      if (fits(ps) || level == 0) {
        // Even the always-shown ones skip one that would overlap; from
        // the right, so the latest (today, the day's end) always shows.
        final drawn = <Rect>[];
        for (final (r, tp) in ps.reversed) {
          // Final review: 4 dp of air, not 8: at twice the text size
          // the 7 weekdays fit with 6 dp, and the 8 dropped "Wo" alone.
          if (drawn.every((d) =>
              r.right + SunSpace.xs <= d.left ||
              r.left >= d.right + SunSpace.xs)) {
            tp.paint(canvas, r.topLeft);
            drawn.add(r);
          }
          tp.dispose();
        }
        return;
      }
      for (final (_, tp) in ps) {
        tp.dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// The hours of a chart of [slots] hours from [from]: 0 and 12 always
/// where they fit, then 6 and 18, then every 3 hours; under the middle of
/// the hour ([centred], for columns) or at its start (for lines).
List<_XLabel> _hourAxis(DateTime from, int slots,
    {required bool centred, int finest = 3}) {
  final out = <_XLabel>[];
  for (var i = 0; i < slots; i++) {
    // Round 7 (group AJ): the town's clock as fields ([placeFields]), not
    // a DateTime on the phone's clock: a phone whose own clock skipped
    // that hour (summer time where the phone is, not in the town) moved
    // the town's 02:00 to 03:00, so "3" stood under two columns.
    final w = placeFields(from.add(Duration(hours: i)));
    if (w.minute != 0) continue;
    final level = w.hour == 0
        ? 0
        : w.hour % 12 == 0
            ? 1
            : w.hour % 6 == 0
                ? 2
                : w.hour % 3 == 0
                    ? 3
                    : 9;
    if (level > finest) continue;
    out.add((
      pos: centred ? i + 0.5 : i.toDouble(),
      text: axisHour(w.hour),
      level: level,
      align: 0
    ));
  }
  return out;
}

/// Tests: the hour labels of [_hourAxis] as (position, text).
@visibleForTesting
List<(double, String)> debugHourAxis(DateTime from, int slots,
        {int finest = 3}) =>
    [
      for (final l in _hourAxis(from, slots, centred: false, finest: finest))
        (l.pos, l.text)
    ];

/// The tooltip of an hour without any reading: "Niet gemeten" once the
/// hour has begun ([now] null: a day already over); null for an hour
/// still to come.
_Tip? _gap(DateTime start, DateTime? now) =>
    now != null && !now.isAfter(start)
        ? null
        : _Tip(windowText(start, start.add(const Duration(hours: 1))), const [],
            note: S.grafiekNietGemeten);

/// The notes of a tooltip on one line ("Deels gemeten · Beste uren");
/// null when there are none.
String? _notes(List<String> notes) => notes.isEmpty ? null : notes.join(' · ');

/// The title of an hour's tooltip and table row: "13:00–14:00", and
/// round 8, "· nu" for the hour that holds [now] (in the table the row of
/// now was not to be found).
String _hourTitle(DateTime start, DateTime? now,
    [Duration length = const Duration(hours: 1)]) {
  final end = start.add(length);
  final w = windowText(start, end);
  return now != null && !now.isBefore(start) && now.isBefore(end)
      ? '$w · ${S.nuLabel}'
      : w;
}

/// The hours from [from] to [to] (23 or 25 on a clock change).
int _hoursBetween(DateTime from, DateTime to) =>
    math.max(1, to.difference(from).inMinutes ~/ 60);

/// A time as slots (hours) from [from].
double _slotOf(DateTime from, DateTime t) =>
    t.difference(from).inSeconds / 3600;

/// "4 kW" at the top of a power axis, "2" below it.
String _kwTick(double w, double step, bool top) {
  final digits = step >= 1000 || step == 0 ? 0 : 1;
  final n = S.decimal(w / 1000, digits: digits);
  return top ? unitText('$n\u00A0kW') : n;
}

/// The bins of each hour from [from], as sums per series.
class _Hour {
  final Map<MeasureSeries, ({double sum, double pos, double neg, int n})> v =
      {};
  void add(MeasureBin b) {
    for (final s in MeasureSeries.values) {
      final m = b.mean(s);
      if (m == null) continue;
      final o = v[s] ?? (sum: 0.0, pos: 0.0, neg: 0.0, n: 0);
      v[s] = (
        sum: o.sum + m,
        pos: o.pos + math.max(0, m),
        neg: o.neg + math.min(0, m),
        n: o.n + 1
      );
    }
  }

  /// The mean power while measured; null: not measured this hour.
  double? mean(MeasureSeries s) {
    final o = v[s];
    return o == null ? null : o.sum / o.n;
  }

  double? pos(MeasureSeries s) {
    final o = v[s];
    return o == null ? null : o.pos / o.n;
  }

  double? neg(MeasureSeries s) {
    final o = v[s];
    return o == null ? null : o.neg / o.n;
  }

  /// Round 7 (group AJ): how many bins of this hour hold any of [ss]. A
  /// bin with only the battery's charge (or only a housemate's appliance)
  /// is no measurement of the sun or the grid: counted by [bins], it made
  /// an hour of three bins of sun look whole.
  int binsOf(Iterable<MeasureSeries> ss) =>
      ss.fold(0, (m, s) => math.max(m, v[s]?.n ?? 0));
}

/// [bins] per hour from [from], [slots] hours.
List<_Hour> _hours(List<MeasureBin> bins, DateTime from, int slots) {
  final out = [for (var i = 0; i < slots; i++) _Hour()];
  for (final b in bins) {
    final i = b.startUtc.difference(from).inMinutes ~/ 60;
    if (i >= 0 && i < slots) out[i].add(b);
  }
  return out;
}

/// Whether hour [i] from [from] was measured for less than three quarters
/// of its time (of the part already past when [now] is in it), counting
/// the bins that hold one of the chart's [series].
bool _partial(_Hour h, int i, DateTime from, DateTime? now,
    Iterable<MeasureSeries> series) {
  final n = h.binsOf(series);
  if (n == 0) return false;
  var expected = 60 ~/ kMeasureBin.inMinutes;
  if (now != null) {
    final start = from.add(Duration(hours: i));
    final past = now.difference(start).inMinutes;
    if (past < 60) {
      expected = math.max(1, (past / kMeasureBin.inMinutes).ceil());
    }
  }
  return n < expected * 0.75;
}

/// Round 7 (group AJ): the spans of hours already begun without any
/// reading of [series], in slots, for the "Niet gemeten" wash (as the
/// battery's gaps): an hour left empty read as an hour without sun. The
/// hour of [now] only up to now; [now] null: a day already over.
List<(double, double)> _unmeasured(List<_Hour> hours, DateTime from,
    DateTime? now, Iterable<MeasureSeries> series) {
  final out = <(double, double)>[];
  final end = now == null ? hours.length.toDouble() : _slotOf(from, now);
  for (var i = 0; i < hours.length && i < end; i++) {
    if (hours[i].binsOf(series) > 0) continue;
    final z = math.min(i + 1.0, end);
    if (out.isNotEmpty && out.last.$2 == i) {
      out.last = (out.last.$1, z);
    } else {
      out.add((i.toDouble(), z));
    }
  }
  return out;
}

// ---------------------------------------------------------------------
// Power.

/// The series the power chart is drawn from (the house is worked out
/// from them).
const _powerSeries = [MeasureSeries.pv, MeasureSeries.grid];

class _PowerChart extends StatelessWidget {
  final DateTime from, to;
  final List<MeasureBin> bins;
  final MeasureDay? day;
  final DayData? plan;
  final DateTime? nowUtc;
  const _PowerChart(
      {super.key,
      required this.from,
      required this.to,
      required this.bins,
      required this.day,
      required this.plan,
      required this.nowUtc});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ChartColors.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final slots = _hoursBetween(from, to);
    final hours = _hours(bins, from, slots);
    final hasPv = bins.any((b) => b.mean(MeasureSeries.pv) != null);
    final hasGrid = bins.any((b) => b.mean(MeasureSeries.grid) != null);
    final hasHouse = bins.any((b) => b.mean(MeasureSeries.house) != null);
    final p = plan;
    final forecast = p != null && p.hasForecast
        ? [
            for (var i = 0; i < p.steps.length && i < p.acKw.length; i++)
              (
                p.steps[i].startUtc.add(p.steps[i].duration ~/ 2),
                p.acKw[i] * 1000,
                p.acKw[i] * p.steps[i].duration.inMinutes / 60,
              )
          ]
        : const <(DateTime, double, double)>[];
    final forecastKwh = forecast.fold(0.0, (a, f) => a + f.$3);
    // What was expected in the measured minutes only: the measured kWh are
    // those while the app was open, and beside the whole day's forecast
    // they looked like panels that fail.
    var expectedMeasured = 0.0;
    if (p != null && p.hasForecast) {
      for (final b in bins) {
        if (b.mean(MeasureSeries.pv) == null) continue;
        final kw = expectedKwAt(p.steps, p.acKw, b.startUtc) ?? 0;
        expectedMeasured += kw * kMeasureBin.inMinutes / 60;
      }
    }
    // The dotted line only where the sun is expected (and one step of
    // zero on either side), not along the night.
    final lit = [
      for (final (i, f) in forecast.indexed)
        if (f.$2 > 0 ||
            (i > 0 && forecast[i - 1].$2 > 0) ||
            (i + 1 < forecast.length && forecast[i + 1].$2 > 0))
          f
    ];
    var top = 0.0, bottom = 0.0;
    final slotsOut = <_Slot?>[];
    for (final (i, h) in hours.indexed) {
      final pv = h.mean(MeasureSeries.pv);
      final gIn = h.pos(MeasureSeries.grid);
      final gOut = h.neg(MeasureSeries.grid);
      if (pv == null && gIn == null) {
        slotsOut.add(null);
        continue;
      }
      top = math.max(top, math.max(pv ?? 0, gIn ?? 0));
      bottom = math.min(bottom, gOut ?? 0);
      // One column: what came in (the sun, then the grid on top of it)
      // above zero, what went out to the grid below it.
      final sunTop = pv ?? 0.0;
      top = math.max(top, sunTop + (gIn ?? 0));
      slotsOut.add(_Slot([
        [
          if (pv != null) (from: 0.0, to: pv, color: colors.sun),
          if (gIn != null)
            (from: sunTop, to: sunTop + gIn, color: colors.gridIn),
          if (gOut != null) (from: 0.0, to: gOut, color: colors.gridOut),
        ],
      ], faint: _partial(h, i, from, nowUtc, _powerSeries)));
    }
    final houseLine = <List<Offset>>[[]];
    for (final (i, h) in hours.indexed) {
      final v = h.mean(MeasureSeries.house);
      if (v == null) {
        if (houseLine.last.isNotEmpty) houseLine.add([]);
        continue;
      }
      top = math.max(top, v);
      houseLine.last.add(Offset(i + 0.5, v));
    }
    for (final f in forecast) {
      top = math.max(top, f.$2);
    }
    final gaps = _unmeasured(hours, from, nowUtc, _powerSeries);
    final ws = p?.plan.windowStartUtc, we = p?.plan.windowEndUtc;
    final band = ws != null && we != null
        ? (_slotOf(from, ws), _slotOf(from, we))
        : null;
    // Round 8: the best hours spoken too; the band was only to be seen.
    final summary = [
      powerSummary(bins, day),
      if (ws != null && we != null)
        '${S.veld(S.grafiekBesteUren, windowText(ws, we))}${S.zinPunt}',
    ].where((t) => t.isNotEmpty).join(S.zinTussen);
    final peak = _sunPeak(bins);
    final d = day;
    final hero = hasPv && d != null && d.hasSun
        ? (S.grafiekZon, chartKwh(d.sun))
        : hasGrid && d != null && d.hasGrid
            ? (S.grafiekVanNet, chartKwh(d.gridIn))
            : null;
    // Round 3: beside the sun's kWh the share used at home, not fed in
    // (HomeWizard's self-sufficiency graph, SolarEdge's energy balance);
    // only over the hours in which the sun and the grid were both
    // measured (Group V, [selfUsedShare]).
    final share = selfUsedShare(bins);
    final selfUse = share == null
        ? null
        : S.grafiekZelfGebruikt(S.percent((share * 100).round()));
    _Tip? tip(int i) {
      final h = hours[i];
      final start = from.add(Duration(hours: i));
      String? fc;
      final inHour = [
        for (final f in forecast)
          if (!f.$1.isBefore(start) &&
              f.$1.isBefore(start.add(const Duration(hours: 1))))
            f.$2
      ];
      if (inHour.isNotEmpty) {
        fc = chartKw(inHour.reduce((a, b) => a + b) / inHour.length);
      }
      // Round 8: an hour in the best hours says so (the band was named
      // only in the key).
      final best = band != null && i + 0.5 > band.$1 && i + 0.5 < band.$2;
      final title = _hourTitle(start, nowUtc);
      if (h.binsOf(_powerSeries) == 0) {
        // Round 8: an hour still to come (or not measured) with a
        // forecast shows it: the dotted line ran on after now, but a tap
        // there showed nothing.
        if (fc == null) return _gap(start, nowUtc);
        final past = nowUtc == null || nowUtc!.isAfter(start);
        return _Tip(title, [
          _TipRow(_KeyMark.dotted, colors.forecast, S.grafiekZonVerwacht, fc),
        ], note: _notes([
          if (past) S.grafiekNietGemeten,
          if (best) S.grafiekBesteUren,
        ]));
      }
      // Round 8: of the grid only the way it went, unless both ways
      // carried power this hour ("0 kW Van het net" beside 1,2 kW fed in
      // was noise).
      final gIn = h.pos(MeasureSeries.grid), gOut = h.neg(MeasureSeries.grid);
      final showIn = gIn != null && (gIn >= 50 || gOut == null || gOut > -50);
      final showOut = gOut != null && (gOut <= -50 || gIn == null);
      return _Tip(
        title,
        [
          if (h.mean(MeasureSeries.pv) != null)
            _TipRow(_KeyMark.bar, colors.sun, S.grafiekZon,
                chartKw(h.mean(MeasureSeries.pv)!)),
          if (fc != null)
            _TipRow(_KeyMark.dotted, colors.forecast, S.grafiekZonVerwacht,
                fc),
          if (showIn)
            _TipRow(_KeyMark.bar, colors.gridIn, S.grafiekVanNet,
                chartKw(gIn)),
          if (showOut)
            _TipRow(_KeyMark.bar, colors.gridOut, S.grafiekNaarNet,
                chartKw(-gOut)),
          if (h.mean(MeasureSeries.house) != null)
            _TipRow(_KeyMark.line, colors.house, S.grafiekHuis,
                chartKw(h.mean(MeasureSeries.house)!)),
        ],
        note: _notes([
          if (_partial(h, i, from, nowUtc, _powerSeries))
            S.grafiekDeelsGemeten,
          if (best) S.grafiekBesteUren,
        ]),
      );
    }

    final tips = [for (var i = 0; i < slots; i++) ?tip(i)];
    return _PickHost(builder: (context, pick) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Headed(
          pick: pick,
          templates: _templates(tips),
          headline: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hero != null)
                _Stat(hero.$1, hero.$2,
                    extra: hero.$1 == S.grafiekZon ? selfUse : null),
              if (peak != null)
                ExcludeSemantics(
                    child: Text(peak,
                        key: const ValueKey('grafiek_stroom_samenvatting'),
                        style: muted)),
            ],
          ),
        ),
        if (hero?.$1 == S.grafiekZon && expectedMeasured >= 0.05) ...[
          const SizedBox(height: SunSpace.xs),
          Text(S.grafiekVerwachtGemeten(chartKwh(expectedMeasured)),
              key: const ValueKey('grafiek_verwacht_gemeten'), style: muted),
        ],
        const SizedBox(height: SunSpace.s),
        Semantics(
          container: true,
          label: summary,
          child: _Chart(
            key: const ValueKey('grafiek_stroom_kaart'),
            slots: slots,
            bars: slotsOut,
            lines: [
              if (hasHouse)
                _Line([for (final s in houseLine) if (s.isNotEmpty) s],
                    colors.house),
              if (forecast.isNotEmpty)
                _Line([
                  [for (final f in lit) Offset(_slotOf(from, f.$1), f.$2)]
                ], colors.forecast, stroke: _Stroke.dotted),
            ],
            y: _YAxis(bottom, math.max(top, 500), label: _kwTick),
            x: _hourAxis(from, slots, centred: true),
            band: band,
            bandColor: colors.band,
            gaps: gaps,
            now: nowUtc == null ? null : _slotOf(from, nowUtc!),
            plotHeight: 160,
            tip: tip,
            pick: pick,
          ),
        ),
        const SizedBox(height: SunSpace.s),
        _Keys([
          if (hasPv && !(hero?.$1 == S.grafiekZon))
            _KeyItem(_KeyMark.bar, colors.sun, S.grafiekZon,
                value: d != null && d.hasSun ? chartKwh(d.sun) : null),
          if (hasPv && hero?.$1 == S.grafiekZon)
            _KeyItem(_KeyMark.bar, colors.sun, S.grafiekZon),
          if (forecast.isNotEmpty)
            _KeyItem(_KeyMark.dotted, colors.forecast, S.grafiekZonVerwacht,
                value: chartKwh(forecastKwh)),
          if (hasGrid)
            _KeyItem(_KeyMark.bar, colors.gridIn, S.grafiekVanNet,
                value: d != null && d.hasGrid ? chartKwh(d.gridIn) : null),
          if (hasGrid)
            _KeyItem(_KeyMark.bar, colors.gridOut, S.grafiekNaarNet,
                value: d != null && d.hasGrid ? chartKwh(d.gridOut) : null),
          if (hasHouse) _KeyItem(_KeyMark.line, colors.house, S.grafiekHuis),
        ]),
        // Final polish: what the shading means on a quieter second row,
        // apart from the series (the key had 6 entries in 4 rows).
        if (band != null ||
            gaps.isNotEmpty ||
            slotsOut.any((s) => s?.faint ?? false)) ...[
          const SizedBox(height: SunSpace.xs + 2),
          _Keys(small: true, [
            if (band != null)
              _KeyItem(_KeyMark.band, colors.bandEdge, S.grafiekBesteUren),
            if (gaps.isNotEmpty)
              _KeyItem(_KeyMark.wash, colors.gap, S.grafiekNietGemeten,
                  edge: colors.axis),
            // Round 4: the faint columns explained in the key, not only
            // in the tooltip.
            // Round 8: the swatch in the colour drawn faint (without a
            // sun that is the grid, not a faint sun).
            if (slotsOut.any((s) => s?.faint ?? false))
              _KeyItem(_KeyMark.bar,
                  (hasPv ? colors.sun : colors.gridIn)
                      .withValues(alpha: colors.fade),
                  S.grafiekDeelsGemeten),
          ]),
        ],
        if (hasHouse) ...[
          const SizedBox(height: SunSpace.xs),
          Text(S.grafiekHuisUitleg,
              style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400)),
        ],
        _Table(tips,
            head: S.grafiekKTijd,
            name: S.grafiekStroom,
            key: const ValueKey('grafiek_stroom_tabel')),
      ],
    ));
  }
}

// ---------------------------------------------------------------------
// Battery.

class _BatteryChart extends StatelessWidget {
  /// From yesterday's midnight (or today's: no charge yesterday) to
  /// tomorrow's; [today] is today's midnight.
  final DateTime from, to, today;
  final List<MeasureBin> bins;
  final DateTime nowUtc;
  const _BatteryChart(
      {required this.from,
      required this.to,
      required this.today,
      required this.bins,
      required this.nowUtc});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ChartColors.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final half = kMeasureBin ~/ 2;
    final slots = _hoursBetween(from, to);
    final segs = [
      for (final seg in measureSegments(bins, soc: true))
        [
          for (final b in seg)
            Offset(_slotOf(from, b.startUtc.add(half)), b.soc!)
        ]
    ];
    final lastBin = bins.where((b) => b.soc != null).lastOrNull;
    final socNow = lastBin?.soc;
    // Round 8: "Nu" only for a fresh reading; one from hours ago (the app
    // closed since) says its time instead of claiming now.
    final fresh = lastBin != null &&
        nowUtc.difference(lastBin.startUtc) <= const Duration(minutes: 15);
    final todayStart = today;
    // Round 7 (group AJ): the time of an old reading with its day when
    // that was yesterday ("23:55" alone read as tonight).
    final lastAt = lastBin == null || fresh
        ? null
        : lastBin.startUtc.isBefore(todayStart)
            ? '${S.grafiekGisteren} ${clockAt(lastBin.startUtc)}'
            : clockAt(lastBin.startUtc);
    // Round 7 (group AJ): not measured also before the first reading and
    // after an old last one up to now, not only between readings (the
    // morning before the app was opened read as a line that began there).
    final edge = kMeasureMaxGap.inMinutes / 60;
    final nowSlot = _slotOf(from, nowUtc);
    final gaps = [
      if (segs.isNotEmpty && segs.first.first.dx > edge)
        (0.0, segs.first.first.dx),
      for (var k = 1; k < segs.length; k++)
        if (segs[k - 1].isNotEmpty && segs[k].isNotEmpty)
          (segs[k - 1].last.dx, segs[k].first.dx),
      if (segs.isNotEmpty &&
          !fresh &&
          math.min(nowSlot, slots.toDouble()) - segs.last.last.dx > edge)
        (segs.last.last.dx, math.min(nowSlot, slots.toDouble())),
    ];
    final summary = batterySummary(bins, at: lastAt) ?? '';
    final bySlot = {for (final b in bins) if (b.soc != null) b.startUtc: b};
    final perSlot = 60 ~/ kMeasureBin.inMinutes;
    final twoDays = from.isBefore(todayStart);
    _Tip? tip(int i) {
      final at = from.add(kMeasureBin * i);
      final b = bySlot[at];
      final dayName = at.isBefore(todayStart) ? S.grafiekGisteren : S.vandaag;
      if (b == null) {
        // Round 8: a moment already past without a reading says so, as
        // an hour of the power chart does (a tap there showed nothing).
        return at.isBefore(nowUtc)
            ? _Tip('$dayName ${clockAt(at)}', const [],
                note: S.grafiekNietGemeten)
            : null;
      }
      return _Tip('$dayName ${clockAt(at)}', [
        _TipRow(_KeyMark.line, colors.battery, S.grafiekBatterij,
            S.percent(b.soc!.round())),
      ]);
    }

    // The table per hour (the charge at the end of each hour), not per
    // 5 minutes.
    final rows = [
      for (var i = 0; i < slots; i++)
        if (_lastSoc(bins, from.add(Duration(hours: i))) case final b?)
          _Tip(
              '${b.startUtc.isBefore(todayStart) ? S.grafiekGisteren : S.vandaag} ${clockAt(b.startUtc)}',
              [
                _TipRow(_KeyMark.line, colors.battery, S.grafiekBatterij,
                    S.percent(b.soc!.round())),
              ]),
    ];
    return _PickHost(builder: (context, pick) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Headed(
          pick: pick,
          templates: _templates([
            ...rows,
            _Tip('${S.grafiekGisteren} 00:00', [
              _TipRow(_KeyMark.line, colors.battery, S.grafiekBatterij,
                  S.percent(100)),
            ], note: S.grafiekNietGemeten),
          ]),
          headline: socNow == null
              ? const SizedBox.shrink()
              : _Stat(lastAt ?? S.grafiekNu, S.percent(socNow.round())),
        ),
        const SizedBox(height: SunSpace.s),
        Semantics(
          container: true,
          label: summary,
          child: _Chart(
            key: const ValueKey('grafiek_batterij_kaart'),
            slots: slots,
            lines: [_Line(segs, colors.battery, wash: true, endDot: true)],
            // Final polish: a break in the line is named, not a glitch.
            gaps: gaps,
            y: _YAxis(0, 100,
                fixed: const [0, 50, 100],
                label: (v, _, _) => S.percent(v.round())),
            x: _hourAxis(from, slots,
                centred: false, finest: twoDays ? 2 : 3),
            days: [
              if (twoDays)
                (pos: 0, text: S.grafiekGisteren, level: 0, align: -1),
              (
                pos: _slotOf(from, todayStart),
                text: S.vandaag,
                level: 0,
                align: -1
              ),
            ],
            dividers: [if (twoDays) _slotOf(from, todayStart)],
            now: _slotOf(from, nowUtc),
            plotHeight: 120,
            tipSlots: slots * perSlot,
            tip: tip,
            pick: pick,
          ),
        ),
        // Round 8: the same air under the plot as every other card.
        const SizedBox(height: SunSpace.s),
        if (gaps.isNotEmpty) ...[
          _Keys(small: true, [
            _KeyItem(_KeyMark.wash, colors.gap, S.grafiekNietGemeten,
                edge: colors.axis),
          ]),
          const SizedBox(height: SunSpace.xs),
        ],
        ExcludeSemantics(
          child: Text(summary,
              key: const ValueKey('grafiek_batterij_samenvatting'),
              style: muted),
        ),
        _Table(rows,
            head: S.grafiekKTijd,
            name: S.grafiekBatterij,
            key: const ValueKey('grafiek_batterij_tabel')),
      ],
    ));
  }
}

/// The last bin with a charge in the hour from [start], or null.
MeasureBin? _lastSoc(List<MeasureBin> bins, DateTime start) {
  final end = start.add(const Duration(hours: 1));
  MeasureBin? last;
  for (final b in bins) {
    if (b.soc != null && !b.startUtc.isBefore(start) && b.startUtc.isBefore(end)) {
      last = b;
    }
  }
  return last;
}

// ---------------------------------------------------------------------
// Appliances: one chart, a column per appliance per hour.

class _DeviceChart extends StatelessWidget {
  final List<(MeasureSeries, String, double)> devices;
  final DateTime from, to;
  final List<MeasureBin> bins;
  final DateTime nowUtc;
  const _DeviceChart(
      {required this.devices,
      required this.from,
      required this.to,
      required this.bins,
      required this.nowUtc});

  @override
  Widget build(BuildContext context) {
    final colors = ChartColors.of(context);
    Color colorOf(MeasureSeries s) =>
        s == MeasureSeries.ev ? colors.ev : colors.heatPump;
    final slots = _hoursBetween(from, to);
    final hours = _hours(bins, from, slots);
    final series = [for (final d in devices) d.$1];
    var top = 0.0;
    final out = <_Slot?>[];
    for (final (i, h) in hours.indexed) {
      if (devices.every((d) => h.mean(d.$1) == null)) {
        out.add(null);
        continue;
      }
      // One column: the appliances stacked, so its top is what they
      // used together.
      var at = 0.0;
      final col = <_Seg>[];
      for (final (s, _, _) in devices) {
        final v = h.mean(s);
        if (v == null || v <= 0) continue;
        col.add((from: at, to: at + v, color: colorOf(s)));
        at += v;
      }
      top = math.max(top, at);
      out.add(_Slot([col], faint: _partial(h, i, from, nowUtc, series)));
    }
    final gaps = _unmeasured(hours, from, nowUtc, series);
    _Tip? tip(int i) {
      final h = hours[i];
      final start = from.add(Duration(hours: i));
      if (h.binsOf(series) == 0) return _gap(start, nowUtc);
      return _Tip(
        _hourTitle(start, nowUtc),
        [
          for (final (s, name, _) in devices)
            if (h.mean(s) != null)
              _TipRow(_KeyMark.bar, colorOf(s), name, chartKw(h.mean(s)!)),
        ],
        note: _partial(h, i, from, nowUtc, series)
            ? S.grafiekDeelsGemeten
            : null,
      );
    }

    final total = devices.fold(0.0, (a, d) => a + d.$3);
    final tips = [for (var i = 0; i < slots; i++) ?tip(i)];
    return _PickHost(builder: (context, pick) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Round 3: one number on top, as every other card. Round 8: also
        // with one appliance (that card had none).
        _Headed(
          pick: pick,
          templates: _templates(tips),
          headline: _Stat(
              devices.length > 1
                  ? S.grafiekSamenVandaag
                  : '${devices.single.$2} · ${S.vandaag}',
              chartKwh(total)),
        ),
        const SizedBox(height: SunSpace.s),
        _Chart(
          key: const ValueKey('grafiek_apparaten_kaart'),
          slots: slots,
          bars: out,
          y: _YAxis(0, math.max(top, 500), label: _kwTick),
          x: _hourAxis(from, slots, centred: true),
          gaps: gaps,
          now: _slotOf(from, nowUtc),
          plotHeight: 120,
          tip: tip,
          pick: pick,
        ),
        const SizedBox(height: SunSpace.s),
        Wrap(
          spacing: SunSpace.l,
          runSpacing: SunSpace.xs,
          children: [
            for (final (s, name, kwh) in devices)
              Semantics(
                key: ValueKey('grafiek_apparaat_${s.name}'),
                container: true,
                label: S.grafiekSemApparaat(name,
                    chartKw(peakBin(bins, s)?.mean(s) ?? 0), chartKwh(kwh)),
                child: ExcludeSemantics(
                  child: _Keys([
                    // With one appliance its kWh is the number on top.
                    _KeyItem(_KeyMark.bar, colorOf(s), name,
                        value: devices.length > 1 ? chartKwh(kwh) : null),
                  ]),
                ),
              ),
          ],
        ),
        // Round 8: what the shading means on its own quieter row, as on
        // the power card (it sat in the row of the series where it fit).
        if (gaps.isNotEmpty || out.any((s) => s?.faint ?? false)) ...[
          const SizedBox(height: SunSpace.xs + 2),
          _Keys(small: true, [
            if (gaps.isNotEmpty)
              _KeyItem(_KeyMark.wash, colors.gap, S.grafiekNietGemeten,
                  edge: colors.axis),
            if (out.any((s) => s?.faint ?? false))
              _KeyItem(
                  _KeyMark.bar,
                  colorOf(devices.last.$1).withValues(alpha: colors.fade),
                  S.grafiekDeelsGemeten),
          ]),
        ],
        _Table(tips,
            head: S.grafiekKTijd,
            name: S.grafiekApparaten,
            key: const ValueKey('grafiek_apparaten_tabel')),
      ],
    ));
  }
}

// ---------------------------------------------------------------------
// Prices: per hour, today and tomorrow on one scale.

class _PriceCharts extends StatelessWidget {
  final Settings settings;
  final List<PriceHour> today, tomorrow;
  final DateTime nowUtc;
  const _PriceCharts(
      {required this.settings,
      required this.today,
      required this.tomorrow,
      required this.nowUtc});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = ChartColors.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final f = settings.allInHere;
    final cur = settings.currency;
    final amounts = f != null && cur != null;
    // One hour per column on both days (quarter-hour prices as their
    // hour's mean, as the price apps' overview), on one scale.
    double? valueOf(PriceHour h) =>
        f == null ? h.mean : f.perKwhAt(h.mean, h.startUtc);
    final all = [...today, ...tomorrow];
    final values = [for (final h in all) ?valueOf(h)];
    if (values.isEmpty) return const SizedBox.shrink();
    final hi = values.reduce(math.max), lo = values.reduce(math.min);
    final negative = lo < 0;
    String money(double v) => perKwhMoney(cur!, v);

    // The hour now, and the cheapest still to come.
    final nowHour = today
        .where((h) => !nowUtc.isBefore(h.startUtc) && nowUtc.isBefore(h.endUtc))
        .firstOrNull;
    PriceHour? cheapest;
    double? cheapestV;
    for (final h in all) {
      if (!h.endUtc.isAfter(nowUtc)) continue;
      final v = amounts ? valueOf(h) : h.cost;
      if (v == null) continue;
      if (cheapestV == null || v < cheapestV) {
        cheapest = h;
        cheapestV = v;
      }
    }
    final nowV = nowHour == null ? null : valueOf(nowHour);
    // The y ticks: the amount with its currency at the top, the bare
    // number below (as "kW" only at the top of the power axis).
    String tick(double v, double step, bool top) => top || v == 0
        ? money(v)
        : S.decimal(v, digits: step >= 1 ? 0 : 2);

    // The day's mean (of its hours, as the price apps' "gemiddeld"),
    // only with amounts: without the own formula there is no amount.
    double? meanOf(List<PriceHour> hours) {
      final vs = [for (final h in hours) ?valueOf(h)];
      return amounts && vs.isNotEmpty
          ? vs.reduce((a, b) => a + b) / vs.length
          : null;
    }

    String dayLabel(String label, List<PriceHour> hours) =>
        '$label · ${S.datumKort(placeTime(priceDaySpan(hours).from.add(const Duration(hours: 12))))}';

    // Round 8: both days put their mean beside the date, or both under
    // it: at 320 dp "Vandaag" went to two lines and "Morgen" did not, so
    // the two charts no longer stood level.
    bool headingFits(double width) {
      final scaler = MediaQuery.textScalerOf(context);
      final keyStyle = theme.textTheme.bodySmall ?? const TextStyle();
      final markW = scaler.scale(10).clamp(8.0, 16.0) * 1.4 + SunSpace.xs + 2;
      for (final (label, hours) in [
        (S.vandaag, today),
        if (tomorrow.isNotEmpty) (S.morgen, tomorrow),
      ]) {
        final m = meanOf(hours);
        if (m == null) continue;
        final a = _text(dayLabel(label, hours),
            theme.textTheme.labelLarge ?? const TextStyle(), scaler);
        final b = _text('${S.grafiekGemiddeld} ${money(m)}',
            keyStyle.copyWith(fontWeight: FontWeight.w600), scaler);
        final need = a.width + SunSpace.m + markW + b.width;
        a.dispose();
        b.dispose();
        if (need > width) return false;
      }
      return true;
    }

    String rankName(PriceRank r) => switch (r) {
          PriceRank.cheap => S.bandDal,
          PriceRank.normal => S.bandMidden,
          PriceRank.expensive => S.bandPiek,
        };
    Widget day(String label, List<PriceHour> hours, bool isToday,
        {required bool stacked,
        required ValueNotifier<_Picked?> pick,
        required List<_Tip> collect}) {
      final ahead = isToday
          ? [for (final h in hours) if (h.endUtc.isAfter(nowUtc)) h]
          : hours;
      final cheap = rankSpans(ahead, PriceRank.cheap, spoken: true);
      final dear = rankSpans(ahead, PriceRank.expensive, spoken: true);
      final spoken = '$label${S.zinPunt}${S.zinTussen}${S.stroomkaartSem(
          cheap.isEmpty ? S.stroomkaartGeen : S.joinNames(cheap),
          dear.isEmpty ? S.stroomkaartGeen : S.joinNames(dear))}';
      // Round 8: the whole day from midnight, also when only part of
      // its prices is known: a day of 12 prices got columns twice as wide
      // as the day above it, its hours no longer under today's.
      final span = priceDaySpan(hours);
      final from = span.from, end = span.to;
      final slots = _hoursBetween(from, end);
      final bars = List<_Slot?>.filled(slots, null);
      final mean = meanOf(hours);
      final ch = cheapest;
      final mark = amounts &&
              ch != null &&
              !ch.startUtc.isBefore(from) &&
              ch.startUtc.isBefore(end)
          ? (
              slot: _slotOf(from, ch.startUtc).floor(),
              value: cheapestV!,
              text: money(cheapestV)
            )
          : null;
      for (final h in hours) {
        final i = _slotOf(from, h.startUtc).floor();
        if (i < 0 || i >= slots) continue;
        final v = valueOf(h);
        if (v == null) continue;
        final past = isToday && !h.endUtc.isAfter(nowUtc);
        // Past hours a step back, still readable (round 6: at 0.4 the
        // light grey ordinary hours all but vanished on white).
        bars[i] = _Slot([
          [(from: 0.0, to: v, color: colors.rank(h.rank))]
        ], faint: past, fade: colors.fade + 0.05);
      }
      _Tip? tip(int i) {
        final h = hours
            .where((h) => _slotOf(from, h.startUtc).floor() == i)
            .firstOrNull;
        if (h == null || valueOf(h) == null) return null;
        final name = rankName(h.rank);
        // The day too: the header serves today and tomorrow.
        return _Tip(
            '$label ${_hourTitle(h.startUtc, isToday ? nowUtc : null, h.endUtc.difference(h.startUtc))}',
            [
          // Final review: one place in the header's template for the
          // three classes (it kept a row for each, so the price header
          // stood two lines taller than any hour's values).
          _TipRow(_KeyMark.bar, colors.rank(h.rank),
              amounts ? name : '', amounts ? money(valueOf(h)!) : name,
              group: 'price'),
          if (mean != null)
            _TipRow(_KeyMark.dashed, colors.reference, S.grafiekGemiddeld,
                money(mean)),
        ]);
      }

      for (var i = 0; i < slots; i++) {
        if (tip(i) case final t?) collect.add(t);
      }
      final heading = theme.textTheme.labelLarge
          ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Round 3: the day with its date, and its mean beside it.
          Flex(
            direction: stacked ? Axis.vertical : Axis.horizontal,
            mainAxisSize: stacked ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: stacked
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (stacked)
                Text(dayLabel(label, hours), style: heading)
              else
                Flexible(child: Text(dayLabel(label, hours), style: heading)),
              if (mean != null && stacked)
                const SizedBox(height: SunSpace.xs),
              if (mean != null)
                _Keys([
                  _KeyItem(_KeyMark.dashed, colors.reference,
                      S.grafiekGemiddeld,
                      value: money(mean),
                      valueKey: ValueKey(isToday
                          ? 'grafiek_prijs_gemiddeld_vandaag'
                          : 'grafiek_prijs_gemiddeld_morgen')),
                ]),
            ],
          ),
          const SizedBox(height: SunSpace.xs),
          Semantics(
            container: true,
            label: mean == null
                ? spoken
                : '$spoken${S.zinTussen}${S.veld(S.grafiekGemiddeld, money(mean))}${S.zinPunt}',
            child: _Chart(
              key: ValueKey(
                  isToday ? 'grafiek_prijs_vandaag' : 'grafiek_prijs_morgen'),
              slots: slots,
              bars: bars,
              y: _YAxis(lo, hi, label: amounts ? tick : null),
              x: _hourAxis(from, slots, centred: true),
              refs: [
                if (mean != null) (value: mean, color: colors.reference),
              ],
              marks: [?mark],
              now: isToday &&
                      !nowUtc.isBefore(from) &&
                      nowUtc.isBefore(end)
                  ? _slotOf(from, nowUtc)
                  : null,
              plotHeight: 110,
              tip: tip,
              pick: pick,
            ),
          ),
        ],
      );
    }

    // One table for the card, today's hours then tomorrow's.
    final table = _Table([
      for (final (label, hours) in [
        (S.vandaag, today),
        if (tomorrow.isNotEmpty) (S.morgen, tomorrow),
      ])
        for (final h in hours)
          if (valueOf(h) case final v?)
            _Tip(
                '$label ${_hourTitle(h.startUtc, label == S.vandaag ? nowUtc : null, h.endUtc.difference(h.startUtc))}',
                [
              _TipRow(_KeyMark.bar, colors.rank(h.rank), S.grafiekPrijzen,
                  amounts ? money(v) : rankName(h.rank)),
            ],
                // Round 7 (group AJ): with amounts the hour's class was in
                // the colour of the bar only, not in its table.
                note: amounts ? rankName(h.rank) : null),
    ],
        head: S.grafiekKTijd,
        name: S.grafiekPrijzen,
        key: const ValueKey('grafiek_prijs_tabel'));

    // Round 8: "Nu" when the cheapest hour is the one running (it said
    // 13:00 at 13:40).
    final cheapTime = cheapest == null
        ? null
        : identical(cheapest, nowHour)
            ? S.grafiekNu
            : (cheapest.startUtc.isBefore(
                        tomorrow.firstOrNull?.startUtc ?? DateTime.utc(9999))
                    ? ''
                    : '${S.morgen} ') +
                clockAt(cheapest.startUtc);
    return _PickHost(builder: (context, pick) => LayoutBuilder(builder: (context, c) {
      final stacked = !headingFits(c.maxWidth);
      final collect = <_Tip>[];
      final todayChart = day(S.vandaag, today, true,
          stacked: stacked, pick: pick, collect: collect);
      final tomorrowChart = tomorrow.isEmpty
          ? null
          : day(S.morgen, tomorrow, false,
              stacked: stacked, pick: pick, collect: collect);
      return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Our own estimate ([PriceHour.est], [kPriceEstimate]): the badge
        // "Schatting", as on Today's price card and price strip.
        if (today.first.est != null)
          Padding(
            padding: const EdgeInsets.only(bottom: SunSpace.s),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: EstimateBadge(zoneCode: priceZoneFor(settings)?.code),
            ),
          ),
        _Headed(
          pick: pick,
          templates: _templates(collect),
          headline: Wrap(
            spacing: SunSpace.xl,
            runSpacing: SunSpace.s,
            children: [
              if (amounts && nowV != null)
                _Stat(S.grafiekNu, money(nowV),
                    key: const ValueKey('grafiek_prijs_nu'))
              // Round 7 (group AJ): without the own formula the class of
              // the hour now (the card said nothing about now; the price
              // strip on Today does say it).
              else if (!amounts && nowHour != null)
                _Stat(S.grafiekNu, rankName(nowHour.rank),
                    key: const ValueKey('grafiek_prijs_nu_klasse')),
              if (cheapTime != null)
                _Stat(S.grafiekGoedkoopsteUur, cheapTime,
                    extra: amounts ? money(cheapestV!) : null),
            ],
          ),
        ),
        const SizedBox(height: SunSpace.m),
        todayChart,
        if (tomorrowChart != null) ...[
          const SizedBox(height: SunSpace.m),
          tomorrowChart,
        ],
        const SizedBox(height: SunSpace.s),
        _Keys([
          _KeyItem(_KeyMark.bar, colors.cheap, S.bandDal),
          _KeyItem(_KeyMark.bar, colors.normal, S.bandMidden),
          _KeyItem(_KeyMark.bar, colors.expensive, S.bandPiek),
        ]),
        if (!amounts) ...[
          const SizedBox(height: SunSpace.xs),
          Text(S.grafiekPrijsZonderBedrag,
              key: const ValueKey('grafiek_prijs_zonder_bedrag'),
              style: muted),
        ],
        if (negative) ...[
          const SizedBox(height: SunSpace.xs),
          Text(S.grafiekPrijsOnderNul,
              key: const ValueKey('grafiek_prijs_onder_nul'), style: muted),
        ],
        table,
      ],
      );
    }));
  }
}

/// The span of a day of prices: its town's midnight to the next (23 or
/// 25 hours on a clock change), also when only part of its prices is
/// known; the prices' own first and last hour when they do not lie within
/// one day.
({DateTime from, DateTime to}) priceDaySpan(List<PriceHour> hours) {
  final first = hours.first.startUtc, last = hours.last.endUtc;
  final d = placeTime(first);
  final from = placeDateUtc(d.year, d.month, d.day);
  final to = placeDateUtc(d.year, d.month, d.day + 1);
  if (first.isBefore(from) || last.isAfter(to)) return (from: first, to: last);
  return (from: from, to: to);
}

// ---------------------------------------------------------------------
// Days.

/// The dates of the last [span] days up to [today] (the town's date).
List<DateTime> _spanDates(DateTime today, int span) => [
      for (var i = span - 1; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i)
    ];

/// The totals kept of the last [span] days.
Iterable<MeasureDay> _daysShown(
        Map<String, MeasureDay> days, DateTime today, int span) =>
    [for (final d in _spanDates(today, span)) ?days[isoDay(d)]];

class _DaysChart extends StatelessWidget {
  final Map<String, MeasureDay> days;
  final DateTime today;
  final int span;
  const _DaysChart(
      {super.key,
      required this.days,
      required this.today,
      required this.span});

  @override
  Widget build(BuildContext context) {
    final colors = ChartColors.of(context);
    final dates = _spanDates(today, span);
    // Round 7 (group AJ): a day with only the appliances' totals has no
    // column here: as a day without totals.
    final shown = [
      for (final d in dates)
        if (days[isoDay(d)] case final x? when x.hasSun || x.hasGrid)
          x
        else
          null
    ];
    var sunSum = 0.0, inSum = 0.0, outSum = 0.0, top = 0.0, bottom = 0.0;
    var anySun = false, anyGrid = false;
    for (final d in shown) {
      if (d == null) continue;
      if (d.hasSun) anySun = true;
      if (d.hasGrid) anyGrid = true;
      sunSum += d.sun;
      inSum += d.gridIn;
      outSum += d.gridOut;
      top = math.max(top, d.sun + d.gridIn);
      bottom = math.min(bottom, -d.gridOut);
    }
    // Round 7 (group AJ): 7 days without a measured one (the totals lie
    // further back) said "van het net 0,0 kWh": now "Niet gemeten".
    final summary = anySun && anyGrid
        ? S.grafiekSemDagen(
            chartKwh(sunSum), chartKwh(inSum), chartKwh(outSum))
        : anySun
            ? '${S.veld(S.grafiekZon, chartKwh(sunSum))}${S.zinPunt}'
            : anyGrid
                ? S.grafiekSemNet(chartKwh(inSum), chartKwh(outSum))
                : '${S.grafiekNietGemeten}${S.zinPunt}';
    final spanLabel = span == 7 ? S.grafiek7Dagen : S.grafiek30Dagen;
    String kwhTick(double v, double step, bool top) {
      final n = S.decimal(v, digits: step >= 1 || step == 0 ? 0 : 1);
      return top ? unitText(S.withKwh(n)) : n;
    }

    // Round 3: one number on top, the mean of the whole days shown (today
    // is not over yet), as Health's "gemiddeld" above its week.
    final wholeAt = [
      for (final (i, d) in shown.indexed)
        if (d != null && i < span - 1 && (anySun ? d.hasSun : d.hasGrid)) i
    ];
    final whole = [for (final i in wholeAt) shown[i]!];
    final avg = whole.isEmpty
        ? null
        : whole.fold(0.0, (a, d) => a + (anySun ? d.sun : d.gridIn)) /
            whole.length;
    _Tip? tip(int i) {
      final d = shown[i];
      // Round 8: a day without totals says so, as an hour does.
      if (d == null) {
        return _Tip(S.datumMetDag(dates[i]), const [],
            note: S.grafiekNietGemeten);
      }
      return _Tip(S.datumMetDag(dates[i]), note: i == span - 1 ? S.grafiekTotNu : null, [
        if (d.hasSun)
          _TipRow(_KeyMark.bar, colors.sun, S.grafiekZon, chartKwh(d.sun)),
        if (d.hasGrid) ...[
          _TipRow(
              _KeyMark.bar, colors.gridIn, S.grafiekVanNet, chartKwh(d.gridIn)),
          _TipRow(_KeyMark.bar, colors.gridOut, S.grafiekNaarNet,
              chartKwh(d.gridOut)),
        ],
      ]);
    }

    // Under the columns: the weekday of each of 7 days (Health), or a
    // date each week back from today for 30.
    final xLabels = span <= 7
        ? [
            for (final (i, d) in dates.indexed)
              (
                pos: i + 0.5,
                text: S.weekdagKort(d.weekday),
                level: 0,
                align: 0
              )
          ]
        // Round 8: the month only on the first label and where it
        // changes, the other weeks their day ("23 nov. 30 7 dec. 14
        // 21"): with a month on each, two of the five did not fit at
        // 392 dp. The range stands above the chart.
        : [
            for (final (i, d) in dates.indexed)
              if ((span - 1 - i) % 7 == 0)
                (
                  pos: i + 0.5,
                  text: i < 7 || dates[i - 7].month != d.month
                      ? S.datumKort(d)
                      : '${d.day}',
                  level: 0,
                  align: 0
                )
          ];
    final tips = [for (var i = 0; i < span; i++) ?tip(i)];
    return _PickHost(builder: (context, pick) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Headed(
          pick: pick,
          templates: _templates(tips),
          // The days shown in the label (Health: the range above the
          // chart), so the axis needs only the weekdays.
          // Final review: with no whole day yet (the first day of
          // measuring), today so far, not an empty head above the chart.
          headline: avg == null
              ? switch (shown.last) {
                  final t? when anySun ? t.hasSun : t.hasGrid => _Stat(
                      '${S.vandaag} · ${S.grafiekTotNu}',
                      chartKwh(anySun ? t.sun : t.gridIn),
                      extra: anySun ? S.grafiekZon : S.grafiekVanNet),
                  _ => const SizedBox.shrink(),
                }
              : _Stat(
                  // Final review: the days the mean is of (today, not
                  // over, is not in it; nor the days before the first
                  // measured), not the days of the chart: "15 – 21
                  // dec." stood above the mean of 15 – 20 dec., and "22
                  // nov. – 21 dec." above that of the 12 days measured.
                  '${S.grafiekGemiddeldPerDag} · ${[
                    for (final i in {wholeAt.first, wholeAt.last})
                      S.datumKort(dates[i]).replaceAll(' ', '\u00A0')
                  ].join(' – ')}',
                  chartKwh(avg),
                  extra: anySun ? S.grafiekZon : S.grafiekVanNet),
        ),
        const SizedBox(height: SunSpace.s),
        Semantics(
          container: true,
          label: '$spanLabel${S.zinPunt}${S.zinTussen}$summary'
              '${avg == null ? '' : '${S.zinTussen}${S.veld(S.grafiekGemiddeldPerDag, chartKwh(avg))}${S.zinPunt}'}',
          child: _Chart(
            key: const ValueKey('grafiek_dagen_kaart'),
            slots: span,
            bars: [
              for (final (i, d) in shown.indexed)
                d == null
                    ? null
                    // As the power chart: the sun, the grid on top of
                    // it, what went out below zero. Today, not over yet,
                    // faint.
                    : _Slot(faint: i == span - 1, [
                        [
                          if (d.hasSun)
                            (from: 0.0, to: d.sun, color: colors.sun),
                          if (d.hasGrid) ...[
                            (
                              from: d.hasSun ? d.sun : 0.0,
                              to: (d.hasSun ? d.sun : 0.0) + d.gridIn,
                              color: colors.gridIn
                            ),
                            (from: 0.0, to: -d.gridOut, color: colors.gridOut),
                          ],
                        ],
                      ]),
            ],
            y: _YAxis(bottom, math.max(top, 1), label: kwhTick),
            // Final polish: today's faint column says why on the chart.
            marks: [
              if (shown.last case final t?)
                (
                  slot: span - 1,
                  value: (t.hasSun ? t.sun : 0) + (t.hasGrid ? t.gridIn : 0),
                  text: S.grafiekTotNu
                ),
            ],
            x: xLabels,
            plotHeight: 120,
            tip: tip,
            pick: pick,
          ),
        ),
        const SizedBox(height: SunSpace.s),
        if (!anySun && !anyGrid)
          Text(S.grafiekNietGemeten,
              key: const ValueKey('grafiek_dagen_niet_gemeten'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        _Keys([
          if (anySun)
            _KeyItem(_KeyMark.bar, colors.sun, S.grafiekZon,
                value: chartKwh(sunSum),
                valueKey: const ValueKey('grafiek_dagen_samenvatting')),
          if (anyGrid)
            _KeyItem(_KeyMark.bar, colors.gridIn, S.grafiekVanNet,
                value: chartKwh(inSum),
                valueKey: anySun
                    ? null
                    : const ValueKey('grafiek_dagen_samenvatting')),
          if (anyGrid)
            _KeyItem(_KeyMark.bar, colors.gridOut, S.grafiekNaarNet,
                value: chartKwh(outSum)),
        ]),
        _Table(tips,
            head: S.grafiekKDag,
            name: S.grafiekPerDag,
            key: const ValueKey('grafiek_dagen_tabel')),
      ],
    ));
  }
}
