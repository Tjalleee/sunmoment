// Tasmota (20 December 2026; every device with a documented local interface
// that adds value): a device running the open Tasmota firmware, read only: a
// metering plug (e.g. Nous A1T, ENERGY.Power) or a Tasmota IR "SML" reader on
// the electricity meter (Hichi, bitShake and the like: hardware sellers without
// their own API, so read as Tasmota).
//
// [P] Tasmota's own documentation (read 20 Dec 2026):
//   tasmota.github.io/docs/Commands/: "http://<ip>/cm?cmnd=Power%20On";
//   Status "10 = show connected sensor information"; with a web password:
//   "http://<ip>/cm?user=<username>&password=<password>&cmnd=Power%20On"
//   ("must be included (in plaintext) in the URL"), user "admin".
//   github.com/tasmota/docs JSON-Status-Responses.md: "StatusSNS": {"Time":
//   …, "ENERGY": {"Total": 3.185, "Yesterday": 3.058, "Today": 0.127,
//   "Power": 0, "Factor": 0.00, "Voltage": 221, "Current": 0.000}}.
//   tasmota.github.io/docs/Smart-Meter-Interface/: "<jsonPrefix> | Prefix
//   for Web UI and MQTT JSON payload"; "<var> | MQTT label", e.g.
//   "+1,3,s,0,9600,SML" with "1,77070100100700ff@1,Current
//   consumption,W,Power_curr,3" → StatusSNS.SML.Power_curr. The sign
//   depends on the meter: eBZ DD3 "power readings will be negative in case
//   of inverse power flow"; another script "positive when you are drawing
//   power from the public grid".
//   Tasmota's web server (arendst/Tasmota xdrv_01_9_webserver.ino) answers
//   a wrong password with HTTP 401.
//
// Verbeteringen B26: a plug ([TasmotaReader.forField]) is never the
// home's grid: the user says whether it has balcony panels behind it
// (their production) or something else (only in the test report).
// So the owner picks the JSON path once ([candidatePaths] lists the
// numeric values of a Status 10 answer; for a plug [kTasmotaPlugPath]),
// with a sign: + is taken as from the grid, flip turns it around. A list
// of numbers (multi-channel devices) is summed; a path "ENERGY.Power.1"
// picks one channel. [scale] for a script that reports kW (1000).
// Only the command "Status 10" is ever sent (never Power, Backlog or any
// setting). The password goes in the URL as Tasmota documents, over plain
// http on the home network; it is never logged. Not kept: device names,
// the time stamp, anything but the one value.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The path of a metering plug's power (W).
const kTasmotaPlugPath = 'ENERGY.Power';

/// Verbeteringen B26 (product decision, option b): a metering plug measures
/// one socket, never the home's grid connection. With the Value field
/// empty the user says what the plug measures; stored in
/// [DeviceConfig.field] as one of these (a JSON path never starts with @).
const kTasmotaPlugPv = '@plug-pv';
const kTasmotaPlugOther = '@plug-other';

/// What a Tasmota device's value is.
enum TasmotaRole {
  /// The meter reader's path the user typed: the home's grid.
  grid,

  /// A plug with balcony panels behind it: its production is the panels'.
  plugPv,

  /// A plug with anything else behind it: never the grid; only in the test
  /// report.
  plugOther,
}

class TasmotaReader implements DeviceReader, DeviceInfoSource {
  final String host;
  final int? port;

  /// Dot-separated, under StatusSNS ("ENERGY.Power", "SML.Power_curr");
  /// a number picks a list element.
  final String path;

  /// Tasmota's web user ("admin" when only a password is given); null
  /// with [password] null: no password.
  final String? user;
  final String? password;
  final bool flip;
  final double scale;
  final TasmotaRole role;
  final DateTime Function() now;

  TasmotaReader(
    this.host, {
    this.port,
    required this.path,
    this.user,
    this.password,
    this.flip = false,
    this.scale = 1,
    this.role = TasmotaRole.grid,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  /// Verbeteringen B26: the reader for a stored Value field: a typed path
  /// is the grid; a plug is the panels or nothing for Today; no choice at
  /// all (a link from before this choice) is never taken as the grid.
  factory TasmotaReader.forField(
    String host, {
    int? port,
    String? field,
    String? password,
    bool flip = false,
  }) {
    final role = switch (field) {
      kTasmotaPlugPv => TasmotaRole.plugPv,
      null || '' || kTasmotaPlugOther => TasmotaRole.plugOther,
      _ => TasmotaRole.grid,
    };
    return TasmotaReader(
      host,
      port: port,
      path: role == TasmotaRole.grid ? field! : kTasmotaPlugPath,
      password: password,
      flip: flip,
      role: role,
    );
  }

  /// The plug's own power at the last [read] (W), when it is not used
  /// for Today ([TasmotaRole.plugOther]).
  double? _plugW;

  @override
  Map<String, String> get info => {
        if (_plugW case final w?) 'plug_w': '${(w / 10).round() * 10} W',
      };

  @override
  String get source => 'Tasmota';

  @override
  String toString() => 'TasmotaReader($host)';

  /// The request; the password, when set, in the query as documented.
  Uri get uri {
    final q = StringBuffer();
    if (password != null && password!.isNotEmpty) {
      q
        ..write('user=${Uri.encodeComponent(user ?? 'admin')}')
        ..write('&password=${Uri.encodeComponent(password!)}&');
    }
    q.write('cmnd=Status%2010');
    return lanUri('http', host, port, '/cm').replace(query: q.toString());
  }

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(uri, timeout: timeout);
    if (status == 401 || status == 403) {
      // Verbeteringen B7: a password sent and refused is the login
      // (expired); none sent: the web password is on (apiOff).
      throw DeviceException(
          password == null || password!.isEmpty
              ? DeviceFault.apiOff
              : DeviceFault.expired,
          'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    final at = now().toUtc();
    final LiveReading r;
    try {
      r = parse(json, at, path: path, flip: flip, scale: scale);
    } on DeviceException catch (e) {
      // Group AM (round 7): a typed path the device does not have: say
      // which ones it does have, instead of "an answer the app does not
      // know" (which asked whether the brand was right).
      if (role == TasmotaRole.grid && e.detail == 'no value') {
        throw TasmotaPathException(candidatePaths(json));
      }
      rethrow;
    }
    final w = r.gridW!;
    switch (role) {
      case TasmotaRole.grid:
        return r;
      case TasmotaRole.plugPv:
        // Production as a positive number (as plugs show it); a few watts
        // below zero at night are 0 W.
        return LiveReading(at: at, source: 'Tasmota', pvW: pvOrZero(w));
      case TasmotaRole.plugOther:
        _plugW = w;
        return LiveReading(at: at, source: 'Tasmota');
    }
  }

  /// Reads [path] under StatusSNS of a Status 10 answer [json].
  static LiveReading parse(
    Map json,
    DateTime atUtc, {
    required String path,
    bool flip = false,
    double scale = 1,
  }) {
    final sns = json['StatusSNS'];
    if (sns is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no StatusSNS');
    }
    Object? v = sns;
    for (final seg in segments(path)) {
      if (v is Map) {
        v = v.containsKey(seg) ? v[seg] : _keyIgnoringCase(v, seg);
      } else if (v is List) {
        final i = int.tryParse(seg);
        v = i != null && i >= 0 && i < v.length ? v[i] : null;
      } else {
        v = null;
      }
      if (v == null) break;
    }
    double? w;
    if (v is num) {
      w = v.toDouble();
    } else if (v is List && v.isNotEmpty && v.every((e) => e is num)) {
      w = v.fold<double>(0, (s, e) => s + (e as num));
    }
    if (w != null) w *= scale;
    if (w == null || !w.isFinite || w.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no value');
    }
    return LiveReading(at: atUtc, source: 'Tasmota', gridW: flip ? -w : w);
  }

  /// Group AM (round 7): [path] as the parts to walk. Typed as people
  /// copy it: spaces around it and around the dots go, and a leading
  /// "StatusSNS." (the whole path from the JSON) is the same path.
  static List<String> segments(String path) {
    final parts = [for (final p in path.trim().split('.')) p.trim()];
    if (parts.length > 1 && parts.first.toLowerCase() == 'statussns') {
      parts.removeAt(0);
    }
    return parts;
  }

  /// Group AM: the value of the one key of [m] that is [seg] in other
  /// letter case ("sml" for "SML"); null when there is none or more than
  /// one (Tasmota's keys are case-sensitive; people type them as they
  /// remember them).
  static Object? _keyIgnoringCase(Map m, String seg) {
    final l = seg.toLowerCase();
    Object? found;
    var n = 0;
    for (final e in m.entries) {
      if (e.key is String && (e.key as String).toLowerCase() == l) {
        found = e.value;
        n++;
      }
    }
    return n == 1 ? found : null;
  }

  /// Every path under StatusSNS of a Status 10 answer [json] that
  /// [parse] can read, in the answer's order: numbers, and lists of
  /// numbers (as a whole and per element). Empty when there are none.
  static List<String> candidatePaths(Map json) {
    final out = <String>[];
    void walk(Object? v, String at) {
      if (v is num) {
        if (at.isNotEmpty) out.add(at);
      } else if (v is Map) {
        v.forEach((k, e) {
          if (k is String && k.isNotEmpty && !k.contains('.')) {
            walk(e, at.isEmpty ? k : '$at.$k');
          }
        });
      } else if (v is List && at.isNotEmpty) {
        if (v.isNotEmpty && v.every((e) => e is num)) out.add(at);
        for (var i = 0; i < v.length; i++) {
          walk(v[i], '$at.$i');
        }
      }
    }

    final sns = json['StatusSNS'];
    if (sns is Map) walk(sns, '');
    return out;
  }
}

/// Group AM (round 7): the typed path is not in the device's answer;
/// [paths] are the ones it does have ([TasmotaReader.candidatePaths]),
/// for the link screen to name. Only JSON keys, never a value.
class TasmotaPathException extends DeviceException {
  final List<String> paths;
  const TasmotaPathException(this.paths)
      : super(DeviceFault.unknownAnswer, 'no value');
}
