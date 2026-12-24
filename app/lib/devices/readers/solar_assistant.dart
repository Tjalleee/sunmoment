// SOLARASSISTANT (21 December 2026): a SolarAssistant device (the small
// computer that reads an inverter and battery) over its local REST API,
// read only, with a token instead of the device password.
// Permission: SolarAssistant wrote on 21 December 2026 that the local REST
// API, the websocket and MQTT are meant for apps that read a user's own
// system with permission, that REST and the websocket accept a token
// instead of the password, and that /api/v1 is versioned
// (internal notes).
// [P] solar-assistant.io/help/integration/rest-api (read 21 Dec 2026):
//   "Connect directly to your SolarAssistant device on your local network
//   using your device password. A password must be configured on the
//   device before the API can be used."
//   "To authenticate with a token instead of a password, pass it as a
//   Bearer token in the Authorization header:
//   curl -H "Authorization: Bearer <token>" http://192.168.0.100/api/v1/metrics"
//   "GET /api/v1/metrics  Metrics snapshot. Returns all current metric
//   values. Filter by topic glob … e.g. battery* or total/*."
//   Response: [{"topic": "total/pv_power", "group": "Status", "name": "PV
//   power", "value": 1240, "unit": "W"}, …]
//   Topics: "total/pv_power Combined PV power across all inverters (W)",
//   "total/load_power Total load power (W)", "total/grid_power Grid power,
//   negative = export (W)", "total/battery_power Battery power, negative =
//   discharging (W)", "total/battery_state_of_charge Battery state of
//   charge (%)".
// Signs: grid as documented (+ from the grid, as LiveReading); the
// battery is turned around (SolarAssistant: − discharging; LiveReading:
// + discharging). Only GET of /api/v1/metrics; never the POST that writes
// a setting. Plain HTTP in the home network, as the documentation shows.
// A value whose unit is not "W" (or "%" for the charge) is not used.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The topics read (one GET with the documented glob).
const kSolarAssistantTopics = 'total/*';

class SolarAssistantReader implements DeviceReader {
  final String host;
  final int? port;

  /// The token the owner made in SolarAssistant.
  final String token;
  final DateTime Function() now;
  SolarAssistantReader(
    this.host, {
    required this.token,
    this.port,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'SolarAssistant';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/api/v1/metrics',
          {'topic': kSolarAssistantTopics}),
      timeout: timeout,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.expired);
    }
    if (status != 200 || json == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /api/v1/metrics.
  static LiveReading parse(Object json, DateTime atUtc) {
    if (json is! List) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no list');
    }
    final got = <String, double>{};
    for (final m in json) {
      if (m is! Map) continue;
      final topic = m['topic'];
      final v = numOrNull(m['value']);
      if (topic is! String || v == null || !v.isFinite) continue;
      final unit = m['unit'];
      final want = topic == 'total/battery_state_of_charge' ? '%' : 'W';
      if (unit != null && unit != want) continue;
      got.putIfAbsent(topic, () => v);
    }
    final grid = got['total/grid_power'];
    final pv = got['total/pv_power'];
    final bat = got['total/battery_power'];
    final soc = got['total/battery_state_of_charge'];
    if (grid == null && pv == null && bat == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: atUtc,
      source: 'SolarAssistant',
      gridW: grid,
      // AM1: a few watts below 0 is 0; far below 0 is no value (B9).
      pvW: pvOrZero(pv),
      batteryW: bat == null ? null : -bat,
      batterySocPct: soc,
    );
  }
}
