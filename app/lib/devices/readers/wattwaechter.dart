// WATTWAECHTER (20 December 2026; every device with a documented local
// interface that adds value): a WattWächter Plus (SmartCircuits GmbH; an IR
// reader on an SML/OBIS meter) as the grid meter, over its local REST API, read
// only.
// [P] docs.wattwaechter.com/strom/plus/integrationen/rest-api/ (read
//   20 Dec 2026): "GET /api/v1/history/latest: aktuellster Messwert,
//   READ"; authentication "Ab Werk deaktiviert"; when on, "Header:
//   Authorization: Bearer DEIN_TOKEN oder X-Api-Token: DEIN_TOKEN", tokens
//   made "In der Weboberfläche unter Einstellungen → API-Sicherheit" (on
//   the device, no cloud); "25 Anfragen pro 10 Sekunden, geräteweit"
//   (429); mDNS "Das Gerät meldet sich als _wattwaechter._tcp".
// [P] the maker's OpenAPI (docs.wattwaechter.com/assets/
//   openapi-public.json, read 20 Dec 2026): HistoryLatest "Latest meter
//   values. Additional properties are OBIS codes", each {"value", "unit"};
//   204 "No datapoint available"; 401 "Missing or invalid token".
// [P] docs.wattwaechter.com/en/strom/plus/integrationen/opendtu/ (read
//   20 Dec 2026), the maker's own example of this endpoint:
//   "16.7.0": { "value": -812.400, "unit": "W", "name": "Power" } — "The
//   value is in watts, positive when importing from the grid and negative
//   when exporting." "16.7.0 already is the sum of all phases." "If the
//   value is missing, the meter usually has to be unlocked with its PIN".
// So + is from the grid, as the maker says: no turning around. The READ
// token (optional) is sent as X-Api-Token, never logged or shown; the app
// never asks for or uses the WRITE token. A meter value older than 15
// minutes (when the device clock looks set) is a lost meter link. The
// counters, names and "telegram" of the answer are not kept. Never a
// write.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kWattwaechterMaxW = 100000.0;

/// The mDNS service the device announces [P rest-api page].
const kWattwaechterMdns = '_wattwaechter._tcp';

/// A meter value this much older than the phone's clock is not "now".
const kWattwaechterStaleAfter = Duration(minutes: 15);

class WattwaechterReader implements DeviceReader {
  final String host;
  final int? port;

  /// The READ token from the device's web UI, or null (factory: no auth).
  final String? token;
  final DateTime Function() now;
  WattwaechterReader(
    this.host, {
    this.port,
    this.token,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'WattWächter';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final t = token?.trim();
    if (t != null && t.isNotEmpty && !RegExp(r'^[!-~]{1,256}$').hasMatch(t)) {
      throw const DeviceException(DeviceFault.apiOff, 'token');
    }
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/api/v1/history/latest'),
      timeout: timeout,
      headers: t == null || t.isEmpty ? null : {'X-Api-Token': t},
    );
    if (status == 401 || status == 403) {
      throw DeviceException(
        t == null || t.isEmpty ? DeviceFault.apiOff : DeviceFault.expired,
        'token',
      );
    }
    if (status == 204) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no datapoint');
    }
    if (status == 429 || status == 503) {
      throw DeviceException(DeviceFault.unreachable, 'busy $status');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /api/v1/history/latest.
  static LiveReading parse(Map json, DateTime atUtc) {
    var sampleAt = atUtc;
    final ts = numOrNull(json['timestamp']);
    // Koppel-9 D (fuzz test): "Infinity" or 1e15 made round()/DateTime
    // throw; only a plain seconds value (2020 … 5138) is a time.
    if (ts != null && ts.isFinite && ts > 1577836800 && ts < 1e11) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        (ts * 1000).round(),
        isUtc: true,
      );
      if (atUtc.difference(at) > kWattwaechterStaleAfter) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
      }
      // Verbeteringen B12: the device's own time (never later than now),
      // so a sample minutes old is not "nu" (kLiveFreshFor).
      if (at.isBefore(atUtc)) sampleAt = at;
    }
    final p = json['16.7.0'];
    double? w;
    if (p is Map) {
      final raw = p['value'];
      final v = raw is String ? double.tryParse(raw.trim()) : numOrNull(raw);
      // Group AM (round 7): " W" with a space read as no power at all.
      final u = p['unit'];
      final unit = u is String ? u.trim() : null;
      if (v != null && v.isFinite) {
        if (unit == 'W') w = v;
        if (unit == 'kW') w = v * 1000;
      }
    }
    if (w == null || w.abs() > kWattwaechterMaxW) {
      // No 16.7.0: the meter's PIN may still be needed [P opendtu page].
      throw const DeviceException(DeviceFault.unknownAnswer, 'no 16.7.0');
    }
    return LiveReading(at: sampleAt, source: 'WattWächter', gridW: w);
  }
}
