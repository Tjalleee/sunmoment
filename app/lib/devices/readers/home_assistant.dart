// HOME ASSISTANT (20 December 2026; every device with a documented local
// interface that adds value): the household's own Home Assistant as the source
// of grid, panels and home battery, over its local WebSocket API, read only.
// Lets a household whose meter or inverter SunMoment cannot read itself use the
// sensors it already has in Home Assistant.
// [P] Home Assistant's developer docs (read 20 Dec 2026):
//   contributors.home-assistant.io/core/internals/websocket-api/: served
//   "at `/api/websocket`"; server → {"type": "auth_required",
//   "ha_version": "2026.10.0"}; client → {"type": "auth", "access_token":
//   "ABCDEFGH"}; server → {"type": "auth_ok", …} or `auth_invalid` and
//   closes; then commands carry an "id"; `get_states` is documented.
//   contributors.home-assistant.io/core/internals/rest-api/: port "8123 by
//   default, or 80 with the Supervisor"; "For a script, create a
//   long-lived access token on your profile, under **Security**."
// [P] Home Assistant's source, github.com/home-assistant/core, branch dev
// (Apache 2.0; read 20 Dec 2026):
//   homeassistant/components/websocket_api/auth.py: "auth_required",
//   "auth", "auth_ok", "auth_invalid" with {"type", "message"};
//   homeassistant/components/websocket_api/messages.py: a result is
//   {"id", "type": "result", "success": true, "result": …};
//   homeassistant/components/websocket_api/commands.py: "get_states"
//   sends every state the user may see (state.as_dict_json);
//   homeassistant/components/energy/websocket_api.py: "energy/get_prefs"
//   answers `manager.data`, or the error ERR_NOT_FOUND "No prefs"; it has
//   no require_admin (energy/save_prefs has), so a non-admin token reads
//   it. Not in the docs pages: official but internal, it may change, so
//   the owner can always name the sensors instead (the explicit ids);
//   homeassistant/components/energy/data.py, EnergyPreferences:
//   "energy_sources": a list of sources by "type":
//   - "grid" (GridSourceType): `stat_rate` "positive when consuming from
//     grid, negative when exporting"; the legacy shape
//     (LegacyGridSourceType) has "power": [GridPowerSourceType] whose
//     `stat_rate` is "statistic_id of a power meter (kW) / negative values
//     indicate grid return / This is either the original sensor or a
//     generated template sensor". Several grid sources may exist: summed.
//   - "solar" (SolarSourceType): optional `stat_rate`; several are summed.
//   - "battery" (BatterySourceType): `stat_rate` "positive when
//     discharging, negative when charging"; `stat_soc` "statistic_id of a
//     sensor (unit %) reporting the battery state of charge"; `capacity`
//     "usable capacity in kWh, used to weight the combined state of
//     charge".
//   `power_config` keeps the user's own sensors (stat_rate_inverted,
//   stat_rate_from/to); `stat_rate` is already the normalised one, so only
//   `stat_rate` is read. Statistic ids that are not entity ids (external
//   statistics, "domain:name") have no state and are skipped.
// Signs: as Home Assistant's (above), which are this app's (live_reading):
// grid + from the grid, battery + discharging. Explicitly named sensors
// have no documented sign: + is taken as from the grid / discharging, and
// [flip] / [flipBattery] turn them around (the test report shows the sign).
// Units: attributes.unit_of_measurement, W, kW or MW (the source comment
// says kW but many sensors are in W); the charge only in %; "unavailable",
// "unknown" or anything not a number is no value.
// Only reading commands are ever sent: auth, energy/get_prefs, get_states,
// then the socket is closed: never call_service, fire_event,
// energy/save_prefs or a subscription. Message ids count up from 1.
// The token comes from the owner's own Home Assistant (best: a separate
// non-admin user); it is held in DeviceSecrets by the caller, only sent in
// the auth message, and never logged or put in an exception. Kept: the
// Home Assistant version (DeviceInfoSource) and which way the sensors were
// found; not kept: entity ids, names, states of anything else, the
// location or the config.
// Why its own small WebSocket client: get_states can be large (a house
// with a thousand entities sends about 1 MB in one message), so this
// reader may read up to [kHaMaxBytes] = 2 MB, more than the 64 KB of the
// others; dart:io's WebSocket only hands over a message after it has
// buffered all of it, however big. Reading the frames here counts every
// byte as it arrives and stops at the cap, so the read stays bounded.
// A bad token (auth_invalid) is DeviceFault.expired, as HomeWizard v2 does
// with its 401/403: the link is fine, the token must be made again.
// wss (an https Home Assistant): only with a certificate the phone trusts
// for the address used; a self-signed one is refused (unknownAnswer
// 'certificate'); the plain ws:// on the home network is the usual way.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';
import '../lan_hash.dart';

/// Home Assistant's default port (REST page).
const kHaPort = 8123;

/// The WebSocket path (WebSocket page).
const kHaPath = '/api/websocket';

/// Home Assistant's mDNS type (its own source, components/zeroconf/const.py,
/// ZEROCONF_TYPE, read 25 December 2026).
const kHaMdnsType = '_home-assistant._tcp';

/// The most this reader reads in one round: get_states sends every entity
/// in one message (see the header). Still a cap.
const kHaMaxBytes = 2 * 1024 * 1024;

/// Three round trips and a large get_states on a small computer (a
/// Raspberry Pi) take longer than one GET.
const kHaWait = Duration(seconds: 8);

/// Verbeteringen B23: how long the energy dashboard's answer is used
/// before a full round asks it again.
const kHaPrefsFor = Duration(minutes: 10);

/// How the sensors were found.
enum HaSensorsFrom { energy, entities }

class HomeAssistantReader implements DeviceReader, DeviceInfoSource {
  final String host;
  final int? port;
  final bool secure;
  final String _token;
  final String? gridEntity;
  final String? pvEntity;
  final String? batteryPowerEntity;
  final String? batterySocEntity;
  final bool flip;
  final bool flipBattery;
  final DateTime Function() now;
  final Map<String, String> _info = {};

  /// [token]: a long-lived access token of the owner's Home Assistant.
  /// The explicit entity ids, when given, are used for that value instead
  /// of the energy dashboard's sensors (the owner's own choice wins).
  HomeAssistantReader(
    this.host, {
    required this._token,
    this.port,
    this.secure = false,
    this.gridEntity,
    this.pvEntity,
    this.batteryPowerEntity,
    this.batterySocEntity,
    this.flip = false,
    this.flipBattery = false,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Home Assistant';

  @override
  Map<String, String> get info => Map.unmodifiable(_info);

  @override
  String toString() => 'HomeAssistantReader($host)';

  /// Verbeteringen B23: after one full round, the energy dashboard's
  /// answer per Home Assistant and token (only its MD5, in memory), for
  /// [kHaPrefsFor]; meanwhile only the few sensors are read, one REST GET
  /// each, instead of every entity of the house every 10 s.
  /// [P] contributors.home-assistant.io/core/internals/rest-api/ (read 21
  /// Dec 2026): "Every request needs an access token in the
  /// `Authorization` header" (Bearer); `GET /api/states/<entity_id>`:
  /// "Returns the state of one entity, or 404."
  static final Map<String, ({Object? prefs, DateTime at, String sensors})>
      _known = {};

  /// Tests start every case clean.
  static void resetKnown() => _known.clear();

  String get _knownKey =>
      '$host|${port ?? ''}|$secure|${_hex(lanMd5(utf8.encode(_token)))}';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    if (_token.trim().isEmpty) throw const DeviceException(DeviceFault.expired);
    final k = _known[_knownKey];
    if (k != null && keptWithin(now(), k.at, kHaPrefsFor)) {
      final r = await _restRound(k.prefs, timeout);
      if (r != null) {
        _info['sensors'] = k.sensors;
        return r;
      }
      _known.remove(_knownKey);
    }
    final r = await _socketRead(timeout);
    _known[_knownKey] =
        (prefs: _lastPrefs, at: now(), sensors: _info['sensors'] ?? '');
    return r;
  }

  Object? _lastPrefs;

  /// B23: the sensors by REST; null when this way does not work (a sensor
  /// gone, an answer it does not know): then the full round.
  Future<LiveReading?> _restRound(Object? prefs, Duration timeout) async {
    final e = _EnergySensors.of(prefs);
    final ids = <String>{
      ...(_ok(gridEntity) == null ? e.grid : [_ok(gridEntity)!]),
      ...(_ok(pvEntity) == null ? e.pv : [_ok(pvEntity)!]),
      ...(_ok(batteryPowerEntity) == null
          ? e.batteryPower
          : [_ok(batteryPowerEntity)!]),
      ...(_ok(batterySocEntity) == null
          ? [for (final (id, _) in e.soc) id]
          : [_ok(batterySocEntity)!]),
    };
    if (ids.isEmpty || ids.length > 8) return null;
    final watch = Stopwatch()..start();
    final states = <Map>[];
    try {
      for (final id in ids) {
        final left = timeout - watch.elapsed;
        if (left <= Duration.zero) return null;
        final (st, json) = await getLanJson(
          lanUri(secure ? 'https' : 'http', host, port ?? kHaPort,
              '/api/states/$id'),
          timeout: left,
          headers: {'Authorization': 'Bearer $_token'},
        );
        if (st == 401 || st == 403) {
          throw const DeviceException(DeviceFault.expired, 'auth');
        }
        if (st != 200 || json is! Map || json['entity_id'] != id) return null;
        states.add(json);
      }
      if (askPanelCounter && _ok(pvEntity) == null) {
        for (final id in e.pvEnergy.take(4)) {
          final left = timeout - watch.elapsed;
          if (left <= Duration.zero) break;
          // An extra: without it the reading stands.
          try {
            final (st, json) = await getLanJson(
              lanUri(secure ? 'https' : 'http', host, port ?? kHaPort,
                  '/api/states/$id'),
              timeout: left,
              headers: {'Authorization': 'Bearer $_token'},
            );
            if (st == 200 && json is Map && json['entity_id'] == id) {
              states.add(json);
            }
          } on DeviceException {
            break;
          }
        }
      }
      return parse(
        prefs,
        states,
        now().toUtc(),
        gridEntity: gridEntity,
        pvEntity: pvEntity,
        batteryPowerEntity: batteryPowerEntity,
        batterySocEntity: batterySocEntity,
        flip: flip,
        flipBattery: flipBattery,
      );
    } on DeviceException catch (x) {
      if (x.fault == DeviceFault.expired || x.fault == DeviceFault.notPrivate) {
        rethrow;
      }
      return null;
    } on TlsException {
      return null;
    }
  }

  Future<LiveReading> _socketRead(Duration timeout) async {
    final ip = await lanAddress(host);
    final wait = timeout < kHaWait ? kHaWait : timeout;
    final client = HttpClient()
      ..connectionTimeout = kConnectTimeout
      ..findProxy = ((_) => 'DIRECT')
      ..userAgent = 'SunMoment';
    _HaSocket? ws;
    try {
      return await () async {
        ws = await _HaSocket.connect(
          client,
          lanUri(secure ? 'https' : 'http', ip, port ?? kHaPort, kHaPath),
        );
        return await _round(ws!);
      }().timeout(wait);
    } on DeviceException {
      rethrow;
    } on TimeoutException {
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    } on SocketException catch (e) {
      throw socketFault(e);
    } on TlsException {
      throw const DeviceException(DeviceFault.unknownAnswer, 'certificate');
    } on HttpException catch (e) {
      throw DeviceException(DeviceFault.unknownAnswer, e.message);
    } finally {
      ws?.close();
      client.close(force: true);
    }
  }

  Future<LiveReading> _round(_HaSocket ws) async {
    final hello = await ws.nextJson();
    if (hello['type'] != 'auth_required') {
      throw const DeviceException(
        DeviceFault.unknownAnswer,
        'not home assistant',
      );
    }
    _version(hello['ha_version']);
    ws.sendJson({'type': 'auth', 'access_token': _token});
    final auth = await ws.nextJson();
    if (auth['type'] == 'auth_invalid') {
      throw const DeviceException(DeviceFault.expired, 'auth');
    }
    if (auth['type'] != 'auth_ok') {
      throw const DeviceException(DeviceFault.unknownAnswer, 'auth');
    }
    _version(auth['ha_version']);
    var id = 0;
    Future<Map> command(String type) async {
      final n = ++id;
      ws.sendJson({'id': n, 'type': type});
      while (true) {
        final m = await ws.nextJson();
        if (m['id'] == n && m['type'] == 'result') return m;
      }
    }

    // No prefs ("No prefs"), or no energy integration (unknown_command):
    // then only the explicit ids.
    final p = await command('energy/get_prefs');
    final prefs = p['success'] == true ? p['result'] : null;
    _lastPrefs = prefs;
    final s = await command('get_states');
    if (s['success'] != true || s['result'] is! List) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'states');
    }
    final r = parse(
      prefs,
      s['result'] as List,
      now().toUtc(),
      gridEntity: gridEntity,
      pvEntity: pvEntity,
      batteryPowerEntity: batteryPowerEntity,
      batterySocEntity: batterySocEntity,
      flip: flip,
      flipBattery: flipBattery,
    );
    _info['sensors'] =
        sensorsFrom(
              prefs,
              gridEntity: gridEntity,
              pvEntity: pvEntity,
              batteryPowerEntity: batteryPowerEntity,
              batterySocEntity: batterySocEntity,
            ) ==
            HaSensorsFrom.energy
        ? 'energy'
        : 'entities';
    return r;
  }

  void _version(Object? v) {
    if (v is String && RegExp(r'^[0-9][0-9a-z.]{0,23}$').hasMatch(v)) {
      _info['version'] = v;
    }
  }

  /// Whether the energy dashboard gave any of the values (else only the
  /// explicit ids).
  static HaSensorsFrom sensorsFrom(
    Object? prefs, {
    String? gridEntity,
    String? pvEntity,
    String? batteryPowerEntity,
    String? batterySocEntity,
  }) {
    final e = _EnergySensors.of(prefs);
    final fromPrefs =
        (_ok(gridEntity) == null && e.grid.isNotEmpty) ||
        (_ok(pvEntity) == null && e.pv.isNotEmpty) ||
        (_ok(batteryPowerEntity) == null && e.batteryPower.isNotEmpty) ||
        (_ok(batterySocEntity) == null && e.soc.isNotEmpty);
    return fromPrefs ? HaSensorsFrom.energy : HaSensorsFrom.entities;
  }

  /// [prefs]: the result of energy/get_prefs (null: none); [states]: the
  /// result of get_states. Pure. Throws [DeviceException].
  static LiveReading parse(
    Object? prefs,
    List states,
    DateTime atUtc, {
    String? gridEntity,
    String? pvEntity,
    String? batteryPowerEntity,
    String? batterySocEntity,
    bool flip = false,
    bool flipBattery = false,
  }) {
    final e = _EnergySensors.of(prefs);
    final g = _ok(gridEntity), p = _ok(pvEntity);
    final bp = _ok(batteryPowerEntity), bs = _ok(batterySocEntity);
    final gridIds = g != null ? [g] : e.grid;
    final pvIds = p != null ? [p] : e.pv;
    final batIds = bp != null ? [bp] : e.batteryPower;
    final socs = bs != null ? [(bs, null)] : e.soc;
    if (gridIds.isEmpty && pvIds.isEmpty && batIds.isEmpty && socs.isEmpty) {
      throw const DeviceException(
        DeviceFault.unknownAnswer,
        'no power sensors',
      );
    }
    final byId = <String, Map>{};
    for (final s in states) {
      if (s is Map && s['entity_id'] is String) {
        byId[s['entity_id'] as String] = s;
      }
    }
    var grid = _sum(gridIds, byId);
    if (grid != null && g != null && flip) grid = -grid;
    var pv = _sum(pvIds, byId);
    // AM1: a few watts below 0 is 0; far below 0 (a sensor that counts
    // production as negative) is no value, not a real-looking 0 W (B9).
    pv = pvOrZero(pv);
    var bat = _sum(batIds, byId);
    if (bat != null && bp != null && flipBattery) bat = -bat;
    double? soc;
    List<double>? socList;
    final vals = [for (final (id, _) in socs) _pct(byId[id])];
    if (vals.length == 1) {
      soc = vals.single;
    } else if (vals.length > 1 && vals.every((v) => v != null)) {
      final caps = [for (final (_, c) in socs) c];
      if (caps.every((c) => c != null && c > 0)) {
        var sum = 0.0, cap = 0.0;
        for (var i = 0; i < vals.length; i++) {
          sum += vals[i]! * caps[i]!;
          cap += caps[i]!;
        }
        soc = sum / cap;
      } else {
        socList = [for (final v in vals) v!];
      }
    }
    // The battery's size as Home Assistant knows it, only when every
    // battery has one and the batteries were not named by hand.
    final capKwh =
        bp == null &&
            bs == null &&
            e.capacities.isNotEmpty &&
            e.capacities.every((c) => c != null && c > 0)
        ? e.capacities.fold<double>(0, (a, c) => a + c!)
        : null;
    final r = LiveReading(
      at: atUtc,
      source: 'Home Assistant',
      gridW: grid,
      pvW: pv,
      batteryW: bat,
      batterySocPct: soc,
      batterySocs: socList,
      batteryWh: capKwh == null ? null : capKwh * 1000,
      counter: p != null ? null : _counter(e, byId),
    );
    if (r.gridW == null &&
        r.pvW == null &&
        r.batteryW == null &&
        r.batterySocPct == null &&
        r.batterySocs == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }

  /// The panels' counter: the sum of the sensors the owner put under
  /// "Solar production" in the energy dashboard (stat_energy_from), as old
  /// as the one heard longest ago. Null when a panel source has none.
  static PanelCounter? _counter(_EnergySensors e, Map<String, Map> byId) {
    if (e.pvEnergy.isEmpty || e.pvEnergyMissing) return null;
    var wh = 0.0, step = 0.0;
    DateTime? oldest;
    for (final id in e.pvEnergy) {
      final st = byId[id];
      final v = _value(st);
      final f = switch (_unit(st)) {
        'Wh' => 1.0,
        'kWh' => 1000.0,
        'MWh' => 1000000.0,
        _ => null,
      };
      final at = [
        for (final k in ['last_reported', 'last_updated'])
          if (st?[k] case final String t) ?DateTime.tryParse(t)?.toUtc(),
      ]..sort();
      if (v == null || f == null || v < 0 || at.isEmpty) return null;
      wh += v * f;
      final own = stepOf(st!['state']) * f;
      if (own > step) step = own;
      if (oldest == null || at.last.isBefore(oldest)) oldest = at.last;
    }
    return PanelCounter.of(wh, stepWh: step, at: oldest, atPanels: true);
  }

  /// The sum of [ids]' power in W; null when any of them has no value (a
  /// part would look like the whole).
  static double? _sum(List<String> ids, Map<String, Map> byId) {
    if (ids.isEmpty) return null;
    var sum = 0.0;
    for (final id in ids) {
      final w = _watts(byId[id]);
      if (w == null) return null;
      sum += w;
    }
    return sum.abs() > kLiveMaxW ? null : sum;
  }

  static double? _watts(Map? state) {
    final v = _value(state);
    if (v == null) return null;
    final f = switch (_unit(state)) {
      'W' => 1.0,
      'kW' => 1000.0,
      'MW' => 1000000.0,
      _ => null,
    };
    if (f == null) return null;
    final w = v * f;
    return w.isFinite && w.abs() <= kLiveMaxW ? w : null;
  }

  static double? _pct(Map? state) {
    final v = _value(state);
    if (v == null || _unit(state) != '%' || v < 0 || v > 100) return null;
    return v;
  }

  static double? _value(Map? state) {
    final s = state?['state'];
    final v = s is num
        ? s.toDouble()
        : s is String
        ? double.tryParse(s.trim())
        : null;
    return v != null && v.isFinite ? v : null;
  }

  static String? _unit(Map? state) {
    final a = state?['attributes'];
    final u = a is Map ? a['unit_of_measurement'] : null;
    return u is String ? u.trim() : null;
  }

  /// [id] when it is an entity id (Home Assistant's valid_entity_id shape).
  static String? _ok(Object? id) =>
      id is String && RegExp(r'^[a-z0-9_]+\.[a-z0-9_]+$').hasMatch(id.trim())
      ? id.trim()
      : null;
}

/// The power sensors of the energy dashboard (energy/data.py).
class _EnergySensors {
  final List<String> grid = [];
  final List<String> pv = [];
  final List<String> pvEnergy = [];
  bool pvEnergyMissing = false;
  final List<String> batteryPower = [];
  final List<(String, double?)> soc = [];
  final List<double?> capacities = [];

  static _EnergySensors of(Object? prefs) {
    final e = _EnergySensors();
    final sources = prefs is Map ? prefs['energy_sources'] : null;
    if (sources is! List) return e;
    for (final s in sources) {
      if (s is! Map) continue;
      switch (s['type']) {
        case 'grid':
          final r = HomeAssistantReader._ok(s['stat_rate']);
          if (r != null) e.grid.add(r);
          // The legacy shape: "power": [{"stat_rate": …}].
          final legacy = s['power'];
          if (r == null && legacy is List) {
            for (final p in legacy) {
              final lr = p is Map
                  ? HomeAssistantReader._ok(p['stat_rate'])
                  : null;
              if (lr != null) e.grid.add(lr);
            }
          }
        case 'solar':
          final r = HomeAssistantReader._ok(s['stat_rate']);
          if (r != null) e.pv.add(r);
          final total = HomeAssistantReader._ok(s['stat_energy_from']);
          if (total != null) {
            e.pvEnergy.add(total);
          } else {
            e.pvEnergyMissing = true;
          }
        case 'battery':
          final r = HomeAssistantReader._ok(s['stat_rate']);
          if (r != null) e.batteryPower.add(r);
          final c = numOrNull(s['capacity']);
          final cap = c != null && c.isFinite ? c : null;
          final soc = HomeAssistantReader._ok(s['stat_soc']);
          if (soc != null) e.soc.add((soc, cap));
          e.capacities.add(cap);
      }
    }
    return e;
  }
}

/// A WebSocket client with only what this reader needs (RFC 6455): one
/// text message out at a time, text messages in, every byte counted.
class _HaSocket {
  final Socket _socket;
  final _messages = StreamController<String>();
  late final StreamIterator<String> _next = StreamIterator(_messages.stream);
  final List<int> _buf = [];
  final BytesBuilder _frag = BytesBuilder(copy: false);
  int _total = 0;
  bool _closed = false;
  final _rnd = Random.secure();

  _HaSocket._(this._socket) {
    _socket.listen(
      _onData,
      onError: (Object e) {
        _fail(
          DeviceException(
            DeviceFault.unknownAnswer,
            e is SocketException ? 'socket' : 'error',
          ),
        );
      },
      onDone: () {
        _fail(const DeviceException(DeviceFault.unknownAnswer, 'closed'));
      },
      cancelOnError: true,
    );
  }

  static Future<_HaSocket> connect(HttpClient client, Uri uri) async {
    final key = base64.encode(
      List<int>.generate(16, (_) => Random.secure().nextInt(256)),
    );
    final rq = await client.openUrl('GET', uri);
    rq.followRedirects = false;
    rq.headers
      ..set(HttpHeaders.connectionHeader, 'Upgrade')
      ..set(HttpHeaders.upgradeHeader, 'websocket')
      ..set('Sec-WebSocket-Version', '13')
      ..set('Sec-WebSocket-Key', key);
    final rs = await rq.close();
    if (rs.statusCode != HttpStatus.switchingProtocols) {
      throw DeviceException(
        DeviceFault.unknownAnswer,
        'status ${rs.statusCode}',
      );
    }
    final want = base64.encode(
      lanSha1(utf8.encode('${key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11')),
    );
    if ((rs.headers.value(HttpHeaders.upgradeHeader) ?? '').toLowerCase() !=
            'websocket' ||
        rs.headers.value('Sec-WebSocket-Accept') != want) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'handshake');
    }
    return _HaSocket._(await rs.detachSocket());
  }

  /// The next message as a JSON object.
  Future<Map> nextJson() async {
    if (!await _next.moveNext()) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'closed');
    }
    Object? j;
    try {
      j = jsonDecode(_next.current);
    } on FormatException {
      j = null;
    }
    if (j is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not json');
    }
    return j;
  }

  void sendJson(Map<String, Object?> m) => _send(1, utf8.encode(jsonEncode(m)));

  /// A masked client frame (RFC 6455 §5.2, §5.3).
  void _send(int opcode, List<int> payload) {
    if (_closed) return;
    final n = payload.length;
    final head = BytesBuilder()..addByte(0x80 | opcode);
    if (n < 126) {
      head.addByte(0x80 | n);
    } else if (n < 65536) {
      head
        ..addByte(0x80 | 126)
        ..add([n >> 8, n & 0xff]);
    } else {
      head.addByte(0x80 | 127);
      for (var i = 7; i >= 0; i--) {
        head.addByte((n >> (8 * i)) & 0xff);
      }
    }
    final mask = List<int>.generate(4, (_) => _rnd.nextInt(256));
    head.add(mask);
    final body = Uint8List(n);
    for (var i = 0; i < n; i++) {
      body[i] = payload[i] ^ mask[i & 3];
    }
    head.add(body);
    _socket.add(head.takeBytes());
  }

  void _onData(Uint8List chunk) {
    if (_closed) return;
    _total += chunk.length;
    if (_total > kHaMaxBytes) {
      _fail(const DeviceException(DeviceFault.unknownAnswer, 'too big'));
      return;
    }
    _buf.addAll(chunk);
    while (!_closed) {
      if (_buf.length < 2) return;
      final b0 = _buf[0], b1 = _buf[1];
      if (b1 & 0x80 != 0 || b0 & 0x70 != 0) {
        // A server never masks; no extension was asked for.
        _fail(const DeviceException(DeviceFault.unknownAnswer, 'frame'));
        return;
      }
      var len = b1 & 0x7f;
      var at = 2;
      if (len == 126) {
        if (_buf.length < 4) return;
        len = (_buf[2] << 8) | _buf[3];
        at = 4;
      } else if (len == 127) {
        if (_buf.length < 10) return;
        len = 0;
        for (var i = 2; i < 10; i++) {
          if (len > kHaMaxBytes) break;
          len = (len << 8) | _buf[i];
        }
        at = 10;
      }
      if (len > kHaMaxBytes) {
        _fail(const DeviceException(DeviceFault.unknownAnswer, 'too big'));
        return;
      }
      if (_buf.length < at + len) return;
      final payload = Uint8List.fromList(_buf.sublist(at, at + len));
      _buf.removeRange(0, at + len);
      _frame(b0 & 0x80 != 0, b0 & 0x0f, payload);
    }
  }

  void _frame(bool fin, int opcode, Uint8List payload) {
    switch (opcode) {
      case 0x0 || 0x1 || 0x2:
        _frag.add(payload);
        if (!fin) return;
        final bytes = _frag.takeBytes();
        try {
          _messages.add(utf8.decode(bytes));
        } on FormatException {
          _fail(const DeviceException(DeviceFault.unknownAnswer, 'not text'));
        }
      case 0x8:
        final code = payload.length >= 2
            ? (payload[0] << 8) | payload[1]
            : null;
        _fail(DeviceException(DeviceFault.unknownAnswer, 'closed $code'));
      case 0x9:
        _send(0xA, payload);
      case 0xA:
        break;
      default:
        _fail(const DeviceException(DeviceFault.unknownAnswer, 'frame'));
    }
  }

  void _fail(DeviceException e) {
    if (_closed) return;
    if (!_messages.isClosed) {
      _messages.addError(e);
      _messages.close();
    }
    close();
  }

  /// A normal close frame, then the socket is gone.
  void close() {
    if (!_closed) {
      try {
        _send(0x8, const [0x03, 0xe8]);
      } catch (_) {}
    }
    _closed = true;
    if (!_messages.isClosed) _messages.close();
    _socket.destroy();
  }
}

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
