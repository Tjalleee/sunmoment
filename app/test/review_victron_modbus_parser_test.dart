// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/victron_modbus.dart';
import 'review_reader_test_support.dart';

void main() {
  test('missing registers, truncated and empty PDU are controlled rejections', () async {
    for (final mode in [0, 1, 2]) {
      final port = await fakeRegisters({}, shortPdu: mode == 1, emptyPdu: mode == 2);
      await expectNoReading(VictronModbusReader('127.0.0.1', port: port).read);
    }
  });

  test('register magnitude and out-of-range SOC are not exposed', () async {
    final port = await fakeRegisters({808: 65535, 809: 65535, 820: 0xffff, 842: 0xff00, 843: 65535});
    final r = await VictronModbusReader('127.0.0.1', port: port).read();
    expect(r.pvW, isNull);
    expect(r.gridW, -1);
    expect(r.batteryW, 256);
    expect(r.batterySocPct, isNull);
    expectSaneReading(r);
  });
  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    final port = await fakeRegisters({});
    await expectNoReading(() => VictronModbusReader('127.0.0.1', port: port).read());
  });
}
