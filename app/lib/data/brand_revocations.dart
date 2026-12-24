import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart'
    show deviceBrandsOffRemote, deviceLinkOn, weatherTilesUrl;
import '../core/place_clock.dart' show utcNow;
import 'net_log.dart';
import 'os_http.dart';

/// K9 (advice internal notes, step 5.9: "een
/// merk kunnen uitzetten zonder winkelbeoordeling"): one small public file
/// on our own CDN, in the same Bunny.net pull zone as the weather and the
/// price files ([weatherTilesUrl]), that turns linking brands OFF. It can
/// never turn a brand on, add a reader or change one: a key on it only
/// takes that brand out of [deviceLinkBrands] (config.dart
/// [deviceBrandsOffRemote]), so it is not offered and not read, and a
/// device linked with it says why on the devices screen.
///
/// File (source in the repo: app/cdn/koppelen/v1/merken-uit.json, checked
/// by tool/merken_uit.py and uploaded by .github/workflows/prijzen.yml):
/// `{"v": 1, "off": ["fronius_solar_api"]}`; keys as in
/// [kDeviceLinkBrands]. Other members (a "_comment") are ignored.
///
/// Fail-open (owner's rule: "geen lijst = niets uit"):
/// - no URL (tests, a build without WEATHER_TILES_URL): nothing is off;
/// - 404 (the file is not there): nothing is off, and the stored list is
///   forgotten;
/// - offline, a time-out, another status or a broken file: the last good
///   list stays (none: nothing is off).
/// Not signed, unlike the rule list (data/rule_revocations.dart): the file
/// can only switch brands off and comes over HTTPS from our own pull zone;
/// whoever could change it could already stop the weather and the prices.
///
/// Sends nothing about the user (NetSent.nothing: a public list, only the
/// IP address any server sees). Only asked in a build with linking
/// ([deviceLinkOn]).
const kBrandOffPath = 'koppelen/v1/merken-uit.json';

/// Where the file is: the weather pull zone. Empty: never asked. Tests set
/// it.
String brandOffBaseUrl = weatherTilesUrl;

const _prefsKey = 'brand_off_v1';

/// When the list was last asked for (UTC, ISO 8601), also when that
/// failed: starts close together ask once.
const _checkedKey = 'brand_off_checked_v1';

/// How long after the last ask [refreshBrandOff] does not ask again. A
/// brand turned off reaches every phone that opens the app within the day.
const kBrandOffMinInterval = Duration(hours: 6);

/// The biggest file read (a list of brand keys is far smaller).
const kBrandOffMaxBytes = 16 * 1024;

final _keyPattern = RegExp(r'^[A-Za-z0-9_]{1,40}$');
const _maxKeys = 200;

/// The brand keys in [body], or null when it is not a valid list (then the
/// last good list stays). Never throws.
Set<String>? parseBrandOff(String body) {
  try {
    final j = jsonDecode(body);
    if (j is! Map || j['v'] != 1) return null;
    final list = j['off'];
    if (list is! List || list.length > _maxKeys) return null;
    final keys = <String>{};
    for (final k in list) {
      if (k is! String || !_keyPattern.hasMatch(k)) return null;
      keys.add(k);
    }
    return Set.unmodifiable(keys);
  } catch (_) {
    return null;
  }
}

/// The stored list, read once per isolate. Await it before
/// [refreshBrandOff]. Never throws.
Future<void> brandOffReady() => _ready ??= loadBrandOff();
Future<void>? _ready;

/// Tests only: forget the stored-list read.
void debugResetBrandOff() {
  _ready = null;
  deviceBrandsOffRemote = const {};
}

/// Reads the stored list. Never throws.
Future<void> loadBrandOff({SharedPreferencesAsync? prefs}) async {
  if (!deviceLinkOn) return;
  try {
    final raw = await (prefs ?? SharedPreferencesAsync()).getString(_prefsKey);
    if (raw == null) return;
    final keys = parseBrandOff(raw);
    if (keys != null) deviceBrandsOffRemote = keys;
  } catch (_) {}
}

/// Fetches the list and keeps it when it is valid. Never throws. At most
/// once per [minInterval] (an ask that failed counts too).
Future<void> refreshBrandOff(
    {http.Client? client,
    SharedPreferencesAsync? prefs,
    String? baseUrl,
    Duration timeout = const Duration(seconds: 15),
    Duration minInterval = kBrandOffMinInterval}) async {
  final base = (baseUrl ?? brandOffBaseUrl).replaceAll(RegExp(r'/+$'), '');
  if (!deviceLinkOn || base.isEmpty) return;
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
      client ?? osHttpClient(), NetService.brandList, NetSent.nothing);
  try {
    final r = await getWithTimeout(c, Uri.parse('$base/$kBrandOffPath'),
        headers: {'User-Agent': appUserAgent}, timeout: timeout);
    if (r.statusCode == 404) {
      // No list: nothing is off.
      deviceBrandsOffRemote = const {};
      try {
        await store.remove(_prefsKey);
      } catch (_) {}
      return;
    }
    if (r.statusCode != 200 || r.bodyBytes.length > kBrandOffMaxBytes) return;
    final body = utf8.decode(r.bodyBytes);
    final keys = parseBrandOff(body);
    if (keys == null) return;
    deviceBrandsOffRemote = keys;
    try {
      await store.setString(_prefsKey, body);
    } catch (_) {}
  } catch (_) {
    // Offline or a broken answer: keep what there is.
  } finally {
    if (client == null) c.close();
  }
}
