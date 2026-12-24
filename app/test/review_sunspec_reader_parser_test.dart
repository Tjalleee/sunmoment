// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'package:sunmoment/devices/modbus/sunspec_map.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'review_reader_test_support.dart';

void main() {
  test('missing marker, truncated and empty PDU are controlled rejections', () async {
    for (final mode in [0, 1, 2]) {
      final port = await fakeRegisters({}, shortPdu: mode == 1, emptyPdu: mode == 2);
      await expectNoReading(SunSpecReader('127.0.0.1', ports: [port], unitIds: [1]).read);
    }
  });

  test('missing values and out-of-range values become empty', () {
    expectEmptyReading(SunSpecReader.toReading(SunSpecValues(), readerAt, null));
    for (final w in [double.nan, double.infinity, 1e300]) {
      final values = SunSpecValues()
        ..inverterW = w
        ..batteryW = w
        ..socPct = w;
      expectEmptyReading(SunSpecReader.toReading(values, readerAt, null));
    }
  });

  test('extreme negative inverter power is not fabricated zero', () {
    // SM-011 (22-12-2026): a real bug, fixed in the reader; unskipped.
    expectEmptyReading(SunSpecReader.toReading(
        SunSpecValues()..inverterW = -1e300, readerAt, null));
  });

  test('valid zeros and signed battery power survive; grid remains unverified', () {
    final values = SunSpecValues()
      ..inverterW = 0
      ..batteryW = -500
      ..socPct = 100
      ..meterW = -1000;
    final r = SunSpecReader.toReading(values, readerAt, null);
    expect(r.pvW, 0);
    expect(r.batteryW, -500);
    expect(r.batterySocPct, 100);
    expect(r.gridW, isNull);
  });

  test('short model and missing scale factor do not invent a reading', () {
    const model = SunSpecModel(101, 40002, 37);
    final raw = List<int>.filled(39, 0)
      ..[0] = 101
      ..[1] = 37
      ..[14] = 100
      ..[15] = 0x8000;
    for (final n in [0, 1, 2, 14, 15, 16, 38, 39]) {
      final values = SunSpecValues();
      readSunSpecModel(model, raw.sublist(0, n), values);
      expectEmptyReading(SunSpecReader.toReading(values, readerAt, null));
    }
  });

  test('wire control: valid marker, model and end marker yield correct watts', () async {
    final regs = <int, int>{
      40000: 0x5375, 40001: 0x6e53,
      for (var i = 0; i < 39; i++) 40002 + i: 0,
      40041: 0xffff, 40042: 0,
    }..addAll({40002: 101, 40003: 37, 40016: 250, 40017: 0});
    final port = await fakeRegisters(regs);
    final r = await SunSpecReader('127.0.0.1', ports: [port], unitIds: [1]).read();
    expect(r.pvW, 250);
    expectSaneReading(r);
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    final port = await fakeRegisters({});
    await expectNoReading(() => SunSpecReader('127.0.0.1', ports: [port], unitIds: [1]).read());
  });
}
