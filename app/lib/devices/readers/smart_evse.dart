// 25 December 2026: a SmartEVSE v3 charger, read only.
// [P] the project's own documents, github.com/dingo35/SmartEVSE-3.5 (MIT,
// read that day): internal notes, "GET: /settings"; internal notes,
// "EV METER": "Disabled: No EV meter connected"; the answer's fields in
// SmartEVSE-3/src/esp32.cpp:
//   ev_meter.description           the kind of meter, "Disabled" without
//   ev_meter.import_active_power   W
// Without an EV meter the power stays 0 while a car charges, so that is no
// reading. Its mains meter gives only currents, so no grid value.
// Only GET /settings; never a POST (that changes the charger).
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class SmartEvseReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  SmartEvseReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'SmartEVSE';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/settings'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /settings.
  static LiveReading parse(Map json, DateTime atUtc) {
    final m = json['ev_meter'];
    if (m is Map && m['description'] == 'Disabled') {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no ev meter');
    }
    final ev = m is Map ? evOrZero(numOrNull(m['import_active_power'])) : null;
    if (ev == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'SmartEVSE', evChargeW: ev);
  }
}
