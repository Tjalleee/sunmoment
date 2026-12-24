// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/smart_gateways.dart';
import 'review_reader_test_support.dart';

void main() {
  test('invalid import and export representations', () async {
    // Numeric strings are documented for this protocol and are NOT invalid.
    for (final value in [...invalidNumbers.where((v) => v != '123'), -1, '-1', 'Infinity', '1e300']) {
      await expectNoReading(() => SmartGatewaysReader.parse({
        'PowerDelivered_total': value, 'PowerReturned_total': 0
      }, readerAt));
      await expectNoReading(() => SmartGatewaysReader.parse({
        'PowerDelivered_total': 0, 'PowerReturned_total': value
      }, readerAt));
    }
  });

  test('valid text and number values, including export and real zero', () {
    expect(SmartGatewaysReader.parse({'PowerDelivered_total': '0.0', 'PowerReturned_total': '0.5'}, readerAt).gridW, -500);
    expect(SmartGatewaysReader.parse({'PowerDelivered_total': 0, 'PowerReturned_total': 0}, readerAt).gridW, 0);
  });

  test('impossible opposing import and export cannot cancel into zero', () {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    expectEmptyReading(SmartGatewaysReader.parse({
      'PowerDelivered_total': 999, 'PowerReturned_total': 999
    }, readerAt));
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => SmartGatewaysReader.parse({}, readerAt));
  });

  test('malformed and non-object JSON on the actual HTTP reader', () async {
    await httpBadBodies((port) => SmartGatewaysReader('127.0.0.1', port: port),
        validBody: '{"PowerDelivered_total":"0.0","PowerReturned_total":"0.25"}',
        checkValid: (r) => expect(r.gridW, -250));
  });
}
