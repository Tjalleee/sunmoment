// NEURIO (21 December 2026): the "Sensor Local Access" section of
// api-docs.neur.io; see readers/neurio.dart. The sample response there
// has only a PHASE_A_CONSUMPTION channel; NET and GENERATION use the same
// fields with made-up values.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/neurio.dart';

final _at = DateTime.utc(2026, 12, 21, 12);

Map<String, Object?> _ch(String type, int ch, Object? p) => {
  'type': type,
  'ch': ch,
  'eImp_Ws': 0,
  'eExp_Ws': 0,
  'p_W': p,
  'q_VAR': 0,
  'v_V': 0.160,
};

Map<String, Object?> _sample({
  Object? net = 450,
  Object? gen = 1800,
  String timestamp = '2026-12-21T11:59:58Z',
}) => {
  'sensorId': '0xoooo0000oooo0000',
  'timestamp': timestamp,
  'channels': [
    // The maker's own sample channel.
    _ch('PHASE_A_CONSUMPTION', 1, 0),
    _ch('NET', 4, net),
    _ch('GENERATION', 5, gen),
    _ch('CONSUMPTION', 6, 2250),
  ],
  'cts': [
    {'ct': 1, 'p_W': -300, 'q_VAR': -24, 'v_V': 0.16},
  ],
};

void main() {
  group('Neurio /current-sample [P]', () {
    test('NET is the grid (+ from the grid), GENERATION the panels', () {
      final r = NeurioReader.parse(_sample(), _at);
      expect(r.gridW, 450);
      expect(r.pvW, 1800);
      expect(r.source, 'Neurio');
      // Verbeteringen B12: the sample's own time (2 s before the phone's).
      expect(r.at, DateTime.utc(2026, 12, 21, 11, 59, 58));
      expect(NeurioReader.parse(_sample(net: -900), _at).gridW, -900);
    });

    test('flipGrid turns NET around; GENERATION by its size', () {
      expect(
        NeurioReader.parse(_sample(net: -900), _at, flipGrid: true).gridW,
        900,
      );
      expect(NeurioReader.parse(_sample(gen: -1800), _at).pvW, 1800);
    });

    test('"NOT_SYNCHRONIZED" is fine; a sample 15 minutes old is not', () {
      expect(
        NeurioReader.parse(_sample(timestamp: 'NOT_SYNCHRONIZED'), _at).gridW,
        450,
      );
      expect(
        () =>
            NeurioReader.parse(_sample(timestamp: '2026-12-21T11:40:00Z'), _at),
        throwsA(isA<DeviceException>()),
      );
    });

    test('only one of the two: the other is null', () {
      final r = NeurioReader.parse(_sample(gen: null), _at);
      expect((r.gridW, r.pvW), (450.0, null));
    });

    test('missing, garbage or absurd: no reading', () {
      for (final bad in <Object>[
        [],
        'x',
        {'channels': 'no'},
        _sample(net: null, gen: null),
        _sample(net: '450', gen: 250000),
        {
          'channels': [_ch('PHASE_A_CONSUMPTION', 1, 300)],
        },
      ]) {
        expect(
          () => NeurioReader.parse(bad, _at),
          throwsA(
            isA<DeviceException>().having(
              (e) => e.fault,
              'fault',
              DeviceFault.unknownAnswer,
            ),
          ),
          reason: '$bad',
        );
      }
    });

    test('read(): GET /current-sample; 403 is "interface off"; too big and '
        'non-JSON are unknown answers', () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var mode = 'ok';
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri}');
        switch (mode) {
          case 'locked':
            rq.response.statusCode = 403;
          case 'big':
            rq.response.write('[${'1,' * 40000}1]');
          case 'html':
            rq.response.write('<html></html>');
          default:
            if (rq.uri.path == '/current-sample') {
              rq.response.write(jsonEncode(_sample(net: -320)));
            } else {
              rq.response.statusCode = 404;
            }
        }
        await rq.response.close();
      });
      final reader = NeurioReader(
        '127.0.0.1',
        port: server.port,
        now: () => _at,
      );
      final r = await reader.read();
      expect((r.gridW, r.pvW), (-320.0, 1800.0));
      expect(asked, ['GET /current-sample']);
      Matcher fault(DeviceFault f) =>
          throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));
      mode = 'locked';
      await expectLater(reader.read(), fault(DeviceFault.apiOff));
      mode = 'big';
      await expectLater(reader.read(), fault(DeviceFault.unknownAnswer));
      mode = 'html';
      await expectLater(reader.read(), fault(DeviceFault.unknownAnswer));
    });

    test('never to an address outside the home network', () async {
      await expectLater(
        NeurioReader('8.8.4.4').read(),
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
