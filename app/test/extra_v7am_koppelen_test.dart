// Group AM (round 7): the device connectors: odd and unit-scaled answers,
// the words the link screen says for what a device itself explained.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/cfos.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'package:sunmoment/devices/readers/fox_ess_cloud.dart';
import 'package:sunmoment/devices/readers/go_e.dart';
import 'package:sunmoment/devices/readers/home_assistant.dart';
import 'package:sunmoment/devices/readers/keba_udp.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/peblar.dart';
import 'package:sunmoment/devices/readers/senec_connect.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/wattwaechter.dart';
import 'package:sunmoment/devices/readers/solar_assistant.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';
import 'package:sunmoment/devices/readers/tasmota.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 23, 12);

void main() {
  group('AM1: panels far below 0 are no value, a few watts are 0 W', () {
    Map ha(String w) => {
          'entity_id': 'sensor.pv',
          'state': w,
          'attributes': {'unit_of_measurement': 'W'},
        };
    test('Home Assistant', () {
      double? pv(String w) => HomeAssistantReader.parse(null, [ha(w)], _at,
              pvEntity: 'sensor.pv')
          .pvW;
      expect(pv('1200'), 1200);
      expect(pv('-40'), 0);
      // Before: -5000 W (a sensor that counts production below 0) was a
      // real-looking 0 W; the parse now has nothing to say at all.
      expect(
          () => pv('-5000'),
          throwsA(isA<DeviceException>()
              .having((e) => e.detail, 'detail', 'no values')));
    });
    test('Victron VRM, SENEC, SolarAssistant, Fox ESS, SunStrong', () {
      double? vrm(num w) => VictronVrmReader.parse({
            'records': [
              {'dbusPath': '/Dc/Pv/Power', 'rawValue': w},
              {'dbusPath': '/Dc/Battery/Soc', 'rawValue': 50},
            ]
          }, _at)
              .pvW;
      expect(vrm(-30), 0);
      expect(vrm(-4000), isNull);
      double? senec(num w) => SenecConnectReader.parse([
            {
              'meter': {'production': w, 'grid_power': 100}
            }
          ], _at)
              .pvW;
      expect(senec(-30), 0);
      expect(senec(-4000), isNull);
      double? sa(num w) => SolarAssistantReader.parse([
            {'topic': 'total/pv_power', 'value': w, 'unit': 'W'},
            {'topic': 'total/grid_power', 'value': 300, 'unit': 'W'},
          ], _at)
              .pvW;
      expect(sa(-30), 0);
      expect(sa(-4000), isNull);
      double? fox(num kw) => FoxEssCloudReader.parse({
            'result': [
              {
                'datas': [
                  {'variable': 'pvPower', 'value': kw, 'unit': 'kW'},
                  {'variable': 'SoC', 'value': 40, 'unit': '%'},
                ]
              }
            ]
          }, _at)
              .pvW;
      expect(fox(-0.03), closeTo(0, 1e-9));
      expect(fox(-4), isNull);
      double? pvs(num kw) => SunStrongPvsReader.parse({
            '/sys/livedata/pv_p': kw,
            '/sys/livedata/net_p': 0.2,
          }, _at)
              .pvW;
      expect(pvs(-0.03), 0);
      // -0.5 kW was 0 W before (clamped before the kW became W).
      expect(pvs(-0.5), isNull);
      expect(pvs(1.5), 1500);
    });
    test('Marstek: a few watts below 0 at night is 0 W, not unknown', () {
      final r = MarstekUdpReader.parse({
        'result': {'pv_power': -3, 'bat_soc': 60}
      }, _at);
      expect(r.pvW, 0);
    });
  });

  group('AM2: a charger a few watts below 0 with no car is 0 W', () {
    test('evOrZero', () {
      expect(evOrZero(null), isNull);
      expect(evOrZero(-12), 0);
      expect(evOrZero(-50), 0);
      expect(evOrZero(-51), isNull);
      expect(evOrZero(7200), 7200);
      expect(evOrZero(kLiveMaxW + 1), isNull);
      expect(evOrZero(double.nan), isNull);
    });
    test('Peblar, go-e, cFos, KEBA P30', () {
      expect(PeblarReader.parse({'PowerTotal': -3}, _at).evChargeW, 0);
      expect(() => PeblarReader.parse({'PowerTotal': -900}, _at),
          throwsA(isA<DeviceException>()));
      expect(
          GoEReader.parse({
            'nrg': [230, 230, 230, 0, 0, 0, 0, 0, 0, 0, 0, -2]
          }, _at)
              .evChargeW,
          0);
      // The only wallbox at -1 W: before, "no wallbox".
      final c = CfosReader.parse({
        'devices': [
          {'is_evse': true, 'power_w': -1, 'state': 1}
        ]
      }, _at);
      expect(c.evChargeW, 0);
      expect(KebaUdpReader.parse({'P': -2000}, _at).evChargeW, 0);
      expect(KebaUdpReader.parse({'P': 11000000}, _at).evChargeW, 11000);
    });
  });

  group('AM3: JSON with a byte order mark', () {
    test('lanJsonOf drops it', () {
      final bytes = [0xEF, 0xBB, 0xBF, ...utf8.encode('{"a": 1}')];
      expect(lanJsonOf(bytes), {'a': 1});
      expect(lanJsonOf(utf8.encode('{"a": 2}')), {'a': 2});
      expect(lanJsonOf(utf8.encode('<html>')), isNull);
      expect(lanJsonOf([0xFF, 0xFE]), isNull);
    });
    test('a device that writes one is read (getLanJson)', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((rq) {
        rq.response
          ..headers.contentType = ContentType.json
          ..add([0xEF, 0xBB, 0xBF, ...utf8.encode('{"total_act_power": 5}')])
          ..close();
      });
      final (status, json) = await getLanJson(
          lanUri('http', '127.0.0.1', server.port, '/rpc/EM.GetStatus'));
      expect(status, 200);
      expect(json, {'total_act_power': 5});
    });
  });

  group('AM19: a Shelly without an energy meter', () {
    test('404 on EM and EM1 says so', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((rq) {
        rq.response
          ..statusCode = 404
          ..close();
      });
      await expectLater(
          ShellyEmReader('127.0.0.1', port: server.port).read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.detail, 'detail', 'no EM')));
      expect(
          deviceFaultText(DeviceBrand.shelly,
              const DeviceException(DeviceFault.unknownAnswer, 'no EM')),
          S.amKoppelShellyGeenEm);
    });
  });

  group('AM21: WattWaechter unit with spaces', () {
    test("' kW ' reads as kW", () {
      final r = WattwaechterReader.parse({
        '16.7.0': {'value': '1.5', 'unit': ' kW '},
      }, _at);
      expect(r.gridW, 1500);
    });
  });

  group('AM20: Peblar phases', () {
    test('a phase that is there but not a number: not known', () {
      expect(
          PeblarReader.parse({'PowerPhase1': 2300, 'PowerPhase2': 2300,
            'PowerPhase3': 2300}, _at).evChargeW,
          6900);
      // One phase charger: the others not there at all.
      expect(PeblarReader.parse({'PowerPhase1': 2300}, _at).evChargeW, 2300);
      expect(
          () => PeblarReader.parse({'PowerPhase1': 2300, 'PowerPhase2': null,
            'PowerPhase3': 2300}, _at),
          throwsA(isA<DeviceException>()));
    });
  });

  group('AM13: ECHONET Lite with more than one instance', () {
    List<int> u16(int v) => [v >> 8, v & 0xFF];
    List<int> s32(int v) => [
          (v >> 24) & 0xFF,
          (v >> 16) & 0xFF,
          (v >> 8) & 0xFF,
          v & 0xFF,
        ];
    test('one instance in overflow makes the sum unknown', () {
      final r = EchonetLiteReader.fromInstances({
        (0x02, 0x79, 1, 0xE0): u16(1500),
        (0x02, 0x79, 2, 0xE0): u16(0xFFFE),
        (0x02, 0x7D, 1, 0xD3): s32(-800),
        (0x02, 0x7D, 2, 0xD3): s32(0x7FFFFFFF),
        (0x02, 0x88, 1, 0xE7): s32(250),
      }, _at);
      expect(r.pvW, isNull);
      expect(r.batteryW, isNull);
      expect(r.gridW, 250);
    });
    test('all instances valid: summed as before', () {
      final r = EchonetLiteReader.fromInstances({
        (0x02, 0x79, 1, 0xE0): u16(1500),
        (0x02, 0x79, 2, 0xE0): u16(700),
        (0x02, 0x7D, 1, 0xD3): s32(-800),
      }, _at);
      expect(r.pvW, 2200);
      expect(r.batteryW, 800);
    });
  });

  group('AM5: Tasmota paths as people type them', () {
    final status = {
      'StatusSNS': {
        'Time': '2026-12-23T12:00:00',
        'SML': {'Power_curr': -420, 'Total_in': 1234.5},
      }
    };
    double? w(String path) =>
        TasmotaReader.parse(status, _at, path: path).gridW;
    test('other letter case, spaces, the whole path from the JSON', () {
      expect(w('SML.Power_curr'), -420);
      expect(w('sml.power_curr'), -420);
      expect(w(' SML . Power_curr '), -420);
      expect(w('StatusSNS.SML.Power_curr'), -420);
      expect(w('statussns.sml.power_curr'), -420);
    });
    test('two keys alike but for case: not guessed', () {
      final two = {
        'StatusSNS': {
          'SML': {'Power': 1, 'power': 2}
        }
      };
      expect(TasmotaReader.parse(two, _at, path: 'SML.Power').gridW, 1);
      expect(() => TasmotaReader.parse(two, _at, path: 'sml.POWER'),
          throwsA(isA<DeviceException>()));
    });
    test('a path it does not have names the ones it has', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((rq) {
        rq.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(status))
          ..close();
      });
      final r = TasmotaReader('127.0.0.1',
          port: server.port, path: 'SML.Power_in');
      await expectLater(
          r.read(),
          throwsA(isA<TasmotaPathException>().having(
              (e) => e.paths, 'paths', ['SML.Power_curr', 'SML.Total_in'])));
    });
  });

  group('AM6: the maker\'s server behind a broken secure connection', () {
    setUp(CloudThrottle.reset);
    tearDown(() => debugCloudClient = null);
    test('is "not reached", not "an answer the app does not know"',
        () async {
      debugCloudClient =
          () => MockClient((_) async => throw const HandshakeException('x'));
      await expectLater(
          cloudRequest(cloudUri(kVictronVrmHost, '/v2/users/me')),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)
              .having((e) => e.detail, 'detail', 'tls')));
    });
  });

  group('AM7: the link screen says what the device explained', () {
    String? t(DeviceBrand b, DeviceFault f, [String? detail]) =>
        deviceFaultText(b, DeviceException(f, detail));
    test('a password the app does not log in with', () {
      expect(t(DeviceBrand.iammeter, DeviceFault.apiOff, 'login'),
          S.amKoppelWachtwoordGevraagd);
      expect(t(DeviceBrand.esphome, DeviceFault.apiOff, 'password'),
          S.amKoppelWachtwoordGevraagd);
      expect(t(DeviceBrand.openDtu, DeviceFault.apiOff, 'login'),
          '${S.amKoppelWachtwoordGevraagd}${S.zinTussen}${S.koppelStapOpenDtu}');
      // Their own steps say it already.
      expect(t(DeviceBrand.shelly, DeviceFault.apiOff, 'login'), isNull);
      expect(t(DeviceBrand.iotawatt, DeviceFault.apiOff, 'login'), isNull);
      expect(t(DeviceBrand.youless, DeviceFault.apiOff, 'password'), isNull);
      // A brand with a password field: fill it in.
      for (final b in [
        DeviceBrand.nrgkick,
        DeviceBrand.cfos,
        DeviceBrand.tasmota,
        DeviceBrand.fenecon,
        DeviceBrand.wattwaechter,
      ]) {
        final d = b == DeviceBrand.wattwaechter ? 'token' : 'login';
        expect(t(b, DeviceFault.apiOff, d), S.amKoppelWachtwoordInvullen,
            reason: b.name);
      }
      // An interface that is off is still that.
      expect(t(DeviceBrand.sparky, DeviceFault.apiOff, 'no v1'), isNull);
      expect(t(DeviceBrand.fronius, DeviceFault.apiOff), isNull);
    });
    test('busy with other readers', () {
      expect(t(DeviceBrand.homey, DeviceFault.unreachable, 'busy'),
          S.amKoppelBezet);
      expect(t(DeviceBrand.wattwaechter, DeviceFault.unreachable, 'busy 429'),
          S.amKoppelBezet);
      expect(t(DeviceBrand.peblar, DeviceFault.unreachable, 'rate limit'),
          S.amKoppelBezet);
      expect(t(DeviceBrand.homey, DeviceFault.unreachable, 'timeout'), isNull);
    });
    test('WattWächter without power, ESPHome without the names', () {
      expect(t(DeviceBrand.wattwaechter, DeviceFault.unknownAnswer,
              'no 16.7.0'),
          S.amKoppelMeterPin);
      expect(t(DeviceBrand.wattwaechter, DeviceFault.unknownAnswer,
              'no datapoint'),
          S.amKoppelMeterPin);
      expect(t(DeviceBrand.esphome, DeviceFault.unknownAnswer,
              'no sensor "Power Consumed"'),
          S.amKoppelEsphomeNamen);
      expect(t(DeviceBrand.esphome, DeviceFault.unknownAnswer, 'no power'),
          isNull);
    });
    test('a reader without data from the meter; HA; IoTaWatt', () {
      for (final (b, d) in [
        (DeviceBrand.sessyP1, 'p1 P1_NOT_CONNECTED'),
        (DeviceBrand.amsReader, 'meter link'),
        (DeviceBrand.youless, 'stale'),
        (DeviceBrand.wattwaechter, 'stale'),
      ]) {
        expect(t(b, DeviceFault.unknownAnswer, d), S.amKoppelGeenMeterData,
            reason: b.name);
      }
      expect(t(DeviceBrand.neurio, DeviceFault.unknownAnswer, 'stale'),
          S.vKoppelGeenVerseMeting);
      expect(t(DeviceBrand.homeAssistant, DeviceFault.unknownAnswer,
              'no power sensors'),
          S.amKoppelHaGeenSensoren);
      expect(t(DeviceBrand.homeAssistant, DeviceFault.unknownAnswer,
              'no values'),
          S.vKoppelGeenVerseMeting);
      expect(t(DeviceBrand.iotawatt, DeviceFault.unknownAnswer,
              'no Grid or Solar'),
          S.koppelStapIotawatt);
    });
    test('Tasmota names the paths it has (at most six)', () {
      final paths = [for (var i = 0; i < 9; i++) 'ENERGY.P$i'];
      expect(
          deviceFaultText(DeviceBrand.tasmota, TasmotaPathException(paths)),
          S.amKoppelTasmotaPad(paths.take(6).join(', ')));
      expect(
          deviceFaultText(
              DeviceBrand.tasmota, const TasmotaPathException([])),
          isNull);
    });
    test('every language has its own words, with the paths in it', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.amKoppelTasmotaPad('SML.Power_curr'),
            contains('SML.Power_curr'),
            reason: l.name);
        expect(s.amKoppelEsphomeNamen, contains('Power Consumed'),
            reason: l.name);
        expect(s.amKoppelMeterPin, contains('WattWächter'), reason: l.name);
        if (l != AppLanguage.en) {
          final en = Strings.of(AppLanguage.en);
          expect(s.amKoppelBezet, isNot(en.amKoppelBezet), reason: l.name);
          expect(s.amKoppelWachtwoordGevraagd,
              isNot(en.amKoppelWachtwoordGevraagd),
              reason: l.name);
        }
      }
    });

    testWidgets('the card of a linked device says it too', (t) async {
      deviceLinkBrands = kDeviceLinkBrands;
      addTearDown(() => deviceLinkBrands = kDeviceLinkBrands);
      final ams = DeviceConfig(
          protocol: DeviceProtocol.amsReader,
          host: '192.168.1.40',
          label: 'AMS reader',
          addedAt: '2026-12-22');
      final homey = DeviceConfig(
          protocol: DeviceProtocol.homeyDongle,
          host: '192.168.1.41',
          label: 'Homey',
          addedAt: '2026-12-22');
      final live = LiveService(readers: (_) => null)
        ..lastFault[ams.linkKey] = DeviceFault.unknownAnswer
        ..lastFaultDetail[ams.linkKey] = 'meter link'
        ..lastFault[homey.linkKey] = DeviceFault.unreachable
        ..lastFaultDetail[homey.linkKey] = 'busy';
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
            ..devices = DevicesConfig([ams, homey]),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          live: live,
        ),
      ));
      await t.pump();
      expect(find.textContaining(S.amKoppelGeenMeterData), findsOneWidget);
      expect(find.textContaining(S.amKoppelBezet), findsOneWidget);
      expect(find.textContaining(S.koppelOnbekend), findsNothing);
    });

    test('the live rounds keep the detail with the fault', () async {
      final d = DeviceConfig(
          protocol: DeviceProtocol.homeyDongle,
          host: '192.168.1.41',
          label: 'Homey',
          addedAt: '2026-12-22');
      var fault = const DeviceException(DeviceFault.unreachable, 'busy');
      final live = LiveService(
          readers: (_) => _Throws(fault), inForeground: () => true);
      live.start(DevicesConfig([d]));
      await live.pollOnce();
      live.stop();
      expect(live.lastFault[d.linkKey], DeviceFault.unreachable);
      expect(live.lastFaultDetail[d.linkKey], 'busy');
      fault = const DeviceException(DeviceFault.unreachable);
      final live2 = LiveService(
          readers: (_) => _Throws(fault), inForeground: () => true)
        ..lastFaultDetail[d.linkKey] = 'busy';
      live2.start(DevicesConfig([d]));
      await live2.pollOnce();
      live2.stop();
      expect(live2.lastFaultDetail[d.linkKey], isNull);
    });

    testWidgets('a .local name not reached: try the IP address', (t) async {
      deviceLinkBrands = kDeviceLinkBrands;
      deviceLinkWarningsEnabled = false;
      SharedPreferences.setMockInitialValues({});
      addTearDown(() {
        deviceLinkBrands = kDeviceLinkBrands;
        deviceLinkWarningsEnabled = kDeviceLinkWarnings;
      });
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => _Throws(
              const DeviceException(DeviceFault.unreachable, 'timeout')),
          secrets: const DeviceSecrets(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      Future<void> tap(String key) async {
        final f = find.byKey(ValueKey(key));
        final list = find.byType(Scrollable).first;
        if (f.evaluate().isEmpty) {
          await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 80);
        }
        await t.ensureVisible(f);
        await t.pump();
        await t.tap(f);
      }

      await tap('merk_shelly');
      await t.pumpAndSettle();
      await t.enterText(
          find.byKey(const ValueKey('koppel_ip')), 'shellypro3em.local');
      await t.pump();
      await tap('koppel_test');
      await t.pumpAndSettle();
      final out = t.widget<Text>(find.byKey(const ValueKey('koppel_uitkomst')));
      expect(out.data, contains(S.amKoppelLocalNaam));
      expect(out.data, isNot(contains(S.koppelIpNakijken)));
    });

    testWidgets('on screen: an IAMMETER with a password', (t) async {
      deviceLinkBrands = kDeviceLinkBrands;
      deviceLinkWarningsEnabled = false;
      debugAllowLoopback = true;
      SharedPreferences.setMockInitialValues({});
      addTearDown(() {
        deviceLinkBrands = kDeviceLinkBrands;
        deviceLinkWarningsEnabled = kDeviceLinkWarnings;
        debugAllowLoopback = false;
      });
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) =>
              _Throws(const DeviceException(DeviceFault.apiOff, 'login')),
          secrets: const DeviceSecrets(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
      Future<void> tap(String key) async {
        final f = find.byKey(ValueKey(key));
        final list = find.byType(Scrollable).first;
        if (f.evaluate().isEmpty) {
          await t.scrollUntilVisible(f, 100, scrollable: list, maxScrolls: 80);
        }
        await t.ensureVisible(f);
        await t.pump();
        await t.tap(f);
      }

      await tap('merk_iammeter');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('koppel_ip')), '127.0.0.1');
      await t.pump();
      await tap('koppel_test');
      await t.pumpAndSettle();
      final out = t.widget<Text>(find.byKey(const ValueKey('koppel_uitkomst')));
      expect(out.data, S.amKoppelWachtwoordGevraagd);
      expect(out.data, isNot(contains(S.koppelApiUit)));
    });
  });
}

class _Throws implements DeviceReader {
  _Throws(this.e);
  final DeviceException e;
  @override
  String get source => 'IAMMETER';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async => throw e;
}
