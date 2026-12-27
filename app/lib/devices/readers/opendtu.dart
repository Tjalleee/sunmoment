// RES-KOPPEL-2 (internal notes §2.4):
// OpenDTU (Hoymiles micro inverters), read only.
// [P] OpenDTU's Web API page (opendtu.solar/firmware/web_api, read 15 Nov
// 2026): GET /api/livedata/status → "total": {"Power": {"v", "u": "W",
// "d"}, "YieldDay", "YieldTotal"}; reading needs no login unless the user
// turned read-only access off (then 401: DeviceFault.apiOff).
// The same answer (page read again on 26 December 2026) has "YieldTotal"
// {"v", "u": "kWh", "d": decimals} over the inverters that are polled, and
// per inverter "data_age" (seconds since it was last heard) and
// "limit_relative" (%) and "limit_absolute" (W, -1 not known): the
// lifetime counter, how old it is, and whether the inverters are held
// down. "YieldDay" is not used: it starts again when an inverter restarts
// during the day.
// Panels only: OpenDTU has no grid meter or battery here.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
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
        return LiveReading(
            at: atUtc, source: 'OpenDTU', counter: _counter(json, atUtc));
      }
    }
    return LiveReading(
        at: atUtc,
        source: 'OpenDTU',
        pvW: v,
        counter: _counter(json, atUtc));
  }

  /// "YieldTotal", as old as the inverter that was heard longest ago; null
  /// when one of them does not say how long that is.
  static PanelCounter? _counter(Map json, DateTime atUtc) {
    final y = switch (json['total']) {
      {'YieldTotal': final Map y} => y,
      _ => null,
    };
    final kwh = y == null || y['u'] != 'kWh' ? null : numOrNull(y['v']);
    final inv = json['inverters'];
    if (kwh == null || inv is! List) return null;
    var age = 0.0, limit = 0.0;
    var held = false, polled = false;
    for (final i in inv) {
      if (i is! Map || i['poll_enabled'] == false) continue;
      polled = true;
      final a = numOrNull(i['data_age']);
      if (a == null || !a.isFinite || a < 0 || a > 1e7) return null;
      if (a > age) age = a;
      final rel = numOrNull(i['limit_relative']);
      final abs = numOrNull(i['limit_absolute']);
      if (rel != null && rel < 99.5) held = true;
      limit += abs == null || !abs.isFinite || abs < 0 ? 0 : abs;
    }
    if (!polled) return null;
    final digits = (numOrNull(y!['d']) ?? 0).clamp(0, 3).round();
    return PanelCounter.of(kwh * 1000,
        stepWh: const [1000.0, 100.0, 10.0, 1.0][digits],
        at: atUtc.subtract(Duration(seconds: age.round())),
        limitW: held ? limit : null);
  }
}
