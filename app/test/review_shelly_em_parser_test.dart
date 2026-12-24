// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'review_reader_test_support.dart';

void main() {
  test('all invalid power representations are rejected, without raw errors', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => ShellyEmReader.parse({'total_act_power': value}, 'total_act_power', readerAt));
    }
    await expectNoReading(() => ShellyEmReader.parse({}, 'total_act_power', readerAt));
  });

  test('a real zero and signed export survive parsing', () {
    expect(ShellyEmReader.parse({'total_act_power': 0}, 'total_act_power', readerAt).gridW, 0);
    expect(ShellyEmReader.parse({'total_act_power': -1234}, 'total_act_power', readerAt).gridW, -1234);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => ShellyEmReader.parse({}, 'total_act_power', readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => ShellyEmReader('127.0.0.1', port: port),
        validBody: '{"total_act_power":-250}',
        checkValid: (r) => expect(r.gridW, -250));
  });
}
