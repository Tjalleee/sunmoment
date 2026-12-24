// KOPPEL-CLOUD (21 December 2026, internal notes
// J-cloud-sleutels.md §2–4, internal notes): the one way a
// device reader reaches the INTERNET. Every other reader talks only to the
// home network (device_reader.dart isPrivateHost / lanAddress).
//
// A cloud route with the user's own key, test builds only
// (kDeviceLinkForAll stays false): the user makes a key in their own
// account at the maker, pastes it, and this phone reads the maker's
// official API with it. No server of ours in between; the key stays in
// the phone's secure storage (device_secrets.dart), never in a log.
//
// Guards, all here so the network tests can pin them:
//  * HTTPS only, to exactly the hosts in [kCloudHosts]; no other port, no
//    user info, no redirect (netLogged turns redirects off).
//  * The system's own TLS: osHttpClient() (iOS URLSession, Android
//    HttpURLConnection); no custom certificate, no pinning, no override.
//  * Every request is in "Wat deed de app online?" (NetService.deviceCloud).
//  * Only GET, and POST only to the two read calls the Fox ESS Open API
//    prescribes ([kCloudPostPaths]) and to Tibber's token endpoint
//    ([kTibberTokenPath]: the OAuth login and its refresh); nothing that
//    writes a setting.
//
// EIGEN-PRIJS (21 December 2026): the user's own Tibber price through
// Tibber's Data API with their own Tibber account (data/tibber_prices.dart),
// the same guards: a cloud route with the user's own account, test builds
// only.
//  * At most one fetch per [CloudThrottle] interval per key and device.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate, HttpException, SocketException, TlsException;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/live_reading.dart';
import '../data/net_log.dart';
import '../data/os_http.dart' show appUserAgent, osHttpClient;
import 'device_config.dart';
import 'device_reader.dart';
import 'lan_hash.dart';

/// Fox ESS Open API, worldwide (J §4: "Request domain：
/// https://www.foxesscloud.com/").
const kFoxEssHostEu = 'www.foxesscloud.com';

/// Fox ESS Open API, United States (J §4: the official Python example).
const kFoxEssHostUs = 'portal.foxesscloud.us';

/// SENEC.Connect (J §3: Azure API Management).
const kSenecHost = 'apim-eds-gwc-prod.azure-api.net';

/// Victron VRM API v2 (J §2: server https://vrmapi.victronenergy.com/v2).
const kVictronVrmHost = 'vrmapi.victronenergy.com';

/// Tibber's login and token server (https://data-api.tibber.com/docs/auth/:
/// "GET https://thewall.tibber.com/connect/authorize", "POST
/// https://thewall.tibber.com/connect/token"). The phone itself only POSTs
/// to the token endpoint; the login page opens in the browser.
const kTibberAuthHost = 'thewall.tibber.com';

/// Tibber Data API (its OpenAPI: server https://data-api.tibber.com/).
const kTibberApiHost = 'data-api.tibber.com';

/// The token endpoint, the only path a POST to [kTibberAuthHost] may go to.
const kTibberTokenPath = '/connect/token';

/// The explicit allowlist: the only internet hosts a device reader (and
/// the own Tibber price) may reach. Adding one is a new data flow (Data safety form, App Privacy
/// label, "Wat deed de app online?"): see invalshoeken_groep_s_test.dart.
const kCloudHosts = <String>{
  kFoxEssHostEu,
  kFoxEssHostUs,
  kSenecHost,
  kVictronVrmHost,
  kTibberAuthHost,
  kTibberApiHost,
};

/// The only paths a POST may go to: the Fox ESS Open API's read calls
/// (J §4); both only read.
const kCloudPostPaths = <String>{
  '/op/v0/device/list',
  '/op/v0/device/real/query',
};

/// The protocols read via the maker's server on the internet, not in the
/// home network.
bool deviceProtocolCloud(DeviceProtocol? p) => const {
      DeviceProtocol.foxEssCloud,
      DeviceProtocol.senecConnect,
      DeviceProtocol.victronVrm,
    }.contains(p);

/// Whether [host] is on [kCloudHosts] (exactly; no sub- or look-alike
/// domains).
bool isCloudHost(String host) => kCloudHosts.contains(host);

/// https://[host][path]; throws [DeviceException] for a host that is not
/// on the allowlist.
Uri cloudUri(String host, String path, [Map<String, String>? query]) {
  if (!isCloudHost(host)) throw const DeviceException(DeviceFault.notPrivate);
  return Uri(
      scheme: 'https',
      host: host,
      path: path,
      queryParameters: query == null || query.isEmpty ? null : query);
}

/// Tests put a fake client here (package:http/testing.dart MockClient).
@visibleForTesting
http.Client Function()? debugCloudClient;

/// One answer: the status, the JSON (null when not JSON) and the headers
/// (lower case names).
typedef CloudAnswer = ({int status, Object? json, Map<String, String> headers});

/// Sends one request to the maker's server. Throws [DeviceException]:
/// [DeviceFault.notPrivate] for anything outside the guards above (nothing
/// is sent), [DeviceFault.unreachable] for no answer.
Future<CloudAnswer> cloudRequest(
  Uri uri, {
  String method = 'GET',
  Map<String, String>? headers,
  Object? jsonBody,
  Map<String, String>? formBody,
  Duration timeout = kCloudTimeout,
  NetService service = NetService.deviceCloud,
  NetSent sent = NetSent.deviceKey,
}) async {
  if (uri.scheme != 'https' ||
      !isCloudHost(uri.host) ||
      (uri.hasPort && uri.port != 443) ||
      uri.userInfo.isNotEmpty) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  if (method != 'GET' &&
      !(method == 'POST' &&
          (uri.host == kFoxEssHostEu || uri.host == kFoxEssHostUs) &&
          kCloudPostPaths.contains(uri.path)) &&
      !(method == 'POST' &&
          uri.host == kTibberAuthHost &&
          uri.path == kTibberTokenPath)) {
    throw const DeviceException(DeviceFault.notPrivate, 'method');
  }
  // Tibber's login server only takes the token call; the Data API only
  // GET (both read only).
  if (uri.host == kTibberAuthHost && uri.path != kTibberTokenPath) {
    throw const DeviceException(DeviceFault.notPrivate, 'path');
  }
  final client =
      netLogged((debugCloudClient ?? osHttpClient)(), service, sent);
  try {
    final res = await sendWithTimeout(client, method, uri,
        headers: {
          'Accept': 'application/json',
          // Fox ESS: "If you use script calling, be sure to modify your
          // User-Agent." (J §4).
          'User-Agent': appUserAgent,
          if (jsonBody != null) 'Content-Type': 'application/json',
          if (formBody != null)
            'Content-Type': 'application/x-www-form-urlencoded',
          ...?headers,
        },
        body: formBody != null
            ? Uri(queryParameters: formBody).query
            : jsonBody == null
                ? null
                : jsonEncode(jsonBody),
        timeout: timeout);
    // Group AM: a byte order mark before the JSON is not part of it.
    final json = lanJsonOf(res.bodyBytes);
    return (status: res.statusCode, json: json, headers: res.headers);
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on http.ClientException {
    // Never the message: it may hold the address with a query.
    throw const DeviceException(DeviceFault.unreachable, 'client');
  } on SocketException {
    throw const DeviceException(DeviceFault.unreachable, 'socket');
  } on TlsException {
    // Group AM (round 7): a secure connection that could not be made (a
    // Wi-Fi login page in between, the phone's clock far off) is the
    // server not reached, not "an answer the app does not know", which
    // asked whether the brand was right.
    throw const DeviceException(DeviceFault.unreachable, 'tls');
  } finally {
    client.close();
  }
}

/// A cloud request takes longer than one in the home wifi.
const kCloudTimeout = Duration(seconds: 15);

/// Fox ESS: "1440 interface calls per day … per inverter" (J §4), so once a
/// minute at most; Victron VRM and SENEC.Connect the same (the brief: at
/// most every 60 s).
const kCloudEvery = Duration(seconds: 60);

/// The longest a "come back later" (HTTP 429 Retry-After) is honoured.
const kCloudMaxBackOff = Duration(minutes: 15);

/// A fault that asks to wait ([CloudThrottle] honours it).
class CloudBusyException extends DeviceException {
  final Duration wait;
  const CloudBusyException(this.wait)
      : super(DeviceFault.unreachable, 'busy');
}

/// [h]'s Retry-After (null: none or not readable). Verbeteringen B20:
/// delta-seconds or an HTTP-date (RFC 9110 §10.2.3), the latter as the
/// time left from now (never below zero).
Duration? retryAfter(Map<String, String> h) {
  final raw = (h['retry-after'] ?? '').trim();
  if (raw.isEmpty) return null;
  final s = int.tryParse(raw);
  if (s != null) return s < 0 ? null : Duration(seconds: s);
  try {
    final d = HttpDate.parse(raw).difference(clock.now().toUtc());
    return d.isNegative ? Duration.zero : d;
  } on FormatException {
    return null;
  } on HttpException {
    return null;
  }
}

/// KOPPEL-CLOUD: the live service asks every 10 s and makes a new reader
/// each round (readerFor); this keeps the maker's limits per key and
/// device, in memory only: within [kCloudEvery] of the last fetch the
/// last answer (with its own time) or its fault comes back, and nothing is
/// sent.
class CloudThrottle {
  CloudThrottle._();

  static final Map<String, _Slot> _slots = {};

  /// The slot name for one key and device: never the key itself, only
  /// its MD5 (in memory, never stored).
  static String keyOf(String brand, String host, String? site, String key) =>
      '$brand|$host|${site ?? ''}|${_hex(lanMd5(utf8.encode(key)))}';

  /// Verbeteringen B19: the link screen's Test ([inDeviceTest], or
  /// [retryFault]) asks again after a fault that is at least
  /// [kCloudRetryFaultAfter] old (the user may just have fixed it); a
  /// "come back later" (429) and the once-a-minute rule for readings stay.
  static Future<LiveReading> run(
      String slot, Future<LiveReading> Function() fetch,
      {Duration every = kCloudEvery, bool? retryFault}) async {
    final now = clock.now().toUtc();
    var s = _slots[slot];
    // Group T (round 4): a slot further ahead than any wait it can hold:
    // the phone's clock was set back since. Asked again now, instead of
    // the last answer (with its old time) until the clock catches up.
    if (s != null &&
        s.pending == null &&
        s.notBefore.difference(now) > kCloudMaxBackOff + every) {
      _slots.remove(slot);
      s = null;
    }
    final retry = (retryFault ?? inDeviceTest) &&
        s != null &&
        s.pending == null &&
        s.reading == null &&
        s.fault != null &&
        s.fault is! CloudBusyException &&
        !now.isBefore(s.startedAt.add(kCloudRetryFaultAfter));
    if (s != null && now.isBefore(s.notBefore) && !retry) {
      if (s.pending case final p?) return p;
      if (s.reading case final r?) return r;
      throw s.fault ?? const DeviceException(DeviceFault.unreachable, 'wait');
    }
    final next = _Slot(now.add(every), now);
    final f = fetch();
    next.pending = f;
    _slots[slot] = next;
    try {
      final r = await f;
      next.reading = r;
      return r;
    } on CloudBusyException catch (e) {
      final w = e.wait > kCloudMaxBackOff ? kCloudMaxBackOff : e.wait;
      if (w > every) next.notBefore = now.add(w);
      next.fault = e;
      rethrow;
    } on DeviceException catch (e) {
      next.fault = e;
      rethrow;
    } catch (e) {
      // Not ours to keep: the next round may try again.
      _slots.remove(slot);
      rethrow;
    } finally {
      next.pending = null;
    }
  }

  /// Tests start every case clean.
  @visibleForTesting
  static void reset() => _slots.clear();
}

/// Verbeteringen B19: the least time between two tries after a fault.
const kCloudRetryFaultAfter = Duration(seconds: 10);

class _Slot {
  DateTime notBefore;
  final DateTime startedAt;
  Future<LiveReading>? pending;
  LiveReading? reading;
  DeviceException? fault;
  _Slot(this.notBefore, this.startedAt);
}

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
