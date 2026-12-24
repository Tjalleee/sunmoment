import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../core/price_advice.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'price_estimate_info.dart' show EstimateBadge;
import 'why_sheet.dart';
import 'why_text.dart' show perKwhText;
import 'app_icon.dart';
import 'icon_scale.dart';

/// The lines the option "Ik heb een dynamisch contract" adds to a day
/// ([priceAdvice]): below zero, the cheapest moment (grey day, or what
/// does not fit in the sun) and the expensive hours. No amounts.
class PriceAdviceCard extends StatelessWidget {
  final PriceAdvice advice;
  final bool isToday;

  /// Now, for "below zero now".
  final DateTime nowUtc;

  /// "Waarom dit moment?" for a cheapest moment (design §0b); none when
  /// null.
  final Why Function(CheapRun run)? whyOf;

  /// R6-C (review 6, §1.12): the user's own price formula
  /// ([Settings.allInHere]) and the day's hours: what a kWh really costs
  /// while the exchange price is below zero. Without them no amount.
  final AllInFormula? allIn;
  final List<PriceHour> hours;

  /// R3-C (review 6, §7.5, E-13): the day's sun window, only for a home
  /// with panels that is paid per hour for what it feeds in
  /// ([Settings.exportHourlyHere]): hours below zero inside it get the
  /// line "terugleveren levert niets op, gebruik zelf". Null: no line.
  final Span? sunWindow;

  /// EIGEN-PRIJS: the hours are the user's own Tibber price (all in), so
  /// "below zero" is the own price, not the exchange price.
  final bool own;

  /// Our own estimate ([PriceAdvice.estimate]): its zone, for the badge
  /// "Schatting" that opens "Zo maken we deze schatting".
  final String? estimateZone;

  /// Legal review 23-12-2026, section 3.5: the hours are a forecast of
  /// the wholesale price ([PriceZone.forecastPrices], New Zealand), so a
  /// price below zero is "verwachte groothandelsprijs onder nul".
  final bool forecast;
  const PriceAdviceCard(
      {super.key,
      this.estimateZone,
      this.forecast = false,
      required this.advice,
      required this.isToday,
      required this.nowUtc,
      this.whyOf,
      this.allIn,
      this.hours = const [],
      this.sunWindow,
      this.own = false});

  /// R3-C (review 6, §7.5): the parts of the hours below zero that lie in
  /// the sun window [sun] and are not over at [nowUtc].
  static List<Span> negativeInSun(
      PriceAdvice advice, Span? sun, DateTime nowUtc) {
    if (sun == null) return const [];
    return [
      for (final n in advice.negative)
        if (n.fromUtc.isBefore(sun.toUtc) && n.toUtc.isAfter(sun.fromUtc))
          (
            fromUtc: n.fromUtc.isAfter(sun.fromUtc) ? n.fromUtc : sun.fromUtc,
            toUtc: n.toUtc.isBefore(sun.toUtc) ? n.toUtc : sun.toUtc
          ),
    ].where((x) => x.toUtc.isAfter(nowUtc)).toList();
  }

  /// R6-C (review 6, §1.12): what a kWh costs during [n] (exchange price
  /// below zero) with the own formula [f], as a sentence: the mean
  /// all-in price, and "you get money" only when every hour of it is
  /// really below zero all-in. Per step of the price file ([priceSteps]),
  /// so a stretch of quarters inside an hour counts too. Null without the
  /// formula, when a step has no price, or when only some steps pay while
  /// the mean is below zero (then no single amount is right); a mean of
  /// zero or more is shown as what a kWh costs.
  static String? negativeAllIn(
      Span n, AllInFormula? f, List<PriceHour> hours) {
    if (f == null) return null;
    final values = <double>[];
    for (final h in priceSteps(hours)) {
      if (!h.endUtc.isAfter(n.fromUtc) || !h.startUtc.isBefore(n.toUtc)) {
        continue;
      }
      final v = f.perKwhAt(h.mean, h.startUtc);
      if (v == null) return null;
      values.add(v);
    }
    if (values.isEmpty) return null;
    final mean = values.reduce((a, b) => a + b) / values.length;
    if (values.every((v) => v < 0)) {
      return S.prijsNegatiefGeldToe(perKwhText(f.currency, -mean));
    }
    if (mean < 0) return null;
    return S.prijsNegatiefAllIn(perKwhText(f.currency, mean));
  }

  /// The texts, in the order shown (also for tests).
  static List<String> lines(PriceAdvice advice,
      {required bool isToday,
      required DateTime nowUtc,
      AllInFormula? allIn,
      List<PriceHour> hours = const [],
      Span? sunWindow,
      bool spoken = false,
      bool own = false,
      bool forecast = false}) {
    // A dear window for a screen reader in words ("van 17:00 tot
    // 20:00"), not read out as a dash.
    String window(DateTime a, DateTime b) =>
        spoken ? S.tijdVanTot(clockAt(a), clockAt(b)) : windowText(a, b);
    String neg(Span n, String text) {
      // The own price below zero says it all: no "met alles erbij" again.
      if (own) return text;
      final extra = negativeAllIn(n, allIn, hours);
      return extra == null ? text : '$text $extra';
    }

    // update 4 (a50 #19): "cheapest of the day, run it then" only where
    // it is ([PriceAdvice.negativeNotLowest]: Denmark's grid tariff).
    bool lowest(Span n) => !advice.negativeNotLowest.contains(n);
    // Our own estimate ([PriceAdvice.estimate]): a chance of a negative
    // price, never "onder nul", and no all-in amount.
    if (advice.estimate && !own) {
      return [
        for (final n in advice.negative)
          !n.fromUtc.isAfter(nowUtc)
              ? S.prijsKansNegatiefNu(clockAt(n.toUtc))
              : S.prijsKansNegatief(clockAt(n.fromUtc), clockAt(n.toUtc),
                  isToday: isToday),
        for (final n in negativeInSun(advice, sunWindow, nowUtc))
          S.prijsKansNegatiefZon(clockAt(n.fromUtc), clockAt(n.toUtc)),
        ..._rest(advice, isToday: isToday, spoken: spoken, window: window),
      ];
    }
    return [
      for (final n in advice.negative)
        if (own)
          !n.fromUtc.isAfter(nowUtc)
              ? S.prijsEigenNegatiefNu(clockAt(n.toUtc))
              : S.prijsEigenNegatief(clockAt(n.fromUtc), clockAt(n.toUtc),
                  isToday: isToday)
        else if (!n.fromUtc.isAfter(nowUtc))
          neg(
              n,
              lowest(n)
                  ? (forecast
                      ? S.prijsNegatiefNuVerwacht(clockAt(n.toUtc))
                      : S.prijsNegatiefNu(clockAt(n.toUtc)))
                  : S.prijsNegatiefNuKaal(clockAt(n.toUtc)))
        else
          neg(
              n,
              lowest(n)
                  ? (forecast
                      ? S.prijsNegatiefVerwacht(
                          clockAt(n.fromUtc), clockAt(n.toUtc),
                          isToday: isToday)
                      : S.prijsNegatief(clockAt(n.fromUtc), clockAt(n.toUtc),
                          isToday: isToday))
                  : S.prijsNegatiefKaal(clockAt(n.fromUtc), clockAt(n.toUtc),
                      isToday: isToday)),
      for (final n in negativeInSun(advice, sunWindow, nowUtc))
        S.prijsNegatiefZon(clockAt(n.fromUtc), clockAt(n.toUtc)),
      ..._rest(advice, isToday: isToday, spoken: spoken, window: window),
    ];
  }

  /// The lines after the hours below zero: the cheapest moments, the
  /// dear stretch, a flat day.
  static List<String> _rest(PriceAdvice advice,
          {required bool isToday,
          required bool spoken,
          required String Function(DateTime, DateTime) window}) =>
      [
        for (final c in advice.cheapest)
          // Legal review 23-12-2026 (C9): on our own forecast ahead
          // "Verwacht goedkoop", not "Goedkoopste moment" as a fact.
          (advice.isAhead(c) ? S.prijsVerwachtGoedkoop : S.prijsGoedkoopst)(
              S.joinNames(c.applianceIds.map(S.applianceName)),
              // Verbeteringen I: in words for a screen reader too ("van
              // 13:00 tot 14:50"), as the dear window below, not a dash.
              spoken ? _spokenRun(c) : cheapRunWindow(c, S.morgenTijd),
              nacht: c.overnight),
        // R3-C (review 6, §7.4): a real peak in its own words; a flat day.
        if (advice.expensive case final e?)
          advice.peak
              ? S.prijsPiek(window(e.fromUtc, e.toUtc), isToday: isToday)
              : S.prijsDuur(window(e.fromUtc, e.toUtc), isToday: isToday),
        if (advice.flat) S.prijsVlak(isToday: isToday),
      ];

  /// [cheapRunWindow] in words: the same rounded end and "morgen".
  static String _spokenRun(CheapRun c) {
    final w = S.tijdVanTot(clockAt(c.startUtc), clockAt(round5(c.endUtc)));
    return c.nextDay ? S.morgenTijd(w) : w;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = SunColors.of(context);
    Widget row(IconData icon, Color color, String text,
            {bool strong = false, String? spoken}) =>
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: AppIcon(icon,
                    size: scaledIconSize(context, 18), color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text,
                    semanticsLabel: spoken == text ? null : spoken,
                    style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: strong ? FontWeight.w600 : null)),
              ),
            ],
          ),
        );
    final texts = lines(advice,
        isToday: isToday,
        nowUtc: nowUtc,
        allIn: allIn,
        hours: hours,
        sunWindow: sunWindow,
        own: own,
        forecast: forecast);
    final spokenTexts = lines(advice,
        isToday: isToday,
        nowUtc: nowUtc,
        allIn: allIn,
        hours: hours,
        sunWindow: sunWindow,
        spoken: true,
        own: own,
        forecast: forecast);
    final nNeg = advice.negative.length +
        negativeInSun(advice, sunWindow, nowUtc).length;
    final nCheap = advice.cheapest.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Our own estimate: the badge "Schatting" beside the heading,
            // on every card with an estimated price; a tap explains it.
            if (advice.estimate && !own)
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                        header: true,
                        child: Text(S.prijsKop,
                            style: theme.textTheme.titleSmall)),
                  ),
                  const SizedBox(width: 8),
                  EstimateBadge(zoneCode: estimateZone),
                ],
              )
            else
              Semantics(
                  header: true,
                  child: Text(S.prijsKop, style: theme.textTheme.titleSmall)),
            for (final (i, t) in texts.indexed)
              if (i < nNeg)
                row(Icons.bolt, colors.warn, t, strong: true)
              else if (i < nNeg + nCheap) ...[
                row(Icons.trending_down, theme.colorScheme.onSurface, t,
                    strong: true, spoken: spokenTexts[i]),
                if (whyOf case final why?)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 24),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: WhyButton(
                          key: ValueKey('waarom_prijs_${i - nNeg}'),
                          label: S.waaromVan(S.joinNames(advice
                              .cheapest[i - nNeg].applianceIds
                              .map(S.applianceName))),
                          why: () => why(advice.cheapest[i - nNeg])),
                    ),
                  ),
              ]
              else
                row(
                    advice.flat ? Icons.trending_flat : Icons.trending_up,
                    theme.colorScheme.onSurfaceVariant,
                    t,
                    spoken: spokenTexts[i],
                    // R3-C (review 6, §7.4b): the rare real peak stands out.
                    strong: advice.peak),
          ],
        ),
      ),
    );
  }
}
