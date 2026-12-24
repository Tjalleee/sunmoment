import 'package:flutter/material.dart';

import '../config.dart' show privacySiteUrl;
import '../data/price_quality.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'icon_scale.dart' show scaledIconSize;
import 'open_link.dart';
import 'section_heading.dart';

/// The public method page of our own price estimate on the website
/// (website/content/pages/nl/prijsschatting.md and en/price-estimate.md;
/// app/tool/website_build.py): Dutch on sunmoment.nl, every other
/// language the English page. Empty without a privacy site (tests,
/// debug builds): then no link.
String priceEstimateMethodUrl({required bool dutch}) => privacySiteUrl.isEmpty
    ? ''
    : dutch
        ? 'https://sunmoment.nl/uitleg/prijsschatting/'
        : 'https://sunmoment.earth/en/explained/price-estimate/';

/// A source the quality file names ("Energinet (CC BY 4.0)"), with the
/// credit its licence asks for: the name as the licensor wants it, and
/// the licence. Unknown names stay as the file writes them.
({String name, String? licence}) estimateSourceCredit(String source) {
  final s = source.toLowerCase();
  if (s.contains('energinet')) {
    return (name: 'Energinet (www.energidataservice.dk)', licence: 'CC BY 4.0');
  }
  if (s.contains('smard') || s.contains('bundesnetzagentur')) {
    return (name: 'Bundesnetzagentur | SMARD.de', licence: 'CC BY 4.0');
  }
  if (s.contains('aemo')) return (name: 'AEMO', licence: null);
  if (s.contains('electricity authority')) {
    return (name: 'Electricity Authority', licence: 'CC BY 4.0');
  }
  if (s.contains('ieso')) return (name: 'IESO', licence: null);
  return (name: source, licence: null);
}

/// The source lines of the screen: "Bron: Energinet
/// (www.energidataservice.dk), CC BY 4.0", one per source, no doubles.
List<String> estimateSourceLines(List<String> sources) {
  final out = <String>[];
  for (final src in sources) {
    final c = estimateSourceCredit(src);
    final line = S.bron(c.licence == null ? c.name : '${c.name}, ${c.licence}');
    if (!out.contains(line)) out.add(line);
  }
  return out;
}

/// The texts of "Zo maken we deze schatting" for [q] (null: the zone has
/// no published estimate), in the order shown: (heading, paragraphs).
/// Also for tests.
List<(String, List<String>)> priceEstimateInfoParts(ZoneQuality? q,
    {DateTime? updated}) {
  if (q == null) {
    return [
      (S.schattingKopEigen, [S.schattingNietBeschikbaar]),
    ];
  }
  final cent = q.errorCentPerKwh;
  final top3 = ZoneQuality.outOfTen(q.top3CheapPct);
  final band = ZoneQuality.outOfTen(q.bandCoveragePct);
  final nowcast = q.method == EstimateMethod.nowcast;
  return [
    (S.schattingKopEigen, [S.schattingEigen]),
    (
      S.schattingKopHoe,
      [nowcast ? S.schattingMethodeNu : S.schattingMethodeVooruit]
    ),
    // Legal review 23-12-2026 (C2, C3, C9): after the auction the
    // warning comes first (it was measured on similar areas, not on the
    // user's own), and the figures are in the past tense; for the
    // forecast ahead the cheapest hours get their own, honest sentence
    // (about as often right as last week's pattern).
    (S.schattingKopGoed, [
      if (nowcast) S.schattingNietTeMeten,
      if (cent case final c?)
        (nowcast ? S.schattingFoutVergelijkbaar : S.schattingFout)(
            S.decimal(c < 0.05 ? 0.1 : c, digits: 1)),
      if (top3 != null)
        nowcast ? S.schattingTop3(top3) : S.schattingTop3Vooruit(top3),
      if (band != null) S.schattingBand(band),
      if (!nowcast) S.schattingAchterafGemeten,
      if (q.testedOn case final t?) S.schattingGemetenOp(t),
      switch (q.certainty) {
        EstimateCertainty.high => S.schattingZekerHoog,
        EstimateCertainty.medium => S.schattingZekerMiddel,
        // Unknown counts as low: never surer than the file says.
        EstimateCertainty.low || null => S.schattingZekerLaag,
      },
      if (updated != null) S.schattingBijgewerkt(S.datumMetJaar(updated)),
    ]),
    (S.schattingKopBronnen, [
      S.schattingBronnenUitleg,
      ...estimateSourceLines(q.sources),
    ]),
    (S.schattingKopNiet, [S.schattingNiet, S.schattingTwijfel]),
  ];
}

/// "Zo maken we deze schatting": in plain words what our own price
/// estimate is, how it is made and how good it measured, for the zone
/// [zoneCode], from the quality file (data/price_quality.dart). Opened
/// from the badge "Schatting" ([EstimateBadge]) and from the source line
/// under Privacy & bronnen.
class PriceEstimateInfoScreen extends StatelessWidget {
  /// The estimate zone ("NL", "BE", ...); null: none.
  final String? zoneCode;
  const PriceEstimateInfoScreen({super.key, required this.zoneCode});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = zoneCode;
    final q = code == null ? null : zoneQuality(code);
    final parts = priceEstimateInfoParts(q, updated: priceQuality?.updated);
    final url =
        priceEstimateMethodUrl(dutch: appLanguage.value == AppLanguage.nl);
    return Scaffold(
      appBar: AppBar(title: Text(S.schattingUitlegTitel)),
      body: ContentWidth(
        readable: true,
        child: ListView(
          key: const ValueKey('schatting_uitleg'),
          padding: EdgeInsets.fromLTRB(
              16, 0, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            for (final (head, texts) in parts) ...[
              const SizedBox(height: 16),
              SectionHeading(
                  child: Text(head, style: theme.textTheme.titleMedium)),
              for (final t in texts)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(t, style: theme.textTheme.bodyMedium),
                ),
            ],
            if (q != null && url.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('schatting_website'),
                  icon: const AppIcon(Icons.open_in_new),
                  label: Text(S.schattingWebsite),
                  onPressed: () => openOrCopy(context, url),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The badge "Schatting" beside every estimated price
/// ([PriceAdvice.estimate]): says it is our own estimate, not the
/// exchange price, and opens [PriceEstimateInfoScreen] on a tap.
class EstimateBadge extends StatelessWidget {
  final String? zoneCode;
  const EstimateBadge({super.key, required this.zoneCode});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return Semantics(
      button: true,
      label: S.schattingLabelUitleg,
      excludeSemantics: true,
      child: Tooltip(
        message: S.schattingLabelUitleg,
        child: Material(
          color: theme.colorScheme.secondaryContainer,
          shape: const StadiumBorder(),
          child: InkWell(
            key: const ValueKey('schatting_badge'),
            customBorder: const StadiumBorder(),
            onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(
                builder: (_) => PriceEstimateInfoScreen(zoneCode: zoneCode))),
            child: ConstrainedBox(
              // A tap target of at least 48 high, as everywhere.
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(S.schattingLabel,
                        style: theme.textTheme.labelLarge
                            ?.copyWith(color: color)),
                    const SizedBox(width: 4),
                    AppIcon(Icons.info_outline,
                        size: scaledIconSize(context, 16), color: color),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
