import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  final t = DateTime.utc(2026, 6, 21, 11);
  final sun = solarPosition(t, 52.0, 5.0);
  final step = WeatherStep(
      startUtc: t,
      duration: const Duration(hours: 1),
      ghi: 800,
      dni: 700,
      dhi: 150,
      temperatureC: 25,
      windMs: 3);
  PvSystem roof(PanelMount? m) => PvSystem(planes: [
        RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4, mount: m),
      ]);

  tearDown(() => panelMountChoiceEnabled = kPanelMountChoice);

  test('switch off: the mounting of a plane is ignored', () {
    panelMountChoiceEnabled = false;
    expect(acPowerKw(roof(PanelMount.insulated), step, sun),
        acPowerKw(roof(null), step, sun));
  });

  test('switch on: in-roof panels run hotter and give less', () {
    panelMountChoiceEnabled = true;
    final free = acPowerKw(roof(PanelMount.freeStanding), step, sun);
    final semi = acPowerKw(roof(PanelMount.semiIntegrated), step, sun);
    final ins = acPowerKw(roof(PanelMount.insulated), step, sun);
    expect(free, greaterThan(semi));
    expect(semi, greaterThan(ins));
  });

  test('PVsyst cell temperature: 1000 W/m2, insulated, 20 C air', () {
    panelMountChoiceEnabled = true;
    final w = WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 20,
        windMs: 5);
    const plane = RoofPlane(
        azimuthDeg: 180, tiltDeg: 35, kwp: 1, mount: PanelMount.insulated);
    expect(cellTemperatureC(plane, w, 1000), closeTo(20 + 810 / 15, 1e-9));
  });
}
