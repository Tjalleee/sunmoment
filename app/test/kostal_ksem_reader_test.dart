// KOSTAL KSEM (21 December 2026): the registers and the example of
// KOSTAL's own "KSEM G1/G2 Interface Description MODBUS"
// (BA_KOSTAL_Interface_KSEM_EN.pdf); see readers/kostal_ksem.dart.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/kostal_ksem.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

/// A fake KSEM: 16-bit holding registers; any function but 0x03, another
/// unit, or a register it does not have is exception 0x02.
Future<(ServerSocket, List<(int, int, int, int)>)> _fakeKsem(
  Map<int, int> regs, {
  int unit = 1,
}) async {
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
          final u = f[6], fn = f[7], a = d.getUint16(8), n = d.getUint16(10);
          asked.add((u, fn, a, n));
          final ok =
              fn == 3 &&
              u == unit &&
              [for (var i = a; i < a + n; i++) regs[i]].every((v) => v != null);
          final pdu = ok
              ? [
                  fn,
                  n * 2,
                  for (var i = a; i < a + n; i++) ...[
                    regs[i]! >> 8,
                    regs[i]! & 255,
                  ],
                ]
              : [fn | 0x80, 0x02];
          final o = Uint8List(7 + pdu.length);
          ByteData.sublistView(o)
            ..setUint16(0, d.getUint16(0))
            ..setUint16(4, 1 + pdu.length);
          o[6] = u;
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

/// A uint32 of 0.1 W as two registers, high word first.
List<int> _u32(int v) => [v >> 16, v & 0xFFFF];

void main() {
  test('[P] "Active power+ [W] = ({register 0} · 2^16 + {register 1}) · '
      '0.1"; the grid is (+) − (−)', () {
    // KOSTAL's byte example 0x00 0x23 0x00 0x44 = 2293828 → 229382.8 W is
    // larger than any home: no reading.
    expect(
      () => KostalKsemReader.parse([0x23, 0x44, 0, 0], _at),
      throwsA(isA<DeviceException>()),
    );
    // 1234.5 W taken, nothing fed in.
    final r = KostalKsemReader.parse([..._u32(12345), ..._u32(0)], _at);
    expect(r.gridW, closeTo(1234.5, 1e-9));
    expect(r.source, 'KOSTAL');
    expect(r.pvW, isNull);
    // 2.5 kW fed in: − (into the grid), no flip needed (OBIS 2.4.0).
    expect(
      KostalKsemReader.parse([..._u32(0), ..._u32(25000)], _at).gridW,
      closeTo(-2500, 1e-9),
    );
    // A high word: 70000 W does not fit 16 bits.
    expect(
      KostalKsemReader.parse([..._u32(700000), ..._u32(0)], _at).gridW,
      closeTo(70000, 1e-9),
    );
  });

  test('short or absurd answers are no reading', () {
    for (final bad in [
      <int>[],
      [0, 1, 0],
      [..._u32(0), ..._u32(1100000)],
    ]) {
      expect(
        () => KostalKsemReader.parse(bad, _at),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unknownAnswer,
          ),
        ),
        reason: '$bad',
      );
    }
  });

  test('read(): one FC 03 request of 0x0000–0x0003, unit 1', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final p = _u32(3105), m = _u32(870);
    final (server, asked) = await _fakeKsem({
      0: p[0],
      1: p[1],
      2: m[0],
      3: m[1],
    });
    addTearDown(server.close);
    final k = KostalKsemReader('127.0.0.1', port: server.port, now: () => _at);
    final r = await k.read();
    expect(r.gridW, closeTo(223.5, 1e-9));
    expect(k.foundUnit, 1);
    expect(asked, [(1, 3, 0, 4)]);
  });

  test('read(): another unit id as set by the user', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (server, asked) = await _fakeKsem({
      0: 0,
      1: 0,
      2: 0,
      3: 5000,
    }, unit: 71);
    addTearDown(server.close);
    final r = await KostalKsemReader(
      '127.0.0.1',
      port: server.port,
      unit: 71,
    ).read();
    expect(r.gridW, closeTo(-500, 1e-9));
    expect(asked.single.$1, 71);
    // The wrong unit: a Modbus exception, an unknown answer.
    await expectLater(
      KostalKsemReader('127.0.0.1', port: server.port).read(),
      throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.unknownAnswer,
        ),
      ),
    );
  });

  test('never to an address outside the home network', () async {
    await expectLater(
      KostalKsemReader('8.8.8.8').read(),
      throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.notPrivate,
        ),
      ),
    );
  });
}
