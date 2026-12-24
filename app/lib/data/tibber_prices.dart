// EIGEN-PRIJS (21 December 2026, internal notes
// L-leverancier-prijzen.md, Tibber; internal notes): the user's
// OWN dynamic price, all in, per quarter hour, today and tomorrow, from
// Tibber's Data API with their own Tibber account. A cloud route with the
// user's own account, test builds only ([tibberOn]: a client id and
// [deviceLinkOn]).
//
// How (https://data-api.tibber.com/docs/auth/ and the API's own OpenAPI,
// https://data-api.tibber.com/openapi/v1.json, read 21 December 2026):
//  * Login: OAuth 2 Authorization Code with PKCE (S256), no client
//    secret (Tibber: with PKCE the secret is left out). The login page opens
//    in the browser; Tibber sends it back to [kTibberRedirectUri] with a
//    code, which the user brings back to the app. The code is worth
//    nothing without the verifier, which stays in this phone's memory.
//  * Scopes: only `offline_access` (a refresh token), `data-api-homes-read`
//    (which home) and `data-api-prices-read` (its prices). No openid,
//    profile or e-mail.
//  * Tokens: only in the secure store ([DeviceSecrets], key
//    `device_secrets_v1.tibber.oauth`), never in settings_v1, a log, the
//    online list or the error log. Tibber: refresh tokens "may be one-time
//    use. If you receive a new refresh token, replace the stored one."
//  * Prices: GET /v1/homes/{homeId}/prices?since=…, "15-minute energy
//    prices for a home, per kWh in the home's currency, VAT included",
//    `price` = "Price billed by Tibber, including markup and fees". Kept
//    on the phone ("Published prices don't change, so store them");
//    fetched only when today or (from [kTibberTomorrowFromHour]) tomorrow
//    is missing, and then at most once per [kTibberMinGap].
//  * Network: devices/cloud_http.dart (HTTPS to the two Tibber hosts only,
//    the system's own client and TLS, every request in "Wat deed de app
//    online?" as NetService.ownPrice). Read only.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../core/place_clock.dart' show placeDateUtc, placeNow;
import '../devices/cloud_http.dart';
import '../devices/device_reader.dart' show DeviceException;
import '../devices/device_secrets.dart';
import '../feedback/error_log.dart';
import '../core/dk_grid.dart' show kDkkPerEur;
import 'day_prices.dart' show DayPrices, kMaxPlausiblePrice, placeDaySlice;
import 'net_log.dart' show NetService, NetSent;
import 'settings.dart';
import '../sync/crypto.dart' show SyncCrypto;

/// What the hourly prices are known under (in place of a price zone's
/// code): the user's own Tibber price.
const kTibberZone = 'TIBBER';

/// Tibber: tomorrow's prices are published "from about 13:00 Central
/// European time".
const kTibberTomorrowFromHour = 13;

/// Between two price fetches at least this long: with tomorrow still
/// missing from 13:00, at most six tries a day (Tibber: "If they aren't
/// there yet, try again an hour later"; we wait two).
const kTibberMinGap = Duration(hours: 2);

/// With TODAY's prices missing (offline at midnight, a failed fetch) the
/// gap is this: today's prices were published the day before, so a miss
/// is always passing, and the plan has no prices while it lasts.
const kTibberTodayGap = Duration(minutes: 15);

/// A gap in the middle of a day of at most this many quarters (an hour)
/// is filled with the quarter before it ([tibberFillGaps]); a longer one
/// stays a gap.
const kTibberMaxFill = 4;

/// The currencies whose Tibber prices the planner takes: its fixed
/// limits are in EUR per MWh (core/price_advice.dart), and DKK is held
/// at the euro by the fixed peg the app already uses (core/dk_grid.dart,
/// kDkkPerEur). Any other currency: no own price (no exchange rate is
/// invented), and "Je eigen stroomprijs" says so.
const kTibberCurrencies = {'EUR', 'DKK'};

/// The smallest set of scopes (https://data-api.tibber.com/docs/auth/).
const kTibberScopes = 'offline_access data-api-homes-read data-api-prices-read';

/// The key in the secure store ([DeviceSecrets]: device_secrets_v1.*).
const kTibberSecretKey = 'tibber.oauth';

/// The stored prices (a cache; no secret in it).
const kTibberPricesKey = 'tibber_prices_v1';

/// Whether the plan uses the user's own Tibber price: the feature is on
/// in this build and a Tibber home is chosen.
bool tibberActive(Settings s) => tibberOn && s.tibberHomeId != null;

// ---------------------------------------------------------------------------
// PKCE and the login address.

const _unreserved =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

/// [n] random characters of RFC 7636's unreserved set.
String tibberRandom(int n, [Random? random]) {
  final r = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < n; i++) _unreserved.codeUnitAt(r.nextInt(66)),
  ]);
}

/// BASE64URL(SHA256(verifier)) without padding (RFC 7636 §4.2, Tibber:
/// "code_challenge = BASE64URL(SHA256(code_verifier))").
Future<String> pkceChallenge(String verifier) async {
  // The app's one door to cryptography (sync/crypto.dart: the system's
  // own on iPhone and Android).
  final h = await SyncCrypto.instance.sha256(ascii.encode(verifier));
  return base64Url.encode(h).replaceAll('=', '');
}

/// One login under way: kept in memory only, until the code comes back.
class TibberLogin {
  final String verifier;
  final String state;

  /// The address the browser opens.
  final Uri url;
  const TibberLogin(this.verifier, this.state, this.url);
}

/// Starts a login: a new verifier (64 characters; Tibber: "43–128"), a
/// new state, and Tibber's authorize address.
Future<TibberLogin> tibberStartLogin({Random? random}) async {
  final verifier = tibberRandom(64, random);
  final state = tibberRandom(32, random);
  final challenge = await pkceChallenge(verifier);
  final url = Uri.https(kTibberAuthHost, '/connect/authorize', {
    'response_type': 'code',
    'client_id': tibberClientId,
    'redirect_uri': kTibberRedirectUri,
    'scope': kTibberScopes,
    'state': state,
    'code_challenge': challenge,
    'code_challenge_method': 'S256',
  });
  return TibberLogin(verifier, state, url);
}

/// Why a login did not work.
enum TibberFault {
  /// The pasted text is not the address Tibber sent the browser back to.
  notOurAddress,

  /// The address belongs to another login (state does not match).
  otherLogin,

  /// The user said no at Tibber, or Tibber gave an error.
  denied,

  /// Tibber no longer takes the login: log in again.
  loginNeeded,

  /// No answer, or an answer the app does not understand.
  unreachable,

  /// The account has no home.
  noHome,
}

class TibberException implements Exception {
  final TibberFault fault;
  const TibberException(this.fault);
  @override
  String toString() => 'TibberException(${fault.name})';
}

/// The code from the address the browser ended on after the login. Only
/// [kTibberRedirectUri] itself with this login's state; throws
/// [TibberException] otherwise.
String tibberCodeFrom(String pasted, TibberLogin login) {
  // Group S (round 4): pasted with text or a line break around it (from a
  // message or a note): the address alone counts, as typed with spaces.
  final t = pasted.trim();
  final at = t.indexOf(kTibberRedirectUri);
  final address = at < 0
      ? t
      : t.substring(at).split(RegExp(r'[\s<>"]')).first;
  final uri = Uri.tryParse(address);
  final want = Uri.parse(kTibberRedirectUri);
  if (uri == null ||
      uri.scheme != want.scheme ||
      uri.host != want.host ||
      uri.path != want.path) {
    throw const TibberException(TibberFault.notOurAddress);
  }
  final q = uri.queryParameters;
  if (q['state'] != login.state) {
    throw const TibberException(TibberFault.otherLogin);
  }
  if (q.containsKey('error')) throw const TibberException(TibberFault.denied);
  final code = q['code'];
  if (code == null || code.isEmpty) {
    throw const TibberException(TibberFault.notOurAddress);
  }
  return code;
}

// ---------------------------------------------------------------------------
// Tokens, only in the secure store.

class TibberTokens {
  final String access;
  final String refresh;
  final DateTime expiresUtc;
  const TibberTokens(this.access, this.refresh, this.expiresUtc);

  String toJson() => jsonEncode({
        'a': access,
        'r': refresh,
        'x': expiresUtc.millisecondsSinceEpoch ~/ 1000,
      });

  static TibberTokens? fromJson(String? raw) {
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map ||
          j['a'] is! String ||
          j['r'] is! String ||
          j['x'] is! int) {
        return null;
      }
      return TibberTokens(j['a'] as String, j['r'] as String,
          DateTime.fromMillisecondsSinceEpoch((j['x'] as int) * 1000,
              isUtc: true));
    } catch (_) {
      return null;
    }
  }
}

/// The secure store the tokens live in; tests may pass their own.
@visibleForTesting
DeviceSecrets debugTibberSecrets = const DeviceSecrets();

Future<TibberTokens?> _readTokens() async =>
    TibberTokens.fromJson(await debugTibberSecrets.read(kTibberSecretKey));

Future<void> _writeTokens(TibberTokens t) =>
    debugTibberSecrets.write(kTibberSecretKey, t.toJson());

/// One token call ([kTibberTokenPath]); never logs the body.
Future<TibberTokens> _tokenCall(Map<String, String> form,
    {String? keepRefresh}) async {
  final CloudAnswer a;
  try {
    a = await cloudRequest(cloudUri(kTibberAuthHost, kTibberTokenPath),
        method: 'POST',
        formBody: {...form, 'client_id': tibberClientId},
        service: NetService.ownPrice,
        sent: NetSent.ownAccount);
  } on DeviceException {
    throw const TibberException(TibberFault.unreachable);
  }
  // OAuth 2 (RFC 6749 §5.2): a code or refresh token that is no longer
  // good is a 400 (invalid_grant); a client Tibber does not know a 401.
  if (a.status == 400 || a.status == 401) {
    throw const TibberException(TibberFault.loginNeeded);
  }
  final j = a.json;
  if (a.status != 200 || j is! Map) {
    throw const TibberException(TibberFault.unreachable);
  }
  final access = j['access_token'];
  final refresh = j['refresh_token'] ?? keepRefresh;
  final expires = j['expires_in'];
  if (access is! String ||
      access.isEmpty ||
      refresh is! String ||
      refresh.isEmpty) {
    throw const TibberException(TibberFault.unreachable);
  }
  // Tibber: "Access token: about 1 hour. Don't rely on the exact value;
  // use expires_in or react to a 401." A minute early, to be safe.
  final secs = expires is num && expires > 60 ? expires.toInt() - 60 : 0;
  return TibberTokens(
      access, refresh, clock.now().toUtc().add(Duration(seconds: secs)));
}

/// Swaps the code for tokens and keeps them in the secure store.
Future<void> tibberFinishLogin(TibberLogin login, String code) async {
  final t = await _tokenCall({
    'grant_type': 'authorization_code',
    'code': code,
    'redirect_uri': kTibberRedirectUri,
    'code_verifier': login.verifier,
  });
  await _writeTokens(t);
  await _PriceStore.setLoginNeeded(false);
}

/// One refresh at a time in this process (a refresh token may be one-time
/// use: two at once would spend it twice).
Future<TibberTokens>? _refreshing;

Future<TibberTokens> _refresh(TibberTokens old) {
  final running = _refreshing;
  if (running != null) return running;
  final f = () async {
    try {
      // Another process (the background run) may have refreshed already.
      final now = await _readTokens();
      if (now != null && now.refresh != old.refresh) return now;
      final t = await _tokenCall(
          {'grant_type': 'refresh_token', 'refresh_token': old.refresh},
          keepRefresh: old.refresh);
      await _writeTokens(t);
      return t;
    } on TibberException catch (e) {
      if (e.fault == TibberFault.loginNeeded) {
        await _PriceStore.setLoginNeeded(true);
      }
      rethrow;
    }
  }();
  _refreshing = f;
  return f.whenComplete(() => _refreshing = null);
}

/// GET [path] on the Data API with the stored access token; refreshed
/// first when it ran out, and once more after a 401 (Tibber: "401 with an
/// expired access token: refresh, then retry once").
Future<Object?> _apiGet(String path, [Map<String, String>? query]) async {
  final stored = await _readTokens();
  if (stored == null) throw const TibberException(TibberFault.loginNeeded);
  var t = stored;
  if (!clock.now().toUtc().isBefore(t.expiresUtc)) t = await _refresh(t);
  for (var round = 0; round < 2; round++) {
    final CloudAnswer a;
    try {
      a = await cloudRequest(cloudUri(kTibberApiHost, path, query),
          headers: {'Authorization': 'Bearer ${t.access}'},
          service: NetService.ownPrice,
          sent: NetSent.ownAccount);
    } on DeviceException {
      throw const TibberException(TibberFault.unreachable);
    }
    if (a.status == 401 && round == 0) {
      t = await _refresh(t);
      continue;
    }
    if (a.status == 401) {
      await _PriceStore.setLoginNeeded(true);
      throw const TibberException(TibberFault.loginNeeded);
    }
    if (a.status != 200) throw const TibberException(TibberFault.unreachable);
    return a.json;
  }
  throw const TibberException(TibberFault.unreachable);
}

/// One home of the account: its id and the name the user gave it (shown
/// once to choose; never stored).
typedef TibberHome = ({String id, String name});

/// The homes of the account (GET /v1/homes: `homes[].id`, `homes[].name`).
Future<List<TibberHome>> tibberHomes() async {
  final j = await _apiGet('/v1/homes');
  if (j is! Map || j['homes'] is! List) {
    throw const TibberException(TibberFault.unreachable);
  }
  return [
    for (final h in j['homes'] as List)
      if (h is Map && h['id'] is String && (h['id'] as String).isNotEmpty)
        (id: h['id'] as String, name: h['name'] is String ? h['name'] as String : ''),
  ];
}

/// Logs out on this phone: the tokens and the prices are wiped. (Access
/// can also be withdrawn in the Tibber account itself.)
Future<void> tibberUnlink() async {
  await debugTibberSecrets.delete(kTibberSecretKey);
  await _PriceStore.clear();
}

/// Whether Tibber no longer takes the stored login (then "log in again").
Future<bool> tibberLoginNeeded() async {
  if ((await _PriceStore.load()).loginNeeded) return true;
  try {
    return await _readTokens() == null;
  } on DeviceSecretsUnreadable {
    return false;
  }
}

// ---------------------------------------------------------------------------
// Prices.

/// One answer of GET /v1/homes/{id}/prices, read: per quarter hour what a
/// kWh costs the user, in [currency].
///
/// Per item the price the user pays: `subsidizedPrice` when there is one
/// ("Same as price but after government subsidy"), else `price` ("billed
/// by Tibber, including markup and fees"), plus `thirdPartyPrice` when
/// there is one ("billed by other parties than Tibber, usually the grid
/// company … Omitted when Tibber bills these as part of price"). Only the
/// `consumption` prices; `production` is left alone.
typedef TibberPricePage = ({String currency, Map<int, double> perKwh});

/// [j] read, or a [FormatException]. Keys of [TibberPricePage.perKwh]:
/// the quarter's start in seconds since 1970 (UTC).
TibberPricePage parseTibberPrices(Object? j) {
  if (j is! Map || j['currency'] is! String || j['items'] is! List) {
    throw const FormatException('Geen Tibber-prijzen');
  }
  final cur = j['currency'] as String;
  if (!RegExp(r'^[A-Z]{3}$').hasMatch(cur)) {
    throw const FormatException('Geen munt');
  }
  double? number(Object? v) {
    final d = v is num ? v.toDouble() : v is String ? double.tryParse(v) : null;
    return d != null && d.isFinite ? d : null;
  }

  final out = <int, double>{};
  for (final it in j['items'] as List) {
    if (it is! Map || it['time'] is! String || it['consumption'] is! Map) {
      throw const FormatException('Onvolledige prijs');
    }
    final at = DateTime.tryParse(it['time'] as String);
    if (at == null) throw const FormatException('Geen tijd');
    final utc = at.toUtc();
    if (utc.minute % 15 != 0 || utc.second != 0 || utc.millisecond != 0) {
      throw const FormatException('Geen kwartier');
    }
    final c = it['consumption'] as Map;
    final base = number(c['subsidizedPrice']) ?? number(c['price']);
    if (base == null) throw const FormatException('Prijs zonder getal');
    final v = base + (number(c['thirdPartyPrice']) ?? 0);
    // The same sanity limit as the price files (per MWh).
    if (v.abs() * 1000 > kMaxPlausiblePrice) {
      throw const FormatException('Prijs buiten bereik');
    }
    out[utc.millisecondsSinceEpoch ~/ 1000] = v;
  }
  return (currency: cur, perKwh: out);
}

/// The kept prices as [DayPrices] runs (each without gaps), zone
/// [kTibberZone], per MWh (×1000 of [perKwh]; tibberDayPrices first
/// turns them into EUR, the unit the planner's prices are in).
List<DayPrices> tibberRuns(Map<int, double> perKwh) {
  final keys = perKwh.keys.toList()..sort();
  final runs = <DayPrices>[];
  var start = -1;
  var vals = <double>[];
  void close() {
    if (vals.isEmpty) return;
    runs.add(DayPrices(
        zone: kTibberZone,
        day: '',
        startUtc: DateTime.fromMillisecondsSinceEpoch(start * 1000, isUtc: true),
        step: const Duration(minutes: 15),
        prices: vals));
    vals = <double>[];
  }

  for (final k in keys) {
    if (vals.isNotEmpty && k != start + vals.length * 900) close();
    if (vals.isEmpty) start = k;
    vals.add(perKwh[k]! * 1000);
  }
  close();
  return runs;
}

/// What is kept: the home, the currency, when last asked, the prices.
class _Kept {
  final String? home;
  final String? currency;
  final DateTime? fetchedUtc;
  final Map<int, double> perKwh;
  final bool loginNeeded;
  const _Kept(
      {this.home,
      this.currency,
      this.fetchedUtc,
      this.perKwh = const {},
      this.loginNeeded = false});
}

class _PriceStore {
  static Future<_Kept> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(kTibberPricesKey);
      if (raw == null) return const _Kept();
      final j = jsonDecode(raw);
      if (j is! Map) return const _Kept();
      final p = <int, double>{};
      if (j['p'] is List) {
        for (final e in j['p'] as List) {
          if (e is List && e.length == 2 && e[0] is int && e[1] is num) {
            p[e[0] as int] = (e[1] as num).toDouble();
          }
        }
      }
      return _Kept(
          home: j['home'] is String ? j['home'] as String : null,
          currency: j['cur'] is String ? j['cur'] as String : null,
          fetchedUtc: DateTime.tryParse('${j['at']}')?.toUtc(),
          perKwh: p,
          loginNeeded: j['login'] == true);
    } catch (_) {
      return const _Kept();
    }
  }

  static Future<void> save(_Kept k) async {
    // Only from yesterday on: older prices are of no use to the plan.
    final from = clock.now().toUtc().subtract(const Duration(days: 2));
    final keep = (k.perKwh.keys.where(
            (t) => t * 1000 >= from.millisecondsSinceEpoch).toList()
          ..sort());
    try {
      await SharedPreferencesAsync().setString(
          kTibberPricesKey,
          jsonEncode({
            'home': ?k.home,
            'cur': ?k.currency,
            if (k.fetchedUtc != null) 'at': k.fetchedUtc!.toIso8601String(),
            'p': [
              for (final t in keep) [t, k.perKwh[t]],
            ],
            if (k.loginNeeded) 'login': true,
          }));
    } catch (e) {
      await logError('tibber.store', e, typeOnly: true);
    }
  }

  static Future<void> setLoginNeeded(bool on) async {
    final k = await load();
    if (k.loginNeeded == on) return;
    await save(_Kept(
        home: k.home,
        currency: k.currency,
        fetchedUtc: k.fetchedUtc,
        perKwh: k.perKwh,
        loginNeeded: on));
  }

  static Future<void> clear() async {
    try {
      await SharedPreferencesAsync().remove(kTibberPricesKey);
    } catch (_) {}
  }
}

/// Whether [perKwh] holds every quarter of the town's day [y]-[m]-[d].
bool _wholeDay(Map<int, double> perKwh, int y, int m, int d) {
  final from = placeDateUtc(y, m, d).millisecondsSinceEpoch ~/ 1000;
  final to = placeDateUtc(y, m, d + 1).millisecondsSinceEpoch ~/ 1000;
  for (var t = from; t < to; t += 900) {
    if (!perKwh.containsKey(t)) return false;
  }
  return true;
}

/// One price fetch at a time in this process.
Future<void>? _fetching;

/// Asks Tibber for today and tomorrow when one of them is missing (from
/// [kTibberTomorrowFromHour] for tomorrow), at most once per
/// [kTibberMinGap]. [force]: right after the login, whatever the gap.
/// Never throws.
Future<void> tibberRefreshPrices(Settings s, {bool force = false}) {
  final running = _fetching;
  if (running != null) return running;
  final f = _refreshPrices(s, force: force);
  _fetching = f;
  return f.whenComplete(() => _fetching = null);
}

Future<void> _refreshPrices(Settings s, {required bool force}) async {
  final home = s.tibberHomeId;
  if (!tibberActive(s) || home == null) return;
  final kept = await _PriceStore.load();
  if (kept.loginNeeded && !force) return;
  final same = kept.home == home;
  final have = same ? kept.perKwh : const <int, double>{};
  final now = placeNow();
  final todayWhole = _wholeDay(have, now.year, now.month, now.day);
  final wantTomorrow = now.hour >= kTibberTomorrowFromHour;
  final missing = !todayWhole ||
      (wantTomorrow && !_wholeDay(have, now.year, now.month, now.day + 1));
  if (!missing && !force) return;
  final last = same ? kept.fetchedUtc : null;
  final nowUtc = clock.now().toUtc();
  // Today missing: a short gap; only tomorrow missing: the long one.
  final gap = todayWhole ? kTibberMinGap : kTibberTodayGap;
  if (!force &&
      last != null &&
      !last.isAfter(nowUtc) &&
      nowUtc.difference(last) < gap) {
    return;
  }
  // From the town's midnight: one page is up to 48 hours, so today and
  // tomorrow in one call.
  final since = placeDateUtc(now.year, now.month, now.day);
  final path = '/v1/homes/${Uri.encodeComponent(home)}/prices';
  try {
    final j = await _apiGet(path, {'since': since.toIso8601String()});
    final page = parseTibberPrices(j);
    var got = {...have, ...page.perKwh};
    // A 25-hour day (autumn's summer-time end) makes today and tomorrow
    // 49 hours: past a 48-hour page the last hour never came. Once more
    // from tomorrow's midnight, only then: tomorrow begun but cut off,
    // not tomorrow not published yet.
    final t0 = placeDateUtc(now.year, now.month, now.day + 1)
            .millisecondsSinceEpoch ~/
        1000;
    final t1 = placeDateUtc(now.year, now.month, now.day + 2)
            .millisecondsSinceEpoch ~/
        1000;
    if (wantTomorrow &&
        _wholeDay(got, now.year, now.month, now.day) &&
        page.perKwh.keys.any((k) => k >= t0 && k < t1) &&
        !_wholeDay(got, now.year, now.month, now.day + 1)) {
      final from = placeDateUtc(now.year, now.month, now.day + 1);
      final more = parseTibberPrices(
          await _apiGet(path, {'since': from.toIso8601String()}));
      if (more.currency == page.currency) got = {...got, ...more.perKwh};
    }
    await _PriceStore.save(_Kept(
        home: home,
        currency: page.currency,
        fetchedUtc: nowUtc,
        perKwh: got));
  } catch (e) {
    // Only the type: never a token, an address or an answer.
    await logError('tibber.prices', e, typeOnly: true);
    // Asked, even when it failed: the gap holds for the next try too.
    await _PriceStore.save(_Kept(
        home: home,
        currency: same ? kept.currency : null,
        fetchedUtc: nowUtc,
        perKwh: have,
        loginNeeded: e is TibberException &&
            e.fault == TibberFault.loginNeeded));
  }
}

/// [perKwh] with each gap of at most [kTibberMaxFill] quarters inside the
/// town's day [y]-[m]-[d] filled with the quarter before it: only between
/// two known quarters of that day, so one missing quarter does not end
/// the day's prices there (placeDaySlice keeps the first stretch).
Map<int, double> tibberFillGaps(Map<int, double> perKwh, int y, int m, int d) {
  final from = placeDateUtc(y, m, d).millisecondsSinceEpoch ~/ 1000;
  final to = placeDateUtc(y, m, d + 1).millisecondsSinceEpoch ~/ 1000;
  final out = {...perKwh};
  int? lastKnown;
  for (var t = from; t < to; t += 900) {
    if (perKwh.containsKey(t)) {
      final l = lastKnown;
      final missing = l == null ? 0 : (t - l) ~/ 900 - 1;
      if (l != null && missing > 0 && missing <= kTibberMaxFill) {
        for (var g = l + 900; g < t; g += 900) {
          out[g] = perKwh[l]!;
        }
      }
      lastKnown = t;
    }
  }
  return out;
}

/// The planner's unit for a Tibber price per kWh in [currency]: EUR per
/// MWh (×1000); DKK at the peg ([kDkkPerEur]), as the zone prices with
/// the Danish formula. Null for a currency the planner cannot take
/// ([kTibberCurrencies]).
double Function(double perKwh)? _toPlanner(String? currency) =>
    switch (currency) {
      'EUR' => (v) => v,
      'DKK' => (v) => v / kDkkPerEur,
      _ => null,
    };

/// What "Je eigen stroomprijs" says about the kept prices: until when
/// they go (the end of the last quarter, null without any), and in which
/// currency (null before the first fetch).
typedef TibberKeptStatus = ({DateTime? untilUtc, String? currency});

/// The kept prices of the chosen home: how far they go, and their
/// currency. Never throws.
Future<TibberKeptStatus> tibberKeptStatus(Settings s) async {
  final kept = await _PriceStore.load();
  if (kept.home == null || kept.home != s.tibberHomeId) {
    return (untilUtc: null, currency: null);
  }
  final keys = kept.perKwh.keys;
  final last = keys.isEmpty ? null : keys.reduce(max);
  return (
    untilUtc: last == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((last + 900) * 1000,
            isUtc: true),
    currency: kept.currency,
  );
}

/// The user's own Tibber prices of [day] ('yyyy-mm-dd', the town's day)
/// as [DayPrices] (zone [kTibberZone], per quarter hour, in EUR per MWh
/// like the zone files; DKK at the peg), fetched first when needed
/// ([tibberRefreshPrices]). A gap of up to an hour inside the day is
/// filled ([tibberFillGaps]). Null when there are none, when they are in
/// another currency than the app's for this place, or in one the planner
/// cannot take ([kTibberCurrencies]). Never throws.
Future<DayPrices?> tibberDayPrices(Settings s, String day) async {
  if (!tibberActive(s)) return null;
  try {
    await tibberRefreshPrices(s);
    final kept = await _PriceStore.load();
    final unit = _toPlanner(kept.currency);
    if (kept.home != s.tibberHomeId ||
        kept.currency != s.currency ||
        unit == null) {
      return null;
    }
    final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
    if (dm == null) return null;
    final filled = tibberFillGaps(kept.perKwh, int.parse(dm[1]!),
        int.parse(dm[2]!), int.parse(dm[3]!));
    final p = placeDaySlice(
        tibberRuns({for (final e in filled.entries) e.key: unit(e.value)}),
        day);
    return p == null
        ? null
        : DayPrices(
            zone: kTibberZone,
            day: day,
            startUtc: p.startUtc,
            step: p.step,
            prices: p.prices);
  } catch (e) {
    await logError('tibber.day', e, typeOnly: true);
    return null;
  }
}

/// Tests: forget what is running.
@visibleForTesting
void debugTibberReset() {
  _refreshing = null;
  _fetching = null;
}

