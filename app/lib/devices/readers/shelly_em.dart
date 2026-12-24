// RES-KOPPEL-2 (internal notes §2.3): a
// Shelly Pro 3EM, Pro EM or EM Gen3 as the grid meter, over its local
// RPC over HTTP (Gen2+), read only.
// [P] Shelly's API docs (shelly-api-docs.shelly.cloud, gen2, read 15 Nov
// 2026):
//   GET /rpc/EM.GetStatus?id=0  → total_act_power (W, sum of the phases)
//   GET /rpc/EM1.GetStatus?id=0 → act_power (W), one-phase meters
//   Authentication: off by default; when on, digest (RFC 7616) with a
//   401 answer. This app does not log in: a 401 is DeviceFault.apiOff
//   ('login'), and the brand's steps say that the app cannot read a
//   meter with a password and that the password stays on (c5pkg8,
//   internal notes step 2c: the app never
//   asks to lower a protection).
// The sign depends on how the clamps sit (the docs give no fixed
// direction; a sign per installation is [NV]). The value is taken as the
// app's sign (+ = from the grid) and the user can turn it around
// (DeviceConfig.flipSign); the test report shows the sign. Only
// *.GetStatus (never Switch.Set or any other *.Set).
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class ShellyEmReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;
  final DateTime Function() now;
  ShellyEmReader(this.host, {this.port, this.flip = false, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Shelly';

  Uri _rpc(String method) => lanUri('http', host, port, '/rpc/$method')
      .replace(queryParameters: {'id': '0'});

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    var (status, json) = await getLanJson(_rpc('EM.GetStatus'), timeout: timeout);
    var key = 'total_act_power';
    if (status == 401) throw const DeviceException(DeviceFault.apiOff, 'login');
    if (status != 200) {
      // A one-phase meter has EM1 instead of EM.
      (status, json) = await getLanJson(_rpc('EM1.GetStatus'), timeout: timeout);
      key = 'act_power';
      if (status == 401) {
        throw const DeviceException(DeviceFault.apiOff, 'login');
      }
    }
    // Group AM (round 7): neither EM nor EM1 exists (404): a Shelly
    // without an energy meter this app reads (a switch, a plug, a Gen1
    // device), not an answer it does not know.
    if (status == 404) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no EM');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, key, now().toUtc(), flip: flip);
  }

  static LiveReading parse(Map json, String key, DateTime atUtc,
      {bool flip = false}) {
    final p = numOrNull(json[key]);
    if (p == null || p.abs() > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'Shelly', gridW: flip ? -p : p);
  }
}
