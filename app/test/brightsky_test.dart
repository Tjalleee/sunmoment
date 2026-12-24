import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/data/brightsky.dart';

void main() {
  test('parses a real Bright Sky response (dwd units)', () {
    final body = File('test/fixtures/brightsky_sample.json').readAsStringSync();
    final steps = parseBrightSky(body, 52.1, 5.1);
    expect(steps.length, greaterThan(20));

    // Known record: timestamp 2026-10-13 12:00 UTC, solar 0.136 kWh/m²,
    // wind 16.7 km/h. Per Bright Sky docs that value covers the PREVIOUS
    // hour, so our step starts at 11:00.
    final s = steps.firstWhere(
        (s) => s.startUtc == DateTime.utc(2026, 10, 13, 11));
    expect(s.ghi, closeTo(136.0, 0.1)); // kWh/m² per hour -> W/m² average
    expect(s.windMs, closeTo(16.7 / 3.6, 0.01)); // km/h -> m/s
    expect(s.dhi, lessThanOrEqualTo(s.ghi + 0.001));
    expect(s.dni, greaterThanOrEqualTo(0));

    // Night hours have zero irradiance.
    final night = steps.firstWhere(
        (s) => s.startUtc == DateTime.utc(2026, 10, 13, 1));
    expect(night.ghi, 0);
  });

  // P058-0 (honderd perspectieven): too few hours ahead is no forecast.
  test('an answer with only past hours, or a handful ahead, is refused',
      () async {
    final client = MockClient((req) async => http.Response(
        File('test/fixtures/brightsky_sample.json').readAsStringSync(), 200));
    // The sample is 13 October 2026, 00:00 to 24:00 UTC.
    for (final (at, ok) in [
      (DateTime.utc(2026, 10, 13, 9), true),
      (DateTime.utc(2026, 10, 13, 18), false),
      (DateTime.utc(2026, 10, 15, 9), false),
    ]) {
      final got = withClock(
          Clock.fixed(at),
          () => BrightSkyWeatherSource(client: client)
              .forecast(latitude: 52.1, longitude: 5.1));
      if (ok) {
        expect(await got, isNotEmpty, reason: '$at');
      } else {
        await expectLater(got, throwsA(isA<WeatherUnavailable>()),
            reason: '$at');
      }
    }
  });

  test('asks one extra UTC day, so local tomorrow is covered in full', () async {
    Uri? asked;
    final client = MockClient((req) async {
      asked = req.url;
      return http.Response(
          File('test/fixtures/brightsky_sample.json').readAsStringSync(), 200);
    });
    await withClock(Clock.fixed(DateTime.utc(2026, 10, 13, 9)), () async {
      await BrightSkyWeatherSource(client: client)
          .forecast(latitude: 52.1, longitude: 5.1);
    });
    final first = DateTime.parse('${asked!.queryParameters['date']}T00:00:00Z');
    final last =
        DateTime.parse('${asked!.queryParameters['last_date']}T00:00:00Z');
    expect(last.difference(first), const Duration(days: 3));
  });

  // R11B (review 11, #17): the app's clock, not the phone's.
  test('asks the days of the app clock', () async {
    Uri? asked;
    final client = MockClient((req) async {
      asked = req.url;
      return http.Response(
          File('test/fixtures/brightsky_sample.json').readAsStringSync(), 200);
    });
    await withClock(Clock.fixed(DateTime.utc(2026, 10, 13, 9)), () async {
      await BrightSkyWeatherSource(client: client)
          .forecast(latitude: 52.1, longitude: 5.1);
    });
    expect(asked!.queryParameters['date'], startsWith('2026-10-13'));
  });

  test('coversDaylight rejects a day that only has its night hours', () {
    WeatherStep at(DateTime t) => WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 10,
        windMs: 2);
    final day = DateTime(2026, 10, 14);
    final nightOnly = [
      at(day.toUtc()),
      at(day.toUtc().add(const Duration(hours: 1))),
    ];
    expect(coversDaylight(nightOnly, day), isFalse);
    final full = [
      for (var h = 0; h < 24; h++)
        at(DateTime(day.year, day.month, day.day, h).toUtc()),
    ];
    expect(coversDaylight(full, day), isTrue);
    expect(coversDaylight(const [], day), isFalse);
  });

  test('a station without any solar data throws instead of all-zero', () {
    const body =
        '{"weather":[{"timestamp":"2026-10-13T12:00:00+00:00","solar":null,'
        '"temperature":12,"wind_speed":10},'
        '{"timestamp":"2026-10-13T13:00:00+00:00","solar":null,'
        '"temperature":12,"wind_speed":10}],"sources":[]}';
    expect(() => parseBrightSky(body, 52.1, 5.1),
        throwsA(isA<WeatherUnavailable>()));
  });

  test('groupByLocalDay splits on the device-local midnight', () {
    final body = File('test/fixtures/brightsky_sample.json').readAsStringSync();
    final steps = parseBrightSky(body, 52.1, 5.1);
    final byDay = groupByLocalDay(steps);
    expect(byDay.keys.length, inInclusiveRange(1, 3));
    final total = byDay.values.fold(0, (n, l) => n + l.length);
    expect(total, steps.length);
  });

  group('hours without sun and clouds', () {
    String body(List<(int, num?)> hours) => jsonEncode({
          'weather': [
            for (final (h, c) in hours)
              {
                'timestamp': DateTime.utc(2026, 6, 21, h).toIso8601String(),
                'solar': null,
                'cloud_cover': c,
                'temperature': 18,
                'wind_speed': 10,
              }
          ]
        });

    test('one hole takes the clouds of its neighbours', () {
      final got = parseBrightSky(body([(11, 20), (12, null), (13, 20)]), 52.1, 5.1);
      final ref = parseBrightSky(body([(11, 20), (12, 20), (13, 20)]), 52.1, 5.1);
      expect(got[1].ghi, greaterThan(0));
      expect(got[1].ghi, closeTo(ref[1].ghi, 1e-9));
    });

    test('a long run by day makes the source unusable', () {
      expect(
          () => parseBrightSky(
              body([
                (6, 20),
                for (var h = 7; h <= 14; h++) (h, null),
                (15, 20),
              ]),
              52.1,
              5.1),
          throwsA(isA<WeatherUnavailable>()));
    });
  });

  test('impossible wind makes the source unusable', () {
    for (final w in [-30, 1e6]) {
      final b = jsonEncode({
        'weather': [
          {
            'timestamp': '2026-06-21T12:00:00+00:00',
            'solar': 0.5,
            'cloud_cover': 20,
            'temperature': 18,
            'wind_speed': w,
          }
        ]
      });
      expect(() => parseBrightSky(b, 52.1, 5.1),
          throwsA(isA<WeatherUnavailable>()),
          reason: '$w');
    }
  });

  test('negative wind from an old cache still gives a finite cell temperature',
      () {
    final w = WeatherStep(
        startUtc: DateTime.utc(2026, 6, 21, 12),
        duration: const Duration(hours: 1),
        ghi: 800,
        dni: 600,
        dhi: 200,
        temperatureC: 20,
        windMs: -10);
    final t = cellTemperatureC(const RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4), w, 800);
    expect(t.isFinite, isTrue);
  });
}
