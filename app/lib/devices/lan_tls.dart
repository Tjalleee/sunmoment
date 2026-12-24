// KOPPEL-H2 (21 December 2026): HTTPS to a device in the home network
// that shows its own, self-made certificate (SunStrong PVS5/PVS6, the
// Bosch/Buderus/IVT K 40 RF gateway). Their makers document HTTPS with
// that certificate and use `curl -k` / `--insecure` in their examples
// (internal notes §1,
// G-warmte-apparaten-hems.md §1). No CA can vouch for such a
// certificate, so the app pins it instead: the SHA-256 of the
// certificate the device showed at the first good read is kept with the
// device's key in the secure storage (device_secrets.dart), and from then
// on a certificate with another fingerprint is refused during the
// handshake, before a byte of HTTP is sent (the password or token never
// goes to another device that took over the address).
//
// Guards, as device_reader.dart: only home-network addresses
// (isPrivateHost; a `.local` name through lanAddress), never a proxy, no
// redirects, at most kMaxAnswerBytes. Only GET, plus the one POST the
// Bosch docs prescribe to create a token (/auth/token, form fields).
//
// iPhone and iPad: product decision "Versleuteling op iOS" (docs/
// besluiten.md): HTTPS only through iOS itself (URLSession), never dart:io
// TLS. There is no native path for a self-made certificate yet, so these
// brands are not offered on iOS (DeviceBrand.offered) and this file
// refuses to run there.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'device_reader.dart';
import 'lan_hash.dart';

/// Tests only: run as on iOS (where this file refuses).
@visibleForTesting
bool debugLanTlsIos = false;

/// The device showed a certificate other than the pinned one.
class LanCertChangedException extends DeviceException {
  const LanCertChangedException()
      : super(DeviceFault.unknownAnswer, 'certificate');
}

/// The certificate's fingerprint: SHA-256 of its DER bytes, as hex.
String lanCertPin(List<int> der) => [
      for (final b in lanSha256(der)) b.toRadixString(16).padLeft(2, '0')
    ].join();

/// What is kept for a pinned device: the key the reader needs (a password
/// or token) and, after the first good read, the certificate's pin.
typedef LanPinnedSecret = ({String key, String? pin});

/// The stored form of [key] and [pin].
String lanPinnedToSecret(String key, [String? pin]) =>
    jsonEncode({'k': key, 'pin': ?pin});

/// The key and pin in [secret]; null when it is not one.
LanPinnedSecret? lanPinnedFromSecret(String? secret) {
  if (secret == null) return null;
  try {
    final m = jsonDecode(secret);
    if (m is Map && m['k'] is String && (m['k'] as String).isNotEmpty) {
      final pin = m['pin'];
      return (key: m['k'] as String, pin: pin is String ? pin : null);
    }
  } on FormatException {
    return null;
  }
  return null;
}

/// One answer: the status, the body as JSON (null when it is not JSON),
/// the `Set-Cookie` values, the pin of the certificate the device
/// showed, and the WWW-Authenticate challenge of a 401 (a Shelly's
/// digest login, smart_plug.dart).
typedef LanTlsAnswer = ({
  int status,
  Object? json,
  List<String> cookies,
  String pin,
  String? authenticate,
});

/// One HTTPS request to [host]:[port][path]?[query]. [pin]: the certificate must
/// have this fingerprint (null: the first contact, any certificate, its
/// pin comes back in the answer). [form]: the Bosch token request only
/// (a POST to /auth/token); anything else is a GET.
Future<LanTlsAnswer> lanTlsRequest(
  String host,
  int port,
  String path, {
  String? query,
  Map<String, String>? headers,
  Map<String, String>? form,
  String? pin,
  Duration timeout = kReadTimeout,
}) async {
  if (Platform.isIOS || debugLanTlsIos) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'ios');
  }
  if (!isPrivateHost(host)) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  if (form != null && path != '/auth/token') {
    throw ArgumentError.value(path, 'path', 'only the token request posts');
  }
  // The query as the docs write it (`/auth?login`, no `=`).
  final base = lanUri('https', host, port, path);
  final uri = query == null ? base : base.replace(query: query);
  String? seen;
  var changed = false;
  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'SunMoment'
    ..connectionFactory = (u, proxyHost, proxyPort) async {
      if (proxyHost != null || !isPrivateHost(u.host)) {
        throw const DeviceException(DeviceFault.notPrivate);
      }
      // A `.local` name only to a home address (R13B), as every reader.
      final task = await Socket.startConnect(await lanAddress(u.host), u.port);
      Future<Socket> secure() async {
        final raw = await task.socket;
        try {
          // No trusted roots: every certificate comes to onBadCertificate.
          // Only the pinned one passes; for any other the handshake fails,
          // before a byte of HTTP leaves the phone.
          return await SecureSocket.secure(raw,
              context: SecurityContext(withTrustedRoots: false),
              onBadCertificate: (cert) {
            final got = lanCertPin(cert.der);
            seen = got;
            if (pin != null && got != pin) {
              changed = true;
              return false;
            }
            return true;
          });
        } catch (_) {
          raw.destroy();
          rethrow;
        }
      }

      return ConnectionTask.fromSocket(secure(), task.cancel);
    };
  try {
    return await () async {
      final rq = form != null
          ? await client.postUrl(uri)
          : await client.getUrl(uri);
      rq.followRedirects = false;
      headers?.forEach(rq.headers.set);
      if (form != null) {
        rq.headers.contentType =
            ContentType('application', 'x-www-form-urlencoded');
        rq.write(Uri(queryParameters: form).query);
      }
      final rs = await rq.close();
      final bytes = <int>[];
      await for (final chunk in rs) {
        bytes.addAll(chunk);
        if (bytes.length > kMaxAnswerBytes) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
        }
      }
      final got = seen;
      if (got == null) throw const LanCertChangedException();
      Object? json;
      try {
        json = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        json = null;
      }
      return (
        status: rs.statusCode,
        json: json,
        cookies: rs.headers[HttpHeaders.setCookieHeader] ?? const <String>[],
        pin: got,
        authenticate: rs.headers[HttpHeaders.wwwAuthenticateHeader]?.first,
      );
    }()
        .timeout(timeout);
  } on DeviceException {
    rethrow;
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on HandshakeException {
    if (changed) throw const LanCertChangedException();
    throw const DeviceException(DeviceFault.unknownAnswer, 'tls');
  } on SocketException catch (e) {
    throw socketFault(e);
  } on HttpException catch (e) {
    throw DeviceException(DeviceFault.unknownAnswer, e.message);
  } finally {
    client.close(force: true);
  }
}
