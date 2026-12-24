// WARP (20 December 2026): the examples of Tinkerforge's own API reference
// (docs.warp-charger.com …/api_reference/evse and …/meter).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/warp.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// [P] verbatim.
const _meter = {
  'power': 6740.49707,
  'energy_rel': 4636.320801,
  'energy_abs': 4636.320801,
};
const _evse = {
  'iec61851_state': 2,
  'charger_state': 3,
  'contactor_state': 3,
  'contactor_error': 0,
  'allowed_charging_current': 32000,
  'error_state': 0,
  'lock_state': 0,
};

void main() {
  test('meter/values power (W) is evChargeW', () {
    final r = WarpReader.parse(_meter, _at);
    expect(r.evChargeW, closeTo(6740.49707, 1e-6));
    expect(r.source, 'WARP');
    expect(r.gridW, isNull);
    expect(WarpReader.parse({'power': -2.5}, _at).evChargeW, 0);
    for (final bad in [
      <String, Object?>{},
      {'power': 'x'},
      {'power': -400},
      {'power': 150000},
    ]) {
      expect(
        () => WarpReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('charger_state: 0 none, 1/2 car, 3 charging, 4 error; no session', () {
    expect(WarpReader.parseState(_evse), (
      carConnected: true,
      charging: true,
      sessionWh: null,
    ));
    expect(WarpReader.parseState({'charger_state': 0}), (
      carConnected: false,
      charging: false,
      sessionWh: null,
    ));
    expect(WarpReader.parseState({'charger_state': 1}).carConnected, isTrue);
    expect(WarpReader.parseState({'charger_state': 2}).charging, isFalse);
    final e = WarpReader.parseState({'charger_state': 4});
    expect((e.carConnected, e.charging), (null, null));
    expect(WarpReader.parseState(null).carConnected, isNull);
  });

  test(
    'read(): GET /meter/values and /evse/state; 401 apiOff; no meter',
    () async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var mode = 'ok';
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri.path}');
        if (mode == 'login') {
          rq.response.statusCode = 401;
        } else if (rq.uri.path == '/meter/values') {
          if (mode == 'nometer') {
            rq.response.statusCode = 404;
          } else {
            rq.response.write(jsonEncode(_meter));
          }
        } else {
          rq.response.write(jsonEncode(_evse));
        }
        await rq.response.close();
      });
      final w = WarpReader('127.0.0.1', port: server.port, withState: true);
      expect((await w.read()).evChargeW, closeTo(6740.5, 0.01));
      expect(asked, ['GET /meter/values', 'GET /evse/state']);
      expect(w.lastState?.charging, isTrue);
      mode = 'login';
      await expectLater(
        w.read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      mode = 'nometer';
      await expectLater(
        w.read(),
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
}
