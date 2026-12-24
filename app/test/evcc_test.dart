// EVCC (18 December 2026): a home battery through evcc's state API, as
// evcc's docs (Reference → State) and its source describe it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/evcc.dart';

final _at = DateTime.utc(2026, 12, 18, 12);

void main() {
  test('current shape: battery.power (+ discharging) and battery.soc', () {
    final r = EvccReader.parse({
      'pvPower': 2100,
      'battery': {'power': 850.0, 'soc': 62, 'capacity': 10},
    }, _at);
    expect(r.batteryW, 850);
    expect(r.batterySocPct, 62);
    expect(r.source, 'evcc');
    expect(r.at, _at);
    // Owner, 19 Dec 2026: the panels too (pvPower); still no grid value.
    expect(r.gridW, isNull);
    expect(r.pvW, 2100);
  });

  test('charging is negative, as in the app', () {
    final r = EvccReader.parse({
      'battery': {'power': -1200, 'soc': 40}
    }, _at);
    expect(r.batteryW, -1200);
  });

  test('the docs\' result wrapper is read too', () {
    final r = EvccReader.parse({
      'result': {
        'battery': {'power': 300, 'soc': 80}
      }
    }, _at);
    expect(r.batteryW, 300);
    expect(r.batterySocPct, 80);
  });

  test('older versions: top-level batteryPower and batterySoc', () {
    final r =
        EvccReader.parse({'batteryPower': -500, 'batterySoc': 55.5}, _at);
    expect(r.batteryW, -500);
    expect(r.batterySocPct, 55.5);
    final w = EvccReader.parse({
      'result': {'batteryPower': 10, 'batterySoc': 90}
    }, _at);
    expect(w.batterySocPct, 90);
  });

  test('no battery, or odd values, is no reading', () {
    for (final bad in <Map>[
      {},
      {'battery': null},
      {'pvPower': 'x'},
      {'loadpoints': 'x'},
      {
        'battery': {'power': 'abc', 'soc': 150}
      },
      {'batterySoc': -1},
    ]) {
      expect(() => EvccReader.parse(bad, _at),
          throwsA(isA<DeviceException>()), reason: '$bad');
    }
  });

  test('an odd soc is dropped, the power kept', () {
    final r = EvccReader.parse({
      'battery': {'power': 200, 'soc': 101}
    }, _at);
    expect(r.batteryW, 200);
    expect(r.batterySocPct, isNull);
  });

  test('the protocol is stored and read back; a battery; port 7070', () {
    final d = DeviceConfig(
        protocol: DeviceProtocol.evcc,
        host: '192.168.1.40',
        label: 'evcc',
        addedAt: '2026-12-18');
    final back = DeviceConfig.fromJson(d.toJson())!;
    expect(back.protocol, DeviceProtocol.evcc);
    expect(back.protocol!.kind, DeviceKind.battery);
    expect(readerFor(back), isA<EvccReader>());
    expect(kEvccPort, 7070);
    expect(lanUri('http', '192.168.1.40', kEvccPort, '/api/state').toString(),
        'http://192.168.1.40:7070/api/state');
  });

  test('read(): only GET /api/state; another status is no reading',
      () async {
    HttpOverrides.global = null;
    debugAllowLoopback = true;
    addTearDown(() => debugAllowLoopback = false);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final asked = <String>[];
    var status = 200;
    server.listen((rq) async {
      asked.add('${rq.method} ${rq.uri.path}');
      rq.response.statusCode = status;
      rq.response.write(jsonEncode({
        'battery': {'power': -400, 'soc': 33}
      }));
      await rq.response.close();
    });
    final r = await EvccReader('127.0.0.1', port: server.port).read();
    expect(r.batteryW, -400);
    expect(r.batterySocPct, 33);
    expect(asked, ['GET /api/state']);
    status = 500;
    await expectLater(EvccReader('127.0.0.1', port: server.port).read(),
        throwsA(isA<DeviceException>()
            .having((e) => e.fault, 'fault', DeviceFault.unknownAnswer)));
  });

  // Owner, 19 Dec 2026: "alles waar evcc op kan aansluiten, dus ook
  // laadpalen": pvPower and the loadpoints, read only.
  group('panels and car chargers', () {
    test('pvPower alone is a reading', () {
      final r = EvccReader.parse({'pvPower': 1000}, _at);
      expect(r.pvW, 1000);
      expect(r.batteryW, isNull);
    });
    test('a few watts below 0 at night is 0; far below is no value', () {
      expect(EvccReader.parse({'pvPower': -12, 'batterySoc': 50}, _at).pvW, 0);
      expect(
          EvccReader.parse({'pvPower': -5000, 'batterySoc': 50}, _at).pvW,
          isNull);
    });
    test('the loadpoints add up; one not charging counts 0', () {
      final r = EvccReader.parse({
        'result': {
          'loadpoints': [
            {'chargePower': 7200, 'charging': true, 'connected': true},
            {'chargePower': 3500, 'charging': false},
            {'chargePower': 'x'},
            {'chargePower': -10},
            'rubbish',
          ]
        }
      }, _at);
      expect(r.evChargeW, 7200);
    });
    test('no loadpoints: no charger value', () {
      expect(EvccReader.parse({'pvPower': 10}, _at).evChargeW, isNull);
    });
  });
}
