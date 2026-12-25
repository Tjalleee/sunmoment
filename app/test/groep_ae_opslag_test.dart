// Stores and fetched files that meet a damaged copy, a full phone or a
// clock that was set back: what came in is still used and nothing gets
// stuck.
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/core/live_reading.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('a kept weather point that is damaged', () {
    final fine = File('test/fixtures/weer_v3_p_50_0.bin').readAsBytesSync();
    final morning = DateTime.utc(2026, 10, 23, 6);

    test('is asked again in full, not "only when changed" for ever',
        () async {
      final store = WorldPackStore.memory();
      final asked = <(String, String?)>[];
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => morning,
        store: WorldPackStore.memory(),
        fineStore: store,
        client: MockClient((r) async {
          asked.add((r.url.path, r.headers['If-None-Match']));
          if (!r.url.path.startsWith('/v3/')) return http.Response('', 404);
          return r.headers['If-None-Match'] == '"f"'
              ? http.Response('', 304)
              : http.Response.bytes(fine, 200, headers: {'etag': '"f"'});
        }),
      );
      await src.forecast(latitude: 52.1, longitude: 5.1);
      final kept = (await store.read())!;
      await store.write(WorldPackMemo(
          url: kept.url,
          place: kept.place,
          etag: kept.etag,
          cell: {...kept.cell}..remove('b')));
      asked.clear();
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(steps.length, greaterThan(24));
      expect(src.lastVersion, 3);
      expect(asked.length, lessThanOrEqualTo(2));
      expect(asked.last, ('/v3/p_50_0.bin', null));
      // And the copy is whole again.
      asked.clear();
      await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked, [('/v3/p_50_0.bin', '"f"')]);
    });

    test('a kept point that is only too old is not fetched twice', () async {
      final store = WorldPackStore.memory();
      var now = morning;
      final asked = <String>[];
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => now,
        store: WorldPackStore.memory(),
        fineStore: store,
        client: MockClient((r) async {
          asked.add(r.url.path);
          if (!r.url.path.startsWith('/v3/')) return http.Response('', 404);
          return r.headers['If-None-Match'] == '"f"'
              ? http.Response('', 304)
              : http.Response.bytes(fine, 200, headers: {'etag': '"f"'});
        }),
      );
      await src.forecast(latitude: 52.1, longitude: 5.1);
      now = morning.add(const Duration(days: 5));
      asked.clear();
      await expectLater(
          src.forecast(latitude: 52.1, longitude: 5.1), throwsA(anything));
      expect(asked.where((p) => p.startsWith('/v3/')), hasLength(1));
    });
  });

  group('a line too slow for the fine weather pack', () {
    if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export'));
      return;
    }
    final v1 = _fixture('wereldweer_p_50_0.json');
    final v2 = () {
      final j = jsonDecode(v1) as Map<String, dynamic>;
      final cells = j['cells'] as Map<String, dynamic>;
      return jsonEncode({
        ...j,
        'v': 2,
        'res': 4,
        'cells': {'208_20': cells['104_10']},
      });
    }();
    WorldTileSource source(List<String> asked, String? v2Answer) =>
        WorldTileSource(
          baseUrl: 'https://weer.example.dev',
          now: () => DateTime.utc(2026, 10, 23, 6),
          timeout: const Duration(milliseconds: 200),
          store: WorldPackStore.memory(),
          fineStore: WorldPackStore.memory(),
          client: MockClient((r) async {
            asked.add(r.url.path);
            if (r.url.path.startsWith('/v3/')) {
              await Future<void>.delayed(const Duration(milliseconds: 400));
              return http.Response('', 404);
            }
            if (v2Answer != null) return http.Response(v2Answer, 200);
            throw const SocketException('gone');
          }),
        );

    test('gets the smaller pack', () async {
      final asked = <String>[];
      final src = source(asked, v2);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(steps.length, greaterThan(24));
      expect(src.lastVersion, 2);
      expect(asked, ['/v3/p_50_0.bin', '/v2/p_50_0.json']);
    });

    test('and ends there when that fails too', () async {
      final asked = <String>[];
      final src = source(asked, null);
      await expectLater(
          src.forecast(latitude: 52.1, longitude: 5.1), throwsA(anything));
      expect(asked, ['/v3/p_50_0.bin', '/v2/p_50_0.json']);
    });
  });

  group('the Danish grid tariff', () {
    const id = '5790000705689';
    final body = _fixture('prijs_net_5790000705689_2026-11-03.json');
    final realRead = DkGridStore.read, realWrite = DkGridStore.write;
    setUp(() => priceFilesUrl = 'https://example.test');
    tearDown(() {
      priceFilesUrl = '';
      priceHttpClient = _defaultClient;
      DkGridStore.read = realRead;
      DkGridStore.write = realWrite;
      DkGridStore.debugResetFailed();
    });

    test('is used when a full phone cannot keep it', () async {
      DkGridStore.write = (_) async => throw const FileSystemException('full');
      priceHttpClient = () => MockClient((_) async => http.Response(body, 200));
      expect((await DkGridStore.refresh(id))?.id, id);
    });

    test('unchanged on a full phone: the kept one stays in use', () async {
      DkGridStore.read = () async => jsonEncode({
            'url': 'https://example.test/prijs/v1/net/$id.json',
            'body': body,
            'etag': '"a"',
            'at': '2026-11-03T00:00:00Z',
          });
      DkGridStore.write = (_) async => throw const FileSystemException('full');
      var asked = 0;
      priceHttpClient = () => MockClient((_) async {
            asked++;
            return http.Response('', 304);
          });
      expect((await DkGridStore.refresh(id))?.id, id);
      expect(asked, 1);
    });

    test('a damaged copy is fetched whole again', () async {
      await DkGridStore.write(jsonEncode({
        'url': 'https://example.test/prijs/v1/net/$id.json',
        'body': body.substring(0, body.length ~/ 2),
        'etag': '"a"',
        'at': '2026-11-03T00:00:00Z',
      }));
      priceHttpClient = () => MockClient((r) async =>
          r.headers['If-None-Match'] == '"a"'
              ? http.Response('', 304)
              : http.Response(body, 200, headers: {'etag': '"a"'}));
      expect((await DkGridStore.refresh(id))?.id, id);
      expect((await DkGridStore.load())?.id, id);
    });
  });

  test('measuring goes on after the clock was set back', () {
    final h = MeasureHistory();
    final ahead = DateTime.utc(2026, 6, 1, 12);
    LiveReading at(DateTime t) =>
        LiveReading(at: t, source: 'x', pvW: 1000, gridW: -500);
    h.add(at(ahead));
    final back = ahead.subtract(const Duration(hours: 5));
    for (var i = 0; i <= 60; i++) {
      h.add(at(back.add(Duration(minutes: i))));
    }
    final sun = h.days.values.fold(0.0, (a, d) => a + d.sun);
    expect(sun, closeTo(1, 0.02));
  });

  test('the list of requests shows new ones after the clock was set back',
      () async {
    final now = DateTime.utc(2026, 6, 1, 12);
    await withClock(Clock.fixed(now.add(const Duration(days: 30))), () async {
      for (var i = 0; i < netLogSize; i++) {
        await addNetLog(NetLogEntry(
            timeUtc: now.add(Duration(days: 30, minutes: i)),
            service: NetService.weatherFiles,
            sent: NetSent.bigArea,
            status: 200));
      }
    });
    await withClock(Clock.fixed(now), () async {
      await addNetLog(NetLogEntry(
          timeUtc: now,
          service: NetService.prices,
          sent: NetSent.priceZone,
          status: 200));
      final list = await recentNetLog();
      expect(list.any((e) => e.timeUtc == now), isTrue);
    });
  });

  group('settings', () {
    Settings koeln() => Settings(
        country: Country.de,
        placeName: 'Köln',
        lat: 50.9,
        lon: 7.0,
        contract: const Contract(kind: ContractKind.dynamic));
    Future<Map<String, dynamic>> stored() async =>
        jsonDecode((await SharedPreferences.getInstance())
            .getString('settings_v1')!) as Map<String, dynamic>;

    test('saving something else keeps the answer "hourly prices"', () async {
      energinetPricesEnabled = false;
      addTearDown(() => energinetPricesEnabled = true);
      final s0 = koeln()..dynamicContract = true;
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(s0.toJson())});
      final s = (await Settings.load())!;
      expect(s.dynamicContract, isFalse);
      s.panels = 12;
      await s.save();
      expect((await stored())['dynamicContract'], isTrue);
      expect((await stored())['contractSince'], isNull);
      expect(s.contractSince, isNull);
      // Another contract chosen: the old answer goes.
      s.contract = const Contract(kind: ContractKind.single);
      await s.save();
      expect((await stored())['dynamicContract'], isNull);
      expect((await stored())['contractSince'], isNotNull);
    });

    test('one odd name in the list of appliances costs only that one', () {
      final j = koeln().toJson()..['applianceIds'] = ['washer', 5, null];
      expect(Settings.fromJson(j).applianceIds, {'washer'});
    });

    test('a new own appliance is still there after a new start', () {
      final j = koeln().toJson()..['lastCustomApplianceNo'] = 99999999;
      final s = Settings.fromJson(j);
      s.customAppliances = [
        CustomAppliance(
            id: s.newCustomApplianceId(), name: 'Pomp', watt: 800, minutes: 60)
      ];
      expect(
          Settings.fromJson(
                  jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>)
              .customAppliances,
          hasLength(1));
    });
  });
}

final _defaultClient = priceHttpClient;
