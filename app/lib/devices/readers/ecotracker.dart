// ECOTRACKER (25 December 2026): everHome's EcoTracker, an infrared reading
// head on a German electricity meter, read only.
// [P] the maker's own written answer, 23 December 2026: the local API may be
// read by the app, also commercially. `GET /v1/json`:
// - unknown fields are to be ignored (updates mostly added fields);
// - not every meter gives every value, so a field can be missing;
// - "power": positive when taking from the grid, negative when feeding in;
// - "agePower": the age of the power value in milliseconds;
// - the owner can switch the API off in the everHome app ("Lokaler
//   HTTP-Server"); the steps in the app say so.
// The app takes only the power and its age; the meter's energy counters are
// never kept. The maker does not promise the format for ever: an answer
// without a usable "power" is no reading.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A power value older than this is no reading at all (the head sees no
/// meter); a younger one keeps its own time, so one of minutes ago is not
/// shown as "now" (kLiveFreshFor). The same limit as WattWächter's.
const kEcoTrackerStaleAfter = Duration(minutes: 15);

class EcoTrackerReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  EcoTrackerReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'EcoTracker';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) =
        await getLanJson(lanUri('http', host, port, '/v1/json'), timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /v1/json.
  static LiveReading parse(Map json, DateTime atUtc) {
    final w = numOrNull(json['power']);
    if (w == null || !w.isFinite || w.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    var at = atUtc;
    final age = numOrNull(json['agePower']);
    if (age != null && age > 0) {
      // Infinity and absurd ages are stale too; nothing is rounded before
      // this check.
      if (!(age <= kEcoTrackerStaleAfter.inMilliseconds)) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
      }
      at = atUtc.subtract(Duration(milliseconds: age.round()));
    }
    return LiveReading(at: at, source: 'EcoTracker', gridW: w);
  }
}
