// KOPPEL-3 (internal notes §10c): the HomeWizard P1
// meter over API v2 (HTTPS, port 443, with a token).
//
// [P] api-documentation.homewizard.com (read 14 Nov 2026):
//  - internal notes: POST /api/user, headers `Content-Type:
//    application/json` and `X-Api-Version: 2`, body {"name": "local/…"};
//    403 {"error": "user:creation-not-enabled"} until the button on the
//    meter is pressed; keep asking; after the press 30 s; then 200
//    {"token": …, "name": …}. A bad token: 401 {"error":
//    "user:unauthorized"}. Requests carry `Authorization: Bearer <token>`.
//  - internal notes: GET /api/measurement → `power_w`, the sum of the
//    phases, which are "negative when exporting" (+ = from the grid).
//  - certificate: homewizard_cert.dart.
//
// On iOS HTTPS goes through iOS itself (product decision, internal notes):
// ios/Runner/HomeWizardHttps.swift (URLSession) makes the request over the
// channel `app.sunmoment/homewizard` and checks the certificate natively
// against the same CA and name BEFORE sending; Dart checks it once more.
// TLS: the app connects itself (SecureSocket, no trusted roots at all),
// lets the handshake finish, and then checks the certificate the meter
// showed with checkHomeWizardP1Cert BEFORE anything else is sent. A
// certificate that fails is never accepted: the socket is closed and the
// token stays on the phone. Only private addresses; at most 64 KB; no
// redirects. The only POST is the token request the docs describe; the app
// never changes a setting.
library;

import 'package:clock/clock.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../device_secrets.dart';
import 'homewizard_cert.dart';

/// The user name the app asks for (docs: starts with `local/`).
const kHomeWizardUserName = 'local/sunmoment';

/// API v2 listens on HTTPS (internal notes: port 443).
const kHomeWizardV2Port = 443;

/// The certificate did not pass (homewizard_cert.dart).
class HomeWizardCertException extends DeviceException {
  const HomeWizardCertException()
      : super(DeviceFault.unknownAnswer, 'certificate');
}

/// Tests only: their own CA instead of HomeWizard's.
@visibleForTesting
Uint8List? debugHomeWizardCaDer;

/// Tests only: take the iOS path (the native channel) on this platform.
@visibleForTesting
bool debugHomeWizardUseIos = false;

const _iosChannel = MethodChannel('app.sunmoment/homewizard');

/// The iOS path: URLSession in HomeWizardHttps.swift, which refuses any
/// certificate that fails before it sends. The certificate it saw is
/// checked here again with the same Dart check as on Android.
Future<(int, Object?, String)> _iosRequest(String host, String path,
    {required int port,
    required bool createUser,
    String? token,
    String? serial,
    required Duration timeout,
    required DateTime Function() now}) async {
  // A `.local` name becomes a home-network address first (lanAddress).
  final address = await lanAddress(host);
  final Map<Object?, Object?>? answer;
  try {
    answer = await _iosChannel.invokeMapMethod<Object?, Object?>('request', {
      'host': address,
      'port': port,
      'path': path,
      'createUser': createUser && path == '/api/user',
      'token': ?token,
      'serial': ?serial,
      'timeoutMs': timeout.inMilliseconds.toDouble(),
    }).timeout(timeout + const Duration(seconds: 1));
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on PlatformException catch (e) {
    throw switch (e.code) {
      'cert' => const HomeWizardCertException(),
      'notPrivate' => const DeviceException(DeviceFault.notPrivate),
      'timeout' => const DeviceException(DeviceFault.unreachable, 'timeout'),
      'tooBig' => const DeviceException(DeviceFault.unknownAnswer, 'too big'),
      _ => const DeviceException(DeviceFault.unreachable, 'network'),
    };
  } on MissingPluginException {
    throw const DeviceException(DeviceFault.unknownAnswer, 'no channel');
  }
  final status = answer?['status'];
  final body = answer?['body'];
  final cert = answer?['cert'];
  if (status is! int || body is! Uint8List || cert is! Uint8List) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'answer');
  }
  if (body.length > kMaxAnswerBytes) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
  }
  final got = await checkHomeWizardP1Cert(cert,
      caDer: debugHomeWizardCaDer, now: now(), serial: serial);
  if (got == null || got != answer?['serial']) {
    throw const HomeWizardCertException();
  }
  Object? json;
  try {
    json = jsonDecode(utf8.decode(body));
  } on FormatException {
    json = null;
  }
  return (status, json, got);
}

/// One HTTPS request to the meter: a GET of [path], or, with
/// [createUser], the one POST the docs prescribe (/api/user with the app's
/// name; nothing else can be posted). Returns (status, JSON or null,
/// serial from the certificate).
Future<(int, Object?, String)> homeWizardV2Request(
  String host,
  String path, {
  int? port,
  bool createUser = false,
  String? token,
  String? serial,
  Duration timeout = kReadTimeout,
  DateTime Function()? now,
}) async {
  // Review 10 #9: the app's one clock (tests pin it with withClock).
  final clockNow = now ?? clock.now;
  if (!isPrivateHost(host)) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  // Product decision (internal notes, "Versleuteling op iOS"): on iPhone
  // and iPad HTTPS only through iOS itself (URLSession), never dart:io TLS.
  if (Platform.isIOS || debugHomeWizardUseIos) {
    return _iosRequest(host, path,
        port: port ?? kHomeWizardV2Port,
        createUser: createUser,
        token: token,
        serial: serial,
        timeout: timeout,
        now: clockNow);
  }
  final uri = lanUri('https', host, port ?? kHomeWizardV2Port, path);
  String? checked;
  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'SunMoment'
    ..connectionFactory = (u, proxyHost, proxyPort) async {
      if (proxyHost != null || !isPrivateHost(u.host)) {
        throw const DeviceException(DeviceFault.notPrivate);
      }
      // Review review (18 Dec 2026, area V): a `.local` name only to a home
      // address (R13B), as every other reader does through [lanAddress].
      final task = await Socket.startConnect(await lanAddress(u.host), u.port);
      Future<Socket> secure() async {
        final raw = await task.socket;
        try {
          final s = await SecureSocket.secure(raw,
              context: SecurityContext(withTrustedRoots: false),
              // Every certificate passes the handshake; the real check is
              // below, before a byte of HTTP leaves the phone.
              onBadCertificate: (_) => true);
          final cert = s.peerCertificate;
          final ok = cert == null
              ? null
              : await checkHomeWizardP1Cert(cert.der,
                  caDer: debugHomeWizardCaDer, now: clockNow(), serial: serial);
          if (ok == null) {
            s.destroy();
            throw const HomeWizardCertException();
          }
          checked = ok;
          return s;
        } catch (_) {
          raw.destroy();
          rethrow;
        }
      }

      return ConnectionTask.fromSocket(secure(), task.cancel);
    };
  try {
    return await () async {
      final rq = createUser && path == '/api/user'
          ? await client.postUrl(uri)
          : await client.getUrl(uri);
      rq.followRedirects = false;
      rq.headers.set('X-Api-Version', '2');
      if (token != null) rq.headers.set('Authorization', 'Bearer $token');
      if (createUser) {
        rq.headers.contentType = ContentType.json;
        rq.write(jsonEncode(const {'name': kHomeWizardUserName}));
      }
      final rs = await rq.close();
      final bytes = <int>[];
      await for (final chunk in rs) {
        bytes.addAll(chunk);
        if (bytes.length > kMaxAnswerBytes) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
        }
      }
      Object? json;
      try {
        json = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        json = null;
      }
      final got = checked;
      if (got == null) throw const HomeWizardCertException();
      return (rs.statusCode, json, got);
    }()
        .timeout(timeout);
  } on DeviceException {
    rethrow;
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on HandshakeException {
    throw const DeviceException(DeviceFault.unknownAnswer, 'tls');
  } on SocketException catch (e) {
    throw socketFault(e);
  } on HttpException catch (e) {
    throw DeviceException(DeviceFault.unknownAnswer, e.message);
  } finally {
    client.close(force: true);
  }
}

/// The outcome of one token request.
sealed class HomeWizardTokenStep {
  const HomeWizardTokenStep();
}

/// Not yet: the button has not been pressed.
class HomeWizardPressButton extends HomeWizardTokenStep {
  final String serial;
  const HomeWizardPressButton(this.serial);
}

class HomeWizardToken extends HomeWizardTokenStep {
  final String serial, token;
  const HomeWizardToken(this.serial, this.token);
}

/// One POST /api/user. Throws [DeviceException] for anything else than
/// "press the button" or a token.
Future<HomeWizardTokenStep> requestHomeWizardToken(String host,
    {int? port, Duration timeout = kReadTimeout}) async {
  final (status, json, serial) = await homeWizardV2Request(host, '/api/user',
      port: port,
      createUser: true,
      timeout: timeout);
  if (status == 403 &&
      json is Map &&
      json['error'] == 'user:creation-not-enabled') {
    return HomeWizardPressButton(serial);
  }
  final token = json is Map ? json['token'] : null;
  // docs: 32 characters, A-F and 0-9.
  if (status == 200 && token is String && RegExp(r'^[0-9A-Fa-f]{32}$').hasMatch(token)) {
    return HomeWizardToken(serial, token);
  }
  throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
}

class HomeWizardV2Reader implements DeviceReader {
  final String host;
  final int? port;

  /// The meter's serial: the certificate must carry it, and the token is
  /// stored under it.
  final String serial;
  final DeviceSecrets secrets;
  final DateTime Function() now;
  HomeWizardV2Reader(this.host,
      {required this.serial,
      this.port,
      this.secrets = const DeviceSecrets(),
      DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'HomeWizard';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final String? token;
    try {
      token = await secrets.read(serial);
    } on DeviceSecretsUnreadable catch (e) {
      // Masterplan P5: the store is locked or busy; the token may well be
      // there. Not "link again".
      throw DeviceException(DeviceFault.secretUnreadable, e.cause);
    }
    if (token == null) throw const DeviceException(DeviceFault.expired);
    final (status, json, _) = await homeWizardV2Request(
        host, '/api/measurement',
        port: port, token: token, serial: serial, timeout: timeout, now: now);
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.expired);
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /api/measurement.
  static LiveReading parse(Map json, DateTime atUtc) {
    final w = numOrNull(json['power_w']);
    if (w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'HomeWizard', gridW: w);
  }
}
