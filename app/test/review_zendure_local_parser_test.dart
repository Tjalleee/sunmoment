// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';
import 'review_reader_test_support.dart';

void main() {
  test('wrong container and invalid values are rejected', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => ZendureLocalReader.parse({'properties': {
        'electricLevel': value, 'packInputPower': value,
        'outputPackPower': value, 'solarInputPower': value
      }}, readerAt));
    }
    for (final value in [null, [], {}, true, 'x']) {
      await expectNoReading(() => ZendureLocalReader.parse({'properties': value}, readerAt));
    }
  });

  test('invalid SOC and solar do not suppress a valid charging measurement', () {
    final r = ZendureLocalReader.parse({'properties': {
      'electricLevel': 101, 'solarInputPower': -500, 'outputPackPower': 900
    }}, readerAt);
    expect(r.batterySocPct, isNull);
    expect(r.pvW, isNull);
    expect(r.batteryW, -900);
    expectSaneReading(r);
  });

  test('impossible charging and discharging inputs must not cancel into zero', () async {
    await expectNoReading(() => ZendureLocalReader.parse({'properties': {
      'packInputPower': 1e300, 'outputPackPower': 1e300
    }}, readerAt));
  });

  test('E5: one absurd channel next to a valid 0 is no battery power', () {
    final r = ZendureLocalReader.parse({'properties': {
      'packInputPower': 1e300, 'outputPackPower': 0, 'electricLevel': 50
    }}, readerAt);
    expect(r.batteryW, isNull);
    expect(r.batterySocPct, 50);
    final r2 = ZendureLocalReader.parse({'properties': {
      'packInputPower': 0, 'outputPackPower': -5, 'electricLevel': 50
    }}, readerAt);
    expect(r2.batteryW, isNull);
    // One channel absent, the other a real 0: idle.
    final r3 = ZendureLocalReader.parse({'properties': {
      'outputPackPower': 0, 'electricLevel': 50
    }}, readerAt);
    expect(r3.batteryW, 0);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => ZendureLocalReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => ZendureLocalReader('127.0.0.1', port: port),
        validBody: '{"properties":{"solarInputPower":250}}',
        checkValid: (r) => expect(r.pvW, 250));
  });
}
