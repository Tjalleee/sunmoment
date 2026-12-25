// WITGOED (21 December 2026): Home Connect (Bosch, Siemens, Neff,
// Gaggenau, Constructa), the one cloud link of the app, only in test
// versions with the owner's client id (config.dart homeConnectOn).
// Everything here follows internal notes
// K-apparaten-cloud.md §1 and §14:
//
// - Login: OAuth2 Device Flow only, no client secret anywhere. The user
//   logs in on Home Connect's own page in the system browser (never a
//   WebView, §1.2); the app polls the token address at the given interval
//   and handles authorization_pending, slow_down, access_denied and
//   expired_token.
// - Refresh: only when the access token (24 h) is near its end, and never
//   twice within [hcRefreshGap] (the API allows 100 refreshes a day).
// - Read: the appliance list, the status and the active or selected
//   program. Politely: only while a screen asks, and never the same
//   appliance twice within [hcReadGap] (1000 requests a day, 50 a minute).
// - Set: PUT …/programs/active with the selected program and one delay
//   option, only from [HomeConnectService.setTime], which the screen calls
//   after a tap and a confirm. Never retried by itself. The API's own
//   error text goes to the screen unchanged (§1.5).
//
// The only hosts are the two of config.dart (simulator or the real
// service), always https through the phone's own HTTPS (osHttpClient,
// internal notes), and every request
// is in "Wat deed de app online?" (netLogged).
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart' show homeConnectBaseUrl, homeConnectClientId;
import '../core/appliance_spec.dart';
import '../core/home_connect_logic.dart';
import '../core/place_clock.dart' show utcNow;
import '../data/net_log.dart';
import '../data/os_http.dart' show appUserAgent, osHttpClient;
import 'home_connect_store.dart';

/// The two hosts the link may talk to (config.dart).
const kHomeConnectHosts = {'api.home-connect.com', 'simulator.home-connect.com'};

/// Home Connect's own domain: every host its documentation names is under
/// it (api., simulator. and developer.home-connect.com;
/// https://api-docs.home-connect.com/general/ and /authorization/, read
/// 24 December 2026).
const kHcLoginDomain = 'home-connect.com';

/// Whether [url] is a login page the app opens by itself: https, without
/// a user name, on Home Connect's own domain ([kHcLoginDomain]).
///
/// The address comes from the service's answer (`verification_uri`). The
/// documentation gives it as a placeholder and names no host for it, so
/// the rule is the domain, not one host. An address anywhere else is
/// never opened by the app; the screen copies it instead.
bool isHomeConnectLoginPage(String url) {
  final u = Uri.tryParse(url);
  if (u == null ||
      u.scheme != 'https' ||
      !url.startsWith('https://') ||
      u.userInfo.isNotEmpty) {
    return false;
  }
  final host = u.host.toLowerCase();
  return host == kHcLoginDomain || host.endsWith('.$kHcLoginDomain');
}

/// The media type of the API (§1.4, quickstart examples).
const kHcMediaType = 'application/vnd.bsh.sdk.v1+json';

/// Refresh when the access token ends within this.
const hcRefreshBefore = Duration(minutes: 15);

/// Never two refreshes closer than this (100 a day, 10 a minute).
const hcRefreshGap = Duration(minutes: 10);

/// Never read the same appliance twice within this.
const hcReadGap = Duration(minutes: 1);

/// A read the user asks for ("Opnieuw lezen") skips the last one once it
/// is this old.
const hcForcedReadGap = Duration(seconds: 15);

/// The appliance list is read again after this at the earliest.
const hcListGap = Duration(minutes: 10);

const _timeout = Duration(seconds: 20);

/// Home Connect answered with an error: [text] is its own words
/// (description, else key), shown unchanged.
class HcError implements Exception {
  final int status;
  final String text;
  const HcError(this.status, this.text);
  @override
  String toString() => 'HcError($status)';
}

/// No link, or the link no longer works (refresh refused): link again.
class HcLinkGone implements Exception {
  const HcLinkGone();
}

/// No answer (offline, time-out).
class HcUnreachable implements Exception {
  const HcUnreachable();
}

/// The answer of POST /security/oauth/device_authorization.
class HcDeviceAuth {
  final String deviceCode, userCode, verificationUri, verificationUriComplete;
  final int expiresIn, interval;
  const HcDeviceAuth(
      {required this.deviceCode,
      required this.userCode,
      required this.verificationUri,
      required this.verificationUriComplete,
      this.expiresIn = 300,
      this.interval = 5});

  /// The page the app may open by itself ([isHomeConnectLoginPage]): the
  /// one with the code filled in, else the plain one (the user types the
  /// code), else null.
  String? get loginPage => isHomeConnectLoginPage(verificationUriComplete)
      ? verificationUriComplete
      : isHomeConnectLoginPage(verificationUri)
          ? verificationUri
          : null;
}

/// One poll of the token address.
enum HcPollKind { pending, slowDown, denied, expired, done, error }

class HcPoll {
  final HcPollKind kind;

  /// The link, for [HcPollKind.done].
  final HcLink? link;

  /// The server's own words, for [HcPollKind.error].
  final String? text;
  const HcPoll(this.kind, {this.link, this.text});
}

/// What the app knows about one appliance after a read.
class HcState {
  final HcAppliance appliance;
  final HcStatus status;
  final HcProgram? program;
  final DateTime readUtc;
  const HcState(
      {required this.appliance,
      required this.status,
      this.program,
      required this.readUtc});

  /// The machine's own times, counted on from the read ([hcTimes]).
  HcTimes? get times => hcTimes(appliance.type, status, program, readUtc);

  /// What still stops "Zet eindtijd" ([hcBlocks]).
  List<HcBlock> get blocks => hcBlocks(
      connected: appliance.connected,
      status: status,
      programKey: status.operationState == 'Ready' ? program?.key : null);
}

/// The outcome of [HomeConnectService.setTime].
class HcSetResult {
  /// What was missing (nothing was sent); empty when it was sent.
  final List<HcBlock> blocks;

  /// The state read after the request ("DelayedStart", …), unchanged.
  final String? state;

  /// The delay sent, in seconds.
  final int? seconds;
  const HcSetResult({this.blocks = const [], this.state, this.seconds});

  bool get sent => blocks.isEmpty;
}

/// The last read per haId, shared by every screen ([hcReadGap]).
final _cache = <String, HcState>{};

/// The last appliance list, in memory only ([hcListGap]); what the user
/// keeps is in settings_v1 `homeConnect` (HomeConnectConfig).
List<HcAppliance>? _list;
DateTime? _listReadUtc;

/// Forgets the reads (tests; unlinking).
void hcForgetReads() {
  _cache.clear();
  _list = null;
  _listReadUtc = null;
}

class HomeConnectService {
  HomeConnectService(
      {http.Client? client,
      String? clientId,
      String? baseUrl,
      this.store = const HomeConnectStore(),
      DateTime Function()? now,
      Future<void> Function(Duration)? wait})
      : _client = netLogged(client ?? osHttpClient(), NetService.homeConnect,
            NetSent.homeConnect),
        clientId = clientId ?? homeConnectClientId,
        _base = Uri.parse(baseUrl ?? homeConnectBaseUrl),
        _now = now ?? utcNow,
        _wait = wait ?? ((d) => Future<void>.delayed(d));

  final http.Client _client;
  final String clientId;
  final Uri _base;
  final HomeConnectStore store;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;

  Uri _uri(String path) {
    if (!kHomeConnectHosts.contains(_base.host) || _base.scheme != 'https') {
      throw const HcUnreachable();
    }
    return _base.replace(path: path);
  }

  Future<http.Response> _send(String method, String path,
      {String? token, String? form, String? json}) async {
    try {
      return await sendWithTimeout(_client, method, _uri(path),
          headers: {
            'User-Agent': appUserAgent,
            'Accept': form != null ? 'application/json' : kHcMediaType,
            if (token != null) 'Authorization': 'Bearer $token',
            if (form != null)
              'Content-Type': 'application/x-www-form-urlencoded',
            if (json != null) 'Content-Type': kHcMediaType,
          },
          body: form ?? json,
          timeout: _timeout);
    } on HcUnreachable {
      rethrow;
    } catch (_) {
      throw const HcUnreachable();
    }
  }

  static Object? _decode(http.Response r) {
    if (r.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  /// The server's own words for a failed answer: Home Connect's
  /// `error.description` (else its key), OAuth's `error_description`
  /// (else `error`), else the HTTP status.
  static String errorText(http.Response r) {
    final j = _decode(r);
    if (j is Map) {
      final e = j['error'];
      if (e is Map) {
        for (final k in ['description', 'key']) {
          if (e[k] is String && (e[k] as String).isNotEmpty) return e[k] as String;
        }
      }
      if (j['error_description'] is String) return j['error_description'] as String;
      if (e is String) return e;
    }
    return 'HTTP ${r.statusCode}';
  }

  static String _form(Map<String, String> fields) =>
      Uri(queryParameters: fields).query;

  // ---- Login (Device Flow) ----

  /// Step 1: asks for a user code (§1.2).
  Future<HcDeviceAuth> startLogin() async {
    final r = await _send('POST', '/security/oauth/device_authorization',
        form: _form({'client_id': clientId, 'scope': kHcScopes.join(' ')}));
    final j = _decode(r);
    if (r.statusCode != 200 || j is! Map) throw HcError(r.statusCode, errorText(r));
    final code = j['device_code'], user = j['user_code'];
    final uri = j['verification_uri'];
    if (code is! String || user is! String || uri is! String) {
      throw HcError(r.statusCode, errorText(r));
    }
    final complete = j['verification_uri_complete'];
    int pos(Object? v, int f) => v is num && v > 0 ? v.round() : f;
    return HcDeviceAuth(
        deviceCode: code,
        userCode: user,
        verificationUri: uri,
        verificationUriComplete: complete is String ? complete : uri,
        expiresIn: pos(j['expires_in'], 300),
        interval: pos(j['interval'], 5));
  }

  /// The grant type of the Device Flow's poll: Home Connect's docs say
  /// `device_code` (§1.2); RFC 8628 §3.4 names the URN. The docs' value
  /// first; when the service answers unsupported_grant_type, the URN once,
  /// and the one that worked is kept for the next polls (in this process).
  static const hcDeviceGrant = 'device_code';
  static const hcDeviceGrantUrn =
      'urn:ietf:params:oauth:grant-type:device_code';
  static String _grant = hcDeviceGrant;

  /// Tests: back to the docs' grant type.
  static void debugResetGrant() => _grant = hcDeviceGrant;

  Future<http.Response> _poll(String deviceCode, String grant) =>
      _send('POST', '/security/oauth/token',
          form: _form({
            'grant_type': grant,
            'device_code': deviceCode,
            'client_id': clientId,
          }));

  /// One poll of the token address (§1.2: grant_type=device_code; the
  /// RFC 8628 URN when the service does not take that).
  Future<HcPoll> pollOnce(String deviceCode) async {
    var r = await _poll(deviceCode, _grant);
    var j = _decode(r);
    if (j is Map && j['error'] == 'unsupported_grant_type') {
      final other =
          _grant == hcDeviceGrant ? hcDeviceGrantUrn : hcDeviceGrant;
      final r2 = await _poll(deviceCode, other);
      final j2 = _decode(r2);
      if (!(j2 is Map && j2['error'] == 'unsupported_grant_type')) {
        _grant = other;
        r = r2;
        j = j2;
      }
    }
    if (r.statusCode == 200 && j is Map) {
      final link = _tokens(j, null);
      if (link == null) return HcPoll(HcPollKind.error, text: errorText(r));
      await store.save(link);
      hcForgetReads();
      return HcPoll(HcPollKind.done, link: link);
    }
    final code = j is Map ? j['error'] : null;
    return switch (code) {
      'authorization_pending' => const HcPoll(HcPollKind.pending),
      'slow_down' => const HcPoll(HcPollKind.slowDown),
      'access_denied' => const HcPoll(HcPollKind.denied),
      'expired_token' => const HcPoll(HcPollKind.expired),
      _ => HcPoll(HcPollKind.error, text: errorText(r)),
    };
  }

  /// Polls until the user logged in, refused, the code expired, or
  /// [cancelled] says stop: every `interval` seconds, 5 more after each
  /// slow_down (RFC 8628), never past `expires_in`.
  Future<HcPoll> waitForLogin(HcDeviceAuth a, {bool Function()? cancelled}) async {
    final end = _now().add(Duration(seconds: a.expiresIn));
    var interval = a.interval;
    while (true) {
      await _wait(Duration(seconds: interval));
      if (cancelled?.call() ?? false) return const HcPoll(HcPollKind.expired);
      if (!_now().isBefore(end)) return const HcPoll(HcPollKind.expired);
      final HcPoll p;
      try {
        p = await pollOnce(a.deviceCode);
      } on HcUnreachable {
        // A short gap in the connection: try again at the next interval.
        continue;
      }
      switch (p.kind) {
        case HcPollKind.pending:
          continue;
        case HcPollKind.slowDown:
          interval += 5;
          continue;
        default:
          return p;
      }
    }
  }

  HcLink? _tokens(Map j, HcLink? old) {
    final a = j['access_token'], r = j['refresh_token'], e = j['expires_in'];
    if (a is! String || a.isEmpty) return null;
    final refresh = r is String && r.isNotEmpty ? r : old?.refresh;
    if (refresh == null) return null;
    final now = _now();
    final exp = now.add(Duration(seconds: e is num ? e.round() : 86400));
    return old == null
        ? HcLink(access: a, refresh: refresh, expiresUtc: exp)
        : old.copyWith(
            access: a, refresh: refresh, expiresUtc: exp, refreshedUtc: now);
  }

  // ---- Tokens ----

  /// Whether a link is stored. Throws when the store cannot be read.
  Future<bool> linked() async => await store.load() != null;

  /// The OAuth errors (RFC 6749 §5.2) that mean the refresh token or the
  /// client is no longer taken: link again.
  static const _refused = {
    'invalid_grant',
    'invalid_client',
    'unauthorized_client',
  };

  /// A new access token with the refresh token (§1.2:
  /// grant_type=refresh_token, no secret). Only a 400 or 401 whose OAuth
  /// error says the token or client is refused (or that names no error)
  /// means the link is gone ([HcLinkGone]); after a refused token
  /// (invalid_grant) the dead tokens leave the phone, the picks stay, so a
  /// new link keeps them. Anything else (429 too many, 5xx, …) is an
  /// [HcError]: the link may still work later. Nothing is retried.
  Future<HcLink> refresh(HcLink link) async {
    final r = await _send('POST', '/security/oauth/token',
        form: _form({
          'grant_type': 'refresh_token',
          'refresh_token': link.refresh,
          'client_id': clientId,
        }));
    final j = _decode(r);
    final fresh = r.statusCode == 200 && j is Map ? _tokens(j, link) : null;
    if (fresh == null) {
      final code = j is Map ? j['error'] : null;
      final gone = (r.statusCode == 400 || r.statusCode == 401) &&
          (code == null || _refused.contains(code));
      if (!gone) throw HcError(r.statusCode, errorText(r));
      if (code == 'invalid_grant') {
        hcForgetReads();
        await store.delete();
      }
      throw const HcLinkGone();
    }
    await store.save(fresh);
    return fresh;
  }

  /// Group T (round 4): whether what was kept at [since] still serves,
  /// [span] long. After the phone's clock was set back, [since] lies
  /// ahead: no longer kept (a negative age was "within" the gap, so the
  /// list and an appliance's state stayed as they were for hours).
  bool _kept(DateTime since, Duration span) {
    final d = _now().difference(since);
    return !d.isNegative && d < span;
  }

  bool _mayRefresh(HcLink l) =>
      l.refreshedUtc == null ||
      !_kept(l.refreshedUtc!, hcRefreshGap); // Group T: or the clock went back

  /// The link with a usable access token: refreshed only near its end.
  Future<HcLink> _link() async {
    final l = await store.load();
    if (l == null) throw const HcLinkGone();
    final near = l.expiresUtc.difference(_now()) < hcRefreshBefore;
    if (near && _mayRefresh(l)) return refresh(l);
    if (near && !l.expiresUtc.isAfter(_now())) throw const HcLinkGone();
    return l;
  }

  /// An API request with the access token; one refresh on a 401 (only
  /// when the last refresh is longer than [hcRefreshGap] ago). A 401
  /// within that gap (right after a link or a refresh) is the API's own
  /// words ([HcError]), not "link again": the tokens are new.
  Future<http.Response> _api(String method, String path, {String? json}) async {
    var l = await _link();
    var r = await _send(method, path, token: l.access, json: json);
    if (r.statusCode == 401) {
      final kept = await store.load();
      if (kept == null) throw const HcLinkGone();
      if (!_mayRefresh(kept)) throw HcError(401, errorText(r));
      l = await refresh(kept);
      r = await _send(method, path, token: l.access, json: json);
      if (r.statusCode == 401) throw const HcLinkGone();
    }
    return r;
  }

  /// The keys an answer of the API holds at its top (in `data` per the
  /// docs' examples).
  static const _dataKeys = {'homeappliances', 'status', 'key', 'options'};

  /// The answer's `data`; the answer itself when it has the expected keys
  /// without that wrapper. A 200 with neither is a failure, not "nothing".
  Future<Object?> _getData(String path) async {
    final r = await _api('GET', path);
    final j = _decode(r);
    if (r.statusCode != 200) throw HcError(r.statusCode, errorText(r));
    if (j is Map) {
      final d = j['data'];
      if (d is Map) return d;
      if (j.keys.any(_dataKeys.contains)) return j;
    }
    throw HcError(200, 'HTTP 200');
  }

  // ---- Read ----

  /// The washers, dryers, washer-dryers and dishwashers in the account
  /// (GET /api/homeappliances). Read again only after [hcListGap] unless
  /// [force]. The caller keeps them in settings_v1 (HomeConnectConfig).
  Future<List<HcAppliance>> appliances({bool force = false}) async {
    if (await store.load() == null) throw const HcLinkGone();
    final last = _listReadUtc, cached = _list;
    if (!force &&
        cached != null &&
        last != null &&
        _kept(last, hcListGap)) {
      return cached;
    }
    final data = await _getData('/api/homeappliances');
    final list = data is Map ? data['homeappliances'] : null;
    final found = <HcAppliance>[
      if (list is List)
        for (final x in list)
          if (x is Map && x['haId'] is String && HcType.parse(x['type']) != null)
            HcAppliance(
                haId: x['haId'] as String,
                type: HcType.parse(x['type'])!,
                name: x['name'] is String ? x['name'] as String : '',
                brand: x['brand'] is String ? x['brand'] as String : '',
                connected: x['connected'] != false),
    ];
    _list = found;
    _listReadUtc = _now();
    return found;
  }

  /// The Home Connect appliance for [a] in [config] (the user's pick, or
  /// the only one), with its fresh "connected" from the account; null when
  /// there is none, several and none picked, or the account no longer has
  /// it.
  Future<HcAppliance?> applianceFor(
      ApplianceId a, HomeConnectConfig config) async {
    final kept = config.applianceFor(a);
    if (kept == null) return null;
    final list = await appliances();
    return list.where((x) => x.haId == kept.haId).firstOrNull;
  }

  /// The state of [x]: its status, and its active program (waiting or
  /// running) or the selected one (ready). A read within [hcReadGap]
  /// gives the last one again; with [force] (a tap on "Opnieuw lezen")
  /// only within [hcForcedReadGap].
  Future<HcState> read(HcAppliance x, {bool force = false}) async {
    final cached = _cache[x.haId];
    if (cached != null &&
        _kept(cached.readUtc, force ? hcForcedReadGap : hcReadGap)) {
      return cached;
    }
    if (!x.connected) {
      return _cache[x.haId] = HcState(
          appliance: x, status: const HcStatus({}), readUtc: _now());
    }
    final base = '/api/homeappliances/${Uri.encodeComponent(x.haId)}';
    final data = await _getData('$base/status');
    final status = HcStatus.fromList(data is Map ? data['status'] : null);
    final s = status.operationState;
    HcProgram? program;
    if (s == 'DelayedStart' || s == 'Run' || s == 'Ready') {
      try {
        program = HcProgram.fromData(await _getData(
            s == 'Ready' ? '$base/programs/selected' : '$base/programs/active'));
      } on HcError {
        program = null; // no program (selected) now
      }
    }
    return _cache[x.haId] =
        HcState(appliance: x, status: status, program: program, readUtc: _now());
  }

  // ---- Set (after a tap and a confirm only) ----

  /// Sets the selected program of [x] to end at [targetUtc] (washer,
  /// dryer, washer-dryer: FinishInRelative) or to start then (dishwasher:
  /// StartInRelative), §14 stap 2. Reads the status and the selected
  /// program fresh first and sends nothing while anything is missing
  /// ([HcSetResult.blocks]). The limits come from
  /// GET …/programs/available/{key} (§1.4); else the documented example
  /// (step 60 s). Afterwards it reads the state again. Throws [HcError]
  /// with the API's own words when Home Connect refuses. Nothing is sent
  /// for a machine the account no longer has.
  ///
  /// [startUtc]: the advised start. For a machine that sets its end, the
  /// end is then that start plus the selected program's own length when
  /// the machine gives one ([hcProgramLength]), so it starts at the
  /// advice even when the program runs longer than the app thinks.
  Future<HcSetResult> setTime(HcAppliance x, DateTime targetUtc,
      {DateTime? startUtc}) async {
    _cache.remove(x.haId);
    final fresh = (await appliances(force: true))
        .where((a) => a.haId == x.haId)
        .firstOrNull;
    if (fresh == null) {
      return const HcSetResult(blocks: [HcBlock.notInAccount]);
    }
    final ha = fresh;
    final base = '/api/homeappliances/${Uri.encodeComponent(ha.haId)}';
    if (!ha.connected) {
      return const HcSetResult(blocks: [HcBlock.notConnected]);
    }
    final data = await _getData('$base/status');
    final status = HcStatus.fromList(data is Map ? data['status'] : null);
    HcProgram? selected;
    try {
      selected = HcProgram.fromData(await _getData('$base/programs/selected'));
    } on HcError {
      selected = null;
    }
    final blocks = hcBlocks(
        connected: ha.connected, status: status, programKey: selected?.key);
    if (blocks.isNotEmpty) return HcSetResult(blocks: blocks);
    final key = selected!.key;
    final option = ha.type.delayOption;
    var limits = ha.type.fallbackConstraints;
    try {
      final av = await _getData(
          '$base/programs/available/${Uri.encodeComponent(key)}');
      final opts = av is Map ? av['options'] : null;
      if (opts is List) {
        for (final o in opts) {
          if (o is Map && o['key'] == option) {
            limits = HcConstraints.from(o['constraints'], limits);
          }
        }
      }
    } on HcError {
      // No limits given: the documented example (step 60 s).
    }
    final length = hcProgramLength(selected);
    final target = ha.type.setsEnd && startUtc != null && length != null
        ? startUtc.add(length)
        : targetUtc;
    final seconds = hcDelaySeconds(target.difference(_now()), limits);
    final r = await _api('PUT', '$base/programs/active',
        json: jsonEncode(hcStartBody(key, option, seconds)));
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw HcError(r.statusCode, errorText(r));
    }
    String? state;
    try {
      final after = await _getData('$base/status');
      state = HcStatus.fromList(after is Map ? after['status'] : null)
          .operationState;
    } on HcError {
      state = null;
    }
    return HcSetResult(state: state, seconds: seconds);
  }

  /// Unlink: the tokens and picks leave the phone.
  Future<void> unlink() async {
    hcForgetReads();
    await store.delete();
  }
}

/// How the screens make a [HomeConnectService]; tests swap it for one
/// with a fake client.
HomeConnectService Function() makeHomeConnectService = HomeConnectService.new;
