// KOPPEL-4: test report (redaction), release switch, and the desktop
// simulator tool/device_sim.py against the app's own readers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/devices/readers/victron_modbus.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/sungrow_modbus.dart';
import 'package:sunmoment/devices/test_report.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

void main() {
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
  group('test report', () {
    test('rounds values, keeps only safe info, no address or serial', () {
      final r = deviceTestReport(
        brand: 'SMA',
        protocol: 'sunspec_tcp',
        port: 502,
        unit: 126,
        reading: LiveReading(
            at: DateTime.utc(2026, 11, 14),
            source: 'SMA',
            gridW: -678.4,
            pvW: 2304,
            batterySocPct: 64.2),
        info: {
          'manufacturer': 'SMA',
          'firmware': '3.10.5',
          'sn': '3001234567',
          'wifi_ssid': 'Thuis van Jansen',
          'host': '192.168.1.20',
        },
        platform: 'android',
      );
      expect(r, contains('Brand: SMA'));
      expect(r, contains('Port: 502'));
      expect(r, contains('Unit id: 126'));
      expect(r, contains('Grid: -680 W'));
      expect(r, contains('Panels: 2300 W'));
      expect(r, contains('Battery charge: 64 %'));
      expect(r, contains('Firmware: 3.10.5'));
      expect(r, isNot(contains('3001234567')));
      expect(r, isNot(contains('Jansen')));
      expect(r, isNot(contains('192.168')));
    });

    test('errors keep their code, never an OS message with an address', () {
      final r = deviceTestReport(
        brand: 'Victron',
        protocol: 'victron_modbus',
        error: ModbusException(0x0B),
      );
      expect(r, contains('Result: ERROR unreachable'));
      expect(r, contains('Modbus exception: 11'));
      final r2 = deviceTestReport(
        brand: 'Fronius',
        protocol: 'fronius_solar_api',
        error: const DeviceException(DeviceFault.unreachable,
            'No route to host, address = 192.168.178.40, port = 80'),
      );
      expect(r2, contains('Result: ERROR unreachable'));
      expect(r2, isNot(contains('192.168')));
      expect(r2, isNot(contains('Detail')));
      expect(
          deviceTestReport(
              brand: 'Fronius',
              protocol: 'fronius_solar_api',
              error: const DeviceException(DeviceFault.unknownAnswer, 'status 500')),
          contains('Detail: status 500'));
    });

    test('redact removes addresses, names, mail and ids', () {
      expect(redact('at 10.0.0.7 now'), 'at [ip] now');
      expect(redact('fd12:3456::1 ok'), '[ip] ok');
      expect(redact('::1 ok'), '[ip] ok');
      expect(redact('fe80:0:0:0:1:2:3:4 ok'), '[ip] ok');
      expect(redact('at 10:00:00 ok'), 'at 10:00:00 ok');
      expect(redact('mac a4:c1:38:0f:2b:9e ok'), 'mac [id] ok');
      expect(redact('p1meter-abc.local ok'), '[host] ok');
      expect(redact('mac A4-C1-38-0F-2B-9E ok'), 'mac [id] ok');
      expect(redact('mail a@b.example'), 'mail [email]');
      expect(redact('SN 3C39E7AB12F4'), 'SN [id]');
      expect(redact('serial 12345678'), 'serial [id]');
      expect(redact('Firmware: 1.17.3'), 'Firmware: 1.17.3');
      expect(redact('Model: Primo GEN24 6.0'), 'Model: Primo GEN24 6.0');
    });
  });

  group('release switch', () {
    test('on in debug, off in a release without the build switch', () {
      // Tests run in debug.
      expect(kDeviceLink, isTrue);
      // Linking is public since the release of 23 December 2026.
      expect(kDeviceLinkForAll, isTrue);
      expect(kDeviceLinkBuild, isFalse);
    });

    test('only tested brands lose "Proef"', () {
      for (final b in DeviceBrand.values) {
        expect(deviceBrandTrial(b.key), !kDeviceLinkTested.contains(b.key));
      }
      expect(deviceBrandTrial('sma', tested: {'sma'}), isFalse);
      expect(deviceBrandTrial('fronius_solar_api', tested: {'sma'}), isTrue);
      final keys = {for (final b in DeviceBrand.values) b.key};
      expect(keys.containsAll(kDeviceLinkTested), isTrue,
          reason: 'a tested key must be a real brand key');
    });

    testWidgets('a test version with linking: one row, new and read-only',
        (t) async {
      deviceLinkTrialRow = true;
      addTearDown(() => deviceLinkTrialRow = false);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: DevicesPart(
                      s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
                      edit: (c) => c())))));
      expect(find.byKey(const ValueKey('koppel_rij')), findsOneWidget);
      // Verbeteringen A38: with brands read via the internet on the list.
      expect(
          find.text(deviceLinkOffersCloud
              ? S.koppelProefUitlegCloud
              : S.koppelProefUitleg),
          findsOneWidget);
    });

    // Advice of 18 November 2026 (internal notes
    // koppelen-advies-2026-11-18.md), step 1a and 1b: the public version
    // has no row, and does not read what an earlier test version linked.
    testWidgets('linking off: no row in Settings', (t) async {
      deviceLinkOn = false;
      addTearDown(() => deviceLinkOn = kDeviceLink);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig([
          DeviceConfig(
              protocol: DeviceProtocol.froniusSolarApi,
              host: '192.168.1.20',
              label: 'Fronius',
              addedAt: '2026-11-18'),
        ]);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: DevicesPart(s: s, edit: (c) => c())))));
      expect(find.byKey(const ValueKey('koppel_rij')), findsNothing);
      expect(find.byKey(const ValueKey('groep_koppel')), findsNothing);
    });

    test('linking off: a linked device is not read', () async {
      final devices = DevicesConfig([
        DeviceConfig(
            protocol: DeviceProtocol.froniusSolarApi,
            host: '192.168.1.20',
            label: 'Fronius',
            addedAt: '2026-11-18'),
      ]);
      var asked = 0;
      DeviceReader? readers(DeviceConfig d) {
        asked++;
        return null;
      }

      deviceLinkOn = false;
      addTearDown(() => deviceLinkOn = kDeviceLink);
      final off = LiveService(readers: readers)..start(devices);
      await Future<void>.delayed(Duration.zero);
      off.stop();
      expect(asked, 0, reason: 'off: no reader is even looked up');
      expect(off.reading.value, isNull);

      deviceLinkOn = true;
      final on = LiveService(readers: readers)..start(devices);
      await Future<void>.delayed(Duration.zero);
      on.stop();
      expect(asked, greaterThan(0), reason: 'on: the device is read');
    });
  });

  group('screen', () {
    setUp(() => debugAllowLoopback = true);
    tearDown(() => debugAllowLoopback = false);

    testWidgets('after a first good reading: a gentle ask and the report',
        (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => _Fake(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      await _tap(t, 'merk_fronius_solar_api');
      await t.pump();
      expect(find.byKey(const ValueKey('koppel_verslag')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await _tap(t, 'koppel_test');
      await t.pump();
      await t.pump();
      expect(find.text(S.koppelVerslagVraag), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_verslag')), findsOneWidget);
    });
  });

  group('device_sim.py against the readers', () {
    Process? sim;
    late int http, modbus, aps, marstek;
    setUpAll(() async {
      final p = await Process.start('python3', [
        '-I', 'tool/device_sim.py', '--bind', '127.0.0.1', //
        '--http-port', '0', '--modbus-port', '0', '--quiet',
        '--apsystems-port', '0', '--marstek-port', '0', // RES-KOPPEL-2
      ]);
      sim = p;
      final lines = p.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .asBroadcastStream();
      final got = <String, int>{};
      await for (final l in lines) {
        final parts = l.split(' ');
        got[parts[0]] = int.parse(parts[1]);
        if (got.length == 4) break;
      }
      http = got['HTTP']!;
      modbus = got['MODBUS']!;
      aps = got['APSYSTEMS']!;
      marstek = got['MARSTEK']!;
    });
    tearDownAll(() => sim?.kill());
    setUp(() {
      debugAllowLoopback = true;
      // testWidgets in this file installs a fake HttpClient; real sockets here.
      HttpOverrides.global = null;
    });
    tearDown(() => debugAllowLoopback = false);

    test('HomeWizard v1', () async {
      final r = HomeWizardV1Reader('127.0.0.1', port: http);
      expect((await r.read()).gridW, -678);
      expect(r.info['meter_model'], isNotEmpty);
    });

    test('Fronius', () async {
      final r = FroniusSolarApiReader('127.0.0.1', port: http);
      final got = await r.read();
      expect(got.gridW, closeTo(-512, 0.01));
      expect(got.batterySocPct, 55);
      expect(r.info['powerflow_version'], '12');
    });

    test('SunSpec hybrid (1, 103, 124, 802) and a clean report', () async {
      final r = SunSpecReader('127.0.0.1', ports: [modbus]);
      final got = await r.read();
      expect(got.batterySocPct, closeTo(64.2, 1e-9));
      expect(got.batteryW, -1500);
      expect(r.info['models'], '1 120 103 124 802');
      final report = deviceTestReport(
          brand: 'SunSpec',
          protocol: 'sunspec_tcp',
          port: r.found!.port,
          unit: r.found!.unit,
          reading: got,
          info: r.info);
      expect(r.last!.serial, isNotNull);
      expect(report, isNot(contains(r.last!.serial!)));
      expect(report, contains('SunSpec models: 1 120 103 124 802'));
    });

    test('Victron', () async {
      final got = await VictronModbusReader('127.0.0.1', port: modbus).read();
      expect(got.gridW, -300);
      expect(got.pvW, 2000);
      expect(got.batteryW, -1000);
      expect(got.batterySocPct, 55);
    });

    // RES-KOPPEL-2: the new brands against the simulator.
    test('Huawei (0x03, high word first)', () async {
      final got = await HuaweiModbusReader('127.0.0.1',
              port: modbus, settle: Duration.zero)
          .read();
      expect(got.pvW, 3200);
      expect(got.gridW, -1200);
      expect(got.batteryW, -800);
      expect(got.batterySocPct, 64.5);
    });

    test('Sungrow (0x04, low word first)', () async {
      final got = await SungrowModbusReader('127.0.0.1', port: modbus).read();
      expect(got.pvW, 2500);
      expect(got.gridW, -700);
      expect(got.batteryW, -1000);
      expect(got.batterySocPct, 55);
    });

    test('Shelly, OpenDTU, APsystems, Marstek', () async {
      expect((await ShellyEmReader('127.0.0.1', port: http).read()).gridW,
          -1200);
      expect((await OpenDtuReader('127.0.0.1', port: http).read()).pvW, 612.4);
      expect((await ApsystemsEz1Reader('127.0.0.1', port: aps).read()).pvW,
          610);
      final m = await MarstekUdpReader('127.0.0.1', port: marstek).read();
      expect(m.batteryW, -600);
      expect(m.batterySocPct, 72);
    });
  });
}

class _Fake implements DeviceReader {
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      LiveReading(at: DateTime.now().toUtc(), source: 'Fronius', gridW: -900);
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  // RES-KOPPEL-2: a longer brand list; built is not yet on screen.
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}
