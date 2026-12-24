// Review 6, §19.5 (round 3): weather read from the net has limits. A number
// that cannot be right makes the source unusable, so the caller takes the
// other source or the cache, instead of showing "14 kW from your roof".
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/world_weather.dart';

String pack({
  int hours = 48,
  num b = 100,
  num d = 50,
  num t = 100,
  String cell = '208_20',
}) =>
    jsonEncode({
      'v': 2,
      'res': 4,
      'run': '2026-11-08T00:00Z',
      'first': '2026-11-08T00:00Z',
      'hours': hours,
      'cells': {
        cell: {
          'b': List.filled(hours, 100)..[hours ~/ 2] = b.toInt(),
          'd': List.filled(hours, d),
          't': List.filled(hours, t),
        }
      }
    });

String sky(Map<String, dynamic> one) => jsonEncode({
      'weather': [
        for (var h = 0; h < 30; h++)
          {
            'timestamp': DateTime.utc(2026, 11, 8, 6)
                .add(Duration(hours: h))
                .toIso8601String(),
            'solar': 0.1,
            'temperature': 8.0,
            'wind_speed': 10,
            if (h == 12) ...one,
          }
      ]
    });

void main() {
  final now = DateTime.utc(2026, 11, 8, 6);
  // Utrecht: quarter-degree cell 208_20.
  List parse(String body, {double lat = 52.09, double lon = 5.12}) =>
      parseWorldPack(body, lat, lon, nowUtc: now);

  test('a sane pack is read', () {
    expect(parse(pack()), hasLength(48));
  });

  test('sunlight above 1400 W/m2 makes the pack unusable', () {
    expect(() => parse(pack(b: 14000)), throwsA(isA<WeatherUnavailable>()));
    // Each part fine, the sum not.
    expect(() => parse(pack(b: 800, d: 700)),
        throwsA(isA<WeatherUnavailable>()));
    expect(() => parse(pack(b: -50)), throwsA(isA<WeatherUnavailable>()));
  });

  test('a temperature outside -70..60 makes the pack unusable', () {
    expect(() => parse(pack(t: 2831)), throwsA(isA<WeatherUnavailable>()));
    expect(() => parse(pack(t: -710)), throwsA(isA<WeatherUnavailable>()));
    expect(parse(pack(t: -400)), hasLength(48));
  });

  test('less than 24 hours of steps is unusable', () {
    expect(() => parse(pack(hours: 23)), throwsA(isA<WeatherUnavailable>()));
    expect(parse(pack(hours: 24)), hasLength(24));
  });

  test('the nearest cell may be two cells away, not more', () {
    // Own cell 208_20 is missing.
    expect(parse(pack(cell: '210_22')), hasLength(48));
    expect(() => parse(pack(cell: '211_20')),
        throwsA(isA<WeatherUnavailable>()));
    expect(() => parse(pack(cell: '208_17')),
        throwsA(isA<WeatherUnavailable>()));
  });

  test('Bright Sky: impossible sunlight or temperature is refused', () {
    expect(parseBrightSky(sky({}), 52.09, 5.12), hasLength(30));
    expect(() => parseBrightSky(sky({'solar': 14.0}), 52.09, 5.12),
        throwsA(isA<WeatherUnavailable>()));
    expect(() => parseBrightSky(sky({'temperature': 283.0}), 52.09, 5.12),
        throwsA(isA<WeatherUnavailable>()));
    // Missing values stay allowed (estimated from the clouds, 12 °C).
    expect(
        parseBrightSky(
            sky({'solar': null, 'temperature': null, 'cloud_cover': 50}),
            52.09,
            5.12),
        hasLength(30));
  });
}
