// Verbeteringen B (21 December 2026): the device readers and transport.
// One test per behavioural fix that has no better home in a reader's own
// test file (those were updated in place).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'package:sunmoment/devices/readers/ecoflow_modbus.dart';
import 'package:sunmoment/devices/readers/esphome_p1.dart';
import 'package:sunmoment/devices/readers/fenecon.dart';
import 'package:sunmoment/devices/readers/fox_ess_cloud.dart';
import 'package:sunmoment/devices/readers/iotawatt.dart';
import 'package:sunmoment/devices/readers/neurio.dart';
import 'package:sunmoment/devices/readers/senec_connect.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart';
import 'package:sunmoment/devices/readers/tasmota.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';
import 'package:sunmoment/devices/readers/wattwaechter.dart';
import 'package:sunmoment/devices/readers/youless.dart';
import 'package:sunmoment/devices/secret_reader.dart';
import 'package:sunmoment/devices/test_report.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

DeviceConfig _cfg(DeviceProtocol p, {String? field}) => DeviceConfig(
    protocol: p,
    host: '192.168.1.40',
    label: p.brand,
    addedAt: '2026-12-21',
    field: field);

class _Secrets extends DeviceSecrets {
  final String? value;
  const _Secrets(this.value);
  @override
  Future<String?> read(String key) async => value;
}

List<int> _f32(double v) {
  final b = ByteData(4)..setFloat32(0, v);
  return [b.getUint16(0), b.getUint16(2)];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('B9: pvOrZero: a few watts below zero are 0, a lot is unknown', () {
    expect(pvOrZero(null), isNull);
    expect(pvOrZero(1200), 1200);
    expect(pvOrZero(-5), 0);
    expect(pvOrZero(-500), isNull);
    expect(pvOrZero(double.nan), isNull);
    // Solakon, FENECON and EcoFlow use it.
    expect(SolakonOneReader.parse(_at, pv: [0xFFFF, 0xFFFB]).pvW, 0);
    expect(SolakonOneReader.parse(_at, pv: [0xFFFF, 0xFE0C], soc: [50]).pvW,
        isNull);
    expect(
        FeneconReader.parse({
          '_sum/ProductionActivePower': {'value': -5},
        }, _at)
            .pvW,
        0);
    final regs = [
      ..._f32(100), // 0x0206 (not read)
      ..._f32(300), // grid
      ..._f32(-5), // pv
      ..._f32(0), // battery
      50, // soc
    ];
    expect(EcoflowModbusReader.parse(regs, _at).pvW, 0);
  });

  test('B6: Modbus 0x0A/0x0B (gateway, device behind it silent) is '
      'unreachable', () {
    expect(ModbusException(0x0B).fault, DeviceFault.unreachable);
    expect(ModbusException(0x0A).fault, DeviceFault.unreachable);
    expect(ModbusException(0x02).fault, DeviceFault.unknownAnswer);
    expect(ModbusException(0x0B).code, 11);
  });

  test('B8: the Solakon switch decides whether the grid register is read',
      () {
    final on = readerFor(_cfg(DeviceProtocol.solakonOne)) as SolakonOneReader;
    expect(on.hasMeter, isTrue);
    final off = readerFor(
            _cfg(DeviceProtocol.solakonOne, field: kSolakonNoMeter))
        as SolakonOneReader;
    expect(off.hasMeter, isFalse);
  });

  group('B10/B11/B33: Victron VRM', () {
    Map<String, Object?> rec(String path, num v, [Object? ts]) => {
          'dbusServiceType': 'system',
          'dbusPath': path,
          'rawValue': v,
          'timestamp': ?ts,
        };

    test('AC-coupled PV on output and genset counts as solar', () {
      final r = VictronVrmReader.parse({
        'records': [
          rec('/Dc/Pv/Power', 100),
          rec('/Ac/PvOnOutput/L1/Power', 800),
          rec('/Ac/PvOnOutput/L2/Power', 200),
          rec('/Ac/PvOnGenset/L1/Power', 50),
          rec('/Ac/Grid/L1/Power', -400),
        ],
      }, _at);
      expect(r.pvW, 1150);
      expect(r.gridW, -400);
    });

    test('the records\' own time when it is plainly seconds or ms', () {
      final old = _at.subtract(const Duration(minutes: 30));
      final s = old.millisecondsSinceEpoch ~/ 1000;
      final r = VictronVrmReader.parse({
        'records': [rec('/Ac/Grid/L1/Power', 300, s)],
      }, _at);
      expect(r.at, old);
      expect(r.freshAt(_at), isFalse);
      final ms = VictronVrmReader.parse({
        'records': [rec('/Ac/Grid/L1/Power', 300, old.millisecondsSinceEpoch)],
      }, _at);
      expect(ms.at, old);
      // Odd or future values: the phone's time.
      for (final t in [12345, '?', _at.add(const Duration(hours: 1))
          .millisecondsSinceEpoch]) {
        expect(
            VictronVrmReader.parse({
              'records': [rec('/Ac/Grid/L1/Power', 300, t)],
            }, _at)
                .at,
            _at);
      }
    });

    test('the record count is in the test report', () async {
      CloudThrottle.reset();
      debugCloudClient = () => MockClient((rq) async => http.Response(
          jsonEncode({
            'records': [rec('/Ac/Grid/L1/Power', 300)],
          }),
          200,
          headers: {'content-type': 'application/json'}));
      addTearDown(() => debugCloudClient = null);
      final v = VictronVrmReader(token: 't', site: 5);
      await withClock(Clock.fixed(_at), v.read);
      expect(v.info['records'], '1');
      expect(
          deviceTestReport(
              brand: 'Victron', protocol: 'victron_vrm', info: v.info),
          contains('Records: 1'));
    });
  });

  test('B12: Neurio, YouLess and WattWächter use the sample\'s own time', () {
    final five = _at.subtract(const Duration(minutes: 5));
    final n = NeurioReader.parse({
      'timestamp': five.toIso8601String(),
      'channels': [
        {'type': 'NET', 'p_W': 300},
      ],
    }, _at);
    expect(n.at, five);
    expect(n.freshAt(_at), isFalse);
    final secs = five.millisecondsSinceEpoch / 1000;
    final y = YoulessReader.parse([
      {'tm': secs, 'pwr': 300},
    ], _at);
    expect(y.at, five);
    final w = WattwaechterReader.parse({
      'timestamp': secs,
      '16.7.0': {'value': 0.3, 'unit': 'kW'},
    }, _at);
    expect(w.at, five);
    expect(w.gridW, 300);
    // A clock ahead of the phone: the phone's time.
    final ahead = _at.add(const Duration(seconds: 30));
    expect(
        YoulessReader.parse([
          {'tm': ahead.millisecondsSinceEpoch / 1000, 'pwr': 1},
        ], _at)
            .at,
        _at);
  });

  test('B13: ECHONET Lite: two units of a class are summed, not one '
      'overwriting the other', () {
    List<int> res(int inst, int w) => [
          0x10, 0x81, 0x00, 0x07, 0x02, 0x79, inst, 0x05, 0xFF, 0x01, //
          0x72, 0x01, 0xE0, 0x02, (w >> 8) & 0xFF, w & 0xFF,
        ];
    final got = <(int, int, int, int), List<int>>{
      ...echonetParse(res(1, 1200), 7)!,
      ...echonetParse(res(2, 800), 7)!,
    };
    final r = EchonetLiteReader.fromInstances(got, _at);
    expect(r.pvW, 2000);
    // Two batteries with a charge each: no single charge is made up.
    final two = EchonetLiteReader.fromInstances({
      (0x02, 0x7D, 1, 0xE4): [40],
      (0x02, 0x7D, 2, 0xE4): [80],
      (0x02, 0x7D, 1, 0xD3): [0, 0, 1, 0],
      (0x02, 0x7D, 2, 0xD3): [0, 0, 1, 0],
    }, _at);
    expect(two.batterySocPct, isNull);
    expect(two.batteryW, -512);
  });

  group('B14/B15/B16: Fox ESS', () {
    Map<String, Object?> real(Map<String, num> v) => {
          'errno': 0,
          'result': [
            {
              'datas': [
                for (final e in v.entries)
                  {'variable': e.key, 'unit': 'kW', 'value': e.value},
              ],
            },
          ],
        };

    test('one half of grid or battery missing: no false 0 W', () {
      final r = FoxEssCloudReader.parse(
          real({'pvPower': 3, 'gridConsumptionPower': 0, 'batChargePower': 1}),
          _at);
      expect(r.gridW, isNull);
      expect(r.batteryW, isNull);
      expect(r.pvW, 3000);
    });

    test('the inverter serial before a module\'s', () {
      expect(
          FoxEssCloudReader.serialsIn({
            'result': [
              {'moduleSN': 'M1', 'deviceSN': 'D1'},
            ],
          }).first,
          'D1');
    });

    test('an error body keeps the maker\'s number for the report', () {
      expect(
          () => FoxEssCloudReader.parse({'errno': 40256, 'msg': 'x'}, _at),
          throwsA(isA<DeviceException>()
              .having((e) => e.detail, 'detail', 'error 40256')));
      final report = deviceTestReport(
          brand: 'Fox ESS',
          protocol: 'fox_ess_cloud',
          error: const DeviceException(DeviceFault.unknownAnswer, 'error 40256'));
      expect(report, contains('Detail: error 40256'));
    });
  });

  test('B17: the report keeps the readers\' own short details', () {
    for (final d in ['no FSE250', 'meter: scatteredLight', 'blocked 30 s',
        'state invalid', 'no 16.7.0', 'p1 P1_NOK']) {
      expect(
          deviceTestReport(
              brand: 'X',
              protocol: 'x',
              error: DeviceException(DeviceFault.unknownAnswer, d)),
          contains('Detail: $d'),
          reason: d);
    }
    for (final d in ['code 1234567', 'No route to host, address = 10.0.0.1',
        'x' * 40]) {
      expect(
          deviceTestReport(
              brand: 'X',
              protocol: 'x',
              error: DeviceException(DeviceFault.unknownAnswer, d)),
          isNot(contains('Detail')),
          reason: d);
    }
  });

  group('cloud transport', () {
    tearDown(() {
      debugCloudClient = null;
      CloudThrottle.reset();
    });

    test('B18 (already so): an answer above the cloud cap is refused',
        () async {
      // net_log's NetLogClient caps NetService.deviceCloud at 1 MB.
      debugCloudClient = () => MockClient((rq) async =>
          http.Response.bytes(Uint8List(3 * 1024 * 1024), 200));
      await expectLater(
          cloudRequest(cloudUri(kVictronVrmHost, '/v2/users/me')),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
    });

    test('B20: Retry-After as seconds or as an HTTP-date', () {
      expect(retryAfter({'retry-after': '120'}), const Duration(seconds: 120));
      withClock(Clock.fixed(_at), () {
        expect(retryAfter({'retry-after': HttpDate.format(
                _at.add(const Duration(minutes: 5)))}),
            const Duration(minutes: 5));
        expect(retryAfter({'retry-after': HttpDate.format(
                _at.subtract(const Duration(minutes: 5)))}),
            Duration.zero);
      });
      expect(retryAfter({'retry-after': 'soon'}), isNull);
      expect(retryAfter({}), isNull);
    });

    test('B19: Test asks again after a fault; a live round does not',
        () async {
      var n = 0;
      Future<Never> fail() async {
        n++;
        throw const DeviceException(DeviceFault.unreachable, 'socket');
      }

      Future<void> at(int s, Future<Object?> Function() f) =>
          withClock(Clock.fixed(_at.add(Duration(seconds: s))), () async {
            try {
              await f();
            } on DeviceException {
              // expected
            }
          });
      await at(0, () => CloudThrottle.run('s', fail));
      expect(n, 1);
      await at(15, () => CloudThrottle.run('s', fail));
      expect(n, 1, reason: 'a live round keeps the minute');
      await at(5, () => runAsDeviceTest(() => CloudThrottle.run('s', fail)));
      expect(n, 1, reason: 'not within 10 s');
      await at(15, () => runAsDeviceTest(() => CloudThrottle.run('s', fail)));
      expect(n, 2, reason: 'Test asks again');
      // A 429 is still honoured, also by Test.
      Future<Never> busy() async {
        n++;
        throw const CloudBusyException(Duration(minutes: 5));
      }

      await at(100, () => CloudThrottle.run('b', busy));
      await at(130, () => runAsDeviceTest(() => CloudThrottle.run('b', busy)));
      expect(n, 3);
    });
  });

  group('B26: a Tasmota plug is never the grid', () {
    Map<String, Object?> plug(num w) => {
          'StatusSNS': {
            'ENERGY': {'Power': w},
          },
        };

    test('the stored choice picks the role; nothing stored is not the grid',
        () {
      TasmotaReader of(String? field) =>
          TasmotaReader.forField('192.168.1.5', field: field);
      expect(of('SML.Power_curr').role, TasmotaRole.grid);
      expect(of('SML.Power_curr').path, 'SML.Power_curr');
      expect(of(kTasmotaPlugPv).role, TasmotaRole.plugPv);
      expect(of(kTasmotaPlugPv).path, kTasmotaPlugPath);
      expect(of(kTasmotaPlugOther).role, TasmotaRole.plugOther);
      expect(of(null).role, TasmotaRole.plugOther);
    });

    test('balcony panels: production as panels; anything else: only in '
        'the report', () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var w = 412;
      server.listen((rq) async {
        rq.response.write(jsonEncode(plug(w)));
        await rq.response.close();
      });
      final pv = await TasmotaReader.forField('127.0.0.1',
              port: server.port, field: kTasmotaPlugPv)
          .read();
      expect(pv.pvW, 412);
      expect(pv.gridW, isNull);
      w = -3;
      expect(
          (await TasmotaReader.forField('127.0.0.1',
                      port: server.port, field: kTasmotaPlugPv)
                  .read())
              .pvW,
          0);
      w = 1830;
      final other = TasmotaReader.forField('127.0.0.1',
          port: server.port, field: kTasmotaPlugOther);
      final r = await other.read();
      expect(r.gridW, isNull);
      expect(r.pvW, isNull);
      expect(other.info['plug_w'], '1830 W');
      expect(
          deviceTestReport(
              brand: 'Tasmota',
              protocol: 'tasmota',
              reading: r,
              info: other.info),
          contains('Plug (not used for Today): 1830 W'));
    });
  });

  test('B29: SENEC\'s raw numbers are in the test report', () {
    expect(
        SenecConnectReader.rawValues([
          {
            'meter': {'grid_power': 3.2, 'production': 3200},
            'battery': {'power': '-1.25'},
          },
        ]),
        {'raw_grid': '3.2', 'raw_pv': '3200', 'raw_battery': '-1.25'});
    expect(
        deviceTestReport(
            brand: 'SENEC',
            protocol: 'senec_connect',
            info: {'raw_grid': '3.2', 'raw_pv': '3200'}),
        allOf(contains('Raw grid value: 3.2'),
            contains('Raw panels value: 3200')));
  });

  group('B34: a secret reader that cannot be built', () {
    for (final p in [
      DeviceProtocol.fritzSmartEnergy,
      DeviceProtocol.sessyBattery,
      DeviceProtocol.sunStrongPvs,
      DeviceProtocol.boschK40,
    ]) {
      test(p.name, () async {
        const secret = 'not-a-login-S3CRET';
        final r = readerFor(_cfg(p)) as SecretDeviceReader;
        final again = SecretDeviceReader(
            source: r.source,
            secretKey: r.secretKey,
            build: r.build,
            secrets: const _Secrets(secret));
        try {
          await again.read();
          fail('no exception');
        } on DeviceException catch (e) {
          expect(e.fault, DeviceFault.expired);
          expect(e.toString(), isNot(contains(secret)));
        }
      });
    }

    test('no secret stored: expired "no key"', () async {
      final r = readerFor(_cfg(DeviceProtocol.homevolt)) as SecretDeviceReader;
      await expectLater(
          SecretDeviceReader(
                  source: r.source,
                  secretKey: r.secretKey,
                  build: r.build,
                  secrets: const _Secrets(null))
              .read(),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)
              .having((e) => e.detail, 'detail', 'no key')));
    });
  });

  test('B24: ESPHome remembers the legacy paths per device', () async {
    EsphomeP1Reader.resetKnown();
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final asked = <String>[];
    server.listen((rq) async {
      asked.add(rq.uri.path);
      final p = rq.uri.path;
      if (p == '/sensor/power_consumed') {
        rq.response.write(jsonEncode({
          'id': 'sensor-power_consumed',
          'state': '1.2 kW',
          'value': 1.2,
        }));
      } else if (p == '/sensor/power_produced') {
        rq.response.write(jsonEncode({
          'id': 'sensor-power_produced',
          'state': '0.0 kW',
          'value': 0.0,
        }));
      } else {
        rq.response.statusCode = 404;
      }
      await rq.response.close();
    });
    await EsphomeP1Reader('127.0.0.1', port: server.port).read();
    expect(asked, hasLength(3)); // the new form 404, then the legacy two
    asked.clear();
    final r = await EsphomeP1Reader('127.0.0.1', port: server.port).read();
    expect(r.gridW, 1200);
    expect(asked, ['/sensor/power_consumed', '/sensor/power_produced']);
  });

  test('B28: IoTaWatt asks for the series names once, not every round',
      () async {
    IotawattReader.resetKnown();
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final asked = <String>[];
    server.listen((rq) async {
      final q = rq.uri.query;
      asked.add(q.startsWith('show=series') ? 'series' : 'values');
      rq.response.write(jsonEncode(q.startsWith('show=series')
          ? {
              'series': [
                {'name': 'Grid', 'unit': 'Watts'},
                {'name': 'Solar', 'unit': 'Watts'},
              ],
            }
          : {
              'data': [
                [250, 1800],
              ],
            }));
      await rq.response.close();
    });
    IotawattReader reader() =>
        IotawattReader('127.0.0.1', port: server.port, now: () => _at);
    final r = await reader().read();
    expect((r.gridW, r.pvW), (250.0, 1800.0));
    await reader().read();
    expect(asked, ['series', 'values', 'values']);
  });
}
