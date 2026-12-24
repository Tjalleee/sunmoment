// Logic cycle 2, round 7 (internal notes):
// linked inverters, meters and batteries. Every test here failed on the
// code before this round, except where it says "regression".
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart'
    show
        batteryPairEnabled,
        deviceLinkBrands,
        deviceLinkWarningsEnabled,
        kBatteryPair,
        kDeviceLinkBrands,
        kDeviceLinkWarnings;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/devices/readers/victron_modbus.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

/// A reader whose answer the test hands over ([answer]); counts reads.
class _Gate implements DeviceReader {
  _Gate(this.source);
  @override
  final String source;
  var reads = 0;
  Completer<LiveReading>? pending;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) {
    reads++;
    return (pending = Completer<LiveReading>()).future;
  }

  void answer(LiveReading r) => pending!.complete(r);
  void register(List<_Gate> to) => to.add(this);
}

class _Throws implements DeviceReader {
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      throw StateError('a parser did not expect this');
}

class _Fails implements DeviceReader {
  _Fails(this.fault);
  final DeviceFault fault;
  @override
  String get source => 'HomeWizard';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      throw DeviceException(fault);
}

class _BrokenStore extends DeviceSecrets {
  const _BrokenStore();
  @override
  Future<void> write(String key, String token) async =>
      throw StateError('keystore busy');
}

DevicesConfig _one(String host, {DeviceProtocol p = DeviceProtocol.froniusSolarApi}) =>
    DevicesConfig([
      DeviceConfig(protocol: p, host: host, label: 'X', addedAt: '2026-11-16'),
    ]);

LiveReading _r(String source,
        {double? grid, double? pv, double? bat, double? soc, DateTime? at}) =>
    LiveReading(
        at: at ?? DateTime.utc(2026, 11, 16, 12),
        source: source,
        gridW: grid,
        pvW: pv,
        batteryW: bat,
        batterySocPct: soc);

/// A fake Modbus device with holding registers (absent: exception 0x02).
Future<ServerSocket> _fakeModbus(Map<int, int> regs) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((s) {
    var b = Uint8List(0);
    s.listen((data) {
      b = Uint8List.fromList([...b, ...data]);
      while (b.length >= 12) {
        final f = b.sublist(0, 12);
        b = Uint8List.fromList(b.sublist(12));
        final d = ByteData.sublistView(f);
        final a = d.getUint16(8), n = d.getUint16(10);
        final out = <int>[];
        var ok = true;
        for (var i = 0; i < n; i++) {
          final v = regs[a + i];
          if (v == null) {
            ok = false;
            break;
          }
          out.addAll([v >> 8, v & 0xFF]);
        }
        final pdu = ok ? [f[7], n * 2, ...out] : [f[7] | 0x80, 0x02];
        final o = Uint8List(7 + pdu.length);
        ByteData.sublistView(o)
          ..setUint16(0, d.getUint16(0))
          ..setUint16(4, 1 + pdu.length);
        o[6] = f[6];
        o.setRange(7, o.length, pdu);
        s.add(o);
      }
    }, onError: (_) {}, cancelOnError: true);
  });
  return server;
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

void main() {
  // c5pkg8: the old behaviour with every brand (the store list is narrower).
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

  group('LiveService rounds', () {
    test('Today back while a round still reads: the rounds go on', () async {
      final g = _Gate('Fronius');
      final svc = LiveService(readers: (_) => g, inForeground: () => true);
      final ds = _one('192.168.1.20');
      svc.start(ds);
      expect(g.reads, 1);
      svc.stop(); // app to the background …
      svc.start(ds); // … and back, while the first read still runs
      g.answer(_r('Fronius', pv: 2000, at: DateTime.now().toUtc()));
      await pumpEventQueue();
      expect(svc.reading.value?.pvW, 2000);
      expect(svc.running, isTrue,
          reason: 'a next round must be planned (it stalled before)');
      svc.stop();
    });

    test('a device unlinked during a round is not shown again', () async {
      final g = _Gate('Fronius');
      final svc = LiveService(readers: (_) => g, inForeground: () => true);
      svc.start(_one('192.168.1.20'));
      svc
        ..stop() // what "Ontkoppel" does
        ..reading.value = null;
      g.answer(_r('Fronius', pv: 2000, at: DateTime.now().toUtc()));
      await pumpEventQueue();
      expect(svc.reading.value, isNull);
      expect(svc.running, isFalse);
    });

    test('hold: a test waits for the round, rounds wait for the test',
        () async {
      final g = _Gate('Fronius');
      final svc = LiveService(readers: (_) => g, inForeground: () => true);
      svc.start(_one('192.168.1.20'));
      expect(g.reads, 1);
      var tested = false;
      final test = svc.hold(() async {
        tested = true;
        // A round that comes due now does not read.
        await svc.pollOnce();
        return g.reads;
      });
      await pumpEventQueue();
      expect(tested, isFalse, reason: 'the round is still reading');
      g.answer(_r('Fronius', pv: 100, at: DateTime.now().toUtc()));
      expect(await test, 1);
      expect(tested, isTrue);
      svc.stop();
    });

    test('linked again with the sign turned: the new item is read', () async {
      final asked = <DeviceConfig>[];
      final gates = <_Gate>[];
      final svc = LiveService(
          readers: (d) {
            asked.add(d);
            return (_Gate('Shelly')..register(gates));
          },
          inForeground: () => true);
      DevicesConfig shelly(bool flip) => DevicesConfig([
            DeviceConfig(
                protocol: DeviceProtocol.shellyEm,
                host: '192.168.1.40',
                label: 'Shelly',
                addedAt: '2026-11-16',
                flipSign: flip),
          ]);
      svc.start(shelly(false));
      svc.start(shelly(true)); // "Bewaar" after a test with the switch on
      gates.first.answer(_r('Shelly', grid: 900, at: DateTime.now().toUtc()));
      await pumpEventQueue();
      await Future<void>.delayed(Duration.zero);
      expect(asked.last.flipSign, isTrue);
      svc.stop();
    });

    test('a key that is gone is kept per device, and said on the screen',
        () async {
      final svc = LiveService(
          readers: (_) => _Fails(DeviceFault.expired),
          inForeground: () => true);
      svc.start(_one('192.168.1.20', p: DeviceProtocol.homewizardV2));
      await pumpEventQueue();
      expect(svc.lastFault['homewizard_v2@192.168.1.20'], DeviceFault.expired);
      svc.stop();
    });
  });

  testWidgets('devices screen: "key gone" under the linked meter', (t) async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..devices = _one('192.168.1.20', p: DeviceProtocol.homewizardV2);
    final live = LiveService(readers: (_) => null)
      ..lastFault['homewizard_v2@192.168.1.20'] = DeviceFault.expired;
    await t.pumpWidget(MaterialApp(
      home: DevicesScreen(
          s: s, edit: (c) => c(), discover: () async => const [], live: live),
    ));
    await t.pump();
    expect(find.textContaining(S.koppelSleutelWeg), findsOneWidget);
  });

  group('merge of several devices', () {
    test('panels of two devices add up, in any order', () {
      for (final rs in [
        [_r('Marstek', pv: 0, soc: 80, bat: 0), _r('Fronius', pv: 2500)],
        [_r('Fronius', pv: 2500), _r('Marstek', pv: 0, soc: 80, bat: 0)],
      ]) {
        expect(LiveService.merge(rs).pvW, 2500);
      }
      expect(
          LiveService.merge([_r('Zendure', pv: 400), _r('SolarEdge', pv: 2500)])
              .pvW,
          2900);
    });

    test('a Victron counts AC-coupled inverters: never both', () {
      expect(
          LiveService.merge([_r('Fronius', pv: 2500), _r('Victron', pv: 3100)])
              .pvW,
          3100);
    });

    test('charge and power of the battery come from one device', () {
      // LAUNCH-FLAGS: with kBatteryPair (on at the launch) two batteries
      // are one (test/backlog_devices_test.dart, B6); this is the rule
      // without it.
      batteryPairEnabled = false;
      addTearDown(() => batteryPairEnabled = kBatteryPair);
      final m = LiveService.merge([
        _r('Huawei', pv: 3000, soc: 40, bat: -2000),
        _r('Marstek', soc: 90, bat: -300),
      ]);
      expect(m.batterySocPct, 90);
      expect(m.batteryW, -300);
    });
  });

  group('stale and impossible values', () {
    test('a grid value unchanged for 10 minutes is no longer "now"', () {
      final svc = LiveService(readers: (_) => null);
      var t = DateTime.utc(2026, 11, 16, 12);
      LiveReading at(double g) =>
          withClock(Clock.fixed(t), () => svc.unfreeze('h', _r('HomeWizard', grid: g, at: t)));
      expect(at(1500).gridW, 1500);
      t = t.add(const Duration(minutes: 9));
      expect(at(1500).gridW, 1500);
      t = t.add(const Duration(minutes: 2));
      expect(at(1500).gridW, isNull);
      expect(at(1501).gridW, 1501, reason: 'it moves again');
      // A quiet house below 100 W is left alone.
      expect(at(60).gridW, 60);
      t = t.add(const Duration(minutes: 30));
      expect(at(60).gridW, 60);
    });

    test('panels far above the kWp the user gave are dropped', () {
      final svc = LiveService(readers: (_) => null)..panelKwp = 3;
      expect(svc.plausible(_r('SMA', pv: 30000, soc: 50)).pvW, isNull);
      expect(svc.plausible(_r('SMA', pv: 30000, soc: 50)).batterySocPct, 50);
      expect(svc.plausible(_r('SMA', pv: 5000)).pvW, 5000);
      svc.panelKwp = null;
      expect(svc.plausible(_r('SMA', pv: 30000)).pvW, 30000);
    });

    test('SunSpec 802 at 0 W while FULL or HOLDING is 0 W, not unknown', () {
      final r = List<int>.filled(64, 0);
      r[11] = 100; // SoC
      r[16] = 5; // FULL
      r[47] = 0; // W
      final v = SunSpecValues();
      readSunSpecModel(const SunSpecModel(802, 0, 62), r, v);
      expect(v.batteryW, 0);
    });
  });

  group('HomeWizard: only a P1 meter is the grid [P]', () {
    test('an Energy Socket answer is not the grid', () {
      expect(
          () => HomeWizardV1Reader.parse({
                'wifi_ssid': 'x',
                'active_power_w': 1850.0,
                'active_voltage_v': 230.1,
                'active_current_a': 8.0,
              }, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
      // A P1 answer (and a bare one) still reads.
      expect(
          HomeWizardV1Reader.parse(
              {'smr_version': 50, 'active_power_w': -678}, DateTime.utc(2026))
              .gridW,
          -678);
      expect(
          HomeWizardV1Reader.parse({'active_power_w': 12}, DateTime.utc(2026))
              .gridW,
          12);
    });

    test('search lists P1 meters only (sockets advertise the same)', () {
      final found = foundFromBonjour([
        {'host': '192.168.1.10', 'port': 80, 'txt': {'product_type': 'HWE-P1'}},
        {'host': '192.168.1.11', 'port': 80, 'txt': {'product_type': 'HWE-SKT'}},
        {'host': '192.168.1.12', 'port': 80, 'txt': {'product_type': 'HWE-KWH3'}},
        {'host': '192.168.1.13', 'port': 80, 'txt': <String, String>{}},
      ]);
      expect([for (final f in found) f.host], ['192.168.1.10', '192.168.1.13']);
    });
  });

  test('OpenDTU: no reachable inverter, no "now" value', () {
    final stale = {
      'inverters': [
        {'serial': '1', 'poll_enabled': true, 'reachable': false},
        {'serial': '2', 'poll_enabled': false, 'reachable': false},
      ],
      'total': {
        'Power': {'v': 612.4, 'u': 'W', 'd': 1}
      },
    };
    expect(OpenDtuReader.parse(stale, DateTime.utc(2026)).pvW, isNull);
    (stale['inverters'] as List)[0]['reachable'] = true;
    expect(OpenDtuReader.parse(stale, DateTime.utc(2026)).pvW, 612.4);
  });

  test('SunSpec: a model at the end of the register space is no crash',
      () async {
    final regs = <int, int>{
      50000: kSunSpecMarker[0],
      50001: kSunSpecMarker[1],
      50002: 1,
      50003: 15520, // model 1, long: the next one starts at 65524
      for (var a = 50004; a < 50068; a++) a: 0,
      65524: 103,
      65525: 100, // L runs past 0xFFFF
      for (var a = 65526; a < 0x10000; a++) a: 0,
    };
    final server = await _fakeModbus(regs);
    addTearDown(server.close);
    final r = SunSpecReader('127.0.0.1', ports: [server.port], unitIds: [1]);
    final got = await r.read();
    expect(got.pvW, isNull);
    expect(r.last!.models, [1, 103]);
  });

  group('the test on the devices screen ends with words', () {
    testWidgets('a reader error of another kind', (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => _Throws(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      await _tap(t, 'merk_fronius_solar_api');
      await t.pump();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.30');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      expect(find.text(S.koppelOnbekend), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('HomeWizard v2: a key the phone cannot store', (t) async {
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          secrets: const _BrokenStore(),
          tokenStep: (_) async => const HomeWizardToken(
              'aabbccddeeff', '0123456789ABCDEF0123456789ABCDEF'),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      await _tap(t, 'merk_homewizardV2');
      await t.pump();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.31');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      expect(find.text(S.koppelSleutelNietBewaard), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });

  group('device_sim.py --attack against the readers', () {
    Process? sim;
    late int http, modbus, marstek;
    Future<Map<String, int>> startSim(List<String> attacks) async {
      final p = await Process.start('python3', [
        '-I', 'tool/device_sim.py', '--bind', '127.0.0.1', //
        '--http-port', '0', '--modbus-port', '0', '--quiet',
        '--apsystems-port', '0', '--marstek-port', '0',
        for (final a in attacks) ...['--attack', a],
      ]);
      sim = p;
      final got = <String, int>{};
      await for (final l in p.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        final parts = l.split(' ');
        got[parts[0]] = int.parse(parts[1]);
        if (got.length == 4) break;
      }
      return got;
    }

    tearDown(() => sim?.kill());

    test('HomeWizard socket and OpenDTU at night', () async {
      final got = await startSim(['hw-socket', 'dtu-night']);
      http = got['HTTP']!;
      await expectLater(HomeWizardV1Reader('127.0.0.1', port: http).read(),
          throwsA(isA<DeviceException>()));
      expect((await OpenDtuReader('127.0.0.1', port: http).read()).pvW, isNull);
    });

    test('Huawei: unit 1 silent, unit 0 answers', () async {
      final got = await startSim(['huawei-silent-unit1']);
      modbus = got['MODBUS']!;
      final r = HuaweiModbusReader('127.0.0.1',
          port: modbus, settle: Duration.zero);
      final v = await r.read();
      expect(v.pvW, 3200);
      expect(r.foundUnit, 0);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('regression: Modbus reset and stale answers, Marstek noise',
        () async {
      var got = await startSim(['modbus-stale-tid', 'marstek-noise']);
      modbus = got['MODBUS']!;
      marstek = got['MARSTEK']!;
      final v = await VictronModbusReader('127.0.0.1', port: modbus).read();
      expect(v.pvW, 2000);
      final m = await MarstekUdpReader('127.0.0.1', port: marstek).read();
      expect(m.batterySocPct, 72, reason: 'the foreign packet said 1 %');
      sim!.kill();
      got = await startSim(['modbus-rst']);
      await expectLater(
          VictronModbusReader('127.0.0.1', port: got['MODBUS']!).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
      await expectLater(
          SunSpecReader('127.0.0.1', ports: [got['MODBUS']!]).read(),
          throwsA(isA<DeviceException>()));
    }, timeout: const Timeout(Duration(seconds: 40)));
  });
}
