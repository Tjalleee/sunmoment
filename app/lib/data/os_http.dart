import 'dart:async';
import 'dart:io' show IOException;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../sync/crypto.dart' show useAndroidSystemCrypto;

/// The HTTP client for every request the app makes itself.
///
/// On iPhone and iPad: [AppleHttpClient], so the request (and its HTTPS)
/// is done by iOS itself (URLSession). Product decision of 13 November 2026:
/// on iOS the app only uses the encryption of the system; Dart's own
/// client brings its own TLS. Elsewhere: the usual client of package:http.
///
/// On Android (product decision of 14 December 2026) the same: the request
/// goes over the same channel to HttpURLConnection
/// (app/packages/sunmoment_os, OsHttp.kt), so HTTPS is Android's own.
http.Client osHttpClient() => switch (defaultTargetPlatform) {
      TargetPlatform.iOS => AppleHttpClient(),
      TargetPlatform.android when useAndroidSystemCrypto => AppleHttpClient(),
      _ => http.Client(),
    };

/// R12 #18: the User-Agent of every request the app makes itself: the
/// platform it really runs on (it said "Android" on iOS too, and on every
/// other platform, such as a desktop test build).
String get appUserAgent => 'SunMoment (${switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.android => 'Android',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    }} app)';

/// The largest answer the native client reads (Review R2): the largest of
/// netMaxBytes (net_log.dart), so no service is cut short.
const nativeMaxBytes = 4 << 20;

/// One request through URLSession (ios/Runner/AppDelegate.swift, `OsHttp`)
/// or HttpURLConnection (OsHttp.kt): no cookies, no cache on the phone,
/// gzip undone natively. The whole answer comes at once.
///
/// Review R1 (16 Dec 2026): the request's own redirect rule goes along
/// ("follow", "maxRedirects"). Both platforms follow a redirect only when
/// it is on, only for GET and HEAD, and only to the same https origin;
/// otherwise the 3xx is the answer. netLogged turns it off for every
/// request, so a write token never follows a redirect anywhere.
///
/// Review R2: "maxBytes" bounds the answer while it is read natively (after
/// gzip); past it the task is stopped and this throws "answer too big".
class AppleHttpClient extends http.BaseClient {
  static const channel = MethodChannel('app.sunmoment/http');
  static int _next = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      sendWithLimit(request, nativeMaxBytes);

  /// [send] with the answer bounded to [maxBytes] (at most
  /// [nativeMaxBytes]) while it is read.
  Future<http.StreamedResponse> sendWithLimit(
      http.BaseRequest request, int maxBytes) async {
    final body = await request.finalize().toBytes();
    final id = ++_next;
    // A time-out (getWithTimeout) aborts the request: iOS then cancels
    // its URLSession task too, so it no longer runs on to its own 60 s
    // (data, battery) or reaches the server after the log said
    // "time-out".
    if (request is http.Abortable) {
      unawaited(request.abortTrigger?.whenComplete(() {
        channel.invokeMethod<void>('cancel', {'id': id}).catchError((_) {});
      }));
    }
    final Map<Object?, Object?>? res;
    try {
      res = await channel.invokeMapMethod<Object?, Object?>('send', {
        'id': id,
        'url': request.url.toString(),
        'method': request.method,
        'headers': request.headers,
        'body': ?(body.isEmpty ? null : body),
        'follow': request.followRedirects,
        'maxRedirects': request.maxRedirects,
        'maxBytes': maxBytes.clamp(1, nativeMaxBytes),
      });
    } on PlatformException catch (e) {
      if (e.code == 'tooLarge') {
        throw http.ClientException('answer too big', request.url);
      }
      // No network, no answer, a refused certificate: as with the Dart
      // client, a ClientException (the message stays on the phone).
      throw http.ClientException(e.message ?? e.code, request.url);
    }
    final status = res?['status'];
    if (res == null || status is! int) {
      throw http.ClientException('no answer', request.url);
    }
    final bytes = res['body'];
    final data = bytes is Uint8List ? bytes : Uint8List(0);
    final headers = <String, String>{};
    final raw = res['headers'];
    if (raw is Map) {
      for (final e in raw.entries) {
        headers['${e.key}'.toLowerCase()] = '${e.value}';
      }
    }
    // iOS has already undone gzip: the length and the encoding of the
    // packed answer no longer say anything about [data].
    if (headers.remove('content-encoding') != null) {
      headers.remove('content-length');
    }
    return http.StreamedResponse(Stream.value(data), status,
        contentLength: data.length, request: request, headers: headers);
  }
}

/// Whether a forecast fetch failed for lack of a working connection
/// (dart:io socket/TLS errors, the http client's own failure, a
/// time-out), as against a source that answered with something unusable.
bool isNetworkFailure(Object e) =>
    e is IOException || e is http.ClientException || e is TimeoutException;

/// Fix 24.5.1: a Wi-Fi network with a login page (captive portal) answers
/// in its own name: status 511, or 200 with a web page where the app asks
/// for data. That is no connection, not a source with nothing new, so it
/// throws a [http.ClientException] ([isNetworkFailure]). None of the
/// app's sources sends HTML; XML (some price sources) is not taken for it.
void throwIfCaptivePortal(http.BaseResponse res, Uri url) {
  if (isCaptivePortalAnswer(res)) {
    throw http.ClientException('captive portal', url);
  }
}

/// Whether [res] is a login page's answer ([throwIfCaptivePortal]): status
/// 511, or 200 with a web page.
bool isCaptivePortalAnswer(http.BaseResponse res) {
  final type = res.headers['content-type']?.toLowerCase() ?? '';
  return res.statusCode == 511 ||
      (res.statusCode == 200 && type.trimLeft().startsWith('text/html'));
}
