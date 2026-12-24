// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'review_reader_test_support.dart';

void main() {
  test('missing, bad shape, wrong scalar types, non-finite or oversized power', () async {
    for (final value in invalidNumbers.where((v) => v != double.negativeInfinity && v != -1e300)) {
      await expectNoReading(() => ApsystemsEz1Reader.parse(
          {'message': 'SUCCESS', 'data': {'p1': value}}, readerAt));
    }
    for (final d in [null, [], {}, true, 'x']) {
      await expectNoReading(() => ApsystemsEz1Reader.parse({'message': 'SUCCESS', 'data': d}, readerAt));
    }
  });

  test('out-of-range negative power must not masquerade as zero', () {
    for (final bad in [-1e300, double.negativeInfinity]) {
      expectEmptyReading(ApsystemsEz1Reader.parse(
          {'message': 'SUCCESS', 'data': {'p1': bad}}, readerAt));
    }
  });

  test('invalid opposing inputs must not cancel into real zero', () {
    expectEmptyReading(ApsystemsEz1Reader.parse(
        {'message': 'SUCCESS', 'data': {'p1': 1e300, 'p2': -1e300}}, readerAt));
  });

  test('genuine zero and one valid channel', () {
    expect(ApsystemsEz1Reader.parse({'message': 'SUCCESS', 'data': {'p2': 0}}, readerAt).pvW, 0);
    expect(ApsystemsEz1Reader.parse({'message': 'SUCCESS', 'data': {'p1': null, 'p2': 312}}, readerAt).pvW, 312);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => ApsystemsEz1Reader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => ApsystemsEz1Reader('127.0.0.1', port: port),
        validBody: '{"message":"SUCCESS","data":{"p1":250}}',
        checkValid: (r) => expect(r.pvW, 250));
  });
}
