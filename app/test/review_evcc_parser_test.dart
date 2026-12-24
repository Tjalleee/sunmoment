// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/evcc.dart';
import 'review_reader_test_support.dart';

void main() {
  test('all invalid power types, malformed containers and invalid percentages', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => EvccReader.parse({'battery': {'power': value, 'soc': value},
          'pvPower': value, 'loadpoints': [{'chargePower': value}]}, readerAt));
    }
    for (final value in [-101, -1000000, 100001]) {
      await expectNoReading(() => EvccReader.parse({'pvPower': value}, readerAt));
    }
    for (final value in [-1, 100.1]) {
      await expectNoReading(() => EvccReader.parse({'batterySoc': value}, readerAt));
    }
    for (final value in [null, true, 'x', [], {}]) {
      await expectNoReading(() => EvccReader.parse({'battery': value, 'loadpoints': value}, readerAt));
    }
  });

  test('usable fields are retained even beside bad fields', () {
    final r = EvccReader.parse({'battery': {'soc': 81, 'power': '200'},
        'pvPower': double.nan, 'loadpoints': [false, {'chargePower': 450}]}, readerAt);
    expect(r.batterySocPct, 81);
    expect(r.batteryW, isNull);
    expect(r.pvW, isNull);
    expect(r.evChargeW, 450);
    expectSaneReading(r);
  });

  test('combined loadpoints above the home bound are not shown', () async {
    await expectNoReading(() => EvccReader.parse({'loadpoints': [
      {'chargePower': 80000}, {'chargePower': 80000}
    ]}, readerAt));
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => EvccReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => EvccReader('127.0.0.1', port: port),
        validBody: '{"pvPower":250}',
        checkValid: (r) => expect(r.pvW, 250));
  });
}
