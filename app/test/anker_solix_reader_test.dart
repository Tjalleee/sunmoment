// Anker SOLIX reader (lib/devices/readers/anker_solix.dart): addresses and
// signs from Anker's own ha-anker-solix-official YAML configs.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/anker_solix.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// Two registers, high word first, of a signed 32-bit value.
List<int> _i32(int v) {
  final u = v & 0xFFFFFFFF;
  return [u >> 16, u & 0xFFFF];
}

/// 10002–10014: pv, third-party pv, (10006–07), battery, load, grid, soc.
List<int> _storage({
  int pv = 0,
  int pv3 = 0,
  int bat = 0,
  int grid = 0,
  int soc = 50,
}) => [
  ..._i32(pv),
  ..._i32(pv3),
  0,
  0,
  ..._i32(bat),
  ..._i32(300),
  ..._i32(grid),
  soc,
];

Map<int, int> _regs(int start, List<int> v) => {
  for (var i = 0; i < v.length; i++) start + i: v[i],
};

/// A Modbus TCP fake that records the function codes; a missing register
/// answers exception 0x02.
Future<(int, List<int>)> _fake(Map<int, int> regs) async {
  final old = debugAllowLoopback;
  debugAllowLoopback = true;
  final fcs = <int>[];
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() async {
    debugAllowLoopback = old;
    await server.close();
  });
  server.listen((s) {
    var pending = <int>[];
    s.listen((data) {
      pending.addAll(data);
      while (pending.length >= 12) {
        final q = ByteData.sublistView(
          Uint8List.fromList(pending.sublist(0, 12)),
        );
        pending = pending.sublist(12);
        final fc = q.getUint8(7);
        fcs.add(fc);
        final a = q.getUint16(8), n = q.getUint16(10);
        final vals = [for (var i = 0; i < n; i++) regs[a + i]];
        final pdu = vals.any((v) => v == null)
            ? [fc | 0x80, 2]
            : [
                fc,
                n * 2,
                for (final v in vals.cast<int>()) ...[v >> 8, v & 255],
              ];
        final r = Uint8List(7 + pdu.length);
        ByteData.sublistView(r)
          ..setUint16(0, q.getUint16(0))
          ..setUint16(2, 0)
          ..setUint16(4, pdu.length + 1)
          ..setUint8(6, q.getUint8(6));
        r.setRange(7, r.length, pdu);
        s.add(r);
      }
    }, onError: (Object _) {});
  });
  return (server.port, fcs);
}

void main() {
  setUp(AnkerSolixReader.resetKnown);
  group('parse (pure)', () {
    test('storage: Anker signs kept as they are, pv = 10002 + 10004', () {
      final r = AnkerSolixReader.parse(
        _at,
        storage: _storage(pv: 1200, pv3: 350, bat: -800, grid: -450, soc: 76),
      );
      expect(r.source, 'Anker SOLIX');
      expect(r.pvW, 1550);
      expect(r.batteryW, -800); // charging: negative register
      expect(r.gridW, -450); // export: negative register
      expect(r.batterySocPct, 76);
    });

    test('storage: discharging and import are positive', () {
      final r = AnkerSolixReader.parse(
        _at,
        storage: _storage(bat: 600, grid: 1500, soc: 20),
      );
      expect(r.batteryW, 600);
      expect(r.gridW, 1500);
      expect(r.pvW, 0);
    });

    test('storage: nonsense is left out', () {
      final r = AnkerSolixReader.parse(
        _at,
        storage: _storage(pv: -500, bat: 200000, grid: 10, soc: 250),
      );
      expect(r.pvW, isNull);
      // Verbeteringen B9: a few watts below zero at night are 0 W.
      expect(
        AnkerSolixReader.parse(_at, storage: _storage(pv: -5, grid: 10)).pvW,
        0,
      );
      expect(r.batteryW, isNull);
      expect(r.gridW, 10);
      expect(r.batterySocPct, isNull);
    });

    test('storage: SoC only when everything else is nonsense', () {
      final r = AnkerSolixReader.parse(
        _at,
        storage: _storage(pv: -500, bat: 200000, grid: 200000, soc: 0),
      );
      expect(r.batterySocPct, 0);
    });

    test('meter: + is from the grid unless flipped', () {
      expect(AnkerSolixReader.parse(_at, meter: _i32(-1234)).gridW, -1234);
      expect(
        AnkerSolixReader.parse(_at, meter: _i32(-1234), flip: true).gridW,
        1234,
      );
      expect(AnkerSolixReader.parse(_at, meter: _i32(1234)).pvW, isNull);
    });

    test('nothing, short lists and garbage are rejected', () {
      for (final f in [
        () => AnkerSolixReader.parse(_at),
        () => AnkerSolixReader.parse(_at, storage: [1, 2, 3]),
        () => AnkerSolixReader.parse(_at, meter: [7]),
        () => AnkerSolixReader.parse(_at, meter: _i32(500000)),
        () => AnkerSolixReader.parse(
          _at,
          storage: _storage(pv: -500, bat: 200000, grid: -0x7FFFFFFF, soc: 250),
        ),
      ]) {
        expect(
          f,
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.unknownAnswer,
            ),
          ),
        );
      }
    });

    test('model text', () {
      // "A17C5" + NUL padding, two ASCII bytes per register.
      expect(
        AnkerSolixReader.modelText([0x4131, 0x3743, 0x3500, 0, 0]),
        'A17C5',
      );
      expect(AnkerSolixReader.modelText([0, 0, 0, 0, 0]), isNull);
      expect(AnkerSolixReader.modelText([0x01FF, 0, 0, 0, 0]), isNull);
    });
  });

  group('read over Modbus TCP', () {
    test('battery: only function 0x04, values and model', () async {
      final (port, fcs) = await _fake({
        ..._regs(
          kAnkerStorageStart,
          _storage(pv: 900, pv3: 100, bat: 250, grid: -40, soc: 64),
        ),
        ..._regs(kAnkerModel, [0x4131, 0x3743, 0x3500, 0, 0]),
      });
      final reader = AnkerSolixReader('127.0.0.1', port: port);
      // The model is read for the test report only (B32).
      final r = await runAsDeviceTest(reader.read);
      expect(r.pvW, 1000);
      expect(r.batteryW, 250);
      expect(r.gridW, -40);
      expect(r.batterySocPct, 64);
      expect(reader.info['model'], 'A17C5');
      expect(reader.foundUnit, 1);
      expect(fcs, isNotEmpty);
      expect(fcs.every((f) => f == 0x04), isTrue);
    });

    test('Smart Meter Gen 2: battery registers absent → meter', () async {
      final (port, fcs) = await _fake(_regs(kAnkerMeterPower, _i32(-2100)));
      final r = await AnkerSolixReader('127.0.0.1', port: port).read();
      expect(r.gridW, -2100);
      expect(r.batteryW, isNull);
      expect(fcs.every((f) => f == 0x04), isTrue);
      // Verbeteringen B32: the next round goes straight to the meter.
      final before = fcs.length;
      await AnkerSolixReader('127.0.0.1', port: port).read();
      expect(fcs.length - before, 1);
    });

    test('kind storage does not ask the meter', () async {
      final (port, fcs) = await _fake(_regs(kAnkerMeterPower, _i32(10)));
      await expectLater(
        AnkerSolixReader(
          '127.0.0.1',
          port: port,
          kind: AnkerSolixKind.storage,
        ).read(),
        throwsA(isA<DeviceException>()),
      );
      expect(fcs.length, 1); // storage only (no model outside a test)
    });

    test('kind meter does not ask the battery registers', () async {
      final (port, fcs) = await _fake({
        ..._regs(kAnkerStorageStart, _storage(grid: 999)),
        ..._regs(kAnkerMeterPower, _i32(77)),
      });
      final r = await AnkerSolixReader(
        '127.0.0.1',
        port: port,
        kind: AnkerSolixKind.meter,
      ).read();
      expect(r.gridW, 77);
      expect(fcs.length, 1); // meter only (no model outside a test)
    });

    test('no registers at all → unknownAnswer', () async {
      final (port, _) = await _fake({});
      await expectLater(
        AnkerSolixReader('127.0.0.1', port: port).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unknownAnswer,
          ),
        ),
      );
    });

    test('a public address is refused before connecting', () async {
      await expectLater(
        AnkerSolixReader('8.8.8.8').read(),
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
