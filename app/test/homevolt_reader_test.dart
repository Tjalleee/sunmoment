// Homevolt (20 December 2026): GET /ems.json with the example answer of
// tibber/homevolt-local-api-doc API_DOCUMENTATION.md (verbatim), and the
// flat shape of API_DOCUMENTATION.yaml.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/homevolt.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// API_DOCUMENTATION.md, "GET /ems.json", **Response:** (verbatim).
const _example = r'''
{
  "$type": "ems_data",
  "ts": 1766130780,
  "ems": [
    {
      "ecu_id": "68b6b34cda94",
      "ecu_host": "",
      "ecu_version": "",
      "error": 0,
      "error_str": "No error",
      "op_state": 1,
      "op_state_str": "idle",
      "ems_info": {
        "protocol_version": 5,
        "fw_version": "v31.4",
        "rated_capacity": 13304,
        "rated_power": 6000,
        "rated_pv_power": 0,
        "model": "B6"
      },
      "bms_info": [
        {
          "fw_version": "v6",
          "serial_number": "80000274069924350025",
          "rated_cap": 6652,
          "id": 0,
          "battery_type": 1,
          "battery_type_str": "NMC 210 10A"
        },
        {
          "fw_version": "v6",
          "serial_number": "80000274089924410060",
          "rated_cap": 6652,
          "id": 1,
          "battery_type": 1,
          "battery_type_str": "NMC 210 10A"
        }
      ],
      "inv_info": {
        "fw_version": "V1.10-97.0",
        "serial_number": "F412FAE4F3EC"
      },
      "ems_config": {
        "grid_code_preset": 9,
        "grid_code_preset_str": "Sweden",
        "control_timeout": true
      },
      "inv_config": {
        "ffr_fstart_freq": 9900
      },
      "ems_control": {
        "mode_sel": 1,
        "mode_sel_str": "operational",
        "pwr_ref": 0,
        "freq_res_mode": 0,
        "freq_res_pwr_fcr_n": 0,
        "freq_res_pwr_fcr_d_up": 0,
        "freq_res_pwr_fcr_d_down": 0,
        "freq_res_pwr_ref_ffr": 0,
        "act_pwr_ch_lim": 6028,
        "act_pwr_di_lim": 0,
        "react_pwr_pos_limit": 7000,
        "react_pwr_neg_limit": 7000,
        "freq_test_seq": 0,
        "data_usage": 0,
        "allow_dfu": true
      },
      "ems_data": {
        "timestamp_ms": 1766130780000,
        "state": 4,
        "state_str": "Throttled",
        "info": 269,
        "info_str": [
          "EMS_INFO_FAN_STATE_ON",
          "EMS_INFO_CONNECTED_TO_BACKEND",
          "EMS_INFO_RTC_SYNCRONIZED",
          "EMS_INFO_LOW_POWER_MODE"
        ],
        "warning": 64,
        "warning_str": [
          "EMS_WARNING_UNDER_SOC_MIN_WARNING"
        ],
        "alarm": 0,
        "alarm_str": [],
        "phase_angle": 90,
        "frequency": 49998,
        "phase_seq": 1,
        "power": -7,
        "apparent_power": 7,
        "reactive_power": 0,
        "energy_produced": 3602110,
        "energy_consumed": 4050829,
        "sys_temp": 205,
        "avail_cap": 10817,
        "freq_res_state": 0,
        "soc_avg": 68
      },
      "bms_data": [
        {
          "energy_avail": 38,
          "cycle_count": 272,
          "soc": 70,
          "state": 5,
          "state_str": "Connected",
          "alarm": 0,
          "alarm_str": [],
          "tmin": 212,
          "tmax": 229
        },
        {
          "energy_avail": 36,
          "cycle_count": 271,
          "soc": 67,
          "state": 5,
          "state_str": "Connected",
          "alarm": 0,
          "alarm_str": [],
          "tmin": 214,
          "tmax": 237
        }
      ],
      "ems_prediction": {
        "avail_ch_pwr": 6028,
        "avail_di_pwr": 0,
        "avail_ch_energy": 10743,
        "avail_di_energy": 74,
        "avail_inv_ch_pwr": 6028,
        "avail_inv_di_pwr": 0,
        "avail_group_fuse_ch_pwr": 11040,
        "avail_group_fuse_di_pwr": 11040
      },
      "ems_voltage": {
        "l1": 2305,
        "l2": 2315,
        "l3": 2331,
        "l1_l2": 3997,
        "l2_l3": 4009,
        "l3_l1": 4032
      },
      "ems_current": {
        "l1": 0,
        "l2": 0,
        "l3": 0
      },
      "ems_aggregate": {
        "imported_kwh": 916.37,
        "exported_kwh": 4197.55
      },
      "error_cnt": 0
    },
    {
      "ecu_id": "188b0ec6106c",
      "ecu_host": "[2001:9B1:4447:F200:1A8B:EFF:FEC6:106C]:5259",
      "ecu_version": "",
      "error": 0,
      "error_str": "No error",
      "op_state": 1,
      "op_state_str": "idle",
      "ems_info": {
        "protocol_version": 5,
        "fw_version": "v31.4",
        "rated_capacity": 13304,
        "rated_power": 6000,
        "rated_pv_power": 0,
        "model": "B6"
      },
      "bms_info": [
        {
          "fw_version": "v4-44-g1413a7d",
          "serial_number": "80000274049924100024",
          "rated_cap": 6652,
          "id": 0,
          "battery_type": 1,
          "battery_type_str": "NMC 210 10A"
        },
        {
          "fw_version": "v4-44-g1413a7d",
          "serial_number": "80000274099925020047",
          "rated_cap": 6652,
          "id": 1,
          "battery_type": 1,
          "battery_type_str": "NMC 210 10A"
        }
      ],
      "inv_info": {
        "fw_version": "V1.10-97.0",
        "serial_number": "80000296119725083668"
      },
      "ems_config": {
        "grid_code_preset": 9,
        "grid_code_preset_str": "Sweden",
        "control_timeout": true
      },
      "inv_config": {
        "ffr_fstart_freq": 9900
      },
      "ems_control": {
        "mode_sel": 1,
        "mode_sel_str": "operational",
        "pwr_ref": 0,
        "freq_res_mode": 0,
        "freq_res_pwr_fcr_n": 0,
        "freq_res_pwr_fcr_d_up": 0,
        "freq_res_pwr_fcr_d_down": 0,
        "freq_res_pwr_ref_ffr": 0,
        "act_pwr_ch_lim": 6028,
        "act_pwr_di_lim": 0,
        "react_pwr_pos_limit": 7000,
        "react_pwr_neg_limit": 7000,
        "freq_test_seq": 0,
        "data_usage": 0,
        "allow_dfu": true
      },
      "ems_data": {
        "timestamp_ms": 1766130779000,
        "state": 4,
        "state_str": "Throttled",
        "info": 269,
        "info_str": [
          "EMS_INFO_FAN_STATE_ON",
          "EMS_INFO_CONNECTED_TO_BACKEND",
          "EMS_INFO_RTC_SYNCRONIZED",
          "EMS_INFO_LOW_POWER_MODE"
        ],
        "warning": 64,
        "warning_str": [
          "EMS_WARNING_UNDER_SOC_MIN_WARNING"
        ],
        "alarm": 0,
        "alarm_str": [],
        "phase_angle": 90,
        "frequency": 49996,
        "phase_seq": 1,
        "power": -3,
        "apparent_power": 3,
        "reactive_power": 0,
        "energy_produced": 1634915,
        "energy_consumed": 2126913,
        "sys_temp": 204,
        "avail_cap": 12216,
        "freq_res_state": 0,
        "soc_avg": 194
      },
      "bms_data": [
        {
          "energy_avail": 35,
          "cycle_count": 357,
          "soc": 59,
          "state": 5,
          "state_str": "Connected",
          "alarm": 0,
          "alarm_str": [],
          "tmin": 199,
          "tmax": 230
        },
        {
          "energy_avail": 202,
          "cycle_count": 142,
          "soc": 331,
          "state": 5,
          "state_str": "Connected",
          "alarm": 0,
          "alarm_str": [],
          "tmin": 198,
          "tmax": 218
        }
      ],
      "ems_prediction": {
        "avail_ch_pwr": 6028,
        "avail_di_pwr": 0,
        "avail_ch_energy": 11979,
        "avail_di_energy": 237,
        "avail_inv_ch_pwr": 6028,
        "avail_inv_di_pwr": 0,
        "avail_group_fuse_ch_pwr": 0,
        "avail_group_fuse_di_pwr": 0
      },
      "ems_voltage": {
        "l1": 2304,
        "l2": 2311,
        "l3": 2330,
        "l1_l2": 3995,
        "l2_l3": 4002,
        "l3_l1": 4031
      },
      "ems_current": {
        "l1": 0,
        "l2": 0,
        "l3": 0
      },
      "ems_aggregate": {
        "imported_kwh": 1211.98,
        "exported_kwh": 1599.11
      },
      "error_cnt": 0,
      "peer": {
        "last_seq": 629530,
        "last_timestamp_ms": 1766130780286,
        "last_decrypt_age_ms": 517,
        "last_encrypt_age_ms": 575
      }
    }
  ],
  "aggregated": {
    "error": 0,
    "error_str": "No error",
    "op_state": 1,
    "op_state_str": "idle",
    "ems_control": {
      "mode_sel": 1,
      "mode_sel_str": "operational",
      "pwr_ref": 0,
      "freq_res_mode": 0,
      "freq_res_pwr_fcr_n": 0,
      "freq_res_pwr_fcr_d_up": 0,
      "freq_res_pwr_fcr_d_down": 0,
      "freq_res_pwr_ref_ffr": 0,
      "act_pwr_ch_lim": 12056,
      "act_pwr_di_lim": 0,
      "react_pwr_pos_limit": 14000,
      "react_pwr_neg_limit": 14000,
      "freq_test_seq": 0,
      "data_usage": 0,
      "allow_dfu": true
    },
    "ems_data": {
      "timestamp_ms": 1766130780000,
      "state": 4,
      "state_str": "Throttled",
      "info": 269,
      "info_str": [
        "EMS_INFO_FAN_STATE_ON",
        "EMS_INFO_CONNECTED_TO_BACKEND",
        "EMS_INFO_RTC_SYNCRONIZED",
        "EMS_INFO_LOW_POWER_MODE"
      ],
      "warning": 64,
      "warning_str": [
        "EMS_WARNING_UNDER_SOC_MIN_WARNING"
      ],
      "alarm": 0,
      "alarm_str": [],
      "phase_angle": 90,
      "frequency": 49997,
      "phase_seq": 1,
      "power": -10,
      "apparent_power": 10,
      "reactive_power": 0,
      "energy_produced": 5237025,
      "energy_consumed": 6177742,
      "sys_temp": 204,
      "avail_cap": 23033,
      "freq_res_state": 0,
      "soc_avg": 131
    },
    "ems_prediction": {
      "avail_ch_pwr": 12056,
      "avail_di_pwr": 0,
      "avail_ch_energy": 22722,
      "avail_di_energy": 311,
      "avail_inv_ch_pwr": 12056,
      "avail_inv_di_pwr": 0,
      "avail_group_fuse_ch_pwr": 11040,
      "avail_group_fuse_di_pwr": 11040
    }
  },
  "sensors": [
    {
      "function": "battery",
      "sensor_type": "ems",
      "euid": "000068b6b34cda94",
      "interface": 0,
      "available": true,
      "rssi": 0,
      "average_rssi": 0,
      "pdr": 0,
      "phase": [
        {
          "voltage": 230.5,
          "amp": 0,
          "power": 0,
          "pf": 0
        },
        {
          "voltage": 231.5,
          "amp": 0,
          "power": 0,
          "pf": 0
        },
        {
          "voltage": 233.1,
          "amp": 0,
          "power": 0,
          "pf": 0
        }
      ],
      "frequency": 50,
      "total_power": -7,
      "energy_imported": 916.37,
      "energy_exported": 4197.55,
      "timestamp": 1766130780000,
      "timestamp_str": "2025-12-19 08:53:00.000"
    },
    {
      "function": "solar",
      "sensor_type": "pulse_ct",
      "node_id": 3,
      "euid": "9035eafffe2b0d31",
      "interface": 7,
      "available": true,
      "rssi": -87,
      "average_rssi": -86.65,
      "pdr": 100,
      "phase": [
        {
          "voltage": 230.4,
          "amp": 0.12,
          "power": 6.63,
          "pf": 0.24
        },
        {
          "voltage": 231.1,
          "amp": 0,
          "power": 0,
          "pf": 0
        },
        {
          "voltage": 233,
          "amp": 0,
          "power": 0,
          "pf": 0
        }
      ],
      "frequency": 49.95,
      "total_power": 6,
      "energy_imported": 13292.32,
      "energy_exported": 12.85,
      "timestamp": 1766130776133,
      "timestamp_str": "2025-12-19 08:52:56.133"
    },
    {
      "function": "grid",
      "sensor_type": "pulse_ct",
      "node_id": 1,
      "euid": "a46dd4fffee4dd49",
      "interface": 7,
      "available": true,
      "rssi": -81,
      "average_rssi": -81.46,
      "pdr": 100,
      "phase": [
        {
          "voltage": 230.4,
          "amp": 10.16,
          "power": 2235.02,
          "pf": 0.95
        },
        {
          "voltage": 231.2,
          "amp": 2.13,
          "power": 164.78,
          "pf": 0.34
        },
        {
          "voltage": 233,
          "amp": 4.73,
          "power": 882.42,
          "pf": 0.8
        }
      ],
      "frequency": 49.95,
      "total_power": 3282,
      "energy_imported": 8337.99,
      "energy_exported": 7485,
      "timestamp": 1766130778131,
      "timestamp_str": "2025-12-19 08:52:58.131"
    },
    {
      "function": "load",
      "sensor_type": "virtual",
      "euid": "0000000000000000",
      "interface": 0,
      "available": true,
      "rssi": 0,
      "average_rssi": 0,
      "pdr": 0,
      "phase": [
        {
          "voltage": 230.4,
          "amp": 10.28,
          "power": -2369.15,
          "pf": -1
        },
        {
          "voltage": 231.2,
          "amp": 2.13,
          "power": -491.87,
          "pf": -1
        },
        {
          "voltage": 233,
          "amp": 4.73,
          "power": -1101.56,
          "pf": -1
        }
      ],
      "frequency": 49.95,
      "total_power": -3278,
      "energy_imported": 489.16,
      "energy_exported": 14019.34,
      "timestamp": 1766130780000,
      "timestamp_str": "2025-12-19 08:53:00.000"
    },
    {
      "function": "battery",
      "sensor_type": "ems",
      "euid": "0000188b0ec6106c",
      "interface": 0,
      "available": true,
      "rssi": 0,
      "average_rssi": 0,
      "pdr": 0,
      "phase": [
        {
          "voltage": 230.4,
          "amp": 0,
          "power": 0,
          "pf": 0
        },
        {
          "voltage": 231.1,
          "amp": 0,
          "power": 0,
          "pf": 0
        },
        {
          "voltage": 233,
          "amp": 0,
          "power": 0,
          "pf": 0
        }
      ],
      "frequency": 50,
      "total_power": -3,
      "energy_imported": 1211.98,
      "energy_exported": 1599.11,
      "timestamp": 1766130779000,
      "timestamp_str": "2025-12-19 08:52:59.000"
    }
  ]
}
''';

Map<String, dynamic> _ex() => jsonDecode(_example) as Map<String, dynamic>;

void main() {
  group('Homevolt parse [P]', () {
    test('the docs example: battery, grid, solar; no SoC (a pack at 331)', () {
      final r = HomevoltReader.parse(_ex(), _at);
      expect(r.batteryW, -10, reason: 'aggregated.ems_data.power');
      expect(r.gridW, 3282, reason: 'sensor "grid" total_power');
      expect(r.pvW, 6, reason: 'sensor "solar" total_power');
      expect(
        r.batterySocPct,
        isNull,
        reason: 'soc 331 and soc_avg 131 are not percentages',
      );
      expect(r.source, 'Homevolt');
    });
    test('valid packs: the SoC weighted by rated_cap', () {
      final j = _ex();
      ((j['ems'] as List)[1]['bms_data'] as List)[1]['soc'] = 61;
      expect(
        HomevoltReader.parse(j, _at).batterySocPct,
        closeTo((70 + 67 + 59 + 61) / 4, 1e-9),
      );
      ((j['ems'] as List)[0]['bms_info'] as List)[0]['rated_cap'] = 13304;
      expect(
        HomevoltReader.parse(j, _at).batterySocPct,
        closeTo((70 * 2 + 67 + 59 + 61) / 5, 1e-9),
      );
      ((j['ems'] as List)[0]['bms_info'] as List).clear();
      expect(
        HomevoltReader.parse(j, _at).batterySocPct,
        closeTo((70 + 67 + 59 + 61) / 4, 1e-9),
        reason: 'without every rated_cap: the plain mean',
      );
    });
    test('no aggregated block: the battery sensors summed', () {
      final j = _ex()..remove('aggregated');
      expect(HomevoltReader.parse(j, _at).batteryW, -10);
    });
    test('an unavailable grid sensor is left out', () {
      final j = _ex();
      for (final s in j['sensors'] as List) {
        if (s['function'] == 'grid') s['available'] = false;
      }
      expect(HomevoltReader.parse(j, _at).gridW, isNull);
    });
    test('the flat shape of the YAML schema', () {
      final r = HomevoltReader.parse({
        'timestamp': 1766130780,
        'battery_soc': 68,
        'battery_power': 1200,
        'solar_power': -3,
        'grid_power': -450,
        'load_power': 700,
      }, _at);
      expect(r.batterySocPct, 68);
      expect(r.batteryW, 1200, reason: 'positive=discharge');
      expect(r.gridW, -450, reason: 'positive=import');
      expect(r.pvW, 0, reason: 'a small minus is 0');
    });
    test('nothing usable is no reading', () {
      for (final bad in [
        <String, Object?>{},
        {'battery_soc': 140, 'grid_power': 'x'},
        {'battery_power': double.nan, 'solar_power': -5000},
        {'sensors': [], 'ems': []},
      ]) {
        expect(
          () => HomevoltReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
        );
      }
    });
  });

  group('Homevolt read()', () {
    test(
      'GET /ems.json with Basic admin:<password>; 401 is the login',
      () async {
        allowTestLoopback();
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final asked = <String>[];
        server.listen((rq) async {
          asked.add('${rq.method} ${rq.uri.path}');
          final ok =
              rq.headers.value('authorization') ==
              'Basic ${base64.encode(utf8.encode('admin:s3cret'))}';
          rq.response.statusCode = ok ? 200 : 401;
          rq.response.write(ok ? _example : '');
          await rq.response.close();
        });
        final r = await HomevoltReader(
          '127.0.0.1',
          port: server.port,
          password: 's3cret',
        ).read();
        expect(r.gridW, 3282);
        await expectLater(
          HomevoltReader(
            '127.0.0.1',
            port: server.port,
            password: 'nope',
          ).read(),
          throwsA(
            isA<DeviceException>()
                .having((e) => e.fault, 'fault', DeviceFault.expired)
                .having((e) => e.toString(), 'text', isNot(contains('nope'))),
          ),
        );
        expect(asked, ['GET /ems.json', 'GET /ems.json']);
      },
    );
    test('garbage bodies', () async {
      await httpBadBodies(
        (port) => HomevoltReader('127.0.0.1', port: port, password: 'p'),
        validBody: _example,
        checkValid: (r) => expect(r.pvW, 6),
      );
    });
  });
}
