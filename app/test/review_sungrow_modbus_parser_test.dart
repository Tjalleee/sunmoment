// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/sungrow_modbus.dart';
import 'review_reader_test_support.dart';

void main() {
  test('missing registers, truncated and empty PDU are controlled rejections', () async {
    for (final mode in [0, 1, 2]) {
      final port = await fakeRegisters({}, shortPdu: mode == 1, emptyPdu: mode == 2);
      await expectNoReading(SungrowModbusReader('127.0.0.1', port: port).read);
    }
  });

  test('register magnitude and out-of-range SOC are not exposed', () async {
    final port = await fakeRegisters({5016: 0xffff, 5017: 0xffff, 5213: 0xff00, 5214: 0xffff, 5600: 0xffff, 5601: 0x7fff, 13022: 65535});
    final r = await SungrowModbusReader('127.0.0.1', port: port).read();
    expect(r.pvW, isNull);
    expect(r.gridW, isNull);
    expect(r.batteryW, -256);
    expect(r.batterySocPct, isNull);
    expectSaneReading(r);
  });
  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    final port = await fakeRegisters({});
    await expectNoReading(() => SungrowModbusReader('127.0.0.1', port: port).read());
  });
}
