// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'review_reader_test_support.dart';

void main() {
  test('shape and value mutations', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => OpenDtuReader.parse({'total': {'Power': {'v': value, 'u': 'W'}}}, readerAt));
    }
    for (final value in [null, {}, [], true, 'x']) {
      await expectNoReading(() => OpenDtuReader.parse({'total': value}, readerAt));
      await expectNoReading(() => OpenDtuReader.parse({'total': {'Power': value}}, readerAt));
    }
    for (final unit in ['kW', true, [], {}]) {
      await expectNoReading(() => OpenDtuReader.parse({'total': {'Power': {'v': 100, 'u': unit}}}, readerAt));
    }
  });

  test('valid zero is not missing; explicit unreachable inverter is empty', () {
    expect(OpenDtuReader.parse({'total': {'Power': {'v': 0, 'u': 'W'}}}, readerAt).pvW, 0);
    expectEmptyReading(OpenDtuReader.parse({'total': {'Power': {'v': 200, 'u': 'W'}},
        'inverters': [{'reachable': false}]}, readerAt));
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => OpenDtuReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => OpenDtuReader('127.0.0.1', port: port),
        validBody: '{"total":{"Power":{"v":250,"u":"W"}}}',
        checkValid: (r) => expect(r.pvW, 250));
  });
}
