// WITGOED (21 December 2026): the Home Connect link
// (devices/home_connect.dart, core/home_connect_logic.dart,
// ui/home_connect_screen.dart) against a fake Home Connect: the Device
// Flow (pending, slow_down, done, expired, refused), the refresh only near
// the end of the token, reading status and options, the one PUT with its
// body and preconditions, the API's own error text unchanged, nothing at
// all without a client id, and the confirm on "Bij de machine".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/home_connect_logic.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/home_connect.dart';
import 'package:sunmoment/devices/device_secrets.dart' show DeviceSecretsUnreadable;
import 'package:sunmoment/devices/home_connect_store.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/home_connect_screen.dart';
import 'package:sunmoment/ui/open_link.dart' show openLinkForTest;

import 'helpers_clock.dart';

const _base = 'https://simulator.home-connect.com';
const _washer = 'BOSCH-WAT-0001';
const _dish = 'SIEMENS-SN-0002';

http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body), status,
    headers: {'content-type': 'application/json'});

/// A fake Home Connect: answers per "METHOD path" from a queue (the last
/// answer repeats), and keeps every request.
class _Fake {
  final requests = <http.Request>[];
  final answers = <String, List<http.Response>>{};

  void on(String key, List<http.Response> r) => answers[key] = [...r];

  late final client = MockClient((r) async {
    requests.add(r);
    final q = answers['${r.method} ${r.url.path}'];
    if (q == null || q.isEmpty) {
      return _json({
        'error': {'key': 'SDK.Error.NotFound', 'description': 'not here'}
      }, 404);
    }
    return q.length > 1 ? q.removeAt(0) : q.first;
  });

  List<http.Request> of(String method, String path) => [
        for (final r in requests)
          if (r.method == method && r.url.path == path) r
      ];
}

Map<String, Object?> _status(String state,
        {bool remote = true, bool start = true, bool local = false}) =>
    {
      'data': {
        'status': [
          {
            'key': kHcOperationState,
            'value': 'BSH.Common.EnumType.OperationState.$state'
          },
          {'key': kHcRemoteControlActive, 'value': remote},
          {'key': kHcRemoteControlStartAllowed, 'value': start},
          {'key': kHcLocalControlActive, 'value': local},
          {
            'key': kHcDoorState,
            'value': 'BSH.Common.EnumType.DoorState.Closed'
          },
        ]
      }
    };

Map<String, Object?> _appliances({bool connected = true}) => {
      'data': {
        'homeappliances': [
          {
            'haId': _washer,
            'type': 'Washer',
            'name': 'Wasmachine',
            'brand': 'Bosch',
            'connected': connected
          },
          {
            'haId': _dish,
            'type': 'Dishwasher',
            'name': 'Vaatwasser',
            'brand': 'Siemens',
            'connected': true
          },
          {'haId': 'OVEN-1', 'type': 'Oven', 'connected': true},
        ]
      }
    };

final _t0 = DateTime.utc(2026, 12, 21, 9);

/// A phone whose secure store cannot be read now (locked after a restart).
class _LockedStore extends HomeConnectStore {
  _LockedStore();
  @override
  Future<HcLink?> load() async => throw const DeviceSecretsUnreadable('locked');
}

Settings _settings() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

Future<void> _linked({DateTime? expires, DateTime? refreshed}) =>
    const HomeConnectStore().save(HcLink(
        access: 'ACCESS1',
        refresh: 'REFRESH1',
        expiresUtc: expires ?? _t0.add(const Duration(hours: 20)),
        refreshedUtc: refreshed));

void main() {
  late _Fake fake;
  late DateTime now;
  late List<Duration> waits;

  HomeConnectService service() => HomeConnectService(
      client: fake.client,
      clientId: 'test-client',
      baseUrl: _base,
      now: () => now,
      wait: (d) async {
        waits.add(d);
        now = now.add(d);
      });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
    fake = _Fake();
    now = _t0;
    waits = [];
    hcForgetReads();
    homeConnectClientId = 'test-client';
  });
  tearDown(() {
    homeConnectClientId = kHomeConnectClientId;
    makeHomeConnectService = HomeConnectService.new;
  });

  group('hidden without a client id', () {
    test('the owner has not registered yet: off', () {
      expect(kHomeConnectClientId, isEmpty);
      homeConnectClientId = '';
      expect(homeConnectOn, isFalse);
      homeConnectClientId = 'x';
      expect(homeConnectOn, isTrue);
    });

    testWidgets('no card and no panel', (t) async {
      homeConnectClientId = '';
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Column(children: [
        HomeConnectCard(s: _settings(), edit: (f) => f()),
        HomeConnectPanel(
            applianceId: 'wasmachine',
            config: const HomeConnectConfig(appliances: [
              HcAppliance(haId: _washer, type: HcType.washer)
            ]),
            adviceStartUtc: _t0,
            adviceReadyUtc: _t0.add(const Duration(hours: 2))),
      ]))));
      expect(find.byKey(const ValueKey('hc_rij')), findsNothing);
      expect(find.byKey(const ValueKey('hc_paneel')), findsNothing);
      expect(find.text(S.hcTitel), findsNothing);
    });

    test('no client secret anywhere in lib/; all the scopes', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        expect(f.readAsStringSync(),
            isNot(matches(RegExp(r'client_secret|clientSecret'))),
            reason: f.path);
      }
      expect(kHcScopes, contains('IdentifyAppliance'));
      for (final t in ['Washer', 'Dryer', 'WasherDryer', 'Dishwasher']) {
        expect(kHcScopes, containsAll(['$t-Monitor', '$t-Control']));
      }
    });
  });

  group('Device Flow', () {
    test('asks a code with the client id and scopes, never a secret',
        () async {
      fake.on('POST /security/oauth/device_authorization', [
        _json({
          'device_code': 'DEV',
          'user_code': 'ABCD-1234',
          'verification_uri': 'https://verify.home-connect.com/device',
          'verification_uri_complete':
              'https://verify.home-connect.com/device?user_code=ABCD-1234',
          'expires_in': 300,
          'interval': 5,
        })
      ]);
      final a = await service().startLogin();
      expect(a.userCode, 'ABCD-1234');
      expect(a.verificationUriComplete, endsWith('user_code=ABCD-1234'));
      final r = fake.requests.single;
      expect(r.url.toString(), '$_base/security/oauth/device_authorization');
      expect(r.headers['content-type'],
          startsWith('application/x-www-form-urlencoded'));
      final form = Uri.splitQueryString(r.body);
      expect(form['client_id'], 'test-client');
      expect(form['scope']!.split(' '), kHcScopes);
      expect(r.body, isNot(contains('secret')));
    });

    test('the login page: only https on Home Connect\'s own domain', () {
      for (final ok in [
        'https://api.home-connect.com/security/oauth/x?user_code=ABCD-1234',
        'https://simulator.home-connect.com/x',
        'https://verify.home-connect.com/',
        'https://home-connect.com/',
        'https://API.Home-Connect.com/x',
      ]) {
        expect(isHomeConnectLoginPage(ok), isTrue, reason: ok);
      }
      for (final no in [
        '',
        'https://verify.example/device?user_code=ABCD-1234',
        'https://home-connect.com.example.org/',
        'https://nothome-connect.com/',
        'https://example.org/?next=https://api.home-connect.com/',
        'https://api.home-connect.com@example.org/',
        'https://user:pw@api.home-connect.com/',
        'http://api.home-connect.com/',
        'https://api.home-connect.com./',
        'https://api.home-connect.cn/',
        'intent://api.home-connect.com/#Intent;scheme=https;end',
        ' https://api.home-connect.com/',
      ]) {
        expect(isHomeConnectLoginPage(no), isFalse, reason: no);
      }
    });

    test('the page with the code, else the plain page, else none', () {
      HcDeviceAuth auth(String uri, String complete) => HcDeviceAuth(
          deviceCode: 'D',
          userCode: 'U',
          verificationUri: uri,
          verificationUriComplete: complete);
      const own = 'https://api.home-connect.com/verify';
      const other = 'https://verify.example/device';
      expect(auth(own, '$own?user_code=U').loginPage, '$own?user_code=U');
      expect(auth(own, '$other?user_code=U').loginPage, own);
      expect(auth(other, '$other?user_code=U').loginPage, isNull);
    });

    test('pending, slow_down, then the tokens: stored securely', () async {
      fake.on('POST /security/oauth/token', [
        _json({'error': 'authorization_pending'}, 400),
        _json({'error': 'slow_down'}, 400),
        _json({'error': 'authorization_pending'}, 400),
        _json({
          'access_token': 'AT',
          'refresh_token': 'RT',
          'expires_in': 86400,
          'token_type': 'Bearer'
        }),
      ]);
      const auth = HcDeviceAuth(
          deviceCode: 'DEV',
          userCode: 'U',
          verificationUri: 'https://v',
          verificationUriComplete: 'https://v');
      final p = await service().waitForLogin(auth);
      expect(p.kind, HcPollKind.done);
      // 5 s, 5 s, then 5 more after slow_down: 10 s, 10 s.
      expect(waits.map((d) => d.inSeconds), [5, 5, 10, 10]);
      final form = Uri.splitQueryString(fake.requests.first.body);
      expect(form['grant_type'], 'device_code');
      expect(form['device_code'], 'DEV');
      expect(form['client_id'], 'test-client');
      final raw = await const FlutterSecureStorage()
          .read(key: 'device_secrets_v1.homeconnect');
      final link = HcLink.decode(raw)!;
      expect(link.access, 'AT');
      expect(link.refresh, 'RT');
      expect(link.expiresUtc, now.add(const Duration(days: 1)));
      // Never in the shared preferences (backups, phone moves, sync).
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        expect('${prefs.get(k)}', isNot(contains('RT')));
      }
    });

    test('expired_token and access_denied stop the polling', () async {
      const auth = HcDeviceAuth(
          deviceCode: 'DEV',
          userCode: 'U',
          verificationUri: 'https://v',
          verificationUriComplete: 'https://v');
      fake.on('POST /security/oauth/token', [
        _json({'error': 'expired_token'}, 400)
      ]);
      expect((await service().waitForLogin(auth)).kind, HcPollKind.expired);
      fake.on('POST /security/oauth/token', [
        _json({'error': 'access_denied'}, 400)
      ]);
      expect((await service().waitForLogin(auth)).kind, HcPollKind.denied);
      expect(await service().linked(), isFalse);
    });

    test('never past expires_in, even while pending', () async {
      fake.on('POST /security/oauth/token', [
        _json({'error': 'authorization_pending'}, 400)
      ]);
      const auth = HcDeviceAuth(
          deviceCode: 'DEV',
          userCode: 'U',
          verificationUri: 'https://v',
          verificationUriComplete: 'https://v',
          expiresIn: 30,
          interval: 5);
      final p = await service().waitForLogin(auth);
      expect(p.kind, HcPollKind.expired);
      expect(fake.of('POST', '/security/oauth/token').length, lessThan(6));
    });
  });

  group('refresh', () {
    test('only near the end of the access token', () async {
      await _linked();
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      await service().appliances(force: true);
      expect(fake.of('POST', '/security/oauth/token'), isEmpty);
      expect(fake.requests.single.headers['authorization'], 'Bearer ACCESS1');
    });

    test('near the end: one refresh_token request, then the new token',
        () async {
      await _linked(expires: _t0.add(const Duration(minutes: 5)));
      fake.on('POST /security/oauth/token', [
        _json({'access_token': 'ACCESS2', 'expires_in': 86400})
      ]);
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      await service().appliances(force: true);
      final rq = fake.of('POST', '/security/oauth/token').single;
      final form = Uri.splitQueryString(rq.body);
      expect(form['grant_type'], 'refresh_token');
      expect(form['refresh_token'], 'REFRESH1');
      expect(form['client_id'], 'test-client');
      expect(rq.body, isNot(contains('secret')));
      expect(fake.of('GET', '/api/homeappliances').single.headers['authorization'],
          'Bearer ACCESS2');
      final link = (await const HomeConnectStore().load())!;
      expect(link.refresh, 'REFRESH1'); // kept: none new in the answer
      expect(link.refreshedUtc, _t0);
    });

    test('never two refreshes within the gap; a refused one unlinks the reads',
        () async {
      await _linked(
          expires: _t0.add(const Duration(minutes: 5)),
          refreshed: _t0.subtract(const Duration(minutes: 2)));
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      await service().appliances(force: true);
      expect(fake.of('POST', '/security/oauth/token'), isEmpty);

      await _linked(expires: _t0.add(const Duration(minutes: 5)));
      fake.on('POST /security/oauth/token', [
        _json({'error': 'invalid_grant'}, 400)
      ]);
      await expectLater(
          service().appliances(force: true), throwsA(isA<HcLinkGone>()));
    });
  });

  group('read', () {
    test('the list keeps washers, dryers and dishwashers only', () async {
      await _linked();
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      final list = await service().appliances(force: true);
      expect(list.map((x) => x.haId), [_washer, _dish]);
      expect(hcApplianceFor(list, const {}, ApplianceId.washer)!.haId, _washer);
      expect(hcApplianceFor(list, const {}, ApplianceId.dryer), isNull);
    });

    test('waiting washer: "klaar om" is now + FinishInRelative', () async {
      await _linked();
      fake.on('GET /api/homeappliances/$_washer/status',
          [_json(_status('DelayedStart'))]);
      fake.on('GET /api/homeappliances/$_washer/programs/active', [
        _json({
          'data': {
            'key': 'LaundryCare.Washer.Program.Cotton',
            'options': [
              {'key': kHcFinishInRelative, 'value': 5400, 'unit': 'seconds'},
              {'key': kHcRemainingProgramTime, 'value': 7200},
              {'key': kHcProgramProgress, 'value': 0},
            ]
          }
        })
      ]);
      const x = HcAppliance(haId: _washer, type: HcType.washer);
      final s = await service().read(x);
      expect(s.status.operationState, 'DelayedStart');
      expect(s.status.doorState, 'Closed');
      expect(s.times!.waiting, isTrue);
      expect(s.times!.endUtc, _t0.add(const Duration(minutes: 90)));
      // Polite: a second look within a minute asks nothing.
      final n = fake.requests.length;
      await service().read(x);
      expect(fake.requests.length, n);
    });

    test('running: now + RemainingProgramTime; dishwasher waiting: start',
        () async {
      await _linked();
      fake.on('GET /api/homeappliances/$_washer/status', [_json(_status('Run'))]);
      fake.on('GET /api/homeappliances/$_washer/programs/active', [
        _json({
          'data': {
            'key': 'P',
            'options': [
              {'key': kHcRemainingProgramTime, 'value': 600}
            ]
          }
        })
      ]);
      fake.on('GET /api/homeappliances/$_dish/status',
          [_json(_status('DelayedStart'))]);
      fake.on('GET /api/homeappliances/$_dish/programs/active', [
        _json({
          'data': {
            'key': 'Dishcare.Dishwasher.Program.Eco50',
            'options': [
              {'key': kHcStartInRelative, 'value': 1800},
              {'key': kHcEstimatedTotalProgramTime, 'value': 10800},
            ]
          }
        })
      ]);
      final w = await service()
          .read(const HcAppliance(haId: _washer, type: HcType.washer));
      expect(w.times!.endUtc, _t0.add(const Duration(minutes: 10)));
      final d = await service()
          .read(const HcAppliance(haId: _dish, type: HcType.dishwasher));
      expect(d.times!.startUtc, _t0.add(const Duration(minutes: 30)));
      expect(d.times!.endUtc, _t0.add(const Duration(minutes: 210)));
    });
  });

  group('set the end time', () {
    void ready({Map<String, Object?>? status, bool constraints = true}) {
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      fake.on('GET /api/homeappliances/$_washer/status', [
        _json(status ?? _status('Ready')),
        _json(_status('DelayedStart')),
      ]);
      fake.on('GET /api/homeappliances/$_washer/programs/selected', [
        _json({
          'data': {'key': 'LaundryCare.Washer.Program.Cotton', 'options': []}
        })
      ]);
      if (constraints) {
        fake.on(
            'GET /api/homeappliances/$_washer/programs/available/LaundryCare.Washer.Program.Cotton',
            [
              _json({
                'data': {
                  'key': 'LaundryCare.Washer.Program.Cotton',
                  'options': [
                    {
                      'key': kHcFinishInRelative,
                      'constraints': {'min': 0, 'max': 86400, 'stepsize': 300}
                    }
                  ]
                }
              })
            ]);
      }
      fake.on('PUT /api/homeappliances/$_washer/programs/active',
          [http.Response('', 204)]);
    }

    test('the body: the selected program, FinishInRelative to the step',
        () async {
      await _linked();
      ready();
      const x = HcAppliance(haId: _washer, type: HcType.washer);
      final r = await service().setTime(
          x, _t0.add(const Duration(hours: 3, minutes: 7)));
      expect(r.sent, isTrue);
      expect(r.seconds, 3 * 3600 + 300); // 3 h 7 min → nearest 5 min
      expect(r.state, 'DelayedStart');
      final put = fake.of('PUT', '/api/homeappliances/$_washer/programs/active')
          .single;
      expect(put.headers['content-type'], startsWith(kHcMediaType));
      expect(jsonDecode(put.body), {
        'data': {
          'key': 'LaundryCare.Washer.Program.Cotton',
          'options': [
            {'key': kHcFinishInRelative, 'value': 11100, 'unit': 'seconds'}
          ]
        }
      });
    });

    test('without limits from the API: steps of 60 s', () async {
      await _linked();
      ready(constraints: false);
      final r = await service().setTime(
          const HcAppliance(haId: _washer, type: HcType.washer),
          _t0.add(const Duration(minutes: 61, seconds: 40)));
      expect(r.seconds, 62 * 60);
    });

    test('the dishwasher sets StartInRelative', () {
      expect(HcType.dishwasher.delayOption, kHcStartInRelative);
      expect(HcType.washerDryer.delayOption, kHcFinishInRelative);
      expect(HcType.dryer.delayOption, kHcFinishInRelative);
      expect(hcStartBody('K', kHcStartInRelative, 1800), {
        'data': {
          'key': 'K',
          'options': [
            {'key': kHcStartInRelative, 'value': 1800, 'unit': 'seconds'}
          ]
        }
      });
    });

    for (final (name, status, block) in [
      ('remote control off', _status('Ready', remote: false),
          HcBlock.remoteControlOff),
      ('remote start off', _status('Ready', start: false),
          HcBlock.remoteStartOff),
      ('buttons in use', _status('Ready', local: true), HcBlock.localControl),
      ('not ready', _status('Inactive'), HcBlock.notReady),
    ]) {
      test('$name: nothing is sent, the reason is named', () async {
        await _linked();
        ready(status: status);
        final r = await service().setTime(
            const HcAppliance(haId: _washer, type: HcType.washer),
            _t0.add(const Duration(hours: 3)));
        expect(r.sent, isFalse);
        expect(r.blocks, [block]);
        expect(fake.of('PUT', '/api/homeappliances/$_washer/programs/active'),
            isEmpty);
        expect(hcBlockText(block), isNotEmpty);
      });
    }

    test('no program selected, or not connected: nothing is sent', () async {
      await _linked();
      ready();
      fake.answers.remove('GET /api/homeappliances/$_washer/programs/selected');
      var r = await service().setTime(
          const HcAppliance(haId: _washer, type: HcType.washer),
          _t0.add(const Duration(hours: 3)));
      expect(r.blocks, [HcBlock.noProgram]);
      fake.on('GET /api/homeappliances', [_json(_appliances(connected: false))]);
      r = await service().setTime(
          const HcAppliance(haId: _washer, type: HcType.washer),
          _t0.add(const Duration(hours: 3)));
      expect(r.blocks, [HcBlock.notConnected]);
      expect(fake.of('PUT', '/api/homeappliances/$_washer/programs/active'),
          isEmpty);
    });

    test('a refusal: the API\'s own text, unchanged, and no retry', () async {
      await _linked();
      ready();
      const text = 'Remote start is not allowed for this appliance';
      fake.on('PUT /api/homeappliances/$_washer/programs/active', [
        _json({
          'error': {'key': 'SDK.Error.RemoteStartNotActivated', 'description': text}
        }, 409)
      ]);
      await expectLater(
          service().setTime(const HcAppliance(haId: _washer, type: HcType.washer),
              _t0.add(const Duration(hours: 3))),
          throwsA(isA<HcError>().having((e) => e.text, 'text', text)));
      expect(fake.of('PUT', '/api/homeappliances/$_washer/programs/active'),
          hasLength(1));
      expect(hcFailureText(const HcError(409, text)), S.hcFout(text));
      expect(S.hcFout(text), contains(text));
    });
  });

  group('logic', () {
    test('rounding to the step, within the limits', () {
      const c = HcConstraints(min: 0, max: 86400, step: 60);
      expect(hcDelaySeconds(const Duration(seconds: 89), c), 60);
      expect(hcDelaySeconds(const Duration(seconds: 90), c), 120);
      expect(hcDelaySeconds(const Duration(seconds: -30), c), 0);
      expect(hcDelaySeconds(const Duration(hours: 30), c), 86400);
      const d = HcConstraints(min: 0, max: 86340, step: 600);
      expect(hcDelaySeconds(const Duration(hours: 30), d), 86400 - 600);
    });

    test('a washer-dryer can be the washer or the dryer; a pick wins', () {
      const a = HcAppliance(haId: 'A', type: HcType.washerDryer);
      const b = HcAppliance(haId: 'B', type: HcType.washer);
      expect(hcApplianceFor([a], const {}, ApplianceId.dryer), a);
      expect(hcApplianceFor([a, b], const {}, ApplianceId.washer), isNull);
      expect(hcApplianceFor([a, b], const {'wasmachine': 'B'},
              ApplianceId.washer),
          b);
    });

    test('compared with the advice', () {
      expect(hcCompareText(_t0.add(const Duration(minutes: 40)), _t0),
          S.hcNaAdvies(S.duurKort(40)));
      expect(hcCompareText(_t0, _t0.add(const Duration(minutes: 40))),
          S.hcVoorAdvies(S.duurKort(40)));
      expect(hcCompareText(_t0.add(const Duration(minutes: 3)), _t0),
          S.hcZoalsAdvies);
    });

    test('unlink wipes the tokens', () async {
      await _linked();
      await service().unlink();
      expect(
          await const FlutterSecureStorage()
              .read(key: 'device_secrets_v1.homeconnect'),
          isNull);
    });

    test('only https to the two Home Connect hosts', () async {
      await _linked();
      final s = HomeConnectService(
          client: fake.client,
          clientId: 'c',
          baseUrl: 'https://evil.example',
          now: () => now);
      await expectLater(s.startLogin(), throwsA(isA<HcUnreachable>()));
      expect(fake.requests, isEmpty);
    });
  });

  group('the link screen', () {
    testWidgets('shows the code, opens the page, then lists the machines',
        (t) async {
      final opened = <String>[];
      final before = openLinkForTest;
      addTearDown(() => openLinkForTest = before);
      openLinkForTest = (u) async {
        opened.add(u);
        return true;
      };
      fake.on('POST /security/oauth/device_authorization', [
        _json({
          'device_code': 'DEV',
          'user_code': 'WXYZ-9876',
          'verification_uri': 'https://verify.home-connect.com/device',
          'verification_uri_complete':
              'https://verify.home-connect.com/device?user_code=WXYZ-9876',
          'interval': 1,
        })
      ]);
      fake.on('POST /security/oauth/token', [
        _json({'error': 'authorization_pending'}, 400),
        _json({'access_token': 'AT', 'refresh_token': 'RT', 'expires_in': 86400}),
      ]);
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client,
          clientId: 'test-client',
          baseUrl: _base,
          wait: (_) async {});
      final s = _settings();
      await t.pumpWidget(MaterialApp(
          home: HomeConnectScreen(s: s, edit: (f) => f())));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hc_waarom')), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('hc_koppel')));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pumpAndSettle();
      expect(opened, ['https://verify.home-connect.com/device?user_code=WXYZ-9876']);
      expect(find.textContaining(S.hcGekoppeld), findsOneWidget);
      expect(find.byKey(const ValueKey('hc_machine_wasmachine')), findsOneWidget);
      expect(find.byKey(const ValueKey('hc_machine_vaatwasser')), findsOneWidget);
      expect(await t.runAsync(() => const HomeConnectStore().load()),
          isNotNull);
      // The appliances are kept in settings_v1 (backup, phone move);
      // the tokens are not.
      final j = jsonEncode(s.toJson());
      expect(s.homeConnect.appliances.map((x) => x.haId), [_washer, _dish]);
      expect(j, contains(_washer));
      expect(j, isNot(contains('"RT"')));
      expect(j, isNot(contains('"AT"')));
      expect(Settings.fromJson(s.toJson()).homeConnect.appliances,
          hasLength(2));
    });
  });

  group('"Bij de machine"', () {
    Future<void> pump(WidgetTester t, DateTime ready,
        {VoidCallback? onSet}) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
        child: HomeConnectPanel(
            applianceId: 'wasmachine',
            config: const HomeConnectConfig(appliances: [
              HcAppliance(haId: _washer, type: HcType.washer)
            ]),
            adviceStartUtc: ready.subtract(const Duration(hours: 2)),
            adviceReadyUtc: ready,
            onSet: onSet),
      ))));
      await t.pumpAndSettle();
    }

    void setUpFake() {
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      // The panel's read, setTime's own read, then the machine waits.
      fake.on('GET /api/homeappliances/$_washer/status', [
        _json(_status('Ready')),
        _json(_status('Ready')),
        _json(_status('DelayedStart')),
      ]);
      fake.on('GET /api/homeappliances/$_washer/programs/selected', [
        _json({
          'data': {'key': 'LaundryCare.Washer.Program.Cotton', 'options': []}
        })
      ]);
      fake.on('PUT /api/homeappliances/$_washer/programs/active',
          [http.Response('', 204)]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client, clientId: 'test-client', baseUrl: _base);
    }

    testWidgets('the button asks first; "Annuleren" sends nothing',
        (t) async {
      await t.runAsync(() => _linked(expires: DateTime.now().toUtc().add(const Duration(hours: 20))));
      setUpFake();
      final ready = utcNow().add(const Duration(hours: 4));
      var logged = 0;
      await t.runAsync(() async {
        await pump(t, ready, onSet: () => logged++);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hc_paneel')), findsOneWidget);
      expect(find.text(S.hcGeenEindtijd), findsOneWidget);
      final button = find.byKey(const ValueKey('hc_zet'));
      expect(find.text(S.hcZetEindtijd(clockAt(ready))), findsOneWidget);

      await t.tap(button);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hc_bevestig')), findsOneWidget);
      expect(find.text(S.hcBevestigEind(clockAt(ready))), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('hc_bevestig_nee')));
      await t.pumpAndSettle();
      expect(fake.of('PUT', '/api/homeappliances/$_washer/programs/active'),
          isEmpty);

      await t.tap(button);
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('hc_bevestig_ja')));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pumpAndSettle();
      expect(fake.of('PUT', '/api/homeappliances/$_washer/programs/active'),
          hasLength(1));
      expect(
          find.textContaining(S.hcGelukt, findRichText: true), findsOneWidget);
      // D1: the machine waits: logged as "Timer gezet", once.
      expect(find.textContaining(S.hcStaatWacht, findRichText: true),
          findsOneWidget);
      expect(logged, 1);
    });

    testWidgets('remote start off: the reason, and the button cannot be used',
        (t) async {
      await t.runAsync(() => _linked(expires: DateTime.now().toUtc().add(const Duration(hours: 20))));
      setUpFake();
      fake.on('GET /api/homeappliances/$_washer/status',
          [_json(_status('Ready', start: false))]);
      await t.runAsync(() async {
        await pump(t, utcNow().add(const Duration(hours: 4)));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pumpAndSettle();
      expect(find.textContaining(S.hcStartUit, findRichText: true),
          findsOneWidget);
      final b = t.widget<FilledButton>(find.byKey(const ValueKey('hc_zet')));
      expect(b.onPressed, isNull);
    });
  });

  // Verbeteringen D (21 Dec 2026): Home Connect.
  group('verbeteringen D', () {
    setUp(HomeConnectService.debugResetGrant);
    tearDown(HomeConnectService.debugResetGrant);

    test('D5: a 429 from the token address is an error, not "link again"; '
        'the tokens stay', () async {
      await _linked(expires: _t0.add(const Duration(minutes: 5)));
      fake.on('POST /security/oauth/token', [
        _json({'error': 'too_many_requests'}, 429)
      ]);
      await expectLater(service().appliances(force: true),
          throwsA(isA<HcError>().having((e) => e.status, 'status', 429)));
      expect(await const HomeConnectStore().load(), isNotNull);
    });

    test('D7: a refused refresh token (invalid_grant) wipes the tokens, '
        'not the picks', () async {
      await _linked(expires: _t0.add(const Duration(minutes: 5)));
      fake.on('POST /security/oauth/token', [
        _json({'error': 'invalid_grant'}, 400)
      ]);
      await expectLater(
          service().appliances(force: true), throwsA(isA<HcLinkGone>()));
      expect(await const HomeConnectStore().load(), isNull);
    });

    test('D6: a 401 two minutes after a refresh is the API\'s words, '
        'not "link again"', () async {
      await _linked(refreshed: _t0.subtract(const Duration(minutes: 2)));
      fake.on('GET /api/homeappliances', [
        _json({
          'error': {'key': 'SDK.Error.Unauthorized', 'description': 'nope'}
        }, 401)
      ]);
      await expectLater(
          service().appliances(force: true),
          throwsA(isA<HcError>()
              .having((e) => e.status, 'status', 401)
              .having((e) => e.text, 'text', 'nope')));
      expect(fake.of('POST', '/security/oauth/token'), isEmpty);
      expect(hcFailureText(const HcError(401, 'nope')),
          isNot(S.hcOpnieuwKoppelen));
    });

    test('D8: unsupported_grant_type: once more with the RFC 8628 URN, '
        'which is kept', () async {
      fake.on('POST /security/oauth/token', [
        _json({'error': 'unsupported_grant_type'}, 400),
        _json({'error': 'authorization_pending'}, 400),
      ]);
      final p = await service().pollOnce('DEV');
      expect(p.kind, HcPollKind.pending);
      final grants = [
        for (final r in fake.of('POST', '/security/oauth/token'))
          Uri.splitQueryString(r.body)['grant_type']
      ];
      expect(grants, ['device_code', HomeConnectService.hcDeviceGrantUrn]);
      await service().pollOnce('DEV');
      expect(
          Uri.splitQueryString(
              fake.of('POST', '/security/oauth/token').last.body)['grant_type'],
          HomeConnectService.hcDeviceGrantUrn);
    });

    test('D9: an answer without the data wrapper is read; a 200 with '
        'neither is a failure, not "no machines"', () async {
      await _linked();
      fake.on('GET /api/homeappliances',
          [_json((_appliances()['data'] as Map).cast<String, Object?>())]);
      expect(await service().appliances(force: true), hasLength(2));
      hcForgetReads();
      fake.on('GET /api/homeappliances', [_json({'something': 1})]);
      await expectLater(
          service().appliances(force: true), throwsA(isA<HcError>()));
    });

    test('D10: a machine that left the account: nothing is sent', () async {
      await _linked();
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      final r = await service().setTime(
          const HcAppliance(haId: 'GONE-1', type: HcType.washer),
          _t0.add(const Duration(hours: 3)));
      expect(r.blocks, [HcBlock.notInAccount]);
      expect(hcBlockText(HcBlock.notInAccount), S.hcNietInAccount);
      expect(fake.requests.where((q) => q.method == 'PUT'), isEmpty);
      expect(fake.requests.where((q) => q.url.path.contains('GONE')), isEmpty);
    });

    test('D2: the end is the advised start plus the program\'s own length',
        () async {
      await _linked();
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      fake.on('GET /api/homeappliances/$_washer/status',
          [_json(_status('Ready')), _json(_status('DelayedStart'))]);
      fake.on('GET /api/homeappliances/$_washer/programs/selected', [
        _json({
          'data': {
            'key': 'LaundryCare.Washer.Program.Cotton',
            'options': [
              {'key': kHcRemainingProgramTime, 'value': 13200}, // 3 h 40
            ]
          }
        })
      ]);
      fake.on('PUT /api/homeappliances/$_washer/programs/active',
          [http.Response('', 204)]);
      final start = _t0.add(const Duration(hours: 1));
      // The app thinks 2 h: ready at start + 2 h.
      final r = await service().setTime(
          const HcAppliance(haId: _washer, type: HcType.washer),
          start.add(const Duration(hours: 2)),
          startUtc: start);
      expect(r.seconds, const Duration(hours: 4, minutes: 40).inSeconds);
      final body = jsonDecode(
          fake.of('PUT', '/api/homeappliances/$_washer/programs/active')
              .single
              .body) as Map;
      expect((body['data'] as Map)['options'],
          [
            {'key': kHcFinishInRelative, 'value': 16800, 'unit': 'seconds'}
          ]);
      expect(
          hcProgramLength(const HcProgram('p', {kHcEstimatedTotalProgramTime: 600})),
          const Duration(minutes: 10));
      expect(hcProgramLength(const HcProgram('p')), isNull);
    });

    test('D13: "Opnieuw lezen" skips the last read once it is 15 s old',
        () async {
      await _linked();
      fake.on('GET /api/homeappliances/$_washer/status',
          [_json(_status('Ready'))]);
      const x = HcAppliance(haId: _washer, type: HcType.washer);
      await service().read(x);
      now = now.add(const Duration(seconds: 10));
      await service().read(x, force: true);
      expect(fake.of('GET', '/api/homeappliances/$_washer/status'),
          hasLength(1));
      now = now.add(const Duration(seconds: 10));
      await service().read(x);
      expect(fake.of('GET', '/api/homeappliances/$_washer/status'),
          hasLength(1));
      await service().read(x, force: true);
      expect(fake.of('GET', '/api/homeappliances/$_washer/status'),
          hasLength(2));
    });

    test('Group T (v4): after the clock was set back the state is read again',
        () async {
      await _linked();
      fake.on('GET /api/homeappliances/$_washer/status',
          [_json(_status('Ready')), _json(_status('Run'))]);
      const x = HcAppliance(haId: _washer, type: HcType.washer);
      await service().read(x);
      // The phone's clock goes back an hour: the kept state lies ahead.
      now = now.subtract(const Duration(hours: 1));
      await service().read(x);
      expect(fake.of('GET', '/api/homeappliances/$_washer/status'),
          hasLength(2));
    });

    test('D3, D4, D11: the outcome in words, never a raw state', () {
      final t = _t0.add(const Duration(hours: 3));
      String text(HcSetResult r, {DateTime? target}) => hcSetText(r,
          setsEnd: true,
          sentUtc: _t0,
          targetUtc: target ?? t,
          adviceUtc: t);
      expect(
          text(HcSetResult(
              state: 'DelayedStart', seconds: t.difference(_t0).inSeconds)),
          [S.hcGelukt, S.hcStaatWacht].join(S.zinTussen));
      expect(text(const HcSetResult(state: 'Run')),
          [S.hcGelukt, S.hcStaatDraait].join(S.zinTussen));
      expect(text(const HcSetResult(state: 'Ready', seconds: 60)),
          S.hcGeenStarttijd);
      final other = text(const HcSetResult(state: 'Mystery'));
      expect(other, S.hcGelukt);
      expect(other, isNot(contains('Mystery')));
      // Clamped by the API to 24 h: the machine's own end, against the advice.
      final far = _t0.add(const Duration(hours: 30));
      final clamped = hcSetText(
          const HcSetResult(state: 'DelayedStart', seconds: 86400),
          setsEnd: true,
          sentUtc: _t0,
          targetUtc: far,
          adviceUtc: far);
      final end = _t0.add(const Duration(seconds: 86400));
      expect(clamped, contains(S.hcKlaarOm(clockAt(end))));
      expect(clamped, contains(hcCompareText(end, far)));
      expect(hcFailureText(const HcError(400, '  ')), S.hcNietBereikbaar);
      expect(hcFailureText(const HcError(400, 'x')), S.hcFout('x'));
    });

    testWidgets('D12: a linked panel whose read fails says so, with '
        '"Opnieuw lezen" and the way to link again', (t) async {
      await t.runAsync(() => _linked(
          expires: DateTime.now().toUtc().add(const Duration(minutes: 5))));
      fake.on('POST /security/oauth/token', [
        _json({'error': 'invalid_grant'}, 400)
      ]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client, clientId: 'test-client', baseUrl: _base);
      var relink = 0;
      final ready = utcNow().add(const Duration(hours: 4));
      await t.runAsync(() async {
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
          child: HomeConnectPanel(
              applianceId: 'wasmachine',
              config: const HomeConnectConfig(appliances: [
                HcAppliance(haId: _washer, type: HcType.washer)
              ]),
              adviceStartUtc: ready.subtract(const Duration(hours: 2)),
              adviceReadyUtc: ready,
              onRelink: () => relink++),
        ))));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hc_paneel')), findsOneWidget);
      expect(find.textContaining(S.hcOpnieuwKoppelen, findRichText: true),
          findsOneWidget);
      expect(find.byKey(const ValueKey('hc_vernieuw')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('hc_opnieuw_koppelen')));
      expect(relink, 1);
    });

    testWidgets('a login page on another domain is copied, never opened',
        (t) async {
      useLanguage(AppLanguage.nl);
      final opened = <String>[];
      final before = openLinkForTest;
      addTearDown(() => openLinkForTest = before);
      openLinkForTest = (u) async {
        opened.add(u);
        return true;
      };
      final copied = <String>[];
      t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      fake.on('POST /security/oauth/device_authorization', [
        _json({
          'device_code': 'DEV',
          'user_code': 'AB-12',
          'verification_uri': 'https://verify.example/device',
          'verification_uri_complete':
              'https://verify.example/device?user_code=AB-12',
          'interval': 1,
        })
      ]);
      fake.on('POST /security/oauth/token', [
        _json({'error': 'authorization_pending'}, 400),
      ]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client,
          clientId: 'test-client',
          baseUrl: _base,
          wait: (_) => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pumpWidget(MaterialApp(
          home: HomeConnectScreen(s: _settings(), edit: (f) => f())));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('hc_koppel')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pump();
      // The code is on the screen and the login goes on; the address was
      // not handed to the browser.
      expect(find.byKey(const ValueKey('hc_code')), findsOneWidget);
      expect(opened, isEmpty);
      expect(copied, ['https://verify.example/device?user_code=AB-12']);
      expect(find.text(S.linkNietOpen), findsOneWidget);
      // The button on the screen follows the same rule.
      await t.tap(find.byKey(const ValueKey('hc_open')));
      await t.pump();
      expect(opened, isEmpty);
      expect(copied, hasLength(2));
      await t.tap(find.byKey(const ValueKey('hc_stop')));
      await t.pump();
    });

    testWidgets('D15, D21: the login can be stopped; the code is read one '
        'character at a time', (t) async {
      final before = openLinkForTest;
      addTearDown(() => openLinkForTest = before);
      openLinkForTest = (u) async => true;
      fake.on('POST /security/oauth/device_authorization', [
        _json({
          'device_code': 'DEV',
          'user_code': 'AB-12',
          'verification_uri': 'https://verify.home-connect.com/device',
          'interval': 1,
        })
      ]);
      fake.on('POST /security/oauth/token', [
        _json({'error': 'authorization_pending'}, 400),
      ]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client,
          clientId: 'test-client',
          baseUrl: _base,
          wait: (_) => Future<void>.delayed(const Duration(milliseconds: 20)));
      final handle = t.ensureSemantics();
      await t.pumpWidget(MaterialApp(
          home: HomeConnectScreen(s: _settings(), edit: (f) => f())));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.runAsync(() async {
        await t.tap(find.byKey(const ValueKey('hc_koppel')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pump();
      expect(find.byKey(const ValueKey('hc_code')), findsOneWidget);
      expect(find.bySemanticsLabel('A, B, -, 1, 2'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('hc_stop')));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
      expect(find.byKey(const ValueKey('hc_code')), findsNothing);
      final polls = fake.of('POST', '/security/oauth/token').length;
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      expect(fake.of('POST', '/security/oauth/token').length, polls);
      expect(find.byKey(const ValueKey('hc_koppel')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('D16, D19: machines the app does not have yet are named; the '
        'unlink question has its own title and keeps the grant at Home '
        'Connect', (t) async {
      await t.runAsync(() => _linked(
          expires: DateTime.now().toUtc().add(const Duration(hours: 20))));
      fake.on('GET /api/homeappliances', [_json(_appliances())]);
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client, clientId: 'test-client', baseUrl: _base);
      final s = _settings()..applianceIds = {};
      await t.pumpWidget(
          MaterialApp(home: HomeConnectScreen(s: s, edit: (f) => f())));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('hc_geen')), findsNothing);
      expect(
          find.text(S.hcVoegEerstToe(S.joinNames(
              [S.applianceName('wasmachine'), S.applianceName('vaatwasser')])),
              findRichText: true),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('hc_ontkoppel')));
      await t.pumpAndSettle();
      expect(find.text(S.hcOntkoppelTitel), findsOneWidget);
      expect(S.hcOntkoppelVraag, contains('Home Connect bestaan tot je die daar intrekt'));
    });

    testWidgets('D17, D18: a locked phone store is named as such, with a '
        'retry', (t) async {
      makeHomeConnectService = () => HomeConnectService(
          client: fake.client,
          clientId: 'test-client',
          baseUrl: _base,
          store: _LockedStore());
      await t.pumpWidget(MaterialApp(
          home: HomeConnectScreen(s: _settings(), edit: (f) => f())));
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text(S.hcOpslagSlot), findsOneWidget);
      expect(find.text(S.hcNietBereikbaar), findsNothing);
      expect(find.byKey(const ValueKey('hc_opnieuw')), findsOneWidget);
      expect(find.byKey(const ValueKey('hc_laden')), findsNothing);
    });
  });
}
