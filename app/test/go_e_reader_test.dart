// GO-E (20 December 2026): the keys of go-e's own API v2 key table
// (github.com/goecharger/go-eCharger-API-v2, API_KEYS_FIRMWARE/
// apikeys-en.md). The docs show the status answer only as a screenshot,
// so the bodies here are built from the key table.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/go_e.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// U L1 L2 L3 N, I L1 L2 L3, P L1 L2 L3 N Total, pf L1 L2 L3 N
List<num> _nrg(num total) => [
  230,
  231,
  229,
  0,
  16,
  16,
  16,
  3680,
  3700,
  3660,
  0,
  total,
  99,
  99,
  99,
  0,
];

void main() {
  test('nrg[11] (P Total) is evChargeW', () {
    final r = GoEReader.parse({
      'car': 2,
      'nrg': _nrg(11040),
      'wh': 5300.5,
    }, _at);
    expect(r.evChargeW, 11040);
    expect(r.source, 'go-e');
    expect(r.gridW, isNull);
  });

  test('missing, short, negative or absurd nrg: no reading', () {
    for (final bad in [
      <String, Object?>{'car': 1},
      {
        'nrg': [230, 230],
      },
      {'nrg': _nrg(-200)},
      {'nrg': _nrg(150000)},
      {'nrg': 'x'},
    ]) {
      expect(
        () => GoEReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('car: 1 idle, 2 charging, 3 wait car, 4 complete, 0/5/null unknown', () {
    (bool?, bool?) s(Object? car) {
      final x = GoEReader.parseState({'car': car});
      return (x.carConnected, x.charging);
    }

    expect(s(1), (false, false));
    expect(s(2), (true, true));
    expect(s(3), (true, false));
    expect(s(4), (true, false));
    expect(s(0), (null, null));
    expect(s(5), (null, null));
    expect(s(null), (null, null));
    expect(GoEReader.parseState({'wh': 5300.5}).sessionWh, 5300.5);
    expect(GoEReader.parseState({'wh': -1}).sessionWh, isNull);
  });

  test(
    'read(): one filtered GET, commas as the docs write them; 401 apiOff',
    () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var status = 200;
      server.listen((rq) async {
        asked.add(
          '${rq.method} ${rq.requestedUri.path}?${rq.requestedUri.query}',
        );
        rq.response.statusCode = status;
        rq.response.write(
          jsonEncode({'car': 4, 'nrg': _nrg(0), 'wh': 12000, 'eto': 999999}),
        );
        await rq.response.close();
      });
      final r = GoEReader('127.0.0.1', port: server.port);
      expect((await r.read()).evChargeW, 0);
      expect(asked, ['GET /api/status?filter=car,nrg,wh,eto']);
      expect(r.lastState, (
        carConnected: true,
        charging: false,
        sessionWh: 12000.0,
      ));
      status = 401;
      await expectLater(
        r.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
    },
  );
}
