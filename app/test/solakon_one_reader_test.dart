// SOLAKON ONE (21 December 2026): the registers and signs of Solakon's own
// "Solakon ONE Modbus Protokoll v.02/26"; see readers/solakon_one.dart.
// The PDF has no example values, so these are made up.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

/// A fake Solakon ONE: 16-bit holding registers; any function but 0x03,
/// another unit, or a register it does not have is exception 0x02.
Future<(ServerSocket, List<(int, int, int, int)>)> _fake(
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
          final u = f[6], fn = f[7], a = d.getUint16(8), n = d.getUint16(10);
          asked.add((u, fn, a, n));
          final ok =
              fn == 3 &&
              u == 1 &&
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

/// An I32 as two registers, high word first.
List<int> _i32(int v) {
  final u = v & 0xFFFFFFFF;
  return [u >> 16, u & 0xFFFF];
}

Map<int, int> _regs({
  int pv = 820,
  int bat = 300,
  int soc = 64,
  int? meter = -150,
}) => {
  kSolakonRegPv: _i32(pv)[0],
  kSolakonRegPv + 1: _i32(pv)[1],
  kSolakonRegBattery: _i32(bat)[0],
  kSolakonRegBattery + 1: _i32(bat)[1],
  kSolakonRegSoc: soc,
  if (meter != null) ...{
    kSolakonRegMeter: _i32(meter)[0],
    kSolakonRegMeter + 1: _i32(meter)[1],
  },
};

void main() {
  test('[P] signs: 39162 "> 0: Laden", 39168 "> 0: Einspeisung ins Netz"; '
      'turned into the app\'s', () {
    // Charging 300 W from the panels, 150 W taken from the grid.
    final r = SolakonOneReader.parse(
      _at,
      pv: _i32(820),
      battery: _i32(300),
      soc: [64],
      meter: _i32(-150),
    );
    expect(r.pvW, 820);
    expect(r.batteryW, -300); // − charging
    expect(r.batterySocPct, 64);
    expect(r.gridW, 150); // + from the grid
    expect(r.source, 'Solakon');
    // Discharging 400 W, feeding 250 W in.
    final d = SolakonOneReader.parse(
      _at,
      battery: _i32(-400),
      meter: _i32(250),
    );
    expect(d.batteryW, 400);
    expect(d.gridW, -250);
    expect(d.pvW, isNull);
  });

  test('flipGrid turns only the meter around', () {
    final r = SolakonOneReader.parse(
      _at,
      battery: _i32(300),
      meter: _i32(250),
      flipGrid: true,
    );
    expect(r.gridW, 250);
    expect(r.batteryW, -300);
  });

  test('word order low first on request', () {
    final hi = _i32(70000);
    final r = SolakonOneReader.parse(
      _at,
      pv: [hi[1], hi[0]],
      order: WordOrder.lowFirst,
    );
    expect(r.pvW, 70000);
  });

  test('nothing usable, absurd or short: no reading / dropped', () {
    expect(
      () => SolakonOneReader.parse(_at),
      throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.unknownAnswer,
        ),
      ),
    );
    expect(
      () => SolakonOneReader.parse(
        _at,
        pv: _i32(250000),
        battery: [1],
        soc: [101],
      ),
      throwsA(isA<DeviceException>()),
    );
    // A large negative PV power is not what panels give; a few watts
    // below zero at night is 0 (Verbeteringen B9).
    expect(SolakonOneReader.parse(_at, pv: _i32(-500), soc: [50]).pvW, isNull);
    expect(SolakonOneReader.parse(_at, pv: _i32(-5), soc: [50]).pvW, 0);
  });

  test('read(): FC 03 only, unit 1, one value per request', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (server, asked) = await _fake(_regs());
    addTearDown(server.close);
    final s = SolakonOneReader('127.0.0.1', port: server.port, now: () => _at);
    final r = await s.read();
    expect(
      (r.pvW, r.batteryW, r.batterySocPct, r.gridW),
      (820.0, -300.0, 64.0, 150.0),
    );
    expect(s.foundUnit, 1);
    expect(asked.every((q) => q.$1 == 1 && q.$2 == 3), isTrue);
    expect(asked.map((q) => (q.$3, q.$4)).toSet(), {
      (kSolakonRegPv, 2),
      (kSolakonRegBattery1Power, 2), // not there in this fake: then 39162
      (kSolakonRegBattery, 2),
      (kSolakonRegSoc, 1),
      (kSolakonRegMeter, 2),
    });
  });

  test('read(): 39230 (Battery 1 Power, as Solakon\'s own integration) '
      'comes first', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final regs = _regs()
      ..[kSolakonRegBattery1Power] = _i32(450)[0]
      ..[kSolakonRegBattery1Power + 1] = _i32(450)[1];
    final (server, asked) = await _fake(regs);
    addTearDown(server.close);
    final r = await SolakonOneReader('127.0.0.1', port: server.port).read();
    expect(r.batteryW, -450); // + charging on Solakon: − in the app
    expect(asked.any((q) => q.$3 == kSolakonRegBattery), isFalse);
  });

  test('read(): no meter register is no grid value; hasMeter: false does '
      'not ask', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (server, asked) = await _fake(_regs(meter: null));
    addTearDown(server.close);
    expect(
      (await SolakonOneReader('127.0.0.1', port: server.port).read()).gridW,
      isNull,
    );
    asked.clear();
    final r = await SolakonOneReader(
      '127.0.0.1',
      port: server.port,
      hasMeter: false,
    ).read();
    expect(r.gridW, isNull);
    expect(asked.any((q) => q.$3 == kSolakonRegMeter), isFalse);
  });

  test('never to an address outside the home network', () async {
    await expectLater(
      SolakonOneReader('1.1.1.1').read(),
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
