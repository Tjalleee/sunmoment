import 'package:flutter/material.dart';

import '../../core/place_clock.dart' show windowText;
import '../../data/countries.dart';
import '../../data/german_proxy.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';

/// Product decision of 5 December 2026 ([kGermanPriceProxy]): the German
/// price below zero, said once per day in Today's one box, for the
/// Netherlands and Belgium. Always "in Duitsland", "meestal" and the
/// source line: never as the user's own price. Austria, Switzerland and
/// Czechia: "kan ook", without the cheapest hours.
class GermanPriceCard extends StatefulWidget {
  final Settings settings;
  final GermanNotice notice;
  const GermanPriceCard(
      {super.key, required this.settings, required this.notice});

  /// The texts of the card, in order.
  static List<String> texts(Settings s, GermanNotice n) {
    String join(List<Stretch> l) =>
        S.joinNames(l.map((w) => windowText(w.fromUtc, w.toUtc)));
    // Persona audit F1: Germany's own price, worded for the system's age
    // (EEG § 51).
    if (s.country == Country.de) {
      return [
        S.deNegatief(join(n.negative), isToday: n.isToday),
        s.deNewSystem == true ? S.de51Nieuw : S.de51Mogelijk,
        S.deBronEigen,
      ];
    }
    final dynamic = germanProxyDynamic(s);
    final neighbour = germanProxyNeighbour(s);
    if (neighbour != null) {
      // Weaker: "kan ook", the own price app, no cheapest hours.
      return [
        [
          S.deNegatief(join(n.negative), isToday: n.isToday),
          switch (neighbour) {
            'AT' => S.deKanOokAt,
            'CH' => S.deKanOokCh,
            _ => S.deKanOokCz,
          },
        ].join(S.zinTussen),
        S.deAdviesEigenApp,
        S.deBron,
      ];
    }
    return [
      [
        S.deNegatief(join(n.negative), isToday: n.isToday),
        s.country == Country.be ? S.deMeestalBe : S.deMeestalNl,
      ].join(S.zinTussen),
      dynamic ? S.deAdviesDynamisch : S.deAdviesVast,
      if (dynamic && n.cheapest.isNotEmpty) S.deGoedkoopst(join(n.cheapest)),
      S.deBron,
    ];
  }

  @override
  State<GermanPriceCard> createState() => _GermanPriceCardState();
}

class _GermanPriceCardState extends State<GermanPriceCard> {
  bool _closed = false;

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final texts = GermanPriceCard.texts(widget.settings, widget.notice);
    return Padding(
      key: const ValueKey('de_prijs_kaart'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(Icons.euro_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(texts.first,
                          style: theme.textTheme.bodyMedium)),
                ],
              ),
              for (final t in texts.skip(1).take(texts.length - 2)) ...[
                const SizedBox(height: 8),
                Text(t, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 8),
              Text(texts.last, style: theme.textTheme.bodySmall),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    key: const ValueKey('de_prijs_begrepen'),
                    onPressed: () {
                      setState(() => _closed = true);
                      closeGermanNotice(widget.notice.day);
                    },
                    child: Text(S.begrepen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
