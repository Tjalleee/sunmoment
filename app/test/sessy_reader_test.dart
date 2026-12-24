// Sessy (20 December 2026): the battery dongle and the P1 dongle, with
// the example values of Sessy's own OpenAPI files (api_docs_dongle.txt
// 1.1.0, api_docs_p1.txt 1.1.4, read 20 Dec 2026).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/sessy.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// The spec's own "example:" values, assembled into one answer.
const _status = {
  'sessy': {
    'state_of_charge': 0.6,
    'power': 1000,
    'external_power': 0,
    'pack_voltage': 51200,
    'power_setpoint': 1000,
    'system_state': 'SYSTEM_STATE_RUNNING_SAFE',
    'system_state_details': '',
    'frequency': 50000,
    'inverter_current_ma': 4200,
    'strategy_overridden': false,
  },
  'renewable_energy_phase1': {
    'voltage_rms': 230.0,
    'current_rms': 4.1,
    'power': 1200,
  },
  'renewable_energy_phase2': {
    'voltage_rms': 230.0,
    'current_rms': 4.1,
    'power': 1200,
  },
  'renewable_energy_phase3': {
    'voltage_rms': 230.0,
    'current_rms': 4.1,
    'power': 1200,
  },
};

const _p1 = {
  'status': 'ok',
  'state': 'P1_OK',
  'dsmr_version': 42,
  'header_info': 'X5LGABCDB1234',
  'equipment_identifier': '4394797492374932749823790',
  'date_time': '150117180000W',
  'tariff_indicator': 1,
  'power_consumed': 3000,
  'power_produced': 750,
  'power_total': 2250,
  'power_consumed_l1': 300,
  'power_produced_l2': 450,
  'power_produced_l3': 500,
};

void main() {
  group('Sessy battery [P]', () {
    test('state_of_charge is a fraction; power + is discharging', () {
      final r = SessyReader.parseBattery(_status, _at);
      expect(r.batterySocPct, closeTo(60, 1e-9));
      expect(r.batteryW, 1000);
      expect(r.pvW, isNull, reason: 'PV only when wired through Sessy');
      expect(r.source, 'Sessy');
      final c = Map<String, Object?>.from(_status)
        ..['sessy'] = {'state_of_charge': 1.0, 'power': -2200};
      final ch = SessyReader.parseBattery(c, _at);
      expect(ch.batteryW, -2200, reason: 'negative is charging');
      expect(ch.batterySocPct, 100);
    });
    test('PV: the sum of the three phases, only when asked', () {
      expect(SessyReader.parseBattery(_status, _at, withPv: true).pvW, 3600);
      final neg = Map<String, Object?>.from(_status)
        ..['renewable_energy_phase1'] = {'power': -5000};
      expect(SessyReader.parseBattery(neg, _at, withPv: true).pvW, isNull);
    });
    test('missing or odd values', () {
      expect(
        SessyReader.parseBattery({
          'sessy': {'state_of_charge': 1.5, 'power': 300},
        }, _at).batterySocPct,
        isNull,
      );
      for (final bad in [
        <String, Object?>{},
        {'sessy': 'x'},
        {'sessy': <String, Object?>{}},
        {
          'sessy': {'state_of_charge': 'x', 'power': 200000},
        },
        {
          'sessy': {'state_of_charge': double.nan, 'power': double.infinity},
        },
      ]) {
        expect(
          () => SessyReader.parseBattery(bad, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('Sessy P1 [P]', () {
    test('consumed − produced, + from the grid', () {
      final r = SessyReader.parseP1(_p1, _at);
      expect(r.gridW, 2250);
      expect(r.batteryW, isNull);
      final out = Map<String, Object?>.from(_p1)
        ..['power_consumed'] = 0
        ..['power_produced'] = 1800;
      expect(SessyReader.parseP1(out, _at).gridW, -1800);
    });
    test('a P1 state other than P1_OK, or no power, is no reading', () {
      for (final bad in [
        Map<String, Object?>.from(_p1)..['state'] = 'P1_NOT_CONNECTED',
        <String, Object?>{'state': 'P1_OK'},
        Map<String, Object?>.from(_p1)..['power_consumed'] = -3,
        Map<String, Object?>.from(_p1)..['power_produced'] = 'x',
      ]) {
        expect(
          () => SessyReader.parseP1(bad, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('Sessy read()', () {
    test('GET with Basic auth; 401 is the login; never a POST', () async {
      allowTestLoopback();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      server.listen((rq) async {
        asked.add('${rq.method} ${rq.uri.path}');
        final ok =
            rq.headers.value('authorization') ==
            'Basic ${base64.encode(utf8.encode('DVMXWTND:R7DKR35K'))}';
        rq.response.statusCode = ok ? 200 : 401;
        rq.response.write(
          jsonEncode(rq.uri.path == '/api/v2/p1/details' ? _p1 : _status),
        );
        await rq.response.close();
      });
      final b = await SessyReader(
        '127.0.0.1',
        port: server.port,
        username: 'DVMXWTND',
        password: 'R7DKR35K',
      ).read();
      expect(b.batterySocPct, closeTo(60, 1e-9));
      final p = await SessyReader(
        '127.0.0.1',
        port: server.port,
        username: 'DVMXWTND',
        password: 'R7DKR35K',
        kind: SessyKind.p1,
      ).read();
      expect(p.gridW, 2250);
      await expectLater(
        SessyReader(
          '127.0.0.1',
          port: server.port,
          username: 'DVMXWTND',
          password: 'wrong',
        ).read(),
        throwsA(
          isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)
              .having((e) => e.toString(), 'text', isNot(contains('wrong'))),
        ),
      );
      expect(asked, [
        'GET /api/v1/power/status',
        'GET /api/v2/p1/details',
        'GET /api/v1/power/status',
      ]);
    });
    test('garbage bodies', () async {
      await httpBadBodies(
        (port) =>
            SessyReader('127.0.0.1', port: port, username: 'u', password: 'p'),
        validBody: jsonEncode(_status),
        checkValid: (r) => expect(r.batteryW, 1000),
      );
    });
    test('an address outside the home is refused', () async {
      await expectLater(
        SessyReader('8.8.8.8', username: 'u', password: 'p').read(),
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
