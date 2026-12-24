// GoodWe Modbus TCP reader (koppel-onderzoek F, route A). Register numbers,
// types and the battery mode codes come from GoodWe's "Third-Party EMS
// Protocol MODBUS_V0.1.13" §8. The document gives no example answers, so
// the register values below are made for the test.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/goodwe_modbus.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// A fake GoodWe that answers 0x03 from [regs] and records every request
/// as (unit, function, address, count). A missing register → exception 2.
Future<(int, List<(int, int, int, int)>)> _fake(Map<int, int> regs) async {
  allowTestLoopback();
  final seen = <(int, int, int, int)>[];
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final clients = <Socket>{};
  addTearDown(() async {
    for (final c in clients.toList()) {
      c.destroy();
    }
    await server.close();
  });
  server.listen((s) {
    clients.add(s);
    var pending = <int>[];
    s.listen(
      (data) {
        pending.addAll(data);
        while (pending.length >= 12) {
          final b = Uint8List.fromList(pending.sublist(0, 12));
          pending = pending.sublist(12);
          final q = ByteData.sublistView(b);
          final fc = b[7], addr = q.getUint16(8), n = q.getUint16(10);
          seen.add((b[6], fc, addr, n));
          final vals = [for (var i = 0; i < n; i++) regs[addr + i]];
          final pdu = fc != 0x03 || vals.any((v) => v == null)
              ? <int>[fc | 0x80, fc != 0x03 ? 1 : 2]
              : <int>[
                  fc,
                  n * 2,
                  for (final v in vals.cast<int>()) ...[v >> 8, v & 255],
                ];
          final reply = Uint8List(7 + pdu.length);
          ByteData.sublistView(reply)
            ..setUint16(0, q.getUint16(0))
            ..setUint16(2, 0)
            ..setUint16(4, pdu.length + 1);
          reply[6] = b[6];
          reply.setRange(7, reply.length, pdu);
          s.add(reply);
        }
      },
      onError: (Object _) {},
      onDone: () => clients.remove(s),
    );
  });
  return (server.port, seen);
}

/// A full set: PV 3200 W, battery charging 1500 W at 64 %, taking 1000 W
/// from the grid (GoodWe's meter says −1000 for that: + is fed in, see
/// goodwe_modbus.dart; S32, high word first).
Map<int, int> _full({int mode = 3}) => {
  35301: 0x0000, 35302: 3200, // PV Total Power U32
  35182: 0xFFFF, 35183: 0xFA24, // Battery1 Power S32 = −1500
  35184: mode, // Battery1 Mode
  37007: 64, // BMS1 SOC
  36025: 0xFFFF, 36026: 0xFC18, // Meter Total Active Power S32 = −1000
};

void main() {
  group('parse', () {
    test('battery sign comes from the mode register', () {
      LiveReading p(int mode, List<int> w) =>
          GoodWeModbusReader.parse(battery: [...w, mode], soc: [50], at: _at);
      expect(p(2, [0, 1500]).batteryW, 1500); // Discharging → +
      expect(p(2, [0xFFFF, 0xFA24]).batteryW, 1500); // sign of P ignored
      expect(p(3, [0, 1500]).batteryW, -1500); // Charging → −
      expect(p(3, [0xFFFF, 0xFA24]).batteryW, -1500);
      expect(p(1, [0, 7]).batteryW, 0); // Standby
      expect(p(1, [0, 7]).batterySocPct, 50);
      expect(p(9, [0, 1500]).batteryW, isNull); // unknown mode: no guess
      expect(p(9, [0, 1500]).batterySocPct, 50);
    });

    test('mode 0 (no battery) drops battery power and SoC', () {
      final r = GoodWeModbusReader.parse(
        pv: [0, 800],
        battery: [0, 0, 0],
        soc: [0],
        at: _at,
      );
      expect(r.batteryW, isNull);
      expect(r.batterySocPct, isNull);
      expect(r.pvW, 800);
    });

    test('grid: GoodWe + is fed in (our −), flip turns it round', () {
      final take = [0xFFFF, 0xFC18]; // −1000 on GoodWe's meter = taken
      expect(GoodWeModbusReader.parse(meter: take, at: _at).gridW, 1000);
      expect(
        GoodWeModbusReader.parse(meter: take, flip: true, at: _at).gridW,
        -1000,
      );
      expect(GoodWeModbusReader.parse(meter: [0, 2500], at: _at).gridW, -2500);
    });

    test('word order: high first by default, low first when asked', () {
      expect(
        GoodWeModbusReader.parse(pv: [0x0001, 0x0002], at: _at).pvW,
        65538,
      );
      expect(
        GoodWeModbusReader.parse(
          pv: [0x0002, 0x0001],
          order: WordOrder.lowFirst,
          at: _at,
        ).pvW,
        65538,
      );
      expect(
        GoodWeModbusReader.parse(
          meter: [0xFC18, 0xFFFF],
          order: WordOrder.lowFirst,
          at: _at,
        ).gridW,
        1000,
      );
    });

    test('nonsense is dropped', () {
      final r = GoodWeModbusReader.parse(
        pv: [0, 100],
        meter: [0x7FFF, 0xFFFF],
        battery: [0x0010, 0, 2],
        soc: [150],
        at: _at,
      );
      expect(r.pvW, 100);
      expect(r.gridW, isNull);
      expect(r.batteryW, isNull); // 1 048 576 W
      expect(r.batterySocPct, isNull);
      expect(r.source, 'GoodWe');
    });

    test('nothing there, wrong lengths or only nonsense: unknownAnswer', () {
      Matcher fault() => throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.unknownAnswer,
        ),
      );
      expect(() => GoodWeModbusReader.parse(at: _at), fault());
      expect(
        () => GoodWeModbusReader.parse(
          pv: [1],
          battery: [0, 1],
          soc: [],
          meter: [1, 2, 3],
          at: _at,
        ),
        fault(),
      );
      expect(
        () => GoodWeModbusReader.parse(pv: [0xFFFF, 0xFFFF], at: _at),
        fault(),
      );
    });
  });

  group('read', () {
    test(
      'full set over 0x03 to unit 247 at the documented addresses',
      () async {
        final (port, seen) = await _fake(_full());
        final reader = GoodWeModbusReader(
          '127.0.0.1',
          port: port,
          now: () => _at,
        );
        final r = await reader.read();
        expect(r.pvW, 3200);
        expect(r.batteryW, -1500);
        expect(r.batterySocPct, 64);
        expect(r.gridW, 1000);
        expect(r.source, 'GoodWe');
        expect(r.at, _at);
        expect(reader.foundUnit, 247);
        expect(reader.source, 'GoodWe');
        expect(seen.every((q) => q.$1 == 247 && q.$2 == 0x03), isTrue);
        expect(
          {for (final q in seen) (q.$3, q.$4)},
          {(35301, 2), (35182, 3), (37007, 1), (36025, 2)},
        );
      },
    );

    test('no meter, no battery registers: the rest is still read', () async {
      final (port, _) = await _fake({35301: 0, 35302: 450});
      final r = await GoodWeModbusReader('127.0.0.1', port: port).read();
      expect(r.pvW, 450);
      expect(r.gridW, isNull);
      expect(r.batteryW, isNull);
      expect(r.batterySocPct, isNull);
    });

    test('flip and unit are passed on', () async {
      final (port, seen) = await _fake(_full(mode: 2));
      final r = await GoodWeModbusReader(
        '127.0.0.1',
        port: port,
        unit: 1,
        flip: true,
      ).read();
      // Unit 1 is not 247: the fake still answers, the request says 1.
      expect(seen.first.$1, 1);
      expect(r.gridW, -1000);
      expect(r.batteryW, 1500);
    });

    test('no registers at all: a controlled rejection', () async {
      final (port, _) = await _fake({});
      await expectNoReading(GoodWeModbusReader('127.0.0.1', port: port).read);
      await expectLater(
        GoodWeModbusReader('127.0.0.1', port: port).read(),
        throwsA(isA<DeviceException>()),
      );
    });

    test('truncated and empty answers are controlled rejections', () async {
      for (final mode in [1, 2]) {
        final port = await fakeRegisters(
          _full(),
          shortPdu: mode == 1,
          emptyPdu: mode == 2,
        );
        await expectNoReading(GoodWeModbusReader('127.0.0.1', port: port).read);
      }
    });

    test('a public address is never contacted', () async {
      await expectLater(
        GoodWeModbusReader('8.8.8.8').read(),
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
