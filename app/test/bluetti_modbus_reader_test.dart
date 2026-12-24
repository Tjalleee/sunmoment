// BLUETTI (20 December 2026): Balco / EBOX / S Meter over Modbus TCP per
// BLUETTI's own register list (bluetti-modbus-tcp-slave, Cassandra V1.2).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/bluetti_modbus.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// A 32-bit value as two registers, low word first (the default).
List<int> _lo(int v) => [v & 0xFFFF, (v >> 16) & 0xFFFF];

/// float32 kW as two registers, low word first.
List<int> _fkw(double kw) {
  final b = ByteData(4)..setFloat32(0, kw);
  return [b.getUint16(2), b.getUint16(0)];
}

Map<int, int> _inv({
  int pv = 2400,
  int grid = -600,
  int v = 512,
  int a = 150,
  int soc = 73,
  int status = 2,
}) => {
  for (final (i, x) in [..._lo(pv), ..._lo(grid & 0xFFFFFFFF)].indexed)
    50004 + i: x,
  51002: v,
  51003: a,
  51004: soc,
  51005: 98,
  51006: status,
};

void main() {
  group('BLUETTI inverter [P]', () {
    test('PV, grid (low word first), battery = V × I with the status sign', () {
      final regs = _inv();
      List<int> at(int a, int n) => [for (var i = 0; i < n; i++) regs[a + i]!];
      final r = BluettiModbusReader.parseInverter(
        at(50004, 4),
        at(51002, 5),
        _at,
      );
      expect(r.pvW, 2400);
      expect(r.gridW, -600);
      expect(r.batteryW, closeTo(51.2 * 15.0, 1e-9), reason: '2 = discharging');
      expect(r.batterySocPct, 73);
      expect(r.source, 'BLUETTI');
      final c = BluettiModbusReader.parseInverter(null, [
        512,
        150,
        73,
        98,
        1,
      ], _at);
      expect(c.batteryW, closeTo(-768, 1e-9), reason: '1 = charging');
      expect(
        BluettiModbusReader.parseInverter(null, [
          512,
          0,
          73,
          98,
          0,
        ], _at).batteryW,
        0,
      );
      expect(
        BluettiModbusReader.parseInverter(null, [
          512,
          10,
          73,
          98,
          9,
        ], _at).batteryW,
        isNull,
        reason: 'an unknown status says no sign',
      );
    });
    test('word order and grid sign are configurable', () {
      final hi = [0, 2400, 0xFFFF, 0xFDA8]; // 2400, −600 high word first
      final r = BluettiModbusReader.parseInverter(
        hi,
        null,
        _at,
        order: WordOrder.highFirst,
        flipGrid: true,
      );
      expect(r.pvW, 2400);
      expect(r.gridW, 600);
    });
    test('nothing, or SoC above 100 alone, is no reading', () {
      expect(
        () => BluettiModbusReader.parseInverter(null, null, _at),
        throwsA(isA<DeviceException>()),
      );
      expect(
        () =>
            BluettiModbusReader.parseInverter(null, [512, 0, 140, 98, 7], _at),
        throwsA(isA<DeviceException>()),
      );
    });
  });

  group('BLUETTI S Meter [P]', () {
    test('Total active power kW → W; offline is no reading', () {
      expect(
        BluettiModbusReader.parseMeter([0x4], _fkw(1.25), _at).gridW,
        closeTo(1250, 1e-3),
      );
      expect(
        BluettiModbusReader.parseMeter(
          [0x4],
          _fkw(-0.8),
          _at,
          flipGrid: true,
        ).gridW,
        closeTo(800, 1e-3),
      );
      expect(
        BluettiModbusReader.parseMeter(null, _fkw(0.5), _at).gridW,
        closeTo(500, 1e-3),
      );
      for (final (s, t) in [
        ([0x0], _fkw(1.0)),
        ([0x4], null),
        ([0x4], _fkw(double.nan)),
        ([0x4], _fkw(500)),
      ]) {
        expect(
          () => BluettiModbusReader.parseMeter(s, t, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('BLUETTI read()', () {
    test('Balco: 50004+ and 51002+, unit 1', () async {
      final port = await fakeRegisters(_inv(grid: 900, status: 1));
      final reader = BluettiModbusReader('127.0.0.1', port: port);
      final r = await reader.read();
      expect(r.gridW, 900);
      expect(r.batteryW, closeTo(-768, 1e-9));
      expect(reader.foundUnit, 1);
    });
    test('a model without the pack registers (0x02): the rest', () async {
      final regs = _inv()..removeWhere((k, _) => k >= 51000);
      final port = await fakeRegisters(regs);
      final r = await BluettiModbusReader('127.0.0.1', port: port).read();
      expect(r.pvW, 2400);
      expect(r.batterySocPct, isNull);
    });
    test('S Meter: 55111 and 55158', () async {
      final f = _fkw(-2.1);
      final port = await fakeRegisters({55111: 0x4, 55158: f[0], 55159: f[1]});
      final r = await BluettiModbusReader(
        '127.0.0.1',
        port: port,
        kind: BluettiKind.meter,
      ).read();
      expect(r.gridW, closeTo(-2100, 1e-2));
    });
    test('nothing there, or a short answer, is no reading', () async {
      final port = await fakeRegisters({});
      await expectNoReading(
        () => BluettiModbusReader('127.0.0.1', port: port).read(),
      );
      final s = await fakeRegisters(_inv(), shortPdu: true);
      await expectNoReading(
        () => BluettiModbusReader('127.0.0.1', port: s).read(),
      );
    });
  });
}
