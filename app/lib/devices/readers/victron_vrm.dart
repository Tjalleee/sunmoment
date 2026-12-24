// KOPPEL-CLOUD (21 December 2026): a Victron installation through the VRM
// API v2, with an access token the user makes in their own VRM account.
// Read only; a cloud route with the user's own key, test builds only
// (devices/cloud_http.dart has the guards). The local route (a GX device
// over Modbus TCP, victron_modbus.dart) stays first; this is for when the
// local one does not work.
// Facts only from internal notes §2
// (OpenAPI spec read in full):
//   Server https://vrmapi.victronenergy.com/v2.
//   "Access token. Uses the `Token <token_value>` format. This is commonly
//   used for third party applications using the VRM API."
//   Header x-authorization: Token <token> (components.yaml).
//   GET /users/me → the user's id; GET /users/{idUser}/installations →
//   idSite; GET /installations/{idSite}/diagnostics?count=… → records[]
//   with dbusServiceType, dbusPath, code, rawValue, formattedValue,
//   timestamp.
//   Values by dbusPath of com.victronenergy.system: /Ac/Grid/L1..L3/Power
//   (grid), /Dc/Pv/Power + /Ac/PvOnGrid/L*/Power (solar), /Dc/Battery/Soc,
//   /Dc/Battery/Power, /Ac/ConsumptionOnInput|OnOutput/L*/Power (home).
//   "Whether VRM returns exactly these paths in diagnostics: test."
//   Limit: "rolling window of max 200 requests … (so on average maximum
//   of 3 requests per second won't get rate limited)"; on 429 the header
//   Retry-After. This reader asks at most once a minute (CloudThrottle).
//   The /stats?type=live_feed fallback is not built: J gives no fields.
// Signs for LiveReading: grid as Victron's system service says it ("Power
// supplied by Grid to system", + from the grid); the battery turned
// around (system "Battery Power": "Positive: battery being charged",
// victron_modbus.dart [P]; LiveReading: + discharging). The house's own
// use is not a LiveReading field and is not read.
// J does not name the fields of /users/me: the id is taken from "idUser"
// or "user"."id" (both looked for; the first real token confirms it).
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../cloud_http.dart';
import '../device_reader.dart';

const kVrmBase = '/v2';

/// Records asked per diagnostics call (J: "?count=…", no value given).
/// Verbeteringen B33: kept until the first real token's report shows how
/// many records a system has ("Records"); the answer is size-capped
/// (kCloudMaxBytes).
const kVrmDiagnosticsCount = '1000';

/// The user has more than one installation in VRM: the screen lets them
/// choose ([sites]), then tests again with the chosen id.
class VictronChooseSite extends DeviceException {
  final List<int> sites;
  const VictronChooseSite(this.sites)
      : super(DeviceFault.unknownAnswer, 'choose');
}

class VictronVrmReader implements DeviceReader, DeviceInfoSource {
  /// The user's own access token.
  final String token;

  /// The installation (idSite) stored with the link; null: the only one.
  final int? site;
  final DateTime Function() now;

  VictronVrmReader({required this.token, this.site, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Victron';

  /// Verbeteringen B33: how many records the last diagnostics answer
  /// held, for the test report (to set [kVrmDiagnosticsCount] just above
  /// it once a real token has answered).
  int? _records;

  @override
  Map<String, String> get info => {
        'route': 'cloud',
        if (_records case final n?) 'records': '$n',
      };

  /// The installation each token read last (in memory), so a link saved
  /// without one does not ask /users/me every minute.
  static final Map<String, int> _siteFor = {};

  String get _siteSlot =>
      CloudThrottle.keyOf('vrm', kVictronVrmHost, null, token);

  /// The installation [token] read last (the screen stores it with the
  /// link); null: none yet.
  static int? lastSite(String token) =>
      _siteFor[CloudThrottle.keyOf('vrm', kVictronVrmHost, null, token)];

  /// The installation that was read (for the link: [DeviceConfig.field]).
  int? get foundSite => site ?? _siteFor[_siteSlot];

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) =>
      CloudThrottle.run(
          CloudThrottle.keyOf('vrm', kVictronVrmHost, site?.toString(), token),
          _read);

  Future<Object?> _get(String path, [Map<String, String>? query]) async {
    final a = await cloudRequest(
        cloudUri(kVictronVrmHost, '$kVrmBase$path', query),
        headers: {'x-authorization': 'Token $token'});
    if (a.status == 401 || a.status == 403) {
      throw const DeviceException(DeviceFault.expired);
    }
    if (a.status == 429) {
      throw CloudBusyException(retryAfter(a.headers) ?? kCloudEvery);
    }
    if (a.status != 200 || a.json == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status ${a.status}');
    }
    return a.json;
  }

  /// The installations (idSite) of this token's user.
  Future<List<int>> sites() async {
    final me = await _get('/users/me');
    final id = userIdIn(me);
    if (id == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no user');
    }
    return sitesIn(await _get('/users/$id/installations'));
  }

  Future<LiveReading> _read() async {
    var id = foundSite;
    if (id == null) {
      final all = await sites();
      if (all.isEmpty) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no site');
      }
      if (all.length > 1) throw VictronChooseSite(all);
      id = all.single;
    }
    final json = await _get(
        '/installations/$id/diagnostics', {'count': kVrmDiagnosticsCount});
    final r = parse(json, now().toUtc());
    final recs = json is Map ? json['records'] : null;
    if (recs is List) _records = recs.length;
    _siteFor[_siteSlot] = id;
    return r;
  }

  /// The user's id in /users/me ("idUser", or "user"."id").
  static int? userIdIn(Object? json) {
    if (json is! Map) return null;
    final u = json['user'];
    return _int(json['idUser']) ??
        (u is Map ? (_int(u['id']) ?? _int(u['idUser'])) : null);
  }

  /// The idSite of each record in /users/{idUser}/installations.
  static List<int> sitesIn(Object? json) {
    final recs = json is Map ? json['records'] : null;
    if (recs is! List) return const [];
    return [
      for (final r in recs)
        if (r is Map) ?_int(r['idSite']),
    ];
  }

  static const _system = {null, 'system', 'com.victronenergy.system'};

  static const _gridPaths = [
    '/Ac/Grid/L1/Power',
    '/Ac/Grid/L2/Power',
    '/Ac/Grid/L3/Power',
  ];

  /// Verbeteringen B10: solar on DC, and AC-coupled on the grid side, on
  /// the Multi's output (the common setup: micro-inverters on AC-out) and
  /// on the genset side. [P] Victron's own dbus list
  /// (github.com/victronenergy/venus/wiki/dbus, com.victronenergy.system):
  /// "/Ac/PvOnGrid/*", "/Ac/PvOnOutput/*", "/Ac/PvOnGenset/*" "<- Same
  /// subpaths as /Ac/Consumption" ("/Ac/Consumption/L1/Power" … L3).
  static const _pvPaths = [
    '/Dc/Pv/Power',
    '/Ac/PvOnGrid/L1/Power',
    '/Ac/PvOnGrid/L2/Power',
    '/Ac/PvOnGrid/L3/Power',
    '/Ac/PvOnOutput/L1/Power',
    '/Ac/PvOnOutput/L2/Power',
    '/Ac/PvOnOutput/L3/Power',
    '/Ac/PvOnGenset/L1/Power',
    '/Ac/PvOnGenset/L2/Power',
    '/Ac/PvOnGenset/L3/Power',
  ];

  static const _used = {
    ..._gridPaths,
    ..._pvPaths,
    '/Dc/Battery/Power',
    '/Dc/Battery/Soc',
    '/Dc/Battery/Voltage',
    '/Dc/Battery/Current',
  };

  /// Verbeteringen B11: a record's `timestamp` in ms since 1970, only when
  /// it is plainly seconds (10 digits) or milliseconds (13 digits); the
  /// VRM spec says "Timestamp at which this data was logged", integer, no
  /// unit. Anything else: null (the phone's time stays).
  static int? _epochMs(Object? v) {
    final t = v is num && v.isFinite
        ? v.toInt()
        : (v is String ? int.tryParse(v.trim()) : null);
    if (t == null) return null;
    if (t >= 1000000000 && t < 10000000000) return t * 1000;
    if (t >= 1000000000000 && t < 10000000000000) return t;
    return null;
  }

  /// [json]: the body of /installations/{idSite}/diagnostics.
  static LiveReading parse(Object? json, DateTime atUtc) {
    final recs = json is Map ? json['records'] : null;
    if (recs is! List) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no records');
    }
    final got = <String, double>{};
    // Verbeteringen B11: the newest record time of the values used.
    int? newest;
    for (final r in recs) {
      if (r is! Map) continue;
      if (!_system.contains(r['dbusServiceType'])) continue;
      final path = r['dbusPath'];
      final raw = r['rawValue'];
      final v = raw is num
          ? raw.toDouble()
          : (raw is String ? double.tryParse(raw.trim()) : null);
      if (path is! String || v == null || !v.isFinite) continue;
      if (got.containsKey(path)) continue;
      got[path] = v;
      if (!_used.contains(path)) continue;
      final t = _epochMs(r['timestamp']);
      if (t != null && (newest == null || t > newest)) newest = t;
    }
    double? sum(List<String> paths) {
      double? t;
      for (final p in paths) {
        if (got[p] case final v?) t = (t ?? 0) + v;
      }
      return t;
    }

    final grid = sum(_gridPaths);
    final pv = sum(_pvPaths);
    // Koppel-9 D: real VRM records (the public demo installation,
    // captured in github.com/gimi-q/victron-vrm-mcp, MIT) carry the
    // system's /Dc/Battery/Voltage and /Dc/Battery/Current but no
    // /Dc/Battery/Power; then power = V × I (same sign: + charging).
    final bv = got['/Dc/Battery/Voltage'], bc = got['/Dc/Battery/Current'];
    final bat = got['/Dc/Battery/Power'] ??
        (bv != null && bc != null && bv > 0 && bv < 1000 ? bv * bc : null);
    final soc = got['/Dc/Battery/Soc'];
    if (grid == null && pv == null && bat == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no system data');
    }
    // Verbeteringen B11: the values are what the GX last uploaded; their
    // own time (never later than now), so an hours-old upload is not
    // "nu" on Today.
    var at = atUtc;
    if (newest != null) {
      final t = DateTime.fromMillisecondsSinceEpoch(newest, isUtc: true);
      if (t.isBefore(atUtc)) at = t;
    }
    return LiveReading(
      at: at,
      source: 'Victron',
      gridW: grid,
      // AM1: a few watts below 0 is 0; far below 0 is no value (B9).
      pvW: pvOrZero(pv),
      batteryW: bat == null ? null : -bat,
      batterySocPct: soc,
    );
  }
}

int? _int(Object? v) => v is int
    ? v
    : (v is num && v.isFinite && v == v.roundToDouble()
        ? v.toInt()
        : (v is String ? int.tryParse(v.trim()) : null));
