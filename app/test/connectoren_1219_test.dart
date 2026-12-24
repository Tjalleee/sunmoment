// 19 December 2026 (all connectors with a documented local interface):
// IAMMETER, IoTaWatt and ECHONET Lite, read only, with the shapes their own
// documents give (see the readers' headers).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';
import 'package:sunmoment/devices/readers/iotawatt.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 19, 12);

void main() {
  group('IAMMETER [P]', () {
    test('one phase: Data[2] is the power', () {
      final r = IammeterReader.parse({
        'method': 'uploadsn',
        'SN': 'x',
        'Data': [228.91, 1.61, 225, 15066.47, 0],
      }, _at);
      expect(r.gridW, 225);
      expect(r.source, 'IAMMETER');
    });
    test('three phases: the sum of Datas[*][2]; turned around on request', () {
      final j = {
        'Datas': [
          [220.0, 9.99, 2198, 11.337, 11.201, 49.99, 1.00],
          [222.5, 5.0, 1100, 1, 1, 50, 1],
          [230.0, -1, -298, 1, 1, 50, 1],
        ]
      };
      expect(IammeterReader.parse(j, _at).gridW, 3000);
      expect(IammeterReader.parse(j, _at, flip: true).gridW, -3000);
    });
    test('an odd answer is no reading', () {
      for (final bad in [
        <String, Object?>{},
        {'Data': [230, 1]},
        {'Data': [230, 1, 'x']},
        {
          'Datas': [
            [230, 1, 100],
            [230, 1]
          ]
        },
        {'Data': [230, 1, 200000]},
      ]) {
        expect(() => IammeterReader.parse(bad, _at),
            throwsA(isA<DeviceException>()));
      }
    });
  });

  group('IoTaWatt [P]', () {
    test('picks Grid/Mains and Solar/PV in Watts, any case', () {
      expect(
          IotawattReader.pick({
            'series': [
              {'name': 'voltage', 'unit': 'Volts'},
              {'name': 'MAINS', 'unit': 'Watts'},
              {'name': 'pv', 'unit': 'Watts'},
              {'name': 'Grid', 'unit': 'Volts'},
            ]
          }),
          ('MAINS', 'pv'));
      expect(IotawattReader.pick({'series': []}), (null, null));
      expect(
          IotawattReader.pick({
            'series': [
              {'name': 'Grid&x=1', 'unit': 'Watts'}
            ]
          }),
          (null, null),
          reason: 'a name that could change the query is never used');
    });
    test('the last row in the asked order; a small night minus is 0', () {
      final r = IotawattReader.parse({
        'data': [
          [-1200.4, -3.0]
        ]
      }, hasGrid: true, hasSolar: true, atUtc: _at);
      expect(r.gridW, -1200.4);
      expect(r.pvW, 0);
      final s = IotawattReader.parse({
        'data': [
          [2500]
        ]
      }, hasGrid: false, hasSolar: true, atUtc: _at);
      expect(s.pvW, 2500);
      expect(s.gridW, isNull);
      expect(
          IotawattReader.parse({
            'data': [
              [300]
            ]
          }, hasGrid: true, hasSolar: false, atUtc: _at, flip: true).gridW,
          -300);
      expect(
          () => IotawattReader.parse({'data': []},
              hasGrid: true, hasSolar: true, atUtc: _at),
          throwsA(isA<DeviceException>()));
    });
    test('read(): show=series, then select with group=all', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var status = 200;
      server.listen((rq) async {
        asked.add(rq.uri.query);
        rq.response.statusCode = status;
        rq.response.write(jsonEncode(rq.uri.queryParameters['show'] == 'series'
            ? {
                'series': [
                  {'name': 'Grid', 'unit': 'Watts'},
                  {'name': 'Solar', 'unit': 'Watts'},
                ]
              }
            : {
                'data': [
                  [450, 1800]
                ]
              }));
        await rq.response.close();
      });
      final r = await IotawattReader('127.0.0.1', port: server.port).read();
      expect(r.gridW, 450);
      expect(r.pvW, 1800);
      expect(asked.first, 'show=series');
      expect(Uri.decodeFull(asked.last),
          'select=[Grid.watts,Solar.watts]&begin=s-10s&end=s&group=all&format=json');
      status = 401;
      await expectLater(
          IotawattReader('127.0.0.1', port: server.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.apiOff)));
    });
  });

  group('ECHONET Lite [P]', () {
    test('the Get frame: EHD 10 81, TID, controller 05FF01, all instances, '
        'ESV 62', () {
      expect(echonetGet(0x1234, 0x02, 0x7D, [0xD3, 0xE4]), [
        0x10, 0x81, 0x12, 0x34, 0x05, 0xFF, 0x01, 0x02, 0x7D, 0x00, //
        0x62, 0x02, 0xD3, 0x00, 0xE4, 0x00,
      ]);
    });
    test('answers: Get_Res and Get_SNA; another TID or ESV is not one', () {
      final res = [
        0x10, 0x81, 0x00, 0x07, 0x02, 0x7D, 0x01, 0x05, 0xFF, 0x01, //
        0x72, 0x02, 0xD3, 0x04, 0xFF, 0xFF, 0xFC, 0x18, 0xE4, 0x01, 0x50,
      ];
      final m = echonetParse(res, 7)!;
      expect(m[(0x02, 0x7D, 0x01, 0xD3)], [0xFF, 0xFF, 0xFC, 0x18]);
      expect(m[(0x02, 0x7D, 0x01, 0xE4)], [0x50]);
      expect(echonetParse(res, 8), isNull);
      final set = [...res]..[10] = 0x71;
      expect(echonetParse(set, 7), isNull);
      final sna = [
        0x10, 0x81, 0x00, 0x07, 0x02, 0x88, 0x01, 0x05, 0xFF, 0x01, //
        0x52, 0x01, 0xE7, 0x00,
      ];
      expect(echonetParse(sna, 7), isEmpty);
      expect(echonetParse(res.sublist(0, 16), 7), isNull,
          reason: 'a cut answer is no answer');
    });
    test('values and signs from the appendix', () {
      final r = EchonetLiteReader.fromProperties({
        (0x02, 0x79, 0xE0): [0x0B, 0xB8], // 3000 W
        (0x02, 0x7D, 0xD3): [0xFF, 0xFF, 0xFC, 0x18], // −1000: discharging
        (0x02, 0x7D, 0xE4): [80],
        (0x02, 0x88, 0xE7): [0xFF, 0xFF, 0xFE, 0x0C], // −500
      }, _at);
      expect(r.pvW, 3000);
      expect(r.batteryW, 1000, reason: "the app's + is discharging");
      expect(r.batterySocPct, 80);
      expect(r.gridW, -500);
      expect(r.source, 'ECHONET Lite');
      expect(
          () => EchonetLiteReader.fromProperties({
                (0x02, 0x79, 0xE0): [0xFF, 0xFE], // underflow code
                (0x02, 0x7D, 0xD3): [0x7F, 0xFF, 0xFF, 0xFF], // overflow
                (0x02, 0x7D, 0xE4): [101],
                (0x02, 0x88, 0xE7): [0x7F, 0xFF, 0xFF, 0xFE], // no data
                (0x02, 0x88, 0xE0): [0x00, 0x10], // another property
              }, _at),
          throwsA(isA<DeviceException>()),
          reason: 'the special codes are never a value');
    });
    test('read(): asks three classes at the address and takes what came',
        () async {
      debugAllowLoopback = true;
      debugEchonetListenPort = 0;
      addTearDown(() {
        debugAllowLoopback = false;
        debugEchonetListenPort = kEchonetPort;
      });
      final dev = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(dev.close);
      final classes = <int>[];
      dev.listen((e) {
        if (e != RawSocketEvent.read) return;
        final d = dev.receive();
        if (d == null) return;
        final q = d.data;
        classes.add(q[8]);
        if (q[10] != 0x62) return;
        if (q[8] == 0x79) {
          dev.send(
              Uint8List.fromList([
                0x10, 0x81, q[2], q[3], 0x02, 0x79, 0x01, 0x05, 0xFF, 0x01, //
                0x72, 0x01, 0xE0, 0x02, 0x04, 0xB0,
              ]),
              d.address,
              d.port);
        } else if (q[8] == 0x88) {
          dev.send(
              Uint8List.fromList([
                0x10, 0x81, q[2], q[3], 0x02, 0x88, 0x01, 0x05, 0xFF, 0x01, //
                0x72, 0x01, 0xE7, 0x04, 0x00, 0x00, 0x00, 0xC8,
              ]),
              d.address,
              d.port);
        }
        // no storage battery: silent
      });
      final r = await EchonetLiteReader('127.0.0.1', port: dev.port)
          .read(timeout: const Duration(seconds: 2));
      expect(r.pvW, 1200);
      expect(r.gridW, 200);
      expect(r.batteryW, isNull);
      expect(classes..sort(), [0x79, 0x7D, 0x88]);
    });
  });

  test('stored and read back; readers, keys, steps and flip', () {
    for (final (p, key) in [
      (DeviceProtocol.iammeter, 'iammeter'),
      (DeviceProtocol.iotawatt, 'iotawatt'),
      (DeviceProtocol.echonetLite, 'echonet'),
    ]) {
      final d = DeviceConfig(
          protocol: p, host: '192.168.1.40', label: p.brand, addedAt: '2026-12-19');
      final back = DeviceConfig.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
      expect(back.protocol, p);
      expect(deviceBrandKey(back), key);
      expect(readerFor(back), isNotNull);
    }
    expect(DeviceProtocol.iammeter.kind, DeviceKind.p1);
    expect(DeviceProtocol.iotawatt.kind, DeviceKind.p1);
    expect(DeviceBrand.iammeter.canFlip, isTrue);
    expect(DeviceBrand.iotawatt.canFlip, isTrue);
    expect(DeviceBrand.echonet.canFlip, isFalse);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final t in [s.koppelStapIammeter, s.koppelStapIotawatt, s.koppelStapEchonet]) {
        expect(t.trim(), isNotEmpty);
      }
      expect(s.koppelStapIotawatt, contains('Allow negative values'));
    }
  });

  test('merge: ECHONET Lite panels next to an inverter: the larger', () {
    final m = LiveService.merge([
      LiveReading(at: _at, source: 'ECHONET Lite', pvW: 3000),
      LiveReading(at: _at, source: 'Fronius', pvW: 2900),
    ]);
    expect(m.pvW, 3000);
  });
}
