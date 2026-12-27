// RES-KOPPEL-2 (internal notes): Huawei
// and Sungrow over Modbus TCP (0x03 / 0x04, word order), Shelly Pro 3EM /
// EM, OpenDTU, APsystems EZ1 and Marstek Venus (UDP). Fake devices on
// 127.0.0.1; fixtures in test/fixtures/devices name their source.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/sungrow_modbus.dart';
import 'package:sunmoment/devices/test_report.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/devices_screen.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/devices/$name').readAsStringSync())
        as Map<String, dynamic>;

Map<int, int> regsOf(Map<String, dynamic> f) => {
      for (final e in (f['registers'] as Map).entries)
        int.parse(e.key as String): e.value as int,
    };

/// Every Modbus request frame received during the current test (emptied
/// before each test, checked after each one by [expectOnlyReads]).
final allFrames = <Uint8List>[];

/// Every frame in [frames] is a 12-byte read of holding (0x03) or input
/// (0x04) registers: the app never writes to a device.
void expectOnlyReads(List<Uint8List> frames) {
  for (final f in frames) {
    expect(f.length, 12);
    expect(f[7], anyOf(0x03, 0x04));
  }
}

/// A fake Modbus device: holding (0x03) and input (0x04) registers per
/// unit. Absent register: 0x02; unknown unit: 0x0B; other function: 0x01.
class FakeModbus2 {
  final Map<int, Map<int, int>> holding;
  final Map<int, Map<int, int>> input;
  late ServerSocket server;
  final frames = <Uint8List>[];
  FakeModbus2({this.holding = const {}, this.input = const {}});

  int get port => server.port;

  Future<void> start() async {
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((s) {
      final buf = BytesBuilder();
      s.listen((data) {
        buf.add(data);
        var b = buf.takeBytes();
        while (b.length >= 7) {
          final len = ByteData.sublistView(b).getUint16(4);
          if (b.length < 6 + len) break;
          final f = Uint8List.fromList(b.sublist(0, 6 + len));
          b = Uint8List.fromList(b.sublist(6 + len));
          frames.add(f);
          allFrames.add(f);
          s.add(_answer(f));
        }
        buf.add(b);
      }, onError: (_) {}, cancelOnError: true);
    });
  }

  Uint8List _answer(Uint8List f) {
    final d = ByteData.sublistView(f);
    final unit = f[6], fc = f[7];
    Uint8List frame(List<int> pdu) {
      final o = Uint8List(7 + pdu.length);
      ByteData.sublistView(o)
        ..setUint16(0, d.getUint16(0))
        ..setUint16(2, 0)
        ..setUint16(4, 1 + pdu.length);
      o[6] = unit;
      o.setRange(7, o.length, pdu);
      return o;
    }

    if (fc != 0x03 && fc != 0x04) return frame([fc | 0x80, 0x01]);
    final regs = (fc == 0x03 ? holding : input)[unit];
    if (regs == null) return frame([fc | 0x80, 0x0B]);
    final a = d.getUint16(8), n = d.getUint16(10);
    final out = <int>[];
    for (var i = 0; i < n; i++) {
      final v = regs[a + i];
      if (v == null) return frame([fc | 0x80, 0x02]);
      out
        ..add(v >> 8)
        ..add(v & 0xFF);
    }
    return frame([fc, n * 2, ...out]);
  }

  Future<void> close() => server.close();
}

/// A fake HTTP device: path → (status, body); records "METHOD path?query".
Future<(HttpServer, List<String>)> fakeHttp(
    Map<String, (int, Object?)> routes) async {
  final asked = <String>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((r) async {
    asked.add('${r.method} ${r.uri}');
    final (status, body) = routes[r.uri.path] ?? (404, {'code': 404});
    r.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await r.response.close();
  });
  return (server, asked);
}

/// A fake Marstek: answers ES.GetStatus with [result] (null: silent).
Future<(RawDatagramSocket, List<Map>)> fakeMarstek(Map? result) async {
  final asked = <Map>[];
  final s = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
  s.listen((e) {
    if (e != RawSocketEvent.read) return;
    final d = s.receive();
    if (d == null) return;
    final j = jsonDecode(utf8.decode(d.data)) as Map;
    asked.add(j);
    if (result == null || j['method'] != 'ES.GetStatus') return;
    s.send(utf8.encode(jsonEncode({'id': j['id'], 'result': result})),
        d.address, d.port);
  });
  return (s, asked);
}

Matcher fault(DeviceFault f) =>
    throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));

void main() {
  // K9: these tests read the devices screen of a test version (one list,
  // the testers' notice); the public form (kDeviceLinkForAll: the folded
  // group "Voor gevorderden", the own-device hint) is covered in
  // k9_koppel_openbaar_test.dart.
  setUp(() => deviceLinkPublic = false);
  tearDown(() => deviceLinkPublic = kDeviceLinkForAll);
  // c5pkg8: these tests cover every brand and the screen without the
  // Modbus warning and the testers' notice; update5_c5pkg8_test.dart
  // covers the green list ([kDeviceLinkBrands]) and the warnings.
  setUp(() {
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    deviceLinkWarningsEnabled = false;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    deviceLinkWarningsEnabled = kDeviceLinkWarnings;
  });
  setUp(() {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => debugAllowLoopback = false);
  // Each test checks its own frames, so the check does not hang on which
  // tests ran before it (a single test, or another order, saw none).
  setUp(allFrames.clear);
  tearDown(() => expectOnlyReads(allFrames));

  group('Modbus client: 0x04 and word order', () {
    test('readInputRegisters sends 0x04 and reads the answer', () async {
      final fake = FakeModbus2(input: {
        1: {10: 7, 11: 8}
      });
      await fake.start();
      try {
        final c = await ModbusTcpClient.connect('127.0.0.1', fake.port);
        expect(await c.readInputRegisters(1, 10, 2), [7, 8]);
        await expectLater(c.readInputRegisters(1, 99, 1),
            throwsA(isA<ModbusException>().having((e) => e.code, 'code', 2)));
        expect(() => c.readInputRegisters(1, 0, 126), throwsArgumentError);
        c.close();
        expect(fake.frames.first.length, 12);
        expect(fake.frames.first[7], 0x04);
      } finally {
        await fake.close();
      }
    });

    test('u32 / s32 in both word orders', () {
      expect(u32([0x0001, 0x0002], 0, WordOrder.highFirst), 0x00010002);
      expect(u32([0x0001, 0x0002], 0, WordOrder.lowFirst), 0x00020001);
      expect(s32([0xFFFF, 0xFC18], 0, WordOrder.highFirst), -1000);
      expect(s32([0xFC18, 0xFFFF], 0, WordOrder.lowFirst), -1000);
      expect(s32([0, 1200], 0, WordOrder.highFirst), 1200);
    });
  });

  group('Huawei SUN2000 / LUNA2000 [S]', () {
    test('panels, grid (+ = export, turned), battery (+ = charging, turned)',
        () async {
      final f = fixture('huawei_registers.json');
      final fake = FakeModbus2(holding: {1: regsOf(f)});
      await fake.start();
      try {
        final r = HuaweiModbusReader('127.0.0.1',
            port: fake.port, settle: Duration.zero);
        final got = await r.read();
        expect(got.source, 'Huawei');
        expect(got.pvW, 3200);
        expect(got.gridW, -1200, reason: '37113 = +1200: export');
        expect(got.batteryW, -800, reason: '37765 = +800: charging');
        expect(got.batterySocPct, 64.5);
        expect(r.foundUnit, 1);
        expect(r.info['model'], 'SUN2000-5KTL-M1');
        expect(fake.frames.every((f) => f[7] == 0x03), isTrue);
      } finally {
        await fake.close();
      }
    });

    test('flip turns only the grid; unit 0 after unit 1 fails', () async {
      final fake = FakeModbus2(holding: {0: regsOf(fixture('huawei_registers.json'))});
      await fake.start();
      try {
        final r = HuaweiModbusReader('127.0.0.1',
            port: fake.port, flipGrid: true, settle: Duration.zero);
        final got = await r.read();
        expect(got.gridW, 1200);
        expect(got.batteryW, -800);
        expect(r.foundUnit, 0);
      } finally {
        await fake.close();
      }
    });

    test('no meter and no battery: only the panels, nothing made up',
        () async {
      final fake = FakeModbus2(holding: {
        1: {32064: 0, 32065: 900}
      });
      await fake.start();
      try {
        final got = await HuaweiModbusReader('127.0.0.1',
                port: fake.port, settle: Duration.zero)
            .read();
        expect(got.pvW, 900);
        expect(got.gridW, isNull);
        expect(got.batteryW, isNull);
        expect(got.batterySocPct, isNull);
      } finally {
        await fake.close();
      }
    });

    test('no unit answers: a Modbus exception', () async {
      final fake = FakeModbus2();
      await fake.start();
      try {
        await expectLater(
            HuaweiModbusReader('127.0.0.1',
                    port: fake.port, settle: Duration.zero)
                .read(),
            throwsA(isA<ModbusException>()));
      } finally {
        await fake.close();
      }
    });
  });

  group('Sungrow SH / SG [S]', () {
    test('input registers, low word first; signs as the yaml says', () async {
      final fake = FakeModbus2(
          input: {1: regsOf(fixture('sungrow_input_registers.json'))});
      await fake.start();
      try {
        final r = SungrowModbusReader('127.0.0.1', port: fake.port);
        final got = await r.read();
        expect(got.pvW, 2500);
        expect(got.batteryW, -1000, reason: '5213 negative: charging');
        expect(got.gridW, -700, reason: '5600 < 0: sell to grid');
        expect(got.batterySocPct, 55);
        expect(r.foundUnit, 1);
        expect(fake.frames.every((f) => f[7] == 0x04 && f[6] == 1), isTrue);
      } finally {
        await fake.close();
      }
    });

    test('the lifetime counter only when asked for (0.1 kWh, panels only)',
        () async {
      final fake = FakeModbus2(input: {
        1: {
          ...regsOf(fixture('sungrow_input_registers.json')),
          13002: 50123,
          13003: 0
        }
      });
      await fake.start();
      addTearDown(() => askPanelCounter = false);
      try {
        final r = SungrowModbusReader('127.0.0.1', port: fake.port);
        expect((await r.read()).counter, isNull);
        final before = fake.frames.length;
        askPanelCounter = true;
        final c = (await r.read()).counter!;
        expect(c.wh, 5012300);
        expect(c.stepWh, 100);
        expect(c.atPanels, isTrue);
        expect(fake.frames.length, before * 2 + 1);
        expect(fake.frames.every((f) => f[7] == 0x04), isTrue);
      } finally {
        await fake.close();
      }
    });

    test('the word order is a setting', () async {
      final fake = FakeModbus2(input: {
        1: {5016: 0, 5017: 2500}
      });
      await fake.start();
      try {
        final got = await SungrowModbusReader('127.0.0.1',
                port: fake.port, order: WordOrder.highFirst)
            .read();
        expect(got.pvW, 2500);
        final d = DeviceConfig(
            protocol: DeviceProtocol.sungrowModbus,
            host: '127.0.0.1',
            port: fake.port,
            label: 'Sungrow',
            addedAt: '2026-11-15',
            wordOrder: 'highFirst');
        final back = DeviceConfig.fromJson(
            jsonDecode(jsonEncode(d.toJson())))!;
        expect(back.wordOrder, 'highFirst');
        expect((await readerFor(back)!.read()).pvW, 2500);
      } finally {
        await fake.close();
      }
    });

    test('SG without battery or meter; meter NaN is no value', () async {
      final fake = FakeModbus2(input: {
        1: {5016: 1500, 5017: 0, 5600: 0xFFFF, 5601: 0x7FFF}
      });
      await fake.start();
      try {
        final got =
            await SungrowModbusReader('127.0.0.1', port: fake.port).read();
        expect(got.pvW, 1500);
        expect(got.gridW, isNull);
        expect(got.batteryW, isNull);
        expect(got.batterySocPct, isNull);
      } finally {
        await fake.close();
      }
    });

    test('nothing there: an unknown answer', () async {
      final fake = FakeModbus2(input: {1: {}});
      await fake.start();
      try {
        await expectLater(
            SungrowModbusReader('127.0.0.1', port: fake.port).read(),
            fault(DeviceFault.unknownAnswer));
      } finally {
        await fake.close();
      }
    });
  });

  group('Shelly Pro 3EM / EM [P]', () {
    test('EM.GetStatus?id=0: total_act_power is the grid; flip turns it',
        () async {
      final (server, asked) = await fakeHttp({
        '/rpc/EM.GetStatus': (200, fixture('shelly_em_getstatus.json')),
      });
      try {
        final got = await ShellyEmReader('127.0.0.1', port: server.port).read();
        expect(got.gridW, -1200);
        expect(got.source, 'Shelly');
        expect(asked, ['GET /rpc/EM.GetStatus?id=0']);
        final flipped = await ShellyEmReader('127.0.0.1',
                port: server.port, flip: true)
            .read();
        expect(flipped.gridW, 1200);
      } finally {
        await server.close(force: true);
      }
    });

    test('a one-phase meter: EM1.GetStatus act_power', () async {
      final (server, asked) = await fakeHttp({
        '/rpc/EM1.GetStatus': (200, fixture('shelly_em1_getstatus.json')),
      });
      try {
        final got = await ShellyEmReader('127.0.0.1', port: server.port).read();
        expect(got.gridW, 340.5);
        expect(asked,
            ['GET /rpc/EM.GetStatus?id=0', 'GET /rpc/EM1.GetStatus?id=0']);
      } finally {
        await server.close(force: true);
      }
    });

    test('a password (401): "zet login uit", no login attempt', () async {
      final (server, asked) = await fakeHttp({
        '/rpc/EM.GetStatus': (401, null),
      });
      try {
        await expectLater(
            ShellyEmReader('127.0.0.1', port: server.port).read(),
            fault(DeviceFault.apiOff));
        expect(asked, hasLength(1));
      } finally {
        await server.close(force: true);
      }
    });

    test('no power field: unknown answer', () {
      expect(() => ShellyEmReader.parse({'id': 0}, 'total_act_power',
          DateTime.utc(2026)), throwsA(isA<DeviceException>()));
    });
  });

  group('OpenDTU [P]', () {
    test('total.Power.v is the panels', () async {
      final (server, asked) = await fakeHttp({
        '/api/livedata/status': (200, fixture('opendtu_livedata_status.json')),
      });
      try {
        final got = await OpenDtuReader('127.0.0.1', port: server.port).read();
        expect(got.pvW, 612.4);
        expect(got.gridW, isNull);
        expect(asked, ['GET /api/livedata/status']);
      } finally {
        await server.close(force: true);
      }
    });

    test('read-only access off (401): api off; garbage: unknown', () async {
      final (server, _) = await fakeHttp({
        '/api/livedata/status': (401, null),
      });
      try {
        await expectLater(OpenDtuReader('127.0.0.1', port: server.port).read(),
            fault(DeviceFault.apiOff));
      } finally {
        await server.close(force: true);
      }
      expect(() => OpenDtuReader.parse({'total': {}}, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()));
    });
  });

  group('APsystems EZ1 [P]', () {
    test('p1 + p2 on port 8050 by default', () async {
      expect(ApsystemsEz1Reader('192.168.1.5').port, 8050);
      final (server, asked) = await fakeHttp({
        '/getOutputData': (200, fixture('apsystems_getoutputdata.json')),
      });
      try {
        final got =
            await ApsystemsEz1Reader('127.0.0.1', port: server.port).read();
        expect(got.pvW, 610);
        expect(asked, ['GET /getOutputData']);
      } finally {
        await server.close(force: true);
      }
    });

    test('a message other than SUCCESS is not a reading', () {
      expect(
          () => ApsystemsEz1Reader.parse(
              {'data': {'p1': 1}, 'message': 'FAILED'}, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()));
    });
  });

  group('Marstek Venus (UDP) [P/S]', () {
    test('ES.GetStatus only; bat_power + = charging (turned)', () async {
      final f = fixture('marstek_es_getstatus.json');
      final (sock, asked) = await fakeMarstek(f['result'] as Map);
      try {
        final got =
            await MarstekUdpReader('127.0.0.1', port: sock.port).read();
        expect(got.batteryW, -600);
        expect(got.batterySocPct, 72);
        expect(got.gridW, isNull, reason: 'ongrid_power is its own AC port');
        expect(asked.single['method'], 'ES.GetStatus');
        expect(asked.single['params'], {'id': 0});
        final flipped = await MarstekUdpReader('127.0.0.1',
                port: sock.port, flip: true)
            .read();
        expect(flipped.batteryW, 600);
      } finally {
        sock.close();
      }
    });

    test('without bat_power: pv - ongrid - offgrid (source formula)', () {
      final got = MarstekUdpReader.parse({
        'result': {'bat_soc': 50, 'pv_power': 300, 'ongrid_power': 0,
            'offgrid_power': 80}
      }, DateTime.utc(2026));
      expect(got.batteryW, -220, reason: 'charging 220 W');
      final dis = MarstekUdpReader.parse({
        'result': {'pv_power': 0, 'ongrid_power': 800}
      }, DateTime.utc(2026));
      expect(dis.batteryW, 800);
    });

    test('no answer: asked twice, then unreachable', () async {
      final (sock, asked) = await fakeMarstek(null);
      try {
        await expectLater(
            MarstekUdpReader('127.0.0.1',
                    port: sock.port,
                    attempt: const Duration(milliseconds: 200))
                .read(timeout: const Duration(seconds: 2)),
            fault(DeviceFault.unreachable));
        expect(asked.length, 2);
      } finally {
        sock.close();
      }
    });

    test('never a broadcast or a public address', () async {
      await expectLater(MarstekUdpReader('192.168.1.255').read(),
          fault(DeviceFault.notPrivate));
      debugAllowLoopback = false;
      await expectLater(
          MarstekUdpReader('8.8.8.8').read(), fault(DeviceFault.notPrivate));
    });

    test('the source has no Set method and no broadcast', () {
      final src =
          File('lib/devices/readers/marstek_udp.dart').readAsStringSync();
      expect(RegExp(r"'[A-Za-z]+\.Set\w*'").hasMatch(src), isFalse);
      expect(src, contains('broadcastEnabled = false'));
      expect(src, isNot(contains('broadcastEnabled = true')));
    });
  });

  test('every new reader refuses a public address before sending', () async {
    debugAllowLoopback = false;
    for (final r in <DeviceReader>[
      HuaweiModbusReader('8.8.8.8', settle: Duration.zero),
      SungrowModbusReader('8.8.8.8'),
      ShellyEmReader('8.8.8.8'),
      OpenDtuReader('8.8.8.8'),
      ApsystemsEz1Reader('8.8.8.8'),
    ]) {
      await expectLater(r.read(), fault(DeviceFault.notPrivate),
          reason: r.source);
    }
  });

  test('no new reader asks for a Set/write method', () {
    for (final n in ['shelly_em', 'opendtu', 'apsystems_ez1']) {
      final src = File('lib/devices/readers/$n.dart').readAsStringSync();
      expect(RegExp(r"'/rpc/\w+\.Set|'/set\w*'|setMaxPower'|setOnOff'")
          .hasMatch(src), isFalse, reason: n);
    }
  });

  group('config, readerFor, merge, report', () {
    test('flip survives a save; readerFor builds each reader', () {
      DeviceConfig cfg(DeviceProtocol p, {bool flip = false}) => DeviceConfig(
          protocol: p,
          host: '192.168.1.9',
          label: p.brand,
          addedAt: '2026-11-15',
          flipSign: flip);
      final back = DeviceConfig.fromJson(jsonDecode(
          jsonEncode(cfg(DeviceProtocol.shellyEm, flip: true).toJson())))!;
      expect(back.flipSign, isTrue);
      expect(back.protocol, DeviceProtocol.shellyEm);
      expect(cfg(DeviceProtocol.openDtu).toJson().containsKey('flip'), isFalse);
      expect((readerFor(back)! as ShellyEmReader).flip, isTrue);
      expect(readerFor(cfg(DeviceProtocol.huaweiModbus)), isA<HuaweiModbusReader>());
      expect(readerFor(cfg(DeviceProtocol.sungrowModbus)), isA<SungrowModbusReader>());
      expect(readerFor(cfg(DeviceProtocol.openDtu)), isA<OpenDtuReader>());
      expect(readerFor(cfg(DeviceProtocol.apsystemsEz1)), isA<ApsystemsEz1Reader>());
      expect(readerFor(cfg(DeviceProtocol.marstekUdp)), isA<MarstekUdpReader>());
      expect(DeviceProtocol.shellyEm.kind, DeviceKind.p1);
      expect(DeviceProtocol.marstekUdp.kind, DeviceKind.battery);
    });

    test("a Shelly's grid wins over an inverter's", () {
      final at = DateTime.utc(2026, 11, 15, 12);
      final m = LiveService.merge([
        LiveReading(at: at, source: 'Huawei', gridW: -100, pvW: 3000),
        LiveReading(at: at, source: 'Shelly', gridW: -900),
      ]);
      expect(m.gridW, -900);
      expect(m.pvW, 3000);
    });

    test('the report says the sign was turned, no ids', () {
      final r = deviceTestReport(
          brand: 'Shelly',
          protocol: 'shelly_em',
          flipped: true,
          info: {'model': 'SPEM-003CEBEU', 'id': 'shellypro3em-000000000000'},
          reading: LiveReading(
              at: DateTime.utc(2026), source: 'Shelly', gridW: 1200));
      expect(r, contains('Sign: turned around by the user'));
      expect(r, isNot(contains('shellypro3em')));
    });
  });

  group('the screen', () {
    testWidgets('Shelly: steps, sign switch, saved with flip', (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      DeviceConfig? asked;
      final live = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) {
            asked = d;
            return _Fixed();
          },
          live: live,
        ),
      ));
      await t.pump();
      await _tap(t, 'merk_shelly');
      await t.pump();
      expect(find.textContaining(S.koppelStapShelly), findsOneWidget);
      await _tap(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.40');
      await t.pump();
      await _tap(t, 'koppel_teken_om');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      expect(asked!.flipSign, isTrue);
      await _tap(t, 'koppel_bewaar');
      await t.pump();
      final d = s.devices.usable.single;
      expect(d.protocol, DeviceProtocol.shellyEm);
      expect(d.flipSign, isTrue);
      expect(d.label, 'Shelly');
      live.stop();
      await t.pump(const Duration(seconds: 30));
    });

    testWidgets('no sign switch for OpenDTU; all new brands listed',
        (t) async {
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
        ),
      ));
      await t.pump();
      // Verbeteringen A13: in screen order (by name within each group).
      for (final k in ['shelly', 'apsystems', 'huawei', 'openDtu', 'sungrow',
          'marstek']) {
        final f = find.byKey(ValueKey('merk_$k'));
        await t.scrollUntilVisible(f, 100,
            scrollable: find.byType(Scrollable).first);
        expect(f, findsOneWidget);
      }
      await _tap(t, 'merk_openDtu');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_teken_om')), findsNothing);
    });
  });

  test('every Modbus frame in this file was a 12-byte 0x03 or 0x04 read',
      () async {
    // Its own reads, so it holds alone and in any order; the tests above
    // are checked one by one after each of them.
    final huawei =
        FakeModbus2(holding: {1: regsOf(fixture('huawei_registers.json'))});
    final sungrow = FakeModbus2(
        input: {1: regsOf(fixture('sungrow_input_registers.json'))});
    await huawei.start();
    await sungrow.start();
    try {
      await HuaweiModbusReader('127.0.0.1',
              port: huawei.port, settle: Duration.zero)
          .read();
      await SungrowModbusReader('127.0.0.1', port: sungrow.port).read();
    } finally {
      await huawei.close();
      await sungrow.close();
    }
    expect(huawei.frames, isNotEmpty);
    expect(sungrow.frames, isNotEmpty);
    expect(allFrames, hasLength(huawei.frames.length + sungrow.frames.length));
    expectOnlyReads(allFrames);
  });
}

class _Fixed implements DeviceReader {
  @override
  String get source => 'Shelly';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(at: DateTime.now().toUtc(), source: 'Shelly', gridW: 900);
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  // KOPPEL-FLOW: the group lines make the list longer; a brand above the
  // spot the list was scrolled to is found by scrolling back up.
  try {
    await t.scrollUntilVisible(f, 100,
        scrollable: find.byType(Scrollable).first);
  } on StateError {
    await t.scrollUntilVisible(f, -100,
        scrollable: find.byType(Scrollable).first);
  }
  // RES-KOPPEL-2: a longer brand list; built is not yet on screen.
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}
