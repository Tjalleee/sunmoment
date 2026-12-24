// IOTAWATT (19 December 2026; all connectors with a documented local
// interface): an IoTaWatt energy monitor (open hardware) as the grid meter and
// the panels, over its documented Query API, read only.
// [P] docs.iotawatt.com/en/master/query.html (read 19 Dec 2026):
//   GET /query?select=[series,...]&begin=…&end=…&group=all&format=json;
//   a power series as <name>.watts; relative times like s-10s; "all"
//   treats the whole period as one group (average for watts); the answer
//   is {"data": [[…]]}. GET /query?show=series lists
//   {"series": [{"name": …, "unit": "Watts"}, …]}.
// [P] docs.iotawatt.com/en/master/passConfig.html: no password by
//   default; with one, digest. The app does not log in: a 401 is a
//   password (as Shelly), and the steps say to keep it on.
// [P] docs.iotawatt.com/en/master/CTbasics.html: IoTaWatt "will
//   automatically correct reversed CTs and report positive power unless
//   'Allow negative values' is enabled in setup for that CT." So the
//   steps ask for that on the grid; + is taken as from the grid and the
//   user can turn it around (DeviceConfig.flipSign).
// The series are the user's own names: the app reads an output or input
// named Grid (or Mains) and one named Solar (or PV), any case; the steps
// say so. Nothing else of the setup is kept.
library;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import '../../core/live_reading.dart';
import '../device_reader.dart';

const kIotawattGridNames = {'grid', 'mains'};
const kIotawattSolarNames = {'solar', 'pv'};

/// Verbeteringen B28: how long picked series names are used.
const kIotawattNamesFor = Duration(minutes: 10);

class IotawattReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;
  final DateTime Function() now;
  IotawattReader(this.host, {this.port, this.flip = false, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'IoTaWatt';

  Uri _query(String q) =>
      Uri.parse(lanUri('http', host, port, '/query').toString() + q);

  /// Verbeteringen B28: the series names picked per device (host:port),
  /// for [kIotawattNamesFor]: one request every 10 s instead of two to a
  /// small ESP device. Dropped on an answer without data.
  static final Map<String, ((String?, String?), DateTime)> _names = {};

  /// Tests start every case clean.
  @visibleForTesting
  static void resetKnown() => _names.clear();

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final until = now().add(timeout);
    final at = '$host:${port ?? ''}';
    final kept = _names[at];
    if (kept != null && keptWithin(now(), kept.$2, kIotawattNamesFor)) {
      try {
        return await _values(kept.$1, timeout);
      } on DeviceException catch (e) {
        _names.remove(at);
        // Not the names' fault: as it is.
        if (e.detail != 'no data' && !(e.detail ?? '').startsWith('status 4')) {
          rethrow;
        }
      }
    }
    final (s1, list) = await getLanJson(_query('?show=series'), timeout: timeout);
    if (s1 == 401) throw const DeviceException(DeviceFault.apiOff, 'login');
    if (s1 != 200 || list is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $s1');
    }
    final names = pick(list);
    if (names.$1 == null && names.$2 == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no Grid or Solar');
    }
    final left = until.difference(now());
    final r = await _values(
        names, left > Duration.zero ? left : const Duration(seconds: 1));
    _names[at] = (names, now());
    return r;
  }

  Future<LiveReading> _values((String?, String?) names, Duration timeout) async {
    final (grid, solar) = names;
    final select = [?grid, ?solar].map((n) => '$n.watts').join(',');
    final (s2, json) = await getLanJson(
        _query('?select=[$select]&begin=s-10s&end=s&group=all&format=json'),
        timeout: timeout);
    if (s2 == 401) throw const DeviceException(DeviceFault.apiOff, 'login');
    if (s2 != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $s2');
    }
    return parse(json, hasGrid: grid != null, hasSolar: solar != null,
        atUtc: now().toUtc(), flip: flip);
  }

  /// The names of the grid and the solar series in a show=series answer.
  static (String?, String?) pick(Map list) {
    String? grid, solar;
    final s = list['series'];
    if (s is List) {
      for (final e in s) {
        if (e is! Map) continue;
        final n = e['name'];
        final u = e['unit'];
        if (n is! String || !RegExp(r'^[A-Za-z0-9_]{1,32}$').hasMatch(n)) {
          continue;
        }
        // SM-011: a unit that is there but no text (42) is not Watts either.
        if (u != null && (u is! String || u.toLowerCase() != 'watts')) {
          continue;
        }
        final l = n.toLowerCase();
        if (grid == null && kIotawattGridNames.contains(l)) grid = n;
        if (solar == null && kIotawattSolarNames.contains(l)) solar = n;
      }
    }
    return (grid, solar);
  }

  /// [json]: {"data": [[grid?, solar?]]}, in the order asked.
  static LiveReading parse(Map json,
      {required bool hasGrid,
      required bool hasSolar,
      required DateTime atUtc,
      bool flip = false}) {
    final d = json['data'];
    final row = d is List && d.isNotEmpty && d.last is List ? d.last as List : null;
    if (row == null || row.length < (hasGrid ? 1 : 0) + (hasSolar ? 1 : 0)) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no data');
    }
    double? ok(Object? v) {
      final x = numOrNull(v);
      return x != null && x.isFinite && x.abs() <= 100000 ? x : null;
    }

    var i = 0;
    final g = hasGrid ? ok(row[i++]) : null;
    var pv = hasSolar ? ok(row[i]) : null;
    if (pv != null && pv < 0) pv = pv < -100 ? null : 0;
    if (g == null && pv == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
        at: atUtc,
        source: 'IoTaWatt',
        gridW: g == null ? null : (flip ? -g : g),
        pvW: pv);
  }
}
