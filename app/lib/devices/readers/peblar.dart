// PEBLAR (20 December 2026; every device with a documented local interface that
// adds value): a Peblar Home / Home Plus / Business car charger over its local
// REST API, read only.
// [P] Peblar's own OpenAPI file (developer.peblar.com/local-rest-api/
// openapi.bundled.yaml, read 20 Dec 2026):
//   "This API for local networks is supported by Peblar products from
//   firmware versions 1.6 and onwards. Before the API can be accessed, it
//   is required to be enabled in the advanced settings page of the
//   chargers web interface."
//   "The API authorization token is a 64 character long string which is
//   uniquely generated per system. The token can be found in the advanced
//   settings page of the chargers web interface." Sent as
//   "Authorization: <token>" (no "Bearer").
//   Base URL http://<ip>/api/wlac/v1/; 401 "Unauthorized. An API token is
//   required."; "5 requests per second (shared across all clients)", over
//   it HTTP 429. So poll every 2 s or slower (two GETs per reading).
//   GET /meter: PowerTotal "The combined instantaneous active power on
//   phases 1, 2 and 3" (per phase "in Watts"); EnergySession "energy
//   supplied by the charger from the last or pending charging session in
//   Wh".
//   GET /evinterface: CpState "State A: No EV connected / State B: EV
//   connected but suspended by either EV or charger … / State C: EV
//   connected and charging / State D: Same as C but ventilation requested
//   (not supported) / State E: Error, short to PE or powered off / State
//   F: Fault detected by charger / State Invalid … / unknown state".
// Sign: a charger only takes power, so evChargeW ≥ 0 (LiveReading drops a
// value below 0). Only GET; never a PATCH or PUT (/config, /evinterface
// writes). Not kept: EnergyTotal, currents, voltages, the token in logs.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// What the charger says about the car, from /evinterface and /meter.
/// Null: not said (an error state, or the field is missing).
typedef PeblarState = ({bool? carConnected, bool? charging, double? sessionWh});

class PeblarReader implements DeviceReader {
  final String host;
  final int? port;

  /// The 64-character token from the charger's own web UI.
  final String token;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  PeblarState? lastState;
  /// Verbeteringen B25: also read the car's state ([lastState]); null:
  /// only in the link screen's test ([inDeviceTest]), so a live round
  /// sends only what Today uses.
  final bool? withState;

  PeblarReader(
    this.host, {
    required this.token,
    this.port,
    this.withState,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Peblar';

  Future<Map> _get(String path, Duration timeout) async {
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/api/wlac/v1/$path'),
      timeout: timeout,
      headers: {'Authorization': token.trim()},
    );
    if (status == 401 || status == 403) {
      // Verbeteringen B7: a stored login the device refuses is the login
      // (expired), not an interface that is off.
      throw const DeviceException(DeviceFault.expired, 'login');
    }
    if (status == 429) {
      throw const DeviceException(DeviceFault.unreachable, 'rate limit');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return json;
  }

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final meter = await _get('meter', timeout);
    final r = parse(meter, now().toUtc());
    // The header's warning about HTTP 429: no second call every round.
    if (!(withState ?? inDeviceTest)) return r;
    Map? ev;
    try {
      ev = await _get('evinterface', timeout);
    } on DeviceException {
      ev = null; // the power is still a reading
    }
    lastState = parseState(ev, meter);
    return r;
  }

  /// [meter]: the body of GET /meter.
  static LiveReading parse(Map meter, DateTime atUtc) {
    var w = _w(meter['PowerTotal']);
    if (w == null) {
      const keys = ['PowerPhase1', 'PowerPhase2', 'PowerPhase3'];
      final ps = [for (final k in keys) _w(meter[k])];
      // Group AM (round 7): a phase that is there but not a number made
      // the other phases look like the whole; then it is not known (as
      // Zendure's channels, E5). A phase that is not there at all (one
      // phase charger) still counts as nothing.
      final bad = keys.any((k) => meter.containsKey(k) && _w(meter[k]) == null);
      if (!bad && ps.any((p) => p != null)) {
        w = ps.fold<double>(0, (s, p) => s + (p ?? 0));
      }
    }
    // Group AM: a few watts below 0 with no car is 0 W (evOrZero).
    final ev = evOrZero(w);
    if (ev == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'Peblar', evChargeW: ev);
  }

  /// [ev]: the body of GET /evinterface; [meter]: of GET /meter.
  static PeblarState parseState(Map? ev, Map? meter) {
    final cp = ev?['CpState'];
    bool? connected, charging;
    if (cp is String) {
      switch (cp.trim().toUpperCase()) {
        case 'STATE A':
          connected = false;
          charging = false;
        case 'STATE B':
          connected = true;
          charging = false;
        case 'STATE C':
        case 'STATE D':
          connected = true;
          charging = true;
      }
    }
    final wh = _w(meter?['EnergySession']);
    return (
      carConnected: connected,
      charging: charging,
      sessionWh: wh == null || wh < 0 ? null : wh,
    );
  }

  static double? _w(Object? v) {
    final d = numOrNull(v);
    return d != null && d.isFinite ? d : null;
  }
}
