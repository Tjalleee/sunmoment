// Transparency of our own price ESTIMATE behind kPriceEstimate (OFF), 23
// December 2026 (goal: legally safe and transparent for users). The quality
// file prijs/v1/schatting/kwaliteit.json decides which zones get an estimate
// (fail closed: missing, unreadable or "gepubliceerd": false means none) and
// feeds the screen "Zo maken we deze schatting", reached from the badge
// "Schatting" on the price card.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_quality.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/price_estimate_info.dart';
import 'package:sunmoment/ui/price_strip.dart';

final _fixture =
    File('test/fixtures/prijs/kwaliteit.json').readAsStringSync();

Settings _place(Country c, {String name = 'Utrecht'}) => Settings(
      country: c,
      placeName: name,
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      dynamicContract: true,
      contract: const Contract(kind: ContractKind.dynamic),
    );

Future<void> _show(WidgetTester t, String? zone) async {
  // Tall enough that every part of the list is built.
  t.view.physicalSize = const Size(1080, 20000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: PriceEstimateInfoScreen(zoneCode: zone)));
  await t.pump();
}

/// All text on the screen, top to bottom, as one string.
String _allText(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? '')
    .join('\n');

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    priceFilesUrl = 'https://example.test';
    priceEstimateEnabled = true;
    nlPricesEnabled = false;
    debugSetPriceQuality(PriceQuality.parse(_fixture));
  });
  tearDown(() {
    priceFilesUrl = '';
    priceEstimateEnabled = kPriceEstimate;
    nlPricesEnabled = kNlPrices;
    debugSetPriceQuality(null);
  });

  test('the switch stays off', () {
    expect(kPriceEstimate, isFalse);
  });

  group('the quality file', () {
    test('the fixture is read; unknown fields are ignored', () {
      final q = PriceQuality.parse(_fixture)!;
      expect(q.updated, DateTime(2026, 12, 23));
      final nl = q.published('NL')!;
      expect(nl.method, EstimateMethod.nowcast);
      expect(nl.certainty, EstimateCertainty.medium);
      expect(nl.errorCentPerKwh, 0.65);
      expect(ZoneQuality.outOfTen(nl.top3CheapPct), 8);
      expect(ZoneQuality.outOfTen(nl.bandCoveragePct), 8);
      expect(nl.sources, hasLength(2));
      expect(q.published('BE'), isNull, reason: 'gepubliceerd: false');
      expect(q.zones['BE'], isNotNull);
      expect(q.published('NSW1')!.method, EstimateMethod.ahead);
      expect(q.published('FR'), isNull);
    });

    test('fail closed: other version, unknown method, no JSON', () {
      expect(PriceQuality.parse('{"versie":2,"zones":{}}'), isNull);
      expect(PriceQuality.parse('niet json'), isNull);
      expect(PriceQuality.parse('{"versie":1}'), isNull);
      final odd = PriceQuality.parse(
          '{"versie":1,"zones":{"NL":{"gepubliceerd":true,"methode":"gok"}}}')!;
      expect(odd.published('NL'), isNull);
      // mae_ct_kwh missing: from EUR per MWh.
      final eur = PriceQuality.parse(
          '{"versie":1,"zones":{"NL":{"gepubliceerd":true,"methode":"vooruit","mae_eur_mwh":7}}}')!;
      expect(eur.published('NL')!.errorCentPerKwh, closeTo(0.7, 1e-9));
    });

    test('a published zone gets the estimate; an unpublished one none', () {
      expect(priceZoneFor(_place(Country.nl)), PriceZone.nlEstimate);
      expect(usesPriceEstimate(_place(Country.nl)), isTrue);
      // Belgium: "gepubliceerd": false: no zone, so no hourly prices at
      // all (the app says it cannot show them, contract_fields.dart).
      final be = _place(Country.be, name: 'Gent');
      expect(priceZoneFor(be), isNull);
      expect(usesPriceEstimate(be), isFalse);
      expect(offersDynamicPrices(be), isFalse);
    });

    test('no file: no estimate anywhere', () {
      debugSetPriceQuality(null);
      expect(priceZoneFor(_place(Country.nl)), isNull);
      expect(offersDynamicPrices(_place(Country.nl)), isFalse);
      expect(estimatePublished('NL'), isFalse);
    });

    test('switch off: no estimate even with a file', () {
      priceEstimateEnabled = false;
      expect(estimatePublished('NL'), isFalse);
      expect(zoneQuality('NL'), isNull);
      if (!kNlPrices) expect(priceZoneFor(_place(Country.nl)), isNull);
    });

    test('the estimate never gets an all-in amount', () {
      final s = _place(Country.nl)
        ..allInFormula = const AllInFormula(
            taxPerKwh: 0.1, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');
      expect(s.allInHere, isNull);
      priceEstimateEnabled = false;
      expect(s.allInHere, isNotNull, reason: 'without the estimate as before');
    });

    group('refresh', () {
      setUp(() {
        SharedPreferences.setMockInitialValues({});
      });

      test('200: kept; 404: dropped (fail closed); offline: kept', () async {
        debugSetPriceQuality(null);
        final asked = <String>[];
        Future<void> refresh(http.Response Function() answer) =>
            refreshPriceQuality(
                baseUrl: 'https://cdn.test/',
                force: true,
                client: MockClient((r) async {
                  asked.add(r.url.toString());
                  return answer();
                }));
        await refresh(() => http.Response(_fixture, 200));
        expect(asked.last, 'https://cdn.test/prijs/v1/schatting/kwaliteit.json');
        expect(estimatePublished('NL'), isTrue);
        await refresh(() => http.Response('nee', 500));
        expect(estimatePublished('NL'), isTrue, reason: 'a server error');
        await refreshPriceQuality(
            baseUrl: 'https://cdn.test',
            force: true,
            client: MockClient((_) async => throw const SocketException('x')));
        expect(estimatePublished('NL'), isTrue, reason: 'offline');
        await refresh(() => http.Response('Not found', 404));
        expect(estimatePublished('NL'), isFalse);
        final p = await SharedPreferences.getInstance();
        expect(p.getString('price_quality_v1'), isNull);
      });

      test('asks at most every 6 hours', () async {
        var n = 0;
        final c = MockClient((_) async {
          n++;
          return http.Response(_fixture, 200);
        });
        await refreshPriceQuality(baseUrl: 'https://cdn.test', client: c);
        await refreshPriceQuality(baseUrl: 'https://cdn.test', client: c);
        expect(n, 1);
      });

      test('nothing asked with the switch off', () async {
        priceEstimateEnabled = false;
        var n = 0;
        await refreshPriceQuality(
            baseUrl: 'https://cdn.test',
            force: true,
            client: MockClient((_) async {
              n++;
              return http.Response(_fixture, 200);
            }));
        expect(n, 0);
      });
    });
  });

  group('the screen "Zo maken we deze schatting"', () {
    testWidgets('published zone after the auction: all parts', (t) async {
      await _show(t, 'NL');
      final text = _allText(t);
      expect(find.text('Zo maken we deze schatting'), findsOneWidget);
      expect(text, contains('Het is niet de echte beursprijs'));
      expect(text, contains('geen bedrag van wat een kWh jou kost'));
      expect(text, contains(S.schattingMethodeNu));
      expect(text, isNot(contains(S.schattingMethodeVooruit)));
      // Legal review 23-12-2026 (C2, C3): measured on similar areas, in
      // the past tense, and the warning before the figures.
      expect(text,
          contains('In gebieden die op het jouwe lijken, zat de schatting '
              'gemiddeld ongeveer 0,7 cent per kWh naast de echte beursprijs.'));
      expect(text, isNot(contains('Gemiddeld zit de schatting')));
      expect(text, contains('dan had de schatting er gemiddeld 8 van de 10 goed.'));
      expect(text.indexOf(S.schattingNietTeMeten),
          lessThan(text.indexOf('In gebieden die op het jouwe lijken')));
      expect(text, contains('In 8 van de 10 gevallen lag de echte prijs binnen die band.'));
      expect(text, contains(S.schattingNietTeMeten));
      expect(text, contains('Gemeten op: DK1, DK2 (analoog, 2023-2026).'));
      expect(text, contains(S.schattingZekerMiddel));
      expect(text,
          contains('Deze cijfers zijn bijgewerkt op ${S.datumMetJaar(DateTime(2026, 12, 23))}.'));
      expect(text, contains('Bron: Energinet (www.energidataservice.dk), CC BY 4.0'));
      expect(text, contains('Bron: Bundesnetzagentur | SMARD.de, CC BY 4.0'));
      expect(text, contains(S.schattingBronnenUitleg));
      expect(text, contains(S.schattingNiet));
      // C4: not "no data about you": the server sees the IP address.
      expect(text, contains('ziet de server je IP-adres'));
      expect(text, isNot(contains('Geen gegevens over jou')));
      // No link while the site is not set (tests).
      expect(find.byKey(const ValueKey('schatting_website')), findsNothing);
    });

    testWidgets('a forecast zone: "vooruit" wording', (t) async {
      await _show(t, 'NSW1');
      final text = _allText(t);
      expect(text, contains(S.schattingMethodeVooruit));
      expect(text, isNot(contains(S.schattingMethodeNu)));
      expect(text, contains(S.schattingAchterafGemeten));
      expect(text, isNot(contains(S.schattingNietTeMeten)));
      // C1: no weather forecasts in the forecast ahead.
      expect(text, contains('Weersverwachtingen gebruiken we hier niet.'));
      expect(text, isNot(contains('verwachtingen voor wind')));
      expect(text, contains('Gemiddeld zat de schatting ongeveer 1,9 cent'));
      // C9: the cheapest hours a few days ahead, honestly.
      expect(text, contains('gemiddeld maar 6 van de 10 goed'));
      expect(text, contains('De schatting zegt vooral of een dag goedkoop of duur wordt.'));
      expect(text, isNot(contains(S.schattingTop3(6))));
      expect(text, contains(S.schattingZekerLaag));
      expect(text, contains('Bron: AEMO'));
    });

    testWidgets('an unpublished zone: no figures, says there is none',
        (t) async {
      await _show(t, 'BE');
      final text = _allText(t);
      expect(text, contains(S.schattingNietBeschikbaar));
      expect(text, isNot(contains('cent per kWh')));
      expect(text, isNot(contains('Bron:')));
    });

    testWidgets('no quality file: no figures', (t) async {
      debugSetPriceQuality(null);
      await _show(t, 'NL');
      expect(_allText(t), contains(S.schattingNietBeschikbaar));
    });

    testWidgets('the badge on the price card opens the screen', (t) async {
      final start = DateTime.utc(2026, 12, 21, 11);
      final advice = PriceAdvice(
          estimate: true,
          expensive: (fromUtc: start, toUtc: start.add(const Duration(hours: 2))));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: PriceAdviceCard(
                      advice: advice,
                      isToday: true,
                      nowUtc: start.subtract(const Duration(hours: 3)),
                      estimateZone: 'NL')))));
      expect(find.text('Schatting'), findsOneWidget);
      // A screen reader hears "Schatting, geen beursprijs. Tik voor uitleg."
      expect(
          find.byWidgetPredicate((w) =>
              w is Semantics &&
              w.properties.label == S.schattingLabelUitleg &&
              (w.properties.button ?? false)),
          findsOneWidget);
      expect(find.byTooltip(S.schattingLabelUitleg), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('schatting_badge')));
      await t.pumpAndSettle();
      expect(find.text('Zo maken we deze schatting'), findsOneWidget);
    });

    testWidgets('the price strip of estimated hours has the badge too',
        (t) async {
      final start = DateTime.utc(2026, 12, 20, 23);
      List<PriceHour> hours({required bool est}) => [
            for (var h = 0; h < 24; h++)
              PriceHour(
                  startUtc: start.add(Duration(hours: h)),
                  endUtc: start.add(Duration(hours: h + 1)),
                  mean: 80.0 + h,
                  rank: h < 4 ? PriceRank.cheap : PriceRank.normal,
                  est: est ? const PriceEstimate(lo: 70, hi: 90) : null),
          ];
      Future<void> strip(bool est) => t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PriceStrip(
                  settings: _place(Country.nl),
                  hours: hours(est: est),
                  isToday: false,
                  onFormulaChanged: () {}))));
      await strip(true);
      expect(find.byKey(const ValueKey('schatting_badge')), findsOneWidget);
      await strip(false);
      expect(find.byKey(const ValueKey('schatting_badge')), findsNothing);
    });

    testWidgets('no badge on exchange prices', (t) async {
      final start = DateTime.utc(2026, 12, 21, 11);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PriceAdviceCard(
                  advice: PriceAdvice(
                      expensive: (
                        fromUtc: start,
                        toUtc: start.add(const Duration(hours: 2))
                      )),
                  isToday: true,
                  nowUtc: start))));
      expect(find.byKey(const ValueKey('schatting_badge')), findsNothing);
    });
  });

  test('source credits: the licensors\' own wording', () {
    expect(estimateSourceLines(['Energinet (CC BY 4.0)', 'Energinet']),
        ['Bron: Energinet (www.energidataservice.dk), CC BY 4.0']);
    expect(estimateSourceLines(['Electricity Authority (CC BY 4.0)']),
        ['Bron: Electricity Authority, CC BY 4.0']);
    expect(estimateSourceLines(['IESO']), ['Bron: IESO']);
    expect(estimateSourceLines(['Iets nieuws']), ['Bron: Iets nieuws']);
  });

  test('every language has the texts, with the numbers in them', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      for (final t in [
        S.schattingLabel,
        S.schattingUitlegTitel,
        S.schattingEigen,
        S.schattingMethodeNu,
        S.schattingMethodeVooruit,
        S.schattingNietTeMeten,
        S.schattingNiet,
        S.schattingNietBeschikbaar,
      ]) {
        expect(t.trim(), isNotEmpty, reason: '$lang');
      }
      expect(S.schattingFout('0,7'), contains('0,7'), reason: '$lang');
      expect(S.schattingTop3(8), contains('8'), reason: '$lang');
      expect(S.schattingBand(8), contains('8'), reason: '$lang');
      expect(S.schattingGemetenOp('DK1'), contains('DK1'), reason: '$lang');
      expect(S.schattingBijgewerkt('X'), contains('X'), reason: '$lang');
      if (lang != AppLanguage.nl) {
        expect(S.schattingEigen, isNot(Strings.of(AppLanguage.nl).schattingEigen),
            reason: '$lang');
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
