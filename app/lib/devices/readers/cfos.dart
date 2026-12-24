// CFOS (20 December 2026; every device with a documented local interface that
// adds value): a cFos Power Brain wallbox (its built-in cFos Charging Manager)
// over the local HTTP API, read only.
// [P] cFos's own pages (read 20 Dec 2026):
//   cfos-emobility.de/en/cfos-power-brain/http-api.htm:
//   curl -u admin:password "http://192.168.2.111/cnf?cmd=get_dev_info";
//   "If no admin password is set, the Charging Manager accepts the
//   default password 1234abcd" (the app never fills that in; the owner
//   types their own); "poll the status no more often than once per
//   second"; 401 "Login required or login data wrong"; "currents in mA,
//   power in W, energy in Wh".
//   …/cfos-charging-manager/documentation/http-api-status.htm:
//   devices "array with one object per wallbox and meter, wallboxes
//   first"; is_evse "true for wallboxes, false for meters"; power_w
//   "current power in W"; ta_en "energy charged in the current charging
//   session in Wh; -1 if there is none"; state (wallboxes): 1 waiting, no
//   vehicle; 2 vehicle connected, not charging; 3 charging; 4 charging
//   with ventilation; 5 error; 6 offline; 7 restarting.
//   Example: { "dev_type": "evse_powerbrain", "dev_id": "E1", "state": 3,
//   "power_w": 11040, ... }.
// Only the wallboxes are summed (as evcc's loadpoints); the meters are
// not read here (no documented grid sign). Sign: a charger only takes
// power (≥ 0). Only GET with cmd=get_dev_info; never another cmd. Not
// kept: names, addresses, dev_id, RFID, total_energy.
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// What the wallboxes say about the car(s). Null: not said.
typedef CfosState = ({bool? carConnected, bool? charging, double? sessionWh});

class CfosReader implements DeviceReader {
  final String host;
  final int? port;

  /// The owner's own admin login (BasicAuth), if any.
  final String? user;
  final String? password;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  CfosState? lastState;

  CfosReader(
    this.host, {
    this.port,
    this.user,
    this.password,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'cFos';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final p = password;
    final headers = p == null || p.isEmpty
        ? null
        : {
            'Authorization':
                'Basic ${base64.encode(utf8.encode('${user ?? 'admin'}:$p'))}',
          };
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/cnf', {'cmd': 'get_dev_info'}),
      timeout: timeout,
      headers: headers,
    );
    if (status == 401 || status == 403) {
      // Verbeteringen B7: with a login sent, the login is refused
      // (expired); without one, the API wants one (apiOff).
      throw DeviceException(
          headers == null ? DeviceFault.apiOff : DeviceFault.expired, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    final r = parse(json, now().toUtc());
    lastState = parseState(json);
    return r;
  }

  static Iterable<Map> _wallboxes(Map json) sync* {
    final ds = json['devices'];
    if (ds is! List) return;
    for (final d in ds) {
      if (d is! Map) continue;
      final t = d['dev_type'];
      if (d['is_evse'] == true ||
          (d['is_evse'] == null && t is String && t.startsWith('evse_'))) {
        yield d;
      }
    }
  }

  /// [json]: the body of /cnf?cmd=get_dev_info.
  static LiveReading parse(Map json, DateTime atUtc) {
    double? sum;
    // Verbeteringen E (E29): how many wallboxes charge (at least 100 W).
    var charging = 0;
    for (final d in _wallboxes(json)) {
      // Group AM: a few watts below 0 with no car is 0 W (evOrZero);
      // skipped, the only wallbox gave "no wallbox".
      final w = evOrZero(numOrNull(d['power_w']));
      if (w == null) continue;
      final st = numOrNull(d['state']);
      if (st == 6) continue; // offline: its last value is not "now"
      sum = (sum ?? 0) + w;
      if (w >= 100) charging++;
    }
    if (sum == null || sum > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no wallbox');
    }
    return LiveReading(
        at: atUtc, source: 'cFos', evChargeW: sum, evChargers: charging);
  }

  /// Any wallbox with a car / charging; the sessions' energy summed.
  static CfosState parseState(Map json) {
    bool? connected, charging;
    double? wh;
    for (final d in _wallboxes(json)) {
      final st = numOrNull(d['state'])?.toInt();
      switch (st) {
        case 1:
          connected ??= false;
          charging ??= false;
        case 2:
          connected = true;
          charging ??= false;
        case 3:
        case 4:
          connected = true;
          charging = true;
      }
      final e = numOrNull(d['ta_en']);
      if (e != null && e.isFinite && e >= 0) wh = (wh ?? 0) + e;
    }
    return (carConnected: connected, charging: charging, sessionWh: wh);
  }
}
