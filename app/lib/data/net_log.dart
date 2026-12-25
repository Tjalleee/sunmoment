import 'dart:async';

import 'package:http/http.dart' as http;

import 'json_store.dart';
import 'os_http.dart'
    show AppleHttpClient, isCaptivePortalAnswer, throwIfCaptivePortal;
import '../feedback/error_log.dart';
import '../core/place_clock.dart' show utcNow;

/// "Wat deed de app online?" (brainstorm-2-2026-11.md §4.4): every request
/// the app makes, as a short line on this phone: when, to which service,
/// what it sent in general terms, and how it went. Never the content, the
/// address or a coordinate; never sent anywhere (not even in a feedback
/// mail). The newest [netLogSize] are kept.
///
/// Every HTTP client in lib/ goes through [netLogged]; a test
/// (online_log_test.dart) fails when a file uses package:http without it.
const netLogKey = 'net_log_v1';

/// How many requests the list keeps (the newest).
const netLogSize = 50;

/// Verbeteringen E (E10): services read about once a minute (a device
/// through its maker's server, Home Connect, the own Tibber price) keep
/// at most this many lines each, so an hour with Today open does not push
/// every weather, price and sync line out of the list.
const netLogFrequentMax = 10;

/// The services [netLogFrequentMax] applies to.
const netLogFrequent = {
  NetService.deviceCloud,
  NetService.homeConnect,
  NetService.ownPrice,
};

/// Which service a request went to.
enum NetService {
  /// Our own weather files (DWD ICON; v3 also DMI, ECMWF and NOAA) at
  /// Bunny.net (data/world_weather.dart).
  weatherFiles('w'),

  /// Bright Sky (DWD stations and MOSMIX), Android only (data/brightsky.dart).
  brightSky('b'),

  /// Day-ahead price files at Bunny.net (data/day_prices.dart).
  prices('p'),

  /// Danish grid companies and their tariffs at Bunny.net
  /// (data/dk_grid_store.dart).
  gridTariff('g'),

  /// The household sync (sync/sync.dart): an encrypted block.
  household('h'),

  /// Masterplan R4: the signed list of withdrawn rule ids
  /// (data/rule_revocations.dart).
  ruleList('r'),

  /// KOPPEL-CLOUD (21 Dec 2026): a linked device read through its maker's
  /// own server with the user's own key (Fox ESS, SENEC.Connect, Victron
  /// VRM; devices/cloud_http.dart). Test builds only.
  deviceCloud('d'),
  /// WITGOED (21 Dec 2026): Home Connect, only in test versions with a
  /// client id (config.dart homeConnectOn; devices/home_connect.dart).
  homeConnect('c'),

  /// EIGEN-PRIJS (21 Dec 2026): the user's own dynamic price at Tibber,
  /// with their own Tibber account (login, token refresh, homes, prices;
  /// data/tibber_prices.dart via devices/cloud_http.dart). Test builds
  /// only.
  ownPrice('t'),

  /// K9 (advice step 5.9): the public list of linking brands turned off
  /// from afar, at Bunny.net (data/brand_revocations.dart). Only in a
  /// build with linking.
  brandList('m');

  final String code;
  const NetService(this.code);

  static NetService? fromCode(Object? c) {
    for (final s in values) {
      if (s.code == c) return s;
    }
    return null;
  }
}

/// What a request sent about the user, in general terms.
enum NetSent {
  /// A pack of 10 × 10 degrees around the town (never the place).
  bigArea('a'),

  /// The place rounded to 0.1 degree (Bright Sky).
  roundedPlace('r'),

  /// The price zone and the day.
  priceZone('z'),

  /// The chosen grid company.
  gridCompany('c'),

  /// Nothing about the user (a public list).
  nothing('n'),

  /// The household's number; the rest is encrypted on the phone.
  household('h'),

  /// KOPPEL-CLOUD: the user's own key for that maker's server; the
  /// answer is the readings of their own device.
  deviceKey('k'),
  /// WITGOED: the Home Connect key (token), and what the user set.
  homeConnect('e'),

  /// EIGEN-PRIJS: the user's own login at their supplier (Tibber); the
  /// answer is their own contract price.
  ownAccount('o');

  final String code;
  const NetSent(this.code);

  static NetSent? fromCode(Object? c) {
    for (final s in values) {
      if (s.code == c) return s;
    }
    return null;
  }
}

/// One request as kept.
class NetLogEntry {
  final DateTime timeUtc;
  final NetService service;
  final NetSent sent;

  /// The HTTP status, or null when no answer came (offline, timeout).
  final int? status;

  const NetLogEntry(
      {required this.timeUtc,
      required this.service,
      required this.sent,
      this.status});

  // 2xx, and 304 (nothing new). Other 3xx are not followed (see
  // NetLogClient.send), so the callers treat them as failed.
  bool get ok =>
      status != null &&
      ((status! >= 200 && status! < 300) || status == 304);

  Map<String, Object?> toJson() => {
        't': timeUtc.toUtc().millisecondsSinceEpoch ~/ 1000,
        's': service.code,
        'x': sent.code,
        if (status != null) 'c': status,
      };

  static NetLogEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = j['t'], s = NetService.fromCode(j['s']);
    final x = NetSent.fromCode(j['x']);
    if (t is! int || s == null || x == null) return null;
    final c = j['c'];
    return NetLogEntry(
        timeUtc: DateTime.fromMillisecondsSinceEpoch(t * 1000, isUtc: true),
        service: s,
        sent: x,
        status: c is int ? c : null);
  }
}

/// Cycle 3, group A, angle 3 (internal notes):
/// the most bytes one answer of [s] may have. Each is many times the
/// largest real file (a weather pack is up to ~180 kB, a price file a few
/// kB, a sync answer at most 8 blocks of 64 kB), so a broken or hostile
/// server (a CDN account taken over) cannot make the app read without end.
int netMaxBytes(NetService s) => switch (s) {
      NetService.weatherFiles => 4 << 20,
      NetService.brightSky => 4 << 20,
      NetService.prices => 512 << 10,
      NetService.gridTariff => 1 << 20,
      NetService.household => 4 << 20,
      NetService.ruleList => 64 << 10,
      // A Victron VRM diagnostics answer lists every value of an
      // installation (a few hundred records).
      NetService.deviceCloud => 1 << 20,
      NetService.homeConnect => 256 << 10,
      // A page of Tibber prices holds at most 48 hours (192 quarters).
      NetService.ownPrice => 512 << 10,
      // A list of brand keys is far smaller (brand_revocations.dart reads
      // at most 16 kB of it).
      NetService.brandList => 64 << 10,
    };

/// [inner], with every request it sends noted in the list ([NetLogEntry]).
/// An answer longer than [netMaxBytes] ends in an [http.ClientException].
/// Closing it closes [inner].
http.Client netLogged(http.Client inner, NetService service, NetSent sent) =>
    inner is NetLogClient && inner.service == service && inner.sent == sent
        ? inner
        : NetLogClient(inner, service, sent);

class NetLogClient extends http.BaseClient {
  final http.Client inner;
  final NetService service;
  final NetSent sent;
  NetLogClient(this.inner, this.service, this.sent);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final at = utcNow();
    // P032-0 (2026-11): every service here is on the internet, so HTTPS
    // only, and no redirect is followed (none of our files redirects; a
    // redirect to http:// from a broken or taken-over CDN would otherwise
    // go out in plain text). A 3xx comes back as an answer, which the
    // callers treat as "not OK" (304 Not Modified keeps working).
    if (request.url.scheme != 'https') {
      unawaited(
          addNetLog(NetLogEntry(timeUtc: at, service: service, sent: sent)));
      throw http.ClientException('not https', request.url);
    }
    request.followRedirects = false;
    final max = netMaxBytes(service);
    final http.StreamedResponse res;
    try {
      // Review R2: on the phone the native client stops reading at [max]
      // itself, so a too-big answer never sits whole in memory there.
      final i = inner;
      res = i is AppleHttpClient
          ? await i.sendWithLimit(request, max)
          : await i.send(request);
    } catch (_) {
      unawaited(
          addNetLog(NetLogEntry(timeUtc: at, service: service, sent: sent)));
      rethrow;
    }
    final said = res.contentLength;
    if (said != null && said > max) {
      // Refused, so not logged as a success: no usable answer came.
      unawaited(
          addNetLog(NetLogEntry(timeUtc: at, service: service, sent: sent)));
      unawaited(res.stream.listen(null).cancel());
      throw http.ClientException('answer too big', request.url);
    }
    // Logged once the answer is read: with its status when it ended well
    // (or the reader stopped early), without one when it broke off or
    // grew too big, so the list never says "Gelukt" for an answer the
    // app could not use.
    var logged = false;
    // Group AB (round 5): a Wi-Fi login page answers "200" with a web
    // page ([isCaptivePortalAnswer]); the app refuses it as no
    // connection, so the list does not say "Gelukt" for it either.
    final portal = isCaptivePortalAnswer(res);
    void log({required bool done}) {
      if (logged) return;
      logged = true;
      unawaited(addNetLog(NetLogEntry(
          timeUtc: at,
          service: service,
          sent: sent,
          status: done && !portal ? res.statusCode : null)));
    }

    return http.StreamedResponse(
        _logged(_capped(res.stream, max, request.url), log), res.statusCode,
        contentLength: said,
        request: res.request,
        headers: res.headers,
        isRedirect: res.isRedirect,
        persistentConnection: res.persistentConnection,
        reasonPhrase: res.reasonPhrase);
  }

  @override
  void close() => inner.close();
}

/// [s], ending in an error once more than [max] bytes came.
Stream<List<int>> _capped(Stream<List<int>> s, int max, Uri url) async* {
  var n = 0;
  await for (final chunk in s) {
    n += chunk.length;
    if (n > max) throw http.ClientException('answer too big', url);
    yield chunk;
  }
}

/// [s], calling [log] once: done when it ends or the listener cancels,
/// not done when it ends in an error.
Stream<List<int>> _logged(
    Stream<List<int>> s, void Function({required bool done}) log) async* {
  try {
    await for (final chunk in s) {
      yield chunk;
    }
  } catch (_) {
    log(done: false);
    rethrow;
  } finally {
    log(done: true);
  }
}

/// The stored list (data/json_store.dart), oldest first: one change at a
/// time across the app's isolates, so a request that ends while another
/// is being written loses nothing. An unreadable list starts over.
final _store = JsonStore<List<NetLogEntry>>(
  key: netLogKey,
  empty: () => [],
  decode: (v, _) => v is List ? [for (final j in v) ?NetLogEntry.fromJson(j)] : [],
  encode: (list) => [for (final x in list) x.toJson()],
);

/// Adds [e] to the list. Never throws: a broken list must not break the
/// request it is about.
Future<void> addNetLog(NetLogEntry e) async {
  try {
    await _store.update((list) {
      // Lines from a clock that ran ahead and was set back would stay the
      // newest for good and push every new line out.
      final ahead = utcNow().add(const Duration(days: 1));
      list.removeWhere((x) => x.timeUtc.isAfter(ahead));
      list.add(e);
      list.sort((a, b) => a.timeUtc.compareTo(b.timeUtc));
      // E10: the oldest lines of a frequent service beyond its share go
      // first (newest kept).
      final seen = <NetService, int>{};
      for (var i = list.length - 1; i >= 0; i--) {
        final svc = list[i].service;
        if (!netLogFrequent.contains(svc)) continue;
        final n = (seen[svc] ?? 0) + 1;
        seen[svc] = n;
        if (n > netLogFrequentMax) list.removeAt(i);
      }
      while (list.length > netLogSize) {
        list.removeAt(0);
      }
    });
  } catch (e) {
    await logError('keep.netlog', e, typeOnly: true);
  }
}

/// Verbeteringen E (E13, owner): "Lijst wissen" on the screen: the list
/// starts empty again. Never throws.
Future<void> clearNetLog() async {
  try {
    await _store.update((list) => list.clear());
  } catch (e) {
    await logError('keep.netlog', e, typeOnly: true);
  }
}

/// The kept requests, newest first. Empty when there are none (or the list
/// cannot be read).
Future<List<NetLogEntry>> recentNetLog() async {
  try {
    return (await _store.load()).reversed.toList();
  } catch (_) {
    return const <NetLogEntry>[];
  }
}

/// Review 6, §19.9 (A-46 O1, 29 Nov 2026): a GET of [uri] through
/// [client] that is really stopped after [timeout]. `.timeout` on a plain
/// `get` only stopped the waiting; the connection itself went on. Here
/// the request is an [http.AbortableRequest]: at the time-out its
/// `abortTrigger` fires, so the Dart client closes the connection, and
/// the caller gets the same [TimeoutException] as before. On Android and
/// iOS (`AppleHttpClient` in os_http.dart) the abort cancels the native
/// task too.
Future<http.Response> getWithTimeout(http.Client client, Uri uri,
    {Map<String, String>? headers, required Duration timeout}) async {
  final res =
      await sendWithTimeout(client, 'GET', uri, headers: headers, timeout: timeout);
  throwIfCaptivePortal(res, uri);
  return res;
}

/// Review R5 (16 Dec 2026): any request ([method] GET, PUT, DELETE, ...)
/// that is really stopped after [timeout], as [getWithTimeout]. The sync
/// used a plain `c.put(...).timeout(...)`: that only stopped the waiting,
/// so a late PUT or DELETE could still reach the server after the app
/// had logged "time-out". Here the request is an [http.AbortableRequest]:
/// at the time-out its `abortTrigger` fires, and the native client
/// (os_http.dart, "cancel") stops the task on Android and iOS. An answer
/// that comes after the time-out is never seen by the caller.
Future<http.Response> sendWithTimeout(
    http.Client client, String method, Uri uri,
    {Map<String, String>? headers,
    String? body,
    required Duration timeout}) async {
  final abort = Completer<void>();
  final request =
      http.AbortableRequest(method, uri, abortTrigger: abort.future);
  if (headers != null) request.headers.addAll(headers);
  if (body != null) request.body = body;
  try {
    return await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout);
  } on TimeoutException {
    if (!abort.isCompleted) abort.complete();
    rethrow;
  }
}

/// P032-3 (open findings, 30 Nov 2026): a stored ETag goes back to the
/// server ("If-None-Match") only when it looks like a content validator:
/// short, quoted, letters, digits, '.', '_' and '-'. A long or odd value
/// could work as an id that follows one phone across networks; then the
/// whole file is fetched instead (more bytes, nothing about the phone).
String? contentValidator(String? etag) =>
    etag != null &&
            etag.length <= 48 &&
            RegExp(r'^(W/)?"[0-9A-Za-z._-]{1,40}"$').hasMatch(etag)
        ? etag
        : null;
