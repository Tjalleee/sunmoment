// NEURIO (21 December 2026, internal notes
// H-regio-nieuw.md §6): a Neurio Sensor (W1/W2), later sold as Generac
// PWRview, with CT clamps on the grid and the panels, over its local JSON,
// read only.
// [P] Neurio's own API documentation (api-docs.neur.io, section "Sensor
// Local Access", read 21 Dec 2026):
//   "The Neurio Sensor implements a JSON format sensor value output. By
//   calling http://<IP_address>/current-sample the sensor returns latest
//   measurement value"; "Note: This endpoint is not a REST API call.
//   Sensor sample data is retrieved through the local network."
//   "GET http://<IP_address>/current-sample"
//   Sample response: {"sensorId", "timestamp": "2014-03-21T20:28:32Z",
//   "channels": [{"type": "PHASE_A_CONSUMPTION", "ch": 1, "eImp_Ws": 0,
//   "eExp_Ws": 0, "p_W": 0, "q_VAR": 0, "v_V": 0.160}, …], "cts": [...]}
//   "timestamp : … In case of an unsynchronized sensor time, this value is
//   set to “NOT_SYNCHRONIZED”."
//   "type : Channel type in string format. Possible values are:
//   PHASE_A_CONSUMPTION, PHASE_B_CONSUMPTION, PHASE_C_CONSUMPTION, NET,
//   GENERATION, CONSUMPTION, SUBMETER."; "p_W : Real power in watts".
// The documentation gives no sign for NET: + is taken as from the grid and
// the user can turn it around ([flipGrid]). Koppel-9 D (23 Dec 2026): a
// real sensor's answer (github.com/chmorgan/neurio, neurio_test.go,
// MPL-2.0) at night has NET +2555 W, CONSUMPTION 2549 W, GENERATION −6 W
// and NET's import counter 30× its export counter: + is from the grid
// (test/fixtures/devices/neurio/). The test report shows the sign
// (the eImp_Ws/eExp_Ws counters of NET show which way it runs). Panels
// only give power, so GENERATION is taken by its size (a clamp put on the
// other way round gives the same size with a minus). No login is in the
// maker's text: a sensor that asks for one (401/403) is "interface off".
// Never a write; the sensor id is not kept. Generac may no longer support
// the product (forums; not confirmed). Discovery: the user types the IP.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A sample this much older than the phone's clock is not "now" (only when
/// the sensor's clock is synchronized).
const kNeurioStaleAfter = Duration(minutes: 15);

class NeurioReader implements DeviceReader {
  final String host;
  final int? port;

  /// Turns the NET channel's sign around (not documented).
  final bool flipGrid;
  final DateTime Function() now;
  NeurioReader(
    this.host, {
    this.port,
    this.flipGrid = false,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Neurio';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/current-sample'),
      timeout: timeout,
    );
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'password');
    }
    if (status != 200 || json == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc(), flipGrid: flipGrid);
  }

  /// [json]: the body of /current-sample.
  static LiveReading parse(
    Object json,
    DateTime atUtc, {
    bool flipGrid = false,
  }) {
    final channels = json is Map ? json['channels'] : null;
    if (channels is! List) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no channels');
    }
    final ts = json is Map ? json['timestamp'] : null;
    final at = ts is String ? DateTime.tryParse(ts) : null;
    if (at != null && atUtc.difference(at.toUtc()) > kNeurioStaleAfter) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
    }
    // Verbeteringen B12: the sample's own time (a set clock, never later
    // than now), so a sample minutes old is not "nu" (kLiveFreshFor).
    final u = at?.toUtc();
    final sampleAt =
        u != null && u.year >= 2020 && u.isBefore(atUtc) ? u : atUtc;
    double? net;
    double? gen;
    for (final c in channels) {
      if (c is! Map) continue;
      final p = numOrNull(c['p_W']);
      if (p == null || !p.isFinite || p.abs() > kLiveMaxW) continue;
      switch (c['type']) {
        case 'NET':
          net ??= p;
        case 'GENERATION':
          gen ??= p;
      }
    }
    if (net == null && gen == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: sampleAt,
      source: 'Neurio',
      gridW: net == null ? null : (flipGrid ? -net : net),
      // Koppel-9 D: a real sample (chmorgan/neurio, neurio_test.go, at
      // night) has GENERATION −6 W: the inverter's own use, not 6 W of
      // sun. Only a clearly negative value (a clamp put on the other way
      // round) is taken by its size; a few watts below 0 stay below 0 and
      // LiveReading makes them 0.
      pvW: gen == null ? null : (gen < -100 ? -gen : gen),
    );
  }
}
