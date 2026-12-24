// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'review_reader_test_support.dart';

void main() {
  test('invalid result containers and values', () async {
    for (final value in [null, [], {}, true, 'x']) {
      await expectNoReading(() => MarstekUdpReader.parse({'result': value}, readerAt));
    }
    for (final value in invalidNumbers) {
      await expectNoReading(() => MarstekUdpReader.parse({'result': {
        'bat_soc': value, 'pv_power': value, 'bat_power': value
      }}, readerAt));
    }
  });

  test('invalid PV or SOC has no effect on a real battery reading', () {
    final r = MarstekUdpReader.parse({'result': {
      'bat_soc': 101, 'pv_power': -1000000, 'bat_power': 320
    }}, readerAt);
    expect(r.batteryW, -320);
    expect(r.batterySocPct, isNull);
    expect(r.pvW, isNull);
    expectSaneReading(r);
  });

  test('two enormous invalid terms cannot fabricate zero battery power', () async {
    await expectNoReading(() => MarstekUdpReader.parse({'result': {
      'pv_power': 1e300, 'ongrid_power': 1e300
    }}, readerAt));
  });

  test('malformed JSON datagrams lead only to a controlled timeout', () async {
    allowTestLoopback();
    String? body;
    final server = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((event) {
      if (event != RawSocketEvent.read) return;
      final d = server.receive();
      if (d == null) return;
      final request = jsonDecode(utf8.decode(d.data)) as Map;
      final reply = body ?? jsonEncode({
        'id': request['id'], 'result': {'bat_soc': 50}
      });
      server.send(utf8.encode(reply), d.address, d.port);
    });
    final reader = MarstekUdpReader('127.0.0.1', port: server.port,
        attempt: const Duration(milliseconds: 50));
    expect((await reader.read()).batterySocPct, 50);
    for (final bad in malformedJson.where((b) => b.isNotEmpty)) {
      body = bad;
      await expectNoReading(() => reader.read(timeout: const Duration(milliseconds: 150)),
          allowTimeout: true);
    }
  });

  test('no-reading contract: absent data gives no measurement', () async {
    // SM-011 (22-12-2026): the agreed contract of every reader is
    // "read() throws DeviceException" (device_reader.dart, DeviceReader.read),
    // as expectNoReading accepts: no other exception, no made-up zero.
    await expectNoReading(() => MarstekUdpReader.parse({}, readerAt));
  });

  test('E31: an absurd term is not derived into a battery power', () {
    expect(MarstekUdpReader.parse({'result': {
      'pv_power': 800, 'ongrid_power': 300, 'offgrid_power': 1e300,
      'bat_soc': 40
    }}, readerAt).batteryW, isNull);
    expect(MarstekUdpReader.parse({'result': {
      'pv_power': 800, 'ongrid_power': 300, 'bat_power': 1e300,
      'bat_soc': 40
    }}, readerAt).batteryW, isNull);
    // Valid terms still derive: 800 − 300 = 500 W into the battery.
    expect(MarstekUdpReader.parse({'result': {
      'pv_power': 800, 'ongrid_power': 300, 'bat_soc': 40
    }}, readerAt).batteryW, -500);
  });
}
