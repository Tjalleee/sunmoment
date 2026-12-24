// CFOS (20 December 2026): the keys of cFos's own HTTP API pages
// (cfos-emobility.de …/http-api.htm and …/http-api-status.htm).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/cfos.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// [P] the page's own (shortened) wallbox entry, plus documented keys.
final _info = {
  'params': {'grid_pwr': 1200},
  'devices': [
    {
      'dev_type': 'evse_powerbrain',
      'dev_id': 'E1',
      'state': 3,
      'power_w': 11040,
      'is_evse': true,
      'ta_en': 5300,
      'total_energy': 9e6,
    },
    {
      'dev_type': 'evse_powerbrain',
      'dev_id': 'E2',
      'state': 2,
      'power_w': 0,
      'is_evse': true,
      'ta_en': -1,
    },
    {
      'dev_type': 'meter_powerbrain',
      'dev_id': 'M1',
      'power_w': 4500,
      'is_evse': false,
    },
  ],
};

void main() {
  test('the wallboxes power_w summed; meters left out', () {
    final r = CfosReader.parse(_info, _at);
    expect(r.evChargeW, 11040);
    expect(r.source, 'cFos');
    expect(r.gridW, isNull);
  });

  test('the page example without is_evse: dev_type evse_*', () {
    expect(
      CfosReader.parse({
        'devices': [
          {
            'dev_type': 'evse_powerbrain',
            'dev_id': 'E1',
            'state': 3,
            'power_w': 11040,
          },
        ],
      }, _at).evChargeW,
      11040,
    );
  });

  test('no wallbox, offline or nonsense: no reading', () {
    for (final bad in [
      <String, Object?>{},
      {'devices': 'x'},
      {
        'devices': [
          {'dev_type': 'meter_x', 'is_evse': false, 'power_w': 10},
        ],
      },
      {
        'devices': [
          {'dev_type': 'evse_powerbrain', 'state': 6, 'power_w': 100},
        ],
      },
      {
        'devices': [
          {'dev_type': 'evse_powerbrain', 'state': 3, 'power_w': 500000},
        ],
      },
    ]) {
      expect(
        () => CfosReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('state: any car / any charging; ta_en -1 is no session', () {
    expect(CfosReader.parseState(_info), (
      carConnected: true,
      charging: true,
      sessionWh: 5300.0,
    ));
    Map one(int st) => {
      'devices': [
        {'dev_type': 'evse_powerbrain', 'state': st, 'power_w': 0},
      ],
    };
    expect(CfosReader.parseState(one(1)), (
      carConnected: false,
      charging: false,
      sessionWh: null,
    ));
    expect(CfosReader.parseState(one(2)).charging, isFalse);
    expect(CfosReader.parseState(one(4)).charging, isTrue);
    for (final st in [5, 6, 7]) {
      final s = CfosReader.parseState(one(st));
      expect((s.carConnected, s.charging), (null, null), reason: '$st');
    }
  });

  test(
    'read(): GET /cnf?cmd=get_dev_info with BasicAuth; 401 is apiOff',
    () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri}');
        final ok =
            rq.headers.value('authorization') ==
            'Basic ${base64.encode(utf8.encode('admin:own'))}';
        rq.response.statusCode = ok ? 200 : 401;
        rq.response.write(jsonEncode(_info));
        await rq.response.close();
      });
      final r = CfosReader('127.0.0.1', port: server.port, password: 'own');
      expect((await r.read()).evChargeW, 11040);
      expect(asked, ['GET /cnf?cmd=get_dev_info']);
      expect(r.lastState?.carConnected, isTrue);
      await expectLater(
        CfosReader('127.0.0.1', port: server.port).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      // Verbeteringen B7: a login sent and refused is the login.
      await expectLater(
        CfosReader('127.0.0.1', port: server.port, password: 'bad').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.expired,
          ),
        ),
      );
    },
  );
}
