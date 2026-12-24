// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/sparky_local.dart';
import 'review_reader_test_support.dart';

void main() {
  test('raw HTTP telegram: empty, incomplete, garbage, invalid numeric text', () async {
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var body = '';
    server.listen((rq) async {
      rq.response.write(body);
      await rq.response.close();
    });
    final reader = SparkyLocalReader('127.0.0.1', port: server.port);
    for (final text in ['', 'null', '{"x":', '/TEST\r\n1-0:1.7.0(1*kW)',
        '/TEST\r\n!000G', '/TEST\r\n1-0:1.7.0(NaN*kW)\r\n!',
        '/TEST\r\n1-0:1.7.0(-50*kW)\r\n!',
        '/TEST\r\n1-0:1.7.0(999999999*kW)\r\n!']) {
      body = text;
      await expectNoReading(reader.read);
    }
    body = '/TEST\r\n1-0:1.7.0(0.0*kW)\r\n1-0:2.7.0(0.0*kW)\r\n!';
    expect((await reader.read()).gridW, 0);
  });

  test('huge import and export cannot cancel into a fake zero', () async {
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((rq) async {
      rq.response.write('/TEST\r\n1-0:1.7.0(999999999*kW)\r\n1-0:2.7.0(999999999*kW)\r\n!');
      await rq.response.close();
    });
    await expectNoReading(SparkyLocalReader('127.0.0.1', port: server.port).read);
  });
  test('no-reading contract: empty telegram gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((rq) async {
      await rq.response.close();
    });
    await expectNoReading(() => SparkyLocalReader('127.0.0.1', port: server.port).read());
  });
}
