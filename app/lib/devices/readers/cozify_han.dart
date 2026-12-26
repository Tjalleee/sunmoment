// 25 December 2026: the Cozify HAN reader on a Nordic meter's HAN/P1 port,
// read only.
// [P] the maker's OpenAPI specification "Cozify Han API 1.0",
// cozify.github.io/docs/files/han-1.0.yaml (Apache 2.0, read that day):
//   GET /meter, no login for reading ("security: - {}"):
//   {"type": "HAN_METER_MESSAGE", "ts": <ms>, "pi": [total, L1, L2, L3],
//    "pe": [total, L1, L2, L3], …}
//   - pi "Active power import/consumption in W. First item is total";
//   - pe "Active power export/overproduction in W. First item is total";
//   - ts "Unix timestamp in milliseconds when the HAN reader received the
//     meter message";
//   - 503: "HAN reader has not received any data from the electricity
//     meter yet".
// `p` is deprecated there and not used; the energy counters are never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A meter message older than this is no reading (the cable is loose).
const kCozifyStaleAfter = Duration(minutes: 15);

class CozifyHanReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  CozifyHanReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Cozify';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/meter'),
        timeout: timeout);
    if (status == 503) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no meter data');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /meter.
  static LiveReading parse(Map json, DateTime atUtc) {
    double? first(Object? l) {
      final v = l is List && l.isNotEmpty ? numOrNull(l.first) : null;
      return v != null && v.isFinite && v >= 0 && v <= kLiveMaxW ? v : null;
    }

    final from = first(json['pi']), back = first(json['pe']);
    if (from == null || back == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    var at = atUtc;
    final ts = numOrNull(json['ts']);
    if (ts != null && ts > 0 && ts < 1e14) {
      final own = DateTime.fromMillisecondsSinceEpoch(ts.round(), isUtc: true);
      if (own.isBefore(atUtc)) {
        if (atUtc.difference(own) > kCozifyStaleAfter) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
        }
        at = own;
      }
    }
    return LiveReading(at: at, source: 'Cozify', gridW: from - back);
  }
}
