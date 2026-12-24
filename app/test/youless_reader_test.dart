// YOULESS (20 December 2026): the maker's "Youless API specification for
// agents" (youless.nl/downloads.html), read only; see readers/youless.dart.
// The spec has no example answer, so these use its field names (tm, net,
// pwr, ts0, cs0, ps0, p1, p2, n1, n2, gas, gts, wtr, wts) with made-up
// values.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/youless.dart';

final _at = DateTime.utc(2026, 12, 20, 12);
final _tm = _at.millisecondsSinceEpoch ~/ 1000 - 5;

Map<String, Object?> _e({Object? pwr = 1234, Object? ps0 = 0, int? tm}) => {
  'tm': tm ?? _tm,
  'net': 12345.678,
  'pwr': pwr,
  'ts0': _tm,
  'cs0': 4321.5,
  'ps0': ps0,
  'p1': 7000.1,
  'p2': 6000.2,
  'n1': 400.3,
  'n2': 500.4,
  'gas': 1234.567,
  'gts': 2612201200,
  'wtr': 0,
  'wts': 0,
};

void main() {
  group('YouLess /e [P]', () {
    test('the first element; pwr is the grid, + from the grid', () {
      final r = YoulessReader.parse([_e()], _at);
      expect(r.gridW, 1234);
      expect(r.pvW, isNull);
      expect(r.source, 'YouLess');
      // Verbeteringen B12: the sample's own time (5 s before the phone's).
      expect(r.at, _at.subtract(const Duration(seconds: 5)));
      expect(YoulessReader.parse([_e(pwr: -850)], _at).gridW, -850);
    });

    test('turned around on request', () {
      expect(YoulessReader.parse([_e(pwr: -850)], _at, flip: true).gridW, 850);
    });

    test('S0 as the panels only when the user says so', () {
      expect(YoulessReader.parse([_e(ps0: 2100)], _at).pvW, isNull);
      final r = YoulessReader.parse([_e(ps0: 2100)], _at, s0IsSolar: true);
      expect(r.pvW, 2100);
      expect(r.gridW, 1234);
      // An S0-only device (no main meter power): the panels alone.
      final s0 = YoulessReader.parse(
        [_e(pwr: null, ps0: 900)],
        _at,
        s0IsSolar: true,
      );
      expect(s0.pvW, 900);
      expect(s0.gridW, isNull);
      // A negative S0 power is not what panels give.
      expect(
        YoulessReader.parse([_e(ps0: -5)], _at, s0IsSolar: true).pvW,
        isNull,
      );
    });

    test('a reading 15 minutes old is a lost link; an unset clock is not', () {
      final old = _at.millisecondsSinceEpoch ~/ 1000 - 16 * 60;
      expect(
        () => YoulessReader.parse([_e(tm: old)], _at),
        throwsA(isA<DeviceException>()),
      );
      expect(YoulessReader.parse([_e(tm: 1000)], _at).gridW, 1234);
    });

    test('missing, garbage or absurd: no reading', () {
      for (final bad in <Object>[
        [],
        'x',
        [42],
        [_e(pwr: null)],
        [_e(pwr: '1234')],
        [_e(pwr: 250000)],
        [_e(pwr: double.nan)],
      ]) {
        expect(
          () => YoulessReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
          reason: '$bad',
        );
      }
    });

    test('read(): GET /e; a password (403) is "interface locked"', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var locked = false;
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri}');
        if (locked) {
          rq.response.statusCode = 403;
          rq.response.write('<form>&#x2717;</form>');
        } else if (rq.uri.path == '/e') {
          rq.response.write(jsonEncode([_e(pwr: -640)]));
        } else {
          rq.response.statusCode = 404;
        }
        await rq.response.close();
      });
      final reader = YoulessReader(
        '127.0.0.1',
        port: server.port,
        now: () => _at,
      );
      expect((await reader.read()).gridW, -640);
      expect(asked, ['GET /e']);
      locked = true;
      await expectLater(
        reader.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
    });

    test('a public address is never asked', () async {
      await expectLater(
        YoulessReader('8.8.8.8').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.notPrivate,
          ),
        ),
      );
    });
  });
}
