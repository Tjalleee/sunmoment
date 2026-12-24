import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import '../core/pv_system.dart';
import '../feedback/error_log.dart';
import 'brightsky.dart' show sunlightOk, temperatureOk, windOk;
import 'world_weather.dart'
    show FineSource, forecastAgeFrom, maxPackAge, weatherServicesOf;

/// Last successful forecast, kept on the device so the app and the morning
/// notification keep working during an outage of the weather service.
class ForecastCache {
  final DateTime fetchedUtc;

  /// The world pack's model run, when the forecast came from one; null
  /// for the stations and for a cache written before update 1 (C41).
  final DateTime? runUtc;
  final double lat;
  final double lon;
  final List<WeatherStep> steps;

  /// Which kind of source it came from ([forecastSourceKey]); null for a
  /// cache written before 28 October 2026.
  final String? source;

  /// The [FineSource] flags of the v3 point it came from (which weather
  /// services' models made it, [weatherServicesOf]); null for v1, v2, the
  /// stations and a cache written before 28 November 2026 (then DWD).
  final int? models;

  const ForecastCache({
    required this.fetchedUtc,
    this.runUtc,
    required this.lat,
    required this.lon,
    required this.steps,
    this.source,
    this.models,
  });

  /// R12 #11: a fetch time in the future (the phone's clock was wrong)
  /// is not fresh: it would stay "fresh" until the clock got there.
  ///
  /// Logic round 2 (B2): as long as a fetched world pack is used
  /// ([maxPackAge], 72 h; product decision of 12 November 2026), was 36 h.
  /// An old pack is kept with its run's time, so offline a pack of 40 h
  /// vanished a minute after it was shown. Shown from the cache it is
  /// always marked as an old forecast.
  ///
  /// Update 1 (C41): counted from the pack's model run when known, so a
  /// pack fetched 29 h after its run is gone 72 h after the run.
  bool get isUsable {
    final age = utcNow().difference(ageFromUtc);
    return !age.isNegative && age < maxPackAge;
  }

  /// Ronde 5, groep V (V4): unusable because it is past [maxPackAge], not
  /// because it lies in the future (the phone's clock was set back): only
  /// then may Today say it is "meer dan drie dagen oud".
  bool get tooOld => utcNow().difference(ageFromUtc) >= maxPackAge;

  /// Since when this forecast counts as made ([forecastAgeFrom]).
  DateTime get ageFromUtc => forecastAgeFrom(fetchedUtc, runUtc);

  static const _key = 'forecast_cache_v1';

  /// Compact (since 28 October 2026, about a third of the old size): the
  /// steps as columns, times in minutes since 1970 (left out when every
  /// step is one hour after the one before) and the values in tenths.
  /// [fromJson] still reads the old format.
  Map<String, dynamic> toJson() {
    int tenths(double v) => (v * 10).round();
    int minutes(DateTime t) => t.millisecondsSinceEpoch ~/ 60000;
    final first = steps.isEmpty ? 0 : minutes(steps.first.startUtc);
    var hourly = true;
    for (var i = 0; i < steps.length && hourly; i++) {
      hourly = steps[i].duration == const Duration(hours: 1) &&
          minutes(steps[i].startUtc) == first + 60 * i &&
          steps[i].startUtc.millisecondsSinceEpoch % 60000 == 0;
    }
    return {
      'v': 2,
      'f': fetchedUtc.millisecondsSinceEpoch,
      if (runUtc != null) 'r': runUtc!.millisecondsSinceEpoch,
      'lat': lat,
      'lon': lon,
      if (source != null) 'src': source,
      if (models != null) 'm': models,
      if (hourly)
        't0': first
      else ...{
        't': [for (final s in steps) minutes(s.startUtc)],
        'd': [for (final s in steps) s.duration.inMinutes],
      },
      'g': [for (final s in steps) tenths(s.ghi)],
      'b': [for (final s in steps) tenths(s.dni)],
      'h': [for (final s in steps) tenths(s.dhi)],
      'c': [for (final s in steps) tenths(s.temperatureC)],
      'w': [for (final s in steps) tenths(s.windMs)],
      'e': [
        for (var i = 0; i < steps.length; i++)
          if (steps[i].estimated) i
      ],
      // The steps without a real air temperature (absent: all known).
      if (steps.any((s) => !s.tempKnown))
        'u': [
          for (var i = 0; i < steps.length; i++)
            if (!steps[i].tempKnown) i
        ],
      // The steps from KNMI (absent: none, always with kKnmiForecastNl off).
      if (steps.any((s) => s.knmi))
        'k': [
          for (var i = 0; i < steps.length; i++)
            if (steps[i].knmi) i
        ],
    };
  }

  static ForecastCache fromJson(Map<String, dynamic> j) =>
      j['v'] == 2 ? _fromCompact(j) : _fromOld(j);

  static ForecastCache _fromCompact(Map<String, dynamic> j) {
    List<num> col(String k) => (j[k] as List).cast<num>();
    final g = col('g'), b = col('b'), h = col('h'), c = col('c'), w = col('w');
    final estimated = {...col('e').map((i) => i.toInt())};
    final noTemp = {...?(j['u'] as List?)?.cast<num>().map((i) => i.toInt())};
    final knmi = {...?(j['k'] as List?)?.cast<num>().map((i) => i.toInt())};
    final t0 = (j['t0'] as num?)?.toInt();
    final t = t0 == null ? col('t') : null;
    final d = t0 == null ? col('d') : null;
    DateTime at(int minutes) =>
        DateTime.fromMillisecondsSinceEpoch(minutes * 60000, isUtc: true);
    return ForecastCache(
      fetchedUtc:
          DateTime.fromMillisecondsSinceEpoch((j['f'] as num).toInt(), isUtc: true),
      runUtc: j['r'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch((j['r'] as num).toInt(),
              isUtc: true),
      lat: (j['lat'] as num).toDouble(),
      lon: (j['lon'] as num).toDouble(),
      source: j['src'] as String?,
      models: (j['m'] as num?)?.toInt(),
      steps: [
        for (var i = 0; i < g.length; i++)
          WeatherStep(
            startUtc: at(t0 != null ? t0 + 60 * i : t![i].toInt()),
            duration: Duration(minutes: d == null ? 60 : d[i].toInt()),
            ghi: g[i] / 10,
            dni: b[i] / 10,
            dhi: h[i] / 10,
            temperatureC: c[i] / 10,
            windMs: w[i] / 10,
            estimated: estimated.contains(i),
            tempKnown: !noTemp.contains(i),
            knmi: knmi.contains(i),
          )
      ],
    );
  }

  /// The format before 28 October 2026: one object per step.
  static ForecastCache _fromOld(Map<String, dynamic> j) => ForecastCache(
        fetchedUtc: DateTime.parse(j['fetchedUtc'] as String).toUtc(),
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        steps: [
          for (final s in (j['steps'] as List).cast<Map<String, dynamic>>())
            WeatherStep(
              startUtc: DateTime.parse(s['t'] as String).toUtc(),
              duration: Duration(minutes: s['d'] as int),
              ghi: (s['g'] as num).toDouble(),
              dni: (s['b'] as num).toDouble(),
              dhi: (s['h'] as num).toDouble(),
              temperatureC: (s['c'] as num).toDouble(),
              windMs: (s['w'] as num).toDouble(),
              estimated: s['e'] == true,
              // Review-097: this format did not say whether the temperature
              // was real, so it is not taken as real.
              tempKnown: false,
            )
        ],
      );

  Future<void> save() async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(_key, jsonEncode(toJson()));
  }

  /// Never throws: storage that cannot be read is no cache (audit: a
  /// read error stopped [fetchForecast] before it asked the network).
  static Future<ForecastCache?> load() async {
    // A failing store (read error, full disk) reads as "no cache": the
    // callers' fall-back paths (the typical day) call this outside any
    // try, and must not lose that fall-back to a storage error.
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      if (raw == null) return null;
      final cache = fromJson(jsonDecode(raw) as Map<String, dynamic>);
      // Review-096: a stored hour no source could have given (a damaged
      // copy) makes the copy unusable, as it would a fresh answer.
      for (final s in cache.steps) {
        if (s.duration <= Duration.zero ||
            !sunlightOk(s.ghi) ||
            !sunlightOk(s.dni) ||
            !sunlightOk(s.dhi) ||
            !temperatureOk(s.temperatureC) ||
            // windOk is in km/h (Bright Sky); the step stores m/s.
            !windOk(s.windMs * 3.6)) {
          throw const FormatException('Onmogelijk uur in de kopie');
        }
      }
      return cache;
    } catch (e) {
      // A damaged cache is no longer dropped without a trace (the type
      // only: the message can quote the stored text). It is rebuilt by
      // the next fetch, so no backup copy is kept.
      await logError('forecast.cache', e, typeOnly: true)
          .catchError((Object _) {});
      return null;
    }
  }
}
