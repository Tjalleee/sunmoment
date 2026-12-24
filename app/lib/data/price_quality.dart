import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show priceEstimateEnabled;
import '../core/place_clock.dart' show utcNow;
import 'net_log.dart';
import 'os_http.dart';

/// How good our own price estimate is, per zone ([kPriceEstimate]): the
/// file `prijs/v1/schatting/kwaliteit.json` on the same CDN as the
/// estimate files (app/tool/prijsschatting writes it). The screen "Zo
/// maken we deze schatting" (ui/price_estimate_info.dart) shows it in
/// plain words, and it decides whether a zone gets an estimate at all.
///
/// FAIL CLOSED: no file, a file the app cannot read, another version, a
/// zone missing from it or a zone with "gepubliceerd": false: no estimate
/// for that zone ([estimatePublished] false, so [priceZoneFor] gives no
/// zone and the app plans on the sun, as in a country without hourly
/// prices). Fields the app does not know are ignored.
///
/// The file is the same for everyone: nothing about the user is sent
/// ([NetSent.nothing]).
///
/// Format (version 1):
/// `{"versie":1,"bijgewerkt":"2026-12-23","zones":{"NL":{"gepubliceerd":
/// true,"zeker":"middel","mae_eur_mwh":6.5,"mae_ct_kwh":0.65,
/// "top3_goedkoop_pct":80,"band_dekking_pct":80,"getoetst_op":"DK1, DK2
/// (analoog, 2023-2026)","methode":"nu-schatting","bronnen":["Energinet
/// (CC BY 4.0)", ...],"waarom_niet":null}}}`
const kPriceQualityPath = 'prijs/v1/schatting/kwaliteit.json';

/// The only version of the file this app reads.
const kPriceQualityVersion = 1;

/// How the estimate is made.
enum EstimateMethod {
  /// After the exchange's auction ("nu-schatting", Europe): the real
  /// price exists, we do not have it, so we estimate it from neighbours.
  nowcast,

  /// For days that have no price yet ("vooruit", e.g. Australia, New
  /// Zealand, Ontario): a forecast.
  ahead,
}

/// How sure the estimate is, as the file says it ("zeker").
enum EstimateCertainty { high, medium, low }

/// One zone of the quality file.
class ZoneQuality {
  /// "gepubliceerd": only true gives an estimate.
  final bool published;
  final EstimateMethod method;
  final EstimateCertainty? certainty;

  /// The mean error in EUR per MWh and cent per kWh (either may be
  /// missing; [errorCentPerKwh] gives the one to show).
  final double? maeEurMwh;
  final double? maeCtKwh;

  /// The share (0..100) of the 3 cheapest real hours of a day that are
  /// also among the 3 cheapest estimated hours.
  final double? top3CheapPct;

  /// The share (0..100) of real prices that fell inside the 80% band.
  final double? bandCoveragePct;

  /// Where it was measured ("DK1, DK2 (analoog, 2023-2026)"): data from
  /// the file, shown as it is.
  final String? testedOn;

  /// The sources as the file names them ("Energinet (CC BY 4.0)").
  final List<String> sources;

  const ZoneQuality({
    required this.published,
    required this.method,
    this.certainty,
    this.maeEurMwh,
    this.maeCtKwh,
    this.top3CheapPct,
    this.bandCoveragePct,
    this.testedOn,
    this.sources = const [],
  });

  /// The mean error in cent per kWh (10 EUR per MWh is 1 cent per kWh),
  /// or null.
  double? get errorCentPerKwh =>
      maeCtKwh ?? (maeEurMwh == null ? null : maeEurMwh! / 10);

  /// "8 van de 10" from a percentage: the nearest whole of ten, or null.
  static int? outOfTen(double? pct) =>
      pct == null ? null : (pct / 10).round().clamp(0, 10);

  /// One zone, or null when it is not a zone the app can read (then it
  /// counts as not published).
  static ZoneQuality? fromJson(Object? j) {
    if (j is! Map) return null;
    double? num_(Object? v) {
      if (v is! num) return null;
      final d = v.toDouble();
      return d.isFinite && d >= 0 ? d : null;
    }

    double? pct(Object? v) {
      final d = num_(v);
      return d == null || d > 100 ? null : d;
    }

    final method = switch (j['methode']) {
      'nu-schatting' => EstimateMethod.nowcast,
      'vooruit' => EstimateMethod.ahead,
      _ => null,
    };
    // A method the app does not know: it cannot explain it, so no
    // estimate.
    if (method == null) return null;
    final src = j['bronnen'];
    return ZoneQuality(
      published: j['gepubliceerd'] == true,
      method: method,
      certainty: switch (j['zeker']) {
        'hoog' => EstimateCertainty.high,
        'middel' => EstimateCertainty.medium,
        'laag' => EstimateCertainty.low,
        _ => null,
      },
      maeEurMwh: num_(j['mae_eur_mwh']),
      maeCtKwh: num_(j['mae_ct_kwh']),
      top3CheapPct: pct(j['top3_goedkoop_pct']),
      bandCoveragePct: pct(j['band_dekking_pct']),
      testedOn: j['getoetst_op'] is String &&
              (j['getoetst_op'] as String).trim().isNotEmpty
          ? (j['getoetst_op'] as String).trim()
          : null,
      sources: src is List
          ? [
              for (final s in src)
                if (s is String && s.trim().isNotEmpty) s.trim()
            ]
          : const [],
    );
  }
}

/// The whole quality file.
class PriceQuality {
  /// "bijgewerkt": the day the figures were last measured.
  final DateTime? updated;
  final Map<String, ZoneQuality> zones;
  const PriceQuality({this.updated, this.zones = const {}});

  /// The file in [body], or null when the app cannot read it (not JSON,
  /// another version, no zones).
  static PriceQuality? parse(String body) {
    try {
      final j = jsonDecode(body);
      if (j is! Map || j['versie'] != kPriceQualityVersion) return null;
      final z = j['zones'];
      if (z is! Map) return null;
      final zones = <String, ZoneQuality>{};
      for (final e in z.entries) {
        final q = ZoneQuality.fromJson(e.value);
        if (e.key is String && q != null) zones[e.key as String] = q;
      }
      final u = j['bijgewerkt'];
      return PriceQuality(
          updated: u is String ? DateTime.tryParse(u) : null, zones: zones);
    } catch (_) {
      return null;
    }
  }

  /// The zone [code] when it is published, else null.
  ZoneQuality? published(String code) {
    final q = zones[code];
    return q != null && q.published ? q : null;
  }
}

/// The quality file the app knows now (the last one read); null: none,
/// so no estimate anywhere.
PriceQuality? get priceQuality => _quality;
PriceQuality? _quality;

/// Whether the zone [code] may show our own estimate: the switch is on
/// and the quality file publishes the zone. Fail closed.
bool estimatePublished(String code) =>
    priceEstimateEnabled && _quality?.published(code) != null;

/// The published quality of [code], or null ([estimatePublished]).
ZoneQuality? zoneQuality(String code) =>
    priceEstimateEnabled ? _quality?.published(code) : null;

/// Tests only: the quality file the app knows.
void debugSetPriceQuality(PriceQuality? q) {
  _quality = q;
  _ready = Future.value();
}

const _prefsKey = 'price_quality_v1';

/// A stored copy older than this is no longer used: a zone taken off
/// ("gepubliceerd": false) must reach a phone that is offline for long.
const kPriceQualityMaxAge = Duration(days: 7);

/// How long after the last ask [refreshPriceQuality] does not ask again.
const kPriceQualityMinInterval = Duration(hours: 6);

/// The stored copy, read once per isolate (the app at its start, the
/// morning task in its own isolate). Never throws.
Future<void> priceQualityReady() => _ready ??= _load();
Future<void>? _ready;

Future<void> _load() async {
  if (!priceEstimateEnabled) return;
  try {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_prefsKey);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map;
    final at = DateTime.tryParse('${j['at']}');
    if (at == null || utcNow().difference(at) > kPriceQualityMaxAge) return;
    _quality = PriceQuality.parse(j['body'] as String);
  } catch (_) {
    _quality = null;
  }
}

/// Asks the CDN for the quality file ([kPriceQualityPath] below
/// [baseUrl]) at most every [kPriceQualityMinInterval] (unless [force]).
/// 200 with a readable file: kept and used. 404 or 410 (no file), or a
/// file the app cannot read: no estimate, and the stored copy is
/// dropped. No connection or a server error: the stored copy stays until
/// [kPriceQualityMaxAge]. Only with the switch on. Never throws.
Future<void> refreshPriceQuality(
    {required String baseUrl,
    http.Client? client,
    Duration timeout = const Duration(seconds: 8),
    bool force = false}) {
  if (!priceEstimateEnabled) return Future.value();
  // One ask at a time: the app's start and the plan in the app can ask
  // at the same moment (main.dart, pipeline.dart).
  return _asking ??= _refresh(
          baseUrl: baseUrl, client: client, timeout: timeout, force: force)
      .whenComplete(() => _asking = null);
}

Future<void>? _asking;

Future<void> _refresh(
    {required String baseUrl,
    http.Client? client,
    required Duration timeout,
    required bool force}) async {
  final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
  if (base.isEmpty) return;
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (!force && raw != null) {
      final at = DateTime.tryParse('${(jsonDecode(raw) as Map)['asked']}');
      if (at != null &&
          !at.isAfter(utcNow()) &&
          utcNow().difference(at) < kPriceQualityMinInterval) {
        return;
      }
    }
  } catch (_) {}
  final c = netLogged(
      client ?? osHttpClient(), NetService.prices, NetSent.nothing);
  try {
    final res = await getWithTimeout(c, Uri.parse('$base/$kPriceQualityPath'),
        headers: {'User-Agent': appUserAgent}, timeout: timeout);
    // A server error says nothing about the zones: the copy stays.
    if (res.statusCode != 200 &&
        res.statusCode != 404 &&
        res.statusCode != 410) {
      return;
    }
    final now = utcNow().toIso8601String();
    final q = res.statusCode == 200 ? PriceQuality.parse(res.body) : null;
    _quality = q;
    if (q == null) {
      await prefs?.remove(_prefsKey);
    } else {
      await prefs?.setString(
          _prefsKey, jsonEncode({'at': now, 'asked': now, 'body': res.body}));
    }
  } catch (_) {
    // No connection: the copy stays (its age still counts).
  } finally {
    if (client == null) c.close();
  }
}
