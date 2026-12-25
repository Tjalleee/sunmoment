// "Zonnige dag" is what someone outside sees: with sun for less than about
// 3/8 of the day it is "wisselend", however well the panels do in the
// brightest hour. Hours of light measured by NOAA's SURFRAD stations.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_hours.dart';
import 'package:sunmoment/data/settings.dart';

const _lat = 40.72, _lon = -77.93; // Penn State

List<WeatherStep> _day(DateTime first, List<int> direct, List<int> diffuse) => [
      for (var i = 0; i < direct.length; i++)
        () {
          final start = first.add(Duration(hours: i));
          final l = directFromFlat(direct[i] * 1.0, diffuse[i] * 1.0, start,
              const Duration(hours: 1), _lat, _lon);
          return WeatherStep(
              startUtc: start,
              duration: const Duration(hours: 1),
              ghi: direct[i] * 1.0 + diffuse[i],
              dni: l.dni,
              dhi: l.dhi,
              temperatureC: 18,
              windMs: kDefaultWindMs);
        }(),
    ];

DayPlan _plan(List<WeatherStep> steps, {bool withSky = true}) {
  const roof = PvSystem(
      planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(roof, steps, _lat, _lon),
    appliances: const [Appliance.washer],
    someoneHome: true,
    capacityKw: roof.ratedAcKw,
    sunShare: withSky ? sunShareOfDay(steps, _lat, _lon) : null,
  );
}

void main() {
  test('far from the equator the learned yield starts again, once', () {
    final nl = Settings(placeName: 'x', lat: 52.1, lon: 5.1);
    final fi = Settings(placeName: 'x', lat: 60.2, lon: 25.0);
    expect(nl.baselineFingerprint, isNot(endsWith('|z')));
    expect(fi.baselineFingerprint, endsWith('|z'));
    expect(
        Settings(placeName: 'x', lat: -60, lon: 0).baselineFingerprint,
        endsWith('|z'));
  });

  // 27 May 2025: sun in 4% of the minutes.
  final cloudy = _day(DateTime.utc(2025, 5, 27, 9), [
    0, 0, 0, 8, 21, 6, 32, 5, 140, 4, 2, 0, 0, 0, 0 //
  ], [
    3, 37, 108, 219, 319, 340, 423, 421, 571, 376, 291, 141, 130, 82, 24 //
  ]);
  // 31 August 2025: sun all day (from 13 UTC).
  final clear = _day(DateTime.utc(2025, 8, 31, 13), [
    437, 553, 662, 683, 785, 737, 650, 506, 332, 149, 17 //
  ], [
    72, 109, 135, 151, 101, 91, 82, 73, 62, 45, 15 //
  ]);

  test('a cloudy day with one bright hour is not called sunny', () {
    expect(sunShareOfDay(cloudy, _lat, _lon), lessThan(kSunnySunShare));
    final before = _plan(cloudy, withSky: false);
    final now = _plan(cloudy);
    expect(before.verdict, DayVerdict.zonnig);
    expect(now.verdict, DayVerdict.wisselend);
    // Only the word: the window and the runs stay.
    expect(now.windowStartUtc, before.windowStartUtc);
    expect(now.windowEndUtc, before.windowEndUtc);
    expect(now.runs.single.startUtc, before.runs.single.startUtc);
  });

  test('a clear day stays sunny', () {
    expect(sunShareOfDay(clear, _lat, _lon), greaterThan(0.9));
    expect(_plan(clear).verdict, DayVerdict.zonnig);
  });

  test('too little of the day known, or the sun too low: no verdict', () {
    expect(sunShareOfDay(clear.sublist(0, 2), _lat, _lon), isNull);
    expect(sunShareOfDay(clear, 80, 0), isNotNull); // up all day there
    expect(sunShareOfDay(const [], _lat, _lon), isNull);
  });
}
