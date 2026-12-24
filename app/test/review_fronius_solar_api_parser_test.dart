// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'review_reader_test_support.dart';

void main() {
  Map<String, Object?> answer(Map<String, Object?> site, [Object? inverters]) => {
    'Head': {'Status': {'Code': 0}},
    'Body': {'Data': {'Site': site, 'Inverters': inverters}}
  };

  test('wrong object types and invalid numbers cannot yield a measurement', () async {
    for (final value in [null, [], {}, true, 'x']) {
      await expectNoReading(() => FroniusSolarApiReader.parse({'Head': value, 'Body': value}, readerAt));
    }
    for (final value in invalidNumbers.where((v) => v != double.negativeInfinity && v != -1e300)) {
      await expectNoReading(() => FroniusSolarApiReader.parse(
          answer({'P_Grid': value, 'P_PV': value, 'P_Akku': value}), readerAt));
    }
  });

  test('extreme negative PV is not a real zero', () {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    for (final bad in [-1e300, double.negativeInfinity]) {
      expectEmptyReading(FroniusSolarApiReader.parse(answer({'P_PV': bad}), readerAt));
    }
  });

  test('valid grid and battery percentage are unaffected by wrong PV and SOC types', () {
    final r = FroniusSolarApiReader.parse(answer(
        {'P_Grid': -200, 'P_Akku': -300, 'P_PV': '10'},
        {'a': null, 'b': {'SOC': 101}}), readerAt);
    expect(r.gridW, -200);
    expect(r.batteryW, -300);
    expect(r.pvW, isNull);
    expect(r.batterySocPct, isNull);
    expectSaneReading(r);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => FroniusSolarApiReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => FroniusSolarApiReader('127.0.0.1', port: port),
        validBody: '{"Head":{"Status":{"Code":0}},"Body":{"Data":{"Site":{"P_Grid":-250}}}}',
        checkValid: (r) => expect(r.gridW, -250));
  });
}
