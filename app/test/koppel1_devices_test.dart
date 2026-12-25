// KOPPEL-1 (internal notes, step 1): the reader frame,
// HomeWizard P1 (API v1) and Fronius Solar API against fake HTTP servers
// with the examples from the makers' own documentation
// (test/fixtures/devices), the `devices` key, the live line and the
// "Koppel je meter of omvormer" screen.
import 'package:clock/clock.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/live_line.dart';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/devices/$name').readAsStringSync())
        as Map<String, dynamic>;

/// A fake device on 127.0.0.1: [handler] answers every request; the paths
/// and methods asked are kept.
class FakeDevice {
  late HttpServer server;
  final asked = <String>[];
  Future<void> start(
      FutureOr<void> Function(HttpRequest r) handler) async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      asked.add('${r.method} ${r.uri.path}');
      await handler(r);
    });
  }

  int get port => server.port;
  Future<void> close() => server.close(force: true);
}

Future<void> json(HttpRequest r, Object body, {int status = 200}) async {
  r.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
  await r.response.close();
}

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
  setUp(() {
    // flutter_test answers every HttpClient with 400; the fake devices
    // here are real servers on 127.0.0.1.
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => debugAllowLoopback = false);

  group('private addresses only (§6)', () {
    test('home ranges and .local pass; the internet does not', () {
      debugAllowLoopback = false;
      for (final h in [
        '10.0.0.5',
        '172.16.0.1',
        '172.31.255.254',
        '192.168.1.23',
        '169.254.10.1',
        'fd12:3456::1',
        '[fd00::1]',
        'p1meter-abc123.local',
      ]) {
        expect(isPrivateHost(h), isTrue, reason: h);
      }
      for (final h in [
        '8.8.8.8',
        '172.32.0.1',
        '172.15.255.1',
        '192.169.0.1',
        '127.0.0.1',
        '::1',
        '2001:db8::1',
        'fe80::1',
        'example.com',
        'evil.local.example.com',
        '192.168.1.23.nip.io',
        '',
        'localhost',
      ]) {
        expect(isPrivateHost(h), isFalse, reason: h);
      }
    });

    test('a public address is refused before anything is sent', () async {
      final dev = FakeDevice();
      await dev.start((r) => json(r, fixture('homewizard_v1_data_p1_1fase.json')));
      addTearDown(dev.close);
      debugAllowLoopback = false;
      await expectLater(
          HomeWizardV1Reader('127.0.0.1', port: dev.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.notPrivate)));
      expect(dev.asked, isEmpty);
    });
  });

  group('HomeWizard P1, API v1 [P]', () {
    test('GET /api/v1/data; the docs example: 678 W fed in', () async {
      final dev = FakeDevice();
      await dev.start((r) => json(r, fixture('homewizard_v1_data_p1_1fase.json')));
      addTearDown(dev.close);
      final at = DateTime.utc(2026, 11, 14, 12, 4);
      final r = await HomeWizardV1Reader('127.0.0.1',
              port: dev.port, now: () => at)
          .read();
      expect(dev.asked, ['GET /api/v1/data']);
      expect(r.gridW, -678);
      expect(r.pvW, isNull);
      expect(r.source, 'HomeWizard');
      expect(r.at, at);
    });

    test('missing power or another status: an answer it does not know',
        () async {
      expect(
          () => HomeWizardV1Reader.parse({'wifi_ssid': 'x'}, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()));
      final dev = FakeDevice();
      await dev.start((r) => json(r, {'error': 'x'}, status: 404));
      addTearDown(dev.close);
      await expectLater(
          HomeWizardV1Reader('127.0.0.1', port: dev.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
    });
  });

  group('Fronius Solar API V1 [P]', () {
    test('hybrid (Listing 57): grid, panels, battery and its charge',
        () async {
      final dev = FakeDevice();
      await dev.start((r) => json(r, fixture('fronius_powerflow_hybrid.json')));
      addTearDown(dev.close);
      final r =
          await FroniusSolarApiReader('127.0.0.1', port: dev.port).read();
      expect(dev.asked, ['GET /solar_api/v1/GetPowerFlowRealtimeData.fcgi']);
      expect(r.gridW, closeTo(-511.99, 0.001));
      expect(r.pvW, closeTo(941.6, 0.001));
      expect(r.batteryW, closeTo(-384.7, 0.001)); // charging
      expect(r.batterySocPct, 55);
      expect(r.source, 'Fronius');
    });

    test('non hybrid (Listing 58): no meter, only the panels', () {
      final r = FroniusSolarApiReader.parse(
          fixture('fronius_powerflow_non_hybrid.json'), DateTime.utc(2026));
      expect(r.gridW, isNull);
      expect(r.pvW, 410);
      expect(r.batteryW, isNull);
      expect(r.batterySocPct, isNull);
    });

    test('GEN24 Primo (Listing 59): no battery, no false 0 % charge', () {
      final r = FroniusSolarApiReader.parse(
          fixture('fronius_powerflow_gen24_primo.json'), DateTime.utc(2026));
      expect(r.gridW, 0);
      expect(r.pvW, closeTo(129.96, 0.01));
      expect(r.batterySocPct, isNull);
    });

    test('404 on GEN24: the Solar API is off (§3 of the PDF)', () async {
      final dev = FakeDevice();
      await dev.start((r) => json(r, {}, status: 404));
      addTearDown(dev.close);
      await expectLater(
          FroniusSolarApiReader('127.0.0.1', port: dev.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.apiOff)));
    });

    test('a status code other than 0 is not a reading', () {
      final j = fixture('fronius_powerflow_hybrid.json');
      (j['Head'] as Map)['Status'] = {'Code': 8};
      expect(() => FroniusSolarApiReader.parse(j, DateTime.utc(2026)),
          throwsA(isA<DeviceException>()));
    });
  });

  group('guards', () {
    test('no answer in time: unreachable', () async {
      final dev = FakeDevice();
      final hang = Completer<void>();
      await dev.start((r) => hang.future);
      addTearDown(() async {
        hang.complete();
        await dev.close();
      });
      final sw = Stopwatch()..start();
      await expectLater(
          HomeWizardV1Reader('127.0.0.1', port: dev.port)
              .read(timeout: const Duration(milliseconds: 300)),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
      expect(sw.elapsed, lessThan(const Duration(seconds: 3)));
    });

    // KOPPEL-3: a closed port is "refused" (a device there, interface off).
    test('nobody listening: refused', () async {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      await expectLater(
          FroniusSolarApiReader('127.0.0.1', port: port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.refused)));
    });

    test('an answer over 64 KB is not read on', () async {
      final dev = FakeDevice();
      await dev.start((r) async {
        r.response.write('{"active_power_w": 1, "x": "${'a' * 70000}"}');
        await r.response.close();
      });
      addTearDown(dev.close);
      await expectLater(
          HomeWizardV1Reader('127.0.0.1', port: dev.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
    });

    test('a redirect is not followed', () async {
      final dev = FakeDevice();
      await dev.start((r) async {
        r.response
          ..statusCode = 302
          ..headers.set('location', 'http://8.8.8.8/api/v1/data');
        await r.response.close();
      });
      addTearDown(dev.close);
      await expectLater(
          HomeWizardV1Reader('127.0.0.1', port: dev.port).read(),
          throwsA(isA<DeviceException>()));
      expect(dev.asked, ['GET /api/v1/data']);
    });

    test('nonsense values are dropped', () {
      final r = LiveReading(
          at: DateTime.utc(2026),
          source: 'x',
          gridW: 250000,
          pvW: double.nan,
          batterySocPct: 140);
      expect(r.gridW, isNull);
      expect(r.pvW, isNull);
      expect(r.batterySocPct, isNull);
      expect(r.isEmpty, isTrue);
    });
  });

  group('the devices key (§3.1)', () {
    // SAFE-PAIR (19 December 2026): the addresses go to the housemates
    // (each phone reads the device itself), never a device with a token
    // (test/veilig_koppelen_delen_test.dart).
    test('in the register: a house key, shared since SAFE-PAIR', () {
      final info = settingsKeyInfo['devices']!;
      expect(info.scope, KeyScope.house);
      expect(info.shared, isTrue);
      expect(kSharedSettingsKeys, contains('devices'));
    });

    test('missing: empty; stored and read back', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(s.toJson().containsKey('devices'), isFalse);
      expect(Settings.fromJson(s.toJson()).devices.items, isEmpty);
      s.devices = s.devices.withDevice(DeviceConfig(
          protocol: DeviceProtocol.homewizardV1,
          host: '192.168.1.23',
          serial: '5c2fafaabbcc',
          label: 'HomeWizard P1',
          addedAt: '2026-11-14'));
      final j = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
      expect(j['devices'], {
        'v': 1,
        'items': [
          {
            'kind': 'p1',
            'protocol': 'homewizard_v1',
            'host': '192.168.1.23',
            'serial': '5c2fafaabbcc',
            'label': 'HomeWizard P1',
            'addedAt': '2026-11-14',
          }
        ]
      });
      final back = Settings.fromJson(j).devices.usable.single;
      expect(back.protocol, DeviceProtocol.homewizardV1);
      expect(back.host, '192.168.1.23');
      expect(jsonEncode(back.toJson().keys.where((k) => k.contains('oken')).toList()), '[]');
    });

    test('an unknown protocol and unknown fields survive, unused', () {
      final raw = {
        'v': 1,
        'items': [
          {
            'kind': 'battery',
            'protocol': 'sonnen_v2',
            'host': '192.168.1.40',
            'label': 'sonnen',
            'addedAt': '2026-12-01'
          },
          {
            'kind': 'inverter',
            'protocol': 'fronius_solar_api',
            'host': '192.168.1.50',
            'label': 'Fronius',
            'addedAt': '2026-11-14',
            'later': {'x': 1}
          },
        ]
      };
      final c = DevicesConfig.fromJson(raw);
      expect(c.usable.map((d) => d.host), ['192.168.1.50']);
      expect(c.toJson(), raw);
    });

    test('a newer version is kept whole and not used', () {
      final raw = {
        'v': 2,
        'items': [
          {'protocol': 'homewizard_v1', 'host': '192.168.1.23'}
        ],
        'new': true
      };
      final c = DevicesConfig.fromJson(raw);
      expect(c.readOnly, isTrue);
      expect(c.usable, isEmpty);
      expect(c.toJson(), raw);
      expect(
          c
              .withDevice(DeviceConfig(
                  protocol: DeviceProtocol.froniusSolarApi,
                  host: '192.168.1.5',
                  label: 'Fronius',
                  addedAt: '2026-11-14'))
              .toJson(),
          raw);
    });

    test('one per kind: a second meter replaces the first', () {
      DeviceConfig hw(String h) => DeviceConfig(
          protocol: DeviceProtocol.homewizardV1,
          host: h,
          label: 'HomeWizard P1',
          addedAt: '2026-11-14');
      final fr = DeviceConfig(
          protocol: DeviceProtocol.froniusSolarApi,
          host: '192.168.1.50',
          label: 'Fronius',
          addedAt: '2026-11-14');
      final c = DevicesConfig.empty
          .withDevice(hw('192.168.1.2'))
          .withDevice(fr)
          .withDevice(hw('192.168.1.3'));
      expect(c.items.map((d) => d.host), ['192.168.1.50', '192.168.1.3']);
      expect(c.without(fr).items.map((d) => d.host), ['192.168.1.3']);
    });

    test('settings_v1 holds no token', () {
      final src = File('lib/devices/device_config.dart').readAsStringSync();
      expect(src.contains("'token'"), isFalse);
    });
  });

  group('the live line (§1.4, §1.5)', () {
    final at = DateTime.utc(2026, 11, 14, 11, 4);
    LiveReading r({double? grid, double? pv, double? soc, DateTime? when}) =>
        LiveReading(
            at: when ?? at,
            source: 'Fronius',
            gridW: grid,
            pvW: pv,
            batterySocPct: soc);

    test('sentences, Dutch', () {
      expect(liveLineText(r(grid: -1800), at),
          'Nu 1,8 kW over: een goed moment om iets aan te zetten.');
      expect(liveLineText(r(grid: 400), at),
          'Nu haal je 0,4 kW van het net.');
      expect(liveLineText(r(pv: 2300), at), 'Je panelen leveren nu 2,3 kW.');
      expect(liveLineText(r(grid: 30, soc: 64), at), 'Je batterij is 64% vol.');
      expect(liveLineText(r(grid: -1000, soc: 96), at),
          'Nu 1,0 kW over: een goed moment om iets aan te zetten. '
          'Batterij vol: wat je nu aanzet, komt van de zon.');
      // About nothing either way, no battery: no line.
      expect(liveLineText(r(grid: -40), at), isNull);
    });

    test('older than 2 minutes is never "nu"', () {
      final x = r(grid: -1800);
      expect(liveLineText(x, at.add(const Duration(minutes: 2))), isNotNull);
      expect(liveLineText(x, at.add(const Duration(minutes: 2, seconds: 1))),
          isNull);
      expect(liveLineText(x, at.subtract(const Duration(minutes: 5))), isNull);
      expect(liveLineText(null, at), isNull);
    });

    test('every language has the sentences', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final t in [
          S.liveOver('1,8'),
          S.liveVanNet('1,8'),
          S.livePanelen('1,8'),
          S.koppelGeluktTerug('1,8'),
        ]) {
          expect(t, contains('1,8'), reason: l.name);
        }
        expect(S.liveBatterij(64), contains('64'), reason: l.name);
        expect(S.liveGemetenDoor('Fronius', '12:04'),
            allOf(contains('Fronius'), contains('12:04')),
            reason: l.name);
        expect(S.koppelTitel, isNotEmpty);
      }
    });
  });

  group('live service: only in the foreground', () {
    DevicesConfig one() => DevicesConfig.empty.withDevice(DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.50',
        label: 'Fronius',
        addedAt: '2026-11-14'));

    test('reads, merges, and stops in the background', () async {
      var foreground = true;
      var reads = 0;
      final svc = LiveService(
          readers: (d) => _Fixed(() {
                reads++;
                return LiveReading(
                    at: clock.now().toUtc(), source: 'Fronius', gridW: -900);
              }),
          inForeground: () => foreground);
      svc.start(one());
      await pumpEventQueue();
      expect(reads, 1);
      expect(svc.reading.value!.gridW, -900);
      // The same devices again (a rebuild of Today): no extra read.
      svc.start(one());
      await pumpEventQueue();
      expect(reads, 1);
      foreground = false;
      await svc.pollOnce();
      expect(reads, 1);
      expect(svc.running, isFalse);
      svc.stop();
    });

    test('no device: nothing runs', () {
      final svc = LiveService(readers: (_) => throw StateError('no'));
      svc.start(DevicesConfig.empty);
      expect(svc.running, isFalse);
      expect(svc.reading.value, isNull);
    });

    test('the meter gives the grid, the inverter the panels and battery', () {
      final t = DateTime.utc(2026, 11, 14, 12);
      final m = LiveService.merge([
        LiveReading(
            at: t,
            source: 'Fronius',
            gridW: -500,
            pvW: 2000,
            batterySocPct: 70),
        LiveReading(
            at: t.subtract(const Duration(seconds: 5)),
            source: 'HomeWizard',
            gridW: -650),
      ]);
      expect(m.gridW, -650);
      expect(m.pvW, 2000);
      expect(m.batterySocPct, 70);
      expect(m.source, 'HomeWizard');
      expect(m.at, t.subtract(const Duration(seconds: 5)));
    });
  });

  test('mDNS TXT keys (HomeWizard discovery [P])', () {
    expect(
        txtMap('api_enabled=0\npath=/api/v1\nserial=5c2fafaabbcc\n'
            'product_type=HWE-P1'),
        {
          'api_enabled': '0',
          'path': '/api/v1',
          'serial': '5c2fafaabbcc',
          'product_type': 'HWE-P1',
        });
  });

  test('no reader posts, puts or deletes: only GET (§0, §6)', () {
    for (final f in Directory('lib/devices').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      // KOPPEL-3: HomeWizard v2's token request is the one POST, checked
      // in koppel3_devices_test.dart.
      if (f.path.endsWith('homewizard_v2.dart')) continue;
      final src = f.readAsStringSync();
      // KOPPEL-WERELD (20 December 2026): two makers only document a POST.
      // FRITZ!: the login and logout of the Technical Note, to
      // login_sid.lua only. Indevolt: its one read call, Indevolt.GetData,
      // with an empty body.
      if (f.path.endsWith('fritz_smart_energy.dart')) {
        expect(src, contains("'/login_sid.lua'"));
        expect(RegExp(r'\.postUrl\(').allMatches(src), hasLength(1));
        expect(src, isNot(contains('setswitch')));
        continue;
      }
      // Home Assistant: the websocket upgrade is a GET through openUrl;
      // on the socket only auth and get_states (a read) are sent.
      if (f.path.endsWith('readers/home_assistant.dart')) {
        expect(RegExp(r'\.openUrl\(').allMatches(src), hasLength(1));
        expect(src, contains("client.openUrl('GET', uri)"));
        expect(src, isNot(contains("'type': 'call_service'")));
        expect(src, isNot(contains('"type": "call_service"')));
        continue;
      }
      if (f.path.endsWith('readers/indevolt.dart')) {
        expect(src, contains("'/rpc/Indevolt.GetData'"));
        expect(src, contains('rq.contentLength = 0;'));
        expect(src, isNot(contains('/rpc/Indevolt.Set')));
        continue;
      }
      // KOPPEL-H2 (21 December 2026): the one POST in lan_tls.dart is the
      // Bosch K 40 RF token request its docs prescribe (/auth/token, form
      // fields); nothing else can be posted, and never a revoke or a set.
      if (f.path.endsWith('devices/lan_tls.dart')) {
        expect(RegExp(r'\.postUrl\(').allMatches(src), hasLength(1));
        expect(src, contains("if (form != null && path != '/auth/token')"));
        expect(src, contains('await lanAddress(u.host)'));
        expect(src, contains('if (!isPrivateHost(host))'));
        continue;
      }
      // KOPPEL-CLOUD (21 December 2026): a cloud route with the user's own
      // key, test builds only. cloud_http.dart sends GET, and POST only to
      // the two read calls of the Fox ESS Open API (J-cloud-sleutels.md
      // §4); the readers never send on their own.
      if (f.path.endsWith('devices/cloud_http.dart')) {
        expect(src, contains("if (method != 'GET' &&"));
        expect(src, contains("'/op/v0/device/list',"));
        expect(src, contains("'/op/v0/device/real/query',"));
        expect(src, contains('kCloudPostPaths.contains(uri.path)'));
        expect(src, contains("if (uri.scheme != 'https' ||"));
        expect(src, contains('!isCloudHost(uri.host) ||'));
        // EIGEN-PRIJS (21 December 2026): a cloud route with the user's own account, test builds only. POST to
        // Tibber only to its token endpoint (the OAuth login and refresh);
        // Tibber's login server takes nothing else.
        expect(src, contains("const kTibberTokenPath = '/connect/token';"));
        expect(src, contains('uri.host == kTibberAuthHost &&'));
        expect(src, contains('uri.path == kTibberTokenPath)) {'));
        expect(src,
            contains('if (uri.host == kTibberAuthHost && uri.path != kTibberTokenPath)'));
        continue;
      }
      if (f.path.endsWith('readers/fox_ess_cloud.dart') ||
          f.path.endsWith('readers/senec_connect.dart') ||
          f.path.endsWith('readers/victron_vrm.dart')) {
        expect(src, contains('cloudRequest('));
        expect(src, isNot(contains('HttpClient')));
        expect(src, isNot(contains('package:http/')));
      }
      // WITGOED (21 December 2026): Home Connect is a cloud API, not a
      // reader. Its POSTs are the Device Flow token requests; its one PUT
      // is "Zet eindtijd" (programs/active), sent only after a tap and a
      // confirm. Only the two Home Connect hosts, never retried.
      if (f.path.endsWith('devices/home_connect.dart')) {
        expect(RegExp(r"'(POST|PUT)'").allMatches(src), hasLength(4));
        expect(src, contains("'/security/oauth/device_authorization'"));
        expect(src, contains("'/security/oauth/token'"));
        expect(src, contains("_api('PUT', '\$base/programs/active'"));
        expect(src, contains('if (!kHomeConnectHosts.contains(_base.host)'));
        expect(src, isNot(contains('client_secret')));
        continue;
      }
      if (f.path.endsWith('readers/sunstrong_pvs.dart')) {
        expect(src, isNot(contains('set=')));
      }
      if (f.path.endsWith('readers/bosch_k40.dart')) {
        expect(src, isNot(contains('/auth/revoke')));
      }
      // KOPPEL-H (21 December 2026): SunEnergyXT's raw TCP socket only
      // listens for the battery's own broadcast; nothing is written to it.
      if (f.path.endsWith('readers/sunenergyxt_local.dart')) {
        expect(src, contains('await lanAddress(host)'));
        expect(RegExp(r'\bs\.(add|write|writeln|writeAll|addStream)\(')
                .hasMatch(src),
            isFalse);
      }
      expect(
          RegExp(r'\.(postUrl|putUrl|deleteUrl|patchUrl|openUrl|post|put|patch)\(')
              .hasMatch(src),
          isFalse,
          reason: f.path);
    }
  });

  test('secrets: in the secure store, under device_secrets_v1, wiped',
      () async {
    FlutterSecureStorage.setMockInitialValues({});
    const s = DeviceSecrets();
    await s.write('5c2fafaabbcc', 'ABCDEF');
    expect(await s.read('5c2fafaabbcc'), 'ABCDEF');
    expect(await const FlutterSecureStorage()
            .read(key: 'device_secrets_v1.5c2fafaabbcc'),
        'ABCDEF');
    await s.delete('5c2fafaabbcc');
    expect(await s.read('5c2fafaabbcc'), isNull);
  });

  group('the screen', () {
    test('20.11.1: grid near zero, panels give power: the panels', () {
      final r = LiveReading(
          at: DateTime.utc(2026, 12, 11, 12),
          source: 'x',
          gridW: 20,
          pvW: 2000);
      expect(deviceSuccessText(r, DeviceBrand.fronius),
          S.koppelGeluktPanelen('2,0'));
    });

    testWidgets('20.17.2: unlinking one keeps reading the other',
        (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceReader fake(DeviceConfig d) => _Fixed(() => LiveReading(
          at: clock.now().toUtc(), source: 'HomeWizard', gridW: -1800));
      DeviceConfig hw(String host, String serial) => DeviceConfig(
          protocol: DeviceProtocol.homewizardV1,
          host: host,
          label: 'HomeWizard P1',
          serial: serial,
          addedAt: '2026-11-10');
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig(
            [hw('192.168.1.23', 'aa'), hw('192.168.1.24', 'bb')]);
      final live = LiveService(readers: fake);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (change) => change(),
          discover: () async => const [],
          reader: fake,
          live: live,
        ),
      ));
      await t.pump();
      await tapKey(t, 'ontkoppel_192.168.1.23');
      await t.pumpAndSettle();
      await tapKey(t, 'ontkoppel_ja');
      await t.pump();
      expect(s.devices.usable.map((d) => d.host), ['192.168.1.24']);
      expect(live.running, isTrue);
      live.stop();
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('20.8.1: nothing found is read out', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (change) => change(),
          discover: () async => const [],
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pumpAndSettle();
      expect(
          t
              .getSemantics(find.byKey(const ValueKey('koppel_niets')))
              .flagsCollection.isLiveRegion,
          isTrue);
      h.dispose();
    });

    testWidgets('found meter → test → save → unlink', (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceReader fake(DeviceConfig d) => _Fixed(() => LiveReading(
          at: clock.now().toUtc(), source: 'HomeWizard', gridW: -1800));
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      var saved = 0;
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (change) {
            change();
            saved++;
          },
          discover: () async => const [
            FoundDevice('192.168.1.23', 80, serial: '5c2fafaabbcc')
          ],
          reader: fake,
          live: LiveService(readers: fake),
        ),
      ));
      await t.pump();
      expect(
          find.text(deviceLinkOffersCloud ? S.koppelIntroCloud : S.koppelIntro),
          findsOneWidget);
      await tapKey(t, 'gevonden_192.168.1.23');
      // Verbeteringen A28: the list scrolls to the brand's steps.
      await t.pumpAndSettle();
      expect(find.text(S.koppelStapHomeWizard), findsOneWidget);
      await tapKey(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.text('Gelukt: je meter zegt dat je nu 1,8 kW teruglevert.'),
          findsOneWidget);
      await tapKey(t, 'koppel_bewaar');
      await t.pump();
      expect(saved, 1);
      final d = s.devices.usable.single;
      expect(d.protocol, DeviceProtocol.homewizardV1);
      expect(d.serial, '5c2fafaabbcc');
      final unlink = find.byKey(const ValueKey('ontkoppel_192.168.1.23'));
      await t.scrollUntilVisible(unlink, -100,
          scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, 300));
      await t.pumpAndSettle();
      await t.tap(unlink);
      await t.pumpAndSettle();
      await tapKey(t, 'ontkoppel_ja');
      await t.pumpAndSettle();
      expect(s.devices.items, isEmpty);
    });

    testWidgets('a public address: refused, nothing read', (t) async {
      var reads = 0;
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) => _Fixed(() {
            reads++;
            return LiveReading(at: clock.now().toUtc(), source: 'x');
          }),
        ),
      ));
      await t.pump();
      expect(find.text(S.koppelNietsGevonden), findsOneWidget);
      await tapKey(t, 'merk_fronius_solar_api');
      await t.pump();
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '8.8.8.8');
      await t.pump();
      await tapKey(t, 'koppel_test');
      await t.pump();
      expect(find.text(S.koppelGeenThuisAdres), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
      expect(reads, 0);
    });

    testWidgets('not reachable: says so, no save', (t) async {
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (d) => _Fixed(() =>
              throw const DeviceException(DeviceFault.unreachable)),
        ),
      ));
      await t.pump();
      await tapKey(t, 'merk_homewizard_v1');
      await t.pump();
      await tapKey(t, 'koppel_ip');
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '192.168.1.9');
      await t.pump();
      await tapKey(t, 'koppel_test');
      await t.pumpAndSettle();
      expect(find.textContaining(S.koppelNietBereikbaar), findsOneWidget);
      expect(find.byKey(const ValueKey('koppel_bewaar')), findsNothing);
    });

    testWidgets('the live line shows a fresh reading only', (t) async {
      final svc = LiveService(readers: (_) => null);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: LiveLine(service: svc))));
      expect(find.byKey(const ValueKey('live_regel')), findsNothing);
      svc.reading.value = LiveReading(
          at: clock.now().toUtc(), source: 'HomeWizard', gridW: 400);
      await t.pump();
      expect(find.text('Nu haal je 0,4 kW van het net.'), findsOneWidget);
      svc.reading.value = LiveReading(
          at: clock.now().toUtc().subtract(const Duration(minutes: 3)),
          source: 'HomeWizard',
          gridW: 400);
      await t.pump();
      expect(find.byKey(const ValueKey('live_regel')), findsNothing);
    });
  });

  // Review-N2174 (review repo, 18 Dec 2026).
test('an infinite value from a device is no value, never a number', () {
  final at = DateTime.utc(2026, 12, 18, 12);
  final hw = HomeWizardV1Reader.parse(
      {'active_power_w': double.infinity, 'meter_model': 'x'}, at);
  expect(hw.gridW, isNull);
  expect(hw.isEmpty, isTrue);
  final f = FroniusSolarApiReader.parse({
    'Head': {'Status': {'Code': 0}},
    'Body': {'Data': {'Site': {'P_Grid': double.infinity, 'P_PV': double.infinity}}},
  }, at);
  expect(f.gridW, isNull);
  expect(f.pvW, isNull);
  expect(
      () => ShellyEmReader.parse({'total_act_power': double.negativeInfinity},
          'total_act_power', at),
      throwsA(isA<DeviceException>()));
});
// imports: readers/shelly_em.dart (HomeWizardV1/Fronius staan al in dit bestand)
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  // RES-KOPPEL-2: a longer brand list; built is not yet on screen.
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
}

class _Fixed implements DeviceReader {
  _Fixed(this.f);
  final LiveReading Function() f;
  @override
  String get source => 'x';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => f();
}
