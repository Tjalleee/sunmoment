// New Zealand (EMI, kNzPrices), Japan (JEPX, kJepxPrices) and Ontario
// (IESO, kIesoPrices), built 22 December 2026, Ontario OFF: the zone of
// a roof, the files on each market's own clock and currency, the limits in
// yen, and the source lines "Bron: Electricity Authority", "Bron: JEPX",
// "Bron: IESO". Poland (PSE, kPlPrices), built 27 December 2026, OFF.
import 'dart:convert';

import 'package:clock/clock.dart';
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
import 'package:sunmoment/data/os_http.dart' show osHttpClient;
import 'package:sunmoment/ui/info_screens.dart' show OperatorPriceCredit;
import 'package:sunmoment/ui/today/tariff_day.dart'
    show missingHourlyPricesNote;

Settings _at(String cc, String name, double lat, double lon, String tz,
        {String? area, String? adm, bool dynamic = true}) =>
    Settings(
        country: Country.world,
        placeName: name,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeTz: tz,
        placeArea: area,
        placeAdm: adm,
        dynamicContract: dynamic,
        contract: Contract(kind: ContractKind.dynamic));

Settings _nz(String name, double lat, double lon) =>
    _at('NZ', name, lat, lon, 'Pacific/Auckland');
Settings _jp(String name, double lat, double lon, {String? area}) =>
    _at('JP', name, lat, lon, 'Asia/Tokyo', area: area);

Settings _pl() => _at('PL', 'Warszawa', 52.23, 21.01, 'Europe/Warsaw');

String _file(String zone, String day, String start, int step, String unit,
        List<double> p) =>
    jsonEncode({
      'v': 1,
      'zone': zone,
      'day': day,
      'start': start,
      'step': step,
      'unit': unit,
      'p': p,
      'src': 'test',
    });

void main() {
  setUp(() {
    priceFilesUrl = 'https://example.test';
    nzPricesEnabled = true;
    jepxPricesEnabled = true;
    iesoPricesEnabled = true;
    plPricesEnabled = true;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    priceFilesUrl = '';
    nzPricesEnabled = kNzPrices;
    jepxPricesEnabled = kJepxPrices;
    iesoPricesEnabled = kIesoPrices;
    plPricesEnabled = kPlPrices;
    usePlaceZone(null);
  });

  test('New Zealand (27 December 2026) and Japan are on, IESO and '
      'Poland are off', () {
    expect(kPlPrices, isFalse);
    expect(kNzPrices, isTrue);
    expect(kJepxPrices, isTrue);
    expect(kIesoPrices, isFalse);
  });

  test('switches off: no zone, no source line, as before', () {
    nzPricesEnabled = false;
    jepxPricesEnabled = false;
    iesoPricesEnabled = false;
    plPricesEnabled = false;
    final toronto =
        _at('CA', 'Toronto', 43.7, -79.4, 'America/Toronto', adm: 'CA-ON');
    for (final s in [
      _nz('Auckland', -36.85, 174.76),
      _jp('Tokyo', 35.7, 139.7),
      _pl(),
      toronto,
    ]) {
      expect(priceZoneFor(s), isNull, reason: s.placeName);
      expect(offersDynamicPrices(s), isFalse);
      expect(creditedPriceZone(s), isNull);
    }
  });

  group('New Zealand by island', () {
    test('North and South Island', () {
      expect(priceZoneFor(_nz('Auckland', -36.85, 174.76)), PriceZone.nzni);
      expect(priceZoneFor(_nz('New Plymouth', -39.06, 174.08)),
          PriceZone.nzni);
      // Wellington lies further south than Nelson, but on the North Island.
      expect(priceZoneFor(_nz('Wellington', -41.29, 174.78)), PriceZone.nzni);
      expect(priceZoneFor(_nz('Paraparaumu', -40.91, 175.01)),
          PriceZone.nzni);
      expect(priceZoneFor(_nz('Nelson', -41.27, 173.28)), PriceZone.nzsi);
      expect(priceZoneFor(_nz('Blenheim', -41.51, 173.95)), PriceZone.nzsi);
      expect(priceZoneFor(_nz('Christchurch', -43.53, 172.64)),
          PriceZone.nzsi);
      expect(priceZoneFor(_nz('Invercargill', -46.41, 168.35)),
          PriceZone.nzsi);
      expect(PriceZone.nzni.currency, 'NZD');
      expect(PriceZone.nzsi.creditName, 'Electricity Authority');
    });

    test('the Chatham Islands are not on the grid', () {
      final s = _at('NZ', 'Waitangi', -43.95, -176.56, 'Pacific/Chatham');
      expect(priceZoneFor(s), isNull);
    });
  });

  group('Japan by JEPX area', () {
    test('large towns by name, villages by prefecture', () {
      expect(priceZoneFor(_jp('Tokyo', 35.7, 139.7)), PriceZone.jp3);
      expect(priceZoneFor(_jp('Sapporo', 43.1, 141.3)), PriceZone.jp1);
      expect(priceZoneFor(_jp('Ōsaka', 34.8, 135.5)), PriceZone.jp6);
      expect(priceZoneFor(_jp('Fukuoka', 33.6, 130.4)), PriceZone.jp9);
      expect(priceZoneFor(_jp('Aihara', 35.60, 139.32, area: 'Kanagawa')),
          PriceZone.jp3);
      expect(priceZoneFor(_jp('Somewhere', 34.3, 133.8, area: 'Kagawa')),
          PriceZone.jp8);
      expect(PriceZone.jp3.currency, 'JPY');
      expect(PriceZone.jp3.creditName, 'JEPX');
    });

    test('split prefectures only where the side is clear', () {
      // Shizuoka: east of the Fuji River Tokyo, west Chubu, near it none.
      expect(priceZoneFor(_jp('Numazu', 35.10, 138.86, area: 'Shizuoka')),
          PriceZone.jp3);
      expect(priceZoneFor(_jp('Yaizu', 34.87, 138.32, area: 'Shizuoka')),
          PriceZone.jp4);
      expect(priceZoneFor(_jp('Fuji', 35.16, 138.68, area: 'Shizuoka')),
          isNull);
      expect(priceZoneFor(_jp('Obama', 35.50, 135.75, area: 'Fukui')),
          PriceZone.jp6);
      expect(priceZoneFor(_jp('Sabae', 35.96, 136.18, area: 'Fukui')),
          PriceZone.jp5);
      expect(priceZoneFor(_jp('Takayama', 36.14, 137.25, area: 'Gifu')),
          isNull);
    });

    test('Okinawa: not in the JEPX market', () {
      expect(priceZoneFor(_jp('Naha', 26.2, 127.7)), isNull);
      expect(priceZoneFor(_jp('Okinawa', 26.33, 127.80, area: 'Okinawa')),
          isNull);
    });
  });

  test('Ontario: one zone for the province, not Quebec', () {
    final toronto =
        _at('CA', 'Toronto', 43.7, -79.4, 'America/Toronto', adm: 'CA-ON');
    expect(priceZoneFor(toronto), PriceZone.ontario);
    expect(PriceZone.ontario.code, 'ON');
    expect(PriceZone.ontario.currency, 'CAD');
    expect(
        priceZoneFor(_at('CA', 'Montréal', 45.5, -73.6, 'America/Toronto',
            adm: 'CA-QC')),
        isNull);
  });

  group('files on each market\'s clock', () {
    test('JEPX: JST (UTC+9 all year), yen per MWh, also above 100,000', () {
      final p = DayPrices.parse(_file('JP3', '2026-12-23',
          '2026-12-22T15:00:00Z', 30, 'JPY/MWh', [
        for (var i = 0; i < 48; i++) i == 36 ? 105000.0 : 24060.0
      ]));
      expect(p.startUtc, DateTime.utc(2026, 12, 22, 15));
      expect(p.endUtc, DateTime.utc(2026, 12, 23, 15));
      expect(marketMidnightUtc(PriceMarket.jepx, DateTime(2026, 7, 1)),
          DateTime.utc(2026, 6, 30, 15));
      // Another unit, or none, is refused for these markets.
      expect(
          () => DayPrices.parse(_file('JP3', '2026-12-23',
              '2026-12-22T15:00:00Z', 30, 'EUR/MWh', List.filled(48, 1))),
          throwsFormatException);
      expect(
          () => DayPrices.parse(jsonEncode({
                'v': 1,
                'zone': 'JP3',
                'day': '2026-12-23',
                'start': '2026-12-22T15:00:00Z',
                'step': 30,
                'p': List.filled(48, 1),
              })),
          throwsFormatException);
    });

    test('IESO: Eastern Standard Time all year (05:00 UTC)', () {
      final p = DayPrices.parse(_file('ON', '2026-07-01',
          '2026-07-01T05:00:00Z', 60, 'CAD/MWh', List.filled(24, 30.5)));
      expect(p.startUtc, DateTime.utc(2026, 7, 1, 5));
      // A start on Ontario's summer clock (04:00 UTC) is refused.
      expect(
          () => DayPrices.parse(_file('ON', '2026-07-01',
              '2026-07-01T04:00:00Z', 60, 'CAD/MWh', List.filled(24, 1))),
          throwsFormatException);
    });

    test('EMI: New Zealand\'s own clock, 46 periods when summer time starts',
        () {
      final p = DayPrices.parse(_file('NZNI', '2026-12-22',
          '2026-12-21T11:00:00Z', 30, 'NZD/MWh', List.filled(48, 150)));
      expect(p.startUtc, DateTime.utc(2026, 12, 21, 11));
      final dst = DayPrices.parse(_file('NZSI', '2026-09-27',
          '2026-09-26T12:00:00Z', 30, 'NZD/MWh', List.filled(46, 90)));
      expect(dst.prices, hasLength(46));
      expect(
          () => DayPrices.parse(_file('NZSI', '2026-09-27',
              '2026-09-26T12:00:00Z', 30, 'NZD/MWh', List.filled(48, 90))),
          throwsFormatException);
      expect(marketDayOf(PriceMarket.nz, DateTime.utc(2026, 12, 21, 10, 59)),
          '2026-12-21');
      expect(marketDayOf(PriceMarket.nz, DateTime.utc(2026, 12, 21, 11)),
          '2026-12-22');
    });
  });

  group('limits in yen (spreadScale 100)', () {
    DayPrices jp(List<double> hourly) => DayPrices(
        zone: 'JP6',
        day: '2026-12-23',
        startUtc: DateTime.utc(2026, 12, 22, 15),
        step: const Duration(minutes: 30),
        prices: [for (final v in hourly) ...[v, v]]);

    test('0.4 yen per kWh apart is flat, 3 yen per kWh is not', () {
      expect(PriceMarket.jepx.spreadScale, 100);
      expect(PriceMarket.nz.spreadScale, 1);
      // 400 JPY/MWh (0.4 yen per kWh): below 0.5 yen, every hour normal.
      final flat = rankHours(
          jp([for (var h = 0; h < 24; h++) 20000.0 + (h == 12 ? 400 : 0)]));
      expect(flat.every((h) => h.rank == PriceRank.normal), isTrue);
      expect(flat.first.spreadScale, 100);
      // 3000 JPY/MWh (3 yen per kWh) apart: cheap and dear hours.
      final real = rankHours(jp(
          [for (var h = 0; h < 24; h++) h >= 10 && h < 15 ? 10490.0 : 13490.0]));
      expect(real.where((h) => h.rank == PriceRank.cheap), isNotEmpty);
      // The same numbers in EUR would long have been ranked.
      final eu = rankHours(DayPrices(
          zone: 'DE',
          day: '2026-12-23',
          startUtc: DateTime.utc(2026, 12, 22, 23),
          step: const Duration(hours: 1),
          prices: [for (var h = 0; h < 24; h++) 200.0 + (h == 12 ? 400 : 0)]));
      expect(eu.any((h) => h.rank != PriceRank.normal), isTrue);
    });

    test('priceDayFlat counts in yen too', () {
      final hours = rankHours(
          jp([for (var h = 0; h < 24; h++) 20000.0 + (h == 12 ? 400 : 0)]));
      expect(priceDayFlat(hours, day: DateTime(2026, 12, 23)), isTrue);
    });
  });

  group('the town\'s day from the market\'s files', () {
    test('Ontario in summer: the town\'s day from two EST files', () async {
      usePlaceZone('America/Toronto');
      final asked = <String>[];
      final client = MockClient((req) async {
        asked.add(req.url.path);
        if (req.url.path.endsWith('2026-06-30.json')) {
          return http.Response(
              _file('ON', '2026-06-30', '2026-06-30T05:00:00Z', 60, 'CAD/MWh',
                  [for (var h = 0; h < 24; h++) 600.0 + h]),
              200);
        }
        return http.Response(
            _file('ON', '2026-07-01', '2026-07-01T05:00:00Z', 60, 'CAD/MWh',
                [for (var h = 0; h < 24; h++) 700.0 + h]),
            200);
      });
      final p = await fetchPlaceDayPrices(PriceZone.ontario, '2026-07-01',
          client: client,
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(asked.toSet(),
          {'/prijs/v1/ON/2026-06-30.json', '/prijs/v1/ON/2026-07-01.json'});
      // 00:00 on Toronto's summer clock is 23:00 EST the day before.
      expect(placeTime(p!.startUtc), DateTime(2026, 7, 1));
      expect(p.prices.first, 623);
      expect(p.prices[1], 700);
      expect(p.prices, hasLength(24));
    });

    test('Tokyo: one JEPX file, used whole', () async {
      usePlaceZone('Asia/Tokyo');
      final asked = <String>[];
      final client = MockClient((req) async {
        asked.add(req.url.path);
        return http.Response(
            _file('JP3', '2026-12-23', '2026-12-22T15:00:00Z', 30, 'JPY/MWh',
                List.filled(48, 24060)),
            200);
      });
      final p = await fetchPlaceDayPrices(PriceZone.jp3, '2026-12-23',
          client: client,
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(asked, ['/prijs/v1/JP3/2026-12-23.json']);
      expect(p!.prices, hasLength(48));
      expect(placeTime(p.startUtc), DateTime(2026, 12, 23));
    });
  });

  test('New Zealand: the prices of a day only come on that day', () async {
    usePlaceZone('Pacific/Auckland');
    addTearDown(() {
      priceHttpClient = osHttpClient;
      debugResetUnreachedPrices();
    });
    final s = _nz('Auckland', -36.85, 174.76);
    final jp = _jp('Tokyo', 35.7, 139.7);
    final today = DateTime(2026, 12, 28), tomorrow = DateTime(2026, 12, 29);
    String todays() => missingHourlyPricesNote(s, today, isToday: true);
    // 20:00 UTC on the 27th is 09:00 NZDT on the 28th.
    await withClock(Clock.fixed(DateTime.utc(2026, 12, 27, 20)), () async {
      expect(tomorrowPricesFromHour(s), 24, reason: 'never asked for');
      expect(todays(), S.uurprijzenNzOpDeDag);
      expect(missingHourlyPricesNote(s, tomorrow, isToday: false),
          S.uurprijzenNzOpDeDag);
      // No connection this morning: then that is why.
      priceHttpClient =
          () => MockClient((r) => throw http.ClientException('x'));
      expect(await fetchHourlyDayPrices(s, '2026-12-28'), isNull);
      expect(todays(), S.uurprijzenVandaagNiet);
    });
    // After noon they should have been there.
    debugResetUnreachedPrices();
    withClock(Clock.fixed(DateTime.utc(2026, 12, 28, 1)),
        () => expect(todays(), S.uurprijzenVandaagNiet));
    // Japan as everywhere: tomorrow's come later today.
    expect(tomorrowPricesFromHour(jp), kTomorrowPricesFromHour);
    expect(missingHourlyPricesNote(jp, tomorrow, isToday: false),
        S.uurprijzenNogNiet);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.uurprijzenNzOpDeDag.trim(), isNotEmpty, reason: '$l');
    }
  });

  group('Poland (PSE, RCE)', () {
    String day(String day, String start, List<double> p) =>
        _file('PL', day, start, 15, 'PLN/MWh', p);

    test('one zone in zloty, only for Poland', () {
      expect(priceZoneFor(_pl()), PriceZone.pl);
      expect(PriceZone.pl.currency, 'PLN');
      expect(PriceZone.pl.europeanDay, isTrue);
      expect(PriceZone.pl.energinetBased, isFalse);
      expect(PriceZone.pl.market.remade, isFalse);
      expect(spreadScaleOfZone('PL'), 4);
      expect(priceZoneFor(_at('CZ', 'Praha', 50.1, 14.4, 'Europe/Prague')),
          isNull);
    });

    test('quarter hours of 23, 24 and 25 hours, nothing else', () {
      for (final (d, start, n) in [
        ('2026-12-28', '2026-12-27T23:00:00Z', 96),
        ('2026-10-25', '2026-10-24T22:00:00Z', 100),
        ('2026-03-29', '2026-03-28T23:00:00Z', 92),
      ]) {
        final p = DayPrices.parse(day(d, start, List.filled(n, 420)));
        expect(p.prices, hasLength(n));
        expect(() => DayPrices.parse(day(d, start, List.filled(n - 1, 420))),
            throwsFormatException);
      }
      expect(
          () => DayPrices.parse(_file('PL', '2026-12-28',
              '2026-12-27T23:00:00Z', 15, 'EUR/MWh', List.filled(96, 420))),
          throwsFormatException);
    });

    test('a difference of 15 zloty per MWh is no difference, 60 is', () {
      List<PriceHour> ranked(double spread) => rankHours(DayPrices.parse(day(
          '2026-12-28', '2026-12-27T23:00:00Z',
          [for (var i = 0; i < 96; i++) 400 + (i < 48 ? 0 : spread)])));
      expect(ranked(15).map((h) => h.rank).toSet(), {PriceRank.normal});
      expect(ranked(60).map((h) => h.rank), contains(PriceRank.cheap));
    });

    testWidgets('the source line has the day the prices were fetched',
        (t) async {
      usePlaceZone('Europe/Warsaw');
      Future<void> show() async {
        await t.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: Scaffold(
                body: OperatorPriceCredit(load: () async => _pl()))));
        await t.pump();
      }

      await show();
      expect(find.text('Bron: PSE S.A.'), findsOneWidget);
      final body = jsonDecode(day('2026-12-28', '2026-12-27T23:00:00Z',
          List.filled(96, 420))) as Map;
      body['made'] = '2026-12-27T13:20:00Z';
      final p = await fetchPlaceDayPrices(PriceZone.pl, '2026-12-28',
          client:
              MockClient((r) async => http.Response(jsonEncode(body), 200)),
          store: PriceFileStore.memory(),
          baseUrl: 'https://example.test');
      expect(p, isNotNull);
      await show();
      expect(
          find.text(S.prijsBronPse(S.datumMetJaar(DateTime(2026, 12, 27)))),
          findsOneWidget);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = S.prijsBronPse('X1');
        expect(line, contains('PSE S.A.'), reason: '$l');
        expect(line, contains('X1'), reason: '$l');
      }
    });
  });

  test('a JEPX or IESO copy is final, an EMI copy is a forecast', () {
    expect(PriceZone.jp1.market.remade, isFalse);
    expect(PriceZone.ontario.market.remade, isFalse);
    expect(PriceZone.nzni.market.remade, isTrue);
    expect(PriceZone.nsw1.market.remade, isTrue);
    expect(PriceZone.de.market.remade, isFalse);
  });

  testWidgets('the operator\'s own source line, only where it is used',
      (t) async {
    Future<void> show(Settings s) => t.pumpWidget(MaterialApp(
        home: Scaffold(body: OperatorPriceCredit(load: () async => s))));
    await show(_jp('Tokyo', 35.7, 139.7));
    await t.pump();
    expect(find.text('Bron: JEPX'), findsOneWidget);
    await show(_nz('Christchurch', -43.53, 172.64));
    await t.pump();
    // Legal review 23-12-2026, section 1.9: with "CC BY 4.0" and that
    // the app ranks them (modified).
    expect(
        find.text('Uurprijzen in Nieuw-Zeeland: verwachting van de '
            'Electricity Authority, CC BY 4.0. De app rangschikt ze per dag.'),
        findsOneWidget);
    await show(
        _at('CA', 'Toronto', 43.7, -79.4, 'America/Toronto', adm: 'CA-ON'));
    await t.pump();
    // Its review (E2): with the IESO's copyright notice.
    expect(find.text(S.prijsBronIeso), findsOneWidget);
    expect(S.prijsBronIeso, contains('© Independent Electricity System Operator'));
    // No dynamic contract: no line.
    await show(_jp('Tokyo', 35.7, 139.7, area: null)
      ..dynamicContract = false);
    await t.pump();
    expect(find.byKey(const ValueKey('bron_markt')), findsNothing);
    useLanguage(AppLanguage.en);
    await show(_jp('Tokyo', 35.7, 139.7));
    await t.pump();
    expect(find.text('Source: JEPX'), findsOneWidget);
  });
}
