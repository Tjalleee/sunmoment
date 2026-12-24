// FRITZ! (20 December 2026; every device with a documented local interface that
// adds value): the FRITZ!Smart Energy 250 (FSE250), the reader on the
// electricity meter's optical port, through the owner's FRITZ!Box, read only.
//
// [P] FRITZ!'s own files (fritz.com/pages/schnittstellen, read 20 Dec 2026):
//   fritz.support/resources/HTTP_Session-ID_DE.pdf ("AVM Technical Note -
//   Session ID"): "https://fritz.box/login_sid.lua?version=2"; "Beginnt die
//   <Challenge> mit „2$“, so wird PBKDF2 von der FRITZ!OS Version
//   unterstützt. Ansonsten ist ein Fallback auf MD5 möglich."
//   "2$<iter1>$<salt1>$<iter2>$<salt2>"; "<hash1> =
//   pbkdf2_hmac_sha256(<password>, <salt1>, <iter1>)"; "<response> =
//   <salt2>$ + pbkdf2_hmac_sha256(<hash1>, <salt2>, <iter2>)". MD5: "<md5>
//   ist der MD5(<challenge>-<klartextpasswort>) in 32 Hexzeichen mit
//   Kleinbuchstaben … über die Bytefolge der UTF-16LE-Codierung …
//   für jedes Zeichen, dessen Unicode Codepoint > 255 ist, die Codierung
//   des "."-Zeichens". "Der Login-Vorgang geschieht nun über einen
//   POST-Request an login_sid.lua?version=2 mit „response“ als Parameter."
//   "<BlockTime>: Zeit in Sekunden, in der kein weiterer Anmeldeversuch
//   zugelassen wird." "Die Session-ID 0 (0000000000000000) ist immer
//   ungültig." Logout: "Aufruf der login_sid.lua?version=2 mit den
//   Parametern „logout" und der aktuellen SID"; "ein Programm [sollte] zu
//   jeder FRITZ!Box jeweils nur eine Session-ID verwenden, da die Anzahl
//   der Sessions zu einer FRITZ!Box beschränkt ist."
//   fritz.support/resources/SmarthomeRestApiFRITZOS85.yaml (Smart Home
//   REST API, FRITZ!OS 8.20+): servers "'{http}://{host}/{basePath}'"
//   (http or https, basePath "api/v0"); "Example: `_Authorization: AVM-SID
//   0123456789abcdef_`"; "/overview" needs user rights "`smarthome`,
//   `boxadmin`, `apps`"; GET /smarthome/overview/units; unitType
//   "`avmMeter` … (FSE250 - first unit - supply meter)" and
//   "`avmMeterFeedIn` … (FSE250 - second unit - feed-in meter)", both with
//   the multimeter interface: "power [milliWatts], resolution: 10 mW";
//   smartmeterState "`noValidData`", "`noData`", "`temporaryNoData`",
//   "`scatteredLight`" ("FSE250 may not be mounted correctly").
//   fritz.com/pages/schnittstellen: "Das AHA-HTTP-Interface ist
//   eingefroren …"; "Wir empfehlen, mittelfristig auf die
//   Smart-Home-REST-API umzustellen." The AHA PDF does not describe the
//   FSE250, so this reader uses the REST API only (FRITZ!OS 8.20 or later).
//
// POSTs: the Technical Note requires a POST for the login and for the
// logout; nothing else is ever posted, and no PUT/configuration endpoint
// is ever called (read only). Plain http on the home network (the spec's
// server enum allows it; the box's https certificate is self-signed):
// the password itself never leaves the phone, only the challenge
// response. The password and the session id are never logged or stored;
// the session id is kept in memory and used again (one session per box,
// as the Technical Note asks), the password only as its MD5 for that.
//
// Signs: the supply unit's power is what is taken from the grid, the
// feed-in unit's what is fed in (the unit types say so); the spec states
// no sign for `power`, so gridW = supply − feed-in as given, and the user
// can turn it around (flip). Not kept: AIN/UID, names, smartmeterId.
// The host must be the box's IP address (192.168.178.1 by default):
// "fritz.box" is not a home-network name to isPrivateHost.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../lan_hash.dart';

/// Verbeteringen B1: how long a refused login is not tried again.
const kFritzRetryAfter = Duration(minutes: 10);

/// Verbeteringen B4: the FSE250 says why it has no value
/// (`smartmeterState`): "scatteredLight" ("FSE250 may not be mounted
/// correctly"), or no data from the meter. The brand is right; the reader
/// head on the meter needs a look.
class FritzMeterStateException extends DeviceException {
  final String state;
  FritzMeterStateException(this.state)
      : super(DeviceFault.unknownAnswer, 'meter: $state');

  /// Stray light on the optical port (the head sits loose or crooked).
  bool get strayLight => state == 'scatteredLight';
}

class FritzSmartEnergyReader implements DeviceReader {
  final String host;
  final int? port;

  /// A FRITZ!Box user of the owner (advice: one with only the Smart Home
  /// right). Never logged.
  final String user;

  /// Never logged, never sent: only the challenge response is.
  final String password;
  final bool flip;
  final DateTime Function() now;

  FritzSmartEnergyReader(
    this.host, {
    this.port,
    required this.user,
    required this.password,
    this.flip = false,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'FRITZ!';

  @override
  String toString() => 'FritzSmartEnergyReader($host)';

  /// Verbeteringen B1: one session per box (the Technical Note: "ein
  /// Programm [sollte] zu jeder FRITZ!Box jeweils nur eine Session-ID
  /// verwenden"). The session id per box, user and password (only its
  /// MD5, in memory, never stored) is used again until the box refuses it
  /// (401/403); then one new login. A session ends by itself after 20
  /// minutes without use.
  static final Map<String, String> _sessions = {};

  /// A login the box refused, per box, user and password: not tried again
  /// for [kFritzRetryAfter] (each try is a failed login in the box's log
  /// and makes its BlockTime longer), unless the password changes or the
  /// user taps Test.
  static final Map<String, (DateTime, DeviceException)> _failed = {};

  /// Tests start every case clean.
  @visibleForTesting
  static void resetSessions() {
    _sessions.clear();
    _failed.clear();
  }

  /// Verbeteringen B1: ends the sessions kept for [host] (the link is
  /// removed). Best effort; the box ends them by itself after 20 minutes.
  static Future<void> endSessions(String host, {int? port}) async {
    final keys = [
      for (final k in _sessions.keys)
        if (k.startsWith('$host|${port ?? ''}|')) k,
    ];
    for (final k in keys) {
      final sid = _sessions.remove(k)!;
      try {
        await _lanPostForm(
          lanUri('http', host, port, '/login_sid.lua', {'version': '2'}),
          {'logout': '1', 'sid': sid},
          timeout: const Duration(seconds: 2),
        );
      } on Object {
        // It ends by itself.
      }
    }
    _failed.removeWhere((k, _) => k.startsWith('$host|${port ?? ''}|'));
  }

  String get _key =>
      '$host|${port ?? ''}|$user|${_hex(lanMd5(utf8.encode(password)))}';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final watch = Stopwatch()..start();
    Duration left() {
      final l = timeout - watch.elapsed;
      if (l <= Duration.zero) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      return l;
    }

    final key = _key;
    final kept = _sessions[key];
    if (kept != null) {
      final (st, json) = await _units(kept, left());
      if (st != 401 && st != 403) return _reading(st, json);
      // The box no longer knows this session: one new login below.
      _sessions.remove(key);
    }
    final failed = _failed[key];
    if (failed != null &&
        !inDeviceTest &&
        keptWithin(now(), failed.$1, kFritzRetryAfter)) {
      throw failed.$2;
    }
    _failed.remove(key);
    final sid = await _login(key, left);
    final (st, json) = await _units(sid, left());
    // 401/403 with a new session: the user lacks the Smart Home right;
    // 404: FRITZ!OS older than 8.20 (no REST API). Neither changes by
    // itself: the session is closed and not asked again for a while.
    if (st == 401 || st == 403 || st == 404) {
      final e = DeviceException(
        DeviceFault.apiOff,
        st == 404 ? 'no REST' : 'rights',
      );
      _failed[key] = (now(), e);
      try {
        final l = timeout - watch.elapsed;
        await _lanPostForm(
          _loginUri,
          {'logout': '1', 'sid': sid},
          timeout: l < const Duration(seconds: 1)
              ? const Duration(seconds: 1)
              : l,
        );
      } on Object {
        // The session ends by itself after 20 minutes.
      }
      throw e;
    }
    _sessions[key] = sid;
    return _reading(st, json);
  }

  Uri get _loginUri =>
      lanUri('http', host, port, '/login_sid.lua', {'version': '2'});

  /// The Technical Note's login; the session id, or throws. A refused
  /// password is remembered for [key] (B1) and is [DeviceFault.expired]
  /// with "login" (B7: the stored password, not an interface that is off).
  Future<String> _login(String key, Duration Function() left) async {
    final loginUri = _loginUri;
    final (st, xml) = await getLanText(loginUri, timeout: left());
    if (st == 404) throw const DeviceException(DeviceFault.apiOff, 'no login');
    final first = xml == null || st != 200 ? null : parseSessionInfo(xml);
    if (first == null || first.challenge == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $st');
    }
    if (first.blockTime > 0) {
      throw DeviceException(DeviceFault.apiOff, 'blocked ${first.blockTime} s');
    }
    final response = await loginResponse(first.challenge!, password);
    final (st2, xml2) = await _lanPostForm(loginUri, {
      'username': user,
      'response': response,
    }, timeout: left());
    final second = xml2 == null || st2 != 200 ? null : parseSessionInfo(xml2);
    if (second == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $st2');
    }
    final sid = second.sid;
    if (sid == null) {
      const e = DeviceException(DeviceFault.expired, 'login');
      _failed[key] = (now(), e);
      throw e;
    }
    return sid;
  }

  Future<(int, Object?)> _units(String sid, Duration timeout) => getLanJson(
    lanUri('http', host, port, '/api/v0/smarthome/overview/units'),
    timeout: timeout,
    headers: {'Authorization': 'AVM-SID $sid'},
  );

  LiveReading _reading(int st, Object? json) {
    if (st == 404) throw const DeviceException(DeviceFault.apiOff, 'no REST');
    if (st != 200 || json is! List) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $st');
    }
    return parse(json, now().toUtc(), flip: flip);
  }

  /// [units]: the body of GET /api/v0/smarthome/overview/units.
  static LiveReading parse(List units, DateTime atUtc, {bool flip = false}) {
    Map? supply;
    for (final u in units) {
      if (u is Map && u['unitType'] == 'avmMeter') {
        supply = u;
        break;
      }
    }
    if (supply == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no FSE250');
    }
    Map? feedIn;
    for (final u in units) {
      if (u is Map && u['unitType'] == 'avmMeterFeedIn') {
        final p = supply['parentUid'];
        if (p == null || u['parentUid'] == null || u['parentUid'] == p) {
          feedIn = u;
          break;
        }
      }
    }
    if (feedIn == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no feed-in unit');
    }
    final w = _mW(supply) - _mW(feedIn);
    final grid = w / 1000;
    if (!grid.isFinite || grid.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'FRITZ!', gridW: flip ? -grid : grid);
  }

  static const _badMeterStates = {
    'noValidData',
    'noData',
    'temporaryNoData',
    'scatteredLight',
  };

  static double _mW(Map unit) {
    if (unit['isConnected'] == false) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not connected');
    }
    final ifs = unit['interfaces'];
    if (ifs is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no interfaces');
    }
    final sm = ifs['smartmeterInterface'];
    if (sm is Map) {
      final states = sm['smartmeterState'];
      if (states is List) {
        for (final s in states) {
          if (s is String && _badMeterStates.contains(s)) {
            throw FritzMeterStateException(s);
          }
        }
      }
    }
    final mm = ifs['multimeterInterface'];
    if (mm is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no multimeter');
    }
    final state = mm['state'];
    if (state != null && state != 'valid') {
      throw DeviceException(DeviceFault.unknownAnswer, 'state $state');
    }
    final p = numOrNull(mm['power']);
    if (p == null || !p.isFinite) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return p;
  }

  /// The `<SID>`, `<Challenge>` and `<BlockTime>` of a login_sid.lua answer;
  /// sid is null for the always-invalid all-zero id. Null when it is not
  /// a SessionInfo answer.
  static ({String? sid, String? challenge, int blockTime})? parseSessionInfo(
    String xml,
  ) {
    if (!xml.contains('<SessionInfo>')) return null;
    final sid = RegExp(r'<SID>\s*([0-9a-fA-F]{16})\s*</SID>')
        .firstMatch(xml)
        ?.group(1);
    final ch = RegExp(r'<Challenge>\s*([^<\s]+)\s*</Challenge>')
        .firstMatch(xml)
        ?.group(1);
    final bt = RegExp(r'<BlockTime>\s*(\d{1,6})\s*</BlockTime>')
        .firstMatch(xml)
        ?.group(1);
    return (
      sid: sid == null || sid == '0000000000000000' ? null : sid,
      challenge: ch,
      blockTime: bt == null ? 0 : int.parse(bt),
    );
  }

  /// The Technical Note's response for [challenge]: PBKDF2 when it starts
  /// with "2$", else the MD5 fallback. Throws [DeviceException] for a
  /// challenge it cannot read.
  static Future<String> loginResponse(String challenge, String password) async {
    if (!challenge.startsWith(r'2$')) return md5Response(challenge, password);
    final parts = challenge.split(r'$');
    final iter1 = parts.length == 5 ? int.tryParse(parts[1]) : null;
    final iter2 = parts.length == 5 ? int.tryParse(parts[3]) : null;
    final salt1 = parts.length == 5 ? _fromHex(parts[2]) : null;
    final salt2 = parts.length == 5 ? _fromHex(parts[4]) : null;
    // A guard against a challenge that would keep the phone busy.
    bool ok(int? i) => i != null && i >= 1 && i <= 1000000;
    if (!ok(iter1) || !ok(iter2) || salt1 == null || salt2 == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'challenge');
    }
    final hash1 = await _pbkdf2(utf8.encode(password), salt1, iter1!);
    final hash2 = await _pbkdf2(hash1, salt2, iter2!);
    return '${parts[4]}\$${_hex(hash2)}';
  }

  /// The MD5 fallback: `<challenge>-<md5>` over UTF-16LE, a code point
  /// above 255 as ".".
  static String md5Response(String challenge, String password) {
    final bytes = <int>[];
    for (final r in '$challenge-$password'.runes) {
      if (r > 255) {
        bytes.addAll(const [0x2e, 0x00]);
      } else {
        bytes.addAll([r, 0x00]);
      }
    }
    return '$challenge-${_hex(lanMd5(bytes))}';
  }

  static Future<List<int>> _pbkdf2(
    List<int> key,
    List<int> salt,
    int iterations,
  ) async {
    // Verbeteringen B2: up to a million rounds of pure Dart: not on the
    // UI isolate (and with the kept session, once per session at most).
    final k = List<int>.of(key), sl = List<int>.of(salt);
    return Isolate.run(() => lanPbkdf2Sha256(k, sl, iterations));
  }

  static List<int>? _fromHex(String s) {
    if (s.isEmpty || s.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(s)) {
      return null;
    }
    return [
      for (var i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16),
    ];
  }

  static String _hex(List<int> b) =>
      b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
}

/// The login and logout POST of the Technical Note, with the same guards
/// as getLanJson: only home-network hosts, no redirects, at most
/// [kMaxAnswerBytes], a timeout. Returns the status with the answer as
/// text (null when not text).
Future<(int, String?)> _lanPostForm(
  Uri uri,
  Map<String, String> form, {
  required Duration timeout,
}) async {
  if (!isPrivateHost(uri.host)) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  if (InternetAddress.tryParse(uri.host) == null) {
    uri = uri.replace(host: await lanAddress(uri.host));
  }
  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'SunMoment';
  try {
    return await () async {
      final rq = await client.postUrl(uri);
      rq.followRedirects = false;
      rq.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
        charset: 'utf-8',
      );
      rq.write(Uri(queryParameters: form).query);
      final rs = await rq.close();
      final bytes = <int>[];
      await for (final chunk in rs) {
        bytes.addAll(chunk);
        if (bytes.length > kMaxAnswerBytes) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
        }
      }
      String? text;
      try {
        text = utf8.decode(bytes);
      } on FormatException {
        text = null;
      }
      return (rs.statusCode, text);
    }().timeout(timeout);
  } on DeviceException {
    rethrow;
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on SocketException catch (e) {
    throw socketFault(e);
  } on HttpException catch (e) {
    throw DeviceException(DeviceFault.unknownAnswer, e.message);
  } finally {
    client.close(force: true);
  }
}
