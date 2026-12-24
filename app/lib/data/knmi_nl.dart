import 'dart:math';

import '../config.dart';
import '../core/pv_system.dart';
import '../core/weather_source.dart';
import 'brightsky.dart' show kPhoneClockOff;
import 'world_weather.dart';

/// KNMI for the Netherlands ([kKnmiForecastNl], 21 November 2026).
///
/// Our own weather pack carries, for the cells with a Dutch or Belgian
/// place, the first 48 hours of KNMI's HARMONIE-AROME model as an extra
/// field ("k", weer/knmi_harmonie.py; only when the workflow's switch
/// KNMI_HARMONIE is on). With [kKnmiForecastNl] on and a place in the
/// Netherlands, those hours replace the same hours of the forecast the app
/// would use anyway (MOSMIX via Bright Sky on Android, the pack's ICON on
/// iPhone); the last [kKnmiBlendHours] of them blend into what follows, as
/// ICON-D2 blends into ICON in the packs (weer/icon_tiles.py, d2_weight).
///
/// v3 ([kFineWeather], 29 November 2026): a v3 point carries the same
/// hours in its own KNMI file next to the pack (`k_<pack>.bin`, marked by
/// flag 8, [FineSource.knmi]); [WorldTileSource] reads it into the same
/// shape, so nothing here changes.
///
/// Privacy: the phone never asks KNMI. It reads only our own pack at
/// Bunny.net (the same request as the world files, [WorldTileSource]; in
/// v3 one more file of the same pack area).
///
/// Every hour taken (wholly or partly) from KNMI is marked
/// [WeatherStep.knmi], so Today can say "Weer: KNMI" only when KNMI data
/// is really used ([knmiUseOf]).
class KnmiNlWeatherSource implements WeatherSource {
  /// What the app asks without KNMI (the stations first, then the world
  /// files, or the other way round): its forecast is the base.
  final WeatherSource inner;

  /// The world files: the same object [inner] may already have asked.
  final WorldTileSource world;

  KnmiNlWeatherSource(this.inner, this.world);

  /// Whether the last [forecast] has hours from KNMI.
  bool usedKnmi = false;

  @override
  String get attribution => usedKnmi
      ? 'KNMI (HARMONIE-AROME) + ${inner.attribution}'
      : inner.attribution;

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    usedKnmi = false;
    final before = world.asked;
    final base = await inner.forecast(
        latitude: latitude, longitude: longitude, days: days);
    if (!knmiForecastNlEnabled) return base;
    // The pack, when [inner] did not already fetch it. A failure here is
    // no failure of the forecast: then simply no KNMI.
    if (world.asked == before) {
      try {
        // Audit a25 weather-3: within its own short wait, so a slow CDN
        // cannot make the whole fetch miss its deadline.
        await world
            .forecast(latitude: latitude, longitude: longitude, days: days)
            .timeout(knmiExtraWait);
      } catch (_) {
        return base;
      }
    }
    // An old pack (one upload missed) is no fresh KNMI forecast.
    if (world.lastPackStale) return base;
    // Audit a25 weather-1: the KNMI run itself may be older than the pack
    // (up to 12 h at upload, and the pack waits up to 30 h). An old KNMI
    // run never replaces a fresher forecast, and the stamp stays the
    // base's, so it would look new.
    if (!knmiRunYoung(world.lastKnmiRunUtc, world.nowUtc())) return base;
    final out = spliceKnmi(base, world.lastKnmiSteps);
    usedKnmi = out.any((s) => s.knmi);
    return out;
  }
}

/// How long the extra pack request (only when [KnmiNlWeatherSource.inner]
/// did not ask it) may take; then the base is used without KNMI (a25
/// weather-3). Changed only by tests.
Duration knmiExtraWait = const Duration(seconds: 4);

/// How old a KNMI run may be to replace the base forecast's hours (a25
/// weather-1): Bright Sky's MOSMIX is redone every hour and the pack's
/// ICON twice a day, so an older HARMONIE run is no better than those.
const kKnmiMaxAge = Duration(hours: 12);

/// Whether the KNMI run [runUtc] is young enough at [nowUtc] to be used.
/// Review-030: a run further ahead of the phone's clock than the world
/// pack may be ([kPhoneClockOff]) is not young but wrong.
bool knmiRunYoung(DateTime? runUtc, DateTime nowUtc) =>
    runUtc != null &&
    nowUtc.difference(runUtc) <= kKnmiMaxAge &&
    runUtc.difference(nowUtc) <= kPhoneClockOff;

/// Over how many of its last hours KNMI blends into what follows (as
/// D2_BLEND in weer/icon_tiles.py).
const kKnmiBlendHours = 6;

/// Share of KNMI in its hour [k] of [n]: 1, and over the last
/// [kKnmiBlendHours] hours down to 1/([kKnmiBlendHours]+1), so the hour
/// after KNMI ends is one more equal step (weer/icon_tiles.py, d2_weight).
double knmiWeight(int k, int n) {
  final left = n - k;
  return left > kKnmiBlendHours ? 1.0 : left / (kKnmiBlendHours + 1);
}

/// [base] with its hours that [knmi] also has (same start, one hour)
/// taken from KNMI, blended at the end ([knmiWeight]) and marked
/// [WeatherStep.knmi]. Hours KNMI does not have stay as they are; KNMI
/// hours that [base] does not have are not added.
List<WeatherStep> spliceKnmi(List<WeatherStep> base, List<WeatherStep> knmi) {
  if (knmi.isEmpty) return base;
  final at = <int, int>{
    for (var i = 0; i < knmi.length; i++)
      knmi[i].startUtc.millisecondsSinceEpoch: i
  };
  const hour = Duration(hours: 1);
  return [
    for (final s in base)
      if (s.duration == hour && at.containsKey(s.startUtc.millisecondsSinceEpoch))
        _mix(s, knmi[at[s.startUtc.millisecondsSinceEpoch]!],
            knmiWeight(at[s.startUtc.millisecondsSinceEpoch]!, knmi.length))
      else
        s
  ];
}

WeatherStep _mix(WeatherStep base, WeatherStep k, double w) {
  double mix(double a, double b) => w * b + (1 - w) * a;
  return WeatherStep(
    startUtc: base.startUtc,
    duration: base.duration,
    ghi: max(0.0, mix(base.ghi, k.ghi)),
    dni: max(0.0, mix(base.dni, k.dni)),
    dhi: max(0.0, mix(base.dhi, k.dhi)),
    temperatureC: base.tempKnown
        ? mix(base.temperatureC, k.temperatureC)
        : k.temperatureC,
    windMs: base.windMs,
    // Only a fully KNMI hour loses the base's "estimated from clouds".
    estimated: w < 1 && base.estimated,
    tempKnown: true,
    knmi: true,
  );
}

/// Which weather the hours with sun from [fromUtc] to [toUtc] come from:
/// all from KNMI, partly, or none (then the label stays DWD).
enum KnmiUse { none, mixed, all }

KnmiUse knmiUseOf(List<WeatherStep> steps, DateTime fromUtc, DateTime toUtc) {
  var knmi = 0, other = 0;
  for (final s in steps) {
    final end = s.startUtc.add(s.duration);
    if (!end.isAfter(fromUtc) || !s.startUtc.isBefore(toUtc)) continue;
    if (s.ghi <= 0) continue;
    if (s.knmi) {
      knmi++;
    } else {
      other++;
    }
  }
  if (knmi == 0) return KnmiUse.none;
  return other == 0 ? KnmiUse.all : KnmiUse.mixed;
}
