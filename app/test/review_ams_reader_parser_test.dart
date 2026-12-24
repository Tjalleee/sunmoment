// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/ams_reader.dart';
import 'review_reader_test_support.dart';

void main() {
  test('invalid newest sample never falls back to stale older power', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => AmsReaderReader.parseRealtime(
          {'data': [456, value]}, readerAt));
      await expectNoReading(() => AmsReaderReader.parseData({'w': value}, readerAt));
    }
    for (final value in [null, [], {}, true, '123']) {
      await expectNoReading(() => AmsReaderReader.parseRealtime({'data': value}, readerAt));
    }
  });

  test('invalid split powers cannot become a fabricated net zero', () async {
    for (final value in [null, -1, 1e300, double.nan, '100', true]) {
      await expectNoReading(() => AmsReaderReader.parseData({'i': value, 'e': 0}, readerAt));
    }
    expect(AmsReaderReader.parseData({'i': 0, 'e': 0}, readerAt).gridW, 0);
    expect(AmsReaderReader.parseRealtime({'data': [1, -999]}, readerAt).gridW, -999);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => AmsReaderReader.parseData({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => AmsReaderReader('127.0.0.1', port: port),
        validBody: '{"w":-250}',
        checkValid: (r) => expect(r.gridW, -250));
  });
}
