import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../background/scheduler.dart' show runMorningPipeline;
import '../config.dart';
import '../core/grid_areas.dart' show kGridAreaSources;
import '../core/place_clock.dart' show clockTexts, isoDay, placeNow;
import '../core/regelboek.dart';
import '../data/countries.dart';
import '../data/day_prices.dart'
    show
        PriceMarket,
        creditedPriceZone,
        kNlPriceSource,
        priceFilesUrl,
        priceZoneFor,
        usesNemPrices,
        usesNlPrices,
        usesPriceEstimate;
import '../data/forecast_cache.dart';
import '../data/places.dart';
import '../data/regelboek_gen.dart';
import '../data/settings.dart';
import '../data/weetjes_bronnen.dart';
import '../feedback/diagnostics.dart';
import '../feedback/error_log.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/feedback_screen.dart';
import '../feedback/morning_why.dart' show makerName;
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'theme.dart';
import 'content_width.dart';
import 'net_log_screen.dart';
import 'rules_screen.dart';
import 'save_or_say.dart';
import 'settings_screen.dart' show SettingsScreen, SettingsSpot;
import 'test_message.dart';
import 'app_icon.dart';
import 'icon_scale.dart' show scaledIconSize;
import 'loaded_once.dart';
import 'open_link.dart';
import 'price_estimate_info.dart' show PriceEstimateInfoScreen;
import 'section_heading.dart';
import 'why_text.dart' show psePriceSource;
import 'whole_words.dart';
import 'modal_motion.dart' show FoldInView;

/// The weetjes of [c] (their places in `S.weetjes(c)`) shown on [day]
/// ('yyyy-mm-dd', the town's clock).
///
/// R12 #17: a text with an end date stops on that date. A fact tied to
/// regions shows only there; without a known region (never for countries
/// that have regions) everything shows. Off-grid: no weetje about buying
/// a home battery.
///
/// GROUP-N (angle 140): a weetje with a number (an amount, a limit, a
/// year: "In 2026 kost stroom …") has the rule book's shelf life
/// ([kWeetjesHideAfter]): past it the app shows only the weetjes without
/// one, never an old amount as if it held now. Judged on the Dutch text,
/// so every language shows the same ones.
List<int> weetjesShown(Country c, String day,
    {Region? region, bool offGrid = false}) {
  final info = weetjesInfo(c);
  final nl = Strings.of(AppLanguage.nl).weetjes(c);
  final stale = weetjesStale(day);
  return [
    for (var i = 0; i < nl.length; i++)
      if (i >= info.length ||
          (!(offGrid && info[i].homeBattery) &&
              info[i].shownOn(day) &&
              // a25fix7 (rules-1): a weetje that repeats a rule's number
              // goes when the app stops showing that number elsewhere.
              info[i].ruleAllows(day) &&
              !(stale && RegExp(r'[0-9]').hasMatch('${nl[i].$1} ${nl[i].$2}')) &&
              (info[i].regions == null ||
                  region == null ||
                  info[i].regions!.contains(region))))
        i,
  ];
}

/// Myth-busting cards with sources, per country (productplan §5).
class WeetjesScreen extends StatelessWidget {
  final Country country;

  /// The user's region: facts for other regions are left out.
  final Region? region;

  /// Off-grid: the facts about buying a home battery are left out.
  final bool offGrid;
  const WeetjesScreen(
      {super.key, required this.country, this.region, this.offGrid = false});

  @override
  Widget build(BuildContext context) {
    final all = S.weetjes(country);
    final info = weetjesInfo(country);
    final keep = weetjesShown(country, isoDay(placeNow()),
        region: region, offGrid: offGrid);
    // T3 (u1taal): the times in the phone's clock style.
    final items = [
      for (final i in keep) (clockTexts(all[i].$1), clockTexts(all[i].$2)),
    ];
    final sources = [
      for (final i in keep) i < info.length ? info[i].bronnen : const <Bron>[],
    ];
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.weetjesTitel(country))),
          readable: true),
      body: ContentWidth(readable: true, child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NumberBadge(i + 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(child: Text(items[i].$1,
                          style: Theme.of(context).textTheme.titleMedium)),
                      const SizedBox(height: 4),
                      WholeWords(child: Text(items[i].$2)),
                      // The sources on one quiet line of links.
                      if (i < sources.length && sources[i].isNotEmpty)
                        Wrap(
                          children: [
                            for (final b in sources[i])
                              // Group Z (round 5): leaves the app.
                              Semantics(
                                onTapHint: S.opentInBrowser,
                                child: TextButton.icon(
                                // In line with the text above.
                                style: TextButton.styleFrom(
                                    padding: const EdgeInsetsDirectional.only(
                                        end: 12)),
                                icon: AppIcon(Icons.open_in_new, size: scaledIconSize(context, 16)),
                                label: WholeWords(child: Text(b.naam)),
                                onPressed: () => openOrCopy(context, b.url),
                              )),
                          ],
                        )
                      else
                        const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      )),
    );
  }
}

/// Per-brand help when the morning notification does not arrive
/// (productplan §9: Samsung sleeps apps after 3 days, Xiaomi blocks by default).
/// Starts with this phone's own check, then the generic steps.
class MeldingHulpScreen extends StatefulWidget {
  /// The live settings of the screen that opened this one: "Weer aan"
  /// changes them there too. Without them the pause has no button.
  final Settings? settings;

  /// update 4 (u4settings, a50 #26): how "Weer aan" plans again; null:
  /// the morning run itself. Settings passes its own replan.
  final Future<void> Function()? replan;
  const MeldingHulpScreen({super.key, this.settings, this.replan});

  @override
  State<MeldingHulpScreen> createState() => _MeldingHulpScreenState();
}

class _MeldingHulpScreenState extends State<MeldingHulpScreen> {
  late Future<Diagnostics> _diagnostics = collectDiagnostics();

  /// R3-A (review 6, §5.10): this phone's own steps, where "Niet gezien?"
  /// after a test message scrolls to.
  final _ownSteps = GlobalKey();

  void _showOwnSteps() {
    final c = _ownSteps.currentContext;
    if (c != null) {
      // At once when the phone asks for no animations (as Settings).
      final still = MediaQuery.maybeDisableAnimationsOf(c) ?? false;
      Scrollable.ensureVisible(c,
          duration: still ? Duration.zero : const Duration(milliseconds: 300),
          alignment: 0.1);
    }
  }

  /// "Weer aan": as on Today, then the check again once the messages are
  /// planned.
  Future<void> _resume() async {
    final s = widget.settings!;
    // update 4 (a50 #10): an away period that has begun ends too, as
    // "Weer aan" in Settings does; a trip still to come stays.
    final now = placeNow();
    final away = s.awayPeriod(DateTime(now.year, now.month, now.day));
    final (quietUntil, awayFrom, awayUntil) =
        (s.quietUntil, s.awayFrom, s.awayUntil);
    s.quietUntil = null;
    if (away != null && !away.from.isAfter(placeNow())) {
      s
        ..awayFrom = null
        ..awayUntil = null;
    }
    // Not stored: said, with "Opnieuw", and the pause stays, as on Today.
    if (!await saveOrSay(context, s, where: 'help.resume', retry: _resume)) {
      s
        ..quietUntil = quietUntil
        ..awayFrom = awayFrom
        ..awayUntil = awayUntil;
      return;
    }
    try {
      // update 4 (u4settings, a50 #26): from Settings, Settings plans
      // (and knows it did, so leaving it does not plan twice).
      await (widget.replan ?? runMorningPipeline)();
    } catch (e) {
      await logError('fg.pipeline', e);
    }
    if (!mounted) return;
    setState(() {
      _diagnostics = collectDiagnostics();
    });
  }

  /// Settings at the place that fixes it; back here the check runs again.
  Future<void> _openSettings(Widget Function(Settings) screen) async {
    await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => screen(widget.settings!)));
    if (!mounted) return;
    setState(() {
      _diagnostics = collectDiagnostics();
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.hulpMelding)),
          readable: true),
      body: ContentWidth(readable: true, child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          FutureBuilder<Diagnostics>(
            future: _diagnostics,
            builder: (context, snap) => NotificationCheckCard(
              diagnostics: snap.data,
              failed: snap.hasError,
              // vertrouwen1 N4: every check on this one screen.
              showAllChecks: notificationChecklistEnabled,
              onRecheck: () => setState(() {
                _diagnostics = collectDiagnostics();
              }),
              onResume: widget.settings == null ? null : _resume,
              onOpenMessages: widget.settings == null
                  ? null
                  : () => _openSettings((s) =>
                      SettingsScreen(settings: s, openAt: SettingsSpot.messages)),
              onOpenFull: widget.settings == null
                  ? null
                  : () => _openSettings(
                      (s) => SettingsScreen(settings: s, openFull: true)),
            ),
          ),
          // Spacing standard (21 Nov 2026): 12 under a card.
          const SizedBox(height: 12),
          // Review 6, §5.1 (R3-A): try it now, at the top of this screen.
          FutureBuilder<Diagnostics>(
            future: _diagnostics,
            builder: (context, snap) {
              final settings = widget.settings ?? snap.data?.settings;
              return Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('hulp_proefmelding'),
                  style: tonalButtonStyle(context),
                  icon: const AppIcon(Icons.notifications_active_outlined),
                  label: Text(S.testMeldingKnop),
                  onPressed: settings == null
                      ? null
                      : () => sendTestMessage(context, settings,
                          onNotSeen: _showOwnSteps),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Text(S.hulpIntroHier, style: style),
          const SizedBox(height: 8),
          // "Instellingen" is a screen in SunMoment too (review 6, §5.10).
          Text(S.hulpTandwiel,
              key: const ValueKey('hulp_tandwiel'), style: style),
          const SizedBox(height: 12),
          // iOS: no battery settings per maker; its own steps (no other
          // platform named, App Review Guidelines 2.3.10).
          if (defaultTargetPlatform == TargetPlatform.iOS)
            _HelpCard(
                key: _ownSteps, title: 'iPhone / iPad', steps: S.hulpStappenIos)
          else
            FutureBuilder<Diagnostics>(
              future: _diagnostics,
              builder: (context, snap) {
                // Review 6, §5.10 (R3-A): this phone's brand first, the
                // other brands behind "Andere telefoons".
                final own = helpBrandOf(snap.data?.app.device);
                final brands = <(HelpBrand, String, List<String>)>[
                  (HelpBrand.samsung, 'Samsung', S.hulpSamsung),
                  (HelpBrand.xiaomi, 'Xiaomi / POCO / Redmi', S.hulpXiaomi),
                  // 4 December 2026: OPPO (ColorOS) also needs auto-launch
                  // (dontkillmyapp.com/oppo).
                  (HelpBrand.onePlus, 'OnePlus / OPPO', S.hulpOnePlus),
                  // Cycle 3, group B (18): steps checked against
                  // dontkillmyapp.com/huawei (16 November 2026).
                  (HelpBrand.huawei, 'Huawei', S.hulpHuawei),
                  // 4 December 2026: steps checked against
                  // dontkillmyapp.com/motorola, /realme and /vivo.
                  (HelpBrand.motorola, 'Motorola', S.hulpMotorola),
                  (HelpBrand.realme, 'realme', S.hulpRealme),
                  (HelpBrand.vivo, 'vivo', S.hulpVivo),
                ];
                return Column(
                  key: _ownSteps,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (b, title, steps) in brands)
                      if (b == own)
                        _HelpCard(
                            key: const ValueKey('hulp_eigen_merk'),
                            title: title,
                            steps: steps),
                    _HelpCard(
                        title: S.hulpAlleTelefoons, steps: S.hulpAlleStappen),
                    FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
                      key: const ValueKey('hulp_andere_telefoons'),
                      tilePadding: EdgeInsets.zero,
                      // Spacing standard (21 Nov 2026): a 48 dp row.
                      minTileHeight: 48,
                      childrenPadding: EdgeInsets.zero,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(S.hulpAndereTelefoons),
                      children: [
                        for (final (b, title, steps) in brands)
                          if (b != own) _HelpCard(title: title, steps: steps),
                      ],
                    )),
                  ],
                );
              },
            ),
          const SizedBox(height: 12),
          Text(S.hulpSlot, style: style),
          const SizedBox(height: 8),
          Text(S.hulpLaatZien,
              key: const ValueKey('hulp_laat_zien'), style: style),
          const SizedBox(height: 8),
          NotUnderThirteen(child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              // Flush with the text above, as every link.
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const AppIcon(Icons.chat_bubble_outline),
              label: Text(S.feedbackTitel),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const FeedbackScreen(initialKind: FeedbackKind.melding),
                ),
              ),
            ),
          )),
        ],
      )),
    );
  }
}

/// The phone makers with steps of their own in "Melding komt niet?".
enum HelpBrand { samsung, xiaomi, onePlus, huawei, motorola, realme, vivo }

/// The maker of this phone ([SystemInfo.device], "samsung SM-A546B"), when
/// the help has steps for it ([makerName]); else null.
HelpBrand? helpBrandOf(String? device) {
  if (device == null || device.trim().isEmpty) return null;
  return switch (makerName(device)) {
    'Samsung' => HelpBrand.samsung,
    'Xiaomi' => HelpBrand.xiaomi,
    'OnePlus' || 'OPPO' => HelpBrand.onePlus,
    'Huawei' => HelpBrand.huawei,
    'Motorola' => HelpBrand.motorola,
    'realme' => HelpBrand.realme,
    'vivo' => HelpBrand.vivo,
    _ => null,
  };
}

class _HelpCard extends StatelessWidget {
  final String title;
  final List<String> steps;
  const _HelpCard({super.key, required this.title, required this.steps});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            // Spacing standard (21 Nov 2026): title → first line 4, 8
            // between the steps; the last step's 8 + 8 make the 16.
            const SizedBox(height: 4),
            // Numbered: the steps go in this order.
            for (final (i, s) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NumberBadge(i + 1, size: 24),
                    const SizedBox(width: 12),
                    Expanded(child: WholeWords(child: Text(s))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A number in a small sun-tinted circle: a tip's or a step's place.
class NumberBadge extends StatelessWidget {
  final int n;
  final double size;
  const NumberBadge(this.n, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final sun = SunColors.of(context);
    // Grows with large text instead of cutting the number off.
    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: sun.sun.withValues(alpha: 0.18), shape: BoxShape.circle),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text('$n',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700, color: sun.sunText)),
      ),
    );
  }
}

/// What the app sends where, the weather sources and the licences.
class PrivacyScreen extends StatelessWidget {
  /// For the licence page of the weather data in the user's language.
  final String languageCode;

  /// The privacy statement's page on the site ([AppLanguage.siteCode]);
  /// [languageCode] when not given.
  final String? siteCode;

  /// The user's country, for "regels nagekeken op" ([ruleCheckDates]);
  /// read from the stored settings when not given.
  final Country? country;
  const PrivacyScreen(
      {super.key, required this.languageCode, this.siteCode, this.country});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.privacyBronnen)),
          readable: true),
      body: ContentWidth(readable: true, child: ListView(
        // Spacing standard (21 Nov 2026): each part brings its 12 above.
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          // Three short headings instead of one long paragraph; the full
          // text behind "Alles lezen" (review-4 #26, design #15).
          _PrivacyPart(S.privacyKopVerstuurt, S.privacyPuntenVerstuurt),
          _PrivacyPart(S.privacyKopWeer, S.privacyPuntenWeer),
          _PrivacyPart(S.privacyKopHuisgenoten, S.privacyPuntenHuisgenoten),
          FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
            key: const ValueKey('privacy_alles'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            shape: const Border(),
            collapsedShape: const Border(),
            expandedAlignment: AlignmentDirectional.centerStart,
            title: Text(S.privacyAllesLezen),
            // One short paragraph per topic (P017-0): account, weather,
            // iPhone, housemates, prices; 12 between them as elsewhere.
            children: [
              // Where linking exists (deviceLinkOn), one more paragraph:
              // what linking a meter, inverter or battery sends where.
              for (final (i, part) in [
                ...S.privacyTekst.split('\n\n'),
                if (deviceLinkOn) S.privacyTekstKoppelen,
              ].indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                  child: Text(part),
                ),
            ],
          )),
          // Promises, each with the way to check it (review-4 #26).
          const _Promises(),
          const SizedBox(height: 8),
          if (privacySiteUrl.isNotEmpty)
            // The link leaves the app: a screen reader says so.
            Semantics(
              onTapHint: S.opentInBrowser,
              child: ListTile(
                key: const ValueKey('privacy_verklaring'),
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(Icons.privacy_tip_outlined),
                title: Text(S.privacyVerklaring),
                // Group Z (round 5): it leaves the app, as the links in
                // Hulp en info show.
                trailing: const AppIcon(Icons.open_in_new),
                onTap: () => openOrCopy(context, 
                    privacyPageUrl(siteCode ?? languageCode)),
              ),
            ),
          // Every request of this phone, kept only here (top10-a,
          // brainstorm-2-2026-11.md §4.4).
          ListTile(
            key: const ValueKey('online_lijst'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.travel_explore),
            title: Text(S.onlineTitel),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const NetLogScreen())),
          ),
          const SizedBox(height: 16),
          Semantics(
              key: const ValueKey('bronnen_kop'),
              header: true,
              child: Text(S.bronnenKop,
                  style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 8),
          Text(S.weerdata),
          Semantics(
            onTapHint: S.opentInBrowser,
            child: ListTile(
              key: const ValueKey('weerdata_licentie'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.cloud_outlined),
              title: Text(S.weerdataLicentie),
              trailing: const AppIcon(Icons.open_in_new),
              onTap: () => openOrCopy(context, ccByDeedUrl(languageCode)),
            ),
          ),
          // kFineWeather (owner, 28 November 2026): the ECMWF Terms of Use
          // ask for its credit "displayed prominently", so here too, not
          // only on the licence page (DMI and NOAA are named in
          // S.weerdata above).
          if (fineWeatherEnabled)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(S.ecmwfBron, key: const ValueKey('bron_ecmwf')),
            ),
          // kMeteoSwissWeather (30 November 2026): MeteoSwiss's terms ask
          // for "Source: MeteoSwiss" (ICON-CH1/CH2 in the Alps).
          if (fineWeatherEnabled && meteoSwissWeatherEnabled)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(S.meteoSwissBron,
                  key: const ValueKey('bron_meteoswiss')),
            ),
          // kKnmiForecastNl: "Bron: KNMI" only when the forecast this
          // phone keeps really has hours from KNMI (CC BY 4.0 asks for the
          // credit where the data is used, and only there is it true).
          if (knmiForecastNlEnabled) const KnmiCredit(),
          // The exchange prices of "Ik heb een dynamisch contract"
          // (data/day_prices.dart): CC BY 4.0 asks for the source.
          if (priceFilesUrl.isNotEmpty) ...[
            // Energinet's prices only while the app uses them (24 December
            // 2026, [kEnerginetPrices] off).
            if (energinetPricesEnabled) ...[
              const SizedBox(height: 8),
              Text(S.prijsBron, key: const ValueKey('bron_prijzen')),
            ],
            // "Bron: AEMO" only for whom the app uses a NEM region's
            // prices ([kNemPrices]).
            const AemoCredit(),
            // The Dutch prices' own source, only for whom the app uses
            // them ([kNlPrices], off).
            const NlPriceCredit(),
            // Our own estimate of the Dutch price ([kPriceEstimate], off).
            const PriceEstimateCredit(),
            // New Zealand, Japan, Ontario, Poland (kNzPrices, kJepxPrices,
            // kIesoPrices, kPlPrices): the operator's own name, only for whom
            // the app uses its prices.
            const OperatorPriceCredit(),
          ],
          // A-44 T2 (kSourceCreditsOwnLanguage): GeoNames, REFIT and PVGIS
          // in the own language, not only on the English licence page.
          if (sourceCreditsOwnLanguageEnabled) ...[
            const SizedBox(height: 8),
            Text(S.bronnenData, key: const ValueKey('bron_data')),
          ],
          // The grid companies per place, in the countries that use them.
          if (kGridAreaSources[country?.name.toUpperCase()]
              case final source?) ...[
            const SizedBox(height: 8),
            Text(S.bronBewerkt(source),
                key: const ValueKey('bron_netgebied')),
          ],
          // When the rules and amounts of the user's country were last
          // checked (review-4 #27).
          _RuleCheckLine(country: country),
          // MASTERPLAN batch 5 (R3): every rule with its source.
          if (rulesScreenEnabled)
            ListTile(
              key: const ValueKey('regels_in_land'),
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(Icons.gavel_outlined),
              title: Text(S.regelsTitel),
              trailing: const AppIcon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const RulesScreen())),
            ),
          ListTile(
            key: const ValueKey('oss_licenties'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.description_outlined),
            title: Text(S.ossLicenties),
            // Group Z (round 5): a screen in the app, as the rows above.
            trailing: const AppIcon(Icons.chevron_right),
            onTap: () => openLicences(context),
          ),
        ],
      )),
    );
  }
}

/// The Creative Commons deed of CC BY 4.0 in [languageCode] ("nl"), where
/// Creative Commons has one. Group Z (round 5): Norwegian Bokmål is
/// "no" there ("deed.nb" went to the English page); Hebrew has no deed
/// and gets the English one directly.
String ccByDeedUrl(String languageCode) => '$ccByUrl${switch (languageCode) {
      'nb' || 'nn' => 'no',
      'he' => 'en',
      final c => c,
    }}';

/// Group Z (round 5): the licence page with the app's version under its
/// name, so a source or licence question can name the version it is
/// about. The version as the phone reports it ([SystemChannel.appInfo]);
/// none when it is not known.
Future<void> openLicences(BuildContext context,
    {Future<SystemInfo> Function() info = SystemChannel.appInfo}) async {
  String? version;
  try {
    final v = (await info().timeout(const Duration(seconds: 2))).versionName;
    if (v.isNotEmpty && v != '?') version = v;
  } catch (_) {
    // No answer: the page without a version.
  }
  if (!context.mounted) return;
  showLicensePage(
    context: context,
    applicationName: S.appName,
    applicationVersion: version,
  );
}

/// One heading of the privacy screen with its short bullets.
class _PrivacyPart extends StatelessWidget {
  final String title;
  final List<String> points;
  const _PrivacyPart(this.title, this.points);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium)),
          const SizedBox(height: 4),
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ExcludeSemantics(child: Text('•  ')),
                  Expanded(child: Text(p)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "Beloftes die je kunt controleren": five promises, each with the way to
/// check it yourself (review-4 #26, product.md #7). The request list opens
/// from here; the move file and the (i) are named where to find them.
class _Promises extends StatelessWidget {
  const _Promises();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // u1taal (dim 27): '›' is a mirrored character: in Arabic and Hebrew
    // the text engine draws it pointing left by itself; swapping it to '‹'
    // drew it backwards.
    const arrow = '›';
    Widget line(String title, String check,
            {Key? key,
            VoidCallback? onTap,
            IconData trailing = Icons.chevron_right}) =>
        ListTile(
          key: key,
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.verified_outlined),
          title: Text(title),
          subtitle: Text(check),
          trailing: onTap == null ? null : AppIcon(trailing),
          onTap: onTap,
        );
    return Column(
      key: const ValueKey('beloftes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Semantics(
            header: true,
            child: Text(S.beloftesKop, style: theme.textTheme.titleMedium)),
        line(S.belofteAccount, S.belofteAccountCheck),
        line(S.belofteTracking, S.belofteTrackingCheck(S.onlineTitel),
            key: const ValueKey('belofte_online'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const NetLogScreen()))),
        line(S.belofteData,
            S.belofteDataCheck(
                '${S.instellingen} $arrow ${S.grpApp} $arrow ${S.jeGegevens}')),
        // r4-pub: the sums are also public, as code (review 4, #57).
        Semantics(
            onTapHint: S.opentInBrowser,
            child: line(
                S.belofteSom, '${S.belofteSomCheck}\n${S.rekenregelsOpenbaar}',
                key: const ValueKey('belofte_som'),
                trailing: Icons.open_in_new,
                onTap: () => openOrCopy(context, rekenregelsUrl))),
        line(S.belofteOnafhankelijk, S.belofteOnafhankelijkCheck),
      ],
    );
  }
}

/// The day the rules and amounts of each of the ten worked-out countries
/// were last looked up: the oldest `checked` day of the rules in use there
/// (regels/*.json, through the rule book), so the line never claims more
/// than was checked.
///
/// Verbeteringen I (22 December 2026): derived, no longer a table by hand.
/// The table had drifted from the rule book both ways: the Netherlands
/// said 2 November while a rule in use there was last opened on
/// 25 October, Switzerland 3 November while all its rules were opened
/// again in December. Other countries ([Country.world]) are outside these
/// checks: no line.
Map<Country, DateTime> get ruleCheckDates => {
      for (final c in Country.values)
        if (c != Country.world) c: ?oldestRuleCheck(c.name.toUpperCase()),
    };

/// The oldest `checked` day of the rules that hold in country [cc] ("NL")
/// or one of its parts ("BE-VLG") on [today] (default: today in the town):
/// amounts, schemes, old schemes, capacity and peak tariffs, plug-in sets,
/// facts, questions and the time-of-use tariffs, as far as the app uses
/// them that day ([RuleMeta.shown]). Null when the rule book has none
/// there.
DateTime? oldestRuleCheck(String cc, {String? today}) {
  final day = today ?? ruleDay();
  bool here(String? where) =>
      where != null && (where == cc || where.startsWith('$cc-'));
  final metas = <RuleMeta>[
    for (final rules in <List<PlaceRule>>[
      savingsRules,
      plugInSavingsRules,
      schemeRules,
      legacyRules,
      capacityRules,
      gridPeakRules,
      plugInRules,
      factRules,
    ])
      for (final r in rules)
        if (here(r.where)) r.meta,
    for (final r in questionRules)
      if (here(r.where)) r.meta,
    for (final r in tariffRules)
      if (r.where.any((w) => w.cc == cc)) r.meta,
  ];
  String? oldest;
  for (final m in metas) {
    // Only what the app uses that day ([RuleMeta.shown]): not a rule that
    // ended, starts later, was withdrawn or is past its shelf life.
    if (!m.shown(day)) continue;
    if (oldest == null || m.checked.compareTo(oldest) < 0) oldest = m.checked;
  }
  return oldest == null ? null : DateTime.parse(oldest);
}

/// "Regels voor je land nagekeken op 2 nov. 2026", or nothing.
class _RuleCheckLine extends StatefulWidget {
  final Country? country;
  const _RuleCheckLine({this.country});

  @override
  State<_RuleCheckLine> createState() => _RuleCheckLineState();
}

class _RuleCheckLineState extends State<_RuleCheckLine> {
  late final Future<Settings?> _settings = widget.country != null
      ? Future.value(null)
      : Settings.load().catchError((Object _) => null);

  Widget _line(Country? c) {
    final d = c == null ? null : ruleCheckDates[c];
    if (d == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(S.regelsNagekeken(d), key: const ValueKey('regels_nagekeken')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.country;
    if (c != null) return _line(c);
    return FutureBuilder<Settings?>(
      future: _settings,
      builder: (context, snap) => _line(snap.data?.country),
    );
  }
}

/// "Bron: AEMO" ([Strings.prijsBronAemo]) under the price sources, only
/// for a dynamic contract in an Australian NEM region (data/day_prices.dart,
/// [PriceZone.isNem]): AEMO asks to be credited where its prices are used.
/// Nothing otherwise.
class AemoCredit extends StatelessWidget {
  /// For tests: the settings to look at instead of the stored ones.
  final Future<Settings?> Function() load;
  const AemoCredit({super.key, this.load = _loadSettings});

  static Future<Settings?> _loadSettings() =>
      Settings.load().catchError((Object _) => null);

  @override
  Widget build(BuildContext context) {
    return LoadedOnce<Settings?>(
      load: load,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null || !usesNemPrices(s)) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.prijsBronAemo, key: const ValueKey('bron_aemo')),
        );
      },
    );
  }
}

/// "Bron: …" with [kNlPriceSource] under the price sources, only for a
/// dynamic contract in the Netherlands with [kNlPrices] on
/// ([usesNlPrices]). Nothing otherwise, so nothing while the switch is off.
class NlPriceCredit extends StatelessWidget {
  /// For tests: the settings to look at instead of the stored ones.
  final Future<Settings?> Function() load;
  const NlPriceCredit({super.key, this.load = AemoCredit._loadSettings});

  @override
  Widget build(BuildContext context) {
    return LoadedOnce<Settings?>(
      load: load,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null || !usesNlPrices(s)) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.bron(kNlPriceSource), key: const ValueKey('bron_nl')),
        );
      },
    );
  }
}

/// The source line of our own price ESTIMATE ([Strings.prijsSchattingBron]:
/// "geschatte prijs, geen beursprijs", with the inputs' credits), only
/// for whom the app uses it ([usesPriceEstimate], [kPriceEstimate]).
class PriceEstimateCredit extends StatelessWidget {
  /// For tests: the settings to look at instead of the stored ones.
  final Future<Settings?> Function() load;
  const PriceEstimateCredit({super.key, this.load = AemoCredit._loadSettings});

  @override
  Widget build(BuildContext context) {
    return LoadedOnce<Settings?>(
      load: load,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null || !usesPriceEstimate(s)) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.prijsSchattingBron,
                  key: const ValueKey('bron_schatting')),
              // How it is made and how good it measured.
              TextButton.icon(
                key: const ValueKey('bron_schatting_uitleg'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const AppIcon(Icons.info_outline),
                label: Text(S.schattingUitlegTitel),
                onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                        builder: (_) => PriceEstimateInfoScreen(
                            zoneCode: priceZoneFor(s)?.code))),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Bron: KNMI, CC BY 4.0, bewerkt" under the weather data's licence, when
/// the forecast kept on this phone ([ForecastCache]) has hours from KNMI
/// ([kKnmiForecastNl], data/knmi_nl.dart). Nothing otherwise.
class KnmiCredit extends StatelessWidget {
  /// For tests: the forecast to look at instead of the stored one.
  final Future<ForecastCache?> Function() load;
  const KnmiCredit({super.key, this.load = ForecastCache.load});

  @override
  Widget build(BuildContext context) {
    return LoadedOnce<ForecastCache?>(
      load: load,
      builder: (context, snap) {
        final used = snap.data?.steps.any((s) => s.knmi) ?? false;
        if (!used) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.knmiBron, key: const ValueKey('bron_knmi')),
        );
      },
    );
  }
}

/// "Bron: Electricity Authority", "Bron: JEPX" or "Bron: IESO"
/// ([PriceZone.creditName], [Strings.bron]) under the price sources, only
/// for a dynamic contract in a zone of those markets
/// ([creditedPriceZone]): the Electricity Authority (CC BY 4.0) and JEPX
/// ask for the credit, IESO is named for the same reason. Nothing
/// otherwise, so nothing while their switches are off.
class OperatorPriceCredit extends StatelessWidget {
  /// For tests: the settings to look at instead of the stored ones.
  final Future<Settings?> Function() load;
  const OperatorPriceCredit({super.key, this.load = AemoCredit._loadSettings});

  @override
  Widget build(BuildContext context) {
    return LoadedOnce<Settings?>(
      load: load,
      builder: (context, snap) {
        final s = snap.data;
        final zone = s == null ? null : creditedPriceZone(s);
        final name = zone?.creditName;
        if (name == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          // Legal review 23-12-2026, section 1.9: the Electricity
          // Authority's data is CC BY 4.0 and modified (ranked per day);
          // its review (E2): the IESO's copyright notice.
          child: Text(
              switch (zone!.market) {
                PriceMarket.nz => S.prijsBronNz,
                PriceMarket.ieso => S.prijsBronIeso,
                PriceMarket.pse => psePriceSource(),
                _ => S.bron(name),
              },
              key: const ValueKey('bron_markt')),
        );
      },
    );
  }
}

