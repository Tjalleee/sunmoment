// ESPHOME-P1 (20 December 2026): ESPHome's web_server REST API
// (esphome.io/web-api/) with the SlimmeLezer factory names
// (zuidwijk/dsmr slimmelezer.yaml); read only; see readers/esphome_p1.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/esphome_p1.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

Map _new(String name, String state, [num? value]) => {
  'id': 'sensor/$name',
  'state': state,
  'value': ?value,
};
Map _mid(String name, String state, [num? value]) => {
  'id': 'sensor-${EsphomeP1Reader.objectId(name)}',
  'name_id': 'sensor/$name',
  'state': state,
  'value': ?value,
};
Map _old(String name, String state, [num? value]) => {
  'id': 'sensor-${EsphomeP1Reader.objectId(name)}',
  'state': state,
  'value': ?value,
};

void main() {
  group('ESPHome P1 [P]', () {
    test('the object id as ESPHome makes it', () {
      expect(EsphomeP1Reader.objectId('Power Consumed'), 'power_consumed');
      expect(EsphomeP1Reader.objectId('Power Produced'), 'power_produced');
      expect(EsphomeP1Reader.objectId('Ünit-1 W'), '_nit-1_w');
    });

    test('ESPHome\'s own example shape; units from the state string', () {
      // {"id": "sensor/Outside Temperature", "state": "19.8 °C", …}: °C is
      // no power.
      expect(
        EsphomeP1Reader.watts({
          'id': 'sensor/Outside Temperature',
          'state': '19.8 °C',
          'value': 19.76666,
        }, 'Outside Temperature'),
        isNull,
      );
      expect(
        EsphomeP1Reader.watts(
          _new('Power Consumed', '0.123 kW', 0.123),
          'Power Consumed',
        ),
        closeTo(123, 1e-9),
      );
      expect(
        EsphomeP1Reader.watts(
          _new('Power Consumed', '456 W', 456),
          'Power Consumed',
        ),
        456,
      );
      // No "value": the number of the state.
      expect(
        EsphomeP1Reader.watts(
          _new('Power Consumed', '1.500 kW'),
          'Power Consumed',
        ),
        closeTo(1500, 1e-9),
      );
    });

    test('grid = consumed − produced, in all three id forms', () {
      for (final f in [_new, _mid, _old]) {
        final r = EsphomeP1Reader.parse(
          f('Power Consumed', '0.000 kW', 0.0),
          f('Power Produced', '2.345 kW', 2.345),
          _at,
        );
        expect(r.gridW, closeTo(-2345, 1e-9));
        expect(r.source, 'ESPHome');
        expect(r.at, _at);
        expect(
          EsphomeP1Reader.parse(
            f('Power Consumed', '0.800 kW', 0.8),
            f('Power Produced', '0.000 kW', 0.0),
            _at,
          ).gridW,
          closeTo(800, 1e-9),
        );
      }
    });

    test('another entity, NA, a negative value or absurd: no reading', () {
      final p = _new('Power Produced', '0.000 kW', 0);
      for (final c in [
        _new('Voltage Phase 1', '230.0 V', 230),
        _new('Power Consumed', 'NA'),
        _new('Power Consumed', '0.5 kWh', 0.5),
        _new('Power Consumed', '-0.5 kW', -0.5),
        _new('Power Consumed', '200 kW', 200),
        {'state': '1 kW'},
      ]) {
        expect(
          () => EsphomeP1Reader.parse(c, p, _at),
          throwsA(isA<DeviceException>()),
          reason: '$c',
        );
      }
    });

    Future<(HttpServer, List<String>)> serve({
      required bool legacy,
      bool locked = false,
    }) async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      final states = {'Power Consumed': 0.412, 'Power Produced': 0.0};
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri.path}');
        final seg = rq.uri.pathSegments;
        String? hit;
        if (seg.length == 2 && seg[0] == 'sensor') {
          for (final n in states.keys) {
            if (legacy ? seg[1] == EsphomeP1Reader.objectId(n) : seg[1] == n) {
              hit = n;
            }
          }
        }
        if (locked) {
          rq.response.statusCode = 401;
        } else if (hit == null) {
          rq.response.statusCode = 404;
        } else {
          final v = states[hit]!;
          rq.response.write(
            jsonEncode(
              (legacy ? _old : _new)(hit, '${v.toStringAsFixed(3)} kW', v),
            ),
          );
        }
        await rq.response.close();
      });
      return (server, asked);
    }

    test('read(): the entity-name path (new firmware)', () async {
      final (server, asked) = await serve(legacy: false);
      final r = EsphomeP1Reader('127.0.0.1', port: server.port, now: () => _at);
      expect((await r.read()).gridW, closeTo(412, 1e-9));
      expect(asked, [
        'GET /sensor/Power%20Consumed',
        'GET /sensor/Power%20Produced',
      ]);
    });

    test(
      'read(): old firmware: the object-id path after a 404, kept',
      () async {
        final (server, asked) = await serve(legacy: true);
        final r = EsphomeP1Reader(
          '127.0.0.1',
          port: server.port,
          now: () => _at,
        );
        expect((await r.read()).gridW, closeTo(412, 1e-9));
        expect(asked, [
          'GET /sensor/Power%20Consumed',
          'GET /sensor/power_consumed',
          'GET /sensor/power_produced',
        ]);
        asked.clear();
        await r.read();
        expect(asked, [
          'GET /sensor/power_consumed',
          'GET /sensor/power_produced',
        ]);
      },
    );

    test(
      'read(): a password (401) is "interface locked"; unknown names',
      () async {
        final (server, _) = await serve(legacy: false, locked: true);
        await expectLater(
          EsphomeP1Reader('127.0.0.1', port: server.port).read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.apiOff,
            ),
          ),
        );
        final (s2, _) = await serve(legacy: false);
        await expectLater(
          EsphomeP1Reader(
            '127.0.0.1',
            port: s2.port,
            consumedName: 'Power Delivered',
          ).read(),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.unknownAnswer,
            ),
          ),
        );
      },
    );
  });
}
