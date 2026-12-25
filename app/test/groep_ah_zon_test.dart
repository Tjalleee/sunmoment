// The panels' power with a low sun and for walls that face east or west:
// hours of measured light against the power worked out minute by minute
// from the same measurements.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/world_weather.dart';

typedef _Day = ({
  double lat,
  double lon,
  DateTime first,
  List<double> direct,
  List<double> diffuse,
  double tempC,
});

// Finnish Meteorological Institute, open data (CC BY 4.0), one-minute
// radiation of Sodankylä and Helsinki Kumpula, averaged per hour.
final _sodankyla = (
  lat: 67.36663,
  lon: 26.62901,
  first: DateTime.utc(2026, 1, 24, 8),
  direct: [2.7, 16.0, 22.9, 17.4, 3.0, 0.0],
  diffuse: [6.2, 13.1, 14.7, 14.3, 7.0, 0.4],
  tempC: 0.0,
);
final _helsinki = (
  lat: 60.20307,
  lon: 24.96131,
  first: DateTime.utc(2025, 12, 31, 7),
  direct: [1.4, 23.7, 51.9, 61.5, 47.4, 17.4, 0.3],
  diffuse: [6.0, 18.2, 24.7, 24.6, 23.3, 18.0, 4.5],
  tempC: 0.0,
);
// NOAA SURFRAD, Desert Rock (Nevada), 20 June 2025 from sunrise.
final _desert = (
  lat: 36.62373,
  lon: -116.01947,
  first: DateTime.utc(2025, 6, 20, 12),
  direct: [
    1.6, 101.0, 283.2, 478.6, 658.7, 804.0, 909.5, 948.9, 942.2, 888.1, 771.8,
    605.0
  ],
  diffuse: [
    9.5, 47.3, 73.0, 89.4, 100.8, 109.1, 110.6, 116.0, 109.5, 98.0, 87.8, 82.7
  ],
  tempC: 30.0,
);

List<WeatherStep> _steps(_Day d) => [
      for (var i = 0; i < d.direct.length; i++)
        () {
          final start = d.first.add(Duration(hours: i));
          final light = directFromFlat(d.direct[i], d.diffuse[i], start,
              const Duration(hours: 1), d.lat, d.lon);
          return WeatherStep(
            startUtc: start,
            duration: const Duration(hours: 1),
            ghi: d.direct[i] + d.diffuse[i],
            dni: light.dni,
            dhi: light.dhi,
            temperatureC: d.tempC,
            windMs: kDefaultWindMs,
          );
        }()
    ];

double _kwh(_Day d, double tilt, double azimuth) => acPowerSeries(
        PvSystem(planes: [
          RoofPlane(azimuthDeg: azimuth, tiltDeg: tilt, kwp: 1)
        ]),
        _steps(d),
        d.lat,
        d.lon)
    .fold(0.0, (a, b) => a + b);

void main() {
  test('a clear January day in Lapland, the sun at most 4 degrees high', () {
    // Minute by minute: 1.014 kWh per kWp on 45 degrees, 1.393 upright.
    // With the direct light taken as diffuse this was under 0.1.
    expect(_kwh(_sodankyla, 45, 180), closeTo(1.014, 0.05));
    expect(_kwh(_sodankyla, 90, 180), closeTo(1.393, 0.07));
  });

  test('a clear December day in Helsinki', () {
    expect(_kwh(_helsinki, 45, 180), closeTo(1.817, 0.05));
    expect(_kwh(_helsinki, 90, 180), closeTo(2.373, 0.07));
  });

  test('no light is lost or made: flat, the hours keep their sum', () {
    for (final d in [_sodankyla, _helsinki, _desert]) {
      for (final (i, s) in _steps(d).indexed) {
        final cosZ = meanCosZenith(s.startUtc, s.duration, d.lat, d.lon);
        expect(s.dni * cosZ + s.dhi, closeTo(d.direct[i] + d.diffuse[i], 1e-6));
        expect(s.dni, lessThanOrEqualTo(1100));
      }
    }
  });

  test('a few W/m2 at sunrise never become an impossible beam', () {
    // 25 W/m2 direct in the hour the sun comes up: not 1100 W/m2.
    final start = DateTime.utc(2025, 12, 31, 7);
    final light = directFromFlat(
        25, 5, start, const Duration(hours: 1), _helsinki.lat, _helsinki.lon);
    expect(light.dni, lessThan(400));
    expect(light.dni, greaterThan(100));
  });

  test('an east wall gets the first hour of sun, also when the sun is '
      'still down in the middle of that hour', () {
    // Helsinki, 31 December: the sun rises at 07:24 UTC; the hour from
    // 06:45 has its middle before that.
    const wall = PvSystem(
        planes: [RoofPlane(azimuthDeg: 130, tiltDeg: 90, kwp: 1)]);
    final s = WeatherStep(
      startUtc: DateTime.utc(2025, 12, 31, 6, 45),
      duration: const Duration(hours: 1),
      ghi: 5,
      dni: 100,
      dhi: 4,
      temperatureC: 0,
      windMs: 3,
    );
    expect(acPowerSeries(wall, [s], _helsinki.lat, _helsinki.lon).single,
        greaterThan(0));
  });

  test('both sources give a low sun its direct light', () {
    // Our own files: direct and diffuse apart.
    final cell = {
      'run': '2025-12-31T00:00Z',
      'first': '2025-12-31T00:00Z',
      'b': [
        for (var h = 0; h < 48; h++)
          h >= 7 && h < 14 ? _helsinki.direct[h - 7] : 0
      ],
      'd': [
        for (var h = 0; h < 48; h++)
          h >= 7 && h < 14 ? _helsinki.diffuse[h - 7] : 0
      ],
      't': [for (var h = 0; h < 48; h++) 0],
    };
    final own = cellStepsRun(cell, _helsinki.lat, _helsinki.lon,
        nowUtc: DateTime.utc(2025, 12, 31, 5)).steps;
    expect(own[8].dni, greaterThan(300));
    // Bright Sky gives the total only: the hour 08-09 UTC.
    final sky = parseBrightSky(
        '{"weather":[{"timestamp":"2025-12-31T09:00:00+00:00",'
        '"solar":0.0419,"temperature":0,"wind_speed":10}]}',
        _helsinki.lat,
        _helsinki.lon);
    expect(sky.single.dni * 0.06 + sky.single.dhi, closeTo(41.9, 6));
  });
}
