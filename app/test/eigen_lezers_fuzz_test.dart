// Job 4 (own checks, 20 December 2026): every reader's parse, fed broken
// variants of a real answer (test/fixtures/devices and the IAMMETER
// simulator answer of iammeter_simulator_test.dart). The contract
// (lib/devices/device_reader.dart): a LiveReading with finite, plausible
// numbers, or a DeviceException. Never another error (a TypeError would
// reach the screen as a crash or as the wrong fault), never NaN/Infinity.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/homewizard_v1.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';

final _at = DateTime.utc(2027, 6, 21, 12);

Map _fixture(String name) => jsonDecode(
    File('test/fixtures/devices/$name').readAsStringSync()) as Map;

const _iammeter = {
  'method': 'uploadsn',
  'mac': 'B0F8933D0AA4',
  'version': '1.75.77',
  'server': 'em',
  'SN': 'WEM3080',
  'Data': [228.4, 3.17, 690, 5114.61, 1294.58, 50.02, 0.95],
};

/// Weird values a broken or strange device could send for any field.
final _weird = <Object?>[
  null,
  'x',
  '',
  'NaN',
  '1e400',
  -1e308,
  1e308,
  double.maxFinite,
  -0.0,
  true,
  <Object?>[],
  <String, Object?>{},
  <Object?>[1, 2],
  9007199254740993,
];

/// Every variant: one leaf replaced by each weird value, one key dropped,
/// one list emptied.
Iterable<Object?> _variants(Object? node) sync* {
  for (final w in _weird) {
    yield w;
  }
  if (node is Map) {
    for (final k in node.keys) {
      yield {...node}..remove(k);
      for (final v in _variants(node[k])) {
        yield {...node, k: v};
      }
    }
  } else if (node is List && node.isNotEmpty) {
    yield <Object?>[];
    for (var i = 0; i < node.length; i++) {
      for (final v in _variants(node[i])) {
        yield [...node]..[i] = v;
      }
    }
  }
}

void _checkReading(LiveReading r, String what) {
  for (final (name, v) in [
    ('gridW', r.gridW),
    ('pvW', r.pvW),
    ('batteryW', r.batteryW),
    ('batterySocPct', r.batterySocPct),
    ('batteryWh', r.batteryWh),
  ]) {
    if (v == null) continue;
    expect(v.isFinite, isTrue, reason: '$what: $name = $v');
    expect(v.abs(), lessThanOrEqualTo(1e7), reason: '$what: $name = $v');
  }
  final soc = r.batterySocPct;
  if (soc != null) {
    expect(soc, inInclusiveRange(0, 100), reason: '$what: soc $soc');
  }
}

void main() {
  final readers = <String, (Map, LiveReading Function(Map))>{
    'APsystems EZ1': (
      _fixture('apsystems_getoutputdata.json'),
      (j) => ApsystemsEz1Reader.parse(j, _at)
    ),
    'Fronius GEN24': (
      _fixture('fronius_powerflow_gen24_primo.json'),
      (j) => FroniusSolarApiReader.parse(j, _at)
    ),
    'Fronius hybrid': (
      _fixture('fronius_powerflow_hybrid.json'),
      (j) => FroniusSolarApiReader.parse(j, _at)
    ),
    'HomeWizard v1': (
      _fixture('homewizard_v1_data_p1_1fase.json'),
      (j) => HomeWizardV1Reader.parse(j, _at)
    ),
    'HomeWizard v2': (
      _fixture('homewizard_v2_measurement_p1_1fase.json'),
      (j) => HomeWizardV2Reader.parse(j, _at)
    ),
    'Marstek': (
      _fixture('marstek_es_getstatus.json'),
      (j) => MarstekUdpReader.parse(j, _at)
    ),
    'OpenDTU': (
      _fixture('opendtu_livedata_status.json'),
      (j) => OpenDtuReader.parse(j, _at)
    ),
    'Shelly EM': (
      _fixture('shelly_em_getstatus.json'),
      (j) => ShellyEmReader.parse(j, 'total_act_power', _at)
    ),
    'Shelly EM1': (
      _fixture('shelly_em1_getstatus.json'),
      (j) => ShellyEmReader.parse(j, 'act_power', _at)
    ),
    'Zendure': (
      _fixture('zendure_properties_report.json'),
      (j) => ZendureLocalReader.parse(j, _at)
    ),
    'IAMMETER': (_iammeter, (j) => IammeterReader.parse(j, _at)),
  };

  for (final MapEntry(key: name, value: (sample, parse)) in readers.entries) {
    test('$name: every broken variant reads or says unknownAnswer', () {
      _checkReading(parse(sample), '$name sample');
      var n = 0, ok = 0, refused = 0;
      final other = <String>[];
      for (final v in _variants(sample)) {
        if (v is! Map) continue;
        n++;
        try {
          _checkReading(parse(v), '$name variant $n');
          ok++;
        } on DeviceException {
          refused++;
        } on TestFailure {
          rethrow;
        } catch (e) {
          if (other.length < 5) other.add('${e.runtimeType}: $e');
        }
      }
      expect(other, isEmpty, reason: '$name: $n variants');
      // ignore: avoid_print
      print('$name: $n variants, $ok read, $refused refused');
    });
  }
}
