// KEBA P30 (20 December 2026): the fields and units of KEBA's own "UDP
// Programmers Guide V2.05" (kecontactp30udp_pgen.pdf). Its example
// answers are pictures, so the bodies here are built from its tables.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/keba_udp.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

const _r2 = {
  'ID': '2',
  'State': 3,
  'Error1': 0,
  'Error2': 0,
  'Plug': 7,
  'Enable sys': 1,
  'Max curr': 16000,
  'Serial': '12345678',
  'Sec': 1000,
};
const _r3 = {
  'ID': '3',
  'U1': 230,
  'U2': 231,
  'U3': 229,
  'I1': 16000,
  'I2': 16000,
  'I3': 16000,
  'P': 11040000,
  'PF': 999,
  'E pres': 53005,
  'E total': 9876543,
  'Serial': '12345678',
  'Sec': 1000,
};

void main() {
  test('report 3: P in mW → W', () {
    final r = KebaUdpReader.parse(_r3, _at);
    expect(r.evChargeW, 11040);
    expect(r.source, 'KEBA');
    expect(r.gridW, isNull);
    expect(
      KebaUdpReader.parse({'ID': 3, 'P': '98661'}, _at).evChargeW,
      closeTo(98.661, 1e-9),
      reason: 'a number sent as text is read too',
    );
  });

  test('report 3 without P, negative or absurd P: no reading', () {
    for (final bad in [
      <String, Object?>{'ID': '3'},
      // Group AM: -1 mW is 0 W (evOrZero); far below 0 is still none.
      {'P': -100000},
      {'P': 200000000000},
      {'P': 'x'},
    ]) {
      expect(
        () => KebaUdpReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('report 2: Plug 5/7 = car, State 3 = charging; E pres in 0.1 Wh', () {
    final s = KebaUdpReader.parseState(_r2, _r3);
    expect(s, (carConnected: true, charging: true, sessionWh: 5300.5));
    final idle = KebaUdpReader.parseState({'Plug': 1, 'State': 1}, null);
    expect(idle, (carConnected: false, charging: false, sessionWh: null));
    expect(
      KebaUdpReader.parseState({'Plug': 5, 'State': 2}, null).carConnected,
      isTrue,
    );
    expect(
      KebaUdpReader.parseState({'Plug': 3, 'State': 5}, null).charging,
      isFalse,
    );
    final err = KebaUdpReader.parseState({'State': 4}, null);
    expect((err.carConnected, err.charging), (null, null));
    expect(KebaUdpReader.parseState(null, null), (
      carConnected: null,
      charging: null,
      sessionWh: null,
    ));
  });

  group('read() over UDP', () {
    late RawDatagramSocket station;
    var mode = 'ok';
    final heard = <String>[];
    setUp(() async {
      debugAllowLoopback = true;
      mode = 'ok';
      heard.clear();
      station = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      station.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = station.receive();
        if (d == null) return;
        final t = utf8.decode(d.data);
        heard.add(t);
        if (mode == 'silent') return;
        final out = mode == 'err'
            ? 'TCH-ERR:: not allowed'
            : jsonEncode(t == 'report 2' ? _r2 : _r3);
        station.send(utf8.encode(out), d.address, d.port);
      });
    });
    tearDown(() {
      debugAllowLoopback = false;
      station.close();
    });

    KebaUdpReader reader() =>
        KebaUdpReader('127.0.0.1', port: station.port, localPort: 0);

    test('sends only "report 2" and "report 3"; power and state', () async {
      final k = KebaUdpReader('127.0.0.1',
          port: station.port, localPort: 0, withState: true);
      expect((await k.read()).evChargeW, 11040);
      expect(heard, ['report 2', 'report 3']);
      expect(k.lastState?.carConnected, isTrue);
      expect(k.lastState?.sessionWh, 5300.5);
    });

    test('B25: a live round asks report 3 only and ends at its answer',
        () async {
      final watch = Stopwatch()..start();
      expect((await reader().read()).evChargeW, 11040);
      expect(heard, ['report 3']);
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    });

    test('TCH-ERR (DIP switch not set) is apiOff', () async {
      mode = 'err';
      await expectLater(
        reader().read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
    });

    test('no answer is unreachable', () async {
      mode = 'silent';
      await expectLater(
        reader().read(timeout: const Duration(milliseconds: 400)),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unreachable,
          ),
        ),
      );
    });

    test('never outside the home network', () async {
      await expectLater(
        KebaUdpReader('8.8.8.8', localPort: 0).read(),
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
