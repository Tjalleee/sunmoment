// KOPPEL-CLOUD (21 December 2026): a Fox ESS inverter through the Fox ESS
// Open API, with the api-key the user makes in their own Fox ESS Cloud
// account. Read only; a cloud route with the user's own key, test builds
// only (devices/cloud_http.dart has the guards).
// Facts only from internal notes §4
// (the official document, version 1.1.18, May 2026):
//   "please go to the api management of the cloud platform personal center
//   to generate your api-key."
//   "Each inverter under a single account has a total of 1440 interface
//   calls per day. The query interface is limited to once per second" →
//   at most once a minute (CloudThrottle).
//   Hosts: https://www.foxesscloud.com/ (the document) and
//   https://portal.foxesscloud.us (the official Python example, US).
//   Headers: token: <api-key>, timestamp: <ms>, lang: en,
//   signature: md5(path + "\r\n" + token + "\r\n" + timestamp), lower-case
//   hex; path only (e.g. /op/v0/device/real/query).
//   POST /op/v0/device/list {"currentPage":1,"pageSize":10} → serial
//   numbers.
//   POST /op/v0/device/real/query {"sn":"…","variables":[…]} →
//   result[].datas[] with variable, unit, value.
//   Variables (kW): pvPower "Total PV input power", feedinPower "Power
//   exported to grid", gridConsumptionPower "Power drawn from grid",
//   loadsPower "Total load power", SoC, batChargePower,
//   batDischargePower, meterPower.
// Signs for LiveReading: grid = gridConsumptionPower − feedinPower (+ from
// the grid); battery = batDischargePower − batChargePower (+ discharging).
// meterPower and loadsPower are asked (as the brief lists them) but not
// used: J does not say meterPower's sign, and LiveReading has no load.
// J does not show the device list's field names: the serial is taken
// defensively (see [FoxEssCloudReader.serialsIn]). Koppel-9 D (23 Dec
// 2026): the Apache-2.0 foxess-ha integration (github.com/macxq/foxess-ha,
// commit a444bc1) reads "deviceSN" from the list and signs with
// rf"{path}\r\n{token}\r\n{timestamp}" (literal backslashes, as
// [foxSignature] does); a real real/query answer (ioBroker.foxesscloud,
// MIT) has "unit": "kW" on every power and "SoC_1" (test/fixtures/
// devices/foxess/).
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../cloud_http.dart';
import '../device_reader.dart';
import '../lan_hash.dart';

const kFoxListPath = '/op/v0/device/list';
const kFoxRealPath = '/op/v0/device/real/query';

/// The variables asked (J §4).
const kFoxVariables = [
  'pvPower',
  'feedinPower',
  'gridConsumptionPower',
  'loadsPower',
  'SoC',
  'batChargePower',
  'batDischargePower',
  'meterPower',
  // Koppel-9 D: a real answer (ioBroker.foxesscloud, internal notes-
  // example.json, MIT) has the charge only as "SoC_1" (name "SoC"); the
  // Apache-2.0 foxess-ha integration asks "SoC" and "SoC_1" together.
  'SoC_1',
];

/// The string Fox ESS signs, as its official Python example builds it:
/// `fr'{path}\r\n{token}\r\n{timestamp}'`. That is a RAW string, so the
/// separators are the four characters backslash, r, backslash, n, not a
/// carriage return and a line feed (J §4: "Zo bouwen; testen.").
///
/// Test vector (test/fox_ess_cloud_test.dart), path
/// /op/v0/device/real/query, token 0123456789abcdef, timestamp
/// 1734739200000:
///   literal backslashes (built here):  d597bdd785510153146ab0577dc1474d
///   real CR LF (the other reading):     b9c0aa95d858d42bf6ce0f76cfe7cd6a
/// If the first real key gets "signature" errors, switch [literal] here
/// and nowhere else.
String foxSignature(String path, String token, String timestamp,
    {bool literal = true}) {
  final sep = literal ? r'\r\n' : '\r\n';
  final digest = lanMd5(utf8.encode('$path$sep$token$sep$timestamp'));
  return digest.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
}

/// The headers of one signed request (J §4).
Map<String, String> foxHeaders(String path, String token, DateTime now) {
  final ts = '${now.millisecondsSinceEpoch}';
  return {
    'token': token,
    'timestamp': ts,
    'lang': 'en',
    'signature': foxSignature(path, token, ts),
  };
}

class FoxEssCloudReader implements DeviceReader, DeviceInfoSource {
  /// [kFoxEssHostEu] or [kFoxEssHostUs].
  final String host;

  /// The user's own api-key.
  final String apiKey;

  /// The inverter's serial (from the device list at the test; stored
  /// with the link). Null: the first of the list.
  final String? sn;
  final DateTime Function() now;

  FoxEssCloudReader({
    required this.host,
    required this.apiKey,
    this.sn,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Fox ESS';

  /// The serial each key and host read last (in memory): a link saved
  /// without one does not ask the list again every minute (each call
  /// counts toward the 1440 a day).
  static final Map<String, String> _snFor = {};

  String get _snSlot => CloudThrottle.keyOf('fox', host, null, apiKey);

  /// The serial [apiKey] read last at [host] (the screen stores it with
  /// the link); null: none yet.
  static String? lastSn(String host, String apiKey) =>
      _snFor[CloudThrottle.keyOf('fox', host, null, apiKey)];

  /// The serial that was read (for the link: [DeviceConfig.field]).
  String? get foundSn => (sn != null && sn!.isNotEmpty) ? sn : _snFor[_snSlot];

  @override
  Map<String, String> get info => const {'route': 'cloud'};

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) =>
      CloudThrottle.run(CloudThrottle.keyOf('fox', host, sn, apiKey),
          () => _read());

  Future<Object?> _post(String path, Object body) async {
    final a = await cloudRequest(cloudUri(host, path),
        method: 'POST',
        headers: foxHeaders(path, apiKey, now().toUtc()),
        jsonBody: body);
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

  Future<LiveReading> _read() async {
    var serial = foundSn;
    if (serial == null) {
      final list = await _post(kFoxListPath, {'currentPage': 1, 'pageSize': 10});
      final all = serialsIn(list);
      if (all.isEmpty) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no device');
      }
      serial = all.first;
    }
    final json = await _post(kFoxRealPath, {
      'sn': serial,
      'variables': kFoxVariables,
    });
    final r = parse(json, now().toUtc());
    _snFor[_snSlot] = serial;
    return r;
  }

  /// The serial numbers in a device list answer. J §4 only says the list
  /// gives serial numbers, not under which name: every string under a key
  /// that ends in "sn" (any case: "sn", "deviceSN") in the objects of
  /// the first list found under "result".
  static List<String> serialsIn(Object? json) {
    if (json is! Map) return const [];
    List<Object?>? list;
    void find(Object? v, int depth) {
      if (list != null || depth > 3) return;
      if (v is List) {
        list = v;
      } else if (v is Map) {
        for (final x in v.values) {
          find(x, depth + 1);
        }
      }
    }

    find(json['result'], 0);
    // Verbeteringen B15: per object a key "sn" or "deviceSN" (any case)
    // first, then other keys that end in "sn" (a module's or battery's
    // serial must not be the one asked).
    int rank(String k) {
      final l = k.toLowerCase();
      return l == 'sn' || l == 'devicesn' ? 0 : 1;
    }

    final out = <String>[];
    for (final m in list ?? const <Object?>[]) {
      if (m is! Map) continue;
      final best = <String>[], rest = <String>[];
      for (final e in m.entries) {
        final k = e.key, v = e.value;
        if (k is! String || !k.toLowerCase().endsWith('sn')) continue;
        if (v is! String || v.trim().isEmpty) continue;
        (rank(k) == 0 ? best : rest).add(v.trim());
      }
      out
        ..addAll(best)
        ..addAll(rest);
    }
    return out;
  }

  /// [json]: the body of /op/v0/device/real/query.
  static LiveReading parse(Object? json, DateTime atUtc) {
    if (json is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no map');
    }
    final result = json['result'];
    final items = result is List ? result : (result is Map ? [result] : null);
    if (items == null) {
      // Verbeteringen B16: the maker's own error number (never a text),
      // so a tester's report shows it.
      for (final e in json.entries) {
        final k = '${e.key}'.toLowerCase();
        final v = e.value;
        if ((k.endsWith('no') || k.endsWith('code')) &&
            v is int &&
            v != 0 &&
            v.abs() < 100000) {
          throw DeviceException(DeviceFault.unknownAnswer, 'error $v');
        }
      }
      throw const DeviceException(DeviceFault.unknownAnswer, 'no result');
    }
    final got = <String, double>{};
    for (final item in items) {
      if (item is! Map) continue;
      final datas = item['datas'];
      if (datas is! List) continue;
      for (final d in datas) {
        if (d is! Map) continue;
        final name = d['variable'];
        final v = _num(d['value']);
        if (name is! String || v == null || !v.isFinite) continue;
        final unit = '${d['unit'] ?? ''}'.trim().toLowerCase();
        double? x;
        if (name == 'SoC' || name == 'SoC_1') {
          if (unit.isEmpty || unit == '%') x = v;
        } else if (unit == 'kw' || unit.isEmpty) {
          // J §4: the power variables are in kW.
          x = v * 1000;
        } else if (unit == 'w') {
          x = v;
        }
        if (x != null) got.putIfAbsent(name, () => x!);
      }
    }
    final pv = got['pvPower'];
    final inW = got['gridConsumptionPower'];
    final outW = got['feedinPower'];
    final chg = got['batChargePower'];
    final dis = got['batDischargePower'];
    final soc = got['SoC'] ?? got['SoC_1'];
    // Verbeteringen B14: only when both halves came; one half alone would
    // look like the whole (a missing feed-in while exporting is 0 W).
    final grid = inW == null || outW == null ? null : inW - outW;
    final bat = chg == null || dis == null ? null : dis - chg;
    if (pv == null && grid == null && bat == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: atUtc,
      source: 'Fox ESS',
      gridW: grid,
      // AM1: a few watts below 0 is 0; far below 0 is no value (B9).
      pvW: pvOrZero(pv),
      batteryW: bat,
      batterySocPct: soc,
    );
  }
}

/// A number, or a number written as text.
double? _num(Object? v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v.trim()) : null);
