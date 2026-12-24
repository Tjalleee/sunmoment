// Koppel-9 D (23 Dec 2026): every reader fed with an answer a REAL device
// gave (recorded by someone else and published with a licence that allows
// it), or the maker's own literal example. Each fixture's source and
// licence are in test/fixtures/devices/<brand>/SOURCE.txt and in
// internal notes.
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/goodwe_modbus.dart';
import 'package:sunmoment/devices/readers/neurio.dart';
import 'package:sunmoment/devices/readers/ecoflow_modbus.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart';
import 'package:sunmoment/devices/readers/senec_connect.dart';
import 'package:sunmoment/devices/readers/fox_ess_cloud.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/bluetti_modbus.dart';
import 'package:sunmoment/devices/modbus/modbus_tcp_client.dart' show WordOrder;
import 'package:sunmoment/devices/readers/sunspec_reader.dart';

import 'review_reader_test_support.dart';
import 'package:sunmoment/devices/readers/youless.dart';
import 'package:sunmoment/devices/readers/wattwaechter.dart';
import 'package:sunmoment/devices/readers/nrgkick.dart';
import 'package:sunmoment/devices/readers/indevolt.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';
import 'package:sunmoment/devices/readers/peblar.dart';

final _at = DateTime.utc(2026, 12, 23, 12);

String _fixture(String path) =>
    File('test/fixtures/devices/$path').readAsStringSync();

/// The 16-bit registers in a GoodWe "AA55" Modbus answer as the `goodwe`
/// library records them: AA 55, unit, function 03, byte count, data, CRC.
List<int> _aa55Registers(String hex) {
  final b = [
    for (var i = 0; i + 1 < hex.trim().length; i += 2)
      int.parse(hex.trim().substring(i, i + 2), radix: 16),
  ];
  if (b[0] != 0xAA || b[1] != 0x55 || b[3] != 0x03) {
    throw StateError('not an AA55 0x03 answer');
  }
  final n = b[4];
  return [for (var i = 0; i < n; i += 2) (b[5 + i] << 8) | b[6 + i]];
}

void main() {
  group('GoodWe (goodwe library, GW20K-ET, MIT)', () {
    // Blocks as the library reads them: running data from 35100, MPPT data
    // from 35301, meter data from 36000, battery info from 37000.
    final running = _aa55Registers(_fixture('goodwe/GW20K-ET_running_data.hex'));
    final mppt = _aa55Registers(_fixture('goodwe/GW20K-ET_mppt_data.hex'));
    final meter = _aa55Registers(_fixture('goodwe/GW20K-ET_meter_data.hex'));
    final battery = _aa55Registers(_fixture('goodwe/GW20K-ET_battery_info.hex'));
    List<int> at(List<int> block, int start, int a, int n) =>
        block.sublist(a - start, a - start + n);

    test('the blocks have the lengths the library asked for', () {
      expect(running.length, 125);
      expect(mppt.length, 61);
      expect(meter.length, 125);
      expect(battery.length, 24);
    });

    test('PV 2095 W, battery charging 153 W at 100 %, 1556 W fed in', () {
      final r = GoodWeModbusReader.parse(
        pv: at(mppt, 35301, kGoodWePvTotalPower, 2),
        battery: at(running, 35100, kGoodWeBattery1Power, 3),
        soc: at(battery, 37000, kGoodWeBms1Soc, 1),
        meter: at(meter, 36000, kGoodWeMeterTotalActivePower, 2),
        at: _at,
      );
      // tests/test_et.py: ppv_total 2095, pbattery1 −153 (mode 3 Charge),
      // battery_soc 100, meter_active_power_total 1556 "Exporting".
      expect(r.pvW, 2095);
      expect(r.batteryW, -153);
      expect(r.batterySocPct, 100);
      expect(r.gridW, -1556);
      // The library's own check: house = PV + battery − export = 386 W.
      expect(r.pvW! + r.batteryW! + r.gridW!, 386);
    });
  });

  group('Neurio (chmorgan/neurio, real sensor at night, MPL-2.0)', () {
    final json = jsonDecode(_fixture('neurio/current_sample_night.json'));
    final at = DateTime.utc(2017, 6, 26, 0, 30, 30);

    test('NET +2555 W is taken from the grid; −6 W of panels is 0', () {
      final r = NeurioReader.parse(json as Object, at);
      expect(r.gridW, 2555);
      expect(r.pvW, 0);
      // A sensor clock before 2020 is not trusted: the phone's time.
      expect(r.at, at);
      // The sensor's own sums: CONSUMPTION 2549 = NET 2555 + GENERATION −6.
    });

    test('the import counter of NET is far above its export counter', () {
      final net = ((json as Map)['channels'] as List)
          .cast<Map>()
          .firstWhere((c) => c['type'] == 'NET');
      expect(net['eImp_Ws'] as int, greaterThan(30 * (net['eExp_Ws'] as int)));
    });
  });

  group('EcoFlow (EcoFlow Local API guide, register list)', () {
    if (!export_io.File('test/fixtures/devices/ecoflow/local_api_s2_registers.json').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs test/fixtures/devices/ecoflow/local_api_s2_registers.json, which is not in the open export'));
      return;
    }
    final doc = jsonDecode(_fixture('ecoflow/local_api_s2_registers.json'))
        as Map<String, dynamic>;
    final regs = {
      for (final r in (doc['registers'] as List).cast<Map>())
        r['name'] as String: r,
    };
    List<int> f32(double v) {
      final b = ByteData(4)..setFloat32(0, v);
      return [b.getUint16(0), b.getUint16(2)];
    }

    test('the addresses read are the ones in the guide', () {
      expect(
        kEcoflowAddressOffset + kEcoflowFlowStart,
        regs['System consumption power']!['address'],
      );
      expect(kEcoflowAddressOffset + 0x0208, regs['System grid power']!['address']);
      expect(kEcoflowAddressOffset + 0x020C, regs['System battery power']!['address']);
      expect(kEcoflowAddressOffset + 0x020E, regs['System SOC']!['address']);
      expect(
        kEcoflowAddressOffset + kEcoflowMasterFlag,
        regs['System master flag']!['address'],
      );
      expect(regs['System grid power']!['data_type'], 'FLOAT');
    });

    test('grid "Positive for grid import", battery "Positive for charging"',
        () {
      expect(
        regs['System grid power']!['description'],
        contains('Positive for grid import'),
      );
      expect(
        regs['System battery power']!['description'],
        contains('Positive for charging'),
      );
      final r = EcoflowModbusReader.parse([
        ...f32(1300), // consumption
        ...f32(500), // grid: 500 W imported
        ...f32(0), // PV
        ...f32(800), // battery: 800 W charging
        55,
      ], _at);
      expect(r.gridW, closeTo(500, 1e-3)); // + taken from the grid
      expect(r.batteryW, closeTo(-800, 1e-3)); // − charging in the app
      expect(r.batterySocPct, 55);
    });
  });

  group("Solakon ONE (Solakon's own integration, MIT)", () {
    final txt = _fixture('solakon/integration_registers.txt');
    int addr(String key) => int.parse(
          RegExp('"$key": \\{"address": (\\d+)').firstMatch(txt)!.group(1)!,
        );

    test('the registers read are the ones Solakon reads', () {
      expect(addr('total_pv_power'), kSolakonRegPv);
      expect(addr('meter_collection_active_power'), kSolakonRegMeter);
      expect(addr('battery_power'), kSolakonRegBattery1Power);
      expect(addr('bms1_soc'), kSolakonRegSoc);
      expect(txt, contains('(registers[0] << 16) | registers[1]'));
    });

    test('meter + is export, battery + is charging, high word first', () {
      expect(txt, contains('positive = exporting to the grid'));
      expect(txt, contains('val > 0'));
      List<int> i32(int v) => [(v >> 16) & 0xFFFF, v & 0xFFFF];
      final r = SolakonOneReader.parse(
        _at,
        pv: i32(1200),
        battery: i32(400), // 400 W charging
        soc: [71],
        meter: i32(-250), // 250 W imported
      );
      expect(r.pvW, 1200);
      expect(r.batteryW, -400);
      expect(r.gridW, 250);
      expect(r.batterySocPct, 71);
    });
  });

  group('SENEC.Connect (OpenAPI document; recorded answers, Apache-2.0)', () {
    final api = jsonDecode(_fixture('senec/openapi_example.json')) as Map;
    final systems =
        jsonDecode(_fixture('senec/device_data_general_4_systems.json')) as List;

    test('the API says W, grid + from the grid', () {
      final d = api['descriptions'] as Map;
      expect((d['MeterData'] as Map)['grid_power'],
          contains('+ from grid, − to grid) in watt (W)'));
      expect((d['BatteryData'] as Map)['power'], contains('in watt (W)'));
      final r = SenecConnectReader.parse(api['example'], _at);
      expect(r.gridW, closeTo(-850.1, 1e-9)); // fed in
      expect(r.pvW, closeTo(570.6, 1e-9));
      expect(r.batteryW, closeTo(1240, 1e-9)); // −1240 on SENEC
      expect(r.batterySocPct, 73);
    });

    test('real systems: battery + is charging (PV − house ≈ battery)', () {
      // System 2: PV 6210.9 W, house 468.8 W, grid 0 → about 5742 W left,
      // and SENEC says battery power +5771.5: charging.
      final s2 = SenecConnectReader.parse([systems[1]], _at);
      expect(s2.pvW, closeTo(6210.9375, 1e-6));
      expect(s2.gridW, 0);
      expect(s2.batteryW, closeTo(-5771.4844, 1e-6));
      expect(s2.batterySocPct, 66);
      // System 4: PV 1523.4 + grid 14.6 − house 410.2 ≈ 1128 W; +1142.6.
      final s4 = SenecConnectReader.parse([systems[3]], _at);
      expect(s4.gridW, closeTo(14.6484375, 1e-9));
      expect(s4.batteryW, closeTo(-1142.5781, 1e-6));
      final balance = s4.pvW! + s4.gridW! + s4.batteryW! - 410.15625;
      expect(balance.abs(), lessThan(50));
    });

    test('a system with only grid_power (no production) still reads', () {
      final r = SenecConnectReader.parse(systems, _at); // the first one
      expect(r.gridW, 0);
      expect(r.pvW, isNull);
      expect(r.batteryW, 0);
      expect(r.batterySocPct, 24);
    });
  });

  group('Fox ESS (real real/query answer, ioBroker.foxesscloud, MIT)', () {
    final json = jsonDecode(_fixture('foxess/real_query_ioBroker.json'));

    test('kW powers become W; grid = consumption − feed-in; SoC_1', () {
      final r = FoxEssCloudReader.parse(json, _at);
      // gridConsumptionPower 3.033 kW, feedinPower 0, pvPower 0, battery
      // charge 0 and discharge 0, "SoC_1" 10 % (in the evening).
      expect(r.gridW, closeTo(3033, 1e-6));
      expect(r.pvW, 0);
      expect(r.batteryW, 0);
      expect(r.batterySocPct, 10);
    });

    test('the variables asked include SoC_1', () {
      expect(kFoxVariables, containsAll(['SoC', 'SoC_1']));
    });
  });

  group('Victron VRM (public demo installation, captured, MIT)', () {
    final json = jsonDecode(_fixture('victron_vrm/demo_extended_records.json'))
        as Map;

    test('system SoC; battery power from V × I when Power is missing', () {
      final r = VictronVrmReader.parse({'records': json['records']}, _at);
      expect(r.batterySocPct, closeTo(99.8, 1e-9));
      // 13.39 V × −1.6 A = −21.4 W on Victron (− discharging) → + here.
      expect(r.batteryW, closeTo(21.424, 1e-6));
      expect(r.gridW, isNull); // a boat: no grid meter in these records
      // The record's own time (seconds since 1970), not the phone's.
      expect(r.at, DateTime.fromMillisecondsSinceEpoch(1796664652000,
          isUtc: true));
    });
  });

  group('SunStrong PVS (maker documentation samples, MIT)', () {
    final samples =
        (jsonDecode(_fixture('sunstrong/livedata_localapi_examples.json'))
                as List)
            .cast<Map>();

    test('both samples: kW → W, + import, + discharging, soc fraction', () {
      final a = SunStrongPvsReader.parse(samples[0], _at);
      expect(a.gridW, closeTo(674.694, 1e-6));
      expect(a.pvW, closeTo(15.622, 1e-6));
      expect(a.batteryW, closeTo(1186, 1e-6));
      expect(a.batterySocPct, closeTo(86, 1e-9));
      for (final s in samples) {
        final r = SunStrongPvsReader.parse(s, _at);
        final load = double.parse(s['/sys/livedata/site_load_p'] as String);
        // house = PV + grid + battery (the maker's own numbers add up)
        expect((r.pvW! + r.gridW! + r.batteryW!) / 1000, closeTo(load, 0.01));
      }
    });

    test('a soc already in % is not multiplied again', () {
      final r = SunStrongPvsReader.parse(
          {'/sys/livedata/net_p': '0.1', '/sys/livedata/soc': '86'}, _at);
      expect(r.batterySocPct, 86);
    });
  });

  group('Shelly (real device dumps, aioshelly / matterbridge-shelly, Apache-2.0)',
      () {
    test('Pro 3EM EM.GetStatus: total_act_power, the sum of the phases', () {
      final em = jsonDecode(_fixture('shelly/pro3em_em0_status_aioshelly.json'))
          as Map;
      final r = ShellyEmReader.parse(em, 'total_act_power', _at);
      expect(r.gridW, closeTo(558.965, 1e-9));
      final sum = (em['a_act_power'] as num) +
          (em['b_act_power'] as num) +
          (em['c_act_power'] as num);
      expect(sum, closeTo(r.gridW!, 0.1));
      expect(ShellyEmReader.parse(em, 'total_act_power', _at, flip: true).gridW,
          closeTo(-558.965, 1e-9));
    });

    test('EM Gen3 EM1.GetStatus id 0: act_power', () {
      final em = jsonDecode(_fixture('shelly/emg3_em1_status_matterbridge.json'))
          as Map;
      final r = ShellyEmReader.parse(em['em1:0'] as Map, 'act_power', _at);
      expect(r.gridW, closeTo(4.1, 1e-9));
    });
  });

  group('BLUETTI Balco 260 (registers captured from a real unit, HA core, '
      'Apache-2.0)', () {
    Map<int, int> regs(String f) => {
          for (final e in ((jsonDecode(_fixture('bluetti/$f')) as Map)['holding']
                  as Map)
              .entries)
            int.parse(e.key as String): e.value as int,
        };
    final inv = regs('balco260_registers.json');
    final pack = regs('balco260_pack_summary_registers.json');

    test('low word first: PV 57 W, grid 90 W, SoC 52 %, charging', () {
      final r = BluettiModbusReader.parseInverter(
        [for (var a = 50004; a < 50008; a++) inv[a]!],
        [for (var a = 51002; a < 51007; a++) pack[a]!],
        _at,
      );
      expect(r.pvW, 57); // HA: total_pv_input_power 57
      expect(r.gridW, 90); // HA: grid_input_power 90
      expect(r.batterySocPct, 52); // HA: total_battery_soc 52
      // 51006 = 1 "Charging": − in the app; 26.6 V × 26.4 A.
      expect(r.batteryW, closeTo(-702.24, 1e-6));
      // High word first would make the PV 3.7 MW and the grid 5.9 MW:
      // both dropped as nonsense, so no reading at all.
      expect(
        () => BluettiModbusReader.parseInverter(
          [for (var a = 50004; a < 50008; a++) inv[a]!],
          null,
          _at,
          order: WordOrder.highFirst,
        ),
        throwsA(isA<DeviceException>()),
      );
    });
  });

  group('SolarEdge SE10000H over SunSpec (captured register dump, HA core, '
      'Apache-2.0)', () {
    test('the real reader on the dump: inverter AC power 9490 W', () async {
      final dump = {
        for (final e in ((jsonDecode(_fixture('solaredge/se10000h.json'))
                    as Map)['holding'] as Map)
            .entries)
          int.parse(e.key as String): e.value as int,
      };
      // The dump has no model-chain headers: laid over it as HA's own
      // conftest.py does (model id, length), then the end marker.
      final regs = <int, int>{
        for (var a = 40000; a < 40300; a++) a: 0x8000,
        ...dump,
        40002: 1, 40003: 65,
        40070: 50,
        40121: 1, 40122: 65,
        40188: 203, 40189: 105,
        40296: 0xFFFF, 40297: 0,
      };
      final port = await fakeRegisters(regs);
      final reader = SunSpecReader('127.0.0.1',
          ports: [port], unitIds: const [1], brand: 'SolarEdge');
      final r = await reader.read();
      expect(r.pvW, 9490); // HA diagnostics: inverter ac_power 9490
      expect(r.gridW, isNull); // the meter's sign is not trusted
      expect(reader.info['manufacturer'], 'SolarEdge');
    });
  });

  group('Home Assistant test fixtures (Apache-2.0) through the app parsers',
      () {
    Object j(String f) => jsonDecode(_fixture(f)) as Object;

    test('YouLess /e (Enologic): pwr 2382 W taken, device time kept', () {
      final at = DateTime.utc(2021, 1, 29, 14, 5, 30);
      final r = YoulessReader.parse(j('youless/enologic.json'), at);
      expect(r.gridW, 2382);
      // tm 1611929119 = 2021-01-29 14:05:19 UTC, 11 s old.
      expect(r.at, DateTime.utc(2021, 1, 29, 14, 5, 19));
      // ps0 = 0 with S0 as solar: 0 W of panels, not no value.
      expect(
          YoulessReader.parse(j('youless/enologic.json'), at, s0IsSolar: true)
              .pvW,
          0);
    });

    test('Peblar /meter: PowerTotal 3185 W charging', () {
      final r = PeblarReader.parse(j('peblar/meter.json') as Map, _at);
      expect(r.evChargeW, 3185);
    });

    test('Zendure SolarFlow 2400 AC+: charging 220 W, PV 340 W, SoC 57',
        () {
      final r =
          ZendureLocalReader.parse(j('zendure/device_snapshot.json') as Map, _at);
      expect(r.pvW, 340);
      expect(r.batteryW, -220); // outputPackPower = into the pack: −
      expect(r.batterySocPct, 57);
    });

    test('INDEVOLT gen 2: 6000 = 0 W, 6002 = 92 %', () {
      final r = IndevoltReader.parse(j('indevolt/gen_2.json') as Map, _at);
      expect(r.batteryW, 0);
      expect(r.batterySocPct, 92);
    });

    test('NRGkick /values: total_active_power 11000 W', () {
      final r = NrgkickReader.parse(j('nrgkick/values_sensor.json') as Map, _at);
      expect(r.evChargeW, 11000);
    });

    test('WattWächter: 16.7.0 1500.5 W (hand-made values: no sign proof)', () {
      final at = DateTime.utc(2024, 1, 1, 0, 0, 5);
      final r =
          WattwaechterReader.parse(j('wattwaechter/meter_data.json') as Map, at);
      expect(r.gridW, 1500.5);
      expect(r.at, DateTime.utc(2024));
    });
  });
}
