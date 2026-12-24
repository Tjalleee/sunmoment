// Our own ESTIMATE of the Dutch hourly price behind kPriceEstimate (OFF):
// app/tool/prijsschatting, internal notes.
// Off: the Netherlands behaves exactly as before. On: zone NL from the
// estimate folder, "geschatte prijs" in every source line, and a file
// without "schatting": true is refused (never an exchange price taken for
// an estimate, nor the other way round). kNlPrices wins when both are on.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_quality.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart'
    show NlPriceCredit, PriceEstimateCredit;

Settings _nl({bool dynamic = true, Country country = Country.nl}) => Settings(
  country: country,
  placeName: country == Country.be ? 'Gent' : 'Utrecht',
  lat: 52.1,
  lon: 5.1,
  hasPanels: true,
  dynamicContract: dynamic,
  contract: Contract(
    kind: dynamic ? ContractKind.dynamic : ContractKind.single,
  ),
);

/// A file as app/tool/prijsschatting writes it: 24 hours from 00:00 CET.
String _file({bool estimate = true, String day = '2026-12-21'}) => jsonEncode({
  'v': 1,
  'zone': 'NL',
  'day': day,
  'start': '2026-12-20T23:00:00Z',
  'step': 60,
  'unit': 'EUR/MWh',
  'p': [for (var i = 0; i < 24; i++) 80.0 - i],
  'lo': [for (var i = 0; i < 24; i++) 70.0 - i],
  'hi': [for (var i = 0; i < 24; i++) 90.0 - i],
  'src': 'Eigen schatting SunMoment (geen beursprijs)',
  if (estimate) 'schatting': true,
});

void main() {
  setUp(() {
    priceFilesUrl = 'https://example.test';
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    priceFilesUrl = '';
    priceEstimateEnabled = kPriceEstimate;
    nlPricesEnabled = kNlPrices;
  });

  test('the switch is off by default', () {
    expect(kPriceEstimate, isFalse);
    expect(priceEstimateEnabled, isFalse);
  });

  group('switch off: as before', () {
    setUp(() => priceEstimateEnabled = false);

    test('no zone, no estimate', () {
      if (kNlPrices) return;
      final s = _nl();
      expect(priceZoneFor(s), isNull);
      expect(usesPriceEstimate(s), isFalse);
    });

    testWidgets('no estimate source line', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PriceEstimateCredit(load: () async => _nl())),
        ),
      );
      await t.pump();
      expect(find.byKey(const ValueKey('bron_schatting')), findsNothing);
    });
  });

  group('switch on', () {
    setUp(() {
      priceEstimateEnabled = true;
      nlPricesEnabled = false;
      // The quality file publishes both zones (data/price_quality.dart;
      // without it no estimate: price_estimate_info_test.dart).
      const pub = ZoneQuality(published: true, method: EstimateMethod.nowcast);
      debugSetPriceQuality(const PriceQuality(zones: {'NL': pub, 'BE': pub}));
    });
    tearDown(() => debugSetPriceQuality(null));

    test('the Netherlands and Belgium get an estimate zone, nobody else', () {
      final s = _nl();
      expect(priceZoneFor(s), PriceZone.nlEstimate);
      expect(PriceZone.nlEstimate.estimate, isTrue);
      expect(PriceZone.nl.estimate, isFalse);
      expect(usesPriceEstimate(s), isTrue);
      expect(usesNlPrices(s), isFalse);
      expect(usesPriceEstimate(_nl(dynamic: false)), isFalse);
      expect(priceZoneFor(_nl(country: Country.be)), PriceZone.beEstimate);
      expect(usesPriceEstimate(_nl(country: Country.be)), isTrue);
      expect(PriceZone.beEstimate.filePath('2026-12-21'),
          'prijs/v1/schatting/BE/2026-12-21.json');
      expect(
        priceZoneFor(
          Settings(country: Country.de, placeName: 'Köln', lat: 50.9, lon: 7.0),
        ),
        PriceZone.de,
      );
      // The price history keeps the estimate apart from real NL prices.
      expect(hourlySourceCode(s), 'NL-schatting');
    });

    test('its own folder', () {
      expect(PriceZone.nlEstimate.filePath('2026-12-21'),
          'prijs/v1/schatting/NL/2026-12-21.json');
      expect(PriceZone.nl.filePath('2026-12-21'), 'prijs/v1/NL/2026-12-21.json');
    });

    test('no amounts on an hourly contract with an estimate', () {
      expect(
        noMoneyOnHourly(Country.nl, hourlyContract: true, hasHourlyPrices: true),
        isTrue,
      );
    });

    test('the real Dutch prices win when both switches are on', () {
      nlPricesEnabled = true;
      expect(priceZoneFor(_nl()), PriceZone.nl);
      expect(usesPriceEstimate(_nl()), isFalse);
    });

    test('an estimate file is read; flag parsed', () {
      final p = DayPrices.parse(_file());
      expect(p.estimate, isTrue);
      expect(p.fits(PriceZone.nlEstimate, '2026-12-21'), isTrue);
      expect(p.fits(PriceZone.nl, '2026-12-21'), isFalse);
      final real = DayPrices.parse(_file(estimate: false));
      expect(real.estimate, isFalse);
      expect(real.fits(PriceZone.nlEstimate, '2026-12-21'), isFalse);
    });

    test('fetch: the estimate folder, and a file without the flag is refused',
        () async {
      final asked = <String>[];
      Future<DayPrices?> get(String body) => fetchDayPrices(
        PriceZone.nlEstimate,
        '2026-12-21',
        client: MockClient((r) async {
          asked.add(r.url.path);
          return http.Response(body, 200);
        }),
        store: PriceFileStore.memory(),
      );
      final ok = await get(_file());
      expect(ok, isNotNull);
      expect(ok!.estimate, isTrue);
      expect(asked.last, '/prijs/v1/schatting/NL/2026-12-21.json');
      expect(await get(_file(estimate: false)), isNull);
    });

    test('an estimate is never taken for the exchange price', () async {
      final p = await fetchDayPrices(
        PriceZone.nl,
        '2026-12-21',
        client: MockClient((r) async => http.Response(_file(), 200)),
        store: PriceFileStore.memory(),
      );
      expect(p, isNull);
    });

    testWidgets('the estimate source line says "geschatte" and no exchange',
        (t) async {
      Future<void> show(Settings s) => t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(children: [
              PriceEstimateCredit(load: () async => s),
              NlPriceCredit(load: () async => s),
            ]),
          ),
        ),
      );
      await show(_nl());
      await t.pump();
      expect(find.byKey(const ValueKey('bron_schatting')), findsOneWidget);
      expect(find.byKey(const ValueKey('bron_nl')), findsNothing);
      expect(S.prijsSchattingBron, contains('Geschatte'));
      expect(S.prijsSchattingBron, contains('geen beursprijs'));
      expect(S.prijsSchattingBron, contains('Energinet'));
      expect(S.prijsSchattingBron, contains('SMARD'));
      await show(_nl(dynamic: false));
      await t.pump();
      expect(find.byKey(const ValueKey('bron_schatting')), findsNothing);
    });

    test('every language says it is an estimate and names the sources', () {
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        expect(S.prijsSchattingBron, contains('Energinet'), reason: '$lang');
        expect(S.prijsSchattingBron, contains('SMARD'), reason: '$lang');
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
