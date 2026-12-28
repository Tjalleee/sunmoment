// UURPRIJS THUIS (27 December 2026): the prices of a box in the user's own
// home. The shapes: evcc's own (docs.evcc.io/en/reference/state and
// api/rates.go), the AMS reader's own (wiki.amsleser.no/en/api/http-json).
// Not tried on a real device.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/dk_grid.dart' show kDkkPerEur;
import 'package:sunmoment/core/day_inputs.dart' show knownHourPrices;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/home_prices.dart';
import 'package:sunmoment/data/hour_prices.dart';
import 'package:sunmoment/data/own_price.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/home_price_page.dart';
import 'package:sunmoment/devices/readers/ams_reader.dart';
import 'package:sunmoment/devices/readers/evcc.dart';
import 'package:sunmoment/devices/live_service.dart' show LiveService;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/own_price_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show missingHourlyPricesNote;

import 'helpers_settings.dart';

int _sec(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

/// 21 December 2026, 15:00 in Amsterdam.
final _t0 = DateTime.utc(2026, 12, 21, 14);

DeviceConfig _box(DeviceProtocol p) => DeviceConfig(
    protocol: p, host: '192.168.1.20', label: p.brand, addedAt: '2026-12-01');

Settings _home(
        {bool on = true,
        DeviceProtocol box = DeviceProtocol.evcc,
        Country country = Country.nl,
        String? cc}) =>
    Settings(
        country: country,
        placeCc: cc,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        homePriceFrom: on ? box.code : null)
      ..dynamicContract = on
      ..devices = DevicesConfig.empty.withDevice(_box(box));

/// Quarters from [from] to [to], dearer by the hour.
HomePricePage _page(DateTime from, DateTime to, {String currency = 'EUR'}) =>
    HomePricePage(currency: currency, perKwh: {
      for (var t = from; t.isBefore(to); t = t.add(const Duration(minutes: 15)))
        _sec(t): 0.20 + 0.01 * placeTime(t).hour,
    });

/// evcc's array shape, one slot per [step].
List<Object> _slots(DateTime from, DateTime to, Duration step,
        double Function(DateTime t) price) =>
    [
      for (var t = from; t.isBefore(to); t = t.add(step))
        [_sec(t), _sec(t.add(step)), price(t)],
    ];

Map _state(List<Object>? grid, {String currency = 'EUR', double? now}) => {
      'currency': currency,
      'tariffGrid': ?now,
      'forecast': {'grid': ?grid, 'co2': const []},
      'loadpoints': const [],
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
    usePlaceZone('Europe/Amsterdam');
    deviceLinkOn = true;
    homePricesEnabled = true;
    debugHomePricesReset();
  });
  tearDown(() {
    debugHomePricesReset();
    homePricesEnabled = true;
  });

  group('evcc', () {
    final from = placeDateUtc(2026, 12, 21), to = placeDateUtc(2026, 12, 23);

    test('today: [start, end, value] in unix seconds, quarters', () {
      final p = EvccReader.parsePrices(
          _state(_slots(from, to, const Duration(minutes: 15),
              (t) => 0.2 + placeTime(t).hour / 100)),
          _t0)!;
      expect(p.currency, 'EUR');
      expect(p.perKwh, hasLength(192));
      expect(p.perKwh[_sec(placeDateUtc(2026, 12, 21, 7))], 0.27);
      expect(p.flat, isFalse);
    });

    test('with `result` around it, whole hours, a negative price', () {
      final p = EvccReader.parsePrices({
        'result': _state(_slots(from, to, const Duration(hours: 1),
            (t) => placeTime(t).hour == 13 ? -0.05 : 0.2))
      }, _t0)!;
      expect(p.perKwh, hasLength(192));
      for (var q = 0; q < 4; q++) {
        expect(p.perKwh[_sec(placeDateUtc(2026, 12, 21, 13)) + q * 900], -0.05);
      }
    });

    test('older versions: {start, end, value} with a zone; "price" too', () {
      Map slot(String a, String b, String key, double v) =>
          {'start': a, 'end': b, key: v};
      final p = EvccReader.parsePrices(
          _state([
            slot('2026-12-21T15:00:00+01:00', '2026-12-21T16:00:00+01:00',
                'value', 0.31),
            slot('2026-12-21T15:00:00Z', '2026-12-21T16:00:00Z', 'price', 0.41),
            // Without a zone: whose clock? Left out.
            slot('2026-12-21T19:00:00', '2026-12-21T20:00:00', 'value', 9),
          ]),
          _t0)!;
      expect(p.perKwh, hasLength(8));
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 21, 14))], 0.31);
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 21, 15))], 0.41);
    });

    test('an estimate is no price', () {
      final a = _sec(_t0);
      final p = EvccReader.parsePrices(
          _state([
            [a, a + 3600, 0.3],
            [a + 3600, a + 7200, 0.4, 1],
            {
              'start': '2026-12-21T17:00:00Z',
              'end': '2026-12-21T18:00:00Z',
              'value': 0.5,
              'estimate': true
            },
          ]),
          _t0)!;
      expect(p.perKwh, hasLength(4));
      expect(
          EvccReader.parsePrices(
              _state([
                [a, a + 3600, 0.3, 1]
              ], now: 0.3),
              _t0),
          isNull);
    });

    test('no price set up: null; one fixed price: flat', () {
      expect(EvccReader.parsePrices({'currency': 'EUR'}, _t0), isNull);
      expect(EvccReader.parsePrices(_state(null), _t0), isNull);
      expect(EvccReader.parsePrices(_state(const []), _t0), isNull);
      final one = EvccReader.parsePrices(_state(null, now: 0.28), _t0)!;
      expect(one.flat, isTrue);
      expect(one.perKwh, isEmpty);
      final week = EvccReader.parsePrices(
          _state([
            for (var d = 21; d < 28; d++)
              [
                _sec(placeDateUtc(2026, 12, d)),
                _sec(placeDateUtc(2026, 12, d + 1)),
                0.28
              ],
          ]),
          _t0)!;
      expect(week.flat, isTrue);
    });

    test('day and night prices, a change at half past ten', () {
      final p = EvccReader.parsePrices(
          _state([
            [_sec(from), _sec(placeDateUtc(2026, 12, 21, 7)), 0.2],
            [
              _sec(placeDateUtc(2026, 12, 21, 7)),
              _sec(placeDateUtc(2026, 12, 21, 22, 30)),
              0.3
            ],
            [_sec(placeDateUtc(2026, 12, 21, 22, 30)), _sec(to), 0.2],
          ]),
          _t0)!;
      expect(p.flat, isFalse);
      expect(p.perKwh[_sec(placeDateUtc(2026, 12, 21, 22, 15))], 0.3);
      expect(p.perKwh[_sec(placeDateUtc(2026, 12, 21, 22, 30))], 0.2);
    });

    test('slots of five minutes: their mean; half a quarter: none', () {
      final a = _sec(_t0);
      final per = quartersOf([
        (from: a, to: a + 300, value: 0.1),
        (from: a + 300, to: a + 600, value: 0.2),
        (from: a + 600, to: a + 900, value: 0.3),
        (from: a + 900, to: a + 1200, value: 0.9),
      ], _t0);
      expect(per, {a: 0.2});
      // The same slot twice counts once.
      expect(
          quartersOf([
            (from: a, to: a + 900, value: 0.1),
            (from: a, to: a + 900, value: 0.5),
          ], _t0),
          {a: 0.1});
    });

    test('the reader: the same address as the power, read only, more than '
        '64 KB', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      // The widget tests below replace the HTTP client; not here.
      final before = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = before);
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final asked = <String>[];
      server.listen((r) {
        asked.add('${r.method} ${r.uri}');
        r.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            ..._state(_slots(from, to, const Duration(minutes: 15),
                (t) => placeTime(t).hour / 100)),
            'more': 'x' * 100000,
          }))
          ..close();
      });
      final r = EvccReader('127.0.0.1', port: server.port, now: () => _t0);
      expect((await r.readPrices())!.perKwh, hasLength(192));
      expect(asked, ['GET /api/state']);
    });
  });

  group('AMS reader', () {
    Map json(List<Object?> prices, int cursor,
            {int res = 60, String cur = 'NOK'}) =>
        {
          'currency': cur,
          'source': 'EOE',
          'resolution': res,
          'direction': 'import',
          'cursor': cursor,
          'importExportPriceDifferent': false,
          'prices': prices,
        };

    test('from Central European midnight; null is no price', () {
      final p = AmsReaderReader.parsePrices(
          json([for (var i = 0; i < 24; i++) i == 3 ? null : 0.5 + i / 10], 15),
          _t0)!;
      expect(p.currency, 'NOK');
      expect(p.perKwh, hasLength(92));
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 20, 23))], 0.5);
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 21, 14))], 2.0);
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 21, 2))], isNull);
    });

    test('Central European midnight, wherever the home is', () {
      usePlaceZone('Europe/Helsinki');
      final p = AmsReaderReader.parsePrices(
          json([for (var i = 0; i < 96; i++) i / 100], 60, res: 15), _t0)!;
      expect(p.perKwh[_sec(DateTime.utc(2026, 12, 20, 23))], 0);
    });

    test('a day of 25 hours counts on', () {
      // 25 October 2026, 20:30 UTC: 22.5 hours after 22:00 UTC.
      final at = DateTime.utc(2026, 10, 25, 20, 30);
      final p = AmsReaderReader.parsePrices(
          json([for (var i = 0; i < 49; i++) i / 100], 22), at)!;
      expect(p.perKwh[_sec(DateTime.utc(2026, 10, 24, 22))], 0);
      // The next midnight is point 25.
      expect(p.perKwh[_sec(DateTime.utc(2026, 10, 25, 23))], 0.25);
      expect(p.perKwh, hasLength(49 * 4));
    });

    test('a clock that is off, or no list: not read', () {
      final prices = [for (var i = 0; i < 24; i++) i / 10];
      expect(() => AmsReaderReader.parsePrices(json(prices, 9), _t0),
          throwsA(isA<DeviceException>()));
      // Read just as the hour changed.
      expect(AmsReaderReader.parsePrices(json(prices, 14), _t0), isNotNull);
      expect(() => AmsReaderReader.parsePrices({'prices': prices}, _t0),
          throwsA(isA<DeviceException>()));
      expect(AmsReaderReader.parsePrices(json([null, null], 15), _t0), isNull);
      expect(
          AmsReaderReader.parsePrices(
                  json(List.filled(24, 1.0), 15), _t0)!
              .flat,
          isTrue);
    });

    test('404: no prices; 401: a password', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      // The widget tests below replace the HTTP client; not here.
      final before = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = before);
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      var status = 404;
      server.listen((r) {
        expect(r.uri.path, '/importprice.json');
        r.response
          ..statusCode = status
          ..close();
      });
      final r = AmsReaderReader('127.0.0.1', port: server.port);
      expect(await r.readPrices(), isNull);
      status = 401;
      await expectLater(
          r.readPrices(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)));
    });
  });

  group('the switch', () {
    test('ships on as a feature, off for the user', () {
      expect(kHomePrices, isTrue);
      final s = _home(on: false);
      expect(Settings(placeName: 'x', lat: 52, lon: 5).homePriceFrom, isNull);
      expect(homePriceSources(s), [OwnPriceSource.evcc]);
      expect(ownPriceActive(s), isFalse);
      expect(offersDynamicPrices(s), isFalse);
    });

    test('only with the box still linked, and the feature on', () {
      final s = _home();
      expect(homePriceSourceOf(s), OwnPriceSource.evcc);
      homePricesEnabled = false;
      expect(ownPriceActive(s), isFalse);
      homePricesEnabled = true;
      deviceLinkOn = false;
      expect(ownPriceActive(s), isFalse);
      deviceLinkOn = true;
      s.devices = DevicesConfig.empty;
      expect(ownPriceActive(s), isFalse);
    });

    test('settings: kept, not shared with housemates or other houses', () {
      final s = _home();
      expect(s.toJson()['homePrice'], 'evcc');
      expect(Settings.fromJson(s.toJson()).homePriceFrom, 'evcc');
      expect(_home(on: false).toJson().containsKey('homePrice'), isFalse);
    });

    test('on and off: hourly prices while on, nothing kept after', () async {
      await withClock(Clock.fixed(_t0), () async {
        final s = _home(on: false);
        final read = (
          answer: HomePriceAnswer.ok,
          page: _page(_t0, placeDateUtc(2026, 12, 23))
        );
        await homePricesOn(s, OwnPriceSource.evcc, read);
        expect(s.homePriceFrom, 'evcc');
        expect(s.dynamicContract, isTrue);
        expect((await HomePriceKept.load()).perKwh, isNotEmpty);
        await homePricesOff(s);
        expect(s.homePriceFrom, isNull);
        expect(s.dynamicContract, isFalse);
        expect((await HomePriceKept.load()).perKwh, isEmpty);
      });
    });

    test('it wins over the zone', () {
      final de = _home(country: Country.de);
      expect(hourlySourceCode(de), 'EVCC');
      expect(energinetPricesStopped(de), isFalse);
      expect(tomorrowPricesFromHour(de), 0);
      expect(de.allInHere!.currency, 'EUR');
      // What evcc gives is what counts: nothing on top.
      expect(de.allInHere!.perKwhAt(250, _t0), closeTo(0.25, 1e-9));
    });
  });

  group('kept prices', () {
    Future<void> keep(HomePricePage page,
            {OwnPriceSource source = OwnPriceSource.evcc}) =>
        homePriceKeep(source, (answer: HomePriceAnswer.ok, page: page));

    test('the plan reads them without asking the box', () async {
      await withClock(Clock.fixed(_t0), () async {
        final s = _home();
        await keep(_page(placeDateUtc(2026, 12, 21), placeDateUtc(2026, 12, 23)));
        debugHomePriceRead = (_) => fail('asked');
        final p = (await fetchHourlyDayPrices(s, '2026-12-21'))!;
        expect(p.zone, 'EVCC');
        expect(p.prices, hasLength(96));
        expect(p.prices.first, closeTo(200, 1e-9));
        expect(await fetchHourlyDayPrices(s, '2026-12-22'), isNotNull);
        expect(await fetchHourlyDayPrices(s, '2026-12-23'), isNull);
        expect(await storedHourlyDayPrices(s, '2026-12-22'), isNotNull);
        final hours = rankHours(p);
        expect(hours.first.rank, PriceRank.cheap);
        expect(hours.last.rank, PriceRank.expensive);
        await loadKnownHourPrices(s);
        expect(knownHourPrices?.source, 'EVCC');
        expect(knownHourPrices!.days['2026-12-21'], hasLength(24));
      });
    });

    test("this morning's stay when evcc tells only from now on", () async {
      await withClock(Clock.fixed(_t0), () async {
        final s = _home();
        await keep(_page(placeDateUtc(2026, 12, 21), placeDateUtc(2026, 12, 22)));
        await keep(_page(_t0, placeDateUtc(2026, 12, 23)));
        expect((await homeDayPrices(s, '2026-12-21'))!.prices, hasLength(96));
        expect((await homeDayPrices(s, '2026-12-22'))!.prices, hasLength(96));
      });
    });

    test('a slot the new list no longer has is gone', () async {
      await withClock(Clock.fixed(_t0), () async {
        await keep(_page(_t0, placeDateUtc(2026, 12, 22)));
        final next = _page(_t0, placeDateUtc(2026, 12, 22));
        final gone = _sec(_t0) + 3600;
        await keep(HomePricePage(
            currency: 'EUR', perKwh: {...next.perKwh}..remove(gone)));
        expect((await HomePriceKept.load()).perKwh.containsKey(gone), isFalse);
      });
    });

    test('another box or another currency starts anew', () async {
      await withClock(Clock.fixed(_t0), () async {
        await keep(_page(placeDateUtc(2026, 12, 21), _t0));
        await keep(_page(_t0, placeDateUtc(2026, 12, 22), currency: 'SEK'));
        final k = await HomePriceKept.load();
        expect(k.currency, 'SEK');
        expect(k.perKwh.keys.every((t) => t >= _sec(_t0)), isTrue);
        await keep(_page(_t0, placeDateUtc(2026, 12, 22), currency: 'SEK'),
            source: OwnPriceSource.ams);
        expect((await HomePriceKept.load()).source, 'AMS');
      });
    });

    test('no answer keeps what is there', () async {
      await withClock(Clock.fixed(_t0), () async {
        await keep(_page(_t0, placeDateUtc(2026, 12, 22)));
        final k = await homePriceKeep(OwnPriceSource.evcc,
            (answer: HomePriceAnswer.unreachable, page: null));
        expect(k.perKwh, isNotEmpty);
        expect(k.currency, 'EUR');
      });
    });

    test('a hole of three hours: today the stretch of this moment, tomorrow '
        'the longest', () async {
      await withClock(Clock.fixed(_t0), () async {
        final s = _home();
        final per = {
          ..._page(placeDateUtc(2026, 12, 21), placeDateUtc(2026, 12, 23)).perKwh
        };
        for (final d in [21, 22]) {
          final a = _sec(placeDateUtc(2026, 12, d, 6));
          per.removeWhere((t, _) => t >= a && t < a + 3 * 3600);
        }
        await keep(HomePricePage(currency: 'EUR', perKwh: per));
        for (final d in ['2026-12-21', '2026-12-22']) {
          final p = (await homeDayPrices(s, d))!;
          expect(placeTime(p.startUtc).hour, 9);
          expect(p.prices, hasLength(60));
        }
      });
    });

    test('the end of today only: too little to rank', () async {
      await withClock(Clock.fixed(_t0), () async {
        await keep(_page(_t0, _t0.add(const Duration(minutes: 90))));
        expect(await homeDayPrices(_home(), '2026-12-21'), isNull);
      });
    });

    test('days of 23 and 25 hours', () async {
      for (final (y, m, d, n) in [(2027, 3, 28, 92), (2026, 10, 25, 100)]) {
        final noon = placeDateUtc(y, m, d, 12);
        await withClock(Clock.fixed(noon), () async {
          await homePricesClear();
          await keep(_page(placeDateUtc(y, m, d), placeDateUtc(y, m, d + 1)));
          final p = (await homeDayPrices(_home(), isoDay(DateTime(y, m, d))))!;
          expect(p.prices, hasLength(n));
          expect(rankHours(p), hasLength(n ~/ 4));
        });
      }
    });

    test('the same price all day: no cheap hour', () async {
      await withClock(Clock.fixed(_t0), () async {
        final page = _page(placeDateUtc(2026, 12, 21), placeDateUtc(2026, 12, 22));
        await homePriceKeep(OwnPriceSource.evcc, (
          answer: HomePriceAnswer.flat,
          page: HomePricePage(
              currency: 'EUR',
              perKwh: {for (final t in page.perKwh.keys) t: 0.28},
              flat: true)
        ));
        final p = (await homeDayPrices(_home(), '2026-12-21'))!;
        expect(rankHours(p).map((h) => h.rank).toSet(), {PriceRank.normal});
      });
    });
  });

  group('currencies', () {
    Future<DayPrices?> day(Settings s, String currency, double top) =>
        withClock(Clock.fixed(_t0), () async {
          await homePricesClear();
          final a = placeDateUtc(2026, 12, 21);
          await homePriceKeep(OwnPriceSource.evcc, (
            answer: HomePriceAnswer.ok,
            page: HomePricePage(currency: currency, perKwh: {
              for (var i = 0; i < 96; i++)
                _sec(a) + i * 900: i < 48 ? 1.0 : 1.0 + top,
            })
          ));
          return homeDayPrices(s, '2026-12-21');
        });

    test('kroner stay kroner: 0.04 kr. is no difference, 0.06 is', () async {
      final s = _home(country: Country.world, cc: 'SE');
      expect(s.currency, 'SEK');
      final same = (await day(s, 'SEK', 0.04))!;
      expect(same.zone, 'EVCC-SEK');
      expect(same.prices.first, 1000);
      expect(rankHours(same).map((h) => h.rank).toSet(), {PriceRank.normal});
      final differs = rankHours((await day(s, 'SEK', 0.06))!);
      expect(differs.first.rank, PriceRank.cheap);
      expect(differs.first.spreadScale, 10);
      expect(s.allInHere!.perKwhAt(1000, _t0), closeTo(1, 1e-9));
    });

    test('Danish kroner at the peg', () async {
      final s = _home(country: Country.dk);
      final p = (await day(s, 'DKK', 1))!;
      expect(p.zone, 'EVCC');
      expect(p.prices.first, closeTo(1000 / kDkkPerEur, 1e-9));
      expect(s.allInHere!.perKwhAt(p.prices.first, _t0), closeTo(1, 1e-9));
    });

    test('another currency than here, or one without limits: no plan on it',
        () async {
      expect(await day(_home(), 'SEK', 1), isNull);
      expect(await day(_home(), 'XAF', 1), isNull);
      expect(ownPriceUnit('XAF'), isNull);
      expect(ownPriceFormula('XAF'), isNull);
    });

    test('the zone codes and their limits', () {
      expect(spreadScaleOfZone('EVCC'), 1);
      expect(spreadScaleOfZone('AMS-NOK'), 10);
      expect(spreadScaleOfZone('TIBBER-SEK'), 10);
      expect(spreadScaleOfZone('JP3'), 100);
      expect(spreadScaleOfZone('DE'), 1);
      for (final e in kOwnPriceScale.entries) {
        expect(spreadScaleOfZone(ownPriceZone(OwnPriceSource.ams, e.key)),
            e.value,
            reason: e.key);
      }
    });
  });

  group('asking again', () {
    test('today and tomorrow here: after an hour; tomorrow missing: after '
        'ten minutes; no answer: after two', () async {
      var asked = 0;
      var until = placeDateUtc(2026, 12, 22);
      Exception? fault;
      debugHomePriceRead = (_) async {
        asked++;
        if (fault case final f?) throw f;
        return _page(placeDateUtc(2026, 12, 21), until);
      };
      final s = _home();
      Future<int> at(Duration d) async {
        await withClock(Clock.fixed(_t0.add(d)), () => homePricesRefresh(s));
        return asked;
      }

      expect(await at(Duration.zero), 1);
      expect(await at(const Duration(minutes: 9)), 1);
      until = placeDateUtc(2026, 12, 23);
      expect(await at(const Duration(minutes: 11)), 2);
      expect(await at(const Duration(minutes: 60)), 2);
      fault = const DeviceException(DeviceFault.unreachable);
      expect(await at(const Duration(minutes: 72)), 3);
      expect(await at(const Duration(minutes: 73)), 3);
      expect(await at(const Duration(minutes: 75)), 4);
      // The prices are still there.
      expect(
          await withClock(Clock.fixed(_t0), () => homeDayPrices(s, '2026-12-22')),
          isNotNull);
    });

    test('off: never; two at once: one question', () async {
      var asked = 0;
      final gate = Completer<HomePricePage?>();
      debugHomePriceRead = (_) {
        asked++;
        return gate.future;
      };
      await homePricesRefresh(_home(on: false));
      expect(asked, 0);
      final s = _home();
      final a = homePricesRefresh(s), b = homePricesRefresh(s);
      gate.complete(null);
      await Future.wait([a, b]);
      expect(asked, 1);
    });

    test('an absurd price is not read', () async {
      debugHomePriceRead = (_) async =>
          HomePricePage(currency: 'EUR', perKwh: {_sec(_t0): 5000});
      expect((await homePriceAsk(_home(), OwnPriceSource.evcc)).answer,
          HomePriceAnswer.unreadable);
    });
  });

  test('the note where prices are missing says how to get them', () {
    final s = _home();
    final day = DateTime(2026, 12, 22);
    expect(missingHourlyPricesNote(s, day, isToday: false),
        S.zinnen(S.uurprijzenNogNiet, S.thuisPrijsOpen));
    expect(missingHourlyPricesNote(s, day, isToday: true),
        S.zinnen(S.thuisPrijsDagNiet, S.thuisPrijsOpen));
  });

  group('the screen', () {
    Future<Settings> open(WidgetTester t, Settings s) async {
      await t.pumpWidget(MaterialApp(
          home: OwnPriceScreen(settings: s, save: () async {})));
      await t.pumpAndSettle();
      return s;
    }

    Finder key(String k) => find.byKey(ValueKey(k));
    // The app's clock follows package:clock; the screen test runs on now.
    HomePricePage now({String currency = 'EUR', int days = 1}) {
      final n = placeNow();
      return _page(placeDateUtc(n.year, n.month, n.day),
          placeDateUtc(n.year, n.month, n.day + days),
          currency: currency);
    }

    testWidgets('prices: the switch, off; on: used, and tomorrow named',
        (t) async {
      debugHomePriceRead = (_) async => now();
      final s = await open(t, _home(on: false));
      expect(key('thuis_prijs_aan_evcc'), findsOneWidget);
      expect(s.homePriceFrom, isNull);
      expect(find.text(S.thuisPrijsUitleg('evcc')), findsOneWidget);
      expect(key('eigen_prijs_inloggen'), findsNothing);
      expect(
          find.text(S.zinnen(S.eigenPrijsBekendVandaag, S.thuisPrijsOpen)),
          findsOneWidget);
      await t.tap(find.text(S.thuisPrijsSchakelaar('evcc')));
      await t.pumpAndSettle();
      expect(s.homePriceFrom, 'evcc');
      expect(ownPriceActive(s), isTrue);
      await t.tap(find.text(S.thuisPrijsSchakelaar('evcc')));
      await t.pumpAndSettle();
      expect(s.homePriceFrom, isNull);
    });

    testWidgets('nothing to plan with: why, and no switch', (t) async {
      final cases = <(Future<HomePricePage?> Function(), String)>[
        (() async => null, S.thuisPrijsGeen('evcc')),
        (
          () async =>
              const HomePricePage(currency: 'EUR', perKwh: {}, flat: true),
          S.thuisPrijsVast('evcc')
        ),
        (
          () async => now(currency: 'SEK'),
          S.thuisPrijsMuntAnders('evcc', 'SEK', 'EUR')
        ),
        (
          () async => now(currency: 'XAF'),
          S.thuisPrijsMuntNiet('evcc', 'XAF')
        ),
        (
          () async => throw const DeviceException(DeviceFault.unreachable),
          S.thuisPrijsBereik('evcc')
        ),
        (
          () async => throw const DeviceException(DeviceFault.expired),
          S.thuisPrijsWachtwoord('evcc')
        ),
      ];
      for (final (read, text) in cases) {
        await t.pumpWidget(const SizedBox());
        debugHomePriceRead = (_) => read();
        await open(t, _home(on: false));
        expect(find.text(text), findsOneWidget);
        expect(key('thuis_prijs_aan_evcc'), findsNothing);
        expect(key('thuis_prijs_opnieuw'), findsOneWidget);
      }
    });

    testWidgets('on and away from home: the switch stays, to turn it off',
        (t) async {
      debugHomePriceRead = (_) async =>
          throw const DeviceException(DeviceFault.unreachable);
      await open(t, _home());
      expect(key('thuis_prijs_aan_evcc'), findsOneWidget);
      expect(find.text(S.thuisPrijsBereik('evcc')), findsOneWidget);
    });

    testWidgets('the way to it: in Settings and under the linked evcc',
        (t) async {
      t.view.physicalSize = const Size(1000, 8000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      debugHomePriceRead = (_) async => now();
      await t.pumpWidget(MaterialApp(
          home: SettingsScreen(settings: _home(on: false))));
      await t.pumpAndSettle();
      await openPart(t, 'groep_contract');
      await t.pumpAndSettle();
      expect(
          find.descendant(
              of: key('instellingen_eigen_prijs'),
              matching: find.text(S.thuisPrijsNiet('evcc'))),
          findsOneWidget);

      Future<void> devices(Settings s) async {
        await t.pumpWidget(MaterialApp(
            home: DevicesScreen(
                key: UniqueKey(),
                s: s,
                edit: (c) => c(),
                discover: () async => const [],
                reader: (_) => null,
                live: LiveService(readers: (_) => null))));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
      }

      final s = _home();
      await devices(s);
      expect(
          find.descendant(
              of: key('koppel_eigen_prijs'),
              matching: find.text(S.thuisPrijsBron('evcc'))),
          findsOneWidget);
      // Unlinked: the plan no longer uses its prices, and will not by
      // itself when it is linked again.
      await t.tap(key('ontkoppel_192.168.1.20'));
      await t.pumpAndSettle();
      await t.tap(key('ontkoppel_ja'));
      await t.pumpAndSettle();
      expect(s.homePriceFrom, isNull);
      expect(s.dynamicContract, isFalse);
      expect(key('koppel_eigen_prijs'), findsNothing);
    });
  });
}
