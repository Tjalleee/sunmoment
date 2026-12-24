// P1-TELEGRAM: the DSMR telegram parser (CRC16, the power lines, a
// stream cut into telegrams) and the Homey Energy Dongle and Chargee
// Sparky readers against fake devices on 127.0.0.1.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/p1_telegram.dart';
import 'package:sunmoment/devices/readers/homey_dongle.dart';
import 'package:sunmoment/devices/readers/sparky_local.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

/// Athom's test telegram dsmr-5.0-isk-1 (github.com/athombv/
/// node-dsmr-parser, tests/telegrams/dsmr, ISC licence, Copyright Athom
/// B.V.); its expectation file gives CRC 0x1F28, valid, with CRLF.
const _isk = [
    '/ISK5\\2M550T-1011',
    '',
    '1-3:0.2.8(50)',
    '0-0:1.0.0(181106140429W)',
    '0-0:96.1.1(4530303334303036383130353136343136)',
    '1-0:1.8.1(003808.351*kWh)',
    '1-0:1.8.2(002948.827*kWh)',
    '1-0:2.8.1(001285.951*kWh)',
    '1-0:2.8.2(002876.514*kWh)',
    '0-0:96.14.0(0002)',
    '1-0:1.7.0(00.000*kW)',
    '1-0:2.7.0(00.498*kW)',
    '0-0:96.7.21(00006)',
    '0-0:96.7.9(00003)',
    '1-0:99.97.0(1)(0-0:96.7.19)(180529135630S)(0000002451*s)',
    '1-0:32.32.0(00003)',
    '1-0:52.32.0(00002)',
    '1-0:72.32.0(00002)',
    '1-0:32.36.0(00001)',
    '1-0:52.36.0(00001)',
    '1-0:72.36.0(00001)',
    '0-0:96.13.0()',
    '1-0:32.7.0(236.0*V)',
    '1-0:52.7.0(232.6*V)',
    '1-0:72.7.0(235.1*V)',
    '1-0:31.7.0(002*A)',
    '1-0:51.7.0(000*A)',
    '1-0:71.7.0(000*A)',
    '1-0:21.7.0(00.000*kW)',
    '1-0:41.7.0(00.033*kW)',
    '1-0:61.7.0(00.132*kW)',
    '1-0:22.7.0(00.676*kW)',
    '1-0:42.7.0(00.000*kW)',
    '1-0:62.7.0(00.000*kW)',
    '0-1:24.1.0(003)',
    '0-1:96.1.0(4730303339303031373030343630313137)',
    '0-1:24.2.1(181106140010W)(01569.646*m3)',
    '!1F28',
];

String _crlf(List<String> lines) => '${lines.join('\r\n')}\r\n';

/// A telegram of [lines] (between the header and `!`) with its CRC.
String _make(List<String> lines) {
  final body = '/TST5\\2TEST\r\n\r\n${lines.join('\r\n')}\r\n!';
  final crc = dsmrCrc16(latin1.encode(body));
  return '$body${crc.toRadixString(16).toUpperCase().padLeft(4, '0')}\r\n';
}

void main() {
  group('CRC and parse', () {
    test('CRC16/ARC: the standard check value', () {
      expect(dsmrCrc16(ascii.encode('123456789')), 0xBB3D);
    });

    test("Athom's telegram: CRC valid, 0.498 kW given back", () {
      final t = _crlf(_isk);
      expect(dsmrCrcOk(t.trimRight()), isTrue);
      expect(p1GridW(t), closeTo(-498, 0.001));
    });

    test('a gateway that hands it on with LF only still passes', () {
      expect(dsmrCrcOk('${_isk.join('\n')}\n'.trimRight()), isTrue);
    });

    test('one changed digit fails the CRC', () {
      final bad = _crlf(_isk).replaceFirst('1-0:2.7.0(00.498', '1-0:2.7.0(00.499');
      expect(() => p1GridW(bad),
          throwsA(isA<DeviceException>().having((e) => e.detail, 'detail', 'crc')));
    });

    test('import minus export, in W; plus is from the grid', () {
      expect(p1GridW(_make(['1-0:1.7.0(01.250*kW)', '1-0:2.7.0(00.000*kW)'])),
          closeTo(1250, 0.001));
      expect(p1GridW(_make(['1-0:1.7.0(00.000*kW)', '1-0:2.7.0(03.100*kW)'])),
          closeTo(-3100, 0.001));
    });

    test('without the totals, the phases', () {
      final t = _make([
        '1-0:21.7.0(00.100*kW)',
        '1-0:41.7.0(00.200*kW)',
        '1-0:61.7.0(00.300*kW)',
        '1-0:22.7.0(01.000*kW)',
      ]);
      expect(p1GridW(t), closeTo(-400, 0.001));
    });

    test('DSMR 2.2/3: no CRC is accepted', () {
      const t = '/ISk5\\2ME382-1003\r\n\r\n1-0:1.7.0(0000.45*kW)\r\n'
          '1-0:2.7.0(0000.00*kW)\r\n!\r\n';
      expect(p1GridW(t), closeTo(450, 0.001));
    });

    test('no power lines, or no telegram: unknownAnswer', () {
      expect(() => p1GridW(_make(['0-0:96.14.0(0002)'])),
          throwsA(isA<DeviceException>()));
      expect(() => p1GridW('{"active_power_w": 5}'),
          throwsA(isA<DeviceException>()));
    });
  });

  group('splitter', () {
    test('a stream in odd pieces gives each whole telegram once', () {
      final a = _make(['1-0:1.7.0(00.500*kW)', '1-0:2.7.0(00.000*kW)']);
      final b = _make(['1-0:1.7.0(00.000*kW)', '1-0:2.7.0(00.700*kW)']);
      final stream = 'noise!12$a$b/half';
      for (final size in [1, 3, 7, 64, 1000]) {
        final sp = P1TelegramSplitter();
        final got = <String>[];
        for (var i = 0; i < stream.length; i += size) {
          got.addAll(sp.add(stream.substring(i, (i + size).clamp(0, stream.length))));
        }
        expect(got.length, 2, reason: 'size $size');
        expect(p1GridW(got[0]), closeTo(500, 0.001));
        expect(p1GridW(got[1]), closeTo(-700, 0.001));
      }
    });
  });

  group('readers', () {
    setUp(() => debugAllowLoopback = true);
    tearDown(() => debugAllowLoopback = false);

    test('Homey: one telegram from the WebSocket, then it closes', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final closed = Completer<void>();
      server.listen((rq) async {
        expect(rq.uri.path, '/ws');
        final ws = await WebSocketTransformer.upgrade(rq);
        final t = _crlf(_isk);
        // Raw bytes in two pieces, the way a serial line comes.
        ws.add(utf8.encode('tail of an old one!AB12\r\n${t.substring(0, 100)}'));
        ws.add(utf8.encode(t.substring(100)));
        ws.listen((_) {}, onDone: closed.complete);
      });
      final r = await HomeyDongleReader('127.0.0.1', port: server.port).read();
      expect(r.gridW, closeTo(-498, 0.001));
      expect(r.source, 'Homey');
      await closed.future.timeout(const Duration(seconds: 3));
      await server.close(force: true);
    });

    for (final (reason, fault) in [
      ('Local API disabled', DeviceFault.apiOff),
      ('Connection limit reached', DeviceFault.unreachable),
    ]) {
      test('Homey: close 1008 "$reason" is ${fault.name}', () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((rq) async {
          final ws = await WebSocketTransformer.upgrade(rq);
          await ws.close(1008, reason);
        });
        await expectLater(
            HomeyDongleReader('127.0.0.1', port: server.port).read(),
            throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', fault)));
        await server.close(force: true);
      });
    }

    test('Sparky: /api/v1/telegram as text', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((rq) {
        if (rq.uri.path == '/api/v1/telegram') {
          rq.response.write(_crlf(_isk));
        } else {
          rq.response.statusCode = 404;
        }
        rq.response.close();
      });
      final r = await SparkyLocalReader('127.0.0.1', port: server.port).read();
      expect(r.gridW, closeTo(-498, 0.001));
      expect(r.source, 'Sparky');
      await server.close(force: true);
    });

    test('Sparky: an old firmware without v1 says the API is off', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((rq) {
        rq.response.statusCode = 404;
        rq.response.close();
      });
      await expectLater(
          SparkyLocalReader('127.0.0.1', port: server.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.apiOff)));
      await server.close(force: true);
    });

    test('never to an address outside the home network', () async {
      debugAllowLoopback = false;
      await expectLater(HomeyDongleReader('8.8.8.8').read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
      await expectLater(SparkyLocalReader('8.8.8.8').read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    });
  });

  group('wiring', () {
    DeviceConfig cfg(DeviceProtocol p) => DeviceConfig(
        protocol: p, host: '192.168.1.5', label: p.brand, addedAt: '2026-12-18');

    test('protocols, readers, brands and the green list', () {
      expect(readerFor(cfg(DeviceProtocol.homeyDongle)), isA<HomeyDongleReader>());
      expect(readerFor(cfg(DeviceProtocol.sparkyLocal)), isA<SparkyLocalReader>());
      expect(DeviceProtocol.homeyDongle.kind, DeviceKind.p1);
      expect(DeviceProtocol.sparkyLocal.kind, DeviceKind.p1);
      expect(deviceBrandKey(cfg(DeviceProtocol.homeyDongle)), DeviceBrand.homey.key);
      expect(deviceBrandKey(cfg(DeviceProtocol.sparkyLocal)), DeviceBrand.sparky.key);
      expect(kDeviceLinkBrands, containsAll(['homey', 'sparky']));
      final back = DeviceConfig.fromJson(
          jsonDecode(jsonEncode(cfg(DeviceProtocol.sparkyLocal).toJson())))!;
      expect(back.protocol, DeviceProtocol.sparkyLocal);
    });

    test('every language has both steps', () {
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        expect(S.koppelStapHomey, contains('Homey'), reason: lang.name);
        expect(S.koppelStapSparky, contains('Chargee'), reason: lang.name);
        expect(S.koppelStapSparky, contains('95'), reason: lang.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });

}
