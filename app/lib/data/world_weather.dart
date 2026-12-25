import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../core/off_main.dart';
import '../core/place_clock.dart';
import '../core/pv_model.dart' show directFromFlat, kDefaultWindMs;
import '../core/pv_system.dart';
import '../core/weather_source.dart';
import 'brightsky.dart';
import 'knmi_nl.dart';
import 'net_log.dart';
import 'os_http.dart';
import '../feedback/error_log.dart';

/// World weather from SunMoment's own files (weer/icon_tiles.py): the DWD
/// ICON global model, averaged per quarter-degree cell (v2, about 28 km;
/// v1: half a degree, about 55 km), stored at Bunny.net (a European
/// company) and delivered by its CDN. Licence: DWD, CC BY 4.0.
///
/// Privacy: the phone asks only for the pack of 10 x 10 degrees around its
/// town ("p_50_0" = 50..60 N, 0..10 E), never a coordinate, and picks its
/// own cell from it on the phone. Bunny.net sees the IP address, as with
/// any internet request.
///
/// Without [kFineWeather]: v2 first; when its pack is missing (an upload that does not write v2
/// yet: 404), of an unknown format or too old, the same pack from v1 (8
/// November 2026). App builds up to 55 read only v1, which stays as it was.
///
/// With [kFineWeather] ([fineWeatherEnabled]): v3 before v2 (one series per
/// 0.1 degree point, [fineWorldPack]), in the same packs of 10 x 10
/// degrees; v3 falls back to v2 the same way v2 falls back to v1.
class WorldTileSource implements WeatherSource {
  final http.Client _client;
  final String baseUrl;

  /// How long one request may take.
  final Duration timeout;

  /// Where the last pack's validators and the place's cell are kept
  /// ([WorldPackMemo]); tests use their own.
  final WorldPackStore _store;

  /// The same for the v3 packs ([kFineWeather]): their own key, so a
  /// switch between v3 and v2 never drops the other's memo. A test that
  /// gives its own [store] and no [fineStore] gets one in memory.
  final WorldPackStore _fineStore;

  /// The clock for the age check ([maxPackAge]); tests set it.
  final DateTime Function() _now;

  WorldTileSource(
      {http.Client? client,
      String? baseUrl,
      DateTime Function()? now,
      this.timeout = const Duration(seconds: 20),
      WorldPackStore? store,
      WorldPackStore? fineStore})
      : _client = netLogged(
            client ?? osHttpClient(), NetService.weatherFiles, NetSent.bigArea),
        baseUrl = baseUrl ?? weatherTilesUrl,
        _store = store ?? WorldPackStore.prefs,
        _fineStore = fineStore ??
            (store == null ? WorldPackStore.prefsFine : WorldPackStore.memory()),
        _now = now ?? DateTime.now;

  bool get enabled => baseUrl.isNotEmpty;

  /// The model run of the pack the last [forecast] delivered, if known.
  DateTime? lastRunUtc;

  /// Whether the pack the last [forecast] delivered was older than
  /// [packStaleAfter] (one upload missed): still usable, but a fresh
  /// forecast from another source goes first ([FallbackWeatherSource]).
  bool lastPackStale = false;

  /// The CDN's clock at the answer that delivered the last [forecast]
  /// (its `Date` header), if given: a better proof that the phone's clock
  /// is right than the model run ([forecastServedUtc]).
  DateTime? lastServedUtc;

  /// The KNMI hours of the cell the last [forecast] delivered (the
  /// pack's "k" field, [knmiCellSteps]; v3: the point's KNMI file,
  /// [fineKnmiBlock]), each marked [WeatherStep.knmi]; empty when the
  /// pack has none, and always with [kKnmiForecastNl] off (then "k" is not
  /// even read and no KNMI file is asked).
  List<WeatherStep> lastKnmiSteps = const [];

  /// The KNMI run (the "k" field's "f") of [lastKnmiSteps], null without
  /// KNMI hours (a25 weather-1: an old KNMI run is not spliced in).
  DateTime? lastKnmiRunUtc;

  /// This source's clock, in UTC (the one [lastPackStale] uses).
  DateTime nowUtc() => _now().toUtc();

  /// How many times [forecast] was asked (data/knmi_nl.dart: was this
  /// source already asked for this forecast?).
  int asked = 0;

  /// The pack version the last [forecast] came from (3, 2 or 1).
  int? lastVersion;

  /// The [FineSource] flags of the v3 point the last [forecast] delivered;
  /// null when it came from v2 or v1.
  int? lastFineSource;

  /// v1 and v2: DWD's ICON. v3: the services whose models made the
  /// point's hours ([FineSource], [weatherServicesOf]), as the v3 index's
  /// "source" (weer/fine_tiles.py, source_text).
  @override
  String get attribution {
    final flags = lastFineSource;
    if (flags == null) return 'Deutscher Wetterdienst (DWD), ICON';
    return [
      for (final name in weatherServicesOf(flags))
        switch (name) {
          'DMI' => 'DMI, HARMONIE DINI',
          'ECMWF' => 'ECMWF IFS open data',
          'NOAA' => 'NOAA HRRR',
          'MeteoSwiss' => 'MeteoSwiss, ICON-CH',
          _ => 'Deutscher Wetterdienst (DWD), ICON',
        }
    ].join('; ');
  }

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    asked++;
    lastKnmiSteps = const [];
    lastKnmiRunUtc = null;
    lastVersion = null;
    lastFineSource = null;
    if (!enabled) throw WeatherUnavailable('Geen wereldweer ingesteld');
    if (fineWeatherEnabled) {
      final List<WeatherStep>? v3;
      try {
        v3 =
            await _fromPack(fineWorldPack, latitude, longitude, lastTry: false);
      } on TimeoutException {
        // A slow line cannot bring a few hundred kB in time, but it can
        // bring the much smaller v2 pack: one more try, with half the time.
        // Any other network failure ends here, as before.
        final v2 = await _fromPack(
            worldPackVersions.first, latitude, longitude,
            lastTry: false, limit: timeout ~/ 2);
        if (v2 != null) return v2;
        rethrow;
      }
      if (v3 != null && !lastPackStale) return v3;
      // 28 November 2026 (kFineWeather on): a v3 pack that missed an
      // upload ([packStaleAfter]) while v2 or v1 is still renewed (v3 is
      // its own step in weer/icon_tiles.py and can fail alone): the
      // coarser but fresh pack first. A stale v3 stays the answer when
      // the others are no newer or cannot be had (no second error: v3
      // already gave a forecast). The same pack area, so nothing more is
      // said about the place.
      if (v3 != null) {
        final fine = _delivered(v3);
        for (final version in worldPackVersions) {
          try {
            final other =
                await _fromPack(version, latitude, longitude, lastTry: false);
            if (other == null) continue;
            final run = lastRunUtc, fineRun = fine.runUtc;
            if (!lastPackStale ||
                (run != null && fineRun != null && run.isAfter(fineRun))) {
              return other;
            }
            // A v2 as stale as v3 and no newer: v1 may still be fresh
            // (review of 4 December 2026: the loop stopped at v2).
            continue;
          } catch (_) {
            break;
          }
        }
        return _restore(fine);
      }
    }
    final v2 = await _fromPack(worldPackVersions.first, latitude, longitude,
        lastTry: false);
    if (v2 != null) return v2;
    return (await _fromPack(worldPackVersions.last, latitude, longitude,
        lastTry: true))!;
  }

  /// What the last [_fromPack] delivered, to give it back with [_restore]
  /// when a later try is not better.
  _Delivered _delivered(List<WeatherStep> steps) => (
        steps: steps,
        runUtc: lastRunUtc,
        version: lastVersion,
        fineSource: lastFineSource,
        servedUtc: lastServedUtc,
        stale: lastPackStale,
        knmiSteps: lastKnmiSteps,
        knmiRunUtc: lastKnmiRunUtc,
      );

  List<WeatherStep> _restore(_Delivered d) {
    lastRunUtc = d.runUtc;
    lastVersion = d.version;
    lastFineSource = d.fineSource;
    lastServedUtc = d.servedUtc;
    lastPackStale = d.stale;
    lastKnmiSteps = d.knmiSteps;
    lastKnmiRunUtc = d.knmiRunUtc;
    return d.steps;
  }

  /// The forecast from one version's pack. Not [lastTry]: null when that
  /// version cannot give one (status other than 200/304, unknown format,
  /// too old), so the next is tried; a network error is thrown as is (no
  /// second wait). [lastTry]: every failure is thrown.
  Future<List<WeatherStep>?> _fromPack(
      WorldPackVersion version, double latitude, double longitude,
      {required bool lastTry, Duration? limit}) async {
    final fine = version.v == fineWorldPack.v;
    final root = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final url = fine
        ? '$root/${version.dir}/${finePackName(latitude, longitude)}.bin'
        : '$root/${version.dir}/${packName(latitude, longitude)}.json';
    final (ci, cj) = fine
        ? finePointOf(latitude, longitude)
        : cellOf(latitude, longitude, version.res);
    final place = '${ci}_$cj';
    final store = fine ? _fineStore : _store;
    // The pack this phone already has, for this place: asked "only when
    // changed" (the CDN answers 304, a few hundred bytes instead of the
    // whole pack). Only values the CDN itself gave, and only when they look
    // like a validator of the content ([contentValidator], P032-3): an
    // ETag the server made per phone could otherwise link its requests.
    // The url holds the version, so a v1 memo never answers for v2.
    final memo = await store.read();
    // A kept point that does not read (cut off, damaged) sends no
    // validator: the CDN would answer "not changed" each time, with nothing
    // here to use, until the next upload.
    final known = memo != null &&
            memo.url == url &&
            memo.place == place &&
            _wholeCell(memo.cell, latitude, longitude)
        ? memo
        : null;
    // A-46 O1 (review 6, §19.9): stopped for real after [timeout].
    final res = await getWithTimeout(_client, Uri.parse(url), headers: {
      'User-Agent': appUserAgent,
      'If-None-Match': ?contentValidator(known?.etag),
      if (known?.lastModified case final lm? when httpDateUtc(lm) != null)
        'If-Modified-Since': lm,
    }, timeout: limit ?? timeout);
    // Update 2 (audit D82): the CDN's own clock. A phone a day or more
    // off would read the pack's days as other days ("today" is the
    // model's day after tomorrow): no forecast, as with Bright Sky.
    final off = notePhoneClock(res.headers['date'], _now().toUtc());
    if (off != null && off.abs() > kPhoneClockOff) throw PhoneClockOff(off);
    // KNMI (kKnmiForecastNl): read the cell's "k" field only with the
    // switch on; off, everything here is as before.
    final withKnmi = knmiForecastNlEnabled;
    try {
      final ({List<WeatherStep> steps, DateTime? runUtc}) pack;
      final Map<String, dynamic> cell;
      if (res.statusCode == 304 && known != null) {
        cell = known.cell;
        pack = cellStepsRun(known.cell, latitude, longitude,
            nowUtc: _now().toUtc());
      } else if (res.statusCode == 200) {
        // Parsed on another core (r4-m2, review 4, #40): a pack is up
        // to ~180 kB of JSON and only one cell of it is kept. v3: a few
        // hundred kB of packed numbers (some MB unpacked), one point kept.
        var picked = fine
            ? await pickFinePointInBackground(
                res.bodyBytes, latitude, longitude)
            : await pickWorldCellInBackground(res.body, latitude, longitude,
                version: version, knmi: withKnmi);
        // KNMI in v3 (29 November 2026): the point's hours of KNMI are in a
        // file of their own next to the pack (k_<pack>.bin), asked only
        // with the switch on and only when the point's flag says it is
        // there. Kept with the point, as v2 keeps its cell's "k".
        final src = picked['src'];
        if (fine && withKnmi && src is int && src & FineSource.knmi != 0) {
          final k = await _fineKnmi(root, version, latitude, longitude);
          if (k != null) picked = {...picked, 'k': k};
        }
        cell = picked;
        pack =
            cellStepsRun(picked, latitude, longitude, nowUtc: _now().toUtc());
        final etag = res.headers['etag'];
        final modified = res.headers['last-modified'];
        if (etag != null || modified != null) {
          await store.write(WorldPackMemo(
              url: url,
              place: place,
              etag: etag,
              lastModified: modified,
              cell: picked));
        }
      } else {
        throw WeatherUnavailable('Wereldweer gaf status ${res.statusCode}');
      }
      lastRunUtc = pack.runUtc;
      lastVersion = version.v;
      lastFineSource = fine && cell['src'] is int ? cell['src'] as int : null;
      lastServedUtc = httpDateUtc(res.headers['date']);
      // Update 2 (audit D81): how old the delivered pack is, on this
      // source's own clock, so a stale pack can wait behind a fresh one.
      // Review of 4 December 2026: a pack without a run is judged by its
      // first hour, as [cellStepsRun] does for [maxPackAge], so it can
      // still count as stale and wait behind a fresh source.
      final run = pack.runUtc ??
          (pack.steps.isEmpty ? null : pack.steps.first.startUtc);
      lastPackStale =
          run != null && _now().toUtc().difference(run) > packStaleAfter;
      if (withKnmi) {
        lastKnmiSteps = knmiCellSteps(cell, latitude, longitude);
        lastKnmiRunUtc =
            lastKnmiSteps.isEmpty ? null : lastKnmiSteps.first.startUtc;
      }
      return pack.steps;
    } catch (_) {
      if (lastTry) rethrow;
      return null;
    }
  }

  /// The KNMI hours of a v3 point from its KNMI file ([fineKnmiBlock]),
  /// or null: any failure here only means no KNMI, never no forecast.
  Future<Map<String, dynamic>?> _fineKnmi(String root,
      WorldPackVersion version, double latitude, double longitude) async {
    try {
      final name = finePackName(latitude, longitude).replaceFirst('p_', 'k_');
      // Review (Dec 2026): stopped for real at the time-out, as the pack
      // itself ([getWithTimeout]), not only no longer waited for.
      final res = await getWithTimeout(
          _client, Uri.parse('$root/${version.dir}/$name.bin'),
          headers: {'User-Agent': appUserAgent}, timeout: timeout);
      if (res.statusCode != 200) return null;
      final point =
          await pickFinePointInBackground(res.bodyBytes, latitude, longitude);
      return fineKnmiBlock(point);
    } catch (_) {
      return null;
    }
  }
}

/// A point of a v3 KNMI file (weer/fine_tiles.py, "KNMI files": the same
/// "bin1" format, KNMI's own run, every point with [FineSource.knmi]) in
/// the shape of the v2 cell's "k" field, which [knmiCellSteps] reads:
/// 'f' (the first hour), 'b', 'd' (W/m²) and 't' (tenths of a °C). Null
/// when the point is not marked as KNMI.
Map<String, dynamic>? fineKnmiBlock(Map<String, dynamic> point) {
  final src = point['src'];
  if (src is! int || src & FineSource.knmi == 0) return null;
  return {'f': point['first'], 'b': point['b'], 'd': point['d'], 't': point['t']};
}

/// One version of the world files: its folder and cells per degree.
typedef WorldPackVersion = ({String dir, int v, int res});

/// One delivered forecast with what [WorldTileSource] knew about it.
typedef _Delivered = ({
  List<WeatherStep> steps,
  DateTime? runUtc,
  int? version,
  int? fineSource,
  DateTime? servedUtc,
  bool stale,
  List<WeatherStep> knmiSteps,
  DateTime? knmiRunUtc,
});

/// The versions the app reads, the finest first: v2 quarter-degree cells
/// (about 28 km), v1 half-degree cells (about 55 km). Both in the same
/// packs of 10 x 10 degrees.
const List<WorldPackVersion> worldPackVersions = [
  (dir: 'v2', v: 2, res: 4),
  (dir: 'v1', v: 1, res: 2),
];

/// The last world pack's validators (ETag, Last-Modified) and the one cell
/// of it this place uses (about 1.5 kB, not the whole pack of up to ±125 kB).
class WorldPackMemo {
  final String url;

  /// The place's own cell ("ci_cj"): another town in the same pack asks
  /// for the whole pack again.
  final String place;
  final String? etag;
  final String? lastModified;

  /// 'run', 'first' and the cell's 'b', 'd', 't' ([cellStepsRun]).
  final Map<String, dynamic> cell;

  const WorldPackMemo(
      {required this.url,
      required this.place,
      required this.cell,
      this.etag,
      this.lastModified});

  Map<String, dynamic> toJson() => {
        'url': url,
        'place': place,
        if (etag != null) 'etag': etag,
        if (lastModified != null) 'lm': lastModified,
        'cell': cell,
      };

  static WorldPackMemo? fromJson(Object? j) {
    if (j is! Map) return null;
    final cell = j['cell'];
    if (j['url'] is! String || j['place'] is! String || cell is! Map) {
      return null;
    }
    return WorldPackMemo(
        url: j['url'] as String,
        place: j['place'] as String,
        etag: j['etag'] as String?,
        lastModified: j['lm'] as String?,
        cell: cell.cast<String, dynamic>());
  }
}

/// Where [WorldPackMemo] lives. Never fails: without storage (tests, a
/// broken file) the pack is simply fetched in full.
class WorldPackStore {
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  const WorldPackStore(this._read, this._write);

  /// The v1 and v2 packs' memo. The "v1" is the key's first version, not
  /// the pack version (the memo holds the pack's url, so v1 and v2 share
  /// it); renamed, every phone would fetch its pack in full once and the
  /// key in phone_move.dart and profiles.dart would have to follow.
  static const _key = 'world_pack_v1';

  /// The v3 packs' memo ([kFineWeather]).
  static const _fineKey = 'world_pack_v3';

  /// In the app's shared preferences.
  static final prefs = _inPrefs(_key);

  /// The v3 packs' memo in the app's shared preferences.
  static final prefsFine = _inPrefs(_fineKey);

  static WorldPackStore _inPrefs(String key) => WorldPackStore(
      () => SharedPreferencesAsync().getString(key),
      (v) => SharedPreferencesAsync().setString(key, v));

  /// Kept in memory only (tests).
  factory WorldPackStore.memory() {
    String? value;
    return WorldPackStore(() async => value, (v) async => value = v);
  }

  Future<WorldPackMemo?> read() async {
    try {
      final raw = await _read();
      return raw == null ? null : WorldPackMemo.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(WorldPackMemo memo) async {
    try {
      await _write(jsonEncode(memo.toJson()));
    } catch (e) {
      await logError('keep.weather', e, typeOnly: true);
    }
  }
}

/// The cell of a place: its south-west corner times [res], the cells per
/// degree (2: half a degree, v1; 4: a quarter, v2).
(int, int) cellOf(double lat, double lon, [int res = 2]) =>
    ((lat * res).floor(), (lon * res).floor());

/// The pack (10 x 10 degrees) that holds a place's cell; the same for
/// every version.
String packName(double lat, double lon) {
  final (i, j) = cellOf(lat, lon);
  return 'p_${(i / 20).floor() * 10}_${(j / 20).floor() * 10}';
}

/// v3 ([kFineWeather], weer/fine_tiles.py): one series per 0.1 degree
/// point, in the same packs of 10 x 10 degrees. Binary ("bin1"), packed
/// with gzip, at `<base>/v3/p_<lat10>_<lon10>.bin`.
const WorldPackVersion fineWorldPack = (dir: 'v3', v: 3, res: 10);

/// How many points (0.1 degree) next to its own a place may borrow its v3
/// weather from, when its own point is not in the pack (a place that is
/// not in the app's lists).
const maxFinePointsAway = 2;

/// The v3 point of a place: its coordinates times 10, ROUNDED (half away
/// from zero), not floored: the app keeps a place rounded to 0.1 degree
/// (roundToCell), and 52.1 * 10 can be 520.99999. The same rule as
/// weer/fine_tiles.py, checked by the one shared file
/// test/fixtures/weer_v3_points.json.
(int, int) finePointOf(double lat, double lon) =>
    ((lat * 10).round(), (lon * 10).round());

/// The v3 pack of a place: floor(point / 100) * 10 per axis. Near a pack
/// border this can be another pack than [packName]'s (49.96 N is point
/// 500, so pack 50; v1 and v2 put it in pack 40).
String finePackName(double lat, double lon) {
  final (i, j) = finePointOf(lat, lon);
  return 'p_${_floorDiv(i, 100) * 10}_${_floorDiv(j, 100) * 10}';
}

/// Floor division for a positive [b] (Dart's ~/ truncates toward zero).
int _floorDiv(int a, int b) => (a - a % b) ~/ b;

/// The source flags of a v3 point (the pack's source byte): which models
/// made its hours.
abstract final class FineSource {
  static const iconGlobal = 1;
  static const iconEu = 2;
  static const iconD2 = 4;

  /// KNMI (29 November 2026): not in the pack's own hours, but "this
  /// point has KNMI hours in `k_<pack>.bin`" (weer/fine_tiles.py). Read
  /// only with [kKnmiForecastNl]; older app versions ignore it.
  static const knmi = 8;

  /// ECMWF IFS open data (weer/ecmwf_ifs.py, only with ECMWF_IFS=1).
  static const ecmwfIfs = 16;

  /// NOAA HRRR, United States (weer/noaa_hrrr.py, only with NOAA_HRRR=1).
  static const noaaHrrr = 32;

  /// MeteoSwiss ICON-CH1/CH2, the Alps (weer/icon_ch.py, only with
  /// ICON_CH=1; 30 November 2026). Credited only with
  /// [kMeteoSwissWeather].
  static const meteoSwiss = 64;

  /// DMI HARMONIE DINI (weer/dmi_dini.py, only with DMI_DINI=1).
  static const dmiDini = 128;

  /// The ICON models (DWD).
  static const dwd = iconGlobal | iconEu | iconD2;
}

/// The weather services whose data made a forecast, by their own short
/// names (the same in every language), for the source line and the
/// credits (CC BY 4.0 and the ECMWF Terms of Use ask for the source where
/// its data is used; internal notes). [flags]: the v3 point's
/// [FineSource] flags; null or 0 (v1, v2, Bright Sky, a forecast kept from
/// before 28 November 2026): DWD only. The KNMI bit is not read here:
/// KNMI's hours are marked per hour ([WeatherStep.knmi]).
List<String> weatherServicesOf(int? flags) {
  final f = flags ?? 0;
  final names = [
    if (f & FineSource.dwd != 0) 'DWD',
    if (f & FineSource.dmiDini != 0) 'DMI',
    if (f & FineSource.ecmwfIfs != 0) 'ECMWF',
    if (f & FineSource.noaaHrrr != 0) 'NOAA',
    if (f & FineSource.meteoSwiss != 0 && meteoSwissWeatherEnabled)
      'MeteoSwiss',
  ];
  return names.isEmpty ? const ['DWD'] : names;
}

const _fineHeader = 17;

/// The part of a v3 pack one place needs, in the shape of [pickWorldCell]
/// so [cellStepsRun] reads it as it reads v1 and v2: 'run', 'first', and
/// the point's 'b', 'd' (W/m²) and 't' (tenths of a °C), plus 'src' (its
/// [FineSource] flags). The place's own point, or the nearest within
/// [maxFinePointsAway]. [body] may still be gzip-packed (the file is; a
/// client that undid it, as iOS does with Content-Encoding, gives it
/// unpacked). Anything else: [WeatherUnavailable].
Map<String, dynamic> pickFinePoint(Uint8List body, double lat, double lon) {
  try {
    return _pickFinePoint(body, lat, lon);
  } on WeatherUnavailable {
    rethrow;
  } catch (_) {
    throw WeatherUnavailable('Onleesbaar wereldweerpakket');
  }
}

Map<String, dynamic> _pickFinePoint(Uint8List body, double lat, double lon) {
  var raw = body;
  if (raw.length >= 2 && raw[0] == 0x1f && raw[1] == 0x8b) {
    raw = Uint8List.fromList(gzip.decode(raw));
  }
  // "SM3", format 1.
  if (raw.length < _fineHeader ||
      raw[0] != 0x53 ||
      raw[1] != 0x4d ||
      raw[2] != 0x33 ||
      raw[3] != 1) {
    throw WeatherUnavailable('Onbekend wereldweerformaat');
  }
  final data = ByteData.sublistView(raw);
  const le = Endian.little;
  final runHours = data.getUint32(4, le);
  final first = data.getInt16(8, le);
  final hours = data.getUint16(10, le);
  final n = data.getUint32(12, le);
  if (data.getUint8(16) != 3) {
    throw WeatherUnavailable('Onbekend wereldweerformaat');
  }
  if (n == 0 || hours == 0) throw WeatherUnavailable('Leeg wereldweerpakket');
  if (raw.length != _fineHeader + 5 * n + 3 * 2 * n * hours) {
    throw WeatherUnavailable('Onleesbaar wereldweerpakket');
  }
  final (pi, pj) = finePointOf(lat, lon);
  var best = -1;
  var bestD = 1 << 30;
  for (var k = 0; k < n; k++) {
    final o = _fineHeader + 5 * k;
    final di = data.getInt16(o, le) - pi;
    final dj = data.getInt16(o + 2, le) - pj;
    if (di == 0 && dj == 0) {
      best = k;
      break;
    }
    if (di.abs() > maxFinePointsAway || dj.abs() > maxFinePointsAway) continue;
    final d = di * di + dj * dj;
    if (d < bestD) {
      bestD = d;
      best = k;
    }
  }
  if (best < 0) {
    throw WeatherUnavailable('Geen wereldweer dicht bij deze plaats');
  }
  // Per field, per hour, per point: in hour 0 the value, then the change
  // from the point's previous hour (weer/fine_tiles.py).
  List<int> series(int field, int step) {
    var o = _fineHeader + 5 * n + 2 * (field * hours * n + best);
    var q = 0;
    final out = List<int>.filled(hours, 0);
    for (var h = 0; h < hours; h++, o += 2 * n) {
      q += data.getInt16(o, le);
      out[h] = q * step;
    }
    return out;
  }

  final run = DateTime.utc(1970).add(Duration(hours: runHours));
  return {
    'run': run.toIso8601String(),
    'first': run.add(Duration(hours: first)).toIso8601String(),
    'b': series(0, 5), // steps of 5 W/m²
    'd': series(1, 5),
    't': series(2, 2), // steps of 0.2 °C, in tenths
    'src': data.getUint8(_fineHeader + 5 * best + 4),
  };
}

/// [pickFinePoint] on another core (as [pickWorldCellInBackground]): a v3
/// pack is unpacked and searched there, and only one point comes back.
Future<Map<String, dynamic>> pickFinePointInBackground(
    Uint8List body, double lat, double lon,
    {bool? force}) {
  if (body.length < 4 * 1024 && force != true) {
    return Future.sync(() => pickFinePoint(body, lat, lon));
  }
  return runOffMain(() => pickFinePoint(body, lat, lon),
      force: force, onThisCore: (e) => e is! WeatherUnavailable);
}

/// How old a pack's model run may be. New runs come twice a day and are
/// ready about 4 hours later (weer.yml: cron 04:25 and 16:25 UTC, retries
/// at 10:25 and 22:25), so a pack is about 16.5 h old when the next one
/// lands, plus the upload's own delay: up to about 25 h (the figure the
/// watcher's 27 h rests on, tool/data_versheid.py). An older one means the upload has stopped: then the app must not
/// show a days-old forecast as if it were new (review of 25 October 2026).
///
/// Review 6, §19.2 (product decision of 12 November 2026): 72 hours, was 48.
/// A run looks 120 hours ahead (weer/icon_tiles.py), so a pack of 72 hours
/// still holds 48 hours ahead: the rest of today and all of tomorrow in
/// every time zone (tomorrow ends at most 48 h from now); from [packStaleAfter] on the app says
/// it is an old forecast, with the run's time. Showing nothing is worse
/// for the user than showing an old forecast that says so.
const maxPackAge = Duration(hours: 72);

/// From this age on a pack is still used, but no longer as new: one upload
/// was missed. Uploads run hours after their cron time (weer.yml), so a
/// pack is normally up to about 25 h old (see [maxPackAge]); 30 h means one was skipped. The app then shows the forecast with its model run's time,
/// as it does an old forecast from the cache ([forecastStamp]).
const packStaleAfter = Duration(hours: 30);

/// Steps from one pack: the place's own cell, or the nearest cell in the
/// pack when its own is missing.
List<WeatherStep> parseWorldPack(String body, double lat, double lon,
        {DateTime? nowUtc}) =>
    parseWorldPackRun(body, lat, lon, nowUtc: nowUtc).steps;

/// [parseWorldPack], with the pack's model run (null when the pack has none).
({List<WeatherStep> steps, DateTime? runUtc}) parseWorldPackRun(
        String body, double lat, double lon,
        {DateTime? nowUtc}) =>
    cellStepsRun(pickWorldCell(body, lat, lon), lat, lon, nowUtc: nowUtc);

/// The part of a pack one place needs: its model run ('run'), the first
/// hour ('first') and its cell's values ('b', 'd', 't'). The place's own
/// cell, or the nearest cell in the pack when its own is missing. The pack
/// must be of [version] when given, else of any version in
/// [worldPackVersions]; the cells per degree come from the pack ("res"; v1
/// has none and is 2).
///
/// [knmi] (only with [kKnmiForecastNl]): the cell's KNMI hours ("k",
/// weer/knmi_harmonie.py) are kept too, when the pack has them.
Map<String, dynamic> pickWorldCell(String body, double lat, double lon,
    {WorldPackVersion? version, bool knmi = false}) {
  // Logica-ronde 5: a pack of another shape is "no weather" from this
  // source, never another kind of error (which also made the parse run a
  // second time on this core, [pickWorldCellInBackground]).
  try {
    return _pickWorldCell(body, lat, lon, version: version, knmi: knmi);
  } on WeatherUnavailable {
    rethrow;
  } catch (_) {
    throw WeatherUnavailable('Onleesbaar wereldweerpakket');
  }
}

Map<String, dynamic> _pickWorldCell(String body, double lat, double lon,
    {WorldPackVersion? version, bool knmi = false}) {
  final data = jsonDecode(body) as Map<String, dynamic>;
  final res = data['v'] == 1 ? 2 : data['res'];
  final known = [
    for (final w in version == null ? worldPackVersions : [version])
      if (data['v'] == w.v && res == w.res) w
  ];
  if (known.isEmpty || res is! int) {
    throw WeatherUnavailable('Onbekend wereldweerformaat');
  }
  final cells = (data['cells'] as Map).cast<String, dynamic>();
  if (cells.isEmpty) throw WeatherUnavailable('Leeg wereldweerpakket');
  final (ci, cj) = cellOf(lat, lon, res);
  var key = '${ci}_$cj';
  if (!cells.containsKey(key)) {
    var best = double.infinity;
    for (final k in cells.keys) {
      final p = k.split('_');
      final di = int.parse(p[0]) - ci, dj = int.parse(p[1]) - cj;
      // Review 6, §19.5: a cell more than two cells away is another
      // place's weather; then this source cannot answer.
      if (di.abs() > maxCellsAway || dj.abs() > maxCellsAway) continue;
      final d = (di * di + dj * dj).toDouble();
      if (d < best) {
        best = d;
        key = k;
      }
    }
    if (best == double.infinity) {
      throw WeatherUnavailable('Geen wereldweer dicht bij deze plaats');
    }
  }
  final cell = (cells[key] as Map).cast<String, dynamic>();
  return {
    'run': data['run'],
    'first': data['first'],
    'b': cell['b'],
    'd': cell['d'],
    't': cell['t'],
    if (knmi && cell['k'] is Map) 'k': cell['k'],
  };
}

/// [pickWorldCell] on another core, for a big pack; a small one (or one
/// that cannot go) here. The same answer and the same errors.
Future<Map<String, dynamic>> pickWorldCellInBackground(
    String body, double lat, double lon,
    {WorldPackVersion? version, bool? force, bool knmi = false}) {
  if (body.length < 16 * 1024 && force != true) {
    return Future.sync(
        () => pickWorldCell(body, lat, lon, version: version, knmi: knmi));
  }
  return runOffMain(
      () => pickWorldCell(body, lat, lon, version: version, knmi: knmi),
      force: force, onThisCore: (e) => e is! WeatherUnavailable);
}

/// Review 6, §19.5: the limits for weather read from the net (world files
/// and Bright Sky). Sunlight on a flat surface in W/m², temperature in °C,
/// and how many hourly steps a forecast needs at least.
/// (The limits themselves, [sunlightOk] and [temperatureOk], are in
/// brightsky.dart.)
const minForecastHours = 24;

/// How many cells next to its own a place may borrow its weather from.
const maxCellsAway = 2;

/// The steps of one cell ([pickWorldCell]) and its model run. A run older
/// than [maxPackAge] is refused.
({List<WeatherStep> steps, DateTime? runUtc}) cellStepsRun(
    Map<String, dynamic> cell, double lat, double lon,
    {DateTime? nowUtc}) {
  try {
    return _cellStepsRun(cell, lat, lon, nowUtc: nowUtc);
  } on WeatherUnavailable {
    rethrow;
  } catch (_) {
    throw WeatherUnavailable('Onleesbare wereldweercel');
  }
}

({List<WeatherStep> steps, DateTime? runUtc}) _cellStepsRun(
    Map<String, dynamic> cell, double lat, double lon,
    {DateTime? nowUtc}) {
  final run = DateTime.tryParse('${cell['run']}')?.toUtc();
  final firstText = cell['first'] as String;
  final first = DateTime.parse(firstText).toUtc();
  // Review-091/092: the hours of a pack are whole UTC hours; a first hour
  // with minutes, or written without a UTC mark, is a damaged pack.
  if (!(firstText.endsWith('Z') || firstText.endsWith('+00:00')) ||
      first.minute != 0 ||
      first.second != 0 ||
      first.millisecond != 0) {
    throw WeatherUnavailable('Wereldweer met een vreemd eerste uur');
  }
  // Group A, angle 3: a cell without a readable model run (every pack
  // weer/icon_tiles.py writes has one) is judged by its first hour, so an
  // old pack cannot pass as new by leaving the run out.
  final made = run ?? first;
  final now = nowUtc ?? utcNow();
  if (now.difference(made) > maxPackAge) {
    throw WeatherUnavailable('Wereldweer is te oud ($made)');
  }
  // Cycle 3, group G (angle 68): a pack made more than a day after the
  // phone's now: the phone's date is behind, and the pack's hours are
  // not the days the phone calls today and tomorrow.
  if (made.difference(now) > kPhoneClockOff) {
    throw WeatherUnavailable('Wereldweer na de klok van de telefoon ($made)');
  }
  final b = (cell['b'] as List).cast<num>();
  final d = (cell['d'] as List).cast<num>();
  final t = (cell['t'] as List).cast<num>();
  // Review 6, §19.5: numbers that cannot be right make the whole source
  // unusable (the caller takes the other source or the cache), instead of
  // "14 kW from your roof".
  if (min(b.length, d.length) < minForecastHours) {
    throw WeatherUnavailable('Wereldweer te kort');
  }
  // Review-031: the generator writes every field over the same hours (as
  // knmiCellSteps already demands); a pack where they differ is damaged.
  if (b.length != d.length) {
    throw WeatherUnavailable('Wereldweer met ongelijke reeksen');
  }
  for (var k = 0; k < b.length && k < d.length; k++) {
    if (!sunlightOk(b[k]) || !sunlightOk(d[k]) || !sunlightOk(b[k] + d[k])) {
      throw WeatherUnavailable('Wereldweer met onmogelijke straling');
    }
    if (k < t.length && !temperatureOk(t[k] / 10)) {
      throw WeatherUnavailable('Wereldweer met onmogelijke temperatuur');
    }
  }
  final steps = <WeatherStep>[];
  for (var k = 0; k < b.length && k < d.length; k++) {
    final start = first.add(Duration(hours: k));
    final direct = max(0.0, b[k].toDouble());
    final diffuse = max(0.0, d[k].toDouble());
    final light = directFromFlat(
        direct, diffuse, start, const Duration(hours: 1), lat, lon);
    steps.add(WeatherStep(
      startUtc: start,
      duration: const Duration(hours: 1),
      ghi: direct + diffuse,
      dni: light.dni,
      dhi: light.dhi,
      temperatureC: k < t.length ? t[k] / 10 : 12,
      tempKnown: k < t.length,
      windMs: kDefaultWindMs,
    ));
  }
  // Ronde 5, groep V (V12): as Bright Sky (P058-0, [minBrightSkyHoursAhead]):
  // a pack whose hours end (nearly) before now is no forecast, even when
  // its run is young enough; then the next pack or Bright Sky is asked
  // instead of a day without a forecast.
  final hour = DateTime.utc(now.year, now.month, now.day, now.hour);
  final ahead = steps.where((s) => !s.startUtc.isBefore(hour)).length;
  if (ahead < minBrightSkyHoursAhead) {
    throw WeatherUnavailable('Wereldweer te kort vooruit');
  }
  return (steps: steps, runUtc: run);
}

/// Whether a kept [cell] still reads, apart from its age: judged on its own
/// first hour, so an old but whole one counts as whole.
bool _wholeCell(Map<String, dynamic> cell, double lat, double lon) {
  try {
    _cellStepsRun(cell, lat, lon,
        nowUtc: DateTime.parse(cell['first'] as String).toUtc());
    return true;
  } catch (_) {
    return false;
  }
}

/// The KNMI hours of one cell ([pickWorldCell] with knmi): the pack's "k"
/// field {"f": first hour, "b", "d": W/m², "t": tenths °C}
/// (weer/knmi_harmonie.py), as steps marked [WeatherStep.knmi], made the
/// same way as the cell's own hours. Empty when there is none, or when
/// anything in it cannot be right: KNMI is an extra, never a failure.
List<WeatherStep> knmiCellSteps(
    Map<String, dynamic> cell, double lat, double lon) {
  final k = cell['k'];
  if (k is! Map) return const [];
  try {
    final first = DateTime.parse(k['f'] as String).toUtc();
    final b = (k['b'] as List).cast<num>();
    final d = (k['d'] as List).cast<num>();
    final t = (k['t'] as List).cast<num>();
    if (b.length != d.length || t.length != b.length) return const [];
    final steps = <WeatherStep>[];
    for (var i = 0; i < b.length; i++) {
      if (!sunlightOk(b[i]) ||
          !sunlightOk(d[i]) ||
          !sunlightOk(b[i] + d[i]) ||
          !temperatureOk(t[i] / 10)) {
        return const [];
      }
      final start = first.add(Duration(hours: i));
      final direct = max(0.0, b[i].toDouble());
      final diffuse = max(0.0, d[i].toDouble());
      final light = directFromFlat( // as [cellStepsRun]
          direct, diffuse, start, const Duration(hours: 1), lat, lon);
      steps.add(WeatherStep(
        startUtc: start,
        duration: const Duration(hours: 1),
        ghi: direct + diffuse,
        dni: light.dni,
        dhi: light.dhi,
        temperatureC: t[i] / 10,
        windMs: kDefaultWindMs,
        knmi: true,
      ));
    }
    return steps;
  } catch (_) {
    return const [];
  }
}

/// Tries [first]; when it has no usable forecast, [second]. Which goes
/// first is the caller's choice ([weatherSourceFor]); since 10 December
/// 2026 ([kOwnWeatherFirst]) our own world files go first everywhere and
/// Bright Sky is the second (Review-094: this said Bright Sky first).
class FallbackWeatherSource implements WeatherSource {
  final WeatherSource first;
  final WeatherSource second;
  FallbackWeatherSource(this.first, this.second);

  String _attribution = '';
  @override
  String get attribution => _attribution.isEmpty ? first.attribution : _attribution;

  /// The model run of what the last [forecast] delivered, when it came from
  /// the world files; null for the stations (their forecast is current).
  DateTime? runUtc;

  /// GROUP-V (angle 211): the server's own moment of what the last
  /// [forecast] delivered ([forecastServedUtc]).
  DateTime? servedUtc;

  /// The [FineSource] flags of what the last [forecast] delivered, when
  /// it came from a v3 pack ([forecastModelsOf]); null otherwise.
  int? models;

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    Object? error;
    // Results that are not good enough to stop at, best first: a fresh
    // forecast with clouds only, then a stale world pack (update 2, audit
    // D81: a pack of 30 to 72 h lost to nothing, so a fresh Bright Sky
    // forecast was never asked; the stale pack also loses the message
    // times, so a fresh cloud-only forecast is the better one).
    ({
      List<WeatherStep> steps,
      DateTime? run,
      DateTime? served,
      String by,
      int? models
    })? clouds, stale;
    runUtc = null;
    servedUtc = null;
    models = null;
    for (final s in [first, second]) {
      if (s is WorldTileSource && !s.enabled) continue;
      try {
        final steps =
            await s.forecast(latitude: latitude, longitude: longitude, days: days);
        if (steps.isEmpty) {
          error ??= WeatherUnavailable('Geen zonverwachting');
          continue;
        }
        final got = (
          steps: steps,
          run: forecastRunUtc(s),
          served: forecastServedUtc(s),
          by: s.attribution,
          models: forecastModelsOf(s)
        );
        // A world pack that missed an upload: kept, the other asked.
        if (s is WorldTileSource && s.lastPackStale) {
          stale = got;
          error ??= WeatherUnavailable('Wereldweer is oud');
          continue;
        }
        // A station that only gives clouds is worse than the model, when
        // the model is there.
        final other = identical(s, first) ? second : null;
        if (other is WorldTileSource &&
            other.enabled &&
            mostlyEstimated(steps)) {
          clouds = got;
          error ??= WeatherUnavailable('Geen zonverwachting');
          continue;
        }
        _attribution = s.attribution;
        runUtc = got.run;
        servedUtc = got.served;
        models = got.models;
        return steps;
      } catch (e) {
        error = e;
      }
    }
    // Clouds only, or an old pack, is still better than nothing.
    final backup = clouds ?? stale;
    if (backup != null) {
      _attribution = backup.by;
      runUtc = backup.run;
      servedUtc = backup.served;
      models = backup.models;
      return backup.steps;
    }
    // What the last source threw, as it was (the caller tells no network
    // from no forecast by its type): an Exception or an Error.
    // ignore: only_throw_errors
    throw error ?? WeatherUnavailable('Geen weerbron');
  }
}

/// The model run of the forecast [source] last delivered, when known (the
/// world files); null for a forecast that is current (the stations).
DateTime? forecastRunUtc(WeatherSource source) => switch (source) {
      WorldTileSource s => s.lastRunUtc,
      FallbackWeatherSource s => s.runUtc,
      // KNMI hours replace part of the base forecast; its age is the base's.
      KnmiNlWeatherSource s => forecastRunUtc(s.inner),
      _ => null,
    };

/// The [FineSource] flags of the forecast [source] last delivered, when it
/// came from a v3 pack ([kFineWeather]); null for v1, v2 and the stations
/// (then DWD, [weatherServicesOf]).
int? forecastModelsOf(WeatherSource source) => switch (source) {
      WorldTileSource s => s.lastFineSource,
      FallbackWeatherSource s => s.models,
      KnmiNlWeatherSource s => forecastModelsOf(s.inner),
      _ => null,
    };

/// How to stamp the forecast [source] has just delivered: the time it
/// counts as fetched (for the cache and the widget's "bijgewerkt") and,
/// when it is a world pack older than [packStaleAfter], since when it is
/// stale. Then both are the pack's model run, so an old forecast never
/// looks new (review of 26 October 2026). Otherwise: now, and not stale.
/// [runUtc]: the pack's model run (null for the stations), kept with the
/// forecast so its age counts from the run, not from the fetch (update 1,
/// C41: a pack fetched at 29 h stayed 'new' for another 30 h).
({DateTime fetchedUtc, DateTime? staleSinceUtc, DateTime? runUtc})
    forecastStamp(WeatherSource source, {DateTime? nowUtc}) {
  final now = (nowUtc ?? utcNow()).toUtc();
  final run = forecastRunUtc(source)?.toUtc();
  if (run != null && now.difference(run) > packStaleAfter) {
    return (fetchedUtc: run, staleSinceUtc: run, runUtc: run);
  }
  return (fetchedUtc: now, staleSinceUtc: null, runUtc: run);
}

/// Since when a forecast counts as made: its model run when known
/// ([runUtc]), else the moment it was fetched. For the 'how old' rules
/// (the cache's 72 h, the message's 30 h; update 1, C41).
DateTime forecastAgeFrom(DateTime fetchedUtc, DateTime? runUtc) =>
    runUtc != null && runUtc.isBefore(fetchedUtc) ? runUtc : fetchedUtc;

/// The one moment to show as "the forecast of …" (update 2, audit D82):
/// the model run when known ([runUtc]), else the moment it was fetched.
/// The stale banner, 'Waarom?' and the widget's "bijgewerkt" all use it,
/// so one forecast never carries two times on one screen. Review (Dec
/// 2026, weather freshness): before, a pack fetched when its run was
/// under [packStaleAfter] old showed the fetch, so a run of 29 h read as
/// just made; the forecast's content is as old as its run.
DateTime forecastShownAt(DateTime fetchedUtc, DateTime? runUtc) =>
    forecastAgeFrom(fetchedUtc, runUtc);

/// One connection pool per weather service for the whole app (kept-alive
/// connections save a TLS handshake on the next request).
final _stationsClient = osHttpClient();
final _worldClient = osHttpClient();

/// iPhone and iPad ask Bright Sky too. Off until Bright Sky confirms in
/// writing that it keeps the place and IP address no longer than needed
/// and passes them on to no one (App Review Guideline 5.1.1(i);
/// internal notes, H5). Until then iOS uses only our
/// own weather files at Bunny.net (our processor), in every country. The
/// one switch: set it to true (and update the privacy texts).
const kBrightSkyOnIos = false;

/// Whether this phone may ask Bright Sky: always on Android; on iOS only
/// with [kBrightSkyOnIos]. Follows debugDefaultTargetPlatformOverride in
/// tests.
bool get brightSkyAllowed =>
    defaultTargetPlatform != TargetPlatform.iOS || kBrightSkyOnIos;

/// Whether Europe's detailed countries ask Bright Sky (the stations)
/// first: on Android, only while [kOwnWeatherFirst] is off (r4-m5).
/// [ownFirst] is for tests.
///
/// [kOwnWeatherFirst] is ON since 10 December 2026 (version 1.0.26), so
/// this is false: the ten countries ask our own packs first (v3, then v2
/// and v1) and Bright Sky only as the fallback, like iPhone and iPad's
/// packs and the rest of the world. Why: the weather comparison
/// (weer/weer_log.py, internal notes) found
/// the packs at least as good as Bright Sky's MOSMIX for the advice (in
/// the Netherlands better), and the owner decided (internal notes,
/// 10 december 2026). Before, from 28 November, v3 was only the fallback
/// here, waiting for that measurement.
bool stationsFirst({bool ownFirst = kOwnWeatherFirst}) =>
    brightSkyAllowed && !ownFirst;

/// The weather source for a place: Europe's detailed countries ask the
/// stations first, the rest of the world the model files. Without Bright
/// Sky ([brightSkyAllowed], iOS) only the model files, everywhere. With
/// [kOwnWeatherFirst] the detailed countries too ask the model files
/// first, Bright Sky as the fallback ([ownFirst] is for tests).
/// [timeout] is per request (shorter in the background, see
/// runMorningPipeline).
///
/// [netherlands]: the place is in the Netherlands. With [kKnmiForecastNl]
/// on, the source then also takes KNMI's hours from our own pack
/// ([KnmiNlWeatherSource]); off, it is exactly the source as before.
///
/// [world] and [stations] are for tests: the two sources to put in that
/// order, instead of the real ones.
WeatherSource weatherSourceFor(
    {required bool detailedCountry,
    Duration timeout = const Duration(seconds: 20),
    bool ownFirst = kOwnWeatherFirst,
    bool netherlands = false,
    WorldTileSource? world,
    BrightSkyWeatherSource? stations}) {
  world ??= WorldTileSource(client: _worldClient, timeout: timeout);
  final files = world;
  WeatherSource withKnmi(WeatherSource inner) =>
      netherlands && knmiForecastNlEnabled && files.enabled
          ? KnmiNlWeatherSource(inner, files)
          : inner;
  if (!brightSkyAllowed) return withKnmi(world);
  stations ??=
      BrightSkyWeatherSource(client: _stationsClient, timeout: timeout);
  return withKnmi(detailedCountry && stationsFirst(ownFirst: ownFirst)
      ? FallbackWeatherSource(stations, world)
      : FallbackWeatherSource(world, stations));
}

/// GROUP-V (angle 211): a moment the weather server itself gave with the
/// forecast [source] last delivered: Bright Sky's clock at the answer, or
/// the model run of a world pack. The sources refuse a forecast when the
/// phone's clock is days away from it, so it says the phone's clock is
/// about right (Access.noteClockChecked). Null for any other source.
DateTime? forecastServedUtc(WeatherSource source) => switch (source) {
      BrightSkyWeatherSource s => s.lastServedUtc,
      WorldTileSource s => s.lastServedUtc ?? s.lastRunUtc,
      FallbackWeatherSource s => s.servedUtc,
      KnmiNlWeatherSource s => forecastServedUtc(s.inner),
      _ => null,
    };
