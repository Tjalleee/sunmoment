// BOSCH K 40 RF (21 December 2026): the Open Local API (openapi/
// k40-local.yaml v16.00.01 and the developer portal's "Create an access
// token"); see readers/bosch_k40.dart. The answers are the OpenAPI file's
// own examples. A fake gateway on HTTPS (127.0.0.1) with the test-only
// certificates of test/fixtures/devices/homewizard_v2.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/lan_tls.dart';
import 'package:sunmoment/devices/readers/bosch_k40.dart';
import 'package:sunmoment/devices/readers/homewizard_cert.dart' show pemToDer;

const _dir = 'test/fixtures/devices/homewizard_v2';
final _at = DateTime.utc(2026, 12, 21, 12);

// The OpenAPI file's examples.
const _compressor = {
  'id': '/heatSources/compressor/powerElecActual',
  'type': 'floatValue',
  'writeable': 0,
  'value': 65,
  'unitOfMeasure': 'W',
};
const _eHeater = {
  'id': '/heatSources/eHeater/powerElecActual',
  'type': 'floatValue',
  'writeable': 0,
  'value': 65,
  'unitOfMeasure': 'W',
};
const _cylinder = {
  'id': '/heatSources/dhw/cylinderTemperature',
  'type': 'floatValue',
  'writeable': 0,
  'value': 24.4,
  'unitOfMeasure': 'C',
  'state': [
    {'open': -32768},
    {'short': 32768},
  ],
};

Matcher _fault(DeviceFault f) =>
    throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));

/// A fake K 40 RF: the token service and the data API on one port.
class _FakeGateway {
  final String cert;
  late HttpServer server;
  final asked = <String>[];
  final bodies = <String>[];
  int presses = 0;
  bool hasEHeater = true;
  _FakeGateway(this.cert);

  int get port => server.port;

  Future<void> start() async {
    final ctx = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('$_dir/$cert.crt.pem')
      ..usePrivateKey('$_dir/$cert.key.pem');
    server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, ctx);
    server.listen((rq) async {
      asked.add('${rq.method} ${rq.uri.path}');
      final body = await utf8.decoder.bind(rq).join();
      final rs = rq.response..headers.contentType = ContentType.json;
      if (rq.method == 'POST' && rq.uri.path == '/auth/token') {
        bodies.add(body);
        final f = Uri.splitQueryString(body);
        if (f['username'] != 'K40LOGIN' || f['password'] != 'AbCdEfGh') {
          rs.statusCode = 401;
        } else if (presses++ == 0) {
          rs.statusCode = 412;
          rs.write('{"error": "physical_proximity_unproven"}');
        } else {
          rs.write(jsonEncode({
            'access_token': 'tok-k40',
            'token_type': 'Bearer',
            'scope': 'open_api.read',
          }));
        }
      } else if (rq.headers.value('Authorization') != 'Bearer tok-k40') {
        rs.statusCode = 401;
      } else {
        final answer = switch (rq.uri.path) {
          '/heatSources/compressor/powerElecActual' => _compressor,
          '/heatSources/eHeater/powerElecActual' when hasEHeater => _eHeater,
          '/heatSources/dhw/cylinderTemperature' => _cylinder,
          _ => null,
        };
        if (answer == null) {
          rs.statusCode = 404;
        } else {
          rs.write(jsonEncode(answer));
        }
      }
      await rs.close();
    });
  }
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
  });
  tearDown(() {
    debugAllowLoopback = false;
    debugLanTlsIos = false;
  });

  group('parse [P]', () {
    test('compressor plus electric heater, and the cylinder temperature', () {
      final r = BoschK40Reader.parse({
        BoschK40Reader.paths[0]: _compressor,
        BoschK40Reader.paths[1]: _eHeater,
        BoschK40Reader.paths[2]: _cylinder,
      }, _at);
      expect(r.heatPumpW, 130);
      expect(r.dhwTempC, 24.4);
      expect(r.source, 'Bosch');
      // A heat pump says nothing about the grid, panels or battery.
      expect((r.gridW, r.pvW, r.batteryW), (null, null, null));
    });

    test('a resource the installation does not have is left out', () {
      final r = BoschK40Reader.parse(
          {BoschK40Reader.paths[2]: _cylinder}, _at);
      expect((r.heatPumpW, r.dhwTempC), (null, 24.4));
      final c = BoschK40Reader.parse(
          {BoschK40Reader.paths[0]: _compressor}, _at);
      expect((c.heatPumpW, c.dhwTempC), (65.0, null));
    });

    test('a sensor fault, another unit or nothing: not used', () {
      final open = Map.of(_cylinder)..['value'] = -32768;
      final f = Map.of(_cylinder)..['unitOfMeasure'] = 'F';
      for (final bad in [open, f, 'x', null]) {
        expect(
            () => BoschK40Reader.parse({BoschK40Reader.paths[2]: bad}, _at),
            _fault(DeviceFault.unknownAnswer),
            reason: '$bad');
      }
    });

    test('LiveReading keeps only plausible heat-pump values', () {
      expect(LiveReading(at: _at, source: 'x', heatPumpW: -5).heatPumpW,
          isNull);
      expect(LiveReading(at: _at, source: 'x', dhwTempC: 140).dhwTempC,
          isNull);
      expect(LiveReading(at: _at, source: 'x', dhwTempC: 48).dhwTempC, 48);
    });
  });

  test('the label\'s Pass without hyphens, as the docs say', () {
    expect(boschLabelPass('AbCd-EfGh'), 'AbCdEfGh');
    expect(boschLabelPass(' AbCd EfGh '), 'AbCdEfGh');
  });

  test('token: 412 until the buttons are pressed, then the token; only the '
      'documented form fields are sent', () async {
    final gw = _FakeGateway('self');
    await gw.start();
    addTearDown(() => gw.server.close(force: true));
    expect(
        await requestBoschToken('127.0.0.1',
            login: 'K40LOGIN', pass: 'AbCd-EfGh', port: gw.port),
        isA<BoschPressButtons>());
    final t = await requestBoschToken('127.0.0.1',
        login: 'K40LOGIN', pass: 'AbCd-EfGh', port: gw.port);
    expect((t as BoschToken).token, 'tok-k40');
    expect(gw.asked, ['POST /auth/token', 'POST /auth/token']);
    expect(Uri.splitQueryString(gw.bodies.last), {
      'grant_type': 'password',
      'username': 'K40LOGIN',
      'password': 'AbCdEfGh',
      'client_name': 'SunMoment',
    });
    // A wrong label: "link again", never a retry with something else.
    await expectLater(
        requestBoschToken('127.0.0.1',
            login: 'K40LOGIN', pass: 'wrong', port: gw.port),
        _fault(DeviceFault.expired));
  });

  test('read(): three GETs with the token; a 404 is left out; the pin is '
      'kept', () async {
    final gw = _FakeGateway('self')..hasEHeater = false;
    await gw.start();
    addTearDown(() => gw.server.close(force: true));
    String? pinned;
    final r = await BoschK40Reader('127.0.0.1',
        port: gw.port,
        token: 'tok-k40',
        onPin: (p) async => pinned = p,
        now: () => _at).read();
    expect((r.heatPumpW, r.dhwTempC), (65.0, 24.4));
    expect(gw.asked, [
      'GET /heatSources/compressor/powerElecActual',
      'GET /heatSources/eHeater/powerElecActual',
      'GET /heatSources/dhw/cylinderTemperature',
    ]);
    expect(pinned, matches(RegExp(r'^[0-9a-f]{64}$')));
    await expectLater(
        BoschK40Reader('127.0.0.1', port: gw.port, token: 'revoked').read(),
        _fault(DeviceFault.expired));
  });

  test('another certificate than the pinned one: refused before HTTP',
      () async {
    final gw = _FakeGateway('other');
    await gw.start();
    addTearDown(() => gw.server.close(force: true));
    final self = File('$_dir/self.crt.pem').readAsStringSync();
    await expectLater(
        BoschK40Reader('127.0.0.1',
                port: gw.port, token: 'tok-k40', pin: lanCertPin(pemToDer(self)!))
            .read(),
        throwsA(isA<LanCertChangedException>()));
    expect(gw.asked, isEmpty);
  });

  test('never outside the home network; never through dart:io TLS on iOS',
      () async {
    await expectLater(BoschK40Reader('8.8.4.4', token: 't').read(),
        _fault(DeviceFault.notPrivate));
    debugLanTlsIos = true;
    await expectLater(BoschK40Reader('192.168.1.9', token: 't').read(),
        _fault(DeviceFault.unknownAnswer));
    await expectLater(
        requestBoschToken('192.168.1.9', login: 'a', pass: 'b'),
        _fault(DeviceFault.unknownAnswer));
  });

  test('the one POST: only to /auth/token', () async {
    await expectLater(
        lanTlsRequest('192.168.1.9', 9443, '/heatSources',
            form: const {'x': 'y'}),
        throwsArgumentError);
  });
}
