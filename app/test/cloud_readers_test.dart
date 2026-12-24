// KOPPEL-CLOUD (21 December 2026, internal notes,
// internal notes §2–4): the Fox ESS
// Open API, SENEC.Connect and Victron VRM readers with a fake HTTP client
// (no network): the signature and headers, the field mapping and signs,
// a key that no longer works, the rate limit, and the host allowlist of
// devices/cloud_http.dart. A cloud route with the user's own key, test
// builds only.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/lan_hash.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/fox_ess_cloud.dart';
import 'package:sunmoment/devices/readers/senec_connect.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

/// Every request the fake server saw.
final _seen = <http.Request>[];

/// Answers [route] by method and path; anything else 404.
void _serve(http.Response Function(http.Request) route) {
  debugCloudClient = () => MockClient((rq) async {
        _seen.add(rq);
        return route(rq);
      });
}

http.Response _json(Object body, [int status = 200, Map<String, String>? h]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json', ...?h});

final _t0 = DateTime.utc(2026, 12, 21, 12);

/// [body] at [_t0] plus [s] seconds.
Future<T> _at<T>(int s, Future<T> Function() body) =>
    withClock(Clock.fixed(_t0.add(Duration(seconds: s))), body);

Map<String, Object?> _foxReal(Map<String, Object> values,
        {String unit = 'kW'}) =>
    {
      'errno': 0,
      'result': [
        {
          'datas': [
            for (final e in values.entries)
              {
                'variable': e.key,
                'unit': e.key == 'SoC' ? '%' : unit,
                'value': e.value,
              },
          ],
        },
      ],
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    _seen.clear();
    CloudThrottle.reset();
  });
  tearDown(() => debugCloudClient = null);

  group('MD5 (RFC 1321 §A.5 test suite)', () {
    const vectors = {
      '': 'd41d8cd98f00b204e9800998ecf8427e',
      'a': '0cc175b9c0f1b6a831c399e269772661',
      'abc': '900150983cd24fb0d6963f7d28e17f72',
      'message digest': 'f96b697d7cb7938d525a2f31aaf161d0',
      'abcdefghijklmnopqrstuvwxyz': 'c3fcd3d76192e4007dfb496cca67e13b',
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789':
          'd174ab98d277d9f5a5611c2c9f419d9f',
      '1234567890123456789012345678901234567890'
              '1234567890123456789012345678901234567890':
          '57edf4a22be3c955ac49da2e2107b67a',
    };
    for (final MapEntry(:key, :value) in vectors.entries) {
      test('"${key.length > 12 ? '${key.substring(0, 12)}…' : key}"', () {
        expect(_hex(lanMd5(utf8.encode(key))), value);
      });
    }
  });

  group('Fox ESS Open API (J §4)', () {
    test('the signature: literal backslash-r-backslash-n, as Fox ESS\'s '
        'Python example (a raw string); the other reading differs', () {
      const path = '/op/v0/device/real/query';
      const token = '0123456789abcdef';
      const ts = '1734739200000';
      expect(foxSignature(path, token, ts), 'd597bdd785510153146ab0577dc1474d');
      expect(foxSignature(path, token, ts, literal: false),
          'b9c0aa95d858d42bf6ce0f76cfe7cd6a');
      // The same thing spelled out: 4 characters between the parts.
      expect(foxSignature(path, token, ts),
          _hex(lanMd5(utf8.encode('$path\\r\\n$token\\r\\n$ts'))));
      expect(foxSignature('/op/v0/device/list', token, ts),
          '3353c6a7ccc1921888b68ac2ad942a04');
    });

    test('headers, the two read calls, field mapping and signs', () async {
      _serve((rq) => switch (rq.url.path) {
            kFoxListPath => _json({
                'errno': 0,
                'result': {
                  'data': [
                    {'deviceSN': 'FOX123', 'stationName': 'x'},
                  ],
                },
              }),
            kFoxRealPath => _json(_foxReal({
                'pvPower': 3.2,
                'feedinPower': 0.0,
                'gridConsumptionPower': 0.45,
                'loadsPower': 1.1,
                'SoC': 64,
                'batChargePower': 2.5,
                'batDischargePower': 0,
                'meterPower': -0.45,
              })),
            _ => http.Response('', 404),
          });
      final r = await _at(0, () => FoxEssCloudReader(
              host: kFoxEssHostEu, apiKey: 'my-key')
          .read());
      expect(_seen.map((q) => '${q.method} ${q.url}'), [
        'POST https://www.foxesscloud.com/op/v0/device/list',
        'POST https://www.foxesscloud.com/op/v0/device/real/query',
      ]);
      for (final q in _seen) {
        final ts = q.headers['timestamp']!;
        expect(ts, '${_t0.millisecondsSinceEpoch}');
        expect(q.headers['token'], 'my-key');
        expect(q.headers['lang'], 'en');
        expect(q.headers['signature'], foxSignature(q.url.path, 'my-key', ts));
        expect(q.headers['signature'], matches(RegExp(r'^[0-9a-f]{32}$')));
        expect(q.headers['User-Agent'], startsWith('SunMoment'));
      }
      expect(jsonDecode(_seen.first.body), {'currentPage': 1, 'pageSize': 10});
      expect(jsonDecode(_seen.last.body), {
        'sn': 'FOX123',
        'variables': kFoxVariables,
      });
      expect(r.source, 'Fox ESS');
      expect(r.gridW, closeTo(450, 1e-6)); // + taken from the grid
      expect(r.pvW, closeTo(3200, 1e-6));
      expect(r.batteryW, closeTo(-2500, 1e-6)); // − charging
      expect(r.batterySocPct, 64);
      expect(r.at, _t0);
      expect(FoxEssCloudReader.lastSn(kFoxEssHostEu, 'my-key'), 'FOX123');
    });

    test('feeding in and discharging: the signs turn', () {
      final r = FoxEssCloudReader.parse(
          _foxReal({
            'pvPower': 4,
            'feedinPower': 1.5,
            'gridConsumptionPower': 0,
            'batChargePower': 0,
            'batDischargePower': 0.8,
          }),
          _t0);
      expect(r.gridW, closeTo(-1500, 1e-6));
      expect(r.batteryW, closeTo(800, 1e-6));
    });

    test('a stored serial: only the real-time call, on the US server',
        () async {
      _serve((rq) => _json(_foxReal({'pvPower': 1})));
      await _at(0, () => FoxEssCloudReader(
              host: kFoxEssHostUs, apiKey: 'k', sn: 'SN9')
          .read());
      expect(_seen.single.url.toString(),
          'https://portal.foxesscloud.us/op/v0/device/real/query');
    });

    test('401: the key is gone; nothing is shown as a reading', () async {
      _serve((rq) => http.Response('{}', 401));
      await expectLater(
          _at(0, () => FoxEssCloudReader(
                  host: kFoxEssHostEu, apiKey: 'old', sn: 'S')
              .read()),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)));
    });

    test('once a minute at most (1440 calls a day per inverter)', () async {
      _serve((rq) => _json(_foxReal({'pvPower': 1})));
      FoxEssCloudReader reader() =>
          FoxEssCloudReader(host: kFoxEssHostEu, apiKey: 'k', sn: 'S');
      final a = await _at(0, () => reader().read());
      // The live service asks every 10 s with a new reader each round.
      for (final s in [10, 20, 30, 59]) {
        final b = await _at(s, () => reader().read());
        expect(b.at, a.at, reason: '$s s: the same answer, with its time');
      }
      expect(_seen, hasLength(1));
      await _at(60, () => reader().read());
      expect(_seen, hasLength(2));
      // Another key is another account: not held back.
      await _at(61, () =>
          FoxEssCloudReader(host: kFoxEssHostEu, apiKey: 'k2', sn: 'S').read());
      expect(_seen, hasLength(3));
    });

    test('a device list without a serial: an answer it does not know', () {
      expect(FoxEssCloudReader.serialsIn({'result': {'data': []}}), isEmpty);
      expect(
          FoxEssCloudReader.serialsIn({
            'result': [
              {'sn': 'A1'},
              {'deviceSN': 'B2'},
            ],
          }),
          ['A1', 'B2']);
      expect(() => FoxEssCloudReader.parse({'result': []}, _t0),
          throwsA(isA<DeviceException>()));
    });
  });

  group('SENEC.Connect (J §3, beta)', () {
    test('the subscription key header, GET only, mapping and signs',
        () async {
      _serve((rq) => _json([
            {
              'meter': {'grid_power': -1200, 'production': 3400},
              'battery': {'power': 900, 'state_of_charge': 71.5},
              'bessNameplate': {'serial_number': 'x'},
            },
          ]));
      final r = await _at(
          0, () => SenecConnectReader(subscriptionKey: 'sub-key').read());
      final q = _seen.single;
      expect(q.method, 'GET');
      expect(q.url.toString(),
          'https://apim-eds-gwc-prod.azure-api.net/senec-connect/v1/systems/device-data/general');
      expect(q.headers['Ocp-Apim-Subscription-Key'], 'sub-key');
      expect(q.headers['Accept'], 'application/json');
      expect(r.source, 'SENEC');
      expect(r.gridW, -1200); // − fed in
      expect(r.pvW, 3400);
      expect(r.batteryW, -900); // SENEC + charge → − charging
      expect(r.batterySocPct, 71.5);
    });

    test('defensive: missing fields are "not known"; nothing at all is an '
        'answer it does not know', () {
      final r = SenecConnectReader.parse([
        {
          'meter': {'grid_power': '250'},
        },
      ], _t0);
      expect(r.gridW, 250);
      expect(r.pvW, isNull);
      expect(r.batteryW, isNull);
      for (final bad in <Object?>[null, [], {}, 'x', [{'meter': 5}]]) {
        expect(() => SenecConnectReader.parse(bad, _t0),
            throwsA(isA<DeviceException>()), reason: '$bad');
      }
    });

    test('401 or 403: the key is gone', () async {
      for (final c in [401, 403]) {
        CloudThrottle.reset();
        _serve((rq) => http.Response('', c));
        await expectLater(
            _at(0, () => SenecConnectReader(subscriptionKey: 'k').read()),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.expired)));
      }
    });
  });

  group('Victron VRM (J §2)', () {
    Map<String, Object?> diag(List<(String, Object)> rs,
            {String type = 'system'}) =>
        {
          'success': true,
          'records': [
            for (final (p, v) in rs)
              {'dbusServiceType': type, 'dbusPath': p, 'rawValue': v},
          ],
        };

    test('x-authorization: Token; user, installation, diagnostics',
        () async {
      _serve((rq) => switch (rq.url.path) {
            '/v2/users/me' => _json({
                'success': true,
                'user': {'id': 77},
              }),
            '/v2/users/77/installations' => _json({
                'success': true,
                'records': [
                  {'idSite': 4242},
                ],
              }),
            '/v2/installations/4242/diagnostics' => _json(diag([
                ('/Ac/Grid/L1/Power', 300),
                ('/Ac/Grid/L2/Power', -100),
                ('/Ac/Grid/L3/Power', '50'),
                ('/Dc/Pv/Power', 1200),
                ('/Ac/PvOnGrid/L1/Power', 800),
                ('/Dc/Battery/Power', 500),
                ('/Dc/Battery/Soc', 88),
                ('/Ac/ConsumptionOnOutput/L1/Power', 900),
              ])),
            _ => http.Response('', 404),
          });
      final r = await _at(0, () => VictronVrmReader(token: 'tok').read());
      expect(_seen.map((q) => q.url.path), [
        '/v2/users/me',
        '/v2/users/77/installations',
        '/v2/installations/4242/diagnostics',
      ]);
      expect(_seen.last.url.queryParameters['count'], kVrmDiagnosticsCount);
      for (final q in _seen) {
        expect(q.method, 'GET');
        expect(q.url.host, 'vrmapi.victronenergy.com');
        expect(q.headers['x-authorization'], 'Token tok');
      }
      expect(r.source, 'Victron');
      expect(r.gridW, 250);
      expect(r.pvW, 2000);
      expect(r.batteryW, -500); // Victron + charging → − charging
      expect(r.batterySocPct, 88);
      expect(VictronVrmReader.lastSite('tok'), 4242);
    });

    test('several installations: the user chooses', () async {
      _serve((rq) => switch (rq.url.path) {
            '/v2/users/me' => _json({'idUser': 5}),
            '/v2/users/5/installations' => _json({
                'records': [
                  {'idSite': 1},
                  {'idSite': 2},
                ],
              }),
            _ => _json(diag([('/Dc/Battery/Soc', 50)])),
          });
      await expectLater(
          _at(0, () => VictronVrmReader(token: 't').read()),
          throwsA(isA<VictronChooseSite>()
              .having((e) => e.sites, 'sites', [1, 2])));
      final r = await _at(0, () => VictronVrmReader(token: 't', site: 2).read());
      expect(_seen.last.url.path, '/v2/installations/2/diagnostics');
      expect(r.batterySocPct, 50);
    });

    test('values of other services do not count', () {
      expect(
          () => VictronVrmReader.parse(
              diag([('/Dc/Battery/Soc', 50)], type: 'vebus'), _t0),
          throwsA(isA<DeviceException>()));
    });

    test('401: the token is gone', () async {
      _serve((rq) => http.Response('', 401));
      await expectLater(
          _at(0, () => VictronVrmReader(token: 'x', site: 1).read()),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)));
    });

    test('429: Retry-After is honoured, then once a minute again', () async {
      var busy = true;
      _serve((rq) => busy
          ? http.Response('', 429, headers: {'retry-after': '300'})
          : _json(diag([('/Dc/Battery/Soc', 40)])));
      VictronVrmReader reader() => VictronVrmReader(token: 'r', site: 9);
      await expectLater(_at(0, () => reader().read()),
          throwsA(isA<CloudBusyException>()));
      busy = false;
      for (final s in [60, 120, 299]) {
        await expectLater(_at(s, () => reader().read()),
            throwsA(isA<DeviceException>()), reason: '$s s');
      }
      expect(_seen, hasLength(1));
      final r = await _at(300, () => reader().read());
      expect(r.batterySocPct, 40);
      expect(_seen, hasLength(2));
    });
  });

  group('the host allowlist (devices/cloud_http.dart)', () {
    test('exactly six hosts, all HTTPS', () {
      expect(kCloudHosts, {
        'www.foxesscloud.com',
        'portal.foxesscloud.us',
        'apim-eds-gwc-prod.azure-api.net',
        'vrmapi.victronenergy.com',
        // EIGEN-PRIJS (21 December 2026): a cloud route with the user's
        // own account, test builds only (data/tibber_prices.dart).
        'thewall.tibber.com',
        'data-api.tibber.com',
      });
      for (final h in [
        'foxesscloud.com',
        'evil.www.foxesscloud.com',
        'www.foxesscloud.com.example',
        'WWW.FOXESSCLOUD.COM ',
        'azure-api.net',
        'vrm.victronenergy.com',
        '192.168.1.10',
      ]) {
        expect(isCloudHost(h), isFalse, reason: h);
        expect(() => cloudUri(h, '/x'), throwsA(isA<DeviceException>()));
      }
    });

    test('nothing is sent outside the guards', () async {
      _serve((rq) => _json({}));
      final refused = <(String, Uri)>[
        ('GET', Uri.parse('http://vrmapi.victronenergy.com/v2/users/me')),
        ('GET', Uri.parse('https://example.com/v2/users/me')),
        ('GET', Uri.parse('https://vrmapi.victronenergy.com:8443/v2/users/me')),
        ('GET', Uri.parse('https://u:p@vrmapi.victronenergy.com/v2/users/me')),
        ('POST', Uri.parse('https://www.foxesscloud.com/op/v0/device/setting')),
        ('POST', Uri.parse('https://$kSenecHost$kSenecPath')),
        ('PUT', Uri.parse('https://www.foxesscloud.com/op/v0/device/list')),
        ('DELETE', Uri.parse('https://vrmapi.victronenergy.com/v2/users/me')),
      ];
      for (final (m, u) in refused) {
        await expectLater(cloudRequest(u, method: m),
            throwsA(isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.notPrivate)),
            reason: '$m $u');
      }
      expect(_seen, isEmpty);
    });

    test('every request is in "Wat deed de app online?", never the key',
        () async {
      _serve((rq) => _json({'records': []}));
      await cloudRequest(cloudUri(kVictronVrmHost, '/v2/users/me'),
          headers: {'x-authorization': 'Token secret-token'});
      await Future<void>.delayed(Duration.zero);
      final log = await recentNetLog();
      expect(log.single.service, NetService.deviceCloud);
      expect(log.single.sent, NetSent.deviceKey);
      expect(log.single.status, 200);
      expect(jsonEncode(log.single.toJson()), isNot(contains('secret')));
      expect(jsonEncode(log.single.toJson()), isNot(contains('victron')));
    });

    test('no answer: unreachable, without the address', () async {
      debugCloudClient =
          () => MockClient((rq) async => throw http.ClientException('x', rq.url));
      await expectLater(
          cloudRequest(cloudUri(kSenecHost, kSenecPath)),
          throwsA(isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.unreachable)
              .having((e) => e.detail, 'detail', 'client')));
    });
  });

  group('linked', () {
    DeviceConfig d(DeviceProtocol p, String host, {String? field}) =>
        DeviceConfig(
            protocol: p,
            host: host,
            label: p.brand,
            addedAt: '2026-12-21',
            field: field);

    test('readerFor: the key from the secure store, the maker\'s server', () {
      for (final (p, host) in [
        (DeviceProtocol.foxEssCloud, kFoxEssHostEu),
        (DeviceProtocol.senecConnect, kSenecHost),
        (DeviceProtocol.victronVrm, kVictronVrmHost),
      ]) {
        final r = readerFor(d(p, host));
        expect(r, isNotNull, reason: p.name);
        expect(r!.source, p.brand);
        expect(deviceProtocolCloud(p), isTrue);
        expect(isPrivateHost(host), isFalse);
      }
      expect(deviceProtocolCloud(DeviceProtocol.victronModbus), isFalse);
      expect(deviceBrandKey(d(DeviceProtocol.victronVrm, kVictronVrmHost)),
          'victronVrm');
    });

    test('a SENEC battery counts as the battery in the merge', () {
      final m = LiveService.merge([
        _r('Fox ESS', batteryW: 100, soc: 10),
        _r('SENEC', batteryW: -800, soc: 60),
      ]);
      // The Battery group first (two batteries: each charge named, the
      // battery's own first).
      expect(m.batteryW, -700);
      expect(m.batterySocs, [60, 10]);
    });
  });
}

LiveReading _r(String source, {double? batteryW, double? soc}) => LiveReading(
    at: DateTime.utc(2026, 12, 21, 12),
    source: source,
    batteryW: batteryW,
    batterySocPct: soc);
