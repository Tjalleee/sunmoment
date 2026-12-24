// Finer weather, phase 1 (kFineWeather, 23 November 2026): the v3 packs of
// weer/fine_tiles.py (one series per 0.1 degree point, binary "bin1") and
// the reader's fallback v3 -> v2 -> v1. The point and pack rules and the
// small pack are checked against the SAME files the Python tests read
// (test/fixtures/weer_v3_points.json, weer_v3_p_50_0.bin).
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/brightsky.dart' show WeatherUnavailable;
import 'package:sunmoment/data/places.dart' show roundToCell;
import 'package:sunmoment/data/world_weather.dart';

void main() {
  if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export'));
    return;
  }
  final vectors = jsonDecode(
    File('test/fixtures/weer_v3_points.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final packInfo = vectors['pack'] as Map<String, dynamic>;
  final fine = File('test/fixtures/${packInfo['file']}').readAsBytesSync();
  final v1Pack = File('test/fixtures/wereldweer_p_50_0.json')
      .readAsStringSync();
  // Both fixtures: run 23 October 2026, 00 UTC. Their own morning.
  final morning = DateTime.utc(2026, 10, 23, 6);

  test('the switch is on (owner, 28 November 2026)', () {
    expect(kFineWeather, isTrue);
  });

  test('points and packs: the shared vectors (as weer/fine_tiles.py)', () {
    final cases = vectors['points'] as List;
    expect(cases.length, greaterThanOrEqualTo(15));
    for (final c in cases.cast<Map<String, dynamic>>()) {
      final lat = (c['lat'] as num).toDouble();
      final lon = (c['lon'] as num).toDouble();
      final kLat = roundToCell(lat), kLon = roundToCell(lon);
      expect(kLat, (c['kept_lat'] as num).toDouble(), reason: '$c');
      expect(kLon, (c['kept_lon'] as num).toDouble(), reason: '$c');
      expect(finePointOf(kLat, kLon), (
        c['i'] as int,
        c['j'] as int,
      ), reason: '$c');
      expect(finePackName(kLat, kLon), c['pack'], reason: '$c');
    }
  });

  test('round, not floor; floor division for the pack', () {
    expect(finePointOf(52.1, 5.1), (521, 51));
    expect(finePointOf(52.09999999, 5.0999999), (521, 51));
    expect(finePackName(49.96, 0.0), 'p_50_0');
    expect(finePackName(49.94, -0.01), 'p_40_0');
    expect(finePackName(-0.1, -0.1), 'p_-10_-10');
    // South and west of a pack border: v3 rounds, v1 and v2 floor.
    expect(finePackName(-0.04, -0.04), 'p_0_0');
    expect(packName(-0.04, -0.04), 'p_-10_-10');
    expect(finePackName(-40.04, -80.04), 'p_-40_-80');
    expect(finePackName(-40.06, -80.06), 'p_-50_-90');
    expect(finePackName(-10.0, -10.0), 'p_-10_-10');
    expect(finePackName(-10.1, 179.96), 'p_-20_180');
  });

  group('the shared pack', () {
    Map<String, dynamic> at(String point) {
      final p = point.split('_').map(int.parse).toList();
      return pickFinePoint(fine, p[0] / 10, p[1] / 10);
    }

    test('values, sources and run as the Python side wrote them', () {
      final points = (packInfo['points'] as List).cast<String>();
      final sources = (packInfo['sources'] as List).cast<int>();
      for (var k = 0; k < points.length; k++) {
        final cell = at(points[k]);
        expect(cell['src'], sources[k]);
        expect(
          DateTime.parse(cell['run'] as String),
          DateTime.parse(packInfo['run'] as String),
        );
        expect(cell['first'], cell['run']);
        expect((cell['b'] as List).length, packInfo['hours']);
      }
      for (final s in (packInfo['samples'] as List).cast<Map>()) {
        final cell = at(s['point'] as String);
        final h = s['hour'] as int;
        expect((cell['b'] as List)[h], (s['b'] as num).round(), reason: '$s');
        expect((cell['d'] as List)[h], (s['d'] as num).round(), reason: '$s');
        // t: tenths of a degree, as in v1 and v2.
        expect(
          (cell['t'] as List)[h],
          ((s['t'] as num) * 10).round(),
          reason: '$s',
        );
      }
      expect(at('521_51')['src'], FineSource.iconD2 | FineSource.iconEu);
    });

    test('packed or unpacked, the same', () {
      final raw = Uint8List.fromList(gzip.decode(fine));
      expect(pickFinePoint(raw, 52.1, 5.1), pickFinePoint(fine, 52.1, 5.1));
    });

    test('the steps the planner reads', () {
      final steps = cellStepsRun(
        at('521_51'),
        52.1,
        5.1,
        nowUtc: morning,
      ).steps;
      expect(steps, hasLength(48));
      expect(steps.first.startUtc, DateTime.utc(2026, 10, 23));
      expect(steps[2].ghi, 0);
      expect(steps[12].ghi, greaterThan(500));
      expect(steps.every((s) => s.tempKnown), isTrue);
    });

    test('a point not in the pack: the nearest within two points', () {
      // 52.3 N 5.2 E is point 523_52: 521_52 is two points away.
      expect(pickFinePoint(fine, 52.3, 5.2)['src'], FineSource.iconGlobal);
      expect(pickFinePoint(fine, 52.2, 5.3)['src'], FineSource.iconGlobal);
      expect(
        () => pickFinePoint(fine, 52.4, 5.1),
        throwsA(isA<WeatherUnavailable>()),
      );
      expect(
        () => pickFinePoint(fine, 45.0, 5.0),
        throwsA(isA<WeatherUnavailable>()),
      );
    });

    test('broken or other packs: WeatherUnavailable', () {
      final raw = Uint8List.fromList(gzip.decode(fine));
      for (final bad in [
        Uint8List(0),
        Uint8List.fromList(utf8.encode('{"v":3}')),
        Uint8List.fromList(raw.sublist(0, raw.length - 2)),
        Uint8List.fromList([...raw, 0, 0]),
        Uint8List.fromList([...raw]..[2] = 0x34), // "SM4"
        Uint8List.fromList([...raw]..[3] = 2), // format 2
        Uint8List.fromList(fine.sublist(0, fine.length ~/ 2)),
      ]) {
        expect(
          () => pickFinePoint(bad, 52.1, 5.1),
          throwsA(isA<WeatherUnavailable>()),
        );
      }
    });

    test('on another core: the same answer and the same errors', () async {
      final away = await pickFinePointInBackground(
        fine,
        52.1,
        5.1,
        force: true,
      );
      expect(away, pickFinePoint(fine, 52.1, 5.1));
      await expectLater(
        pickFinePointInBackground(Uint8List(20), 52.1, 5.1, force: true),
        throwsA(isA<WeatherUnavailable>()),
      );
    });
  });

  group('the reader with kFineWeather', () {
    setUp(() => fineWeatherEnabled = true);
    tearDown(() => fineWeatherEnabled = kFineWeather);

    WorldTileSource source(
      Future<http.Response> Function(http.Request) answer, {
      WorldPackStore? store,
      WorldPackStore? fineStore,
      DateTime? now,
    }) => WorldTileSource(
      baseUrl: 'https://weer.example.dev/',
      now: () => now ?? morning,
      store: store ?? WorldPackStore.memory(),
      fineStore: fineStore ?? WorldPackStore.memory(),
      client: MockClient(answer),
    );

    test('v3 first: one request, only the pack name, the own point', () async {
      final asked = <Uri>[];
      final fineStore = WorldPackStore.memory();
      final src = source((r) async {
        asked.add(r.url);
        return http.Response.bytes(fine, 200, headers: {'etag': '"f"'});
      }, fineStore: fineStore);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked.map((u) => '$u'), [
        'https://weer.example.dev/v3/p_50_0.bin',
      ]);
      expect(asked.single.query, isEmpty);
      expect(steps, hasLength(48));
      expect(src.lastVersion, 3);
      expect(src.lastFineSource, FineSource.iconD2 | FineSource.iconEu);
      expect(src.lastRunUtc, DateTime.utc(2026, 10, 23));
      expect(src.lastPackStale, isFalse);
      final kept = await fineStore.read();
      expect(kept!.url, 'https://weer.example.dev/v3/p_50_0.bin');
      expect(kept.place, '521_51');
      // Only the own point is kept, in the cell shape of v1 and v2.
      expect(kept.cell.keys.toSet(), {'run', 'first', 'b', 'd', 't', 'src'});
    });

    test(
      'the next time "only when changed": 304 uses the kept point',
      () async {
        final asked = <String?>[];
        final fineStore = WorldPackStore.memory();
        var changed = true;
        final src = source((r) async {
          asked.add(r.headers['If-None-Match']);
          return changed
              ? http.Response.bytes(fine, 200, headers: {'etag': '"f"'})
              : http.Response('', 304);
        }, fineStore: fineStore);
        final first = await src.forecast(latitude: 52.1, longitude: 5.1);
        changed = false;
        final again = await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(asked, [null, '"f"']);
        expect(again.map((s) => s.ghi), first.map((s) => s.ghi));
        expect(src.lastVersion, 3);
        // Another place in the same pack asks for the whole pack again.
        changed = true;
        await src.forecast(latitude: 50.0, longitude: 0.0);
        expect(asked.last, isNull);
      },
    );

    test('no v3 (404), a broken or an old v3 pack: v2, then v1', () async {
      for (final v3 in <http.Response Function()>[
        () => http.Response('Not found', 404),
        () => http.Response('{"v":3}', 200),
        () => http.Response.bytes(fine.sublist(0, 40), 200),
      ]) {
        final asked = <String>[];
        final src = source((r) async {
          asked.add(r.url.path);
          if (r.url.path.startsWith('/v3/')) return v3();
          if (r.url.path.startsWith('/v2/')) return http.Response('', 404);
          return http.Response(v1Pack, 200);
        });
        final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(asked, ['/v3/p_50_0.bin', '/v2/p_50_0.json', '/v1/p_50_0.json']);
        expect(steps, hasLength(120));
        expect(src.lastVersion, 1);
        expect(src.lastFineSource, isNull);
      }
      // Older than maxPackAge (72 h): v3 refused, v1 too, so an error.
      final src = source(
        (r) async => r.url.path.startsWith('/v3/')
            ? http.Response.bytes(fine, 200)
            : http.Response('', 404),
        now: DateTime.utc(2026, 10, 26, 1),
      );
      await expectLater(
        src.forecast(latitude: 52.1, longitude: 5.1),
        throwsA(isA<WeatherUnavailable>()),
      );
    });

    group('a v3 pack that missed an upload (older than 30 h)', () {
      // 32 hours after the fixtures' run: v3 is stale, not too old.
      final later = DateTime.utc(2026, 10, 24, 8);
      // The v1 fixture, made a day later (fresh at [later]).
      final freshV1 = v1Pack.replaceAll('2026-10-23T00:00Z', '2026-10-24T00:00Z');

      test('a fresh v2 or v1 goes first', () async {
        final asked = <String>[];
        final src = source((r) async {
          asked.add(r.url.path);
          if (r.url.path.startsWith('/v3/')) return http.Response.bytes(fine, 200);
          if (r.url.path.startsWith('/v2/')) return http.Response('', 404);
          return http.Response(freshV1, 200);
        }, now: later);
        final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(asked, ['/v3/p_50_0.bin', '/v2/p_50_0.json', '/v1/p_50_0.json']);
        expect(src.lastVersion, 1);
        expect(src.lastPackStale, isFalse);
        expect(src.lastFineSource, isNull);
        expect(src.lastRunUtc, DateTime.utc(2026, 10, 24));
        expect(steps, hasLength(120));
        expect(src.attribution, 'Deutscher Wetterdienst (DWD), ICON');
      });

      test('a v2 as stale as v3: a fresh v1 still goes first', () async {
        // Review of 4 December 2026: the loop stopped at a stale v2.
        final asked = <String>[];
        final src = source((r) async {
          asked.add(r.url.path);
          if (r.url.path.startsWith('/v3/')) return http.Response.bytes(fine, 200);
          if (r.url.path.startsWith('/v2/')) return http.Response(v1Pack, 200);
          return http.Response(freshV1, 200);
        }, now: later);
        await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(asked, ['/v3/p_50_0.bin', '/v2/p_50_0.json', '/v1/p_50_0.json']);
        expect(src.lastVersion, 1);
        expect(src.lastPackStale, isFalse);
      });

      test('a pack without a run is judged by its first hour', () async {
        // Review of 4 December 2026: no run read as never stale.
        final noRun = v1Pack.replaceFirst(RegExp(r'"run":\s*"[^"]*",?'), '');
        expect(noRun, isNot(v1Pack));
        final src = source((r) async {
          if (r.url.path.startsWith('/v3/')) return http.Response('', 404);
          if (r.url.path.startsWith('/v2/')) return http.Response('', 404);
          return http.Response(noRun, 200);
        }, now: later);
        await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(src.lastRunUtc, isNull);
        expect(src.lastPackStale, isTrue);
      });

      test('no v2 or v1, or none newer, or no network: the stale v3',
          () async {
        for (final other in <Future<http.Response> Function()>[
          () async => http.Response('', 404),
          () async => http.Response(v1Pack, 200), // the same old run
          () async => throw const SocketException('offline'),
        ]) {
          final src = source((r) async {
            if (r.url.path.startsWith('/v3/')) {
              return http.Response.bytes(fine, 200);
            }
            if (r.url.path.startsWith('/v2/')) return http.Response('', 404);
            return other();
          }, now: later);
          final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
          expect(steps, hasLength(48));
          expect(src.lastVersion, 3);
          expect(src.lastPackStale, isTrue);
          expect(src.lastFineSource, FineSource.iconD2 | FineSource.iconEu);
          expect(src.lastRunUtc, DateTime.utc(2026, 10, 23));
        }
      });
    });

    test('no network: no second wait for v2 or v1', () async {
      final asked = <String>[];
      final src = source((r) async {
        asked.add(r.url.path);
        throw const SocketException('offline');
      });
      await expectLater(
        src.forecast(latitude: 52.1, longitude: 5.1),
        throwsA(isA<SocketException>()),
      );
      expect(asked, ['/v3/p_50_0.bin']);
    });

    test('near a pack border the v3 pack is the point\'s own', () async {
      final asked = <String>[];
      final src = source((r) async {
        asked.add(r.url.path);
        return http.Response('', 404);
      });
      await expectLater(
        src.forecast(latitude: 49.96, longitude: 0.0),
        throwsA(isA<WeatherUnavailable>()),
      );
      expect(asked, ['/v3/p_50_0.bin', '/v2/p_40_0.json', '/v1/p_40_0.json']);
    });

    test('switched off: v3 is never asked', () async {
      fineWeatherEnabled = false;
      final asked = <String>[];
      final src = source((r) async {
        asked.add(r.url.path);
        return http.Response(v1Pack, 200);
      });
      await src.forecast(latitude: 52.1, longitude: 5.1);
      // (The v1 fixture at the v2 address is refused, so v1 follows.)
      expect(asked, ['/v2/p_50_0.json', '/v1/p_50_0.json']);
      expect(src.lastVersion, 1);
    });
  });
}
