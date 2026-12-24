// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'review_reader_test_support.dart';

void main() {
  const tid = 7;
  const frame = <int>[
    0x10, 0x81, 0, tid, 2, 0x7d, 1, 5, 0xff, 1, 0x72, 2,
    0xd3, 4, 0xff, 0xff, 0xfc, 0x18, 0xe4, 1, 80
  ];

  test('every truncated prefix of a valid binary frame is rejected', () {
    for (var n = 0; n < frame.length; n++) {
      expect(echonetParse(frame.sublist(0, n), tid), isNull, reason: 'length $n');
    }
    expect(echonetParse(frame, tid), isNotNull);
  });

  test('wrong PDC, header, response type, transaction and empty properties', () async {
    for (final mutation in [(0, 0), (1, 0), (3, 8), (10, 0x62), (11, 3), (13, 255)]) {
      final bad = [...frame]..[mutation.$1] = mutation.$2;
      expect(echonetParse(bad, tid), isNull);
    }
    await expectNoReading(() => EchonetLiteReader.fromProperties({
      (2, 0x79, 0xe0): [1],
      (2, 0x7d, 0xd3): [],
      (2, 0x7d, 0xe4): [255],
      (2, 0x88, 0xe7): [0x80, 0, 0, 0],
    }, readerAt));
  });

  test('all out-of-range values are removed but a real sign remains', () {
    final r = EchonetLiteReader.fromProperties({
      (2, 0x79, 0xe0): [255, 255],
      (2, 0x7d, 0xd3): [0x7f, 0xff, 0xff, 0xff],
      (2, 0x7d, 0xe4): [101],
      (2, 0x88, 0xe7): [255, 255, 255, 255],
    }, readerAt);
    expect(r.pvW, isNull);
    expect(r.batteryW, isNull);
    expect(r.batterySocPct, isNull);
    expect(r.gridW, -1);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => EchonetLiteReader.fromProperties({}, readerAt));
  });
}
