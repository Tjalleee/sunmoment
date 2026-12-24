// ESPHOME-P1 (20 December 2026; every device with a documented local interface
// that adds value): a P1 reader with ESPHome firmware (the Zuidwijk SlimmeLezer
// / SlimmeLezer+ and other ESPHome DSMR readers) as the grid meter, over
// ESPHome's web_server REST API, read only. Beta: entity names depend on each
// firmware.
// [P] esphome.io/web-api/ (read 20 Dec 2026): "All calls to this API
//   follow the URL schema /<domain>/<entity_name>[/<action>?<param>=
//   <value>]"; "entity_name is the name of the entity exactly as
//   configured in YAML (including spaces and UTF-8 characters)"; GET reads
//   state; example {"id": "sensor/Outside Temperature", "state": "19.8 °C",
//   "value": 19.76666}. Ids: "Since ESPHome 2026.8.0, the id field uses
//   this format" (domain/entity_name); "From 2026.1.3 up to 2026.8.0,
//   name_id carried this format while id still carried the legacy
//   domain-object_id format (for example sensor-temperature)"; "Before
//   2026.1.3, only the legacy format was available"; "Third-party
//   integrations … should read name_id and fall back to id".
// [P] the hardware maker's factory config (github.com/zuidwijk/dsmr,
//   slimmelezer.yaml, read 20 Dec 2026): "web_server: port: 80" (no auth),
//   "power_delivered: name: "Power Consumed"", "power_returned: name:
//   "Power Produced"", both "accuracy_decimals: 3".
// ESPHome's page does not give the URL of older firmware; older ESPHome
// used the legacy object id in the path as well (sensor/power_consumed),
// so on a 404 the reader asks that form once, and keeps the form that
// answered. The object id is made as ESPHome makes it (lower case, a
// space becomes "_", any other character outside a–z 0–9 _ - becomes "_");
// this rule is from ESPHome's source, not from the web-api page.
// Units: the DSMR page gives none (evcc: "use scale of 1000 for Zuidwijk
// Slimmelezer", i.e. kW), so the unit is read from the "state" string
// ("0.123 kW" or "123 W"); anything else is no reading. Both values are
// ≥ 0: grid = consumed − produced, so no turning around. A 401 is a
// password the owner added: the app does not log in. Only GET, never an
// action; the other entities (ids, Wi-Fi, IP) are not read or kept.
// mDNS: the SlimmeLezer is "slimmelezer.local"; ESPHome's docs do not name
// its mDNS service type, so none is given here.
library;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kEsphomeMaxW = 100000.0;

/// The SlimmeLezer factory names [P slimmelezer.yaml].
const kEsphomeConsumed = 'Power Consumed';
const kEsphomeProduced = 'Power Produced';

class EsphomeP1Reader implements DeviceReader {
  final String host;
  final int? port;
  final String consumedName;
  final String producedName;
  final DateTime Function() now;

  /// Null: not known yet; true: the legacy object-id path answered.
  /// Verbeteringen B24: per device (host:port), not per reader: the live
  /// service makes a new reader every round, so legacy firmware got two
  /// extra 404s every 10 s.
  static final Map<String, bool> _legacyFor = {};

  String get _at => '$host:${port ?? ''}';
  bool? get _legacy => _legacyFor[_at];
  set _legacy(bool? v) =>
      v == null ? _legacyFor.remove(_at) : _legacyFor[_at] = v;

  /// Tests start every case clean.
  @visibleForTesting
  static void resetKnown() => _legacyFor.clear();
  EsphomeP1Reader(
    this.host, {
    this.port,
    this.consumedName = kEsphomeConsumed,
    this.producedName = kEsphomeProduced,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'ESPHome';

  /// ESPHome's legacy object id of an entity name.
  static String objectId(String name) => name
      .toLowerCase()
      .replaceAll(' ', '_')
      .replaceAll(RegExp(r'[^a-z0-9_\-]'), '_');

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final c = await _sensor(consumedName, timeout);
    final p = await _sensor(producedName, timeout);
    return parse(
      c,
      p,
      now().toUtc(),
      consumedName: consumedName,
      producedName: producedName,
    );
  }

  Future<Map> _sensor(String name, Duration timeout) async {
    // The known form first; the other only when it answers 404 (a
    // firmware update).
    final known = _legacy;
    for (final legacy in known == null ? [false, true] : [known, !known]) {
      final path = '/sensor/${legacy ? objectId(name) : name}';
      final (status, json) = await getLanJson(
        lanUri('http', host, port, path),
        timeout: timeout,
      );
      if (status == 401 || status == 403) {
        throw const DeviceException(DeviceFault.apiOff, 'password');
      }
      if (status == 404) continue;
      if (status != 200 || json is! Map) {
        throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
      }
      _legacy = legacy;
      return json;
    }
    throw DeviceException(DeviceFault.unknownAnswer, 'no sensor "$name"');
  }

  /// [consumed], [produced]: the bodies of `GET /sensor/<name>` for both.
  static LiveReading parse(
    Map consumed,
    Map produced,
    DateTime atUtc, {
    String consumedName = kEsphomeConsumed,
    String producedName = kEsphomeProduced,
  }) {
    final c = watts(consumed, consumedName);
    final p = watts(produced, producedName);
    if (c == null || p == null || c < 0 || p < 0) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    final w = c - p;
    if (w.abs() > kEsphomeMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'too large');
    }
    return LiveReading(at: atUtc, source: 'ESPHome', gridW: w);
  }

  /// One sensor's power in W, or null: the answer must be for [name] (new
  /// or legacy id), and its "state" must end in W or kW.
  static double? watts(Map json, String name) {
    final id = json['name_id'] ?? json['id'];
    if (id != 'sensor/$name' && id != 'sensor-${objectId(name)}') return null;
    final state = json['state'];
    if (state is! String) return null;
    final m = RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*(kW|W)\s*$').firstMatch(state);
    if (m == null) return null;
    final v = numOrNull(json['value']) ?? double.tryParse(m.group(1)!);
    if (v == null || !v.isFinite) return null;
    return m.group(2) == 'kW' ? v * 1000 : v;
  }
}
