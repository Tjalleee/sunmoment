// Australia's NEM regions (AEMO NEMWEB, tool/prijzen_nem.py, kNemPrices):
// the region by state, WA and NT without prices, the file on NEM time,
// negative prices, and the source line "Bron: AEMO".
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart' show AemoCredit;

Settings _au(String name, String? adm,
        {bool dynamic = true, String tz = 'Australia/Sydney'}) =>
    Settings(
        country: Country.world,
        placeName: name,
        lat: -33.9,
        lon: 151.2,
        placeCc: 'AU',
        placeTz: tz,
        placeAdm: adm,
        dynamicContract: dynamic,
        contract: Contract(kind: ContractKind.dynamic));

/// A file of tool/prijzen_nem.py: 48 half hours from 00:00 NEM time.
String _file(String zone, String day, List<double> p,
        {String start = '2026-12-07T14:00:00Z'}) =>
    jsonEncode({
      'v': 1,
      'zone': zone,
      'day': day,
      'start': start,
      'step': 30,
      'unit': 'AUD/MWh',
      'p': p,
      'src': 'AEMO (NEMWEB)',
    });

void main() {
  setUp(() {
    priceFilesUrl = 'https://example.test';
    nemPricesEnabled = true;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    priceFilesUrl = '';
    nemPricesEnabled = kNemPrices;
  });

  test('the switch is on', () => expect(kNemPrices, isTrue));

  test('region by state; ACT with NSW1', () {
    expect(priceZoneFor(_au('Sydney', 'AU-NSW')), PriceZone.nsw1);
    expect(priceZoneFor(_au('Canberra', 'AU-ACT')), PriceZone.nsw1);
    expect(priceZoneFor(_au('Brisbane', 'AU-QLD')), PriceZone.qld1);
    expect(priceZoneFor(_au('Melbourne', 'AU-VIC')), PriceZone.vic1);
    expect(priceZoneFor(_au('Adelaide', 'AU-SA')), PriceZone.sa1);
    expect(priceZoneFor(_au('Hobart', 'AU-TAS')), PriceZone.tas1);
    // Without a stored state: looked up by the town's name.
    expect(priceZoneFor(_au('Melbourne', null)), PriceZone.vic1);
    expect(PriceZone.sa1.isNem, isTrue);
    expect(PriceZone.de.isNem, isFalse);
  });

  test('Western Australia and the Northern Territory: no prices', () {
    for (final s in [
      _au('Perth', 'AU-WA', tz: 'Australia/Perth'),
      _au('Darwin', 'AU-NT', tz: 'Australia/Darwin'),
    ]) {
      expect(priceZoneFor(s), isNull);
      expect(offersDynamicPrices(s), isFalse);
      expect(usesNemPrices(s), isFalse);
    }
  });

  test('the switch off: no Australian prices', () {
    nemPricesEnabled = false;
    expect(priceZoneFor(_au('Sydney', 'AU-NSW')), isNull);
  });

  test('a file on NEM time (UTC+10, no daylight saving) is read', () {
    final p = DayPrices.parse(_file('NSW1', '2026-12-08',
        [for (var i = 0; i < 48; i++) 40.0 - i]));
    expect(p.startUtc, DateTime.utc(2026, 12, 7, 14));
    expect(p.step, const Duration(minutes: 30));
    expect(p.endUtc, DateTime.utc(2026, 12, 8, 14));
    // Winter in Europe or not: the NEM day starts at 14:00 UTC.
    expect(nemMidnightUtc(DateTime(2026, 7, 1)), DateTime.utc(2026, 6, 30, 14));
    // A start on European time for a NEM zone is refused.
    expect(
        () => DayPrices.parse(_file('NSW1', '2026-12-08', List.filled(48, 1),
            start: '2026-12-07T23:00:00Z')),
        throwsFormatException);
    // Not a whole day.
    expect(() => DayPrices.parse(_file('NSW1', '2026-12-08', List.filled(47, 1))),
        throwsFormatException);
  });

  test('negative and cap prices: negative hours are named', () {
    final p = DayPrices.parse(_file('SA1', '2026-12-08', [
      for (var i = 0; i < 48; i++)
        i >= 22 && i < 28 ? -1000.0 : (i == 36 ? 20300.0 : 80.0)
    ]));
    final hours = rankHours(p);
    expect(hours, hasLength(24));
    final neg = hours.where((h) => h.negative).toList();
    expect(neg, hasLength(3));
    expect(neg.first.startUtc, DateTime.utc(2026, 12, 7, 14).add(const Duration(hours: 11)));
    expect(hours.firstWhere((h) => h.mean > 10000).rank, PriceRank.expensive);
  });

  test('the source line says AEMO, Energinet stays for the others', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.prijsBronAemo, contains('AEMO'), reason: l.name);
      expect(S.prijsBronAemo, isNot(contains('Energinet')), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
    expect(S.prijsBronAemo, contains('Bron: AEMO'));
    useLanguage(AppLanguage.en);
    expect(S.prijsBronAemo, contains('Source: AEMO'));
  });

  testWidgets('"Bron: AEMO" only with a dynamic contract in a NEM state',
      (t) async {
    Future<void> show(Settings s) => t.pumpWidget(MaterialApp(
        home: Scaffold(body: AemoCredit(load: () async => s))));
    await show(_au('Sydney', 'AU-NSW'));
    await t.pump();
    expect(find.byKey(const ValueKey('bron_aemo')), findsOneWidget);
    expect(find.text(S.prijsBronAemo), findsOneWidget);
    await show(_au('Sydney', 'AU-NSW', dynamic: false));
    await t.pump();
    expect(find.byKey(const ValueKey('bron_aemo')), findsNothing);
    await show(_au('Perth', 'AU-WA', tz: 'Australia/Perth'));
    await t.pump();
    expect(find.byKey(const ValueKey('bron_aemo')), findsNothing);
  });

  group('hours on the town\'s own clock (NEM time is UTC+10 all year)', () {
    // Two NEM days: 7 and 8 December 2026, price = the NEM half hour's
    // index plus 100 times the day, so each step can be traced.
    DayPrices nem(String day, DateTime start, int tag) => DayPrices(
        zone: 'NSW1',
        day: day,
        startUtc: start,
        step: const Duration(minutes: 30),
        prices: [for (var i = 0; i < 48; i++) tag * 100.0 + i]);
    final d7 = nem('2026-12-07', DateTime.utc(2026, 12, 6, 14), 7);
    final d8 = nem('2026-12-08', DateTime.utc(2026, 12, 7, 14), 8);
    tearDown(() => usePlaceZone(null));

    List<int> clockHours(DayPrices p) =>
        [for (final h in rankHours(p)) placeTime(h.startUtc).hour];

    for (final (tz, offsetMin) in [
      ('Australia/Sydney', 660), // NSW and ACT, daylight saving (UTC+11)
      ('Australia/Melbourne', 660),
      ('Australia/Hobart', 660),
      ('Australia/Adelaide', 630), // SA, daylight saving (UTC+10:30)
      ('Australia/Brisbane', 600), // QLD, no daylight saving
    ]) {
      test('$tz: the day runs from the town\'s midnight, whole hours', () {
        usePlaceZone(tz);
        final p = placeDaySlice([d8, d7], '2026-12-08')!;
        expect(p.day, '2026-12-08');
        // The town's midnight of 8 December.
        expect(p.startUtc,
            DateTime.utc(2026, 12, 8).subtract(Duration(minutes: offsetMin)));
        expect(p.prices.length, 48);
        expect(clockHours(p), [for (var h = 0; h < 24; h++) h]);
        // The first half hour is NEM time 8 December 00:00 minus the
        // offset beyond UTC+10: from the 7th's file where the town is
        // ahead of NEM time.
        final ahead = (offsetMin - 600) ~/ 30;
        expect(p.prices.first,
            ahead == 0 ? 800.0 : 700.0 + 48 - ahead);
      });
    }

    test('13:00 on the town\'s clock is 13:00 in the plan (Sydney, summer)',
        () {
      usePlaceZone('Australia/Sydney');
      // Cheap at 13:00–15:00 Sydney time = 12:00–14:00 NEM time.
      final prices = List<double>.filled(48, 100);
      for (var i = 24; i < 28; i++) {
        prices[i] = -30;
      }
      final day8 = nem('2026-12-08', DateTime.utc(2026, 12, 7, 14), 0);
      final cheap = DayPrices(
          zone: 'NSW1',
          day: '2026-12-08',
          startUtc: day8.startUtc,
          step: day8.step,
          prices: prices);
      final p = placeDaySlice([cheap, d7], '2026-12-08')!;
      final below = [
        for (final h in rankHours(p))
          if (h.mean < 0) placeTime(h.startUtc).hour
      ];
      expect(below, [13, 14]);
    });

    test('Adelaide in winter (UTC+9:30): from 00:30 NEM time, whole hours',
        () {
      usePlaceZone('Australia/Adelaide');
      final j1 = DayPrices(
          zone: 'SA1',
          day: '2026-07-01',
          startUtc: DateTime.utc(2026, 6, 30, 14),
          step: const Duration(minutes: 30),
          prices: List.filled(48, 50));
      final p = placeDaySlice([j1], '2026-07-01')!;
      expect(placeTime(p.startUtc), DateTime(2026, 7, 1, 0, 0));
      // The last half hour (23:30) is in the next NEM file, not here yet.
      expect(p.prices.length, 47);
      expect(clockHours(p), [for (var h = 0; h < 23; h++) h]);
    });

    test('without the earlier file: starts at the first whole hour', () {
      usePlaceZone('Australia/Adelaide');
      final p = placeDaySlice([d8], '2026-12-08')!;
      // NEM 00:00 is 00:30 in Adelaide; the day starts at 01:00 there.
      expect(placeTime(p.startUtc), DateTime(2026, 12, 8, 1, 0));
      expect(clockHours(p).first, 1);
    });

    test('a European zone\'s day is not cut', () {
      expect(placeDaySlice(const [], '2026-12-08'), isNull);
      expect(nemDayOf(DateTime.utc(2026, 12, 7, 13, 59)), '2026-12-07');
      expect(nemDayOf(DateTime.utc(2026, 12, 7, 14)), '2026-12-08');
    });
  
    test('fetchPlaceDayPrices asks both NEM files of the town\'s day', () async {
      usePlaceZone('Australia/Sydney');
      final asked = <String>[];
      final client = MockClient((req) async {
        asked.add(req.url.path);
        if (req.url.path.endsWith('2026-12-07.json')) {
          return http.Response(
              _file('NSW1', '2026-12-07', List.filled(48, 7),
                  start: '2026-12-06T14:00:00Z'),
              200);
        }
        return http.Response(_file('NSW1', '2026-12-08', List.filled(48, 8)), 200);
      });
      final p = await fetchPlaceDayPrices(PriceZone.nsw1, '2026-12-08',
          client: client,
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(asked.toSet(),
          {'/prijs/v1/NSW1/2026-12-07.json', '/prijs/v1/NSW1/2026-12-08.json'});
      expect(placeTime(p!.startUtc), DateTime(2026, 12, 8));
      expect(p.prices.take(2), [7, 7]);
      expect(p.prices.skip(2).toSet(), {8});
    });

    test('review 8.5.1: without the later NEM file no day of one hour',
        () async {
      usePlaceZone('Australia/Sydney');
      final client = MockClient((req) async {
        if (req.url.path.endsWith('2026-12-07.json')) {
          return http.Response(
              _file('NSW1', '2026-12-07', List.filled(48, 7),
                  start: '2026-12-06T14:00:00Z'),
              200);
        }
        return http.Response('', 404);
      });
      final p = await fetchPlaceDayPrices(PriceZone.nsw1, '2026-12-08',
          client: client,
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(p, isNull);
    });

    test('Adelaide in winter: the own NEM file is enough for the day',
        () async {
      usePlaceZone('Australia/Adelaide');
      final client = MockClient((req) async {
        if (req.url.path.endsWith('2026-07-01.json')) {
          return http.Response(
              _file('SA1', '2026-07-01', List.filled(48, 5),
                  start: '2026-06-30T14:00:00Z'),
              200);
        }
        // The next NEM day's file is not there until about 12:30.
        return http.Response('', 404);
      });
      final p = await fetchPlaceDayPrices(PriceZone.sa1, '2026-07-01',
          client: client,
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(p, isNotNull);
      expect(placeTime(p!.startUtc), DateTime(2026, 7, 1));
      expect(p.prices.length, 47);
    });

    test('review 8.8.1: an old NEM copy is asked again, an EU copy later',
        () async {
      var asked = 0;
      final client = MockClient((req) async {
        asked++;
        return http.Response('', 503);
      });
      final store = PriceFileStore.memory();
      const nemUrl = 'https://example.test/prijs/v1/NSW1/2026-12-08.json';
      await store.write(
          nemUrl, _file('NSW1', '2026-12-08', List.filled(48, 8)));
      final now = DateTime.now().toUtc();
      final fresh = await fetchDayPrices(PriceZone.nsw1, '2026-12-08',
          client: client,
          store: store,
          baseUrl: 'https://example.test',
          nowUtc: now.add(const Duration(minutes: 10)));
      expect(fresh, isNotNull);
      expect(asked, 0);
      final old = await fetchDayPrices(PriceZone.nsw1, '2026-12-08',
          client: client,
          store: store,
          baseUrl: 'https://example.test',
          nowUtc: now.add(const Duration(hours: 2)));
      // Asked again; the copy stays the fallback.
      expect(asked, 1);
      expect(old, isNotNull);
      // A European day-ahead copy: not asked again for kPriceCopyFresh
      // (stoppen, 23-12-2026), then asked; a 503 keeps the copy.
      await store.write('https://example.test/prijs/v1/DE/2026-12-08.json',
          jsonEncode({
            'v': 1,
            'zone': 'DE',
            'day': '2026-12-08',
            'start': '2026-12-07T23:00:00Z',
            'step': 60,
            'unit': 'EUR/MWh',
            'p': List.filled(24, 80),
            'src': 'test',
          }));
      final deFresh = await fetchDayPrices(PriceZone.de, '2026-12-08',
          client: client,
          store: store,
          baseUrl: 'https://example.test',
          nowUtc: now.add(const Duration(hours: 5)));
      expect(deFresh, isNotNull);
      expect(asked, 1);
      final de = await fetchDayPrices(PriceZone.de, '2026-12-08',
          client: client,
          store: store,
          baseUrl: 'https://example.test',
          nowUtc: now.add(const Duration(days: 2)));
      expect(de, isNotNull);
      expect(asked, 2);
    });
  });
}
