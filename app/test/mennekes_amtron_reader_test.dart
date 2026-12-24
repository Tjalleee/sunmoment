// MENNEKES AMTRON (21 December 2026): the registers of MENNEKES's own
// "AMTRON 4You 500 / 4Business 700 - Modbus TCP Server - Data Points"
// v1.5; see readers/mennekes_amtron.dart. The PDF has no example values.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/mennekes_amtron.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

/// A fake AMTRON: 16-bit holding registers, unit 1; anything else is
/// exception 0x02.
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

Map<int, int> _regs({
  int power = 11040,
  int? vehicle = 3,
  int ocpp = 3,
  int session = 5300,
}) => {
  kAmtronRegPower: (power & 0xFFFFFFFF) >> 16,
  kAmtronRegPower + 1: power & 0xFFFF,
  kAmtronRegVehicle: ?vehicle,
  kAmtronRegOcpp: ocpp,
  kAmtronRegSession: session >> 16,
  kAmtronRegSession + 1: session & 0xFFFF,
};

void main() {
  test('[P] 122 "C = EV charging": the power; otherwise 0', () {
    final r = MennekesAmtronReader.parse(7200, 3, _at);
    expect(r.evChargeW, 7200);
    expect(r.source, 'MENNEKES');
    expect(r.gridW, isNull);
    // D (ventilation required) still charges.
    expect(MennekesAmtronReader.parse(3600, 4, _at).evChargeW, 3600);
    // A, B, E: not charging, a meter's idle watts are not shown.
    for (final v in [1, 2, 5]) {
      expect(MennekesAmtronReader.parse(12, v, _at).evChargeW, 0, reason: '$v');
    }
    // No vehicle state: the power as it is; below 0 is 0.
    expect(MennekesAmtronReader.parse(1500, null, _at).evChargeW, 1500);
    expect(MennekesAmtronReader.parse(-3, 3, _at).evChargeW, 0);
  });

  test('no or absurd power is no reading', () {
    for (final bad in [null, 200000, -200000]) {
      expect(
        () => MennekesAmtronReader.parse(bad, 3, _at),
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

  test('[P] state: A no car, B connected, C/D charging, E unknown', () {
    expect(MennekesAmtronReader.parseState(vehicle: 1), (
      carConnected: false,
      charging: false,
      ocppStatus: null,
      sessionWh: null,
    ));
    expect(MennekesAmtronReader.parseState(vehicle: 2, ocpp: 2), (
      carConnected: true,
      charging: false,
      ocppStatus: 2,
      sessionWh: null,
    ));
    final e = MennekesAmtronReader.parseState(vehicle: 5, ocpp: 42);
    expect((e.carConnected, e.charging, e.ocppStatus), (null, null, null));
  });

  test('read(): FC 03 only, unit 1, registers 104, 122, 220, 716', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (server, asked) = await _fake(_regs());
    addTearDown(server.close);
    final m = MennekesAmtronReader(
      '127.0.0.1',
      port: server.port,
      withState: true,
      now: () => _at,
    );
    expect((await m.read()).evChargeW, 11040);
    expect(m.lastState, (
      carConnected: true,
      charging: true,
      ocppStatus: 3,
      sessionWh: 5300.0,
    ));
    expect(m.foundUnit, 1);
    expect(asked.every((q) => q.$1 == 1 && q.$2 == 3), isTrue);
    expect(asked.map((q) => q.$3).toSet(), {104, 122, 220, 716});
    // Verbeteringen B25: a live round reads only power and vehicle state.
    asked.clear();
    await MennekesAmtronReader('127.0.0.1', port: server.port).read();
    expect(asked.map((q) => q.$3).toSet(), {122, 220});
  });

  test('B27: an unknown vehicle state does not hide the power', () {
    expect(MennekesAmtronReader.parse(7000, 0, _at).evChargeW, 7000);
    expect(MennekesAmtronReader.parse(7000, 9, _at).evChargeW, 7000);
    expect(MennekesAmtronReader.parse(7000, 2, _at).evChargeW, 0);
    expect(MennekesAmtronReader.parse(7000, 5, _at).evChargeW, 0);
  });

  test('read(): car connected, not charging → 0; no power register → '
      'no reading', () async {
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final (s1, _) = await _fake(_regs(power: 8, vehicle: 2, ocpp: 5));
    addTearDown(s1.close);
    expect(
      (await MennekesAmtronReader('127.0.0.1', port: s1.port).read()).evChargeW,
      0,
    );
    final (s2, _) = await _fake({kAmtronRegVehicle: 1});
    addTearDown(s2.close);
    await expectLater(
      MennekesAmtronReader('127.0.0.1', port: s2.port).read(),
      throwsA(isA<DeviceException>()),
    );
  });

  test('never to an address outside the home network', () async {
    await expectLater(
      MennekesAmtronReader('203.0.113.7').read(),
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
