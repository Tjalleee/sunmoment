// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/readers/homewizard_cert.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'review_reader_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every invalid power type is rejected', () async {
    for (final value in invalidNumbers) {
      await expectNoReading(() => HomeWizardV2Reader.parse({'power_w': value}, readerAt));
    }
    await expectNoReading(() => HomeWizardV2Reader.parse({}, readerAt));
  });

  test('zero and negative net power are legitimate', () {
    for (final w in [0, -1234, 100000]) {
      expect(HomeWizardV2Reader.parse({'power_w': w}, readerAt).gridW, w);
    }
  });

  test('TLS: raw malformed JSON and other top-level types', () async {
    allowTestLoopback();
    const dir = 'test/fixtures/devices/homewizard_v2';
    debugHomeWizardCaDer = pemToDer(File('$dir/ca.crt.pem').readAsStringSync());
    addTearDown(() => debugHomeWizardCaDer = null);
    FlutterSecureStorage.setMockInitialValues({});
    const serial = '5c2fafaabbcc';
    await const DeviceSecrets().write(serial, '0123456789ABCDEF0123456789ABCDEF');
    final context = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('$dir/good.crt.pem')
      ..usePrivateKey('$dir/good.key.pem');
    final server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, context);
    addTearDown(() => server.close(force: true));
    var body = '';
    server.listen((rq) async {
      rq.response.headers.contentType = ContentType.json;
      rq.response.write(body);
      await rq.response.close();
    });
    final reader = HomeWizardV2Reader('127.0.0.1', serial: serial,
        port: server.port, now: () => DateTime.utc(2026, 11, 14, 12));
    body = '{"power_w":-250}';
    expect((await reader.read()).gridW, -250);
    for (final bad in malformedJson) {
      body = bad;
      await expectNoReading(reader.read);
    }
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => HomeWizardV2Reader.parse({}, readerAt));
  });
}
