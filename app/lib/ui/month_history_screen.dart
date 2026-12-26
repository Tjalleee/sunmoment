import 'dart:math';

import 'package:flutter/material.dart';

import '../core/month_sums.dart';
import '../core/place_clock.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'savings_screen.dart' show kwhText;
import 'theme.dart' show SunColors;

/// "Per maand": this phone's runs on the own sun, and those in the cheap
/// hours, each month with runs on a line, the newest first, with a total
/// per year once there is more than one. Runs and kWh
/// only: an amount per month would mix the prices of different years.
class MonthHistoryScreen extends StatelessWidget {
  final MonthHistory? sun;
  final MonthHistory? cheap;
  const MonthHistoryScreen({super.key, this.sun, this.cheap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final sun = this.sun, cheap = this.cheap;
    final hasSun = sun != null && sun.months.isNotEmpty;
    final hasCheap = cheap != null && cheap.months.isNotEmpty;
    final incomplete = [
      if (hasSun) sun.complete,
      if (hasCheap) cheap.complete
    ].contains(false);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.perMaand))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            if (hasSun)
              ..._part(sun, 'zon', (m) => S.totaalBeurten(m.runs),
                  (m) => S.approxKwh(kwhText(m.kwh))),
            if (hasCheap) ...[
              if (hasSun)
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: Semantics(
                      header: true,
                      child: Text(S.goedkoopTitel,
                          style: theme.textTheme.titleMedium)),
                ),
              ..._part(cheap, 'dal', (m) => S.dalKwh(kwhText(m.kwh)),
                  (m) => '${m.runs}×'),
            ],
            const SizedBox(height: 4),
            Text(S.perMaandTelefoon, style: muted),
            if (incomplete) ...[
              const SizedBox(height: 4),
              Text(S.perMaandEerder(S.sindsBegin),
                  key: const ValueKey('per_maand_eerder'), style: muted),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _part(MonthHistory h, String name,
      String Function(MonthSum) first, String Function(MonthSum) second) {
    final most = h.months.map((m) => m.sum.kwh).fold<double>(0, max);
    // One calendar year: its months alone say it all.
    final years = {for (final m in h.months) m.year};
    final now = placeNow();
    return [
      for (final (i, m) in h.months.indexed) ...[
        if (years.length > 1 && (i == 0 || h.months[i - 1].year != m.year))
          _YearHead(
            key: ValueKey('per_jaar_${name}_${m.year}'),
            year: m.year,
            text: switch (h.yearSum(m.year)) {
              final y => '${first(y)} · ${second(y)}'
            },
            compare: m.year == now.year ? _against(h.sameMonths(now)) : null,
          ),
        _MonthRow(
          key: ValueKey('per_maand_${name}_${m.year}_${m.month}'),
          title: _capitalised(S.maandMetJaar(m.month, m.year)),
          text: '${first(m.sum)} · ${second(m.sum)}',
          share: most > 0 ? m.sum.kwh / most : 0,
        ),
      ],
    ];
  }

  /// "Januari – juni: 84× (2026: 70×)", or null.
  static String? _against(SameMonths? c) {
    if (c == null) return null;
    final from = _capitalised(S.maandNaam(c.from));
    return S.veld(
        c.from == c.to
            ? from
            : rangeText(from, S.maandNaam(c.to), noBreak: true),
        '${c.runs}× (${S.veld('${c.lastYear}', '${c.lastRuns}×')})');
  }
}

/// A year above its months: what they add up to, and this year against
/// the same months of last year.
class _YearHead extends StatelessWidget {
  final int year;
  final String text;
  final String? compare;
  const _YearHead(
      {super.key, required this.year, required this.text, this.compare});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
                header: true,
                child: Text('$year', style: theme.textTheme.titleLarge)),
            const SizedBox(height: 4),
            Text(text, style: theme.textTheme.bodyLarge),
            if (compare != null) ...[
              const SizedBox(height: 4),
              Text(compare!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}

String _capitalised(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

class _MonthRow extends StatelessWidget {
  final String title;
  final String text;

  /// Its kWh against the month with the most.
  final double share;
  const _MonthRow(
      {super.key,
      required this.title,
      required this.text,
      required this.share});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sun = theme.extension<SunColors>();
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            // The words above say it; the bar only compares the months.
            ExcludeSemantics(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(3),
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: share.clamp(0.0, 1.0),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: sun?.sun ?? theme.colorScheme.primary,
                      border: sun == null
                          ? null
                          : Border.all(color: sun.sunEdge ?? sun.sunText),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
