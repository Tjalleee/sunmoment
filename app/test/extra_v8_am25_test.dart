// AM25 (ronde 8): a SunSpec inverter that says St OFF (1) or STANDBY (8)
// and gives no W value: PV 0 W instead of no value. Other states, a
// hybrid (storage model in the chain) and a W value stay as they were.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';

void main() {
  final at = DateTime.utc(2026, 6, 1, 23);
  double? pv(SunSpecValues v) => SunSpecReader.toReading(v, at, 'SMA').pvW;

  test('OFF and STANDBY without W: 0 W', () {
    expect(kSunSpecStOff, 1);
    expect(kSunSpecStStandby, 8);
    expect(pv(SunSpecValues()..inverterState = 1), 0);
    expect(pv(SunSpecValues()..inverterState = 8), 0);
    final r = SunSpecReader.toReading(
        SunSpecValues()..inverterState = 8, at, 'SMA');
    expect(r.isEmpty, isFalse);
  });

  test('other states or no state without W: still no value', () {
    for (final st in [null, 2, 3, 4, 5, 6, 7]) {
      expect(pv(SunSpecValues()..inverterState = st), isNull, reason: '$st');
    }
  });

  test('a W value wins; a hybrid keeps no PV value', () {
    expect(
        pv(SunSpecValues()
          ..inverterState = 1
          ..inverterW = 120),
        120);
    expect(
        pv(SunSpecValues()
          ..inverterState = 1
          ..hasStorage = true),
        isNull);
  });
}
