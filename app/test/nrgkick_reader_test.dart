// NRGKICK (20 December 2026): the field names of DiniTech's own "NRGkick
// Gen2 Local API Documentation" (nrgkick.com/wp-content/uploads/
// local_api_docu_simulate-1.html). The page fills its example live, so
// the bodies here are built from its key table.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/nrgkick.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

Map<String, Object?> _values(Object? status, num w, [num wh = 4200]) => {
  'energy': {'total_charged_energy': 1234567, 'charged_energy': wh},
  'powerflow': {'charging_voltage': 230.1, 'total_active_power': w},
  'general': {'status': status, 'vehicle_connect_time': 3600},
};

void main() {
  test('powerflow.total_active_power is evChargeW', () {
    final r = NrgkickReader.parse(_values('CHARGING', 7360.5), _at);
    expect(r.evChargeW, 7360.5);
    expect(r.source, 'NRGkick');
    expect(r.gridW, isNull);
    expect(
      NrgkickReader.parse(_values(1, -3), _at).evChargeW,
      0,
      reason: 'a few watts below 0 is 0',
    );
  });

  test('missing, very negative or absurd power: no reading', () {
    for (final bad in [
      <String, Object?>{},
      {'powerflow': 'x'},
      _values(3, -500),
      _values(3, 200000),
      {
        'powerflow': {'total_active_power': '7000'},
      },
    ]) {
      expect(
        () => NrgkickReader.parse(bad, _at),
        throwsA(isA<DeviceException>()),
        reason: '$bad',
      );
    }
  });

  test('status as text or as number (raw mode)', () {
    (bool?, bool?) s(Object? v) {
      final x = NrgkickReader.parseState(_values(v, 0));
      return (x.carConnected, x.charging);
    }

    expect(s('STANDBY'), (false, false));
    expect(s(1), (false, false));
    expect(s('CONNECTED'), (true, false));
    expect(s(2), (true, false));
    expect(s('CHARGING'), (true, true));
    expect(s(3), (true, true));
    for (final v in ['UNKNOWN', 0, 'ERROR', 6, 'WAKEUP', 7, null, 'x']) {
      expect(s(v), (null, null), reason: '$v');
    }
    expect(NrgkickReader.parseState(_values(3, 0, 4200)).sessionWh, 4200);
    expect(NrgkickReader.parseState({}).sessionWh, isNull);
  });

  test('read(): GET /values, BasicAuth only when set; 401 is apiOff', () async {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final auth = <String?>[];
    server.listen((rq) async {
      expect(rq.method, 'GET');
      expect(rq.uri.path, '/values');
      final a = rq.headers.value('authorization');
      auth.add(a);
      final need = 'Basic ${base64.encode(utf8.encode('me:pw'))}';
      rq.response.statusCode = a == need ? 200 : 401;
      rq.response.write(jsonEncode(_values('CHARGING', 3680)));
      await rq.response.close();
    });
    await expectLater(
      NrgkickReader('127.0.0.1', port: server.port).read(),
      throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.apiOff,
        ),
      ),
    );
    final r = NrgkickReader(
      '127.0.0.1',
      port: server.port,
      user: 'me',
      password: 'pw',
    );
    expect((await r.read()).evChargeW, 3680);
    expect(r.lastState?.charging, isTrue);
    expect(auth.first, isNull);
    // Verbeteringen B7: a login sent and refused is the login.
    await expectLater(
      NrgkickReader('127.0.0.1', port: server.port, user: 'me', password: 'x')
          .read(),
      throwsA(
        isA<DeviceException>().having(
          (e) => e.fault,
          'fault',
          DeviceFault.expired,
        ),
      ),
    );
  });
}
