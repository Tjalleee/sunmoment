// YOULESS (20 December 2026; every device with a documented local interface
// that adds value): a YouLess LS120 (optical sensor, S0 input or P1) or the
// older LS110 as the grid meter, over its local JSON, read only.
// [P] the maker's own "Youless API specification for agents"
//   (www.youless.nl/downloads.html → files/downloads/youless-api-agents.md,
//   read 20 Dec 2026):
//   "The Youless has a data interface / API that allows data from the
//   Youless to be read over the network by third-party software, devices
//   or (home automation) systems." "Firmware version 1.6.0 or higher is
//   assumed."
//   GET /e: an array; "In the current firmware version, however, only the
//   first element is utilized." "pwr : Net power main meter in watt",
//   "ps0 : S0 power in watt", "tm : Unix time UTC timestamp for main
//   meter reading".
//   "In the default factory settings the web interface and API are
//   accessible on the LAN without authentication." With a password set
//   "protected endpoints return HTTP 403 Forbidden"; only /d stays open.
// The spec gives no sign for "net power": + is taken as from the grid and
// the user can turn it around (DeviceConfig.flipSign), as IAMMETER. The
// S0 input is often a separate kWh meter of the panels; only when the user
// says so ([s0IsSolar]) is "ps0" shown as what the panels give.
// A password on the device (403): the app does not log in (the login sets
// a cookie that getLanJson does not keep), it says the interface is
// locked. Never a write; /d (model, firmware, MAC) is not read here, and
// the counters, gas and water values of the answer are not kept.
// Discovery: the spec names no mDNS service; the user types the IP.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kYoulessMaxW = 100000.0;

/// A main meter reading this much older than the phone's clock is a lost
/// P1 or sensor link, not "now" (only when the device clock looks set).
const kYoulessStaleAfter = Duration(minutes: 15);

class YoulessReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;

  /// The S0 input measures the panels (a separate PV kWh meter).
  final bool s0IsSolar;
  final DateTime Function() now;
  YoulessReader(
    this.host, {
    this.port,
    this.flip = false,
    this.s0IsSolar = false,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'YouLess';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/e'),
      timeout: timeout,
    );
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'password');
    }
    if (status != 200 || json == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc(), flip: flip, s0IsSolar: s0IsSolar);
  }

  /// [json]: the body of /e (an array; only its first element is used).
  static LiveReading parse(
    Object json,
    DateTime atUtc, {
    bool flip = false,
    bool s0IsSolar = false,
  }) {
    final Object? first = json is List && json.isNotEmpty ? json.first : json;
    if (first is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not /e');
    }
    var sampleAt = atUtc;
    final tm = numOrNull(first['tm']);
    // The device clock looks set (after 2020) and the reading is old.
    // Koppel-9 D (fuzz test): Infinity or a huge number made round() or
    // DateTime throw; only a plain seconds value (2020 … 5138) is a time.
    if (tm != null && tm.isFinite && tm > 1577836800 && tm < 1e11) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        (tm * 1000).round(),
        isUtc: true,
      );
      if (atUtc.difference(at) > kYoulessStaleAfter) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
      }
      // Verbeteringen B12: the device's own time (never later than now),
      // so a sample minutes old is not "nu" (kLiveFreshFor).
      if (at.isBefore(atUtc)) sampleAt = at;
    }
    final pwr = _w(first['pwr']);
    final ps0 = s0IsSolar ? _w(first['ps0']) : null;
    // Group V: the S0 input has a time of its own, "ts0 : Unix time UTC
    // timestamp for S0 input reading" [P: the same specification, read
    // again 25 Dec 2026]: the main meter's can be of now while the last
    // pulse from the panels is hours old.
    final ts0 = numOrNull(first['ts0']);
    final s0Old = ts0 != null &&
        ts0.isFinite &&
        ts0 > 1577836800 &&
        ts0 < 1e11 &&
        atUtc.millisecondsSinceEpoch / 1000 - ts0 >
            kYoulessStaleAfter.inSeconds;
    final pv =
        ps0 != null && ps0 >= 0 && !(s0Old && ps0 > 0) ? ps0 : null;
    if (pwr == null && pv == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: sampleAt,
      source: 'YouLess',
      gridW: pwr == null ? null : (flip ? -pwr : pwr),
      pvW: pv,
    );
  }

  static double? _w(Object? v) {
    final d = numOrNull(v);
    return d != null && d.isFinite && d.abs() <= kYoulessMaxW ? d : null;
  }
}
