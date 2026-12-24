// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/homey_dongle.dart';
import 'review_reader_test_support.dart';

void main() {
  test('empty, truncated, wrong text and bad CRC WebSocket frames', () async {
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var payload = '';
    server.listen((rq) async {
      final ws = await WebSocketTransformer.upgrade(rq);
      ws.add(payload);
      await ws.close();
    });
    final reader = HomeyDongleReader('127.0.0.1', port: server.port);
    for (final text in ['', 'null', '{"x":', '/TEST\r\n1-0:1.7.0(1.0*kW)',
        '/TEST\r\n!000G\r\n', '/TEST\r\n1-0:1.7.0(NaN*kW)\r\n!\r\n',
        '/TEST\r\n1-0:1.7.0(-50*kW)\r\n!\r\n']) {
      payload = text;
      await expectNoReading(reader.read);
    }

    payload = '/TEST\r\n1-0:1.7.0(0.000*kW)\r\n1-0:2.7.0(0.300*kW)\r\n!\r\n';
    final r = await reader.read();
    expect(r.gridW, -300);
    expectSaneReading(r);
  });

  test('huge import and export lines do not cancel into zero', () async {
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((rq) async {
      final ws = await WebSocketTransformer.upgrade(rq);
      ws.add('/TEST\r\n1-0:1.7.0(999999999*kW)\r\n1-0:2.7.0(999999999*kW)\r\n!\r\n');
      await ws.close();
    });
    await expectNoReading(HomeyDongleReader('127.0.0.1', port: server.port).read);
  });
  test('no-reading contract: empty telegram gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    allowTestLoopback();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((rq) async {
      final ws = await WebSocketTransformer.upgrade(rq);
      await ws.close();
    });
    await expectNoReading(() => HomeyDongleReader('127.0.0.1', port: server.port).read());
  });
}
