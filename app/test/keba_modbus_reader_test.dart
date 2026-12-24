// KEBA P40 (20 December 2026): the registers and the examples of KEBA's
// own "Modbus TCP Programmers Guide V1.04" (kecontactp40modbustcp_pgen.pdf).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/keba_modbus.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

/// A fake P40: UINT32 registers, high word first; it refuses any read
/// that is not exactly 2 words (the guide: "not possible to read several
/// registers at once") and any function but 0x03.
Future<(ServerSocket, List<(int, int, int, int)>)> _fakeP40(
  Map<int, int> regs,
) async {
  final asked = <(int, int, int, int)>[];
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((s) {
    var b = <int>[];
    s.listen(
      (data) {
        b = [...b, ...data];
        while (b.length >= 12) {
          final f = Uint8List.fromList(b.sublist(0, 12));
          b = b.sublist(12);
          final d = ByteData.sublistView(f);
          final unit = f[6], fn = f[7], a = d.getUint16(8), n = d.getUint16(10);
          asked.add((unit, fn, a, n));
          final v = regs[a];
          final pdu = fn != 3 || n != 2 || v == null || unit != 255
              ? [fn | 0x80, 0x02]
              : [
                  fn,
                  4,
                  (v >> 24) & 255,
                  (v >> 16) & 255,
                  (v >> 8) & 255,
                  v & 255,
                ];
          final o = Uint8List(7 + pdu.length);
          ByteData.sublistView(o)
            ..setUint16(0, d.getUint16(0))
            ..setUint16(4, 1 + pdu.length);
          o[6] = unit;
          o.setRange(7, o.length, pdu);
          s.add(o);
        }
      },
      onError: (_) {},
      cancelOnError: true,
    );
  });
  return (server, asked);
}

void main() {
  test('[P] 1020 "Value 98661 … = 98.661 W"', () {
    final r = KebaModbusReader.parse(98661, _at);
    expect(r.evChargeW, closeTo(98.661, 1e-9));
    expect(r.source, 'KEBA');
    expect(r.gridW, isNull);
    for (final bad in [null, -1, 200000000000]) {
      expect(
        () => KebaModbusReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('[P] 1502 "Value 165 … 16.5 Wh"; below 1.2.1 the value is Wh', () {
    expect(
      KebaModbusReader.parseState(session: 165, firmware: 10300).sessionWh,
      16.5,
    );
    expect(KebaModbusReader.parseState(session: 165).sessionWh, 16.5);
    expect(
      KebaModbusReader.parseState(session: 165, firmware: 10200).sessionWh,
      165,
    );
  });

  test('1000 state and 1004 cable', () {
    expect(KebaModbusReader.parseState(state: 3, cable: 7), (
      carConnected: true,
      charging: true,
      sessionWh: null,
    ));
    expect(KebaModbusReader.parseState(state: 2, cable: 5).charging, isFalse);
    expect(KebaModbusReader.parseState(state: 1, cable: 3), (
      carConnected: false,
      charging: false,
      sessionWh: null,
    ));
    expect(
      KebaModbusReader.parseState(state: 1, cable: 0).carConnected,
      isFalse,
    );
    final err = KebaModbusReader.parseState(state: 4, cable: 9);
    expect((err.carConnected, err.charging), (null, null));
  });

  test('read(): one register per request, unit 255, FC 03 only', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (server, asked) = await _fakeP40({
      1000: 3,
      1004: 7,
      1018: 10300,
      1020: 11040000,
      1502: 53005,
    });
    addTearDown(server.close);
    final k = KebaModbusReader('127.0.0.1', port: server.port);
    expect((await k.read()).evChargeW, 11040);
    expect(k.lastState, (
      carConnected: true,
      charging: true,
      sessionWh: 5300.5,
    ));
    expect(k.foundUnit, 255);
    expect(asked.every((q) => q.$1 == 255 && q.$2 == 3 && q.$4 == 2), isTrue);
    expect(asked.map((q) => q.$3).toSet(), {1000, 1004, 1018, 1020, 1502});
  });

  test(
    'read(): no power register is no reading; other gaps are null',
    () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final (s1, _) = await _fakeP40({1000: 1});
      addTearDown(s1.close);
      await expectLater(
        KebaModbusReader('127.0.0.1', port: s1.port).read(),
        throwsA(isA<DeviceException>()),
      );
      final (s2, _) = await _fakeP40({1020: 0});
      addTearDown(s2.close);
      final k = KebaModbusReader('127.0.0.1', port: s2.port);
      expect((await k.read()).evChargeW, 0);
      expect(k.lastState, (
        carConnected: null,
        charging: null,
        sessionWh: null,
      ));
    },
  );
}
