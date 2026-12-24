// KNMI in the v3 packs (29 November 2026, cluster zeta): a v3 point with
// KNMI hours has flag 8 (FineSource.knmi) in the pack; the hours are in a
// file of their own, v3/k_<pack>.bin (weer/fine_tiles.py, "KNMI files").
// The pack keeps its format: an app without the KNMI switch reads it as
// before and never asks the KNMI file. The fixtures are the SAME files
// the Python tests check (weer/fine_tiles_fixture.py, knmi_harmonie_test).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/knmi_nl.dart';
import 'package:sunmoment/data/world_weather.dart';

/// A station-like base forecast (MOSMIX via Bright Sky in the app):
/// 96 hours of 100 W/m² from the fixtures' day.
class _Stations implements WeatherSource {
  @override
  String get attribution => 'Deutscher Wetterdienst (DWD) via Bright Sky';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      [
        for (var i = 0; i < 96; i++)
          WeatherStep(
              startUtc: DateTime.utc(2026, 10, 23).add(Duration(hours: i)),
              duration: const Duration(hours: 1),
              ghi: 100,
              dni: 0,
              dhi: 100,
              temperatureC: 8,
              windMs: 3)
      ];
}

void main() {
  Uint8List fixture(String name) =>
      File('test/fixtures/$name').readAsBytesSync();
  final plain = fixture('weer_v3_p_50_0.bin');
  final flagged = fixture('weer_v3_p_50_0_knmi.bin');
  final kfile = fixture('weer_v3_k_50_0.bin');
  // The fixtures' pack run is 23 October 2026, 00 UTC; KNMI's 03 UTC.
  final morning = DateTime.utc(2026, 10, 23, 6);

  setUp(() => fineWeatherEnabled = true);
  tearDown(() {
    fineWeatherEnabled = kFineWeather;
    knmiForecastNlEnabled = kKnmiForecastNl;
  });

  WorldTileSource source(List<String> asked,
          {bool kFails = false, WorldPackStore? fineStore}) =>
      WorldTileSource(
        baseUrl: 'https://weer.example.dev/',
        now: () => morning,
        store: WorldPackStore.memory(),
        fineStore: fineStore ?? WorldPackStore.memory(),
        client: MockClient((r) async {
          asked.add(r.url.path);
          if (r.url.path == '/v3/p_50_0.bin') {
            return http.Response.bytes(flagged, 200, headers: {'etag': '"f"'});
          }
          if (r.url.path == '/v3/k_50_0.bin') {
            return kFails
                ? http.Response('', 404)
                : http.Response.bytes(kfile, 200);
          }
          return http.Response('', 404);
        }),
      );

  test('the pack format is unchanged: flag 8 only, the same hours', () {
    for (final (lat, lon) in [(52.1, 5.1), (50.0, 0.0), (52.1, 5.2)]) {
      final a = pickFinePoint(plain, lat, lon);
      final b = pickFinePoint(flagged, lat, lon);
      for (final f in ['run', 'first', 'b', 'd', 't']) {
        expect(b[f], a[f], reason: '$f at $lat $lon');
      }
      expect((b['src'] as int) & ~FineSource.knmi, a['src']);
    }
    expect(pickFinePoint(flagged, 52.1, 5.1)['src'],
        FineSource.iconD2 | FineSource.iconEu | FineSource.knmi);
    // The source line ignores the KNMI flag (KNMI's hours are marked per
    // hour), so an app without KNMI says what it said before.
    expect(weatherServicesOf(pickFinePoint(flagged, 52.1, 5.1)['src'] as int),
        ['DWD']);
  });

  test('switch off: the flagged pack reads as before, no KNMI file asked',
      () async {
    knmiForecastNlEnabled = false;
    final asked = <String>[];
    final src = source(asked);
    final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
    expect(asked, ['/v3/p_50_0.bin']);
    expect(steps, hasLength(48));
    expect(src.lastKnmiSteps, isEmpty);
    expect(src.attribution, 'Deutscher Wetterdienst (DWD), ICON');
  });

  test('switch on: the KNMI file of the same pack, its hours marked',
      () async {
    knmiForecastNlEnabled = true;
    final asked = <String>[];
    final fineStore = WorldPackStore.memory();
    final src = source(asked, fineStore: fineStore);
    final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
    expect(asked, ['/v3/p_50_0.bin', '/v3/k_50_0.bin']);
    expect(steps, hasLength(48)); // the pack's own hours, unchanged
    expect(steps.any((s) => s.knmi), isFalse);
    final k = src.lastKnmiSteps;
    expect(k, hasLength(48));
    expect(k.every((s) => s.knmi), isTrue);
    expect(k.first.startUtc, DateTime.utc(2026, 10, 23, 3));
    expect(src.lastKnmiRunUtc, DateTime.utc(2026, 10, 23, 3));
    expect(k.first.temperatureC, closeTo(3.2, 0.11));
    // Kept with the point: the next time "only when changed" (304) has
    // the KNMI hours without asking the KNMI file again.
    final kept = await fineStore.read();
    expect(kept!.cell['k'], isA<Map>());
  });

  test('a missing or broken KNMI file: no KNMI, the forecast as before',
      () async {
    knmiForecastNlEnabled = true;
    final asked = <String>[];
    final src = source(asked, kFails: true);
    final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
    expect(asked, ['/v3/p_50_0.bin', '/v3/k_50_0.bin']);
    expect(steps, hasLength(48));
    expect(src.lastKnmiSteps, isEmpty);
    // A point without the flag never asks it (Utrecht's neighbour).
    asked.clear();
    await source(asked).forecast(latitude: 52.1, longitude: 5.2);
    expect(asked, ['/v3/p_50_0.bin']);
  });

  test('fineKnmiBlock: only a point marked as KNMI', () {
    final k = pickFinePoint(kfile, 52.1, 5.1);
    final block = fineKnmiBlock(k)!;
    expect(block.keys.toSet(), {'f', 'b', 'd', 't'});
    expect(DateTime.parse(block['f'] as String), DateTime.utc(2026, 10, 23, 3));
    expect(fineKnmiBlock(pickFinePoint(plain, 52.1, 5.1)), isNull);
  });

  test('KnmiNlWeatherSource splices the v3 KNMI hours', () async {
    knmiForecastNlEnabled = true;
    final asked = <String>[];
    final world = source(asked);
    final knmi = KnmiNlWeatherSource(_Stations(), world);
    final out = await knmi.forecast(latitude: 52.1, longitude: 5.1);
    expect(knmi.usedKnmi, isTrue);
    expect(out.where((s) => s.knmi), hasLength(48));
    expect(out.firstWhere((s) => s.knmi).startUtc, DateTime.utc(2026, 10, 23, 3));
    expect(knmi.attribution, startsWith('KNMI (HARMONIE-AROME) + '));
  });
}
