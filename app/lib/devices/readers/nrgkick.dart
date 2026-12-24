// NRGKICK (20 December 2026; every device with a documented local interface
// that adds value): an NRGkick Gen2 mobile car charger over its local JSON API,
// read only.
// [P] DiniTech's own pages (read 20 Dec 2026):
//   www.nrgkick.com/en/api: "The NRGkick API is available in two
//   protocols - JSON and Modbus."
//   nrgkick.com/wp-content/uploads/local_api_docu_simulate-1.html ("NRGkick
//   Gen2 Local API Documentation"): "Each API can be enabled within the
//   NRGkick App." "If an authentication is desired, BasicAuth can be
//   enabled within the NRGkick App."
//   GET /values:
//   powerflow.total_active_power float "Active power of all phases
//     combined in Watt"
//   energy.charged_energy uint32 "Charged energy during most recent charge
//     in Watt-hours"
//   general.status "string / *uint8" "Charging status of the NRGkick /
//     EV": 0 "UNKNOWN", 1 "STANDBY", 2 "CONNECTED", 3 "CHARGING",
//     6 "ERROR", 7 "WAKEUP" (both forms are read).
//   mDNS: "search using the service type _nrgkick._tcp" (SmartModule
//   ≥ 4.0.0.0; the coordinator may add it, this reader takes a host).
// Sign: a charger only takes power (≥ 0). Only GET /values; never
// /control (it writes). With a user name the request carries BasicAuth;
// a 401 is "API off / wrong login". Not kept: /info (serial, MAC, SSID),
// temperatures, total_charged_energy.
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The service type the maker gives for finding the charger.
const kNrgkickMdnsType = '_nrgkick._tcp';

/// What the charger says about the car. Null: not said.
typedef NrgkickState = ({
  bool? carConnected,
  bool? charging,
  double? sessionWh,
});

class NrgkickReader implements DeviceReader {
  final String host;
  final int? port;

  /// BasicAuth, only when the owner switched it on in the NRGkick app.
  final String? user;
  final String? password;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  NrgkickState? lastState;

  NrgkickReader(
    this.host, {
    this.port,
    this.user,
    this.password,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'NRGkick';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final u = user;
    final headers = u == null || u.isEmpty
        ? null
        : {
            'Authorization':
                'Basic ${base64.encode(utf8.encode('$u:${password ?? ''}'))}',
          };
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/values'),
      timeout: timeout,
      headers: headers,
    );
    if (status == 401 || status == 403) {
      // Verbeteringen B7: with a login sent, the login is refused
      // (expired); without one, the API wants one (apiOff).
      throw DeviceException(
          headers == null ? DeviceFault.apiOff : DeviceFault.expired, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    final r = parse(json, now().toUtc());
    lastState = parseState(json);
    return r;
  }

  /// [json]: the body of GET /values.
  static LiveReading parse(Map json, DateTime atUtc) {
    final pf = json['powerflow'];
    final w = pf is Map ? numOrNull(pf['total_active_power']) : null;
    if (w == null || !w.isFinite || w > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    // A few watts below 0 from the meter is 0; more is no value.
    if (w < -50) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'negative');
    }
    return LiveReading(at: atUtc, source: 'NRGkick', evChargeW: w < 0 ? 0 : w);
  }

  static NrgkickState parseState(Map json) {
    final g = json['general'];
    final st = g is Map ? g['status'] : null;
    final code = switch (st) {
      final int i => i,
      final String s => const {
        'UNKNOWN': 0,
        'STANDBY': 1,
        'CONNECTED': 2,
        'CHARGING': 3,
        'ERROR': 6,
        'WAKEUP': 7,
      }[s.trim().toUpperCase()],
      _ => null,
    };
    final (bool?, bool?) s = switch (code) {
      1 => (false, false),
      2 => (true, false),
      3 => (true, true),
      _ => (null, null), // unknown, error, wake-up: not said
    };
    final e = json['energy'];
    final wh = e is Map ? numOrNull(e['charged_energy']) : null;
    return (
      carConnected: s.$1,
      charging: s.$2,
      sessionWh: wh == null || !wh.isFinite || wh < 0 ? null : wh,
    );
  }
}
