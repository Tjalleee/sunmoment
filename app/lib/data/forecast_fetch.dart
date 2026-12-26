import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/place_clock.dart';
import '../core/pv_system.dart';
import '../core/weather_source.dart';
import '../core/week_ahead.dart' show kOutlookDays;
import '../feedback/error_log.dart';
import 'access.dart';
import 'brightsky.dart' show coversDaylight, groupByLocalDay;
import 'countries.dart';
import 'forecast_cache.dart';
import 'settings.dart';
import 'world_weather.dart';

/// A forecast as the app and the morning task use it: the steps, the time
/// it counts as fetched and, for an old world pack, since when it is stale
/// ([forecastStamp]).
class FetchedForecast {
  final List<WeatherStep> steps;
  final DateTime fetchedUtc;
  final DateTime? staleSinceUtc;

  /// The world pack's model run, when known (update 1, C41).
  final DateTime? runUtc;

  /// The [FineSource] flags of the v3 point it came from, null otherwise
  /// (the source line names the services, [weatherServicesOf]).
  final int? models;
  const FetchedForecast(this.steps, this.fetchedUtc, this.staleSinceUtc,
      {this.runUtc, this.models});

  /// Since when this forecast counts as made ([forecastAgeFrom]).
  DateTime get ageFromUtc => forecastAgeFrom(fetchedUtc, runUtc);
}

/// How long a forecast is used again without asking the network: the
/// world files (a new model run twice a day) and the stations (Bright
/// Sky, which gives no "not modified"). A pull on Today always asks.
const kWorldFresh = Duration(minutes: 10);
const kStationsFresh = Duration(minutes: 30);

/// How long Today waits for a forecast before it shows a usable cache
/// (marked old). Each source may take 20 s, so a hanging network kept the
/// first screen on a spinner for 40 s.
const kSlowForecast = Duration(seconds: 6);

/// How long an opening Today waits for the network before it shows the
/// forecast it still has ([keptMeanwhile]); the new one replaces it when
/// it comes. On a normal connection the new one is there first.
const kQuickForecast = Duration(milliseconds: 800);

/// How old a kept forecast may be to be shown meanwhile without a word: a
/// new model run comes about twice a day, so within these hours it is
/// mostly the very same forecast.
const kKeptMeanwhile = Duration(hours: 12);

/// The kept forecast for [lat], [lon] to show while the network is asked,
/// or null when none is young enough ([kKeptMeanwhile], and its model run
/// under [packStaleAfter]).
Future<FetchedForecast?> keptMeanwhile(double lat, double lon) async {
  final cache = await ForecastCache.load();
  if (cache == null || !cache.isUsable || cache.steps.isEmpty) return null;
  if (cache.lat != lat || cache.lon != lon) return null;
  final now = utcNow();
  if (!_young(now.difference(cache.fetchedUtc), kKeptMeanwhile)) return null;
  final run = cache.runUtc;
  if (run != null && now.difference(run) > packStaleAfter) return null;
  return FetchedForecast(cache.steps, cache.fetchedUtc, null,
      runUtc: run, models: cache.models);
}

/// Which kind of source a place uses: 'st' (stations first, Europe's
/// detailed countries) or 'w' (the world files first). Kept with the
/// cache, so a cache from the other kind is never used as fresh.
String forecastSourceKey(Settings s) =>
    s.country == Country.world || !stationsFirst() ? 'w' : 'st';

/// For tests: the source [fetchForecast] uses instead of the real ones,
/// with the same reuse rules.
@visibleForTesting
WeatherSource Function(Settings s)? debugForecastSource;

final _inFlight = <String, Future<FetchedForecast>>{};
({String key, DateTime atUtc, FetchedForecast result})? _last;

/// Review-N1763/N1783: the place of the newest shared fetch started in this
/// isolate. A late answer for an older place is still returned to its
/// caller, but not written over the one cache spot: that spot is the
/// offline fallback of the place now asked for.
({double lat, double lon})? _wantedPlace;

/// Forgets the forecast kept in memory (tests).
@visibleForTesting
void resetForecastFetch() {
  _last = null;
  _wantedPlace = null;
  _inFlight.clear();
}

/// The forecast for the place in [s], fetched once for everyone who asks:
/// Today, the startup pipeline, closing Settings and the end of the
/// introduction all came at once and each fetched (audit of 28 October
/// 2026). Now
/// - a fetch that runs for the same place and source is shared;
/// - a result younger than [kWorldFresh] / [kStationsFresh] is used again,
///   from memory or from [ForecastCache] (the cache of the morning task);
/// - [force] (a pull on Today) always asks the network.
/// A new forecast is stored in [ForecastCache] as before, stamped by
/// [forecastStamp]. Errors go to the caller, who falls back on the cache.
///
/// [source] (tests, previews) is always asked, and not shared.
Future<FetchedForecast> fetchForecast(Settings s,
    {WeatherSource? source,
    bool force = false,
    Duration timeout = const Duration(seconds: 20)}) {
  final lat = s.lat, lon = s.lon;
  if (source != null) return _fetch(source, lat, lon, null);
  final kind = forecastSourceKey(s);
  final key = '$kind|$lat|$lon';
  final fresh = kind == 'w' ? kWorldFresh : kStationsFresh;
  final now = utcNow();
  final last = _last;
  if (!force &&
      last != null &&
      last.key == key &&
      _young(now.difference(last.atUtc), fresh)) {
    return Future.value(last.result);
  }
  // A forced fetch does not join one that may answer from the cache.
  final flight = force ? '$key|force' : key;
  final running =
      _inFlight[flight] ?? (force ? null : _inFlight['$key|force']);
  if (running != null) return running;
  _wantedPlace = (lat: lat, lon: lon);
  late final Future<FetchedForecast> f;
  f = () async {
    if (!force) {
      // Never throws ([ForecastCache.load]): unreadable storage is no
      // reason to skip the network.
      final cache = await ForecastCache.load();
      // Review-029: an empty forecast is never served as fresh.
      if (cache != null &&
          cache.steps.isNotEmpty &&
          cache.source == kind &&
          cache.lat == lat &&
          cache.lon == lon &&
          _young(utcNow().difference(cache.fetchedUtc), fresh)) {
        // Its own run's age (update 1, C41): stale once that is old.
        final run = cache.runUtc;
        final stale = run != null && utcNow().difference(run) > packStaleAfter
            ? run
            : null;
        final hit = FetchedForecast(cache.steps, cache.fetchedUtc, stale,
            runUtc: run, models: cache.models);
        _last = (key: key, atUtc: cache.fetchedUtc, result: hit);
        return hit;
      }
    }
    final src = debugForecastSource?.call(s) ??
        weatherSourceFor(
            detailedCountry: s.country != Country.world,
            netherlands: s.country == Country.nl,
            timeout: timeout);
    final result = await _fetch(src, lat, lon, kind);
    // GROUP-V (angle 211): the sources refuse a forecast when the phone's
    // clock is days off, so now it is about right.
    await Access.noteClockChecked(forecastServedUtc(src));
    _last = (key: key, atUtc: utcNow(), result: result);
    return result;
  }()
      .whenComplete(() {
    if (identical(_inFlight[flight], f)) _inFlight.remove(flight);
  });
  _inFlight[flight] = f;
  return f;
}

bool _young(Duration age, Duration fresh) => !age.isNegative && age < fresh;

Future<FetchedForecast> _fetch(
    WeatherSource source, double lat, double lon, String? kind) async {
  final steps = await _withEarlierHours(
      await source.forecast(
          latitude: lat, longitude: lon, days: kOutlookDays + 1),
      lat,
      lon);
  // An old model run is stored and shown as old, not as fresh.
  final stamp = forecastStamp(source);
  final models = forecastModelsOf(source);
  // Audit a25 weather-2: a stale pack (the stations down) is only a
  // backup. A cached forecast for this place that is newer wins, and is
  // kept as it is.
  final stale = stamp.staleSinceUtc;
  if (stale != null) {
    ForecastCache? old;
    try {
      old = await ForecastCache.load();
    } catch (_) {
      old = null;
    }
    if (old != null &&
        old.lat == lat &&
        old.lon == lon &&
        old.isUsable &&
        old.steps.isNotEmpty &&
        old.ageFromUtc.isAfter(forecastAgeFrom(stamp.fetchedUtc, stamp.runUtc))) {
      final run = old.runUtc;
      // A cache without a model run (a fallback fetch) is old by its
      // fetch time, as Today judges it, so it is not shown as new.
      final from = old.ageFromUtc;
      final oldStale = utcNow().difference(from) > packStaleAfter ? from : null;
      return FetchedForecast(old.steps, old.fetchedUtc, oldStale,
          runUtc: run, models: old.models);
    }
  }
  // Audit a25 robust-1: a cache that cannot be written (full storage) is
  // no reason to drop a forecast that was fetched fine.
  // Review-029: an answer without hours is not kept, so the next call asks
  // again instead of serving it as fresh.
  // Review-N1763/N1783: only for the place asked for last (shared fetches;
  // a [source] given by a test or preview has no kind and is not shared).
  final filled =
      await _filledFromKept(steps, lat, lon, stamp.fetchedUtc, stamp.runUtc);
  final wanted = _wantedPlace;
  final moved =
      kind != null && wanted != null && (wanted.lat != lat || wanted.lon != lon);
  if (filled != null) {
    if (!moved) {
      try {
        await ForecastCache(
          fetchedUtc: filled.fetchedUtc,
          runUtc: filled.runUtc,
          lat: lat,
          lon: lon,
          steps: filled.steps,
          source: kind,
          models: filled.models,
        ).save();
      } catch (e) {
        await logError('keep.forecast', e, typeOnly: true);
      }
    }
    return filled;
  }
  if (steps.isNotEmpty && !moved) {
    try {
      await ForecastCache(
        fetchedUtc: stamp.fetchedUtc,
        runUtc: stamp.runUtc,
        lat: lat,
        lon: lon,
        steps: steps,
        source: kind,
        models: models,
      ).save();
    } catch (e) {
      await logError('keep.forecast', e, typeOnly: true);
    }
  }
  return FetchedForecast(steps, stamp.fetchedUtc, stamp.staleSinceUtc,
      runUtc: stamp.runUtc, models: models);
}

/// An answer that ends too soon or has a hole in it: the forecast kept from
/// before fills the hours that are missing, when that gives today a plan
/// (or tomorrow, from a kept one that is not old yet). Before, half an
/// answer replaced a whole forecast of an hour ago and the day said there
/// was no forecast. The whole then counts as old as the kept one: its
/// hours never pass for new. Null: nothing missing, or nothing to fill
/// it with.
Future<FetchedForecast?> _filledFromKept(List<WeatherStep> steps, double lat,
    double lon, DateTime fetchedUtc, DateTime? runUtc) async {
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  bool covers(Map<DateTime, List<WeatherStep>> days, DateTime d) =>
      coversDaylight(days[d] ?? const [], d, nowLocal: now);
  final have = groupByLocalDay(steps);
  final noToday = !covers(have, today);
  if (!noToday && covers(have, tomorrow)) return null;
  final ForecastCache? old;
  try {
    old = await ForecastCache.load();
  } catch (_) {
    return null;
  }
  if (old == null ||
      !old.isUsable ||
      old.lat != lat ||
      old.lon != lon ||
      old.ageFromUtc.isAfter(forecastAgeFrom(fetchedUtc, runUtc))) {
    return null;
  }
  final isOld = utcNow().difference(old.ageFromUtc) > packStaleAfter;
  if (isOld && !noToday) return null;
  final all = [
    ...steps,
    for (final o in old.steps)
      if (!steps.any((s) =>
          o.startUtc.isBefore(s.startUtc.add(s.duration)) &&
          s.startUtc.isBefore(o.startUtc.add(o.duration))))
        o,
  ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  final both = groupByLocalDay(all);
  if (!covers(both, noToday ? today : tomorrow)) return null;
  return FetchedForecast(
      all, old.fetchedUtc, isOld ? old.ageFromUtc : null,
      runUtc: old.runUtc, models: old.models);
}

/// Logic round 1 (15 November 2026): a world pack starts at its model run
/// ('first' = the run, weer/icon_tiles.py). The 00Z run comes out in the
/// afternoon in Sydney or Tokyo, and then starts at 11:00 or 09:00 there:
/// the hours of that day before it were read as dark, so "Vandaag
/// verwacht" fell to the afternoon's kWh and an ordinary moment
/// (07:00–22:00, [SunGain]) got too little sun, which made a run's saving
/// too high. Those hours, on the local day of the new first step, now
/// come from the forecast before it ([ForecastCache], the same place),
/// when that one runs on without a gap up to the new first step. They lie
/// in the past or just before it; nothing later is taken from it.
Future<List<WeatherStep>> _withEarlierHours(
    List<WeatherStep> steps, double lat, double lon) async {
  if (steps.isEmpty) return steps;
  final ForecastCache? old;
  try {
    old = await ForecastCache.load();
  } catch (_) {
    return steps;
  }
  // P058-2 (honderd perspectieven): not from a forecast too old to use.
  if (old == null || !old.isUsable || old.lat != lat || old.lon != lon) {
    return steps;
  }
  final first = steps.first.startUtc;
  // Group U: placeDateUtc, not placeToUtc(dateOf(...)): on a phone whose
  // clock skips midnight that day the day started at 01:00.
  final f = placeFields(first);
  final dayStart = placeDateUtc(f.year, f.month, f.day);
  final earlier = [
    for (final s in old.steps)
      if (!s.startUtc.isBefore(dayStart) &&
          !s.startUtc.add(s.duration).isAfter(first))
        s,
  ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  if (earlier.isEmpty ||
      earlier.last.startUtc.add(earlier.last.duration) != first) {
    return steps;
  }
  return [...earlier, ...steps];
}
