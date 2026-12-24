// Zonnestroom robuust (Dec 2026): a broken roof part, no panels with a
// home battery, the label's yardstick, an impossible wind.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/zonnestroom_robuust_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';

const _good = {'azimuthDeg': 180, 'tiltDeg': 35, 'panels': 8};

Map<String, dynamic> _base() =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();

List<WeatherStep> _sunnyDay(DateTime day) => [
      for (var h = 0; h < 24; h++)
        WeatherStep(
          startUtc: DateTime.utc(day.year, day.month, day.day, h),
          duration: const Duration(hours: 1),
          ghi: h >= 8 && h <= 16 ? 600 : 0,
          dni: h >= 8 && h <= 16 ? 500 : 0,
          dhi: h >= 8 && h <= 16 ? 150 : 0,
          temperatureC: 20,
          windMs: 3,
        ),
    ];

void main() {
  test('a roof part with a text keeps the good parts', () {
    expect(RoofPart.fromJson({'azimuthDeg': '180', 'tiltDeg': 35, 'panels': 4}),
        isNull);
    expect(RoofPart.fromJson({'azimuthDeg': 180, 'tiltDeg': '35', 'panels': 4}),
        isNull);
    final j = _base()
      ..['roofParts'] = [
        {'azimuthDeg': '180', 'tiltDeg': 35, 'panels': 4},
        _good,
      ];
    final s = Settings.fromJson(j);
    expect(s.roofParts, isNotNull);
    expect(s.roofParts!.length, 1);
    expect(s.roofParts!.single.azimuthDeg, 180);
  });

  test('a yearly yield as text is left out', () {
    final s = Settings.fromJson(_base()..['yearlyKwh'] = '3500');
    expect(s.yearlyKwh, isNull);
  });

  // After the merge with 7.12.2 (a home battery without panels is asked
  // and charges from the grid): it stays, but gets no sun from an old
  // roof's figures.
  test('no panels: the home battery gets no sun in the plan', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..hasPanels = false
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    final day = DateTime(2026, 6, 20);
    final d = planDay(s, {day: _sunnyDay(day)}, day);
    expect(d.plan.battery?.chargedKwh ?? 0, closeTo(0, 1e-9));
  });

  test('the label yardstick ignores the calibration', () {
    const plane = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 0.8);
    final day = DateTime(2026, 6, 20);
    final steps = _sunnyDay(day);
    const a = PvSystem(planes: [plane], calibration: 0.8);
    const b = PvSystem(planes: [plane]);
    expect(clearSkyPeakKw(a.withCalibration(1.0), steps, 52.1, 5.1),
        clearSkyPeakKw(b, steps, 52.1, 5.1));
  });

  test('a negative or impossible wind gives a finite cell temperature', () {
    const plane = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 0.8);
    for (final w in [-20 / 3.6, double.nan]) {
      final step = WeatherStep(
          startUtc: DateTime.utc(2026, 6, 20, 12),
          duration: const Duration(hours: 1),
          ghi: 800,
          dni: 600,
          dhi: 200,
          temperatureC: 20,
          windMs: w.isNaN ? 0 : w);
      expect(cellTemperatureC(plane, step, 900).isFinite, isTrue);
    }
    for (final wind in [-20, 999]) {
      final body = jsonEncode({
        'weather': [
          {
            'timestamp': '2026-06-20T12:00:00+00:00',
            'solar': 0.5,
            'temperature': 20,
            'cloud_cover': 10,
            'wind_speed': wind,
          }
        ]
      });
      // After the merge: a wind that cannot be right makes the source
      // unusable (review 6, §19.5); the other source or the cache counts.
      expect(() => parseBrightSky(body, 52.1, 5.1),
          throwsA(isA<WeatherUnavailable>()));
    }
  });
}
