// RES-KOPPEL-2 (internal notes §2.5): an
// APsystems EZ1 micro inverter over its local API, read only.
// [P] APsystems' "EZ1 Local API User Manual" (file.apsystemsema.com) and
// [S] github.com/SonnenladenGmbH/APsystems-EZ1-API (read 15 Nov 2026):
//   port 8050; GET /getOutputData → {"data": {"p1", "e1", "te1", "p2",
//   "e2", "te2"}, "message": "SUCCESS", "deviceId"}; total power = p1 +
//   p2 (W). The local mode is switched on once in the AP EasyPower app.
// Only getOutputData (never setMaxPower or setOnOff). The deviceId is not
// kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

const kApsystemsPort = 8050;

class ApsystemsEz1Reader implements DeviceReader {
  final String host;
  final int port;
  final DateTime Function() now;
  ApsystemsEz1Reader(this.host, {int? port, DateTime Function()? now})
      : port = port ?? kApsystemsPort,
        now = now ?? clock.now;

  @override
  String get source => 'APsystems';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/getOutputData'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  static LiveReading parse(Map json, DateTime atUtc) {
    final d = json['data'];
    if (json['message'] != 'SUCCESS' || d is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no success');
    }
    final p1 = numOrNull(d['p1']), p2 = numOrNull(d['p2']);
    if (p1 == null && p2 == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    // Verbeteringen E (E31): each channel checked before adding: one out
    // of range (not finite, beyond any home, far below 0) makes the sum
    // unknown, never a clamped or cancelled 0 W. A few watts below 0 (the
    // inverter's own use at night) is 0.
    bool bad(double? v) =>
        v != null && (!v.isFinite || v.abs() > kLiveMaxW || v < -100);
    if (bad(p1) || bad(p2)) {
      return LiveReading(at: atUtc, source: 'APsystems');
    }
    final pv = (p1 ?? 0) + (p2 ?? 0);
    return LiveReading(
        at: atUtc, source: 'APsystems', pvW: pv < 0 ? 0 : pv);
  }
}
