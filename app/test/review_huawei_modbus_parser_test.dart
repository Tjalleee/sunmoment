// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'review_reader_test_support.dart';

void main() {
  test('missing registers, truncated and empty PDU are controlled rejections', () async {
    for (final mode in [0, 1, 2]) {
      final port = await fakeRegisters({}, shortPdu: mode == 1, emptyPdu: mode == 2);
      await expectNoReading(HuaweiModbusReader('127.0.0.1', port: port, unit: 1, settle: Duration.zero).read);
    }
  });

  test('register magnitude and out-of-range SOC are not exposed', () async {
    final port = await fakeRegisters({32064: 0x7fff, 32065: 0xffff, 37113: 0xffff, 37114: 0xff00, 37760: 65535});
    final r = await HuaweiModbusReader('127.0.0.1', port: port, unit: 1, settle: Duration.zero).read();
    expect(r.pvW, isNull);
    expect(r.gridW, 256);
    expect(r.batterySocPct, isNull);
    expectSaneReading(r);
  });

  test('extreme negative PV register is not real zero', () async {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    final port = await fakeRegisters({32064: 0x8000, 32065: 0});
    await expectNoReading(HuaweiModbusReader('127.0.0.1', port: port,
        unit: 1, settle: Duration.zero).read);
  });
  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    final port = await fakeRegisters({});
    await expectNoReading(() => HuaweiModbusReader('127.0.0.1', port: port, unit: 1, settle: Duration.zero).read());
  });
}
