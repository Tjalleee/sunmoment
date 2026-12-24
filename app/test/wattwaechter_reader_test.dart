// WATTWAECHTER (20 December 2026): the maker's REST API page, OpenAPI and
// its own example of /api/v1/history/latest (docs.wattwaechter.com, the
// OpenDTU page); read only; see readers/wattwaechter.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/wattwaechter.dart';

// The maker's example has timestamp 1791403049 (7 Oct 2026, 19:57 UTC).
final _at = DateTime.utc(2026, 10, 7, 19, 58);

// Verbatim from the maker's page.
const _example = '''{
  "timestamp": 1791403049,
  "datetime": "2026-10-07T21:57:29",
  "telegram": "full",
  "1.8.0": { "value": 12345.678, "unit": "kWh", "name": "Import" },
  "2.8.0": { "value": 42.123, "unit": "kWh", "name": "Export" },
  "16.7.0": { "value": -812.400, "unit": "W", "name": "Power" }
}''';

Map _ex() => jsonDecode(_example) as Map;

void main() {
  group('WattWächter [P]', () {
    test('the maker\'s example: 16.7.0 = −812.4 W, fed in', () {
      final r = WattwaechterReader.parse(_ex(), _at);
      expect(r.gridW, closeTo(-812.4, 1e-9));
      expect(r.source, 'WattWächter');
      // Verbeteringen B12: the telegram's own time.
      expect(r.at, DateTime.fromMillisecondsSinceEpoch(1791403049000, isUtc: true));
      expect(kWattwaechterMdns, '_wattwaechter._tcp');
    });

    test('kW and a number as text', () {
      final j = _ex()..['16.7.0'] = {'value': '1.5', 'unit': 'kW'};
      expect(WattwaechterReader.parse(j, _at).gridW, 1500);
    });

    test(
      'old value, no 16.7.0 (meter PIN), odd unit or absurd: no reading',
      () {
        final old = _ex();
        expect(
          () => WattwaechterReader.parse(
            old,
            _at.add(const Duration(minutes: 20)),
          ),
          throwsA(isA<DeviceException>()),
        );
        for (final bad in <Map>[
          _ex()..remove('16.7.0'),
          _ex()..['16.7.0'] = {'value': -812.4},
          _ex()..['16.7.0'] = {'value': -812.4, 'unit': 'kWh'},
          _ex()..['16.7.0'] = {'value': 'x', 'unit': 'W'},
          _ex()..['16.7.0'] = {'value': 250000, 'unit': 'W'},
          _ex()..['16.7.0'] = 5,
        ]) {
          expect(
            () => WattwaechterReader.parse(bad, _at),
            throwsA(isA<DeviceException>()),
            reason: '$bad',
          );
        }
        // An unset device clock is not "old".
        expect(
          WattwaechterReader.parse(_ex()..['timestamp'] = 100, _at).gridW,
          closeTo(-812.4, 1e-9),
        );
      },
    );

    test('read(): no token by default; READ token as X-Api-Token', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      String? need;
      var empty = false;
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri} ${rq.headers.value('x-api-token')}');
        if (rq.uri.path != '/api/v1/history/latest') {
          rq.response.statusCode = 404;
        } else if (need != null && rq.headers.value('x-api-token') != need) {
          rq.response.statusCode = 401;
          rq.response.write('{"error":"message"}');
        } else if (empty) {
          rq.response.statusCode = 204;
        } else {
          rq.response.write(_example);
        }
        await rq.response.close();
      });
      final open = WattwaechterReader(
        '127.0.0.1',
        port: server.port,
        now: () => _at,
      );
      expect((await open.read()).gridW, closeTo(-812.4, 1e-9));
      expect(asked, ['GET /api/v1/history/latest null']);
      need = 'r3ad';
      await expectLater(
        open.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      final withToken = WattwaechterReader(
        '127.0.0.1',
        port: server.port,
        token: 'r3ad',
        now: () => _at,
      );
      expect((await withToken.read()).gridW, closeTo(-812.4, 1e-9));
      final wrong = WattwaechterReader(
        '127.0.0.1',
        port: server.port,
        token: 'old',
        now: () => _at,
      );
      await expectLater(
        wrong.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.expired,
          ),
        ),
      );
      empty = true;
      await expectLater(withToken.read(), throwsA(isA<DeviceException>()));
    });
  });
}
