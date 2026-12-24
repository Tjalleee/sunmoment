// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/iotawatt.dart';
import 'review_reader_test_support.dart';

void main() {
  test('bad values in both selected series and malformed rows', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => IotawattReader.parse({'data': [[value, value]]},
          hasGrid: true, hasSolar: true, atUtc: readerAt));
    }
    for (final value in [null, {}, true, '123', [], [[]], [[1]]]) {
      await expectNoReading(() => IotawattReader.parse({'data': value},
          hasGrid: true, hasSolar: true, atUtc: readerAt));
    }
  });

  test('invalid solar value does not erase signed grid', () {
    final r = IotawattReader.parse({'data': [[-250, -101]]},
        hasGrid: true, hasSolar: true, atUtc: readerAt);
    expect(r.gridW, -250);
    expect(r.pvW, isNull);
    expectSaneReading(r);
  });

  test('wrong series unit type is not silently interpreted as watts', () {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    expect(IotawattReader.pick({'series': [{'name': 'Grid', 'unit': 42}]}), (null, null));
  });

  test('malformed series listing on real HTTP path', () async {
    await httpBadBodies((port) => IotawattReader('127.0.0.1', port: port));
  });

  test('valid series listing followed by malformed measurement JSON', () async {
    await httpBadBodies((port) => IotawattReader('127.0.0.1', port: port),
        fixedReply: (rq) => rq.uri.queryParameters['show'] == 'series'
            ? '{"series":[{"name":"Grid","unit":"Watts"}]}' : null,
        validBody: '{"data":[[-250]]}',
        checkValid: (r) => expect(r.gridW, -250));
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => IotawattReader.parse({}, hasGrid: true, hasSolar: false, atUtc: readerAt));
  });
}
