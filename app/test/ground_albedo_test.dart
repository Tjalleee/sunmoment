import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  final t = DateTime.utc(2026, 1, 15, 11);
  final sun = solarPosition(t, 52.0, 5.0);
  final step = WeatherStep(
      startUtc: t,
      duration: const Duration(hours: 1),
      ghi: 300,
      dni: 500,
      dhi: 100,
      temperatureC: 0,
      windMs: 2);
  PvSystem balcony(double? albedo) => PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 90, kwp: 0.8)],
      groundAlbedo: albedo);

  tearDown(() => groundAlbedoChoiceEnabled = kGroundAlbedoChoice);

  test('switch off: the ground albedo of a system is ignored', () {
    groundAlbedoChoiceEnabled = false;
    expect(acPowerKw(balcony(kAlbedoFreshSnow), step, sun),
        acPowerKw(balcony(null), step, sun));
  });

  test('switch on: snow in front of a balcony panel gives more', () {
    groundAlbedoChoiceEnabled = true;
    final grass = acPowerKw(balcony(null), step, sun);
    final snow = acPowerKw(balcony(kAlbedoFreshSnow), step, sun);
    expect(snow, greaterThan(grass * 1.05));
    expect(acPowerKw(balcony(kAlbedoGrass), step, sun), grass);
  });

  test('flat panels see no ground', () {
    final g = planeOfArrayIrradiance(
        ghi: 300, dni: 500, dhi: 100, sun: sun, tiltDeg: 0,
        planeAzimuthDeg: 180);
    final s = planeOfArrayIrradiance(
        ghi: 300, dni: 500, dhi: 100, sun: sun, tiltDeg: 0,
        planeAzimuthDeg: 180, albedo: kAlbedoFreshSnow);
    expect(s, closeTo(g, 1e-6));
  });
}
