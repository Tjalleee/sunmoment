import 'dart:math';

import '../config.dart'
    show groundAlbedoChoiceEnabled, panelMountChoiceEnabled, trackersEnabled;

import 'clear_share_table.dart';
import 'clear_share_towns.dart';
import 'pv_system.dart';
import 'solar_position.dart';

/// OWN CHOICE: the wind (m/s at 10 m) used when a source gives none (our
/// own weather files, KNMI) and in the clear-sky and typical-year models.
/// One value everywhere, so the sum can be checked; it only changes the
/// cell temperature a little (internal notes, the model:
/// wind_dak = wind_10m x 0.6).
const double kDefaultWindMs = 3;

/// Splits GHI into direct (DNI) and diffuse (DHI) when a source only gives
/// the total. Erbs correlation (as in pvlib). Returns (dni, dhi) in W/m².
///
/// Like pvlib: no direct sun with the sun within 3° of the horizon, and a
/// floor under cos(zenith). Without that, a few W/m² in the sunset hour are
/// divided by a cosine near zero and become a fake 1400 W/m² beam, which on
/// a west roof looks like the best hour of a grey day.
///
/// [dniExtra]: sunlight outside the atmosphere ([extraterrestrialDni] of
/// the hour), as pvlib's erbs does; the plain solar constant when the
/// caller has no time (the clear-sky models, fitted to PVGIS with it).
({double dni, double dhi}) erbsSplit(double ghi, double zenithDeg,
    {double dniExtra = 1361.0}) {
  if (ghi <= 0) return (dni: 0, dhi: 0);
  if (zenithDeg > 87) return (dni: 0, dhi: ghi);
  final cosZen = cos(zenithDeg * pi / 180.0);
  // Extraterrestrial horizontal irradiance.
  final i0h = dniExtra * max(cosZen, 0.065);
  final kt = (ghi / i0h).clamp(0.0, 1.0);
  double diffuseFraction;
  if (kt <= 0.22) {
    diffuseFraction = 1.0 - 0.09 * kt;
  } else if (kt <= 0.80) {
    diffuseFraction = 0.9511 -
        0.1604 * kt +
        4.388 * pow(kt, 2) -
        16.638 * pow(kt, 3) +
        12.336 * pow(kt, 4);
  } else {
    diffuseFraction = 0.165;
  }
  final dhi = (ghi * diffuseFraction).clamp(0.0, ghi);
  final dni = ((ghi - dhi) / cosZen).clamp(0.0, 1400.0);
  return (dni: dni, dhi: dhi);
}

/// Share of the direct sunlight that gets through the glass of a panel, by
/// the angle at which it hits (ASHRAE model, b0 = 0.05). Light that comes in
/// at a flat angle reflects off more. PVGIS counts this loss too (about 3%
/// a year); without it, flat and east-west roofs read 3-9% too high.
double incidenceAngleModifier(double cosIncidence) {
  if (cosIncidence <= 0) return 0;
  return max(0.0, 1 - 0.05 * (1 / cosIncidence - 1));
}

/// Sunlight just outside the atmosphere, on a plane facing the sun, W/m²:
/// the solar constant (1361, as in [erbsSplit]) times the Earth-Sun
/// distance factor of Spencer (1971), as in pvlib's get_extra_radiation.
double extraterrestrialDni(DateTime utc) {
  final doy = utc.difference(DateTime.utc(utc.year)).inMinutes / 1440.0 + 1;
  final b = 2 * pi * (doy - 1) / 365;
  return 1361.0 *
      (1.00011 +
          0.034221 * cos(b) +
          0.00128 * sin(b) +
          0.000719 * cos(2 * b) +
          0.000077 * sin(2 * b));
}

/// Share of the diffuse light from the sky ([sky]) and from the ground that
/// gets through the glass of a panel tilted [tiltDeg], by Martin & Ruiz
/// (2001), as pvlib's iam.martin_ruiz_diffuse (a_r = 0.16, c1 = 4/(3π),
/// c2 = 0.5·a_r − 0.154). With [incidenceAngleModifier] on the direct light
/// the app's yearly angle loss is within 0.5 percentage point of PVGIS's
/// own ("l_aoi", 120 towns, November 2026).
({double sky, double ground}) diffuseAngleModifiers(double tiltDeg) {
  final known = _modifiersByTilt[tiltDeg];
  if (known != null) return known;
  // A home has a few planes, each with its own tilt; the cache stays small
  // (cleared when it would not).
  if (_modifiersByTilt.length >= 16) _modifiersByTilt.clear();
  return _modifiersByTilt[tiltDeg] = _diffuseAngleModifiers(tiltDeg);
}

// The answers of [diffuseAngleModifiers] by tilt: a roof keeps its tilt,
// but planes of one home can differ (a roof and a balcony).
final _modifiersByTilt = <double, ({double sky, double ground})>{};

({double sky, double ground}) _diffuseAngleModifiers(double tiltDeg) {
  const ar = 0.16, c1 = 0.4244, c2 = 0.5 * ar - 0.154;
  final b = (tiltDeg * pi / 180).clamp(1e-6, pi - 1e-6);
  final sky = sin(b) + (pi - b - sin(b)) / (1 + cos(b));
  final gnd = sin(b) + (b - sin(b)) / (1 - cos(b));
  return (
    sky: 1 - exp(-(c1 + c2 * sky) * sky / ar),
    ground: 1 - exp(-(c1 + c2 * gnd) * gnd / ar),
  );
}

/// Irradiance on a tilted plane that reaches the cells, W/m². Sky diffuse
/// light by Hay & Davies (1980), as pvlib's haydavies: a share of the
/// diffuse light equal to the anisotropy index (direct light / [dniExtra])
/// comes from the sun's direction (and is treated like direct light), the
/// rest evenly from the visible sky. Plus 20% ground albedo. Losses in the
/// glass: [incidenceAngleModifier] on the light from the sun's direction,
/// [diffuseAngleModifiers] on the rest.
///
/// Until November 2026 all diffuse light was taken as even over the sky
/// (isotropic) and without glass losses. That counted a roof facing away
/// from the sun 17-24% too high against PVGIS (audit of 7 November 2026,
/// wereld-zon-2026-11.md): the bright sky around the sun is behind it.
/// Ground albedo of grass, the model's default (PVsyst via Sandia PVPMC,
/// "Albedo", pvpmc.sandia.gov: grass 0.15-0.25).
const kAlbedoGrass = 0.20;

/// Ground albedo of fresh snow (same source: 0.82; wet snow 0.55-0.75).
const kAlbedoFreshSnow = 0.82;

double planeOfArrayIrradiance({
  required double ghi,
  required double dni,
  required double dhi,
  required SolarPosition sun,
  required double tiltDeg,
  required double planeAzimuthDeg,
  double dniExtra = 1361.0,
  double sunFactor = 1.0,
  double albedo = kAlbedoGrass,
}) {
  if (!sun.isUp) return 0;
  final tilt = tiltDeg * pi / 180.0;
  final zen = sun.zenithDeg * pi / 180.0;
  final cosIncidence = cos(zen) * cos(tilt) +
      sin(zen) *
          sin(tilt) *
          cos((sun.azimuthDeg - planeAzimuthDeg) * pi / 180.0);
  final iam = incidenceAngleModifier(cosIncidence);
  final beam = dni * max(0.0, cosIncidence) * iam;
  // Hay & Davies; the floor under cos(zenith) as in pvlib (cos 89°).
  final ai = (dni / dniExtra).clamp(0.0, 1.0);
  final rb = max(0.0, cosIncidence) / max(cos(zen), 0.01745);
  final glass = diffuseAngleModifiers(tiltDeg);
  final circumsolar = dhi * ai * rb * iam;
  final sky = dhi * (1 - ai) * (1 + cos(tilt)) / 2.0 * glass.sky;
  final ground = ghi * albedo * (1 - cos(tilt)) / 2.0 * glass.ground;
  // [sunFactor] < 1: the sun is (partly) behind an obstacle (RoofShade):
  // the beam and the bright sky around the sun are blocked.
  return (beam + circumsolar) * sunFactor + sky + ground;
}

/// How much less efficient a crystalline panel is in weak light than at
/// 1000 W/m², as a fraction: the irradiance terms of Huld et al. (2011), the
/// power model of PVGIS, with its coefficients for c-Si (k1 = -0.017237,
/// k2 = -0.040465; PVGIS "data sources & calculation methods" §5.2.3, as
/// quoted in pvlib's pvarray.huld). About 17% at 100 W/m², 8% at 200, 1% at
/// 500. Without it the model read 3-4% high against PVGIS, most on grey
/// days and on roofs that get mostly diffuse light (November 2026).
double lowLightLoss(double poa) {
  if (poa <= 0) return 0;
  final lg = log(poa / 1000.0);
  return 0.017237 * lg + 0.040465 * lg * lg;
}

/// The cell temperature of [plane] at [poa] W/m2 in weather [w], in C.
/// Roof-level wind is slower than at 10 m; panels run hotter than air
/// (Faiman, open rack). With [panelMountChoiceEnabled] and a
/// [RoofPlane.mount], PVsyst's factor for that mounting instead
/// (absorption 0.9, module efficiency 0.1, PVsyst's defaults).
double cellTemperatureC(RoofPlane plane, WeatherStep w, double poa) {
  final mount = plane.mount;
  if (panelMountChoiceEnabled && mount != null) {
    return w.temperatureC + poa * 0.9 * (1 - 0.1) / mount.uc;
  }
  // Negative wind (an old cache file) would make the divisor 0 or less.
  final windRoof = max(0.0, w.windMs) * 0.6;
  return w.temperatureC + poa / (25.0 + 6.84 * windRoof);
}

/// AC power of the whole system at one weather step, in kW.
double acPowerKw(PvSystem system, WeatherStep w, SolarPosition sun) {
  // Night: every plane gets no light, so no need to work out the shade.
  if (!sun.isUp) return 0;
  var dcKw = 0.0, plugInDcKw = 0.0;
  final dniExtra = extraterrestrialDni(w.midUtc);
  final shade = system.shade;
  final sunFactor = shade == null || shade.isEmpty
      ? 1.0
      : 1 - shade.fractionOf(w.startUtc, w.duration);
  // The shade is filled in for the roof: a balcony set next to a roof
  // hangs on another wall and keeps its sun (review, PV shade). Without
  // roof planes the shade is the set's own.
  final hasRoof = system.planes.any((p) => !p.plugIn);
  for (final plane in system.planes) {
    // A two-axis tracker faces the sun: tilted by its zenith angle (whole
    // degrees, for [diffuseAngleModifiers]' cache), turned to its azimuth.
    final track = trackersEnabled && plane.dualAxis;
    final poa = planeOfArrayIrradiance(
      ghi: w.ghi,
      dni: w.dni,
      dhi: w.dhi,
      sun: sun,
      tiltDeg: track
          ? sun.zenithDeg.roundToDouble().clamp(0.0, 90.0)
          : plane.tiltDeg,
      planeAzimuthDeg: track ? sun.azimuthDeg : plane.azimuthDeg,
      dniExtra: dniExtra,
      sunFactor: plane.plugIn && hasRoof ? 1.0 : sunFactor,
      albedo: groundAlbedoChoiceEnabled
          ? (system.groundAlbedo ?? kAlbedoGrass)
          : kAlbedoGrass,
    );
    if (poa <= 0) continue;
    final cellTemp = cellTemperatureC(plane, w, poa);
    final tempFactor = 1.0 - 0.0035 * (cellTemp - 25.0);
    final kw = plane.kwp *
        (poa / 1000.0) *
        // Up to 1.2: a cell at -32 °C; at 1.1 a frosty clear morning
        // (cell near -15 °C, factor 1.14) was cut short.
        (tempFactor.clamp(0.5, 1.2) - lowLightLoss(poa)).clamp(0.0, 1.2);
    if (plane.plugIn) {
      plugInDcKw += kw;
    } else {
      dcKw += kw;
    }
  }
  // The roof's inverter caps the roof's share only; plug-in panels next to
  // it have their own limit, on their share only (update 1, C2).
  var ac =
      system.capRoofAc(dcKw * system.systemEfficiency * system.calibration);
  if (plugInDcKw > 0) ac += system.plugInAcKw(plugInDcKw);
  return max(0.0, ac);
}

/// How many moments of an hour the sun's place is taken at, for the light
/// of that hour ([meanCosZenith], [acPowerSeries]).
const _sunMoments = 4;

/// The [_sunMoments] equal parts of the step from [startUtc]: the sun in
/// the middle of each. A step of a quarter hour or less is one part.
List<SolarPosition> _sunParts(
    DateTime startUtc, Duration duration, double latitude, double longitude) {
  final n = duration.inMinutes > 15 ? _sunMoments : 1;
  return [
    for (var i = 0; i < n; i++)
      solarPosition(
          startUtc.add(Duration(
              microseconds: duration.inMicroseconds * (2 * i + 1) ~/ (2 * n))),
          latitude,
          longitude),
  ];
}

double _cosZ(SolarPosition sun) =>
    sun.isUp ? cos(sun.zenithDeg * pi / 180.0) : 0.0;

/// The mean over a step of the cosine of the sun's zenith angle, 0 while
/// the sun is down: what turns direct light on a flat surface (an hour's
/// mean) into direct light facing the sun, and the other way round. The
/// sun in the middle of the hour is not enough around sunrise and sunset:
/// it can be down then, while the hour has sun.
double meanCosZenith(
    DateTime startUtc, Duration duration, double latitude, double longitude) {
  final parts = _sunParts(startUtc, duration, latitude, longitude);
  return parts.fold(0.0, (a, s) => a + _cosZ(s)) / parts.length;
}

/// The most direct light the sun can give at [elevationDeg], W/m² facing
/// the sun: a line just above the highest one-minute values measured up to
/// 15 degrees at Helsinki and Sodankylä (Finnish Meteorological Institute,
/// open data, November 2025 to December 2026) and the seven SURFRAD
/// stations of NOAA (every sixth day of 2025): 290 at 0.5 degrees, 391 at
/// 1.5, 568 at 4.5, 767 at 8.5, 874 at 12.5; at most 1100. It only stops a
/// few W/m² on the ground in the hour of sunrise from becoming a beam that
/// cannot be.
double maxDirectNormal(double elevationDeg) =>
    min(1100.0, 300.0 + 60.0 * max(0.0, elevationDeg));

/// Direct light facing the sun and diffuse light of a step, from the
/// step's mean direct ([direct]) and diffuse ([diffuse]) light on a flat
/// surface, W/m². What [maxDirectNormal] does not allow counts as diffuse,
/// so no light is lost.
///
/// Until 25 December 2026 all direct light with the sun below 5 degrees
/// counted as diffuse. A panel that stands up catches that light far
/// better than the ground does: measured light at Helsinki and Sodankylä
/// (November to February) gave a south roof of 45 degrees 9% and 30% more
/// than the model then said; now it is within 2% there.
({double dni, double dhi}) directFromFlat(double direct, double diffuse,
    DateTime startUtc, Duration duration, double latitude, double longitude) {
  if (direct <= 0) return (dni: 0, dhi: diffuse);
  final cosZ = meanCosZenith(startUtc, duration, latitude, longitude);
  if (cosZ <= 0.003) return (dni: 0, dhi: diffuse + direct);
  final elevation = asin(cosZ.clamp(0.0, 1.0)) * 180 / pi;
  final dni = min(direct / cosZ, maxDirectNormal(elevation));
  return (dni: dni, dhi: diffuse + direct - dni * cosZ);
}

/// How the direct light grows with the sun's height within an hour (only
/// the ratio between moments counts): Meinel & Meinel (1976), 0.7 to the
/// power of the air mass^0.678, with the air mass of Kasten & Young (1989).
double _beamShape(SolarPosition sun) =>
    sun.isUp ? _clearBeam(sun.zenithDeg) : 0;

double _clearBeam(double zenithDeg) {
  final airMass = 1 /
      (cos(zenithDeg * pi / 180) +
          0.50572 * pow(96.07995 - zenithDeg, -1.6364));
  return pow(0.7, pow(airMass, 0.678)).toDouble();
}

/// Direct light facing the sun under a clear sky, W/m², with the sun at
/// [cosZenith] (above 0): Meinel & Meinel (1976), as [_beamShape].
double clearBeamNormal(double cosZenith) =>
    1361.0 *
    _clearBeam(acos(cosZenith.clamp(0.0, 1.0)) * 180 / pi);

/// Expected AC power per weather step for a day, in kW.
/// [latitude]/[longitude] are the (rounded) location of the roof.
///
/// A step's light is a mean over the step; the sun moves 15 degrees in an
/// hour. So the panels' angle is taken at [_sunMoments] moments, with the
/// step's light spread over them: the diffuse light over the time the sun
/// is up, the direct light by [_beamShape]. Against one-minute
/// measurements of SURFRAD (427 days of 2025) the hours of an east or west
/// facade were 5% and 6% off with one moment per hour and are 2% off now.
List<double> acPowerSeries(
  PvSystem system,
  List<WeatherStep> steps,
  double latitude,
  double longitude,
) {
  return [
    for (final w in steps) _stepPowerKw(system, w, latitude, longitude),
  ];
}

double _stepPowerKw(
    PvSystem system, WeatherStep w, double latitude, double longitude) {
  if (w.ghi <= 0 && w.dni <= 0 && w.dhi <= 0) return 0;
  final sun = _sunParts(w.startUtc, w.duration, latitude, longitude);
  final n = sun.length;
  if (n == 1) return acPowerKw(system, w, sun.single);
  final up = sun.where((s) => s.isUp).length;
  if (up == 0) return 0;
  var flat = 0.0, shaped = 0.0;
  for (final s in sun) {
    flat += _cosZ(s);
    shaped += _cosZ(s) * _beamShape(s);
  }
  final part = Duration(microseconds: w.duration.inMicroseconds ~/ n);
  final dhi = w.dhi * n / up;
  var kw = 0.0;
  for (var i = 0; i < n; i++) {
    if (!sun[i].isUp) continue;
    final dni = shaped <= 0 ? 0.0 : w.dni * _beamShape(sun[i]) * flat / shaped;
    kw += acPowerKw(
        system,
        WeatherStep(
          startUtc: w.startUtc.add(part * i),
          duration: part,
          ghi: dni * _cosZ(sun[i]) + dhi,
          dni: dni,
          dhi: dhi,
          temperatureC: w.temperatureC,
          windMs: w.windMs,
        ),
        sun[i]);
  }
  return kw / n;
}

/// What this model expects of [system] in a typical year at a place, in
/// kWh. The model is run over every hour of a year, with a mix of clear
/// hours and cloudy ones (a share of the clear-sky light, mostly diffuse);
/// the mix ([clearSkyMixAt]: per month the share of clear hours, and how
/// cloudy a cloudy hour is) is fitted per town so that it gives what the
/// same model gives over PVGIS's typical year there, for a roof facing the
/// equator and one facing the pole. Because it is the model itself, the
/// roof's direction, tilt, a second side and an inverter limit all count as
/// they do in the forecasts. Used to turn last year's real yield into a
/// calibration factor.
double typicalYearKwh(PvSystem system, double latitude, double longitude) {
  final key = typicalYearKey(system, latitude, longitude);
  final cached = _typicalYearCache[key];
  if (cached != null) return cached;
  // Group N (round 3): the months are the same run as the season's
  // typical months ([typicalMonthRuns]), worked out once for both.
  final months = typicalMonthRuns(system, latitude, longitude);
  var kwh = 0.0;
  for (var m = 0; m < 12; m++) {
    kwh += months[m];
  }
  if (_typicalYearCache.length > 50) _typicalYearCache.clear();
  _typicalYearCache[key] = kwh;
  onTypicalYearComputed?.call(key, kwh);
  return kwh;
}

/// The key of [typicalYearKwh] and [typicalMonthRuns]: everything of
/// [system] the model reads, the place and the town's mix of clear and
/// cloudy hours. The mix is part of the key: a result kept from before
/// the town table was read (or from another table) is never reused.
///
/// Group N (round 3): one key for the year, the months and the season's
/// low months (core/season.dart). The season's own keys left out the
/// mount, a tracker and the ground's reflection, so a change of those
/// kept the months of the roof as it was until the app restarted.
String typicalYearKey(PvSystem system, double latitude, double longitude) {
  final mix = clearSkyMixAt(latitude, longitude);
  return '${system.planes.map((p) => '${p.azimuthDeg}/${p.tiltDeg}/'
      '${p.kwp}${p.plugIn ? 'P' : ''}'
      '${trackersEnabled && p.dualAxis ? 'T' : ''}'
      '${panelMountChoiceEnabled && p.mount != null ? 'm${p.mount!.name}' : ''}').join(',')}|${system.inverterLimitKw}|'
      '${system.plugInLimitKw}|'
      '${system.systemEfficiency}|${system.calibration}|$latitude|$longitude|'
      '${mix.key}'
      // Shade on the roof (only when set: the key is as before without).
      '${system.shade == null || system.shade!.isEmpty ? '' : '|s${system.shade}'}'
      '${groundAlbedoChoiceEnabled && system.groundAlbedo != null ? '|a${system.groundAlbedo}' : ''}';
}

/// Group N (round 3): the kWh per calendar month (January first) behind
/// [typicalYearKwh], as the model gives them (not clamped). The year and
/// the season's typical months (core/season.dart typicalMonthKwh) each
/// ran the whole year of hours themselves (about 80 ms each on a phone,
/// both on Today's first load); now once, kept like the year
/// ([onTypicalMonthsComputed], [seedTypicalMonths]).
List<double> typicalMonthRuns(
    PvSystem system, double latitude, double longitude) {
  final key = typicalYearKey(system, latitude, longitude);
  final cached = _typicalMonthCache[key];
  if (cached != null) return cached;
  final mix = clearSkyMixAt(latitude, longitude);
  final runs = typicalYearRuns(system, latitude, longitude,
      cloudyLevels: [mix.cloudyLevel]);
  final months = List<double>.unmodifiable([
    for (var m = 0; m < 12; m++)
      runs.cloudy[0][m] + mix.monthly[m] * (runs.clear[m] - runs.cloudy[0][m])
  ]);
  if (_typicalMonthCache.length > 50) _typicalMonthCache.clear();
  _typicalMonthCache[key] = months;
  onTypicalMonthsComputed?.call(key, months);
  return months;
}

final _typicalMonthCache = <String, List<double>>{};

/// Told about every newly computed [typicalMonthRuns], so
/// data/typical_year_store.dart can keep them for the next app start.
void Function(String key, List<double> months)? onTypicalMonthsComputed;

/// Results of [typicalMonthRuns] kept from an earlier start (same app
/// build). Only lists of 12 finite numbers.
void seedTypicalMonths(Map<String, List<double>> entries) {
  for (final e in entries.entries) {
    if (e.value.length != 12 || e.value.any((v) => !v.isFinite)) continue;
    _typicalMonthCache.putIfAbsent(
        e.key, () => List<double>.unmodifiable(e.value));
  }
}

/// Core batch (P008-0): the most [system] gives on a clear sky (Haurwitz,
/// as [typicalYearRuns]) at any of [steps]' moments, kW. A panel set on a
/// railing (90°) never reaches its rated output in summer, when the sun
/// stands high; the day's label then judges it against this, not against
/// the nameplate ([buildDayPlan]'s labelCapacityKw). 0 at night.
double clearSkyPeakKw(PvSystem system, List<WeatherStep> steps,
    double latitude, double longitude) {
  var peak = 0.0;
  for (final w in steps) {
    final sun = solarPosition(w.midUtc, latitude, longitude);
    if (!sun.isUp) continue;
    final cosZ = cos(sun.zenithDeg * pi / 180);
    if (cosZ <= 0.01) continue;
    final ghi = haurwitzGhi(cosZ);
    final split = erbsSplit(ghi, sun.zenithDeg);
    final kw = acPowerKw(
        system,
        WeatherStep(
          startUtc: w.startUtc,
          duration: w.duration,
          ghi: ghi,
          dni: split.dni,
          dhi: split.dhi,
          temperatureC: 12,
          windMs: kDefaultWindMs,
        ),
        sun);
    if (kw > peak) peak = kw;
  }
  return peak;
}

/// The runs behind [typicalYearKwh], in kWh per calendar month: every
/// daylight hour clear (Haurwitz clear sky), and every one cloudy at each
/// of [cloudyLevels] (that share of the clear-sky light). tool/clear_share.dart
/// fits the mix with these.
({List<double> clear, List<List<double>> cloudy}) typicalYearRuns(
    PvSystem system, double latitude, double longitude,
    {required List<double> cloudyLevels}) {
  final clear = List.filled(12, 0.0);
  final cloudy = [for (final _ in cloudyLevels) List.filled(12, 0.0)];
  for (var d = 0; d < 365; d++) {
    for (var h = 0; h < 24; h++) {
      final mid = DateTime.utc(2023, 1, 1 + d, h, 30);
      final sun = solarPosition(mid, latitude, longitude);
      if (!sun.isUp) continue;
      final cosZ = cos(sun.zenithDeg * pi / 180);
      if (cosZ <= 0.01) continue;
      // Clear sky (Haurwitz), as in the forecasts estimated from clouds.
      final clearGhi = haurwitzGhi(cosZ);
      double kw(double level) {
        final ghi = clearGhi * level;
        final split = erbsSplit(ghi, sun.zenithDeg);
        return acPowerKw(
            system,
            WeatherStep(
              startUtc: mid.subtract(const Duration(minutes: 30)),
              duration: const Duration(hours: 1),
              ghi: ghi,
              dni: split.dni,
              dhi: split.dhi,
              temperatureC: 12,
              windMs: kDefaultWindMs,
            ),
            sun);
      }

      final m = mid.month - 1;
      clear[m] += kw(1);
      for (var i = 0; i < cloudyLevels.length; i++) {
        cloudy[i][m] += kw(cloudyLevels[i]);
      }
    }
  }
  return (clear: clear, cloudy: cloudy);
}

/// Review 6, §2.13 (R4-A): the weather of "a normal day for this time of
/// the year" at a place, for a first plan when no forecast could be
/// loaded: [hours] hourly steps from [fromUtc]. Every hour gets the
/// month's average light of [typicalYearKwh]'s model: the clear sky
/// (Haurwitz) times the month's mix of clear and cloudy hours
/// ([clearSkyMixAt], fitted per town on PVGIS's typical year). No day is
/// really like this (a real day is clearer or greyer): the screen must
/// say that it is not a forecast. The temperature is the panels' stand-in
/// only ([WeatherStep.tempKnown] false, never shown as weather).
List<WeatherStep> typicalDaySteps(
    double latitude, double longitude, DateTime fromUtc,
    {int hours = 48}) {
  final mix = clearSkyMixAt(latitude, longitude);
  final u = fromUtc.toUtc();
  final first = DateTime.utc(u.year, u.month, u.day, u.hour);
  return [
    for (var h = 0; h < hours; h++)
      () {
        final start = first.add(Duration(hours: h));
        final mid = start.add(const Duration(minutes: 30));
        final sun = solarPosition(mid, latitude, longitude);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        var ghi = 0.0;
        var split = (dni: 0.0, dhi: 0.0);
        if (sun.isUp && cosZ > 0.01) {
          // Never brighter than a clear sky (audit a25 pv-2): far north the
          // fitted share is above 1 (an energy match for Haurwitz being
          // too dark at low sun), which [typicalYearKwh] keeps.
          final share = min(1.0, mix.monthly[mid.month - 1]);
          // Fixer 34: as [typicalYearRuns], the clear hours and the cloudy
          // ones each split by Erbs, then mixed by the month's share. Erbs
          // on the mixed (medium) light read it as hazy and made nearly
          // all of it diffuse, too little direct light for a sunny roof.
          final clearGhi = haurwitzGhi(cosZ);
          final cloudyGhi = clearGhi * mix.cloudyLevel;
          final clear = erbsSplit(clearGhi, sun.zenithDeg);
          final cloudy = erbsSplit(cloudyGhi, sun.zenithDeg);
          ghi = share * clearGhi + (1 - share) * cloudyGhi;
          split = (
            dni: share * clear.dni + (1 - share) * cloudy.dni,
            dhi: share * clear.dhi + (1 - share) * cloudy.dhi,
          );
        }
        return WeatherStep(
          startUtc: start,
          duration: const Duration(hours: 1),
          ghi: ghi,
          dni: split.dni,
          dhi: split.dhi,
          temperatureC: 12,
          windMs: kDefaultWindMs,
          estimated: true,
          tempKnown: false,
        );
      }(),
  ];
}

final _typicalYearCache = <String, double>{};

/// Told about every newly computed [typicalYearKwh] (about 80 ms each), so
/// data/typical_year_store.dart can keep it for the next app start.
void Function(String key, double kwh)? onTypicalYearComputed;

/// Results of [typicalYearKwh] kept from an earlier start (same app build).
void seedTypicalYears(Map<String, double> entries) {
  for (final e in entries.entries) {
    _typicalYearCache.putIfAbsent(e.key, () => e.value);
  }
}

/// The mix of clear and cloudy hours for [typicalYearKwh] at a place: the
/// town's own ([useClearShareTowns], fitted at the town itself, per month);
/// elsewhere, or before the town file is read, the grid's share
/// ([clearShareAt]) all year with [clearShareCloudyLevel].
ClearSkyMix clearSkyMixAt(double latitude, double longitude) =>
    _towns?.at(latitude, longitude) ??
    ClearSkyMix.flat(clearShareAt(latitude, longitude), clearShareCloudyLevel);

/// The grid's share of clear hours at a place (0..1.2), for a cloudy level
/// of [clearShareCloudyLevel]: interpolated between the nearest land points
/// of the PVGIS-fitted grid ([clearShareEurope] every degree,
/// [clearShareWorld] every 5°); far from any: [clearShareMedian]. Only for
/// places that are no town of the lists (see [clearSkyMixAt]).
double clearShareAt(double latitude, double longitude) {
  final lon = (longitude + 180) % 360 - 180;
  if (latitude >= 35 && latitude <= 71 && lon >= -12 && lon <= 34) {
    final v = _gridShare(clearShareEurope, 35, -12, 1, latitude, lon,
        wrap: false);
    if (v != null) return v;
  }
  return _gridShare(clearShareWorld, -55, -180, 5, latitude, lon,
          wrap: true) ??
      clearShareMedian / 100;
}

ClearShareTowns? _towns;

/// Uses [towns] (the file `assets/clear_share.bin`) in [clearSkyMixAt] from
/// now on; null: the grids only.
void useClearShareTowns(ClearShareTowns? towns) => _towns = towns;

/// Whether [useClearShareTowns] has a table.
bool get hasClearShareTowns => _towns != null;

double? _cell(List<String> rows, int r, int c, {required bool wrap}) {
  if (r < 0 || r >= rows.length) return null;
  final cells = rows[r].split(' ');
  if (wrap) c %= cells.length;
  if (c < 0 || c >= cells.length) return null;
  final v = int.tryParse(cells[c]);
  return v == null ? null : v / 100;
}

/// Bilinear between the grid's four corners around the place, using only
/// the corners on land; none on land: the nearest land point at most three
/// cells away; else null.
double? _gridShare(List<String> rows, int lat0, int lon0, int step,
    double latitude, double longitude,
    {required bool wrap}) {
  final y = (latitude - lat0) / step, x = (longitude - lon0) / step;
  final r = y.floor(), c = x.floor();
  final fy = y - r, fx = x - c;
  var sum = 0.0, weights = 0.0;
  for (final (dr, dc, w) in [
    (0, 0, (1 - fy) * (1 - fx)),
    (0, 1, (1 - fy) * fx),
    (1, 0, fy * (1 - fx)),
    (1, 1, fy * fx),
  ]) {
    final v = _cell(rows, r + dr, c + dc, wrap: wrap);
    if (v == null || w <= 0) continue;
    sum += v * w;
    weights += w;
  }
  if (weights > 0) return sum / weights;
  final rr = y.round(), cc = x.round();
  for (var ring = 1; ring <= 3; ring++) {
    double? best;
    var bestD = double.infinity;
    for (var dr = -ring; dr <= ring; dr++) {
      for (var dc = -ring; dc <= ring; dc++) {
        if (max(dr.abs(), dc.abs()) != ring) continue;
        final v = _cell(rows, rr + dr, cc + dc, wrap: wrap);
        if (v == null) continue;
        final d = pow(rr + dr - y, 2) + pow(cc + dc - x, 2).toDouble();
        if (d < bestD) {
          bestD = d.toDouble();
          best = v;
        }
      }
    }
    if (best != null) return best;
  }
  return null;
}
