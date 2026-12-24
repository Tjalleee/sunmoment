// SOLARASSISTANT (21 December 2026): the local REST API page
// (solar-assistant.io/help/integration/rest-api); see
// readers/solar_assistant.dart. The metrics answer below is the page's own
// example plus the documented grid and battery topics with made-up values.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/solar_assistant.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

List<Map<String, Object?>> _metrics({
  Object? grid = -450,
  Object? battery = -800,
  Object? soc = 80,
  String gridUnit = 'W',
}) =>
    [
      // The page's example.
      {'topic': 'total/pv_power', 'group': 'Status', 'name': 'PV power', 'value': 1240, 'unit': 'W'},
      {'topic': 'total/load_power', 'group': 'Status', 'name': 'Load power', 'value': 940, 'unit': 'W'},
      {'topic': 'total/battery_state_of_charge', 'group': 'Status', 'name': 'Battery state of charge', 'value': soc, 'unit': '%'},
      // Documented topics, values made up.
      {'topic': 'total/grid_power', 'group': 'Status', 'name': 'Grid power', 'value': grid, 'unit': gridUnit},
      {'topic': 'total/battery_power', 'group': 'Status', 'name': 'Battery power', 'value': battery, 'unit': 'W'},
      {'topic': 'total/pv_energy', 'value': 12.5, 'unit': 'kWh'},
    ];

Matcher _fault(DeviceFault f) =>
    throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));

void main() {
  group('SolarAssistant /api/v1/metrics [P]', () {
    test('grid as documented, battery turned around, panels and charge', () {
      final r = SolarAssistantReader.parse(_metrics(), _at);
      // "Grid power, negative = export": − is feeding in, as LiveReading.
      expect(r.gridW, -450);
      // "Battery power, negative = discharging": LiveReading + discharging.
      expect(r.batteryW, 800);
      expect(r.pvW, 1240);
      expect(r.batterySocPct, 80);
      expect(r.source, 'SolarAssistant');
      expect(r.at, _at);
      expect(SolarAssistantReader.parse(_metrics(battery: 600), _at).batteryW,
          -600);
    });

    test('a value in another unit is not used; kWh totals are ignored', () {
      final r = SolarAssistantReader.parse(_metrics(gridUnit: 'kW'), _at);
      expect(r.gridW, isNull);
      expect(r.pvW, 1240);
    });

    test('nothing usable: an unknown answer', () {
      for (final bad in <Object>[
        {},
        'x',
        [
          {'topic': 'inverter_1/device_mode', 'value': 'Solar'},
        ],
      ]) {
        expect(() => SolarAssistantReader.parse(bad, _at),
            _fault(DeviceFault.unknownAnswer),
            reason: '$bad');
      }
    });

    test('read(): one GET with the token as Bearer and the total/* glob; '
        '401 is "link again"', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri.path} ${rq.uri.queryParameters['topic']}');
        if (rq.headers.value('Authorization') != 'Bearer tok-1') {
          rq.response.statusCode = 401;
        } else if (rq.uri.path == '/api/v1/metrics') {
          rq.response.write(jsonEncode(_metrics()));
        } else {
          rq.response.statusCode = 404;
        }
        await rq.response.close();
      });
      final r = await SolarAssistantReader('127.0.0.1',
              token: 'tok-1', port: server.port, now: () => _at)
          .read();
      expect((r.gridW, r.batteryW, r.batterySocPct), (-450.0, 800.0, 80.0));
      expect(asked, ['GET /api/v1/metrics total/*']);
      await expectLater(
          SolarAssistantReader('127.0.0.1', token: 'old', port: server.port)
              .read(),
          _fault(DeviceFault.expired));
    });

    test('never to an address outside the home network', () async {
      await expectLater(SolarAssistantReader('8.8.4.4', token: 't').read(),
          _fault(DeviceFault.notPrivate));
    });

    test('only GET in the reader: never the POST that writes a setting', () {
      final src =
          File('lib/devices/readers/solar_assistant.dart').readAsStringSync();
      expect(src, contains('getLanJson('));
      expect(src, isNot(contains('postUrl')));
    });
  });
}
