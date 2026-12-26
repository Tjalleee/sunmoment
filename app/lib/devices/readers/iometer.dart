// 25 December 2026: the IOmeter bridge, an infrared reading head on a
// German electricity meter, read only.
// [P] the maker's own client, pypi.org/project/iometer 1.0.3 (IOmeter GmbH,
// MIT; reading.py, client.py and README read that day):
//   GET http://<bridge>/v1/reading, no login:
//   {"__typename": "iometer.reading.v1", "installationId": …, "meter":
//    {"number": …, "reading": {"time": "…Z", "registers":
//     [{"obis": "01-00:10.07.00*ff", "value": …, "unit": "W"}, …]}}}
//   - 10.07.00 (OBIS 16.7.0): the power now, in W; + from the grid, −
//     feeding in (the sum over the phases with its sign);
//   - "it is missing in some meters. These meters falsely report 24.07.00
//     OBIS as current power"; 24/38/4c.07.00 are otherwise the phases.
// The meter's number and its energy counters are never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A reading older than this is no reading (the head sees no meter).
const kIometerStaleAfter = Duration(minutes: 15);

const _total = '01-00:10.07.00*ff';
const _phases = [
  '01-00:24.07.00*ff',
  '01-00:38.07.00*ff',
  '01-00:4c.07.00*ff',
];

class IometerReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  IometerReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'IOmeter';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/v1/reading'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /v1/reading.
  static LiveReading parse(Map json, DateTime atUtc) {
    final meter = json['meter'];
    final reading = meter is Map ? meter['reading'] : null;
    final registers = reading is Map ? reading['registers'] : null;
    final w = registers is List ? _watts(registers) : null;
    if (w == null || w.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    var at = atUtc;
    final time = (reading as Map)['time'];
    final own = time is String ? DateTime.tryParse(time)?.toUtc() : null;
    if (own != null && own.isBefore(atUtc)) {
      if (atUtc.difference(own) > kIometerStaleAfter) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
      }
      at = own;
    }
    return LiveReading(at: at, source: 'IOmeter', gridW: w);
  }

  static double? _watts(List registers) {
    double? of(String obis) {
      for (final r in registers) {
        if (r is! Map || '${r['obis']}'.toLowerCase() != obis) continue;
        final v = numOrNull(r['value']);
        if (v == null || !v.isFinite) return null;
        return switch (r['unit']) {
          'W' => v,
          'kW' => v * 1000,
          _ => null,
        };
      }
      return null;
    }

    if (of(_total) case final w?) return w;
    final l = [for (final p in _phases) of(p)];
    // All three phases: their sum. Only the first: the meters that name
    // their total so. Two of three is half an answer.
    if (l[1] == null && l[2] == null) return l[0];
    if (l.contains(null)) return null;
    return l[0]! + l[1]! + l[2]!;
  }
}
