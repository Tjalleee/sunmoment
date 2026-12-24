import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show ruleRevocationsEnabled;
import '../sync/crypto.dart';
import 'net_log.dart';
import 'os_http.dart';
import '../core/place_clock.dart' show utcNow;

/// Masterplan R4 (batch 10, "noodrem"): one small signed file on the CDN
/// that withdraws rule ids from the regelboek. No rules come from afar
/// (besluit 4): the list can only take a rule away, never add or change
/// one. A withdrawn rule counts as not in force (core/regelboek.dart
/// [RuleMeta.inForce]); the app then says what it says without the rule.
///
/// Fail-safe: offline, a bad signature, an unreadable file or an older
/// list change nothing; the last verified list stays (none: nothing is
/// withdrawn). Sends nothing about the user (NetSent.nothing).
///
/// The signature is checked behind the crypto door (sync/crypto.dart:
/// CryptoKit on iOS).
///
/// File: `{"payload": "<base64 of JSON>", "sig": "<base64 Ed25519>"}`,
/// payload `{"seq": 3, "revoked": ["plug-dk"], "expires":
/// "2027-01-22T00:00:00Z"}`; [seq] only goes up.
///
/// Security review of 23 December 2026 (open source, §3.1):
/// - [kRuleRevocationsMinSeq] is in the build: a list with a lower number
///   is never accepted, also not by a new installation that has seen no
///   list yet. So an old, validly signed list cannot be played back to
///   it (it could only withdraw rules that were put back since).
/// - "expires" (optional; UTC, ISO 8601): after it the list still counts
///   (withdrawn = the app says less, never something untrue; and a newer
///   list may simply not be reachable), but "Wat deed de app online?"
///   says that the list is out of date ([ruleRevocationsExpiredSince]),
///   so a list held back on the way (a "freeze") is seen. A list
///   without it never expires (the lists of before).
///
/// The URL and public key are not filled in yet (the owner makes the key
/// pair and hosts the file); empty means: never fetched.
const ruleRevocationsUrl = String.fromEnvironment('RULE_REVOCATIONS_URL');

/// Base64 of the 32-byte Ed25519 public key.
const ruleRevocationsKey = String.fromEnvironment('RULE_REVOCATIONS_KEY');

/// The key and URL in use ([ruleRevocationsKey], [ruleRevocationsUrl]);
/// tests set them ([debugRuleRevocations]).
String _key = ruleRevocationsKey;
String _url = ruleRevocationsUrl;

/// Tests only: the public key and URL the defaults use.
void debugRuleRevocations({required String key, required String url}) {
  _key = key;
  _url = url;
}

/// The lowest list number this build accepts (review of 23 December
/// 2026, §3.1). Raise it at a release to the number of the newest list
/// on the CDN then (`noodrem.py teken` prints the line); a build can also
/// get it with `--dart-define=RULE_REVOCATIONS_MIN_SEQ=<n>`. 0: no list
/// has been published yet.
const kRuleRevocationsMinSeq =
    int.fromEnvironment('RULE_REVOCATIONS_MIN_SEQ', defaultValue: 0);

/// The minimum in use ([kRuleRevocationsMinSeq]); tests set it
/// ([debugRuleRevocationsMinSeq]).
int _minSeq = kRuleRevocationsMinSeq;

/// Tests only: the minimum list number.
void debugRuleRevocationsMinSeq(int seq) => _minSeq = seq;

const _prefsKey = 'rule_revocations_v1';

/// When the list was last asked for (UTC, ISO 8601), also when that
/// failed: app starts and morning runs close together ask once.
const _checkedKey = 'rule_revocations_checked_v1';

/// How long after the last ask [refreshRuleRevocations] does not ask
/// again. A withdrawal still reaches every phone within the day.
const kRuleRevocationsMinInterval = Duration(hours: 6);
final _idPattern = RegExp(r'^[a-z0-9_\-]{1,64}$');
const _maxIds = 500;

/// The rule ids withdrawn now (the last verified list).
Set<String> get revokedRuleIds => _revoked;
Set<String> _revoked = const {};
int _seq = -1;
DateTime? _expires;

/// When the list in use expired (UTC), or null: no list, a list without
/// an expiry, or one that has not expired at [now]. It still counts; the
/// screen "Wat deed de app online?" says so (ui/net_log_screen.dart).
DateTime? ruleRevocationsExpiredSince([DateTime? now]) {
  final e = _expires;
  if (e == null || _seq < 0) return null;
  return (now ?? utcNow()).isAfter(e) ? e : null;
}

/// Tests only.
void debugSetRevokedRuleIds(Set<String> ids,
    {int seq = 0, DateTime? expires}) {
  _revoked = ids;
  _seq = seq;
  _expires = expires;
  _ready = null;
}

/// The stored list, read once per isolate (the app at its start, the
/// morning task in its own isolate, where main() does not run). Await it
/// before [refreshRuleRevocations]: a fetched list is compared with the
/// stored one, so an older list from the network never replaces it.
/// Never throws.
Future<void> ruleRevocationsReady() => _ready ??= loadRuleRevocations();
Future<void>? _ready;

/// The list in [payload] when [sig] is a valid signature of it under
/// [publicKey] (all base64), else null. [expires]: the payload's
/// "expires" (UTC), null when it has none; a payload whose "expires" is
/// there but not a time is refused (a typo must not make a list that
/// never expires).
Future<({int seq, Set<String> ids, DateTime? expires})?> verifyRevocations(
    String payload, String sig, String publicKey) async {
  try {
    final bytes = base64.decode(payload);
    final ok = await SyncCrypto.instance.verifyEd25519(
        publicKey: base64.decode(publicKey),
        data: bytes,
        signature: base64.decode(sig));
    if (!ok) return null;
    final j = jsonDecode(utf8.decode(bytes));
    if (j is! Map) return null;
    final seq = j['seq'], list = j['revoked'];
    if (seq is! int || list is! List || list.length > _maxIds) return null;
    final ids = <String>{};
    for (final id in list) {
      if (id is! String || !_idPattern.hasMatch(id)) return null;
      ids.add(id);
    }
    DateTime? expires;
    if (j.containsKey('expires')) {
      final raw = j['expires'];
      // Only a time with its zone (…Z or ±hh:mm): never the phone's own.
      if (raw is! String ||
          !RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(raw)) {
        return null;
      }
      expires = DateTime.tryParse(raw)?.toUtc();
      if (expires == null) return null;
    }
    return (seq: seq, ids: ids, expires: expires);
  } catch (_) {
    return null;
  }
}

/// Reads the stored list (verified again). Never throws.
Future<void> loadRuleRevocations(
    {SharedPreferencesAsync? prefs, String? publicKey}) async {
  publicKey ??= _key;
  if (!ruleRevocationsEnabled || publicKey.isEmpty) return;
  try {
    final raw = await (prefs ?? SharedPreferencesAsync()).getString(_prefsKey);
    if (raw == null) return;
    await _accept(raw, publicKey, store: null);
  } catch (_) {}
}

/// Fetches the list and keeps it when it is valid and not older. Never
/// throws; on any failure the current list stays. At most once per
/// [minInterval] (an ask that failed counts too).
Future<void> refreshRuleRevocations(
    {http.Client? client,
    SharedPreferencesAsync? prefs,
    String? url,
    String? publicKey,
    Duration timeout = const Duration(seconds: 15),
    Duration minInterval = kRuleRevocationsMinInterval}) async {
  url ??= _url;
  publicKey ??= _key;
  if (!ruleRevocationsEnabled || url.isEmpty || publicKey.isEmpty) return;
  final store = prefs ?? SharedPreferencesAsync();
  try {
    final at = DateTime.tryParse(await store.getString(_checkedKey) ?? '');
    final age = at == null ? null : utcNow().difference(at);
    // A clock set back does not keep an old ask "recent".
    if (age != null && !age.isNegative && age < minInterval) return;
    await store.setString(_checkedKey, utcNow().toIso8601String());
  } catch (_) {
    // No storage: ask anyway.
  }
  final c = netLogged(
      client ?? osHttpClient(), NetService.ruleList, NetSent.nothing);
  try {
    // a25fix7 (privacy-3): the app's one User-Agent (R12 #18), as on
    // every other request the app makes itself.
    final r = await getWithTimeout(c, Uri.parse(url),
        headers: {'User-Agent': appUserAgent}, timeout: timeout);
    if (r.statusCode != 200 || r.bodyBytes.length > 64 * 1024) return;
    await _accept(utf8.decode(r.bodyBytes), publicKey,
        store: store);
  } catch (_) {
    // Offline or a broken file: keep what there is.
  } finally {
    if (client == null) c.close();
  }
}

Future<void> _accept(String raw, String publicKey,
    {required SharedPreferencesAsync? store}) async {
  final j = jsonDecode(raw);
  if (j is! Map || j['payload'] is! String || j['sig'] is! String) return;
  final v = await verifyRevocations(
      j['payload'] as String, j['sig'] as String, publicKey);
  // Never lower than what this phone has seen, nor than the build's
  // minimum (also for the stored list: one from before an update that
  // raised the minimum no longer counts).
  if (v == null || v.seq < _seq || v.seq < _minSeq) return;
  _revoked = Set.unmodifiable(v.ids);
  _seq = v.seq;
  _expires = v.expires;
  if (store != null) await store.setString(_prefsKey, raw);
}
