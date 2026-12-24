// IAMMETER (19 December 2026; all connectors with a documented local
// interface): an IAMMETER WEM3080 (one phase) or WEM3080T / WEM3050T (three
// phases) as the grid meter, over its local JSON, read only.
// [P] IAMMETER's own pages (read 19 Dec 2026):
//   www.iammeter.com/newsshow/blog-fw-features: "Connect the meter to the
//   LAN and request data from its local IP address. These requests do not
//   require IAMMETER-Cloud." GET /api/monitorjson.
//   www.iammeter.com/newsshow/energy-meter-json-value: one phase "Data":
//   [voltage V, current A, active power W, forward kWh, reverse kWh];
//   three phases "Datas": three arrays [V, A, W, forward kWh, reverse kWh,
//   frequency, power factor].
// The pages give no sign for the active power (their examples have both
// signs) and no login. So: + is taken as from the grid, and the user can
// turn it around (DeviceConfig.flipSign); the test report shows the sign.
// A 401 is a password: the app does not log in (as Shelly). Never a
// write; the serial, MAC address and version in the answer are not kept.
// Not on the green list (config.dart) until IAMMETER answers the
// owner's mail of 19 Dec 2026.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class IammeterReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;
  final DateTime Function() now;
  IammeterReader(this.host, {this.port, this.flip = false, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'IAMMETER';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/api/monitorjson'),
        timeout: timeout);
    if (status == 401) throw const DeviceException(DeviceFault.apiOff, 'login');
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc(), flip: flip);
  }

  /// [json]: the body of /api/monitorjson.
  static LiveReading parse(Map json, DateTime atUtc, {bool flip = false}) {
    double? w;
    final one = json['Data'];
    final three = json['Datas'];
    if (one is List && one.length >= 3) {
      w = _w(one[2]);
    } else if (three is List && three.isNotEmpty) {
      var sum = 0.0;
      for (final ph in three) {
        final p = ph is List && ph.length >= 3 ? _w(ph[2]) : null;
        if (p == null) {
          sum = double.nan;
          break;
        }
        sum += p;
      }
      w = sum.isNaN ? null : sum;
    }
    if (w == null || w.abs() > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'IAMMETER', gridW: flip ? -w : w);
  }

  /// One phase's power; SM-011: each phase within [kLiveMaxW], so two
  /// impossible phases (1e300 and -1e300) cannot add up to a plausible 0.
  static double? _w(Object? v) {
    final d = numOrNull(v);
    return d != null && d.isFinite && d.abs() <= kLiveMaxW ? d : null;
  }
}
