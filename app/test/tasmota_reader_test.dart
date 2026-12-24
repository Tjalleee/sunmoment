// 20 December 2026: Tasmota (metering plugs and IR "SML" meter readers),
// read only, with the shapes of Tasmota's own documentation.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/tasmota.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// JSON-Status-Responses.md, verbatim (Status 10 of a metering plug).
const _plug = '''
{"StatusSNS": {
  "Time": "2018.02.04 23:17:01",
  "ENERGY": {
    "Total": 3.185,
    "Yesterday": 3.058,
    "Today": 0.127,
    "Power": 0,
    "Factor": 0.00,
    "Voltage": 221,
    "Current": 0.000
  }
}}''';

// Built from the Smart-Meter-Interface page's own script: prefix "SML",
// labels Total_Tarif1, Total_Tarif2, Total_Summe, Power_curr, Curr_p1.
Map<String, Object?> _sml(num power) => {
  'StatusSNS': {
    'Time': '2026-12-20T12:00:00',
    'SML': {
      'Total_Tarif1': 1234.567,
      'Total_Tarif2': 89.0,
      'Total_Summe': 1323.567,
      'Power_curr': power,
      'Curr_p1': 1.2,
    },
  },
};

void main() {
  group('parse [P]', () {
    test('a plug: ENERGY.Power', () {
      final j = jsonDecode(_plug) as Map;
      final r = TasmotaReader.parse(j, _at, path: kTasmotaPlugPath);
      expect(r.gridW, 0);
      expect(r.source, 'Tasmota');
      final on =
          jsonDecode(_plug.replaceFirst('"Power": 0', '"Power": 1450')) as Map;
      expect(TasmotaReader.parse(on, _at, path: kTasmotaPlugPath).gridW, 1450);
    });
    test('an SML meter: the chosen key, sign as given or turned', () {
      expect(
        TasmotaReader.parse(_sml(-830), _at, path: 'SML.Power_curr').gridW,
        -830,
      );
      expect(
        TasmotaReader.parse(
          _sml(-830),
          _at,
          path: 'SML.Power_curr',
          flip: true,
        ).gridW,
        830,
      );
      expect(
        TasmotaReader.parse(
          _sml(0.75),
          _at,
          path: 'SML.Power_curr',
          scale: 1000,
        ).gridW,
        750,
      );
    });
    test('multi-channel lists: summed, or one channel', () {
      final j = {
        'StatusSNS': {
          'ENERGY': {
            'Power': [120, 30],
          },
        },
      };
      expect(TasmotaReader.parse(j, _at, path: 'ENERGY.Power').gridW, 150);
      expect(TasmotaReader.parse(j, _at, path: 'ENERGY.Power.1').gridW, 30);
    });
    test('missing, not a number or nonsense: no reading', () {
      final cases = <(Map, String)>[
        (<String, Object?>{}, kTasmotaPlugPath),
        ({'StatusSNS': 'x'}, kTasmotaPlugPath),
        (jsonDecode(_plug) as Map, 'SML.Power_curr'),
        (jsonDecode(_plug) as Map, 'Time'),
        (jsonDecode(_plug) as Map, 'ENERGY'),
        (jsonDecode(_plug) as Map, 'ENERGY.Power.0'),
        (_sml(250000), 'SML.Power_curr'),
        (
          {
            'StatusSNS': {
              'ENERGY': {'Power': []},
            },
          },
          kTasmotaPlugPath,
        ),
        (
          {
            'StatusSNS': {
              'ENERGY': {
                'Power': [1, 'x'],
              },
            },
          },
          kTasmotaPlugPath,
        ),
      ];
      for (final (j, p) in cases) {
        expect(
          () => TasmotaReader.parse(j, _at, path: p),
          throwsA(isA<DeviceException>()),
          reason: '$j $p',
        );
      }
    });
  });

  group('candidatePaths', () {
    test('every number under StatusSNS, in order; not the time', () {
      expect(TasmotaReader.candidatePaths(jsonDecode(_plug) as Map), [
        'ENERGY.Total',
        'ENERGY.Yesterday',
        'ENERGY.Today',
        'ENERGY.Power',
        'ENERGY.Factor',
        'ENERGY.Voltage',
        'ENERGY.Current',
      ]);
      expect(TasmotaReader.candidatePaths(_sml(5)), [
        'SML.Total_Tarif1',
        'SML.Total_Tarif2',
        'SML.Total_Summe',
        'SML.Power_curr',
        'SML.Curr_p1',
      ]);
    });
    test('lists as a whole and per element; nothing without numbers', () {
      expect(
        TasmotaReader.candidatePaths({
          'StatusSNS': {
            'ENERGY': {
              'Power': [1, 2],
            },
            'Switch1': 'OFF',
          },
        }),
        ['ENERGY.Power', 'ENERGY.Power.0', 'ENERGY.Power.1'],
      );
      expect(
        TasmotaReader.candidatePaths({
          'StatusSNS': {'Time': 't', 'Switch1': 'OFF'},
        }),
        isEmpty,
      );
      expect(TasmotaReader.candidatePaths({'x': 1}), isEmpty);
    });
    test('every candidate reads', () {
      final j = _sml(321);
      for (final p in TasmotaReader.candidatePaths(j)) {
        expect(TasmotaReader.parse(j, _at, path: p).gridW, isNotNull);
      }
    });
  });

  group('read()', () {
    test('the documented request; the password in the query', () {
      expect(
        TasmotaReader('192.168.1.5', path: kTasmotaPlugPath).uri.toString(),
        'http://192.168.1.5/cm?cmnd=Status%2010',
      );
      expect(
        TasmotaReader(
          '192.168.1.5',
          path: kTasmotaPlugPath,
          password: 'a b&c',
        ).uri.toString(),
        'http://192.168.1.5/cm?user=admin&password=a%20b%26c&cmnd=Status%2010',
      );
    });

    test('reads from a fake device; 401 is apiOff', () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final seen = <String>[];
      server.listen((rq) async {
        seen.add('${rq.method} ${rq.uri.queryParameters['cmnd']}');
        if (rq.uri.queryParameters['password'] != 'pw') {
          rq.response.statusCode = 401;
          rq.response.write(
            '{"WARNING":"Need user=<username>&password=<password>"}',
          );
        } else {
          rq.response.write(jsonEncode(_sml(-1200)));
        }
        await rq.response.close();
      });
      final ok = await TasmotaReader(
        '127.0.0.1',
        port: server.port,
        path: 'SML.Power_curr',
        password: 'pw',
        now: () => _at,
      ).read();
      expect(ok.gridW, -1200);
      await expectLater(
        TasmotaReader(
          '127.0.0.1',
          port: server.port,
          path: 'SML.Power_curr',
        ).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      // Verbeteringen B7: a password sent and refused is the login.
      await expectLater(
        TasmotaReader(
          '127.0.0.1',
          port: server.port,
          path: 'SML.Power_curr',
          password: 'bad',
        ).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.expired,
          ),
        ),
      );
      expect(seen, ['GET Status 10', 'GET Status 10', 'GET Status 10']);
    });

    test(
      'not JSON: unknownAnswer; an internet address is never asked',
      () async {
        debugAllowLoopback = true;
        addTearDown(() => debugAllowLoopback = false);
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((rq) async {
          rq.response.write('<html>');
          await rq.response.close();
        });
        await expectLater(
          TasmotaReader(
            '127.0.0.1',
            port: server.port,
            path: kTasmotaPlugPath,
          ).read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.unknownAnswer,
            ),
          ),
        );
        await expectLater(
          TasmotaReader('8.8.8.8', path: kTasmotaPlugPath).read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.notPrivate,
            ),
          ),
        );
      },
    );
  });
}
