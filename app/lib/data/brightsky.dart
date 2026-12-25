import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:http/http.dart' as http;

import '../core/off_main.dart';
import '../core/place_clock.dart';
import '../core/pv_model.dart';
import '../core/pv_system.dart';
import '../core/solar_position.dart';
import '../core/weather_source.dart';
import '../feedback/error_log.dart';
import 'net_log.dart';
import 'os_http.dart';

/// Weather from Bright Sky (https://brightsky.dev): a free JSON API on top of
/// the open data of the German weather service DWD. Licence register:
/// internal notes — free for all purposes; data CC BY 4.0 (DWD),
/// attribution required and shown in the app.
///
/// Privacy: the query holds only the rounded (0.1°) coordinate and the date
/// range. The request also carries the User-Agent [appUserAgent],
/// and, as with any HTTP request, Bright Sky sees the IP address and the
/// time. No account, no API key, no device or user identifiers. Keep the
/// in-app texts (stap1Uitleg, privacyTekst) and internal notes in line.
/// P058-0: the hours from the current one on that a Bright Sky answer
/// must hold. The request asks to the end of the day after tomorrow
/// (UTC), so a good answer has well over 40. OWN CHOICE, not from a
/// source.
const minBrightSkyHoursAhead = 12;

class BrightSkyWeatherSource implements WeatherSource {
  final http.Client _client;
  static const _host = 'api.brightsky.dev';

  /// How long one request may take.
  final Duration timeout;

  BrightSkyWeatherSource(
      {http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = netLogged(client ?? osHttpClient(), NetService.brightSky,
            NetSent.roundedPlace);

  @override
  String get attribution => 'Deutscher Wetterdienst (DWD) via Bright Sky';

  /// GROUP-V (angle 211): the server's clock at the last [forecast] that
  /// came through (its `Date` header, within [kPhoneClockOff] of the
  /// phone's); null without that header.
  DateTime? lastServedUtc;

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    // R11B (review 11, #17): the app's clock, so a test's fixed clock
    // asks for the right days.
    final today = clock.now().toUtc();
    final first = DateTime.utc(today.year, today.month, today.day);
    // Days are asked in UTC; one extra day makes sure the last LOCAL day
    // (Europe is UTC+1/+2, and just after midnight UTC is still "yesterday")
    // is covered in full, not only by its first night hours.
    final last = DateTime.utc(first.year, first.month, first.day + days + 1);
    final uri = Uri.https(_host, '/weather', {
      'lat': latitude.toStringAsFixed(1),
      'lon': longitude.toStringAsFixed(1),
      'date': isoDay(first),
      'last_date': isoDay(last),
    });
    // A-46 O1 (review 6, §19.9): stopped for real after [timeout].
    final res = await getWithTimeout(_client, uri,
        headers: {'User-Agent': appUserAgent}, timeout: timeout);
    if (res.statusCode != 200) {
      throw WeatherUnavailable('Bright Sky gaf status ${res.statusCode}');
    }
    // Cycle 3, group G (angle 68): Bright Sky answers any date asked, a
    // past one with what was measured then. A phone whose date is a year
    // behind got last year's sky as today's forecast. The server's own
    // clock says so: more than [kPhoneClockOff] apart is no forecast.
    final off = notePhoneClock(res.headers['date'], today);
    if (off != null && off.abs() > kPhoneClockOff) {
      throw PhoneClockOff(off);
    }
    lastServedUtc = httpDateUtc(res.headers['date']);
    final steps =
        await parseBrightSkyInBackground(res.body, latitude, longitude);
    // P058-0 (honderd perspectieven): an answer with only past hours, or a
    // handful ahead, is no forecast. Then the caller asks the world files
    // ([FallbackWeatherSource]) and the cache is not overwritten.
    final hour = DateTime.utc(today.year, today.month, today.day, today.hour);
    final ahead = steps.where((s) => !s.startUtc.isBefore(hour)).length;
    if (ahead < minBrightSkyHoursAhead) {
      throw WeatherUnavailable('Bright Sky te kort');
    }
    return steps;
  }

}

/// A-46 O1 (review 6, §19.10): [parseBrightSky] on another core for a
/// big answer (from 16 kB, as `pickWorldCellInBackground`; a forecast of
/// a few days is about that size), so the screen does not wait for it; a
/// small one here. The same answer and the same errors.
Future<List<WeatherStep>> parseBrightSkyInBackground(
    String body, double lat, double lon,
    {bool? force}) {
  if (body.length < 16 * 1024 && force != true) {
    return Future.sync(() => parseBrightSky(body, lat, lon));
  }
  return runOffMain(() => parseBrightSky(body, lat, lon),
      force: force, onThisCore: (e) => e is! WeatherUnavailable);
}

/// How far the phone's clock may be from a server's before a forecast
/// asked for "today" is about another day: a day.
const kPhoneClockOff = Duration(hours: 24);

/// Whether the HTTP `Date` header [served] (RFC 1123) lies more than
/// [kPhoneClockOff] from the phone's [nowUtc]. No header, or one that
/// cannot be read: false (nothing to go by).
bool phoneClockOff(String? served, DateTime nowUtc) {
  final at = httpDateUtc(served);
  if (at == null) return false;
  return at.difference(nowUtc).abs() > kPhoneClockOff;
}

/// Update 2 (audit D82): how far a weather server's clock was ahead of
/// the phone's (served - phone) at the last answer with a `Date` header;
/// null when not known. A phone clock set by hand can be hours or days
/// off; the forecast is then about another day.
Duration? get phoneClockSkew => _phoneClockSkew;
Duration? _phoneClockSkew;

/// From this much on, the phone's clock counts as wrong (diagnosis).
const kPhoneClockNote = Duration(minutes: 10);
bool _phoneClockLogged = false;

/// Notes the server's `Date` header [served] against the phone's [nowUtc]
/// ([phoneClockSkew]) and returns the difference (served - phone), or null
/// without a readable header. A difference over [kPhoneClockNote] goes to
/// the error log once per app run (not at every fetch), as
/// [PhoneClockOff], so the technical info shows it.
Duration? notePhoneClock(String? served, DateTime nowUtc) {
  final at = httpDateUtc(served);
  if (at == null) return null;
  final off = at.difference(nowUtc.toUtc());
  _phoneClockSkew = off;
  if (off.abs() > kPhoneClockNote && !_phoneClockLogged) {
    _phoneClockLogged = true;
    unawaited(logError('weather.clock', PhoneClockOff(off), typeOnly: true));
  }
  return off;
}

/// The day old log entries are dropped from: [now], or that much earlier
/// when a server said the phone's clock runs more than a day ahead. With
/// the date set months on, one tap would otherwise drop every real entry
/// as too old.
DateTime logPruneNow(DateTime now) {
  final off = _phoneClockSkew;
  return off != null && off < -kPhoneClockOff ? now.add(off) : now;
}

/// Resets [phoneClockSkew] and the once-per-run log (tests).
void debugResetPhoneClock() {
  _phoneClockSkew = null;
  _phoneClockLogged = false;
}

/// A forecast refused because the phone's clock is more than
/// [kPhoneClockOff] away from the weather server's: [off] = server - phone.
/// Its own type, so the error log and the screen can tell it from "no
/// network" or "no forecast" (update 2, audit D82).
class PhoneClockOff extends WeatherUnavailable {
  final Duration off;
  PhoneClockOff(this.off) : super('De klok van de telefoon wijkt af');
}

/// The moment in an HTTP `Date` header (RFC 1123), or null.
DateTime? httpDateUtc(String? served) {
  if (served == null) return null;
  try {
    return HttpDate.parse(served).toUtc();
  } catch (_) {
    return null;
  }
}

class WeatherUnavailable implements Exception {
  final String message;
  WeatherUnavailable(this.message);
  @override
  String toString() => message;
}

/// Review 6, §19.5: the limits for weather read from the net (Bright Sky
/// and the world files). Sunlight on a flat surface in W/m², temperature
/// in °C. Outside them the source counts as unusable.
const maxSunlightWm2 = 1400.0;
const minTemperatureC = -70.0, maxTemperatureC = 60.0;

/// Whether [v] can be sunlight, W/m²: finite, at most [maxSunlightWm2],
/// and from -1 up (not 0: one W/m² of slack under zero is let through;
/// the reason is not on record).
bool sunlightOk(num v) => v.isFinite && v >= -1 && v <= maxSunlightWm2;

/// Whether [v] can be an air temperature on earth, °C.
bool temperatureOk(num v) =>
    v.isFinite && v >= minTemperatureC && v <= maxTemperatureC;

/// Whether [v] can be a wind speed, km/h: finite and 0..200.
bool windOk(num v) => v.isFinite && v >= 0 && v <= 200;

/// Parses a Bright Sky /weather response (default "dwd" units) into
/// [WeatherStep]s. Units per Bright Sky docs: solar = kWh/m² summed over the
/// hour (so x1000 = average W/m²), temperature = °C, wind_speed = km/h.
/// GHI is split into DNI/DHI with the Erbs correlation, because MOSMIX only
/// provides the total.
List<WeatherStep> parseBrightSky(String body, double lat, double lon) {
  // Logica-ronde 5: an answer of another shape is "no weather" from this
  // source, as an impossible value is, never another kind of error.
  try {
    return _parseBrightSky(body, lat, lon);
  } on WeatherUnavailable {
    rethrow;
  } catch (_) {
    throw WeatherUnavailable('Bright Sky gaf een onleesbaar antwoord');
  }
}

List<WeatherStep> _parseBrightSky(String body, double lat, double lon) {
  final data = jsonDecode(body) as Map<String, dynamic>;
  final records = (data['weather'] as List?) ?? const [];
  // Most stations outside Europe forecast no radiation, only cloud cover.
  // Then the sun is estimated from the clouds (see [cloudEstimatedGhi]).
  // Treating a missing value as 0 would show an eternal "Weinig zon".
  final rows = records.cast<Map<String, dynamic>>();
  if (rows.isNotEmpty &&
      rows.every((r) => r['solar'] == null && r['cloud_cover'] == null)) {
    throw WeatherUnavailable(
        'Dit weerstation levert geen zonnestraling en geen bewolking.');
  }
  // A single hour without radiation and without cloud cover takes the
  // clouds of its neighbours (at most 3 hours away); counting it as 100%
  // cloud would quietly move the best time.
  final times = [
    for (final r in rows) DateTime.parse(r['timestamp'] as String).toUtc()
  ];
  double? nearCloud(int i) {
    double? before, after;
    for (var j = i - 1; j >= 0; j--) {
      if (times[i].difference(times[j]) > const Duration(hours: 3)) break;
      final c = rows[j]['cloud_cover'];
      if (c is num) {
        before = c.toDouble();
        break;
      }
    }
    for (var j = i + 1; j < rows.length; j++) {
      if (times[j].difference(times[i]) > const Duration(hours: 3)) break;
      final c = rows[j]['cloud_cover'];
      if (c is num) {
        after = c.toDouble();
        break;
      }
    }
    if (before != null && after != null) return (before + after) / 2;
    return before ?? after;
  }

  final steps = <WeatherStep>[];
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    // Bright Sky: "Solar irradiation during PREVIOUS 60 minutes", so the
    // value at 12:00 covers 11:00-12:00. Our steps use the interval START.
    final ts = DateTime.parse(r['timestamp'] as String)
        .toUtc()
        .subtract(const Duration(hours: 1));
    // A wind that cannot be right: the default, as when it is missing.
    final rawWind = r['wind_speed'];
    final windKmh =
        rawWind is num && rawWind.isFinite && rawWind >= 0 && rawWind <= 250
            ? rawWind.toDouble()
            : 10.0;
    // The sun over the whole hour, not at its middle: in the hour of
    // sunrise or sunset it can be down then while the hour has light.
    final cosZ = meanCosZenith(ts, const Duration(hours: 1), lat, lon);
    final zenithDeg =
        cosZ <= 0 ? 90.0 : acos(cosZ.clamp(0.0, 1.0)) * 180 / pi;
    var cloud = (r['cloud_cover'] as num?)?.toDouble();
    // Per hour: in Europe too, the last few hours ("current") can come
    // without radiation.
    final solar = (r['solar'] as num?)?.toDouble();
    // Review 6, §19.5: numbers that cannot be right make this source
    // unusable; the caller takes the other source or the cache.
    final temp = r['temperature'];
    final wind = r['wind_speed'];
    if ((wind is num && !windOk(wind)) ||
        (solar != null && !sunlightOk(solar * 1000.0)) ||
        (temp is num && !temperatureOk(temp))) {
      throw WeatherUnavailable('Bright Sky met onmogelijke waarden');
    }
    if (solar == null && cloud == null) {
      cloud = nearCloud(i);
      if (cloud == null && zenithDeg < 90) {
        throw WeatherUnavailable('Bright Sky mist bewolking');
      }
    }
    final ghi = solar != null
        ? solar * 1000.0
        : cloudEstimatedGhi(zenithDeg, cloud ?? 100);
    final split = erbsSplit(ghi, zenithDeg,
        dniExtra: extraterrestrialDni(ts.add(const Duration(minutes: 30))));
    steps.add(WeatherStep(
      startUtc: ts,
      duration: const Duration(hours: 1),
      ghi: ghi,
      dni: split.dni,
      dhi: split.dhi,
      temperatureC: (r['temperature'] as num?)?.toDouble() ?? 12.0,
      tempKnown: r['temperature'] is num,
      windMs: windKmh / 3.6,
      estimated: solar == null,
    ));
  }
  steps.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  // Review-032: an hour the response gives twice counts once (the first),
  // so it never fills the minimum length or a day's sum twice.
  final once = <WeatherStep>[];
  for (final s in steps) {
    if (once.isEmpty || once.last.startUtc != s.startUtc) once.add(s);
  }
  return once;
}

/// Whether most of the sunlight in [steps] was estimated from clouds (by
/// energy, so a few night hours without radiation do not count).
bool mostlyEstimated(List<WeatherStep> steps) {
  var all = 0.0, estimated = 0.0;
  for (final s in steps) {
    all += s.ghi;
    if (s.estimated) estimated += s.ghi;
  }
  return all > 0 && estimated > all / 2;
}

/// Sunlight estimated from cloud cover, for stations that forecast no
/// radiation: the clear-sky value (Haurwitz 1945) reduced by the cloud
/// cover (Kasten & Czeplak 1980): GHI = GHI_clear x (1 - 0.75 x N^3.4),
/// with N the cloud fraction 0..1. Less precise than a radiation forecast,
/// but good enough to rank the hours of a day.
double cloudEstimatedGhi(double zenithDeg, double cloudCoverPercent) {
  final cosZ = cos(zenithDeg * pi / 180);
  if (cosZ <= 0.01) return 0;
  final clear = haurwitzGhi(cosZ);
  final n = (cloudCoverPercent / 100).clamp(0.0, 1.0);
  return clear * (1 - 0.75 * pow(n, 3.4));
}

/// Whether [daySteps] (one local day's steps) cover that day's daylight, from
/// the morning to late afternoon. A forecast that ends at night must not be
/// read as a day with "little sun".
///
/// With [nowLocal] on that same day, the hours already past need no
/// forecast: outside Europe Bright Sky has no measurements, and its
/// forecast starts a few hours before now, not at midnight.
bool coversDaylight(List<WeatherStep> daySteps, DateTime localDay,
    {DateTime? nowLocal}) {
  if (daySteps.isEmpty) return false;
  // Group U: hours as moments through [placeDateUtc]: a DateTime of the
  // hour on the phone's clock moved 02:00 to 03:00 on the night the
  // phone (not the town) skips it.
  var morningHour = 8;
  if (nowLocal != null) {
    final sameDay = nowLocal.year == localDay.year &&
        nowLocal.month == localDay.month &&
        nowLocal.day == localDay.day;
    if (sameDay && nowLocal.hour > morningHour) morningHour = nowLocal.hour;
  }
  final morning = placeDateUtc(
      localDay.year, localDay.month, localDay.day, morningHour);
  final evening =
      placeDateUtc(localDay.year, localDay.month, localDay.day, 18);
  if (daySteps.first.startUtc.isAfter(morning) ||
      daySteps.last.startUtc.isBefore(evening)) {
    return false;
  }
  // Review-033: and no hole in between: from morning to evening every step
  // starts where the one before it ended (or earlier).
  for (var k = 0; k + 1 < daySteps.length; k++) {
    final a = daySteps[k];
    final b = daySteps[k + 1];
    if (b.startUtc.isBefore(morning) || a.startUtc.isAfter(evening)) continue;
    if (b.startUtc.isAfter(a.startUtc.add(a.duration))) return false;
  }
  return true;
}

/// [steps] per day on the TOWN's calendar ([placeTime], not the phone's):
/// the key is that day's date at 00:00 as a plain local DateTime (no
/// zone), which is how every plan looks a day up. A step belongs to the
/// day it starts on. On the day the clock changes a day has 23 or 25
/// hours of steps.
Map<DateTime, List<WeatherStep>> groupByLocalDay(List<WeatherStep> steps) {
  final out = <DateTime, List<WeatherStep>>{};
  for (final s in steps) {
    final local = placeTime(s.startUtc);
    final day = DateTime(local.year, local.month, local.day);
    out.putIfAbsent(day, () => []).add(s);
  }
  return out;
}
