// 24 December 2026: Energinet wrote (case EDSC0001029) that its dataset
// "Day-Ahead Prices" is not under its open licence. With kEnerginetPrices
// off (config.dart, the release state) the app has no hourly prices in
// Germany, Luxembourg, Denmark and the Norwegian and Swedish towns, no
// estimate for NL or BE, no German-price notice, never asks the CDN for
// those files, and says honestly why ("contractUurGestopt"). Japan,
// Australia and the other markets are untouched.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/german_proxy.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

Settings _at(Country c, String name, double lat, double lon,
        {String? cc, String? tz}) =>
    Settings(
        country: c,
        placeName: name,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeTz: tz,
        hasPanels: true,
        contract: const Contract(kind: ContractKind.dynamic));

final _koeln = _at(Country.de, 'Köln', 50.9, 7.0);
final _lux = _at(Country.lu, 'Luxembourg', 49.6, 6.1);
final _aarhus = _at(Country.dk, 'Aarhus', 56.2, 10.2);
final _stockholm = _at(Country.world, 'Stockholm', 59.4, 18.1,
    cc: 'SE', tz: 'Europe/Stockholm');
final _sydney = _at(Country.world, 'Sydney', -33.9, 151.2,
    cc: 'AU', tz: 'Australia/Sydney');

void main() {
  setUp(() {
    energinetPricesEnabled = false;
    priceFilesUrl = 'https://example.test';
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    priceFilesUrl = '';
  });

  test('the release has the switch off, with the six zones', () {
    expect(kEnerginetPrices, isFalse);
    expect(kEnerginetZones, {'DE', 'DK1', 'DK2', 'NO2', 'SE3', 'SE4'});
    for (final z in PriceZone.values) {
      expect(z.energinetBased,
          z.estimate || kEnerginetZones.contains(z.code),
          reason: z.code);
    }
  });

  test('no zone and no dynamic option in DE, LU, DK, SE; AU unchanged', () {
    for (final s in [_koeln, _lux, _aarhus, _stockholm]) {
      expect(priceZoneFor(s), isNull, reason: s.placeName);
      expect(offersDynamicPrices(s), isFalse, reason: s.placeName);
      expect(hasHourlyPriceSource(s), isFalse, reason: s.placeName);
      expect(energinetPricesStopped(s), isTrue, reason: s.placeName);
    }
    // The Netherlands never had Energinet's own prices: no "stopped" line.
    expect(energinetPricesStopped(_at(Country.nl, 'Utrecht', 52.1, 5.1)),
        isFalse);
    // Australia (AEMO) is another source.
    expect(energinetPricesStopped(_sydney), isFalse);
    expect(priceZoneFor(_sydney), PriceZone.nsw1);
  });

  test('switched on again, the zones come back', () {
    energinetPricesEnabled = true;
    expect(priceZoneFor(_koeln), PriceZone.de);
    expect(priceZoneFor(_aarhus), PriceZone.dk1);
    expect(priceZoneFor(_stockholm), PriceZone.se3);
    expect(energinetPricesStopped(_koeln), isFalse);
  });

  test('the CDN is never asked for an Energinet file, not even a copy',
      () async {
    var asked = 0;
    final client = MockClient((req) async {
      asked++;
      return http.Response(
          jsonEncode({
            'v': 1,
            'zone': 'DE',
            'day': '2026-12-24',
            'start': '2026-12-23T23:00:00Z',
            'step': 60,
            'p': List.filled(24, 80),
          }),
          200);
    });
    final store = PriceFileStore.memory();
    await store.write(
        'https://example.test/prijs/v1/DE/2026-12-24.json', '{"v":1}');
    for (final z in [
      PriceZone.de,
      PriceZone.dk1,
      PriceZone.dk2,
      PriceZone.no2,
      PriceZone.se3,
      PriceZone.se4,
      PriceZone.nlEstimate,
      PriceZone.beEstimate,
    ]) {
      expect(
          await fetchDayPrices(z, '2026-12-24',
              client: client, store: store, baseUrl: 'https://example.test'),
          isNull,
          reason: z.code);
    }
    expect(asked, 0);
  });

  test('no German-price notice, in Germany or next to it', () {
    germanPriceProxyEnabled = true;
    addTearDown(() => germanPriceProxyEnabled = kGermanPriceProxy);
    expect(germanNoticeApplies(_koeln), isFalse);
    expect(germanNoticeApplies(_at(Country.nl, 'Utrecht', 52.1, 5.1)),
        isFalse);
    expect(germanNoticeApplies(_at(Country.be, 'Gent', 51.05, 3.7)), isFalse);
  });

  test('a stored dynamic contract in Germany is off after loading', () async {
    final stored = _koeln..dynamicContract = true;
    SharedPreferences.setMockInitialValues(
        {'settings_v1': jsonEncode(stored.toJson())});
    final s = (await Settings.load())!;
    expect(s.dynamicContract, isFalse);
    expect(s.contract?.kind, ContractKind.dynamic);
  });

  testWidgets('the contract question says why hourly prices are gone',
      (t) async {
    var c = const Contract(kind: ContractKind.dynamic);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (context, set) => ContractFields(
                        value: c,
                        place: const TariffPlace(Country.de),
                        currency: 'EUR',
                        offersDynamic: false,
                        pricesStopped: true,
                        onChanged: (v) => set(() => c = v!)))))));
    expect(find.text(S.contractUurGestopt), findsOneWidget);
    expect(find.text(S.contractUurGeen), findsNothing);
  });

  test('every language says it, without a promise of hourly prices', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.contractUurGestopt, isNotEmpty, reason: l.name);
      expect(S.contractUurGestopt, isNot(S.contractUurGeen), reason: l.name);
    }
  });
}
