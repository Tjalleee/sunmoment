import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

/// Roof shade blocks the roof's sun only: a balcony set next to a roof
/// keeps its sun; a balcony set alone has the shade as its own.
void main() {
  final t = DateTime.utc(2026, 6, 21, 10);
  final w = WeatherStep(
      startUtc: t,
      duration: const Duration(hours: 1),
      ghi: 800,
      dni: 700,
      dhi: 150,
      temperatureC: 20,
      windMs: 2);
  final sun = solarPosition(t.add(const Duration(minutes: 30)), 52, 5);
  const shade = RoofShade(fromMin: 0);
  const balcony = RoofPlane(azimuthDeg: 180, tiltDeg: 90, kwp: 0.8, plugIn: true);
  const roof = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4);

  test('balcony next to a shaded roof keeps its sun', () {
    final a = acPowerKw(
        const PvSystem(planes: [roof, balcony], shade: shade), w, sun);
    final b = acPowerKw(const PvSystem(planes: [roof, balcony]), w, sun);
    final roofOnlyShaded =
        acPowerKw(const PvSystem(planes: [roof], shade: shade), w, sun);
    final balconyOnly = acPowerKw(const PvSystem(planes: [balcony]), w, sun);
    expect(a, lessThan(b));
    expect(a, closeTo(roofOnlyShaded + balconyOnly, 0.01));
  });

  test('balcony alone: the shade is its own', () {
    final a = acPowerKw(
        const PvSystem(planes: [balcony], shade: shade), w, sun);
    final b = acPowerKw(const PvSystem(planes: [balcony]), w, sun);
    expect(a, lessThan(b));
  });
}
