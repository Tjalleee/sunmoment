// SESSY (20 December 2026; every device with a documented local interface that
// adds value): a Sessy home battery (battery dongle) or a Sessy P1 dongle (the
// grid meter), over its local HTTP API, read only.
// [P] Charged B.V.'s own OpenAPI files on sessy.nl (read 20 Dec 2026):
//   www.sessy.nl/wp-content/uploads/2026/01/api_docs_dongle.txt (1.1.0):
//   "This is an overview of everything you can view and change in your
//   Sessy via its API. You can use it to geek out on stats at home, or
//   integrate Sessy into your home automation."
//   GET /api/v1/power/status → "sessy": {
//     "state_of_charge": "0.0 indicates an empty battery pack, 1.0 a full
//       one" (example 0.6) → batterySocPct = × 100;
//     "power": "Currently delivered power in Watts (positive for
//       generating / sending into net, negative for charging / extracting
//       from net)" → batteryW as it is (+ = discharging);
//     "system_state": SYSTEM_STATE_… }, and "renewable_energy_phase1..3":
//     { "power": "The real (as opposed to apparent) power passing through
//     this phase" } (PV wired through Sessy).
//   www.sessy.nl/wp-content/uploads/2026/01/api_docs_p1.txt (1.1.4):
//   "Note: not all meters provide all data, data that is unavailable will
//   be 0." GET /api/v2/p1/details → "power_consumed": "the total power in
//   Watts measured by the p1 meter being drawn from the electricity grid",
//   "power_produced": "… going into the electricity grid", "state":
//   P1_NOT_CONNECTED | P1_DATAVALIDITY_ERR | P1_VERSION_ERR |
//   P1_PARSE_ERR | P1_OK. The sign of "power_total" is not stated, so it
//   is not used: gridW = power_consumed − power_produced (+ = from the
//   grid).
// [P] Installatiehandleiding Sessy 03-2026 (www.sessy.nl/wp-content/
//   uploads/2025/10/Installatiehandleiding-Sessy-032026.pdf): "De GET
//   calls zijn ook uit te voeren via de adresbalk in het formaat
//   IP/api/vx/xxxx"; the dongle's login is "de gebruikersnaam en het
//   wachtwoord … die op de dongel staan" ("Voorbeeld serienummer: …
//   (gebruikersnaam)"). The spec names no security scheme; a browser
//   address-bar login is HTTP Basic, which is what this reader sends
//   (to be confirmed on a device). The password is never logged, never in
//   an exception text, never kept outside the secure store.
// PV: the three phases are only PV when the panels are wired through
// Sessy; with nothing wired they read 0, so pvW is only filled when the
// user says so ([withPv]); a negative sum (sign not stated) is no value.
// Never a POST (never /power/active_strategy, /power/setpoint,
// /meter/grid_target). Not kept: the P1 meter's equipment identifier,
// header, gas meter id, the dongle's serial/username.
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// Which Sessy dongle is at the address.
enum SessyKind {
  /// The battery's own dongle: /api/v1/power/status.
  battery,

  /// The Sessy P1 dongle on the smart meter: /api/v2/p1/details.
  p1,
}

class SessyReader implements DeviceReader {
  final String host;
  final int? port;
  final SessyKind kind;

  /// The login printed on the dongle (its serial).
  final String username;
  final String password;

  /// The panels are wired through this Sessy: read its phases as PV.
  final bool withPv;
  final DateTime Function() now;
  SessyReader(
    this.host, {
    required this.username,
    required this.password,
    this.kind = SessyKind.battery,
    this.port,
    this.withPv = false,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Sessy';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final path = kind == SessyKind.battery
        ? '/api/v1/power/status'
        : '/api/v2/p1/details';
    final auth = base64.encode(utf8.encode('$username:$password'));
    final (status, json) = await getLanJson(
      lanUri('http', host, port, path),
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
    final at = now().toUtc();
    return kind == SessyKind.battery
        ? parseBattery(json, at, withPv: withPv)
        : parseP1(json, at);
  }

  /// [json]: the body of GET /api/v1/power/status.
  static LiveReading parseBattery(
    Map json,
    DateTime atUtc, {
    bool withPv = false,
  }) {
    final s = json['sessy'];
    if (s is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no sessy');
    }
    final frac = _num(s['state_of_charge']);
    final soc = frac == null || frac < 0 || frac > 1 ? null : frac * 100;
    final w = _w(s['power']);
    double? pv;
    if (withPv) {
      var sum = 0.0;
      for (final k in const [
        'renewable_energy_phase1',
        'renewable_energy_phase2',
        'renewable_energy_phase3',
      ]) {
        final ph = json[k];
        final p = ph is Map ? _w(ph['power']) : null;
        if (p == null) {
          sum = double.nan;
          break;
        }
        sum += p;
      }
      pv = sum.isNaN || sum < 0 || sum > kLiveMaxW ? null : sum;
    }
    if (soc == null && w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return LiveReading(
      at: atUtc,
      source: 'Sessy',
      batteryW: w,
      batterySocPct: soc,
      pvW: pv,
    );
  }

  /// [json]: the body of GET /api/v2/p1/details.
  static LiveReading parseP1(Map json, DateTime atUtc) {
    final state = json['state'];
    if (state is String && state != 'P1_OK') {
      throw DeviceException(DeviceFault.unknownAnswer, 'p1 $state');
    }
    final inW = _w(json['power_consumed']);
    final outW = _w(json['power_produced']);
    if (inW == null || outW == null || inW < 0 || outW < 0) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'Sessy P1', gridW: inW - outW);
  }

  static double? _num(Object? v) {
    final d = numOrNull(v);
    return d != null && d.isFinite ? d : null;
  }

  static double? _w(Object? v) {
    final d = _num(v);
    return d == null || d.abs() > kLiveMaxW ? null : d;
  }
}
