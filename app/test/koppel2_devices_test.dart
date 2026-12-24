// KOPPEL-2 (internal notes, steps 2 and 3): the Modbus
// TCP client (only function 0x03), the SunSpec reader, Victron GX over
// Modbus, Zendure's local API, and the battery's "vol rond hh:mm" line.
// Fake Modbus TCP and HTTP servers on 127.0.0.1; fixtures in
// test/fixtures/devices name their source.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/devices/readers/victron_modbus.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/live_line.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/devices/$name').readAsStringSync())
        as Map<String, dynamic>;

/// Every request frame any fake Modbus server in this file received.
final allFrames = <Uint8List>[];

/// A fake Modbus TCP device: holding registers per unit. A register that
/// is not there answers exception 0x02; an unknown unit 0x0B; any other
/// function code 0x01 (and is recorded, so the test below would see it).
class FakeModbus {
  final Map<int, Map<int, int>> units;
  late ServerSocket server;
  final frames = <Uint8List>[];
  bool silent = false;
  FakeModbus(this.units);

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
          if (!silent) s.add(_answer(f));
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

    if (fc != 0x03) return frame([fc | 0x80, 0x01]);
    final regs = units[unit];
    if (regs == null) return frame([0x83, 0x0B]);
    final a = d.getUint16(8), n = d.getUint16(10);
    final out = <int>[];
    for (var i = 0; i < n; i++) {
      final v = regs[a + i];
      if (v == null) return frame([0x83, 0x02]);
      out
        ..add(v >> 8)
        ..add(v & 0xFF);
    }
    return frame([0x03, n * 2, ...out]);
  }

  Future<void> close() => server.close();
}

/// A SunSpec fixture as a register map.
Map<int, int> image(Map<String, dynamic> f, {int? base}) {
  final b = base ?? f['base'] as int;
  final r = (f['registers'] as List).cast<int>();
  return {for (var i = 0; i < r.length; i++) b + i: r[i]};
}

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

  group('Modbus TCP client: only function 0x03', () {
    late FakeModbus fake;
    setUp(() async {
      fake = FakeModbus({
        1: {for (var i = 0; i < 300; i++) 100 + i: i},
      });
      await fake.start();
    });
    tearDown(() => fake.close());

    test('reads registers; the frame is MBAP + 0x03', () async {
      final c = await ModbusTcpClient.connect('127.0.0.1', fake.port);
      expect(await c.readHoldingRegisters(1, 100, 3), [0, 1, 2]);
      c.close();
      final f = fake.frames.single;
      expect(f.length, 12);
      expect(f.sublist(2, 4), [0, 0]); // protocol id
      expect(f.sublist(4, 6), [0, 6]); // length
      expect(f[6], 1); // unit
      expect(f[7], 0x03);
      expect(f.sublist(8), [0, 100, 0, 3]);
    });

    test('more than 125: refused; readMany splits', () async {
      final c = await ModbusTcpClient.connect('127.0.0.1', fake.port);
      expect(() => c.readHoldingRegisters(1, 100, 126), throwsArgumentError);
      final r = await c.readMany(1, 100, 200);
      expect(r.length, 200);
      expect(r[199], 199);
      c.close();
      expect(fake.frames.length, 2);
      expect([for (final f in fake.frames) f[11]], [125, 75]);
    });

    test('an exception answer is a ModbusException', () async {
      final c = await ModbusTcpClient.connect('127.0.0.1', fake.port);
      await expectLater(c.readHoldingRegisters(1, 5000, 1),
          throwsA(isA<ModbusException>().having((e) => e.code, 'code', 2)));
      await expectLater(c.readHoldingRegisters(9, 100, 1),
          throwsA(isA<ModbusException>().having((e) => e.code, 'code', 0x0B)));
      c.close();
    });

    test('no answer: unreachable after the timeout', () async {
      fake.silent = true;
      final c = await ModbusTcpClient.connect('127.0.0.1', fake.port);
      final sw = Stopwatch()..start();
      await expectLater(
          c.readHoldingRegisters(1, 100, 1,
              timeout: const Duration(milliseconds: 300)),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
      c.close();
    });

    test('a public address: nothing is sent', () async {
      debugAllowLoopback = false;
      await expectLater(ModbusTcpClient.connect('8.8.8.8', 502),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
    });

    // KOPPEL-3: a closed port is "refused" (a device there, interface off).
    test('nobody listening: refused', () async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      await expectLater(ModbusTcpClient.connect('127.0.0.1', port),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.refused)));
    });

    // RES-KOPPEL-2: and 0x04 (Read Input Registers, for Sungrow); both read.
    test('the source can only build function 0x03 or 0x04', () {
      final src =
          File('lib/devices/modbus/modbus_tcp_client.dart').readAsStringSync();
      expect(kModbusReadHoldingRegisters, 0x03);
      expect(kModbusReadInputRegisters, 0x04);
      // The function code byte (offset 7) is set once, from the private
      // enum whose only values are the two read constants.
      expect(RegExp(r'setUint8\(\s*7\s*,').allMatches(src).length, 1);
      expect(src, contains('setUint8(7, fn.code)'));
      expect(src, contains('holding(kModbusReadHoldingRegisters),'));
      expect(src, contains('input(kModbusReadInputRegisters);'));
      expect(RegExp(r'_ReadFn\.\w+').allMatches(src).map((m) => m[0]).toSet(),
          {'_ReadFn.holding', '_ReadFn.input'});
      // No other function code and no way to pass one in.
      for (final bad in ['0x05', '0x06', '0x0F', '0x10', '0x16', '0x17']) {
        expect(RegExp('\\b$bad\\b', caseSensitive: false).hasMatch(src),
            isFalse,
            reason: bad);
      }
      expect(RegExp(r'\b(write\w*|functionCode|fc)\s*[,)]').hasMatch(src),
          isFalse);
      expect(RegExp(r'Future<[^>]*>\s+write').hasMatch(src), isFalse);
    });
  });

  group('SunSpec (models from github.com/sunspec/models)', () {
    test('values: scale factors, not implemented, strings', () {
      expect(int16(0x8000), isNull);
      expect(int16(0xFFFF), -1);
      expect(uint16(0xFFFF), isNull);
      expect(acc32(0, 0), isNull);
      expect(acc32(1, 2), 65538);
      expect(sunssf(0x8000), isNull);
      expect(scaled(231, 1), 2310);
      expect(scaled(642, -1), closeTo(64.2, 1e-9));
      expect(sunSpecString([0x534D, 0x4100, 0, 0]), 'SMA');
      expect(sunSpecString([0, 0]), isNull);
    });

    test('SMA at unit 126 (the SunSpec preset): panels, no grid', () async {
      final f = fixture('sunspec_sma_inverter.json');
      final fake = FakeModbus({126: image(f)});
      await fake.start();
      try {
        final r = SunSpecReader('127.0.0.1',
            ports: [fake.port], unitIds: const [1, 126], brand: 'SMA');
        final got = await r.read();
        expect(got.pvW, 2310);
        expect(got.gridW, isNull, reason: "the meter's sign is [NV]");
        expect(got.source, 'SMA');
        expect(r.found?.unit, 126);
        expect(r.found?.base, 40000);
        expect(r.last?.manufacturer, 'SMA');
        expect(r.last?.serial, '3001234567');
        expect(r.last?.meterW, -1500);
        expect(r.last?.inverterState, 4);
      } finally {
        await fake.close();
      }
    });

    test('hybrid: 802 wins over 124, sign from ChaSt, unknown model skipped',
        () async {
      final f = fixture('sunspec_hybrid_storage.json');
      final fake = FakeModbus({1: image(f)});
      await fake.start();
      try {
        final r = SunSpecReader('127.0.0.1', ports: [fake.port]);
        final got = await r.read();
        expect(got.batterySocPct, closeTo(64.2, 1e-9));
        expect(got.batteryW, -1500); // CHARGING
        expect(got.pvW, isNull, reason: 'AC power of a hybrid is not panels');
        expect(got.source, 'Fronius');
      } finally {
        await fake.close();
      }
    });

    test('not implemented everywhere: nothing made up', () async {
      final f = fixture('sunspec_not_implemented.json');
      final fake = FakeModbus({1: image(f)});
      await fake.start();
      try {
        final got = await SunSpecReader('127.0.0.1', ports: [fake.port]).read();
        expect(got.isEmpty, isTrue);
      } finally {
        await fake.close();
      }
    });

    test('the chain may start at 0 or 50000', () async {
      final f = fixture('sunspec_sma_inverter.json');
      for (final base in [0, 50000]) {
        final fake = FakeModbus({1: image(f, base: base)});
        await fake.start();
        try {
          final r = SunSpecReader('127.0.0.1', ports: [fake.port]);
          expect((await r.read()).pvW, 2310);
          expect(r.found?.base, base);
        } finally {
          await fake.close();
        }
      }
    });

    test('no SunS: an unknown answer', () async {
      final fake = FakeModbus({1: {40000: 1, 40001: 2}});
      await fake.start();
      try {
        await expectLater(
            SunSpecReader('127.0.0.1', ports: [fake.port], unitIds: const [1])
                .read(),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
      } finally {
        await fake.close();
      }
    });

    test('a saved SMA link reads with the port and unit that answered', () {
      final r = readerFor(DeviceConfig(
          protocol: DeviceProtocol.sunspecTcp,
          host: '192.168.1.40',
          port: 1502,
          unitId: 126,
          label: 'SMA',
          addedAt: '2026-11-14')) as SunSpecReader;
      expect(r.ports, [1502]);
      expect(r.unitIds, [126]);
      final se = readerFor(DeviceConfig(
          protocol: DeviceProtocol.sunspecTcp,
          host: '192.168.1.40',
          label: 'SolarEdge',
          addedAt: '2026-11-14')) as SunSpecReader;
      expect(se.ports, [kSolarEdgePort, kModbusPort]);
    });

    test('port and unitId survive a save', () {
      final d = DeviceConfig(
          protocol: DeviceProtocol.victronModbus,
          host: '192.168.1.50',
          port: 502,
          unitId: 100,
          label: 'Victron',
          addedAt: '2026-11-14');
      final back = DevicesConfig.fromJson(
          jsonDecode(jsonEncode(DevicesConfig([d]).toJson())));
      final e = back.usable.single;
      expect(e.protocol, DeviceProtocol.victronModbus);
      expect(e.protocol!.kind, DeviceKind.battery);
      expect(e.unitId, 100);
      expect(e.port, 502);
    });
  });

  group('Victron GX, unit 100 [P]', () {
    test('grid, PV, battery (sign turned), SoC; absent registers skipped',
        () async {
      final f = fixture('victron_system_registers.json');
      final regs = {
        for (final e in (f['registers'] as Map).entries)
          int.parse(e.key as String): e.value as int,
      };
      final fake = FakeModbus({100: regs});
      await fake.start();
      try {
        final got =
            await VictronModbusReader('127.0.0.1', port: fake.port).read();
        expect(got.gridW, -300);
        expect(got.pvW, 2000);
        expect(got.batteryW, -1000, reason: '842 + = charging');
        expect(got.batterySocPct, 55);
        expect(got.source, 'Victron');
        // One register per request (an absent one fails the whole read).
        expect(fake.frames.every((f) => f[11] == 1 && f[6] == 100), isTrue);
      } finally {
        await fake.close();
      }
    });

    test('no system data at all: unknown answer', () async {
      final fake = FakeModbus({100: {}});
      await fake.start();
      try {
        await expectLater(
            VictronModbusReader('127.0.0.1', port: fake.port).read(),
            throwsA(isA<DeviceException>()));
      } finally {
        await fake.close();
      }
    });
  });

  group('Zendure local API [P]', () {
    test('GET /properties/report only; charge is minus', () async {
      final asked = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        asked.add('${r.method} ${r.uri.path}');
        r.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(fixture('zendure_properties_report.json')));
        await r.response.close();
      });
      try {
        final got =
            await ZendureLocalReader('127.0.0.1', port: server.port).read();
        expect(asked, ['GET /properties/report']);
        expect(got.batterySocPct, 64);
        expect(got.batteryW, -800);
        expect(got.pvW, 1200);
        expect(got.gridW, isNull);
      } finally {
        await server.close(force: true);
      }
    });

    test('no properties: unknown answer', () {
      expect(() => ZendureLocalReader.parse({}, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()));
    });
  });

  group('battery full around hh:mm', () {
    final at = DateTime.utc(2026, 6, 1, 10);
    LiveReading r({double? grid, double? bat, double? soc}) => LiveReading(
        at: at, source: 'Victron', gridW: grid, batteryW: bat, batterySocPct: soc);

    test('time to full, rounded up to a quarter', () {
      // 50 % of 9 kWh at 2 kW = 2 h 15 min.
      expect(batteryFullAt(r(bat: -2000, soc: 50), 9),
          DateTime.utc(2026, 6, 1, 12, 15));
      expect(batteryFullAt(r(bat: -2000, soc: 50), null), isNull);
      expect(batteryFullAt(r(bat: 500, soc: 50), 9), isNull); // discharging
      expect(batteryFullAt(r(bat: -2000, soc: 96), 9), isNull);
      expect(batteryFullAt(r(bat: -200, soc: 10), 9), isNull); // > 6 h
    });

    test('the line: full time, but not when there is power to spare', () {
      useLanguage(AppLanguage.nl);
      final now = at.add(const Duration(seconds: 30));
      final t = liveLineText(r(grid: 30, bat: -2000, soc: 50), now,
          batteryKwh: 9);
      expect(t, startsWith('Je batterij is rond '));
      expect(t, endsWith(' vol; zet je apparaten daarna aan.'));
      expect(liveLineText(r(grid: 30, bat: -2000, soc: 50), now),
          'Je batterij is 50% vol.');
      expect(
          liveLineText(r(grid: -1500, bat: -2000, soc: 50), now,
              batteryKwh: 9),
          '${S.liveOver('1,5')} ${S.liveBatterij(50)}');
    });

    // Review r8: not "vol om" after the sun is gone (November, 1 kW of
    // charging, 40 % of 10 kWh to go: 4 hours, past sunset).
    test('not full after the sun is gone', () {
      useLanguage(AppLanguage.nl);
      WeatherStep hour(int h, double ghi) => WeatherStep(
          startUtc: DateTime.utc(2026, 6, 1, h),
          duration: const Duration(hours: 1),
          ghi: ghi,
          dni: 0,
          dhi: ghi,
          temperatureC: 10,
          windMs: 2);
      // Sun until 13:00 UTC, dark from then on.
      final steps = [
        for (var h = 8; h < 13; h++) hour(h, 200),
        for (var h = 13; h < 18; h++) hour(h, 0),
      ];
      expect(sunEndAfter(steps, at), DateTime.utc(2026, 6, 1, 13));
      expect(sunEndAfter(steps, DateTime.utc(2026, 6, 1, 14)),
          DateTime.utc(2026, 6, 1, 14));
      expect(sunEndAfter(const [], at), isNull);
      // 50 % of 9 kWh at 2 kW: full at 12:15, before 13:00.
      expect(
          batteryFullAt(r(bat: -2000, soc: 50), 9,
              sunEndUtc: DateTime.utc(2026, 6, 1, 13)),
          DateTime.utc(2026, 6, 1, 12, 15));
      // 60 % of 10 kWh at 1 kW: 6 hours, past the sun.
      expect(
          batteryFullAt(r(bat: -1000, soc: 40), 10,
              sunEndUtc: DateTime.utc(2026, 6, 1, 13)),
          isNull);
      final now = at.add(const Duration(seconds: 30));
      expect(
          liveLineText(r(grid: 30, bat: -1000, soc: 40), now,
              batteryKwh: 10, steps: steps),
          'Je batterij is 40% vol.');
      expect(
          liveLineText(r(grid: 30, bat: -2000, soc: 50), now,
              batteryKwh: 9, steps: steps),
          startsWith('Je batterij is rond '));
    });
  });

  group('the screen with SMA', () {
    testWidgets('test against a fake SunSpec device, save keeps port + unit',
        (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final f = fixture('sunspec_sma_inverter.json');
      final fake = FakeModbus({126: image(f)});
      await t.runAsync(fake.start);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final live = LiveService(readers: (_) => null);
      DeviceReader? reader(DeviceConfig d) => SunSpecReader(d.host,
          ports: [fake.port], unitIds: const [1, 126], brand: d.label);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: reader,
          live: live,
        ),
      ));
      await t.pump();
      await tapKey(t, 'merk_sma');
      await t.pump();
      expect(find.text(S.koppelStapSma), findsOneWidget);
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await tapKey(t, 'koppel_test');
      // Real sockets: let the real event loop and the test's clock take
      // turns until the answer is on screen.
      for (var i = 0;
          i < 100 &&
              find.byKey(const ValueKey('koppel_uitkomst')).evaluate().isEmpty;
          i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      expect(find.text(S.koppelGeluktPanelen('2,3')), findsOneWidget);
      await tapKey(t, 'koppel_bewaar');
      await t.pump();
      final d = s.devices.usable.single;
      expect(d.protocol, DeviceProtocol.sunspecTcp);
      expect(d.label, 'SMA');
      expect(d.unitId, 126);
      expect(d.port, fake.port);
      expect(d.serial, '3001234567');
      live.stop();
      await t.runAsync(fake.close);
      await t.pump(const Duration(seconds: 30));
    });

    testWidgets('all brands are in the list', (t) async {
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
        ),
      ));
      await t.pump();
      // In screen order (grouped by kind; RES-KOPPEL-2 added brands;
      // KOPPEL-CLOUD: the brands read via the internet last).
      for (final b in [
        // Verbeteringen A13: by name within each group.
        for (final g in DeviceKind.values)
          ...deviceBrandsSorted(
              DeviceBrand.values.where((b) => b.group == g && !b.cloud)),
        ...deviceBrandsSorted(DeviceBrand.values.where((b) => b.cloud)),
      ]) {
        final k = find.byKey(ValueKey('merk_${b.key}'));
        await t.scrollUntilVisible(k, 100,
            scrollable: find.byType(Scrollable).first);
        expect(k, findsOneWidget);
      }
      // The list is longer now (RES-KOPPEL-2): the name, not its place.
      expect(DeviceBrand.sunspec.title, S.koppelAndereSunSpec);
    });
  });

  test('every frame sent in this file was a 12-byte 0x03 request', () {
    expect(allFrames, isNotEmpty);
    for (final f in allFrames) {
      expect(f.length, 12);
      expect(f[7], 0x03);
      expect(ByteData.sublistView(f).getUint16(4), 6);
    }
  });

  // Review-N2160, Review-N2164 (review repo, 18 Dec 2026).
test('a frame in pieces is joined, requests go one at a time, a bad MBAP length closes', () async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(server.close);
  var badLength = false;
  server.listen((s) {
    s.listen((f) async {
      final tid = [f[0], f[1]];
      if (badLength) {
        s.add([...tid, 0, 0, 0, 0, 1, 3]);
        return;
      }
      final frame = [...tid, 0, 0, 0, 5, 1, 3, 2, 0x12, 0x34];
      s.add(frame.sublist(0, 4));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      s.add(frame.sublist(4));
    });
  });
  final c = await ModbusTcpClient.connect('127.0.0.1', server.port);
  expect(await Future.wait([
    c.readHoldingRegisters(1, 0, 1),
    c.readHoldingRegisters(1, 0, 1),
  ]), [[0x1234], [0x1234]]);
  badLength = true;
  await expectLater(c.readHoldingRegisters(1, 0, 1),
      throwsA(isA<DeviceException>()
          .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
  await expectLater(c.readHoldingRegisters(1, 0, 1),
      throwsA(isA<DeviceException>()
          .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
});
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  // RES-KOPPEL-2: a longer brand list; built is not yet on screen.
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}
