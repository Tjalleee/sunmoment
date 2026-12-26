// 25 December 2026: an OpenEVSE charger with its WiFi gateway, read only.
// [P] the project's own specification "OpenEVSE WiFi API 1.0",
// github.com/OpenEVSE/ESP32_WiFi_V4.x api.yml (Apache 2.0) and
// models/Status.yaml (read that day): GET /status →
//   power    "Instantaneous power, in W"
//   vehicle  "1, if a vehicle id connected to the EVSE, 0 not connected"
// "Authentication is only enforced when an admin password is configured";
// then HTTP Basic, "intended for machine clients"; 401 without, 429 after
// too many wrong ones.
// Only GET /status; the app never changes the charger.
library;

import 'dart:convert' show base64, utf8;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class OpenEvseReader implements DeviceReader {
  final String host;
  final int? port;
  final String? user;
  final String? password;
  final DateTime Function() now;
  OpenEvseReader(this.host,
      {this.port, this.user, this.password, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'OpenEVSE';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final u = user;
    final login = u != null && u.isNotEmpty;
    final (status, json) = await getLanJson(lanUri('http', host, port, '/status'),
        timeout: timeout,
        headers: login
            ? {
                'Authorization':
                    'Basic ${base64.encode(utf8.encode('$u:${password ?? ''}'))}',
              }
            : null);
    if (status == 401) {
      throw login
          ? const DeviceException(DeviceFault.expired)
          : const DeviceException(DeviceFault.apiOff, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /status.
  static LiveReading parse(Map json, DateTime atUtc) {
    final ev = evOrZero(numOrNull(json['power']));
    if (ev == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'OpenEVSE', evChargeW: ev);
  }
}
