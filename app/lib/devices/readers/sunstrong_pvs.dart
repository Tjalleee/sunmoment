// SUNSTRONG PVS (21 December 2026, internal notes
// H-regio-nieuw.md §1): the SunPower / SunStrong Management PVS6 and PVS5
// monitoring gateway (US), over the maker's local API, read only.
// [P] SunStrong-Management/pypvs, doc/LocalAPI.md "Local Monitoring using
// FCGI Web Services" (read 21 Dec 2026, MIT):
//   "These APIs will support local communication between the PVS and the
//   SunStrong Connect application, as well as custom monitoring solutions
//   developed by system owners and the open source development community."
//   "The username is: ssm_owner / The password is: the last 5 characters
//   of the PVS serial number"; "Upon successful login, the requester
//   receives an access token which is then delivered (via a cookie)".
//   Login: `curl -k -H "Authorization: basic $auth" https://$ip/auth?login`
//   with auth = base64("ssm_owner:$pwd") → {"session": "…"} and a cookie
//   `session`. Logout: `https://$ip/auth?logout`.
//   Live data: "https://$ip/vars?match=livedata&fmt=obj&cache=ldata" →
//   {"/sys/livedata/pv_p": "0.015622", "/sys/livedata/net_p": "0.674694",
//   "/sys/livedata/site_load_p": "1.876316", "/sys/livedata/ess_p":
//   "1.186000", "/sys/livedata/soc": "0.860000", …} (values as text).
//   "we do not recommend making queries faster than once every few
//   seconds, in case you overload the PVS CPU" (the app reads every 10 s).
// [P] doc/varserver-variables-public-pvs6.csv: pv_p "Production Power
//   (kW)", net_p "Net Consumption Power (kW)", ess_p "Battery Power (kW)",
//   soc "Battery State of Charge" (the maker's example: 0.86).
// Signs (derived, not described; H §1): in the maker's example site_load_p
// ≈ pv_p + net_p + ess_p, so net_p + is from the grid and ess_p + is
// discharging, both as LiveReading. Koppel-9 D (23 Dec 2026): the maker's
// own pypvs (src/pypvs/models/livedata.py, commit bee41e6, MIT) says it in
// words: "net_p: Net grid power in kW (positive = importing, negative =
// exporting)", "ess_p: Battery power in kW (positive = discharging,
// negative = charging)"; both LocalAPI.md samples add up (test/fixtures/
// devices/sunstrong/). The test report shows the raw sign.
// soc is a fraction (0.86 = 86 %).
// The password (product decision, 21 Dec 2026): the user types the serial
// number; the app keeps only the last 5 characters (sunStrongPassword) in
// the secure storage and never shows them. Not kept: the serial itself.
// HTTPS with the PVS's own certificate, pinned at the first read
// (lan_tls.dart). Never the docs' `vars?set` (a write); only GET.
library;

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';
import '../lan_hash.dart';
import '../lan_tls.dart';

/// The user name of the documented owner login.
const kSunStrongUser = 'ssm_owner';

/// HTTPS (the examples use https://$ip with no port).
const kSunStrongPort = 443;

/// The password the docs prescribe, from the serial number the user typed:
/// its last 5 characters. Null when the serial is shorter.
String? sunStrongPassword(String serial) {
  final s = serial.trim().replaceAll(RegExp(r'\s'), '');
  if (s.length < 5) return null;
  return s.substring(s.length - 5);
}

class SunStrongPvsReader implements DeviceReader {
  final String host;
  final int? port;

  /// The last 5 characters of the serial number (never shown).
  final String password;

  /// The certificate's pin from an earlier read; null at the first.
  final String? pin;

  /// Called with the certificate's pin after the first good read.
  final Future<void> Function(String pin)? onPin;
  final DateTime Function() now;
  SunStrongPvsReader(
    this.host, {
    required this.password,
    this.port,
    this.pin,
    this.onPin,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'SunStrong';

  /// Verbeteringen B21: the session per PVS, password (only its MD5, in
  /// memory) and certificate pin, used again until the PVS refuses it;
  /// login and logout every 10 s tripled the load the maker warns about
  /// ("in case you overload the PVS CPU"). Only with a pinned
  /// certificate: the cookie never goes to a device that is not checked.
  static final Map<String, ({String cookie, Map<String, String> basic})>
      _sessions = {};

  /// Tests start every case clean.
  @visibleForTesting
  static void resetSessions() => _sessions.clear();

  /// Verbeteringen B21: logs out of the sessions kept for [host] (the
  /// link is removed). Best effort.
  static Future<void> endSessions(String host, {int? port}) async {
    final p = port ?? kSunStrongPort;
    final keys = [
      for (final k in _sessions.keys)
        if (k.startsWith('$host|$p|')) k,
    ];
    for (final k in keys) {
      final s = _sessions.remove(k)!;
      try {
        await lanTlsRequest(host, p, '/auth',
            query: 'logout',
            headers: {...s.basic, 'Cookie': s.cookie},
            pin: k.split('|').last,
            timeout: const Duration(seconds: 2));
      } on Object {
        // It ends by itself.
      }
    }
  }

  static String _key(String host, int port, String password, String pin) =>
      '$host|$port|${_hex(lanMd5(utf8.encode(password)))}|$pin';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final p = port ?? kSunStrongPort;
    // Verbeteringen B22: one time budget for all requests of a read.
    final watch = Stopwatch()..start();
    Duration left() {
      final l = timeout - watch.elapsed;
      if (l <= Duration.zero) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      return l;
    }

    Future<LanTlsAnswer> vars(String cookie, String? pin) => lanTlsRequest(
        host, p, '/vars',
        query: 'match=livedata&fmt=obj&cache=ldata',
        headers: {'Cookie': cookie},
        pin: pin,
        timeout: left());

    LiveReading reading(LanTlsAnswer data) {
      if (data.status == 401 || data.status == 403) {
        throw const DeviceException(DeviceFault.expired);
      }
      if (data.status != 200 || data.json == null) {
        throw DeviceException(
            DeviceFault.unknownAnswer, 'status ${data.status}');
      }
      return parse(data.json!, now().toUtc());
    }

    final pinned = pin;
    if (pinned != null) {
      final kept = _sessions[_key(host, p, password, pinned)];
      if (kept != null) {
        final data = await vars(kept.cookie, pinned);
        if (data.status != 401 && data.status != 403) return reading(data);
        // The PVS no longer knows this session: one new login.
        _sessions.remove(_key(host, p, password, pinned));
      }
    }
    final basic = {
      'Authorization':
          'basic ${base64.encode(utf8.encode('$kSunStrongUser:$password'))}',
    };
    final login = await lanTlsRequest(host, p, '/auth',
        query: 'login', headers: basic, pin: pin, timeout: left());
    if (login.status == 401 || login.status == 403) {
      throw const DeviceException(DeviceFault.expired);
    }
    final cookie = sessionCookie(login.cookies, login.json);
    if (login.status != 200 || cookie == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'login ${login.status}');
    }
    final seen = login.pin;
    try {
      final r = reading(await vars(cookie, seen));
      if (pin == null) {
        // A store that cannot be written: pinned at the next read.
        try {
          await onPin?.call(seen);
        } catch (_) {}
      }
      // Kept for the next rounds (they come with the pin).
      final old = _sessions[_key(host, p, password, seen)];
      _sessions[_key(host, p, password, seen)] =
          (cookie: cookie, basic: basic);
      if (old != null && old.cookie != cookie) {
        unawaited(_logout(p, basic, old.cookie, seen));
      }
      return r;
    } catch (_) {
      // The docs' logout, so sessions do not pile up on the PVS.
      final l = timeout - watch.elapsed;
      await _logout(p, basic, cookie, seen,
          l < const Duration(seconds: 1) ? const Duration(seconds: 1) : l);
      rethrow;
    }
  }

  Future<void> _logout(int p, Map<String, String> basic, String cookie,
      String pin, [Duration timeout = const Duration(seconds: 2)]) async {
    try {
      await lanTlsRequest(host, p, '/auth',
          query: 'logout',
          headers: {...basic, 'Cookie': cookie},
          pin: pin,
          timeout: timeout);
    } on Object {
      // Already read (or failed): a lost logout changes nothing.
    }
  }

  /// The `session` cookie from [cookies], else from the JSON answer.
  static String? sessionCookie(List<String> cookies, Object? json) {
    for (final c in cookies) {
      final first = c.split(';').first.trim();
      if (first.startsWith('session=') && first.length > 8) return first;
    }
    final s = json is Map ? json['session'] : null;
    if (s is String && RegExp(r'^[A-Za-z0-9]+$').hasMatch(s)) {
      return 'session=$s';
    }
    return null;
  }

  static PanelCounter? _counter(double? kwh, Object? written) =>
      PanelCounter.of(kwh == null ? null : kwh * 1000,
          stepWh: stepOf(written) * 1000, atPanels: true);

  /// [json]: the body of /vars?match=livedata&fmt=obj.
  static LiveReading parse(Object json, DateTime atUtc) {
    if (json is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no object');
    }
    double? kw(String name) {
      final v = json['/sys/livedata/$name'];
      final d = v is num ? v.toDouble() : (v is String ? double.tryParse(v.trim()) : null);
      return d == null || !d.isFinite ? null : d;
    }

    final pv = kw('pv_p');
    final net = kw('net_p');
    final ess = kw('ess_p');
    final soc = kw('soc');
    if (pv == null && net == null && ess == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
      at: atUtc,
      source: 'SunStrong',
      gridW: net == null ? null : net * 1000,
      // AM1: in W first, then a few watts below 0 is 0 and far below 0
      // is no value (B9); -0.5 kW was a real-looking 0 W.
      pvW: pv == null ? null : pvOrZero(pv * 1000),
      batteryW: ess == null ? null : ess * 1000,
      // A fraction in the maker's examples (0.86); pypvs' own model calls
      // it a "percentage": a value above 1 is taken as % already.
      batterySocPct: soc == null ? null : (soc <= 1 ? soc * 100 : soc),
      // "Production Energy (kWh)" of the panels, in the same answer.
      counter: _counter(kw('pv_en'), json['/sys/livedata/pv_en']),
    );
  }
}

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
