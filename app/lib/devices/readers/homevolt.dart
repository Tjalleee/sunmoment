// HOMEVOLT (20 December 2026; every device with a documented local interface
// that adds value, also devices an installer has to switch on): a Homevolt home
// battery (Tibber) over its Local API, read only. Only usable after Tibber
// Customer Support has switched the Local API on.
// [P] github.com/tibber/homevolt-local-api-doc (commit 58af3c4 of 19 Jan
//   2026, read 20 Dec 2026). README: "The Homevolt Local API is a
//   device-hosted HTTP/REST API … intended exclusively for local
//   integrations, such as Home Assistant, Node-RED, custom scripts and
//   dashboards etc."; "The Local API is disabled by default. … To enable
//   the API, the customer must contact Tibber Customer Support, who will
//   verify eligibility and activate access."
//   API_DOCUMENTATION.md: "All endpoints except captive portal detection
//   require HTTP Basic Authentication" (curl -u admin:<password>); "401
//   Unauthorized: Invalid credentials"; "Password authentication is
//   protected with exponential backoff". GET /ems.json, example answer
//   with "ems"[] (per unit "ems_data" {"power", "soc_avg"}, "bms_data"[]
//   {"soc"}, "bms_info"[] {"rated_cap"}), "aggregated" {"ems_data":
//   {"power", "soc_avg"}} and "sensors"[] {"function": "battery" | "solar"
//   | "grid" | "load", "available", "total_power"}. "Power Sign
//   Convention: Battery: Positive = discharge, Negative = charge / Grid:
//   Positive = import, Negative = export / Solar: Always positive".
//   API_DOCUMENTATION.yaml, the same path, a flat object: "battery_soc"
//   "State of charge (%)", "battery_power" "Power (W, positive=
//   discharge)", "solar_power", "grid_power" "Grid power (W, positive=
//   import)".
// The two documents disagree on the shape; both are read. SoC from the
// nested shape: the packs' "bms_data[].soc", weighted by "rated_cap" when
// every pack has one; the example itself has a pack at 331 and a
// "soc_avg" of 131, so when any pack is outside 0–100 no SoC is given
// (nothing made up); then the flat "battery_soc". All signs as documented,
// nothing turned around. A 401/403 is the password (DeviceFault.expired);
// the app keeps backing off as with any failed reading. The password is
// never logged. Never a POST (never /params.json writes, /console.json,
// /ctl). Not kept: ecu_id, euid, serial numbers, ecu_host, Wi-Fi fields.
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

class HomevoltReader implements DeviceReader {
  final String host;
  final int? port;
  final String password;
  final DateTime Function() now;
  HomevoltReader(
    this.host, {
    required this.password,
    this.port,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Homevolt';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final auth = base64.encode(utf8.encode('admin:$password'));
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/ems.json'),
      timeout: timeout,
      headers: {'Authorization': 'Basic $auth'},
    );
    if (status == 401 || status == 403) {
      // Verbeteringen B7: a stored login the device refuses is the login
      // (expired), not an interface that is off.
      throw const DeviceException(DeviceFault.expired, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of GET /ems.json, either documented shape.
  static LiveReading parse(Map json, DateTime atUtc) {
    final nested =
        json['ems'] is List ||
        json['aggregated'] is Map ||
        json['sensors'] is List;
    double? soc, bat, grid, pv;
    if (nested) {
      soc = _packSoc(json['ems']);
      final agg = json['aggregated'];
      final aggData = agg is Map ? agg['ems_data'] : null;
      bat = aggData is Map ? _w(aggData['power']) : null;
      final sensors = json['sensors'];
      if (sensors is List) {
        double? sum(String fn) {
          double? s;
          for (final x in sensors) {
            if (x is! Map || x['function'] != fn || x['available'] == false) {
              continue;
            }
            final p = _w(x['total_power']);
            if (p == null) return null;
            s = (s ?? 0) + p;
          }
          return s;
        }

        grid = sum('grid');
        pv = sum('solar');
        bat ??= sum('battery');
      }
    }
    soc ??= _pct(json['battery_soc']);
    bat ??= _w(json['battery_power']);
    grid ??= _w(json['grid_power']);
    pv ??= _w(json['solar_power']);
    // "Solar: Always positive": a small minus at night is 0, a large one
    // is no value.
    if (pv != null && pv < 0) pv = pv > -100 ? 0 : null;
    final r = LiveReading(
      at: atUtc,
      source: 'Homevolt',
      batterySocPct: soc,
      batteryW: bat,
      gridW: grid,
      pvW: pv,
    );
    if (r.batterySocPct == null &&
        r.batteryW == null &&
        r.gridW == null &&
        r.pvW == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }

  /// The packs' SoC over all units, weighted by rated_cap when every pack
  /// has one; null when there is none or any is outside 0–100.
  static double? _packSoc(Object? ems) {
    if (ems is! List) return null;
    final socs = <double>[];
    final caps = <double?>[];
    for (final u in ems) {
      if (u is! Map) continue;
      final data = u['bms_data'];
      final info = u['bms_info'];
      if (data is! List) continue;
      for (var i = 0; i < data.length; i++) {
        final d = data[i];
        final s = d is Map ? numOrNull(d['soc']) : null;
        if (s == null || !s.isFinite || s < 0 || s > 100) return null;
        socs.add(s);
        final inf = info is List && i < info.length ? info[i] : null;
        final c = inf is Map ? numOrNull(inf['rated_cap']) : null;
        caps.add(c != null && c.isFinite && c > 0 ? c : null);
      }
    }
    if (socs.isEmpty) return null;
    if (caps.every((c) => c != null)) {
      var num = 0.0, den = 0.0;
      for (var i = 0; i < socs.length; i++) {
        num += socs[i] * caps[i]!;
        den += caps[i]!;
      }
      return num / den;
    }
    return socs.reduce((a, b) => a + b) / socs.length;
  }

  static double? _pct(Object? v) {
    final d = numOrNull(v);
    return d == null || !d.isFinite || d < 0 || d > 100 ? null : d;
  }

  static double? _w(Object? v) {
    final d = numOrNull(v);
    return d == null || !d.isFinite || d.abs() > kLiveMaxW ? null : d;
  }
}
