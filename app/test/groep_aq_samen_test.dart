// Group AQ: several linked devices that measure the same thing are not
// counted twice in Today's line.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/live_service.dart';

final _at = DateTime.utc(2026, 6, 20, 11);
LiveReading _r(String source,
        {double? pv, double? grid, double? bat, double? soc}) =>
    LiveReading(
        at: _at,
        source: source,
        pvW: pv,
        gridW: grid,
        batteryW: bat,
        batterySocPct: soc);

void main() {
  test('a meter that measures the panels too, next to the inverter: once', () {
    for (final meter in ['IoTaWatt', 'YouLess', 'go-e Controller']) {
      for (final order in [false, true]) {
        final rs = [
          _r('Fronius', pv: 3000),
          _r(meter, pv: 2950, grid: -1200),
        ];
        final m = LiveService.merge(order ? rs.reversed.toList() : rs);
        expect(m.pvW, 3000, reason: meter);
        expect(m.gridW, -1200);
      }
    }
    // Alone it is still the panels.
    expect(
        LiveService.merge([
          _r('YouLess', pv: 2950, grid: -1200),
          _r('go-e', pv: null),
        ]).pvW,
        2950);
  });

  test('two inverters still add up, and beat a smaller total', () {
    expect(
        LiveService.merge([
          _r('Fronius', pv: 3000),
          _r('SolarEdge', pv: 1500),
          _r('IoTaWatt', pv: 2900, grid: 0),
        ]).pvW,
        4500);
    // KOSTAL makes a meter and inverters: its inverter is not a meter.
    expect(
        LiveService.merge([_r('KOSTAL', pv: 3000), _r('Fronius', pv: 1500)])
            .pvW,
        4500);
  });

  test('evcc next to Home Assistant: the same panels and battery once', () {
    batteryPairEnabled = true;
    addTearDown(() => batteryPairEnabled = kBatteryPair);
    {
      final m = LiveService.merge([
        _r('evcc', pv: 4000, bat: -1500, soc: 60),
        _r('Home Assistant', pv: 3980, bat: -1480, soc: 60),
      ]);
      expect(m.pvW, 4000);
      expect(m.batteryW, -1500);
      expect(m.batterySocPct, 60);
      expect(m.batterySocs, isNull);
    }
  });
}
