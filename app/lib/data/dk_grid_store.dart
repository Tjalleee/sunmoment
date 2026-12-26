import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/dk_grid.dart';
import '../core/place_clock.dart';
import '../feedback/error_log.dart';
import 'day_prices.dart';
import 'settings.dart';
import 'tibber_prices.dart' show tibberActive;
import 'net_log.dart';
import 'os_http.dart';

/// Denmark's grid tariff per grid company (core/dk_grid.dart), from
/// SunMoment's mirror on Bunny (app/tool/prijzen.py): the list of
/// companies (prijs/v1/net/index.json) for the picker in Settings, and the
/// picked company's file (`prijs/v1/net/<GLN>.json`), kept on the phone so
/// the plan works offline and in the background. The phone only asks for
/// the file of the company the user picked; no location is sent.
class DkGridStore {
  static const _key = 'dk_grid_file_v1';

  static Future<String?> Function() read =
      () => SharedPreferencesAsync().getString(_key);
  static Future<void> Function(String) write =
      (v) => SharedPreferencesAsync().setString(_key, v);
  static Future<void> Function() clear =
      () => SharedPreferencesAsync().remove(_key);

  /// Group AB (round 5): the last ask for a company's file that brought
  /// nothing usable (offline, a captive portal, a 404 or 500, a broken
  /// file), in this process. Before, such an ask left the kept file's
  /// time as it was, so every load of Today (also every tap that only
  /// redraws the plan) asked again and waited up to [refreshFor]'s
  /// time-out. Now [refreshFor] waits [kGridRetryAfter] after a failed
  /// ask when it has the company's tariff; a pick in Settings
  /// ([refresh]) always asks.
  static ({String id, DateTime atUtc})? _failed;

  /// Tests: forget the last failed ask.
  static void debugResetFailed() => _failed = null;

  /// The kept tariff, or null (none, or unreadable). Never throws.
  static Future<GridTariff?> load() async {
    try {
      final raw = await read();
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map;
      return GridTariff.parse(j['body'] as String);
    } catch (_) {
      return null;
    }
  }

  static Future<Map?> _kept() async {
    try {
      final raw = await read();
      return raw == null ? null : jsonDecode(raw) as Map;
    } catch (_) {
      return null;
    }
  }

  static String? _base() {
    final b = priceFilesUrl.replaceAll(RegExp(r'/+$'), '');
    return b.isEmpty ? null : b;
  }

  /// Whether the picker can be offered: Denmark and a mirror.
  static bool offered(Settings s) =>
      s.tariffPlace.iso == 'DK' && s.offGrid == null && _base() != null;

  /// The list of grid companies, or null (offline, no mirror, broken).
  static Future<List<GridCompany>?> fetchIndex(
      {Duration timeout = const Duration(seconds: 8)}) async {
    final base = _base();
    if (base == null) return null;
    final c = netLogged(
        priceHttpClient(), NetService.gridTariff, NetSent.nothing);
    try {
      final res = await getWithTimeout(
          c, Uri.parse('$base/prijs/v1/net/index.json'),
          headers: {'User-Agent': appUserAgent}, timeout: timeout);
      if (res.statusCode != 200) return null;
      return GridCompany.parseIndex(utf8.decode(res.bodyBytes));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// Fetches the file of [id] (asks "only if changed" when it has a copy)
  /// and keeps it. Returns the tariff now kept for [id], or null. Never
  /// throws.
  static Future<GridTariff?> refresh(String id,
      {Duration timeout = const Duration(seconds: 8)}) {
    // Group AG (round 6): one ask per company at a time. Today and the
    // startup pipeline both asked at every start once the kept file was
    // 12 hours old: two requests, two writes of the same file.
    final running = _refreshing[id];
    if (running != null) return running;
    late final Future<GridTariff?> f;
    f = _refresh(id, timeout: timeout).whenComplete(() {
      if (identical(_refreshing[id], f)) _refreshing.remove(id);
    });
    return _refreshing[id] = f;
  }

  static final _refreshing = <String, Future<GridTariff?>>{};

  static Future<GridTariff?> _refresh(String id,
      {required Duration timeout}) async {
    // Group A: never a path from an id that is not one (see validGridId).
    if (!validGridId(id)) return null;
    final base = _base();
    final kept = await _kept();
    GridTariff? copy() {
      try {
        final t = GridTariff.parse(kept!['body'] as String);
        return t.id == id ? t : null;
      } catch (_) {
        return null;
      }
    }

    if (base == null) return kept == null ? null : copy();
    void failed() => _failed = (id: id, atUtc: utcNow());
    final url = '$base/prijs/v1/net/$id.json';
    final same = kept != null && kept['url'] == url;
    final c = netLogged(
        priceHttpClient(), NetService.gridTariff, NetSent.gridCompany);
    // P032-3: only a value that looks like a content validator.
    // And only next to a copy that reads: "not changed" is no answer to a
    // damaged one.
    final tag = kept?['etag'];
    final sentTag =
        same && tag is String && copy() != null ? contentValidator(tag) : null;
    // A full phone cannot keep the file; the tariff is used all the same.
    Future<void> keep(Map<Object?, Object?> file) async {
      try {
        await write(jsonEncode(file));
      } catch (e) {
        await logError('keep.dkgrid', e, typeOnly: true);
      }
    }

    try {
      final res = await getWithTimeout(c, Uri.parse(url),
          headers: {
            'User-Agent': appUserAgent,
            'If-None-Match': ?sentTag,
          },
          timeout: timeout);
      if (res.statusCode == 304 && same) {
        // Checked now: the next ask waits [refreshFor]'s maxAge again
        // (without this, every open asked once the last change was 12
        // hours old).
        await keep({...kept, 'at': utcNow().toIso8601String()});
        _failed = null;
        return copy();
      }
      if (res.statusCode != 200) {
        failed();
        return same ? copy() : null;
      }
      final body = utf8.decode(res.bodyBytes);
      final t = GridTariff.parse(body);
      // A file for another id is no reason to drop the copy that fits.
      if (t.id != id) {
        failed();
        return same ? copy() : null;
      }
      _failed = null;
      await keep({
        'url': url,
        'body': body,
        'etag': ?res.headers['etag'],
        'at': utcNow().toIso8601String(),
      });
      return t;
    } catch (_) {
      failed();
      return same ? copy() : null;
    } finally {
      c.close();
    }
  }

  /// For [s]: the picked company's tariff, fetched when it is older than
  /// [maxAge] (the source changes at most daily), set on [s]. Nothing
  /// outside Denmark or without a pick.
  ///
  /// [wait]: how long the caller waits when a tariff of this company is
  /// here already; a later answer is then set on [s] when it comes. Null:
  /// until the answer.
  static Future<void> refreshFor(Settings s,
      {Duration timeout = const Duration(seconds: 8),
      Duration maxAge = const Duration(hours: 12),
      Duration? wait}) async {
    final id = s.dkGridId;
    if (id == null || !offered(s)) return;
    final kept = await _kept();
    final at = DateTime.tryParse('${kept?['at']}');
    final age = at == null ? null : utcNow().difference(at);
    // A clock set back must not keep an old file "fresh" until it catches up.
    final fresh = age != null &&
        !age.isNegative &&
        s.dkGridTariff?.id == id &&
        age < maxAge;
    if (fresh) return;
    // Group AB: not again within [kGridRetryAfter] of a failed ask (a
    // clock set back does not stretch the wait), while a tariff of this
    // company is here to plan with. Without one (picked while offline)
    // every load still asks.
    final f = _failed;
    if (f != null && f.id == id && s.dkGridTariff?.id == id) {
      final since = utcNow().difference(f.atUtc);
      if (!since.isNegative && since < kGridRetryAfter) return;
    }
    final ask = refresh(id, timeout: timeout).then((t) {
      if (t != null && s.dkGridId == id) s.dkGridTariff = t;
    });
    if (wait == null || s.dkGridTariff?.id != id) return ask;
    await ask.timeout(wait, onTimeout: () {});
  }
}

/// Group AB (round 5): how long [DkGridStore.refreshFor] waits after an
/// ask that brought nothing usable before it asks again. OWN CHOICE: as
/// long as Today waits before it fetches the forecast again by itself.
const kGridRetryAfter = Duration(minutes: 30);

/// For ranking the hourly prices ([rankHours]) in Denmark: the picked
/// company's grid tariff of the hour starting at a UTC moment, in EUR per
/// MWh. Null without a picked company (then 17–21 counts as expensive).
///
/// EIGEN-PRIJS: none with the own Tibber price: that is what the user
/// pays, all in (the grid included, through Tibber's own or third-party
/// part), as [Settings.allInHere] adds nothing to it either.
double? Function(DateTime utc)? gridAdderFor(Settings s) {
  if (tibberActive(s)) return null;
  final g = s.dkGridFor;
  if (g == null) return null;
  return (u) {
    // Update 1 (u1msg): fields only ([placeFields]), as the peak rule
    // beside it in rankHours.
    final p = g.priceAt(placeFields(u));
    return p == null ? null : dkkPerKwhInEurMwh(p);
  };
}
