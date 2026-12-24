// KOPPEL-CLOUD (21 December 2026): a SENEC home battery through
// SENEC.Connect, with the subscription key the user makes in their own
// SENEC account on developer.senec.com. Read only; a cloud route with the
// user's own key, test builds only (devices/cloud_http.dart has the
// guards). BETA: not yet confirmed with a real key (register).
// Facts only from internal notes §3:
//   developer.senec.com/instructions: log in with "Ihrem bestehenden
//   SENEC-Konto", subscribe to a product, "Dies erstellt einen
//   Abonnementschlüssel, der mit Ihrem Konto verknüpft ist";
//   "Abonnementschlüssel können in Portalen und Tools von Drittanbietern
//   verwendet werden".
//   Endpoint and fields from a third party (the evcc template
//   senec-connect.yaml), not from SENEC's own documentation:
//   GET https://apim-eds-gwc-prod.azure-api.net/senec-connect/v1/systems/device-data/general
//   headers Ocp-Apim-Subscription-Key: <key>, accept: application/json.
//   The answer is a list of systems; fields meter.grid_power ("+ from
//   grid, - to grid"), meter.production (solar), battery.power ("+ charge,
//   - discharge"), battery.state_of_charge.
//   No rate limit found: at most once a minute (CloudThrottle).
// Koppel-9 D (23 Dec 2026): the SENEC.Connect OpenAPI document (as
// exported from SENEC's portal, copied in github.com/BlackHeadedSpider
// Monkey/senec.connect, MIT) says "Grid power (+ from grid, − to grid) in
// watt (W)", "PV production in watt (W)", battery "Current charging/
// discharging power (+ / −) in watt (W)": the unit is W. Answers of four
// real systems (github.com/marq24/ha-senec-v3, Apache-2.0) show battery
// + while PV − house is about that much: + is charging. Tests:
// test/koppel9_real_answers_test.dart.
// Signs for LiveReading: grid as said (+ from the grid); the battery is
// turned around (SENEC: + charge; LiveReading: + discharging). J does not
// state the unit: read as watts, the way evcc's meter values are (to be
// confirmed with the first real key). The first system of the list is
// read. Parsed defensively: a missing field is "not known".
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../cloud_http.dart';
import '../device_reader.dart';

const kSenecPath = '/senec-connect/v1/systems/device-data/general';

class SenecConnectReader implements DeviceReader, DeviceInfoSource {
  /// The user's own subscription key.
  final String subscriptionKey;
  final DateTime Function() now;

  SenecConnectReader({required this.subscriptionKey, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'SENEC';

  /// Verbeteringen B29: the numbers as SENEC sent them, per key (in
  /// memory), for the test report: J does not state the unit, so the
  /// first tester's report shows whether it is W or kW.
  static final Map<String, Map<String, String>> _rawFor = {};

  String get _slot =>
      CloudThrottle.keyOf('senec', kSenecHost, null, subscriptionKey);

  @override
  Map<String, String> get info => {'route': 'cloud', ...?_rawFor[_slot]};

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) =>
      CloudThrottle.run(_slot, _read);

  Future<LiveReading> _read() async {
    final a = await cloudRequest(cloudUri(kSenecHost, kSenecPath),
        headers: {'Ocp-Apim-Subscription-Key': subscriptionKey});
    if (a.status == 401 || a.status == 403) {
      throw const DeviceException(DeviceFault.expired);
    }
    if (a.status == 429) {
      throw CloudBusyException(retryAfter(a.headers) ?? kCloudEvery);
    }
    if (a.status != 200 || a.json == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status ${a.status}');
    }
    final r = parse(a.json, now().toUtc());
    _rawFor[_slot] = rawValues(a.json);
    return r;
  }

  /// B29: grid, panels and battery power as sent, at most 3 decimals.
  static Map<String, String> rawValues(Object? json) {
    final first = json is List
        ? json.whereType<Map>().firstOrNull
        : (json is Map ? json : null);
    String? raw(String group, String name) {
      final g = first?[group];
      final v = g is Map ? g[name] : null;
      final x = v is num
          ? v.toDouble()
          : (v is String ? double.tryParse(v.trim()) : null);
      if (x == null || !x.isFinite || x.abs() >= 1e7) return null;
      var t = x.toStringAsFixed(3);
      t = t.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
      return t == '-0' ? '0' : t;
    }

    return {
      'raw_grid': ?raw('meter', 'grid_power'),
      'raw_pv': ?raw('meter', 'production'),
      'raw_battery': ?raw('battery', 'power'),
    };
  }

  /// [json]: the body of device-data/general (a list of systems).
  static LiveReading parse(Object? json, DateTime atUtc) {
    final first = json is List
        ? json.whereType<Map>().firstOrNull
        : (json is Map ? json : null);
    if (first == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no system');
    }
    double? at(String group, String name) {
      final g = first[group];
      if (g is! Map) return null;
      final v = g[name];
      final x = v is num
          ? v.toDouble()
          : (v is String ? double.tryParse(v.trim()) : null);
      return x == null || !x.isFinite ? null : x;
    }

    final grid = at('meter', 'grid_power');
    final pv = at('meter', 'production');
    final bat = at('battery', 'power');
    final soc = at('battery', 'state_of_charge');
    if (grid == null && pv == null && bat == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: atUtc,
      source: 'SENEC',
      gridW: grid,
      // AM1: a few watts below 0 is 0; far below 0 is no value (B9).
      pvW: pvOrZero(pv),
      batteryW: bat == null ? null : -bat,
      batterySocPct: soc,
    );
  }
}
