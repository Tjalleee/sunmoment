// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';
import 'review_reader_test_support.dart';

void main() {
  test('invalid single-phase and one invalid phase of three', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => IammeterReader.parse({'Data': [230, 1, value]}, readerAt));
      // Large finite values may pass per-phase parsing but the total is dropped.
      await expectNoReading(() => IammeterReader.parse({'Datas': [[230, 1, 50], [230, 1, value], [230, 1, 0]]}, readerAt));
    }
    for (final value in [null, [], {}, true, 'x']) {
      await expectNoReading(() => IammeterReader.parse({'Data': value, 'Datas': value}, readerAt));
    }
  });

  test('two impossible phase powers cannot cancel into a plausible total', () async {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    // The reader now rejects the answer (DeviceException, the agreed
    // contract) instead of returning an empty reading.
    await expectNoReading(() => IammeterReader.parse({'Datas': [
      [230, 1, 1e300], [230, 1, -1e300], [230, 1, 0]
    ]}, readerAt));
  });

  test('signed phase input, zero and sign reversal remain possible', () {
    expect(IammeterReader.parse({'Data': [230, 1, 0]}, readerAt).gridW, 0);
    expect(IammeterReader.parse({'Data': [230, 1, -20]}, readerAt, flip: true).gridW, 20);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => IammeterReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => IammeterReader('127.0.0.1', port: port),
        validBody: '{"Data":[230,1,-250]}',
        checkValid: (r) => expect(r.gridW, -250));
  });
}
