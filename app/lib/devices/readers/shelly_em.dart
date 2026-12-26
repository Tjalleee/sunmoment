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
// 25 December 2026: a one-phase meter has more than one channel (Pro EM and
// EM Gen3: em1:0 and em1:1; a Pro 3EM in its monophase profile: three; the
// maker's device pages under gen2/Devices, read that day). Shelly gives no
// total for them, and a second clamp may sit on the other leg of the house
// (120/240 V) or on the panels: only the owner knows. So the app reads
// channel 0, and adds them all up only when asked ([kShellyAllChannels]).
// 25 December 2026: the first generation, Shelly EM and Shelly 3EM, which
// has no /rpc [P shelly-api-docs.shelly.cloud/gen1, "Shelly EM: /status" and
// "Shelly 3EM: /status", read that day]: GET /status →
//   emeters  one entry per clamp: power "Instantaneous power, Watts",
//            is_valid "Whether … result is valid"
//   total_power  "Sum of the power of the three channels, Watts" (3EM only,
//            firmware 1.11.0 and later)
// A 3EM is the sum of its three phases; the two clamps of an EM are two
// circuits, as with EM1 above. Basic login when switched on: 401 as above.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// [DeviceConfig.field] of a Shelly whose channels together measure the
/// whole house.
const kShellyAllChannels = '@em1-all';

/// The most EM1 channels a Shelly has (a Pro 3EM in its monophase profile).
const _maxChannels = 3;

class ShellyEmReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;

  /// Whether the EM1 channels are added up ([kShellyAllChannels]).
  final bool allChannels;
  final DateTime Function() now;

  /// Whether the last read, as the link screen's test or with
  /// [allChannels], found a second channel.
  bool moreChannels = false;
  ShellyEmReader(this.host,
      {this.port,
      this.flip = false,
      this.allChannels = false,
      DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Shelly';

  Uri _rpc(String method, [int id = 0]) =>
      lanUri('http', host, port, '/rpc/$method')
          .replace(queryParameters: {'id': '$id'});

  /// Whether the answer says that there is no such channel: 404, or
  /// Shelly's error -105 "NOT FOUND" (its CommonErrors page).
  static bool _noChannel(int status, Object? json) {
    if (status == 404) return true;
    if (json is! Map) return false;
    final e = json['error'];
    return (e is Map ? e['code'] : json['code']) == -105;
  }

  /// The channels after 0 added to [first]. A channel that does not answer
  /// with its power fails the read: half a house is no reading.
  Future<LiveReading> _withOthers(LiveReading first, Duration timeout) async {
    var sum = first.gridW!;
    for (var id = 1; id < _maxChannels; id++) {
      final (status, json) =
          await getLanJson(_rpc('EM1.GetStatus', id), timeout: timeout);
      if (_noChannel(status, json)) break;
      if (status != 200 || json is! Map) {
        throw DeviceException(DeviceFault.unknownAnswer, 'channel $id');
      }
      moreChannels = true;
      sum += parse(json, 'act_power', first.at, flip: flip).gridW!;
    }
    return LiveReading(at: first.at, source: first.source, gridW: sum);
  }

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
    if (_noChannel(status, json)) return _gen1(timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    final first = parse(json, key, now().toUtc(), flip: flip);
    if (key != 'act_power') return first;
    if (allChannels) return _withOthers(first, timeout);
    if (inDeviceTest) {
      // The link screen then asks what the other channels measure.
      try {
        await _withOthers(first, timeout);
      } on DeviceException {
        // Channel 0 answered: that is the reading.
      }
    }
    return first;
  }

  /// A Shelly without /rpc: the first generation's /status.
  Future<LiveReading> _gen1(Duration timeout) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/status'),
        timeout: timeout);
    if (status == 401) throw const DeviceException(DeviceFault.apiOff, 'login');
    final meters = json is Map ? json['emeters'] : null;
    if (status != 200 || meters is! List || meters.isEmpty) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no EM');
    }
    if (meters.length == 2) moreChannels = true;
    return parseGen1(meters, now().toUtc(),
        flip: flip, allChannels: allChannels);
  }

  /// [emeters] of a first-generation /status.
  static LiveReading parseGen1(List emeters, DateTime atUtc,
      {bool flip = false, bool allChannels = false}) {
    final all = allChannels || emeters.length >= 3;
    var sum = 0.0;
    for (final m in all ? emeters : emeters.take(1)) {
      if (m is! Map || m['is_valid'] == false) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'meter fault');
      }
      final p = numOrNull(m['power']);
      if (p == null || !p.isFinite || p.abs() > kLiveMaxW) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
      }
      sum += p;
    }
    return LiveReading(at: atUtc, source: 'Shelly', gridW: flip ? -sum : sum);
  }

  /// Whether the Shelly says itself that its power is no measurement [P:
  /// the status tables under gen2/ComponentsAndServices/EM and /EM1, read
  /// 25 Dec 2026]: `errors` with "power_meter_failure" or
  /// "ct_type_not_set" (which clamp is on it was never chosen), or a power
  /// "out_of_range" in `errors` (EM1) or `a_errors` … `c_errors` (EM).
  static bool _meterFault(Map json) {
    for (final k in const ['errors', 'a_errors', 'b_errors', 'c_errors']) {
      final errors = json[k];
      if (errors is! List) continue;
      if (errors.any(const {
        'power_meter_failure',
        'ct_type_not_set',
        'out_of_range:active_power',
        'out_of_range:act_power',
        'out_of_range:current',
      }.contains)) {
        return true;
      }
    }
    return false;
  }

  static LiveReading parse(Map json, String key, DateTime atUtc,
      {bool flip = false}) {
    if (_meterFault(json)) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'meter fault');
    }
    final p = numOrNull(json[key]);
    if (p == null || p.abs() > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'Shelly', gridW: flip ? -p : p);
  }
}
