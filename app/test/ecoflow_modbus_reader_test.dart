// EcoFlow STREAM (20 December 2026): Modbus TCP per EcoFlow's own
// ha-ecoflow-official (registers_schema.py, const.py, modbus_client.py).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/ecoflow_modbus.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// A float32 as two registers, high word first (struct.pack(">f")).
List<int> _f(double v) {
  final b = ByteData(4)..setFloat32(0, v);
  return [b.getUint16(0), b.getUint16(2)];
}

/// The 9 registers 0x0206–0x020E.
List<int> _flow({
  double load = 900,
  double grid = -1200,
  double pv = 3500,
  double bat = -1400,
  int soc = 47,
}) => [..._f(load), ..._f(grid), ..._f(pv), ..._f(bat), soc];

Map<int, int> _regs(List<int> flow, {int? master = 1, int base = 40001}) => {
  for (var i = 0; i < flow.length; i++) base + 0x0206 + i: flow[i],
  base + 0x1001: ?master,
};

void main() {
  group('EcoFlow parse [P]', () {
    // EcoFlow Local API guide (Koppel-9 D): grid "Positive for grid
    // import"; battery "Positive for charging; negative for discharging".
    test('grid, PV, battery, SoC from S2; signs as EcoFlow documents', () {
      final r = EcoflowModbusReader.parse(_flow(), _at);
      expect(r.gridW, closeTo(-1200, 1e-3));
      expect(r.pvW, closeTo(3500, 1e-3));
      // −1400 on EcoFlow = discharging = + in the app.
      expect(r.batteryW, closeTo(1400, 1e-3));
      expect(r.batterySocPct, 47);
      expect(r.source, 'EcoFlow');
    });
    test('both signs can still be turned around', () {
      final r = EcoflowModbusReader.parse(
        _flow(),
        _at,
        flipGrid: true,
        flipBattery: true,
      );
      expect(r.gridW, closeTo(1200, 1e-3));
      expect(r.batteryW, closeTo(-1400, 1e-3));
    });
    test('NaN, nonsense, negative PV, SoC above 100', () {
      final r = EcoflowModbusReader.parse(
        _flow(grid: double.nan, pv: -20, bat: 250000, soc: 62),
        _at,
      );
      expect(r.gridW, isNull);
      expect(r.pvW, 0, reason: 'Verbeteringen B9: a few watts below 0 is 0');
      expect(r.batteryW, isNull);
      expect(r.batterySocPct, 62);
      expect(
        () => EcoflowModbusReader.parse(
          _flow(grid: double.infinity, pv: -500, bat: 250000, soc: 140),
          _at,
        ),
        throwsA(isA<DeviceException>()),
      );
    });
    test('too few registers', () {
      expect(
        () => EcoflowModbusReader.parse([1, 2, 3], _at),
        throwsA(isA<DeviceException>()),
      );
    });
  });

  group('EcoFlow read()', () {
    test('address = 40001 + offset, unit 1, holding registers', () async {
      final port = await fakeRegisters(_regs(_flow(grid: 640, bat: 800)));
      final reader = EcoflowModbusReader('127.0.0.1', port: port);
      final r = await reader.read();
      expect(r.gridW, closeTo(640, 1e-3));
      expect(r.batteryW, closeTo(-800, 1e-3)); // charging 800 W
      expect(r.batterySocPct, 47);
      expect(reader.foundUnit, 1);
    });
    test('no master flag register: read as is', () async {
      final port = await fakeRegisters(_regs(_flow(), master: null));
      expect(
        (await EcoflowModbusReader('127.0.0.1', port: port).read()).pvW,
        closeTo(3500, 1e-3),
      );
    });
    test('a member that is not the master is no reading', () async {
      final port = await fakeRegisters(_regs(_flow(), master: 0));
      await expectLater(
        EcoflowModbusReader('127.0.0.1', port: port).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.detail,
            'detail',
            'not master',
          ),
        ),
      );
    });
    test(
      'another address offset (configurable as in their config flow)',
      () async {
        final port = await fakeRegisters(_regs(_flow(), base: 0));
        expect(
          (await EcoflowModbusReader(
            '127.0.0.1',
            port: port,
            addressOffset: 0,
          ).read()).batterySocPct,
          47,
        );
      },
    );
    test('wrong offset or a short answer is no reading', () async {
      final port = await fakeRegisters(_regs(_flow(), base: 0));
      await expectNoReading(
        () => EcoflowModbusReader('127.0.0.1', port: port).read(),
      );
      final shortPort = await fakeRegisters(_regs(_flow()), shortPdu: true);
      await expectNoReading(
        () => EcoflowModbusReader('127.0.0.1', port: shortPort).read(),
      );
    });
    test('never outside the home network', () async {
      await expectLater(
        EcoflowModbusReader('8.8.4.4').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.notPrivate,
          ),
        ),
      );
    });
  });
}
