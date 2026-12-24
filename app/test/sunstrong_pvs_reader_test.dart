// SUNSTRONG PVS (21 December 2026): the maker's "Local Monitoring using
// FCGI Web Services" (SunStrong-Management/pypvs, doc/LocalAPI.md); see
// readers/sunstrong_pvs.dart. The livedata answer is the maker's own
// example. A fake PVS on HTTPS (127.0.0.1) with the test-only certificates
// of test/fixtures/devices/homewizard_v2 (any self-made certificate does).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/lan_tls.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';

const _dir = 'test/fixtures/devices/homewizard_v2';
final _at = DateTime.utc(2026, 12, 21, 12);

/// The maker's example of /vars?match=livedata&fmt=obj&cache=ldata.
const _livedata = {
  '/sys/livedata/time': '1751083263',
  '/sys/livedata/pv_p': '0.015622',
  '/sys/livedata/pv_en': '40747.871094',
  '/sys/livedata/net_p': '0.674694',
  '/sys/livedata/net_en': '6121.310059',
  '/sys/livedata/site_load_p': '1.876316',
  '/sys/livedata/site_load_en': '46378.703125',
  '/sys/livedata/ess_en': '-490.477997',
  '/sys/livedata/ess_p': '1.186000',
  '/sys/livedata/soc': '0.860000',
  '/sys/livedata/backupTimeRemaining': '570',
  '/sys/livedata/midstate': '2',
};

Matcher _fault(DeviceFault f) =>
    throwsA(isA<DeviceException>().having((e) => e.fault, 'fault', f));

/// A fake PVS6 with the certificate [cert] and serial [serial].
class _FakePvs {
  final String cert;
  final String serial = 'ZT01234567890ABC12';
  late HttpServer server;
  final asked = <String>[];
  _FakePvs(this.cert);

  int get port => server.port;

  Future<void> start() async {
    final ctx = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('$_dir/$cert.crt.pem')
      ..usePrivateKey('$_dir/$cert.key.pem');
    server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, ctx);
    server.listen((rq) async {
      asked.add('${rq.method} ${rq.uri.path}?${rq.uri.query}');
      final rs = rq.response;
      final basic =
          'basic ${base64.encode(utf8.encode('ssm_owner:${serial.substring(serial.length - 5)}'))}';
      if (rq.uri.path == '/auth' && rq.uri.query == 'login') {
        if (rq.headers.value('Authorization') != basic) {
          rs.statusCode = 401;
        } else {
          rs.headers.add('Set-Cookie', 'session=abc123XYZ; HttpOnly; Secure');
          rs.write('{"session": "abc123XYZ" }');
        }
      } else if (rq.uri.path == '/auth' && rq.uri.query == 'logout') {
        rs.write('{}');
      } else if (rq.uri.path == '/vars') {
        if (rq.headers.value('Cookie') != 'session=abc123XYZ') {
          rs.statusCode = 401;
        } else {
          rs.write(jsonEncode(_livedata));
        }
      } else {
        rs.statusCode = 404;
      }
      await rs.close();
    });
  }
}

void main() {
  setUp(() {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    SunStrongPvsReader.resetSessions();
  });
  tearDown(() {
    debugAllowLoopback = false;
    debugLanTlsIos = false;
  });

  test('the password is the last 5 characters of the serial number [P]', () {
    expect(sunStrongPassword('ZT01234567890ABC12'), 'ABC12');
    expect(sunStrongPassword(' ZT0123 4567890ABC12 '), 'ABC12');
    expect(sunStrongPassword('1234'), isNull);
  });

  test('the maker\'s example: kW as text, + from the grid, + discharging', () {
    final r = SunStrongPvsReader.parse(_livedata, _at);
    expect(r.gridW, closeTo(674.694, 0.001));
    expect(r.pvW, closeTo(15.622, 0.001));
    expect(r.batteryW, closeTo(1186, 0.001));
    expect(r.batterySocPct, closeTo(86, 0.001));
    expect(r.source, 'SunStrong');
    // The example adds up: load ≈ panels + grid + battery (H §1).
    expect(r.pvW! + r.gridW! + r.batteryW!, closeTo(1876.316, 1));
  });

  test('missing or garbage: an unknown answer; no battery is fine', () {
    final noBattery = Map.of(_livedata)
      ..remove('/sys/livedata/ess_p')
      ..remove('/sys/livedata/soc');
    final r = SunStrongPvsReader.parse(noBattery, _at);
    expect((r.batteryW, r.batterySocPct), (null, null));
    for (final bad in <Object>[
      [],
      {'/sys/livedata/pv_p': 'N/A'},
      {'x': '1'},
    ]) {
      expect(() => SunStrongPvsReader.parse(bad, _at),
          _fault(DeviceFault.unknownAnswer),
          reason: '$bad');
    }
  });

  test('the session cookie: from Set-Cookie, else from the JSON', () {
    expect(SunStrongPvsReader.sessionCookie(['session=a1; HttpOnly'], null),
        'session=a1');
    expect(SunStrongPvsReader.sessionCookie(const [], {'session': 'b2'}),
        'session=b2');
    expect(SunStrongPvsReader.sessionCookie(const [], {'session': 'x;y'}),
        isNull);
  });

  test('read(): login, livedata, logout over HTTPS; the pin is kept',
      () async {
    final pvs = _FakePvs('self');
    await pvs.start();
    addTearDown(() => pvs.server.close(force: true));
    String? pinned;
    final r = await SunStrongPvsReader('127.0.0.1',
        port: pvs.port,
        password: 'ABC12',
        onPin: (p) async => pinned = p,
        now: () => _at).read();
    expect(r.gridW, closeTo(674.694, 0.001));
    // Verbeteringen B21: the session stays for the next rounds.
    expect(pvs.asked, [
      'GET /auth?login',
      'GET /vars?match=livedata&fmt=obj&cache=ldata',
    ]);
    expect(pinned, matches(RegExp(r'^[0-9a-f]{64}$')));
    // With the pin: read again, no new pin.
    var again = false;
    await SunStrongPvsReader('127.0.0.1',
        port: pvs.port,
        password: 'ABC12',
        pin: pinned,
        onPin: (_) async => again = true).read();
    expect(again, isFalse);
    // B21: one login for both reads, no logout in between.
    expect(pvs.asked, [
      'GET /auth?login',
      'GET /vars?match=livedata&fmt=obj&cache=ldata',
      'GET /vars?match=livedata&fmt=obj&cache=ldata',
    ]);
    // Unlinking logs out.
    await SunStrongPvsReader.endSessions('127.0.0.1', port: pvs.port);
    expect(pvs.asked.last, 'GET /auth?logout');
  });

  test('a wrong serial number: "link again"', () async {
    final pvs = _FakePvs('self');
    await pvs.start();
    addTearDown(() => pvs.server.close(force: true));
    await expectLater(
        SunStrongPvsReader('127.0.0.1', port: pvs.port, password: 'XXXXX')
            .read(),
        _fault(DeviceFault.expired));
  });

  test('another certificate than the pinned one: refused before HTTP',
      () async {
    final first = _FakePvs('self');
    await first.start();
    String? pinned;
    await SunStrongPvsReader('127.0.0.1',
        port: first.port,
        password: 'ABC12',
        onPin: (p) async => pinned = p).read();
    await first.server.close(force: true);
    final other = _FakePvs('other');
    await other.start();
    addTearDown(() => other.server.close(force: true));
    await expectLater(
        SunStrongPvsReader('127.0.0.1',
                port: other.port, password: 'ABC12', pin: pinned)
            .read(),
        throwsA(isA<LanCertChangedException>()));
    // Not a byte of HTTP (so no password) reached the other device.
    expect(other.asked, isEmpty);
  });

  test('never outside the home network; never through dart:io TLS on iOS',
      () async {
    await expectLater(
        SunStrongPvsReader('8.8.4.4', password: 'ABC12').read(),
        _fault(DeviceFault.notPrivate));
    debugLanTlsIos = true;
    await expectLater(
        SunStrongPvsReader('192.168.1.9', password: 'ABC12').read(),
        _fault(DeviceFault.unknownAnswer));
  });

  test('the stored form: the password and the pin, never the serial', () {
    final s = lanPinnedToSecret('ABC12');
    expect(s, isNot(contains('ZT0')));
    expect(lanPinnedFromSecret(s), (key: 'ABC12', pin: null));
    expect(lanPinnedFromSecret(lanPinnedToSecret('ABC12', 'ff')),
        (key: 'ABC12', pin: 'ff'));
    expect(lanPinnedFromSecret('ABC12'), isNull);
    expect(lanPinnedFromSecret('{"k":""}'), isNull);
  });

  test('never a write: no vars?set in the reader', () {
    final src =
        File('lib/devices/readers/sunstrong_pvs.dart').readAsStringSync();
    expect(src, isNot(contains('set=')));
  });
}
