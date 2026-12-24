// Review (PV model): one clear-sky formula for all its users, and the
// two-axis sun tracker behind kTrackers (December 2026).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  tearDown(() => trackersEnabled = kTrackers);

  test('haurwitzGhi: the Haurwitz clear sky, 0 with the sun down', () {
    expect(haurwitzGhi(1.0), closeTo(1098 * exp(-0.059), 1e-9));
    expect(haurwitzGhi(0.5), closeTo(549 * exp(-0.118), 1e-9));
    expect(haurwitzGhi(0.01), 0);
    expect(haurwitzGhi(-0.3), 0);
  });

  test('kTrackers is off by default', () {
    expect(kTrackers, isFalse);
  });

  test('a two-axis tracker gives more than a fixed south roof', () {
    const fixed = PvSystem(planes: [
      RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4),
    ]);
    const tracked = PvSystem(planes: [
      RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4, dualAxis: true),
    ]);
    const lat = 52.1, lon = 5.1;
    trackersEnabled = false;
    final off = typicalYearKwh(tracked, lat, lon);
    expect(off, closeTo(typicalYearKwh(fixed, lat, lon), 1e-6));
    trackersEnabled = true;
    final on = typicalYearKwh(tracked, lat, lon);
    // Two-axis trackers give roughly a quarter to two fifths more.
    expect(on / off, inInclusiveRange(1.15, 1.6));
  });

  test('the tracker faces the sun: at low sun far more than a flat roof',
      () {
    trackersEnabled = true;
    final mid = DateTime.utc(2023, 12, 21, 11, 30);
    final sun = solarPosition(mid, 52.1, 5.1);
    final cosZ = cos(sun.zenithDeg * pi / 180);
    final ghi = haurwitzGhi(cosZ);
    final split = erbsSplit(ghi, sun.zenithDeg);
    final w = WeatherStep(
        startUtc: mid.subtract(const Duration(minutes: 30)),
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: split.dni,
        dhi: split.dhi,
        temperatureC: 5,
        windMs: 3);
    final flat = acPowerKw(
        const PvSystem(
            planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 0, kwp: 1)]),
        w,
        sun);
    final track = acPowerKw(
        const PvSystem(planes: [
          RoofPlane(azimuthDeg: 180, tiltDeg: 0, kwp: 1, dualAxis: true)
        ]),
        w,
        sun);
    expect(track, greaterThan(flat * 2));
  });
}
