// Stekker-simulatie (23 Dec 2026): a fake Shelly plug on a real local
// HttpServer, answering as Shelly's own API documentation says
// (shelly-api-docs.shelly.cloud, read 23 Dec 2026; the quotes are in
// lib/devices/smart_plug.dart). Gen1 (Shelly Plug S: /shelly, /relay/0,
// Basic login) and Gen2/Gen3/Gen4 (/shelly with `gen`, /rpc/Switch.Set,
// /rpc/Switch.GetStatus, digest login with SHA-256, user "admin", realm =
// device id, 429 after more than 10 failed logins).
//
// What can go wrong is set per request ([faults]): no answer at all,
// the wifi dropping mid-request (before or after the plug switched), a
// reboot that loses the relay state, a slow answer, garbled JSON, an HTTP
// 500. Also overpower, an "auto off" timer on the plug, a device without
// a switch, and firmware that adds fields.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/dart.dart' show DartSha256;

/// What the next request meets (taken from [NepShelly.faults] in order).
enum Fault {
  /// Answered as normal.
  none,

  /// Never answered (the plug hangs, or the packet is lost).
  hang,

  /// The wifi drops before the plug acts: the connection closes, nothing
  /// changed.
  dropBefore,

  /// The plug acts, then the wifi drops before the answer arrives.
  dropAfter,

  /// The plug reboots mid-request: the connection closes and the relay
  /// comes back as its `initial_state` (off by default) says.
  reboot,

  /// Answered after [NepShelly.slow].
  slow,

  /// Answered 200 with a garbled body; the plug did not act.
  malformed,

  /// HTTP 500 with an empty body; the plug did not act.
  http500,
}

class NepShelly {
  /// 1, 2, 3 or 4.
  final int gen;

  /// The login password; null: no login.
  String? password;

  /// The relay.
  bool output;

  /// An overpower (or other) protection is active: switching on is
  /// refused (Gen2+ -109, Gen1 `overpower`).
  String? protection;

  /// The plug's own "auto off" (Gen2 `auto_off_delay`, Gen1 `auto_off`),
  /// seconds; null: none.
  int? autoOffSeconds;

  /// Gen2+: a device without a Switch component (a Shelly EM).
  final bool hasSwitch;

  /// Firmware that adds fields the docs do not list (later firmware).
  final bool extraFields;

  /// Factory firmware 2.0.0+ (`enhanced_security`): plain HTTP answers
  /// every request with a redirect to HTTPS, where a certificate no CA
  /// on the phone knows is shown ([cert], from test/fixtures/devices/
  /// homewizard_v2: a self-made one, as Shelly's internal PKI is to the
  /// phone).
  final bool https;
  String cert;
  HttpServer? _tls;

  /// The protection trips right after switching on (output false again,
  /// `errors` set): Gen2+ only.
  bool tripsAfterOn = false;

  /// Per request, in order; afterwards [Fault.none].
  final List<Fault> faults = [];

  /// The wait of [Fault.slow].
  Duration slow = const Duration(milliseconds: 300);

  /// Every request: method, path and query.
  final List<Uri> requests = [];

  /// Every relay command that reached the plug (after the login).
  final List<String> commands = [];

  /// Failed logins since the last success (the docs: 429 after 10).
  int failedLogins = 0;

  /// Gen2: the nonces handed out.
  final Set<String> _nonces = {};

  /// Timer start (Unix seconds) while a timer runs.
  int? _timerStartedAt;

  late final HttpServer _server;
  final _rnd = Random(7);
  final _hanging = <HttpRequest>[];

  NepShelly(
      {this.gen = 2,
      this.password,
      this.output = false,
      this.protection,
      this.autoOffSeconds,
      this.hasSwitch = true,
      this.extraFields = false,
      this.https = false,
      this.cert = 'self'});

  int get port => _server.port;
  String get id => switch (gen) {
        1 => 'shellyplug-s-C8C9A3000001',
        2 => 'shellyplusplugs-c8c9a3000002',
        3 => 'shellyplugsg3-c8c9a3000003',
        _ => 'shellyplugpmg4-c8c9a3000004',
      };

  Future<NepShelly> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    if (!https) {
      _server.listen(_handle);
      return this;
    }
    await _startTls();
    // "The plain HTTP listener on port 80 continues to operate" but "will
    // redirect all requests to HTTPS" (status not documented: 301 here).
    _server.listen((r) async {
      requests.add(r.uri);
      r.response
        ..statusCode = 301
        ..headers.set(HttpHeaders.locationHeader,
            'https://127.0.0.1:${_tls!.port}${r.uri}');
      await r.response.close();
    });
    return this;
  }

  /// HTTPS port.
  int get tlsPort => _tls!.port;

  /// A new certificate on the same address (a new plug, or another
  /// device that took over the address).
  Future<void> swapCert(String name) async {
    final port = _tls!.port;
    await _tls!.close(force: true);
    cert = name;
    await _startTls(port);
  }

  Future<void> _startTls([int port = 0]) async {
    const dir = 'test/fixtures/devices/homewizard_v2';
    final ctx = SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('$dir/$cert.crt.pem')
      ..usePrivateKey('$dir/$cert.key.pem');
    _tls = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, port, ctx);
    _tls!.listen(_handle);
  }

  Future<void> close() async {
    for (final r in _hanging) {
      try {
        (await r.response.detachSocket()).destroy();
      } catch (_) {}
    }
    await _server.close(force: true);
    await _tls?.close(force: true);
  }

  /// What a power cut or reboot leaves: the relay as `initial_state` /
  /// `default_state` "off" (the default this fake takes), no timer.
  void reboot() {
    output = false;
    _timerStartedAt = null;
    _nonces.clear();
  }

  static int _nowS() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<void> _handle(HttpRequest r) async {
    requests.add(r.uri);
    final fault = faults.isEmpty ? Fault.none : faults.removeAt(0);
    if (fault == Fault.hang) {
      _hanging.add(r);
      return;
    }
    if (fault == Fault.slow) await Future<void>.delayed(slow);
    if (fault == Fault.dropBefore) return _drop(r);
    if (fault == Fault.reboot) {
      reboot();
      return _drop(r);
    }
    if (fault == Fault.http500) {
      r.response.statusCode = 500;
      return r.response.close();
    }
    if (fault == Fault.malformed) {
      r.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write('{"was_on": tru');
      return r.response.close();
    }
    final (status, body, extraHeaders) = _answer(r);
    if (fault == Fault.dropAfter) return _drop(r);
    r.response.statusCode = status;
    extraHeaders.forEach(r.response.headers.set);
    if (body != null) {
      r.response.headers.contentType = ContentType.json;
      r.response.write(body is String ? body : jsonEncode(body));
    }
    await r.response.close();
  }

  Future<void> _drop(HttpRequest r) async {
    (await r.response.detachSocket()).destroy();
  }

  (int, Object?, Map<String, String>) _answer(HttpRequest r) {
    final path = r.uri.path;
    if (path == '/shelly') return (200, _shellyInfo(), const {});
    if (gen == 1) return _gen1(r);
    return _gen2(r);
  }

  Map<String, Object?> _shellyInfo() => gen == 1
      // Gen1 "/shelly": type, mac, auth, fw (plus longid, discoverable).
      ? {
          'type': 'SHPLG-S',
          'mac': 'C8C9A3000001',
          'auth': password != null,
          'fw': '20230913-114008/v1.14.0-gcb84623',
          'longid': 1,
          'discoverable': true,
        }
      // Gen2+ "/shelly" = Shelly.GetDeviceInfo.
      : {
          'name': null,
          'id': id,
          'mac': id.split('-').last.toUpperCase(),
          'slot': 0,
          'model': switch (gen) {
            2 => 'SNPL-00112EU',
            3 => 'S3PL-00112EU',
            _ => 'S4PL-00116EU',
          },
          'gen': gen,
          'fw_id': '20241011-114455/1.4.4-g6d2a586',
          'ver': '1.4.4',
          'app': 'PlugS',
          'auth_en': password != null,
          'auth_domain': password == null ? null : id,
          if (extraFields) 'matter': true,
        };

  // ---- Gen1 -------------------------------------------------------------

  (int, Object?, Map<String, String>) _gen1(HttpRequest r) {
    if (password != null) {
      final h = r.headers.value(HttpHeaders.authorizationHeader);
      final want = 'Basic ${base64.encode(utf8.encode('admin:$password'))}';
      if (h != want) {
        failedLogins++;
        return (401, null,
            {HttpHeaders.wwwAuthenticateHeader: 'Basic realm="$id"'});
      }
      failedLogins = 0;
    }
    if (r.uri.path != '/relay/0') return (404, 'Not Found', const {});
    final turn = r.uri.queryParameters['turn'];
    if (turn != null) {
      commands.add('turn=$turn'
          '${r.uri.queryParameters.containsKey('timer') ? '&timer' : ''}');
      final on = switch (turn) {
        'on' => true,
        'off' => false,
        'toggle' => !output,
        _ => null,
      };
      if (on == null) return (400, 'Bad turn!', const {});
      if (on && protection != null) {
        output = false;
      } else {
        final was = output;
        output = on;
        if (on && !was && autoOffSeconds != null) _timerStartedAt = _nowS();
        if (!on) _timerStartedAt = null;
      }
    }
    final timer = output && _timerStartedAt != null && autoOffSeconds != null;
    final started = _timerStartedAt ?? 0;
    return (
      200,
      {
        'ison': output,
        'has_timer': timer,
        'timer_started': timer ? started : 0,
        'timer_duration': timer ? autoOffSeconds : 0,
        'timer_remaining':
            timer ? max(0, started + autoOffSeconds! - _nowS()) : 0,
        'overpower': protection == 'overpower',
        'source': 'http',
      },
      const {}
    );
  }

  // ---- Gen2+ ------------------------------------------------------------

  (int, Object?, Map<String, String>) _gen2(HttpRequest r) {
    if (password != null) {
      final denied = _digestDenied(r);
      if (denied != null) return denied;
    }
    final method = r.uri.path.startsWith('/rpc/') ? r.uri.path.substring(5) : '';
    if (!hasSwitch && method.startsWith('Switch.')) {
      return (404, 'No handler for $method', const {});
    }
    final q = r.uri.queryParameters;
    switch (method) {
      case 'Switch.Set':
      case 'Switch.Toggle':
        if (q['id'] != '0') {
          return (500, {'code': -105, 'message': 'Bad id=${q['id']}'}, const {});
        }
        final bool on;
        if (method == 'Switch.Toggle') {
          on = !output;
          commands.add('toggle');
        } else {
          final v = q['on'];
          if (v != 'true' && v != 'false') {
            return (500, {'code': -103, 'message': 'Missing required argument \'on\'!'}, const {});
          }
          on = v == 'true';
          commands.add('on=$v${q.containsKey('toggle_after') ? '&toggle_after' : ''}');
        }
        if (on && protection != null) {
          return (
            500,
            {'code': -109, 'message': 'Precondition failed: ${protection!} condition present!'},
            const {}
          );
        }
        final was = output;
        output = on;
        if (on && !was && autoOffSeconds != null) _timerStartedAt = _nowS();
        if (!on) _timerStartedAt = null;
        if (on && tripsAfterOn) {
          output = false;
          protection = 'overtemp';
        }
        return (200, {'was_on': was}, const {});
      case 'Switch.GetStatus':
        final timer = output && _timerStartedAt != null && autoOffSeconds != null;
        return (
          200,
          {
            'id': 0,
            'source': 'http',
            'output': output,
            if (timer) 'timer_started_at': _timerStartedAt! + 0.0,
            if (timer) 'timer_duration': autoOffSeconds! + 0.0,
            'apower': output ? 1830.4 : 0.0,
            'voltage': 231.2,
            'current': output ? 7.9 : 0.0,
            'aenergy': {'total': 1234.5, 'by_minute': [0.0, 0.0, 0.0], 'minute_ts': _nowS()},
            'temperature': {'tC': 36.1, 'tF': 97.0},
            if (protection != null) 'errors': [protection],
            if (extraFields) 'ret_aenergy': {'total': 0.0},
          },
          const {}
        );
      default:
        return (404, 'No handler for $method', const {});
    }
  }

  /// Null when the digest login holds; else the answer (401 with a new
  /// challenge, or 429 after more than 10 failed logins).
  (int, Object?, Map<String, String>)? _digestDenied(HttpRequest r) {
    final h = r.headers.value(HttpHeaders.authorizationHeader);
    if (failedLogins >= 10) return (429, null, const {});
    if (h != null) {
      final p = _params(h);
      final nonce = p['nonce'];
      final target = r.uri.hasQuery ? '${r.uri.path}?${r.uri.query}' : r.uri.path;
      String sha(String s) => const DartSha256()
          .hashSync(utf8.encode(s))
          .bytes
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      final ok = p['username'] == 'admin' &&
          p['realm'] == id &&
          nonce != null &&
          _nonces.contains(nonce) &&
          p['uri'] == target &&
          p['algorithm'] == 'SHA-256' &&
          p['qop'] == 'auth' &&
          p['response'] ==
              sha('${sha('admin:$id:$password')}:$nonce:${p['nc']}:'
                  '${p['cnonce']}:auth:${sha('GET:$target')}');
      if (ok) {
        failedLogins = 0;
        return null;
      }
      failedLogins++;
    }
    final nonce = List.generate(16, (_) => _rnd.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    _nonces.add(nonce);
    return (
      401,
      null,
      {
        HttpHeaders.wwwAuthenticateHeader:
            'Digest qop="auth", realm="$id", nonce="$nonce", algorithm=SHA-256'
      }
    );
  }

  static Map<String, String> _params(String h) => {
        for (final m in RegExp(r'(\w+)=(?:"([^"]*)"|([^,\s]*))')
            .allMatches(h.substring(h.indexOf(' ') + 1)))
          m.group(1)!: m.group(2) ?? m.group(3)!,
      };
}
