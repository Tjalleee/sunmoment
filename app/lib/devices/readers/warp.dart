// WARP (20 December 2026; every device with a documented local interface that
// adds value): a Tinkerforge WARP / WARP2 / WARP3 / WARP4 charger over its HTTP
// API, read only.
// [P] Tinkerforge's own pages (read 20 Dec 2026):
//   warp-charger.com/en/software/api-interfaces: "The HTTP API works
//   immediately without configuration, as it is also used by the web
//   interface itself."
//   docs.warp-charger.com/en/docs/interfaces/mqtt_http/api_reference/evse:
//   evse/state "The state of the charge controller." (curl
//   http://$HOST/evse/state); charger_state: 0 not connected, 1 waiting
//   for charge release, 2 ready to charge, 3 charging, 4 error. Example
//   {"iec61851_state": 2, "charger_state": 3, "contactor_state": 3,
//   "contactor_error": 0, "allowed_charging_current": 32000,
//   "error_state": 0, "lock_state": 0}.
//   …/api_reference/meter: meter/values "Requires the feature "meter""
//   power (W) "The current charging power."; energy_rel / energy_abs in
//   kWh (not a session value: not used). Example {"power": 6740.49707,
//   "energy_rel": 4636.320801, "energy_abs": 4636.320801}. The legacy
//   meter API "is superseded by the meters module" but still served.
// The login page (…/mqtt_http/) returned 403 and was not read: when the
// owner switched a login on, a 401 is reported as "API off / login", the
// app does not log in. No session energy (none documented). Sign: a
// charger only takes power (≥ 0). Only GET; never evse/*_update or any
// other write. Not kept: anything but the two values.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// What the charger says about the car. Null: not said.
typedef WarpState = ({bool? carConnected, bool? charging, double? sessionWh});

class WarpReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  WarpState? lastState;
  /// Verbeteringen B25: also read the car's state ([lastState]); null:
  /// only in the link screen's test ([inDeviceTest]), so a live round
  /// sends only what Today uses.
  final bool? withState;

  WarpReader(this.host, {this.port, this.withState, DateTime Function()? now})
    : now = now ?? clock.now;

  @override
  String get source => 'WARP';

  Future<(int, Object?)> _get(String path, Duration timeout) async {
    final (status, json) = await getLanJson(
      lanUri('http', host, port, path),
      timeout: timeout,
    );
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'login');
    }
    return (status, json);
  }

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (ms, meter) = await _get('/meter/values', timeout);
    if (ms != 200 || meter is! Map) {
      // No meter feature: no power to show.
      throw DeviceException(DeviceFault.unknownAnswer, 'meter $ms');
    }
    final r = parse(meter, now().toUtc());
    if (!(withState ?? inDeviceTest)) return r;
    Map? evse;
    try {
      final (es, e) = await _get('/evse/state', timeout);
      evse = es == 200 && e is Map ? e : null;
    } on DeviceException {
      evse = null;
    }
    lastState = parseState(evse);
    return r;
  }

  /// [meter]: the body of GET /meter/values.
  static LiveReading parse(Map meter, DateTime atUtc) {
    final w = numOrNull(meter['power']);
    if (w == null || !w.isFinite || w > 100000 || w < -50) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'WARP', evChargeW: w < 0 ? 0 : w);
  }

  /// [evse]: the body of GET /evse/state.
  static WarpState parseState(Map? evse) {
    final s = numOrNull(evse?['charger_state'])?.toInt();
    final (bool?, bool?) st = switch (s) {
      0 => (false, false),
      1 || 2 => (true, false),
      3 => (true, true),
      _ => (null, null), // 4: error
    };
    return (carConnected: st.$1, charging: st.$2, sessionWh: null);
  }
}
