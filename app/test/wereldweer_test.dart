// World weather from SunMoment's own files (weer/icon_tiles.py) and the
// fallback between the two sources.
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/world_weather.dart';

class _Fixed implements WeatherSource {
  final List<WeatherStep>? steps;
  int calls = 0;
  _Fixed(this.steps);
  @override
  String get attribution => 'fixed';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    calls++;
    if (steps == null) throw WeatherUnavailable('none');
    return steps!;
  }
}

WeatherStep step(int h, {bool estimated = false}) => WeatherStep(
      startUtc: DateTime.utc(2026, 10, 23, h),
      duration: const Duration(hours: 1),
      ghi: h >= 8 && h <= 15 ? 300 : 0,
      dni: 0,
      dhi: 100,
      temperatureC: 12,
      windMs: 2,
      estimated: estimated,
    );

void main() {
  if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export'));
    return;
  }
  // These are the v1 and v2 packs; v3 (kFineWeather, on since 28 November
  // 2026) has its own tests (fijn_weer_v3_test.dart), and falls back to
  // exactly this.
  setUp(() => fineWeatherEnabled = false);
  tearDown(() => fineWeatherEnabled = kFineWeather);
  final pack = File('test/fixtures/wereldweer_p_50_0.json').readAsStringSync();
  // The fixture's run: 23 October 2026, 00 UTC. Its own morning.
  final packMorning = DateTime.utc(2026, 10, 23, 6);
  DateTime packClock() => packMorning;

  test('cells and packs', () {
    expect(cellOf(52.1, 5.1), (104, 10));
    expect(packName(52.1, 5.1), 'p_50_0');
    expect(packName(-33.9, 151.2), 'p_-40_150');
    expect(packName(40.7, -74.0), 'p_40_-80');
    expect(cellOf(-0.1, -0.1), (-1, -1));
  });

  test('a real pack becomes hourly steps', () {
    final steps = parseWorldPack(pack, 52.1, 5.1, nowUtc: packMorning);
    expect(steps.length, 120);
    expect(steps.first.startUtc, DateTime.utc(2026, 10, 23));
    expect(steps.every((s) => !s.estimated), isTrue);
    // Night is dark, the day is not, and the light is in daytime hours.
    final day = steps.take(24).toList();
    expect(day[2].ghi, 0);
    final peak = day.reduce((a, b) => a.ghi > b.ghi ? a : b);
    expect(peak.startUtc.hour, inInclusiveRange(9, 13));
    for (final s in steps) {
      expect(s.ghi, greaterThanOrEqualTo(0));
      expect(s.dni, lessThanOrEqualTo(1100));
      expect(s.dhi, lessThanOrEqualTo(s.ghi + 0.001));
    }
  });

  test('a missing cell takes the nearest one in the pack', () {
    // Cell 105_12; the pack holds 104_10 and 104_11.
    final steps = parseWorldPack(pack, 52.9, 6.4, nowUtc: packMorning);
    expect(steps, hasLength(120));
    // Review 6, §19.5: more than two cells away is another place's weather.
    expect(() => parseWorldPack(pack, 52.9, 9.9, nowUtc: packMorning),
        throwsA(isA<WeatherUnavailable>()));
  });

  test('only the pack name leaves the phone', () async {
    final asked = <Uri>[];
    final src = WorldTileSource(
      baseUrl: 'https://weer.example.dev/',
      now: packClock,
      store: WorldPackStore.memory(),
      client: MockClient((r) async {
        asked.add(r.url);
        return http.Response(pack, 200);
      }),
    );
    await src.forecast(latitude: 52.1, longitude: 5.1);
    // v2 first; this server has only a v1 pack there, so v1 next.
    expect(asked.map((u) => '$u'), [
      'https://weer.example.dev/v2/p_50_0.json',
      'https://weer.example.dev/v1/p_50_0.json',
    ]);
    expect(asked.every((u) => u.query.isEmpty), isTrue);
  });

  test('a pack from a stopped upload is not shown as new', () {
    // Three days and a bit after the run: refused (review 6, §19.2: the
    // limit is 72 hours, was 48).
    expect(
        () => parseWorldPack(pack, 52.1, 5.1,
            nowUtc: DateTime.utc(2026, 10, 26, 1)),
        throwsA(isA<WeatherUnavailable>()));
    // Two days and a bit: still used (as an old forecast).
    expect(
        parseWorldPack(pack, 52.1, 5.1, nowUtc: DateTime.utc(2026, 10, 25, 1)),
        hasLength(120));
    // A day after the run: still fine.
    expect(
        parseWorldPack(pack, 52.1, 5.1, nowUtc: DateTime.utc(2026, 10, 24)),
        hasLength(120));
  });

  test('without a link the world source is off', () async {
    final src = WorldTileSource(baseUrl: '');
    expect(src.enabled, isFalse);
    expect(() => src.forecast(latitude: 1, longitude: 1),
        throwsA(isA<WeatherUnavailable>()));
  });


  group('v2: quarter-degree cells (8 November 2026)', () {
    // A v2 pack made from the v1 fixture: every cell gets the fixture's
    // hours, with its own number as the light at 10 UTC, so the test sees
    // which cell was picked.
    final base = (jsonDecode(pack) as Map)['cells']['104_10'] as Map;
    String v2Pack(List<String> keys, {String run = '2026-10-23T00:00Z'}) {
      final cells = <String, Object>{};
      for (var n = 0; n < keys.length; n++) {
        cells[keys[n]] = {
          'b': [...(base['b'] as List)]..[10] = 100 + n,
          'd': base['d'],
          't': base['t'],
        };
      }
      return jsonEncode({
        'v': 2,
        'res': 4,
        'run': run,
        'first': run,
        'hours': 120,
        'cells': cells,
      });
    }

    double light10(List<WeatherStep> steps) => steps[10].ghi - steps[10].dhi;

    test('quarter-degree cells, also south and west of zero', () {
      expect(cellOf(52.1, 5.1, 4), (208, 20));
      expect(cellOf(52.25, 5.25, 4), (209, 21));
      expect(cellOf(52.2499, 5.2499, 4), (208, 20));
      expect(cellOf(-0.01, -0.01, 4), (-1, -1));
      expect(cellOf(-0.25, -0.25, 4), (-1, -1));
      expect(cellOf(-0.2501, -0.2501, 4), (-2, -2));
      expect(cellOf(-33.9, 151.2, 4), (-136, 604));
      // The pack does not depend on the cell size.
      expect(packName(-0.01, -0.01), 'p_-10_-10');
      expect(packName(59.99, -0.01), 'p_50_-10');
      expect(packName(60.0, 0.0), 'p_60_0');
    });

    test('a v2 pack: the own quarter-degree cell of the place', () {
      final body = v2Pack(['208_20', '209_20', '208_21', '209_21']);
      double at(double lat, double lon) =>
          light10(parseWorldPack(body, lat, lon, nowUtc: packMorning));
      expect(at(52.1, 5.1), 100);
      expect(at(52.25, 5.1), 101);
      expect(at(52.2499, 5.25), 102);
      expect(at(52.4, 5.4), 103);
    });

    test('a v2 pack south and west of zero', () {
      final body = v2Pack(['-1_-1', '-2_-1', '-1_-2', '-2_-2']);
      double at(double lat, double lon) =>
          light10(parseWorldPack(body, lat, lon, nowUtc: packMorning));
      expect(at(-0.01, -0.01), 100);
      expect(at(-0.25, -0.25), 100);
      expect(at(-0.26, -0.1), 101);
      expect(at(-0.1, -0.26), 102);
      expect(at(-0.5, -0.5), 103);
      // Missing cell: the nearest one (-2_-2 for -0.6, -0.6 = cell -3_-3).
      expect(at(-0.6, -0.6), 103);
    });

    test('a pack of another version is refused where v2 is asked', () {
      expect(
          () => pickWorldCell(pack, 52.1, 5.1,
              version: worldPackVersions.first),
          throwsA(isA<WeatherUnavailable>()));
      final noRes = jsonEncode((jsonDecode(v2Pack(['208_20'])) as Map)
        ..remove('res'));
      expect(() => pickWorldCell(noRes, 52.1, 5.1),
          throwsA(isA<WeatherUnavailable>()));
      expect(
          () => pickWorldCell(v2Pack(['208_20']), 52.1, 5.1,
              version: worldPackVersions.last),
          throwsA(isA<WeatherUnavailable>()));
    });

    WorldTileSource source(
            Future<http.Response> Function(http.Request) answer,
            {WorldPackStore? store}) =>
        WorldTileSource(
            baseUrl: 'https://weer.example.dev',
            now: packClock,
            store: store ?? WorldPackStore.memory(),
            client: MockClient(answer));

    test('v2 first: one request, the quarter-degree cell', () async {
      final asked = <String>[];
      final store = WorldPackStore.memory();
      final src = source((r) async {
        asked.add(r.url.path);
        return http.Response(v2Pack(['208_20', '209_20']), 200,
            headers: {'etag': '"a"'});
      }, store: store);
      final steps = await src.forecast(latitude: 52.3, longitude: 5.1);
      expect(asked, ['/v2/p_50_0.json']);
      expect(light10(steps), 101);
      expect(src.lastRunUtc, DateTime.utc(2026, 10, 23));
      final kept = await store.read();
      expect(kept!.url, 'https://weer.example.dev/v2/p_50_0.json');
      expect(kept.place, '209_20');
    });

    test('no v2 yet (404): the v1 pack', () async {
      final asked = <String>[];
      final src = source((r) async {
        asked.add(r.url.path);
        return r.url.path.startsWith('/v2/')
            ? http.Response('Not found', 404)
            : http.Response(pack, 200);
      });
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked, ['/v2/p_50_0.json', '/v1/p_50_0.json']);
      expect(steps, hasLength(120));
    });

    test('an old or unknown v2 pack: the v1 pack', () async {
      for (final v2 in [
        v2Pack(['208_20'], run: '2026-10-20T00:00Z'),
        '{"v":3}',
        'not json',
      ]) {
        final asked = <String>[];
        final src = source((r) async {
          asked.add(r.url.path);
          return http.Response(
              r.url.path.startsWith('/v2/') ? v2 : pack, 200);
        });
        expect(await src.forecast(latitude: 52.1, longitude: 5.1),
            hasLength(120));
        expect(asked.last, '/v1/p_50_0.json');
      }
    });

    test('both missing: an error, as before', () async {
      final src = source((_) async => http.Response('', 404));
      expect(() => src.forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<WeatherUnavailable>()));
    });

    test('no network: no second wait for v1', () async {
      final asked = <String>[];
      final src = source((r) async {
        asked.add(r.url.path);
        throw const SocketException('offline');
      });
      await expectLater(src.forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<SocketException>()));
      expect(asked, ['/v2/p_50_0.json']);
    });

    test('a kept v1 pack never answers for v2', () async {
      final store = WorldPackStore.memory();
      var v2There = false;
      final asked = <(String, String?)>[];
      final src = source((r) async {
        asked.add((r.url.path, r.headers['If-None-Match']));
        if (r.url.path.startsWith('/v2/')) {
          return v2There
              ? http.Response(v2Pack(['208_20']), 200,
                  headers: {'etag': '"b"'})
              : http.Response('', 404);
        }
        return http.Response(pack, 200, headers: {'etag': '"a"'});
      }, store: store);
      await src.forecast(latitude: 52.1, longitude: 5.1);
      expect((await store.read())!.place, '104_10');
      v2There = true;
      await src.forecast(latitude: 52.1, longitude: 5.1);
      // v2 asked in full (no validator of the v1 pack), v1 not at all.
      expect(asked.last, ('/v2/p_50_0.json', null));
      final kept = await store.read();
      expect(kept!.url, endsWith('/v2/p_50_0.json'));
      expect(kept.place, '208_20');
      // And the next time v2 is asked "only when changed".
      await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked.last, ('/v2/p_50_0.json', '"b"'));
    });
  });

  group('fallback', () {
    final good = [for (var h = 0; h < 24; h++) step(h)];
    final clouds = [for (var h = 0; h < 24; h++) step(h, estimated: true)];

    test('the second source when the first fails', () async {
      final a = _Fixed(null), b = _Fixed(good);
      final src = FallbackWeatherSource(a, b);
      expect(await src.forecast(latitude: 1, longitude: 1), good);
      expect(src.attribution, 'fixed');
    });

    test('a station with clouds only gives way to the model', () async {
      final world = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: packClock,
        client: MockClient((_) async => http.Response(pack, 200)),
      );
      final src = FallbackWeatherSource(_Fixed(clouds), world);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(steps.length, 120);
      expect(src.attribution, contains('ICON'));
    });

    test('clouds only is kept when the model is down too', () async {
      final world = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        client: MockClient((_) async => http.Response('', 503)),
      );
      final src = FallbackWeatherSource(_Fixed(clouds), world);
      expect(await src.forecast(latitude: 1, longitude: 1), clouds);
    });

    test('both down: an error, as before', () async {
      final src = FallbackWeatherSource(_Fixed(null), _Fixed(null));
      expect(() => src.forecast(latitude: 1, longitude: 1),
          throwsA(isA<WeatherUnavailable>()));
    });
  });
}
