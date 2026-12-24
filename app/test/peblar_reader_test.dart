// PEBLAR (20 December 2026): the shapes and examples of Peblar's own
// OpenAPI file (developer.peblar.com/local-rest-api/openapi.bundled.yaml).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/peblar.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// [P] the spec's own examples, verbatim.
const _meter = {
  'CurrentPhase1': 10212,
  'CurrentPhase2': 0,
  'CurrentPhase3': 0,
  'VoltagePhase1': 230,
  'VoltagePhase2': null,
  'VoltagePhase3': null,
  'PowerPhase1': 2348,
  'PowerPhase2': 0,
  'PowerPhase3': 0,
  'PowerTotal': 2348,
  'EnergyTotal': 6734674673,
  'EnergySession': 2673762,
};
const _ev = {
  'CpState': 'State C',
  'LockState': true,
  'ChargeCurrentLimit': 14000,
  'ChargeCurrentLimitSource': 'Dynamic load balancing',
  'ChargeCurrentLimitActual': 14000,
  'Force1Phase': true,
};

void main() {
  test('/meter: PowerTotal in W is evChargeW, nothing else', () {
    final r = PeblarReader.parse(_meter, _at);
    expect(r.evChargeW, 2348);
    expect(r.source, 'Peblar');
    expect(r.gridW, isNull);
    expect(r.pvW, isNull);
    expect(r.batteryW, isNull);
  });

  test('no PowerTotal: the phases summed; nonsense is no reading', () {
    expect(
      PeblarReader.parse({
        'PowerPhase1': 1000,
        'PowerPhase2': 1100,
        'PowerPhase3': 900,
      }, _at).evChargeW,
      3000,
    );
    for (final bad in [
      <String, Object?>{},
      {'PowerTotal': 'x'},
      // Group AM: -5 W is 0 W (evOrZero); far below 0 is still none.
      {'PowerTotal': -500},
      {'PowerTotal': 250000},
      {'PowerTotal': double.nan},
    ]) {
      expect(
        () => PeblarReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('CpState: A no car, B plugged, C/D charging, E/F unknown', () {
    final c = PeblarReader.parseState(_ev, _meter);
    expect(c.carConnected, isTrue);
    expect(c.charging, isTrue);
    expect(c.sessionWh, 2673762);
    final a = PeblarReader.parseState({'CpState': 'State A'}, null);
    expect((a.carConnected, a.charging, a.sessionWh), (false, false, null));
    final b = PeblarReader.parseState({'CpState': 'State B'}, null);
    expect((b.carConnected, b.charging), (true, false));
    expect(
      PeblarReader.parseState({'CpState': 'State D'}, null).charging,
      isTrue,
    );
    for (final s in ['State E', 'State F', 'State Invalid', 'unknown state']) {
      final x = PeblarReader.parseState({'CpState': s}, null);
      expect((x.carConnected, x.charging), (null, null), reason: s);
    }
    final none = PeblarReader.parseState(null, {'EnergySession': -1});
    expect(
      (none.carConnected, none.charging, none.sessionWh),
      (null, null, null),
    );
  });

  group('read()', () {
    late HttpServer server;
    var status = 200;
    final asked = <String>[];
    setUp(() async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      status = 200;
      asked.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri.path}');
        final ok = rq.headers.value('authorization') == 'T' * 64;
        rq.response.statusCode = !ok ? 401 : status;
        if (ok && status == 200) {
          rq.response.write(
            jsonEncode(rq.uri.path.endsWith('/meter') ? _meter : _ev),
          );
        }
        await rq.response.close();
      });
    });
    tearDown(() async {
      debugAllowLoopback = false;
      await server.close(force: true);
    });

    test('GET /meter and /evinterface with "Authorization: <token>"', () async {
      final r = PeblarReader('127.0.0.1', token: 'T' * 64, port: server.port);
      expect((await runAsDeviceTest(r.read)).evChargeW, 2348);
      expect(asked, ['GET /api/wlac/v1/meter', 'GET /api/wlac/v1/evinterface']);
      expect(r.lastState?.charging, isTrue);
      // Verbeteringen B25: a live round asks only the meter.
      asked.clear();
      await PeblarReader('127.0.0.1', token: 'T' * 64, port: server.port)
          .read();
      expect(asked, ['GET /api/wlac/v1/meter']);
    });

    test('a wrong token is expired (B7); 429 is busy', () async {
      final bad = PeblarReader('127.0.0.1', token: 'x', port: server.port);
      await expectLater(
        bad.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.expired,
          ),
        ),
      );
      status = 429;
      final r = PeblarReader('127.0.0.1', token: 'T' * 64, port: server.port);
      await expectLater(
        r.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.unreachable,
          ),
        ),
      );
    });

    test('never outside the home network', () async {
      await expectLater(
        PeblarReader('8.8.8.8', token: 'T' * 64).read(),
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
