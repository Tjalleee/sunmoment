// 25 December 2026: stromleser.one (energieleser), an infrared reading head
// on an electricity meter, read only.
// [P] docs.stromleser.de/en/docs/stromleser-one/integrations/
// stromleser-one-local-api and /en/docs/shared/integrations/local-api (read
// that day): GET http://<ip>/v1/data, "No authentication required"; at most
// one request every 0.5 s (firmware before 1.4.30: every 3 s), else 429.
//   {"timestamp": "1761908828", "16.7.0": "3.000 W", …}
//   - every value is text with its unit, W or kW, as the meter sends it;
//   - 16.7.0 (or 16.7): "Positive values = import, negative = export";
//   - 1.7.0 import and 2.7.0 export; 15.7.0 has no sign and is not used;
//   - "Only values that your electricity meter actually sends will appear".
// The device id and the energy counters are never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A measurement older than this is no reading (the head sees no meter).
const kStromleserStaleAfter = Duration(minutes: 15);

class StromleserReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  StromleserReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'stromleser.one';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/v1/data'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /v1/data.
  static LiveReading parse(Map json, DateTime atUtc) {
    var w = _watts(json['16.7.0']) ?? _watts(json['16.7']);
    if (w == null) {
      final from = _watts(json['1.7.0']), back = _watts(json['2.7.0']);
      // A meter that says 0 taken and nothing about feeding in may feed in.
      if (from != null && (back != null || from > 0)) w = from - (back ?? 0);
    }
    if (w == null || w.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    var at = atUtc;
    final s = int.tryParse('${json['timestamp']}'.trim());
    if (s != null && s > 0 && s < 100000000000) {
      final own = DateTime.fromMillisecondsSinceEpoch(s * 1000, isUtc: true);
      if (own.isBefore(atUtc)) {
        if (atUtc.difference(own) > kStromleserStaleAfter) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
        }
        at = own;
      }
    }
    return LiveReading(at: at, source: 'stromleser.one', gridW: w);
  }

  static final _value = RegExp(r'^([+-]?\d+(?:\.\d+)?)\s*(W|kW)$');

  static double? _watts(Object? v) {
    if (v is! String) return null;
    final m = _value.firstMatch(v.trim());
    final d = m == null ? null : double.tryParse(m.group(1)!);
    if (d == null || !d.isFinite) return null;
    return m!.group(2) == 'kW' ? d * 1000 : d;
  }
}
