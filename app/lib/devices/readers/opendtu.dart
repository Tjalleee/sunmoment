// RES-KOPPEL-2 (internal notes §2.4):
// OpenDTU (Hoymiles micro inverters), read only.
// [P] OpenDTU's Web API page (opendtu.solar/firmware/web_api, read 15 Nov
// 2026): GET /api/livedata/status → "total": {"Power": {"v", "u": "W",
// "d"}, "YieldDay", "YieldTotal"}; reading needs no login unless the user
// turned read-only access off (then 401: DeviceFault.apiOff).
// Panels only: OpenDTU has no grid meter or battery here.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class OpenDtuReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  OpenDtuReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'OpenDTU';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/api/livedata/status'),
        timeout: timeout);
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  static LiveReading parse(Map json, DateTime atUtc) {
    final t = json['total'];
    final p = t is Map ? t['Power'] : null;
    final v = p is Map ? numOrNull(p['v']) : null;
    final unit = p is Map ? p['u'] : null;
    if (v == null || v < 0 || (unit != null && unit != 'W')) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    // Logic cycle 2, round 7: OpenDTU keeps an inverter's last values
    // when it stops answering (at night, out of radio range): its list
    // says `reachable: false` [P: the example on the Web API page; S:
    // openHAB community, "Hoymiles OpenDTU setup with OH3"]. When no
    // polled inverter is reachable, the total is not "now": no value.
    final inv = json['inverters'];
    if (inv is List && inv.isNotEmpty) {
      final polled = [
        for (final i in inv)
          if (i is Map && i['poll_enabled'] != false) i,
      ];
      if (polled.isNotEmpty && polled.every((i) => i['reachable'] == false)) {
        return LiveReading(at: atUtc, source: 'OpenDTU');
      }
    }
    return LiveReading(at: atUtc, source: 'OpenDTU', pvW: v);
  }
}
