// HOME ASSISTANT (20 December 2026): the household's own Home Assistant,
// read only over its WebSocket API, with the message shapes of Home
// Assistant's docs (contributors.home-assistant.io/core/internals/
// websocket-api/, rest-api/) and source (energy/data.py,
// websocket_api/auth.py, messages.py). See readers/home_assistant.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/home_assistant.dart';

final _at = DateTime.utc(2026, 12, 20, 12);
const _token = 'ABCDEFGH';

Map<String, Object?> _state(String id, Object? state, [String? unit]) => {
  'entity_id': id,
  'state': state,
  'last_changed': '2026-10-10T21:43:29.204838+00:00',
  'last_updated': '2026-10-10T21:43:29.204838+00:00',
  'attributes': {'unit_of_measurement': ?unit},
};

/// EnergyPreferences (energy/data.py), as energy/get_prefs answers it.
final _prefs = {
  'energy_sources': [
    {
      'type': 'grid',
      'stat_energy_from': 'sensor.p1_import',
      'stat_energy_to': 'sensor.p1_export',
      'stat_cost': null,
      'entity_energy_price': null,
      'number_energy_price': null,
      'stat_compensation': null,
      'entity_energy_price_export': null,
      'number_energy_price_export': null,
      'stat_rate': 'sensor.p1_power',
      'power_config': {'stat_rate': 'sensor.p1_power'},
    },
    {
      'type': 'solar',
      'stat_energy_from': 'sensor.pv_energy',
      'stat_rate': 'sensor.pv_power',
      'config_entry_solar_forecast': null,
    },
    {
      'type': 'battery',
      'stat_energy_from': 'sensor.bat_out',
      'stat_energy_to': 'sensor.bat_in',
      'stat_rate': 'sensor.bat_power',
      'power_config': {'stat_rate_inverted': 'sensor.bat_raw'},
      'stat_soc': 'sensor.bat_soc',
      'capacity': 10.0,
    },
    {
      'type': 'gas',
      'stat_energy_from': 'sensor.gas',
      'stat_rate': 'sensor.gas_flow',
    },
  ],
  'device_consumption': [
    {
      'stat_consumption': 'sensor.washer_energy',
      'stat_rate': 'sensor.washer_power',
    },
  ],
};

final _states = [
  {
    'entity_id': 'sun.sun',
    'state': 'below_horizon',
    'last_changed': '2026-10-10T21:43:29.204838+00:00',
    'last_updated': '2026-10-10T21:43:29.204838+00:00',
    'attributes': {'friendly_name': 'Sun'},
  },
  _state('sensor.p1_power', '-1.25', 'kW'),
  _state('sensor.pv_power', '2100', 'W'),
  _state('sensor.bat_power', '-500', 'W'),
  _state('sensor.bat_soc', '64.5', '%'),
  _state('sensor.gas_flow', '1.2', 'm³/h'),
  _state('sensor.washer_power', '300', 'W'),
];

/// A fake Home Assistant on loopback: the docs' auth flow, then answers by
/// "type". Records what the client sent.
class _FakeHa {
  late HttpServer server;
  final sent = <Map>[];
  final rest = <String>[];
  Object? prefs;
  bool prefsMissing = false;
  Object? states;
  String? statesRaw;
  bool badToken = false;
  String hello = '{"type": "auth_required", "ha_version": "2026.10.0"}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((rq) async {
      // Verbeteringen B23: one entity's state over REST.
      if (rq.uri.path.startsWith('/api/states/')) {
        final id = rq.uri.path.substring('/api/states/'.length);
        rest.add(id);
        final st = states is List
            ? (states as List).cast<Map>().where((m) => m['entity_id'] == id)
            : const <Map>[];
        if (rq.headers.value('authorization') != 'Bearer $_token') {
          rq.response.statusCode = 401;
        } else if (st.isEmpty) {
          rq.response.statusCode = 404;
        } else {
          rq.response.write(jsonEncode(st.first));
        }
        await rq.response.close();
        return;
      }
      if (rq.uri.path != '/api/websocket') {
        rq.response.statusCode = 404;
        await rq.response.close();
        return;
      }
      final ws = await WebSocketTransformer.upgrade(rq);
      ws.add(hello);
      ws.listen((data) async {
        final m = jsonDecode(data as String) as Map;
        sent.add(m);
        if (m['type'] == 'auth') {
          if (badToken || m['access_token'] != _token) {
            ws.add(
              jsonEncode({
                'type': 'auth_invalid',
                'message': 'Invalid password',
              }),
            );
            await ws.close();
          } else {
            ws.add(jsonEncode({'type': 'auth_ok', 'ha_version': '2026.10.0'}));
          }
        } else if (m['type'] == 'energy/get_prefs') {
          ws.add(
            jsonEncode(
              prefsMissing
                  ? {
                      'id': m['id'],
                      'type': 'result',
                      'success': false,
                      'error': {'code': 'not_found', 'message': 'No prefs'},
                    }
                  : {
                      'id': m['id'],
                      'type': 'result',
                      'success': true,
                      'result': prefs,
                    },
            ),
          );
        } else if (m['type'] == 'get_states') {
          ws.add(
            statesRaw ??
                jsonEncode({
                  'id': m['id'],
                  'type': 'result',
                  'success': true,
                  'result': states,
                }),
          );
        }
      });
    });
  }

  int get port => server.port;
}

Future<_FakeHa> _fake() async {
  HomeAssistantReader.resetKnown();
  debugAllowLoopback = true;
  addTearDown(() => debugAllowLoopback = false);
  final f = _FakeHa()
    ..prefs = _prefs
    ..states = _states;
  await f.start();
  addTearDown(() => f.server.close(force: true));
  return f;
}

Future<DeviceFault> _fault(Future<Object?> Function() f) async {
  try {
    await f();
  } on DeviceException catch (e) {
    expect(e.toString(), isNot(contains(_token)));
    return e.fault;
  }
  fail('no DeviceException');
}

void main() {
  group('parse [P] energy/data.py', () {
    test('grid kW → W (+ from grid), solar, battery + discharging, SoC', () {
      final r = HomeAssistantReader.parse(_prefs, _states, _at);
      expect(r.source, 'Home Assistant');
      expect(r.at, _at);
      expect(r.gridW, -1250);
      expect(r.pvW, 2100);
      expect(r.batteryW, -500);
      expect(r.batterySocPct, 64.5);
      expect(r.batteryWh, 10000);
      expect(r.evChargeW, isNull);
    });

    test('the legacy grid shape "power": [{"stat_rate"}] is read', () {
      final legacy = {
        'energy_sources': [
          {
            'type': 'grid',
            'flow_from': [],
            'flow_to': [],
            'power': [
              {'stat_rate': 'sensor.p1_power'},
            ],
          },
        ],
        'device_consumption': [],
      };
      final r = HomeAssistantReader.parse(legacy, _states, _at);
      expect(r.gridW, -1250);
      expect(r.pvW, isNull);
      expect(HomeAssistantReader.sensorsFrom(legacy), HaSensorsFrom.energy);
    });

    test('two grid connections and two solar sources are summed', () {
      final p = {
        'energy_sources': [
          {'type': 'grid', 'stat_rate': 'sensor.g1'},
          {'type': 'grid', 'stat_rate': 'sensor.g2'},
          {'type': 'solar', 'stat_rate': 'sensor.s1'},
          {'type': 'solar', 'stat_rate': 'sensor.s2'},
        ],
      };
      final st = [
        _state('sensor.g1', '200', 'W'),
        _state('sensor.g2', '0.1', 'kW'),
        _state('sensor.s1', '1000', 'W'),
        _state('sensor.s2', '0.5', 'kW'),
      ];
      final r = HomeAssistantReader.parse(p, st, _at);
      expect(r.gridW, 300);
      expect(r.pvW, 1500);
      // One of them unavailable: no sum (a part would look like the whole).
      st[1] = _state('sensor.g2', 'unavailable', 'kW');
      expect(HomeAssistantReader.parse(p, st, _at).gridW, isNull);
    });

    test(
      'two batteries: SoC weighted by capacity; without capacity a list',
      () {
        Map prefs(double? c1, double? c2) => {
          'energy_sources': [
            {
              'type': 'battery',
              'stat_rate': 'sensor.b1',
              'stat_soc': 'sensor.s1',
              'capacity': ?c1,
            },
            {
              'type': 'battery',
              'stat_rate': 'sensor.b2',
              'stat_soc': 'sensor.s2',
              'capacity': ?c2,
            },
          ],
        };
        final st = [
          _state('sensor.b1', '100', 'W'),
          _state('sensor.b2', '-300', 'W'),
          _state('sensor.s1', '20', '%'),
          _state('sensor.s2', '80', '%'),
        ];
        final w = HomeAssistantReader.parse(prefs(5, 15), st, _at);
        expect(w.batteryW, -200);
        expect(w.batterySocPct, 65);
        expect(w.batteryWh, 20000);
        final l = HomeAssistantReader.parse(prefs(5, null), st, _at);
        expect(l.batterySocPct, isNull);
        expect(l.batterySocs, [20, 80]);
        expect(l.batteryWh, isNull);
      },
    );

    test('unavailable, unknown, a wrong unit or garbage is no value', () {
      for (final bad in [
        _state('sensor.p1_power', 'unavailable', 'kW'),
        _state('sensor.p1_power', 'unknown', 'W'),
        _state('sensor.p1_power', '12', 'Wh'),
        _state('sensor.p1_power', '12'),
        _state('sensor.p1_power', 'NaN', 'W'),
        _state('sensor.p1_power', 'Infinity', 'W'),
        _state('sensor.p1_power', '250000', 'W'),
        _state('sensor.p1_power', null, 'W'),
        {'entity_id': 'sensor.p1_power', 'state': '5', 'attributes': 'x'},
      ]) {
        final st = [
          ..._states.where((s) => s['entity_id'] != 'sensor.p1_power'),
          bad,
        ];
        expect(
          HomeAssistantReader.parse(_prefs, st, _at).gridW,
          isNull,
          reason: '$bad',
        );
      }
      final soc = [
        ..._states.where((s) => s['entity_id'] != 'sensor.bat_soc'),
        _state('sensor.bat_soc', '101', '%'),
      ];
      expect(HomeAssistantReader.parse(_prefs, soc, _at).batterySocPct, isNull);
      final socW = [
        ..._states.where((s) => s['entity_id'] != 'sensor.bat_soc'),
        _state('sensor.bat_soc', '50', 'W'),
      ];
      expect(
        HomeAssistantReader.parse(_prefs, socW, _at).batterySocPct,
        isNull,
      );
    });

    test('panels below zero at night are 0', () {
      final st = [_state('sensor.pv_power', '-3', 'W')];
      final p = {
        'energy_sources': [
          {'type': 'solar', 'stat_rate': 'sensor.pv_power'},
        ],
      };
      expect(HomeAssistantReader.parse(p, st, _at).pvW, 0);
    });

    test(
      'no prefs: the explicit entity ids; + from the grid, flip turns it',
      () {
        final st = [
          _state('sensor.my_grid', '400', 'W'),
          _state('sensor.my_bat', '0.2', 'kW'),
          _state('sensor.my_soc', '50', '%'),
        ];
        final r = HomeAssistantReader.parse(
          null,
          st,
          _at,
          gridEntity: 'sensor.my_grid',
          batteryPowerEntity: 'sensor.my_bat',
          batterySocEntity: 'sensor.my_soc',
        );
        expect(r.gridW, 400);
        expect(r.batteryW, 200);
        expect(r.batterySocPct, 50);
        final f = HomeAssistantReader.parse(
          null,
          st,
          _at,
          gridEntity: 'sensor.my_grid',
          batteryPowerEntity: 'sensor.my_bat',
          flip: true,
          flipBattery: true,
        );
        expect(f.gridW, -400);
        expect(f.batteryW, -200);
        expect(
          HomeAssistantReader.sensorsFrom(null, gridEntity: 'sensor.my_grid'),
          HaSensorsFrom.entities,
        );
      },
    );

    test('an explicit id wins over the dashboard for that value only', () {
      final st = [..._states, _state('sensor.other_grid', '700', 'W')];
      final r = HomeAssistantReader.parse(
        _prefs,
        st,
        _at,
        gridEntity: 'sensor.other_grid',
        flip: true,
      );
      expect(r.gridW, -700);
      expect(r.pvW, 2100);
      // The dashboard's sign is documented: flip only turns named sensors.
      expect(
        HomeAssistantReader.parse(_prefs, _states, _at, flip: true).gridW,
        -1250,
      );
    });

    test(
      'nothing to read: no power sensors; sensors without values: no values',
      () {
        for (final p in [
          null,
          'x',
          {'energy_sources': []},
          {
            'energy_sources': [
              {'type': 'grid', 'stat_energy_from': 'sensor.p1_import'},
            ],
          },
          // External statistics have no state.
          {
            'energy_sources': [
              {'type': 'grid', 'stat_rate': 'tibber:power'},
            ],
          },
          {
            'energy_sources': [
              {'type': 'gas', 'stat_rate': 'sensor.gas_flow'},
            ],
          },
        ]) {
          expect(
            () => HomeAssistantReader.parse(p, _states, _at),
            throwsA(
              isA<DeviceException>()
                  .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)
                  .having((e) => e.detail, 'detail', 'no power sensors'),
            ),
            reason: '$p',
          );
        }
        expect(
          () => HomeAssistantReader.parse(
            null,
            _states,
            _at,
            gridEntity: 'not an id',
          ),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.detail,
              'detail',
              'no power sensors',
            ),
          ),
        );
        expect(
          () => HomeAssistantReader.parse(_prefs, [], _at),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.detail,
              'detail',
              'no values',
            ),
          ),
        );
      },
    );
  });

  group('read over the WebSocket (fake Home Assistant on loopback)', () {
    test(
      'auth, energy/get_prefs, get_states; ids count up; nothing else sent',
      () async {
        final f = await _fake();
        final reader = HomeAssistantReader(
          '127.0.0.1',
          token: _token,
          port: f.port,
        );
        final r = await reader.read();
        expect(r.gridW, -1250);
        expect(r.pvW, 2100);
        expect(r.batteryW, -500);
        expect(r.batterySocPct, 64.5);
        expect(f.sent, [
          {'type': 'auth', 'access_token': _token},
          {'id': 1, 'type': 'energy/get_prefs'},
          {'id': 2, 'type': 'get_states'},
        ]);
        expect(reader.info, {'version': '2026.10.0', 'sensors': 'energy'});
        expect(reader.toString(), isNot(contains(_token)));
      },
    );

    test('B23: the next rounds read only the sensors over REST', () async {
      final f = await _fake();
      HomeAssistantReader reader() =>
          HomeAssistantReader('127.0.0.1', token: _token, port: f.port);
      await reader().read();
      expect(f.sent, hasLength(3));
      final r2 = reader();
      final r = await r2.read();
      expect(r.gridW, -1250);
      expect(r.pvW, 2100);
      expect(r.batteryW, -500);
      expect(r.batterySocPct, 64.5);
      expect(f.sent, hasLength(3), reason: 'no WebSocket round');
      expect(f.rest, isNotEmpty);
      expect(f.rest, isNot(contains('sensor.washer_power')));
      expect(r2.info['sensors'], 'energy');
      // A sensor that is gone (404): the full round again.
      f.states = [
        for (final m in (f.states as List).cast<Map>())
          if (m['entity_id'] != f.rest.first) m,
      ];
      try {
        await reader().read();
      } on DeviceException {
        // a part may be missing now; what matters is the full round
      }
      expect(f.sent.length, greaterThan(3));
    });

    test('"No prefs": the explicit ids are used', () async {
      final f = await _fake();
      f
        ..prefsMissing = true
        ..states = [_state('sensor.my_grid', '-0.8', 'kW')];
      final reader = HomeAssistantReader(
        '127.0.0.1',
        token: _token,
        port: f.port,
        gridEntity: 'sensor.my_grid',
      );
      expect((await reader.read()).gridW, -800);
      expect(reader.info['sensors'], 'entities');
    });

    test('"No prefs" and no explicit ids: no power sensors', () async {
      final f = await _fake();
      f.prefsMissing = true;
      final reader = HomeAssistantReader(
        '127.0.0.1',
        token: _token,
        port: f.port,
      );
      expect(await _fault(reader.read), DeviceFault.unknownAnswer);
    });

    test(
      'auth_invalid: expired (as HomeWizard v2); the token is not in it',
      () async {
        final f = await _fake();
        f.badToken = true;
        expect(
          await _fault(
            HomeAssistantReader('127.0.0.1', token: _token, port: f.port).read,
          ),
          DeviceFault.expired,
        );
        expect(f.sent.length, 1);
        expect(
          await _fault(
            HomeAssistantReader('127.0.0.1', token: '  ', port: f.port).read,
          ),
          DeviceFault.expired,
        );
      },
    );

    test(
      'not Home Assistant, garbage or a failed get_states: unknownAnswer',
      () async {
        final f = await _fake();
        for (final h in ['{"type": "hello"}', 'null', '{"x":', '[]']) {
          f.hello = h;
          expect(
            await _fault(
              HomeAssistantReader(
                '127.0.0.1',
                token: _token,
                port: f.port,
              ).read,
            ),
            DeviceFault.unknownAnswer,
            reason: h,
          );
        }
        f.hello = '{"type": "auth_required", "ha_version": "2026.10.0"}';
        f.statesRaw =
            '{"id": 2, "type": "result", "success": false, '
            '"error": {"code": "unknown_error", "message": "x"}}';
        expect(
          await _fault(
            HomeAssistantReader('127.0.0.1', token: _token, port: f.port).read,
          ),
          DeviceFault.unknownAnswer,
        );
      },
    );

    test('an answer above 2 MB is refused (bounded read)', () async {
      final f = await _fake();
      final big = List.generate(30000, (i) => _state('sensor.s$i', '$i', 'W'));
      f.states = [..._states, ...big];
      final size = jsonEncode(f.states).length;
      expect(size, greaterThan(kHaMaxBytes));
      expect(
        await _fault(
          HomeAssistantReader('127.0.0.1', token: _token, port: f.port).read,
        ),
        DeviceFault.unknownAnswer,
      );
      // A large house under the cap still reads.
      f.states = [..._states, ...big.take(5000)];
      expect(jsonEncode(f.states).length, lessThan(kHaMaxBytes));
      expect(
        (await HomeAssistantReader(
          '127.0.0.1',
          token: _token,
          port: f.port,
        ).read()).gridW,
        -1250,
      );
    });

    test('a public address is refused before anything is sent', () async {
      expect(
        await _fault(HomeAssistantReader('8.8.8.8', token: _token).read),
        DeviceFault.notPrivate,
      );
      expect(
        await _fault(
          HomeAssistantReader('homeassistant.example.com', token: _token).read,
        ),
        DeviceFault.notPrivate,
      );
    });

    test('nobody listening: refused or unreachable', () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      expect(
        await _fault(
          HomeAssistantReader('127.0.0.1', token: _token, port: port).read,
        ),
        anyOf(DeviceFault.refused, DeviceFault.unreachable),
      );
    });

    test('a server that never answers: unreachable after the wait', () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((rq) async {
        final ws = await WebSocketTransformer.upgrade(rq);
        ws.listen((_) {});
      });
      final sw = Stopwatch()..start();
      expect(
        await _fault(
          HomeAssistantReader(
            '127.0.0.1',
            token: _token,
            port: server.port,
          ).read,
        ),
        DeviceFault.unreachable,
      );
      expect(sw.elapsed, lessThan(kHaWait + const Duration(seconds: 3)));
    }, timeout: const Timeout(Duration(seconds: 20)));
  });
}
