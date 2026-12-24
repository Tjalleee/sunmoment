// FENECON / FEMS (20 December 2026): the REST/JSON read app, with the
// example answer of docs.fenecon.de and the signs of OpenEMS Sum.java.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/fenecon.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

Map<String, Object?> _ch(String a, Object? v, [String unit = 'W']) => {
  'address': a,
  'type': 'INTEGER',
  'accessMode': 'RO',
  'text': '',
  'unit': unit,
  'value': v,
};

void main() {
  group('FENECON parse [P]', () {
    test('the docs example: EssSoc 99', () {
      final r = FeneconReader.parse({
        '_sum/EssSoc': {
          'address': '_sum/EssSoc',
          'type': 'INTEGER',
          'accessMode': 'RO',
          'text': '',
          'unit': '%',
          'value': 99,
        },
      }, _at);
      expect(r.batterySocPct, 99);
      expect(r.source, 'FENECON');
    });
    test('signs as OpenEMS: discharge +, buy-from-grid +', () {
      final r = FeneconReader.parse({
        '_sum/EssSoc': _ch('_sum/EssSoc', 55, '%'),
        '_sum/EssDischargePower': _ch('_sum/EssDischargePower', -2500),
        '_sum/GridActivePower': _ch('_sum/GridActivePower', -1200),
        '_sum/ProductionActivePower': _ch('_sum/ProductionActivePower', 5400),
      }, _at);
      expect(r.batteryW, -2500, reason: 'negative = charge');
      expect(r.gridW, -1200, reason: 'negative = sell-to-grid');
      expect(r.pvW, 5400);
    });
    test('null values, wrong address, nonsense and nothing', () {
      final r = FeneconReader.parse({
        '_sum/EssSoc': _ch('_sum/EssSoc', null, '%'),
        '_sum/GridActivePower': _ch('_sum/GridActivePower', 800),
        '_sum/EssDischargePower': _ch('_sum/GridActivePower', 300),
      }, _at);
      expect(r.batterySocPct, isNull);
      expect(r.batteryW, isNull, reason: 'the answer is for another channel');
      expect(r.gridW, 800);
      for (final bad in [
        <String, Object?>{},
        {'_sum/EssSoc': _ch('_sum/EssSoc', 140, '%')},
        {'_sum/GridActivePower': _ch('_sum/GridActivePower', 200000)},
        {'_sum/GridActivePower': _ch('_sum/GridActivePower', 'x')},
        {'_sum/EssSoc': 'x'},
      ]) {
        expect(
          () => FeneconReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('FENECON read()', () {
    test(
      'four GETs one after the other, Basic x:user; 404 left out; 401',
      () async {
        allowTestLoopback();
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final asked = <String>[];
        var open = 0, maxOpen = 0;
        var pw = 'user';
        server.listen((rq) async {
          open++;
          if (open > maxOpen) maxOpen = open;
          asked.add('${rq.method} ${rq.uri.path}');
          final ch = rq.uri.path.replaceFirst('/rest/channel/', '');
          if (rq.headers.value('authorization') !=
              'Basic ${base64.encode(utf8.encode('x:$pw'))}') {
            rq.response.statusCode = 401;
          } else if (ch == '_sum/ProductionActivePower') {
            rq.response.statusCode = 404;
          } else {
            rq.response.write(
              jsonEncode(
                _ch(
                  ch,
                  {
                    '_sum/EssSoc': 80,
                    '_sum/EssDischargePower': 1500,
                    '_sum/GridActivePower': 250,
                  }[ch],
                ),
              ),
            );
          }
          await rq.response.close();
          open--;
        });
        final r = await FeneconReader('127.0.0.1', port: server.port).read();
        expect(r.batterySocPct, 80);
        expect(r.batteryW, 1500);
        expect(r.gridW, 250);
        expect(r.pvW, isNull);
        expect(asked, [
          for (final c in kFeneconChannels) 'GET /rest/channel/$c',
        ]);
        expect(maxOpen, 1);
        pw = 'changed';
        await expectLater(
          FeneconReader('127.0.0.1', port: server.port).read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.apiOff,
            ),
          ),
        );
        // Verbeteringen B7: a typed password that is refused: the login.
        await expectLater(
          FeneconReader('127.0.0.1', port: server.port, password: 'old')
              .read(),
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
    test('garbage bodies', () async {
      await httpBadBodies((port) => FeneconReader('127.0.0.1', port: port));
    });
  });
}
