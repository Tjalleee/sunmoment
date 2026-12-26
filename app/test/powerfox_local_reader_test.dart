// POWERFOX-LOCAL (20 December 2026): the maker's PDF "Dokumentation Lokale
// Schnittstelle poweropti, Ver. 1.01" with its own example answer; read
// only; see readers/powerfox_local.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/powerfox_local.dart';

// Five seconds after the example's own time (1757053304).
final _at = DateTime.utc(2025, 9, 5, 6, 21, 49);

// Verbatim from the maker's PDF.
const _example =
    '{"timestamp": 1757053304, "values": [ '
    '{"obis":"1.7.0","value":228}, {"obis":"1.8.0","value":17784955}, '
    '{"obis":"1.8.1","value":17784955}, {"obis":"1.8.2","value":0}, '
    '{"obis":"2.8.0","value":181} ]}';

void main() {
  group('powerfox local [P]', () {
    test('the maker\'s example: 1.7.0 = 228 W from the grid', () {
      final r = PowerfoxLocalReader.parse(jsonDecode(_example) as Map, _at);
      expect(r.gridW, 228);
      expect(r.pvW, isNull);
      expect(r.source, 'powerfox');
      expect(r.at, _at.subtract(const Duration(seconds: 5)));
    });

    test('a value older than 15 minutes is not "now"', () {
      final j = jsonDecode(_example) as Map;
      expect(
        () => PowerfoxLocalReader.parse(
            j, _at.add(const Duration(minutes: 15))),
        throwsA(isA<DeviceException>().having(
            (e) => e.detail, 'detail', 'stale')),
      );
      // A clock that was never set, or runs ahead, says nothing.
      for (final t in [0, 12, 1957053304]) {
        expect(PowerfoxLocalReader.parse({...j, 'timestamp': t}, _at).at, _at);
      }
    });

    test('negative = fed in (no turning around)', () {
      final r = PowerfoxLocalReader.parse({
        'values': [
          {'obis': '1.7.0', 'value': -1500},
        ],
      }, _at);
      expect(r.gridW, -1500);
    });

    test('missing, garbage or absurd: no reading', () {
      for (final bad in <Map>[
        {},
        {'values': 'x'},
        {'values': []},
        {
          'values': [
            {'obis': '1.8.0', 'value': 17784955},
          ],
        },
        {
          'values': [
            {'obis': '1.7.0', 'value': 'x'},
          ],
        },
        {
          'values': [
            {'obis': '1.7.0', 'value': 150000},
          ],
        },
      ]) {
        expect(
          () => PowerfoxLocalReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
          reason: '$bad',
        );
      }
    });

    test('a key is printable without spaces', () {
      expect(powerfoxKeyOk('1097bd725557'), isTrue);
      expect(powerfoxKeyOk(''), isFalse);
      expect(powerfoxKeyOk('ab cd'), isFalse);
      expect(powerfoxKeyOk('ab\r\nX-Evil: 1'), isFalse);
    });

    test('read(): GET /value with X-API-KEY; 401 is key or PRO', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri}');
        final key = rq.headers.value('x-api-key');
        if (rq.uri.path != '/value') {
          rq.response.statusCode = 404;
        } else if (key != '1097bd725557') {
          rq.response.statusCode = 401;
        } else {
          rq.response.write(_example);
        }
        await rq.response.close();
      });
      final ok = PowerfoxLocalReader(
        '127.0.0.1',
        port: server.port,
        apiKey: ' 1097bd725557 ',
        now: () => _at,
      );
      expect((await ok.read()).gridW, 228);
      expect(asked, ['GET /value']);
      final wrong = PowerfoxLocalReader(
        '127.0.0.1',
        port: server.port,
        apiKey: 'wrongkey0000',
      );
      await expectLater(
        wrong.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      // A bad key is never sent.
      asked.clear();
      await expectLater(
        PowerfoxLocalReader(
          '127.0.0.1',
          port: server.port,
          apiKey: 'a b',
        ).read(),
        throwsA(isA<DeviceException>()),
      );
      expect(asked, isEmpty);
    });
  });
}
