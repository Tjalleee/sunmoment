// Afgewezen-C (herbeoordeling 18 Dec 2026, [kSmartPlugSwitch], off): a
// Shelly plug per appliance in the home wifi. Only on the user's own tap;
// never off, never by a timer, never by itself. The addresses stay on this
// phone (SharedPreferences), the optional password in the phone's secure
// store ([DeviceSecrets], key "plug.<appliance id>"); never in the shared
// settings.
//
// Stekker-simulatie (23 Dec 2026): Gen1 and Gen2/Gen3/Gen4, the plug's
// password, retries, and what the plug says back. Every call and field is
// from Shelly's own API documentation (shelly-api-docs.shelly.cloud, read
// 23 Dec 2026); test/stekker_simulatie_test.dart runs this file against a
// fake plug that answers as those pages say.
//
// Which generation: GET /shelly. Gen1 (/gen1/, "Common HTTP API"):
//   "All resources except for /shelly will require Basic HTTP
//   authentication when it is enabled via /settings/login"; its answer has
//   `type`, `mac`, `auth`, `fw` and no `gen`. Gen2+ (/gen2/.../Shelly):
//   /shelly "returns the same information as Shelly.GetDeviceInfo", with
//   `gen` ("Generation of the device": 2, 3 or 4) and `auth_en`.
//
// Gen2+ (/gen2/ComponentsAndServices/Switch):
//   Switch.Set: `id` "Id of the Switch component instance. Required",
//   `on` "True for switch on, false otherwise. Required", `toggle_after`
//   "Optional flip-back timer in seconds"; answer `was_on` "True if the
//   switch was on before the method was executed".
//   Switch.GetStatus: `output` "true if the output channel is currently
//   on", `timer_started_at` "Unix timestamp, start time of the timer (in
//   UTC) (shown if the timer is triggered)", `timer_duration` "Duration of
//   the timer in seconds", `errors` "May contain overtemp, overpower,
//   overvoltage, undervoltage".
//   Errors (/gen2/General/CommonErrors): -105 "NOT FOUND" (no such
//   instance: no switch 0), -109 "FAILED PRECONDITION" ("such as switching
//   on during an overpower condition"). Over HTTP GET the docs show no
//   status code for an error; the body {"code": .., "message": ..} is the
//   error object of the RPC frame (/gen2/General/RPCChannels: "The Shelly
//   replies only with the contents of result or error").
//   Login (/gen2/General/Authentication): digest, user "admin", realm =
//   the device id, "ha1 = SHA256(<user>:<realm>:<password>)", for HTTP
//   "ha2 = SHA256(<method>:<uri>)", "response =
//   SHA256(<ha1>:<nonce>:<nc>:<cnonce>:auth:<ha2>)", per RFC 7616. After
//   more than 10 failed logins the plug answers "429 (Too Many Requests)
//   instead of 401": one tap tries the password once, so a wrong password
//   never locks the plug.
//
// Gen1 (Shelly Plug/PlugS: /relay/0):
//   "turn: Accepted values are on, off, toggle"; answer `ison` "Whether
//   the channel is turned ON or OFF", `has_timer` "Whether a timer is
//   currently armed", `timer_duration` "Timer duration, s",
//   `timer_remaining` "experimental ... seconds until timer elapses",
//   `overpower` "Whether an overpower condition turned the channel OFF".
//   Basic login; the user name is taken as "admin" (Gen1's default).
//
// HTTPS (factory firmware 2.0.0+, `enhanced_security`): see [_plugOnce];
// Android only, with the certificate pinned at the first good tap.
//
// What the app sends: only "on" (Switch.Set on=true, /relay/0?turn=on),
// which leaves a plug that is on as it is: never toggle, never off, so a
// retry or a second tap can never switch an appliance off. No
// toggle_after or timer either: the app does not know when a programme
// ends, and a plug that flips off on its own would cut a washing machine
// off mid-programme. Because the phone never switches off, a phone that
// dies or an app that is closed after the tap changes nothing: the plug
// stays on exactly as the user asked. When the plug itself has a timer
// (its own "auto off", set in Shelly's app) the user is told when it will
// switch off ([PlugResult.offInSeconds]).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' show Random;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show deviceLinkOn, smartPlugSwitchEnabled;
import '../core/day_plan.dart' show Appliance;
import 'device_reader.dart';
import 'device_secrets.dart';
import 'lan_hash.dart' show lanMd5, lanSha256;
import 'lan_input.dart';
import 'lan_tls.dart' show LanCertChangedException, lanTlsRequest;

const _key = 'smartPlugHosts';

/// Whether the feature shows at all on this phone. Android and iPhone:
/// the plug is switched by the user's own tap with the app open, so
/// iOS's limits on background work do not matter (18 Dec 2026). On
/// iPhone the local-network permission comes with a DEVICE_LINK build
/// (ios/Runner/Info.plist, tool/ios_koppelen.py).
bool get smartPlugAvailable =>
    smartPlugSwitchEnabled && deviceLinkOn && !kIsWeb;

/// Never for an appliance that needs someone home (the dryer: the app's
/// own fire-safety advice; an own appliance without "mag alleen draaien").
bool smartPlugAllowedFor(Appliance a) => !a.needsSomeoneHome;

/// The secure-store key of the plug password of appliance [id].
String smartPlugSecretKey(String id) => 'plug.$id';

/// The secure-store key of the pinned HTTPS certificate of the plug of
/// appliance [id] (a Shelly with `enhanced_security`).
String smartPlugPinKey(String id) => 'plug.$id.pin';

class SmartPlugs {
  SmartPlugs._();

  /// Appliance id → host, as loaded.
  static final hosts = ValueNotifier<Map<String, String>>(const {});

  /// Tests: the store of the plug passwords.
  @visibleForTesting
  static DeviceSecrets secrets = const DeviceSecrets();

  static Future<void> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      final j = raw == null ? null : jsonDecode(raw);
      hosts.value = {
        if (j is Map)
          for (final MapEntry(:key, :value) in j.entries)
            if (key is String && value is String && isPrivateHost(value))
              key: value,
      };
    } catch (_) {
      hosts.value = const {};
    }
  }

  /// Sets (or with null or an empty text, removes) the plug of [id]. A
  /// host outside the home network is refused (false).
  /// Verbeteringen G (G8): typed as people copy it ("http://192.168.1.40/"):
  /// only the host counts; another port than 80 is refused ([smartPlugOn]
  /// calls the plug without a port, so on HTTP's own port 80).
  static Future<bool> set(String id, String? host) async {
    final (typed, port) = normalizeLanInput(host ?? '');
    final h = typed.trim();
    if (port != null && port != 80) return false;
    if (h.isNotEmpty && !isPrivateHost(h)) return false;
    final next = Map<String, String>.of(hosts.value);
    if (h.isEmpty) {
      next.remove(id);
      // Stekker-simulatie: no plug, no password kept for it (not waited
      // for: the address goes at once, whatever the secure store does).
      unawaited(secrets.delete(smartPlugSecretKey(id)));
    } else {
      next[id] = h;
    }
    // An address entered (again): the next tap takes the certificate the
    // plug shows then (a new plug at the same address, after "another
    // device" was said).
    unawaited(secrets.delete(smartPlugPinKey(id)));
    hosts.value = Map.unmodifiable(next);
    // G9: a store that cannot be written keeps the address for this
    // session instead of an unhandled error on leaving the field.
    try {
      await SharedPreferencesAsync().setString(_key, jsonEncode(next));
    } catch (_) {}
    return true;
  }

  /// The plug password of [id], or null (none, or a store that cannot be
  /// read just now: the plug then says it wants one).
  static Future<String?> password(String id) async {
    try {
      final p = await secrets
          .read(smartPlugSecretKey(id))
          .timeout(const Duration(seconds: 2));
      return p == null || p.isEmpty ? null : p;
    } catch (_) {
      return null;
    }
  }

  /// Keeps (or with an empty text, removes) the plug password of [id].
  /// False when the secure store could not be written.
  static Future<bool> setPassword(String id, String password) async {
    if (password.isEmpty) {
      await secrets.delete(smartPlugSecretKey(id));
      return true;
    }
    try {
      await secrets.write(smartPlugSecretKey(id), password);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The pinned HTTPS certificate of the plug of [id], or null.
  static Future<String?> pin(String id) async {
    try {
      return await secrets
          .read(smartPlugPinKey(id))
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  /// Keeps the HTTPS certificate pin of the plug of [id] (after a good tap).
  static Future<void> setPin(String id, String pin) async {
    try {
      await secrets.write(smartPlugPinKey(id), pin);
    } catch (_) {}
  }

  static String? hostFor(String id) =>
      smartPlugAvailable ? hosts.value[id] : null;
}

/// What a tap on "Aan via stekker" came to.
enum PlugOutcome {
  /// The plug is on (it said so, or it was on already).
  on,

  /// No (clear) answer, after the retries: unknown whether it is on.
  unreachable,

  /// The plug asks for a password and none is kept on this phone.
  needsPassword,

  /// The password kept here is not the plug's (or the plug locked
  /// logins for a while after too many wrong ones: 429).
  wrongPassword,

  /// The plug refused to switch on: overpower, overtemperature or a
  /// voltage fault (Gen2+ -109 or `errors`, Gen1 `overpower`).
  refused,

  /// Something answers at the address, but not as a Shelly with a switch.
  notShelly,

  /// The plug speaks only HTTPS (`enhanced_security`, factory firmware
  /// 2.0.0+) and this phone cannot: iPhone (product decision "Versleuteling
  /// op iOS": no dart:io TLS there, lan_tls.dart).
  httpsOnly,

  /// Over HTTPS the address showed another certificate than the one kept
  /// at the first good tap: another device (or a new plug). Nothing was
  /// sent; entering the address again starts afresh.
  otherDevice,
}

class PlugResult {
  final PlugOutcome outcome;

  /// When on: seconds until the plug's own timer switches it off again
  /// (an "auto off" set in Shelly's app); null when no timer runs.
  final int? offInSeconds;

  /// Over HTTPS: the pin of the certificate the plug showed, to keep
  /// ([SmartPlugs.setPin]) after a good tap.
  final String? pin;
  const PlugResult(this.outcome, {this.offInSeconds, this.pin});
  bool get ok => outcome == PlugOutcome.on;

  PlugResult _withPin(String? p) =>
      p == null ? this : PlugResult(outcome, offInSeconds: offInSeconds, pin: p);

  @override
  String toString() => 'PlugResult($outcome, $offInSeconds)';
}

/// How often one tap tries a plug that does not answer, and the waits in
/// between (a wifi hiccup, a plug that is just starting up).
const kPlugAttempts = 3;
const kPlugBackoff = [Duration(milliseconds: 500), Duration(seconds: 2)];

/// One tap never waits longer than this for the plug.
const kPlugDeadline = Duration(seconds: 20);

/// Tests: answers in place of the plug.
@visibleForTesting
Future<PlugResult> Function(String host)? debugSmartPlugOn;

/// Tests: the wait between attempts.
@visibleForTesting
Future<void> Function(Duration) plugSleep = Future<void>.delayed;

/// Switches the plug at [host] on. Never throws: every way it can go is a
/// [PlugResult]. A failure that may pass (no answer, a garbled one) is
/// tried again ([kPlugAttempts]); "on" is the only command, so trying
/// again never switches anything off. [pin]: over HTTPS, the certificate
/// kept from an earlier tap ([SmartPlugs.pin]).
Future<PlugResult> smartPlugOn(String host,
    {int? port,
    String? password,
    String? pin,
    Duration timeout = kReadTimeout,
    Duration deadline = kPlugDeadline}) async {
  final fake = debugSmartPlugOn;
  if (fake != null) return fake(host);
  // Past the deadline the tap has its answer ("did not respond"): no
  // attempt starts after that.
  var over = false;
  Future<PlugResult> tries() async {
    for (var i = 0; i < kPlugAttempts; i++) {
      if (i > 0) await plugSleep(kPlugBackoff[i - 1]);
      if (over) break;
      try {
        return await _plugOnce(host, port, password, pin, timeout);
      } on LanCertChangedException {
        return const PlugResult(PlugOutcome.otherDevice);
      } on DeviceException catch (e) {
        if (e.fault == DeviceFault.notPrivate) {
          return const PlugResult(PlugOutcome.notShelly);
        }
        // unreachable, refused (a plug that is starting up), unknownAnswer:
        // once more.
      }
    }
    return const PlugResult(PlugOutcome.unreachable);
  }

  try {
    return await tries().timeout(deadline);
  } on TimeoutException {
    over = true;
    return const PlugResult(PlugOutcome.unreachable);
  } catch (_) {
    return const PlugResult(PlugOutcome.unreachable);
  }
}

/// A definite answer about the login, carried out of [_get].
class _Login implements Exception {
  final PlugOutcome outcome;
  const _Login(this.outcome);
}

/// Tests only: run as on iPhone (no HTTPS to a plug).
@visibleForTesting
bool debugPlugIos = false;

/// How the plug is reached: HTTP, or HTTPS with a pinned certificate.
class _Link {
  final String host;
  final int? port;
  final bool tls;
  final String? pin;
  final Duration timeout;

  /// The pin of the certificate seen over HTTPS.
  String? seen;
  _Link(this.host, this.port, this.timeout, {this.tls = false, this.pin});

  Future<({int status, Object? json, String? authenticate, String? location})>
      send(String path, Map<String, String>? query,
          Map<String, String>? headers) async {
    if (!tls) {
      final a = await lanGetFull(lanUri('http', host, port, path, query),
          timeout: timeout, headers: headers);
      return (
        status: a.status,
        json: lanJsonOf(a.bytes),
        authenticate: a.authenticate,
        location: a.location,
      );
    }
    final a = await lanTlsRequest(host, port ?? 443, path,
        query: query == null ? null : Uri(queryParameters: query).query,
        headers: headers,
        pin: pin ?? seen,
        timeout: timeout);
    seen = a.pin;
    return (
      status: a.status,
      json: a.json,
      authenticate: a.authenticate,
      location: null,
    );
  }
}

Future<PlugResult> _plugOnce(String host, int? port, String? password,
    String? pin, Duration timeout) async {
  var link = _Link(host, port, timeout);
  var a = await link.send('/shelly', null, null);
  // Shelly (gen2/ComponentsAndServices/Sys, `device.enhanced_security`):
  // "HTTP to HTTPS redirection enabled by default" on devices shipped
  // with firmware 2.0.0+; "The plain HTTP listener on port 80 continues
  // to operate" but "will redirect all requests to HTTPS"
  // (gen2/General/CustomHTTPSCertificates). The certificate is "issued by
  // Shelly's internal PKI": no CA on the phone vouches for it, so it is
  // pinned at the first good tap, as lan_tls.dart does. Only to the same
  // host, only https; the port from the redirect (443 when it names none).
  final loc = a.location == null ? null : Uri.tryParse(a.location!);
  if (a.status >= 300 && a.status < 400 && loc != null && loc.scheme == 'https') {
    if (Platform.isIOS || debugPlugIos) {
      return const PlugResult(PlugOutcome.httpsOnly);
    }
    link = _Link(host, loc.hasPort ? loc.port : null, timeout,
        tls: true, pin: pin);
    a = await link.send('/shelly', null, null);
  }
  final info = a.json;
  final int gen;
  if (a.status == 200 && info is Map) {
    final g = info['gen'];
    if (g is int && g >= 2) {
      gen = g;
    } else if (g == null && info['type'] is String) {
      gen = 1;
    } else {
      return const PlugResult(PlugOutcome.notShelly);
    }
  } else if (a.status == 401) {
    // Both generations leave /shelly open (Gen1: "All resources except for
    // /shelly"; Gen2+: "the /shelly HTTP endpoint" is exempt): a 401 here
    // is a Gen2+ plug with unusual firmware at best.
    gen = 2;
  } else if (a.status >= 500) {
    throw DeviceException(DeviceFault.unknownAnswer, 'status ${a.status}');
  } else {
    return const PlugResult(PlugOutcome.notShelly);
  }
  try {
    final r = gen == 1
        ? await _gen1On(link, password)
        : await _gen2On(link, password);
    return r._withPin(link.seen);
  } on _Login catch (l) {
    return PlugResult(l.outcome);
  }
}

Future<PlugResult> _gen2On(_Link link, String? password) async {
  final (st, j) = await _get(link, '/rpc/Switch.Set',
      const {'id': '0', 'on': 'true'}, password, digest: true);
  if (st == 200 && j is Map && j['was_on'] is bool) {
    return _gen2Confirm(link, password);
  }
  final code = j is Map ? j['code'] : null;
  if (code == -109) return const PlugResult(PlugOutcome.refused);
  if (code == -105 || st == 404) return const PlugResult(PlugOutcome.notShelly);
  // A 500 without a known code, a garbled 200: not known whether it
  // switched. Again (the same "on").
  throw DeviceException(DeviceFault.unknownAnswer, 'status $st');
}

/// After an acknowledged Switch.Set: what the plug reports now. A status
/// that cannot be read leaves the acknowledged "on" standing.
Future<PlugResult> _gen2Confirm(_Link link, String? password) async {
  (int, Object?) got;
  try {
    got = await _get(link, '/rpc/Switch.GetStatus', const {'id': '0'},
        password, digest: true);
  } on DeviceException {
    return const PlugResult(PlugOutcome.on);
  } on _Login {
    return const PlugResult(PlugOutcome.on);
  }
  final (st, j) = got;
  if (st != 200 || j is! Map) return const PlugResult(PlugOutcome.on);
  final output = j['output'];
  final errors = j['errors'];
  if (output == false) {
    // It said "on" and is off again: a protection tripped at once, or its
    // own timer of zero seconds. Not on, whatever the reason.
    return PlugResult(errors is List && errors.isNotEmpty
        ? PlugOutcome.refused
        : PlugOutcome.unreachable);
  }
  if (output != true) return const PlugResult(PlugOutcome.on);
  final dur = j['timer_duration'];
  if (dur is! num || dur <= 0) return const PlugResult(PlugOutcome.on);
  final started = j['timer_started_at'];
  var left = dur.toDouble();
  if (started is num) {
    final nowS = clock.now().millisecondsSinceEpoch / 1000;
    final l = started + dur - nowS;
    // The phone's clock and the plug's may differ: only a sensible rest.
    if (l > 0 && l <= dur) left = l.toDouble();
  }
  return PlugResult(PlugOutcome.on, offInSeconds: left.ceil());
}

Future<PlugResult> _gen1On(_Link link, String? password) async {
  final (st, j) = await _get(link, '/relay/0', const {'turn': 'on'}, password,
      digest: false);
  if (st == 404) return const PlugResult(PlugOutcome.notShelly);
  if (st != 200 || j is! Map || j['ison'] is! bool) {
    throw DeviceException(DeviceFault.unknownAnswer, 'status $st');
  }
  if (j['ison'] != true) {
    if (j['overpower'] == true) return const PlugResult(PlugOutcome.refused);
    throw const DeviceException(DeviceFault.unknownAnswer, 'still off');
  }
  if (j['has_timer'] != true) return const PlugResult(PlugOutcome.on);
  final rest = j['timer_remaining'], dur = j['timer_duration'];
  final left = rest is num && rest > 0
      ? rest
      : dur is num && dur > 0
          ? dur
          : null;
  return PlugResult(PlugOutcome.on, offInSeconds: left?.ceil());
}

/// GET [path]?[query] with the plug's login: Gen2+ digest after its 401,
/// Gen1 Basic. Throws [_Login] when the login decides it.
Future<(int, Object?)> _get(_Link link, String path,
    Map<String, String> query, String? password,
    {required bool digest}) async {
  final basic = !digest && password != null
      ? {'Authorization': 'Basic ${base64.encode(utf8.encode('admin:$password'))}'}
      : null;
  var a = await link.send(path, query, basic);
  if (a.status == 429) throw const _Login(PlugOutcome.wrongPassword);
  if (a.status == 401) {
    if (password == null) throw const _Login(PlugOutcome.needsPassword);
    if (!digest) throw const _Login(PlugOutcome.wrongPassword);
    final target = '$path?${Uri(queryParameters: query).query}';
    final auth = shellyDigest(a.authenticate, password, 'GET', target);
    if (auth == null) throw const _Login(PlugOutcome.needsPassword);
    a = await link.send(path, query, {'Authorization': auth});
    if (a.status == 401 || a.status == 429) {
      throw const _Login(PlugOutcome.wrongPassword);
    }
  }
  return (a.status, a.json);
}

/// Tests: the client nonce.
@visibleForTesting
String Function() plugCnonce = () {
  final r = Random.secure();
  return _hex(List<int>.generate(16, (_) => r.nextInt(256)));
};

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

/// The parameters of a `WWW-Authenticate: Digest ...` header, or null.
@visibleForTesting
Map<String, String>? parseDigestChallenge(String? header) {
  if (header == null) return null;
  final h = header.trim();
  if (h.length < 7 || h.substring(0, 7).toLowerCase() != 'digest ') {
    return null;
  }
  final out = <String, String>{};
  for (final m in RegExp(r'([A-Za-z0-9_-]+)\s*=\s*(?:"((?:[^"\\]|\\.)*)"|([^,\s]*))')
      .allMatches(h.substring(7))) {
    out[m.group(1)!.toLowerCase()] = m.group(2) ?? m.group(3) ?? '';
  }
  return out;
}

/// The Authorization header for Shelly's digest login (user "admin",
/// RFC 7616, qop "auth"), or null when [challenge] is not one this app
/// can answer.
@visibleForTesting
String? shellyDigest(
    String? challenge, String password, String method, String target,
    {String user = 'admin'}) {
  final c = parseDigestChallenge(challenge);
  final realm = c?['realm'], nonce = c?['nonce'];
  if (c == null || realm == null || nonce == null) return null;
  final alg = (c['algorithm'] ?? 'MD5').toUpperCase();
  final String Function(String) h;
  if (alg == 'SHA-256') {
    h = (s) => _hex(lanSha256(utf8.encode(s)));
  } else if (alg == 'MD5') {
    h = (s) => _hex(lanMd5(utf8.encode(s)));
  } else {
    return null;
  }
  final qop = c['qop'];
  if (qop != null && !qop.split(',').map((q) => q.trim()).contains('auth')) {
    return null;
  }
  const nc = '00000001';
  final cnonce = plugCnonce();
  final ha1 = h('$user:$realm:$password');
  final ha2 = h('$method:$target');
  final response = qop == null
      ? h('$ha1:$nonce:$ha2')
      : h('$ha1:$nonce:$nc:$cnonce:auth:$ha2');
  final opaque = c['opaque'];
  return 'Digest username="$user", realm="$realm", nonce="$nonce", '
      'uri="$target", algorithm=$alg, response="$response"'
      '${qop == null ? '' : ', qop=auth, nc=$nc, cnonce="$cnonce"'}'
      '${opaque == null ? '' : ', opaque="$opaque"'}';
}
