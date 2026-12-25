import 'place_clock.dart' show placeDateUtc, placeFields;
import 'solar_position.dart';

/// Shade on the roof in plain words: "shade until about [untilMin]" and
/// "shade from about [fromMin]", in minutes after midnight on the roof's
/// clock (brainstorm-2-2026-11.md §4.7). In those minutes the sun itself
/// is blocked (a tree, a house): the model then counts only the light from
/// the rest of the sky. The light from around the sun goes with the sun,
/// because the same obstacle blocks it. Holds for all roof panels (a balcony set next to a roof keeps
/// its sun; alone, the shade is its own); a rough
/// rule, as shade moves with the seasons.
class RoofShade {
  final int? untilMin;
  final int? fromMin;

  /// MG seasonal shade (`kSeasonalShade` in config.dart): the same times
  /// as the sun's place on the day they were filled in. Null: the clock
  /// rule alone.
  final ShadeSky? sky;
  const RoofShade({this.untilMin, this.fromMin, this.sky});

  bool get isEmpty => untilMin == null && fromMin == null;

  /// The share (0..1) of the step from [startUtc] that lies in the shade.
  /// With [sky]: per five minutes, the side with a converted time by the
  /// sun's place ([ShadeSky.shadesMorning], [ShadeSky.shadesEvening]), a
  /// side without one by the clock.
  double fractionOf(DateTime startUtc, Duration duration) {
    final sk = sky;
    if (sk == null) return _clockFraction(startUtc, duration);
    final len = duration.inSeconds;
    if (len <= 0) return 0;
    final n = (len ~/ 300).clamp(1, 12);
    var shaded = 0;
    for (var i = 0; i < n; i++) {
      final t = startUtc.add(Duration(
          microseconds: duration.inMicroseconds * (2 * i + 1) ~/ (2 * n)));
      final f = placeFields(t);
      final m = f.hour * 60 + f.minute + f.second / 60;
      final sun = solarPosition(t, sk.lat, sk.lon);
      final u = untilMin, fr = fromMin;
      final morning = u != null &&
          (sk.untilAlong == null ? m < u : sk.shadesMorning(sun));
      final evening = fr != null &&
          (sk.fromAlong == null ? m >= fr : sk.shadesEvening(sun));
      if (morning || evening) shaded++;
    }
    return shaded / n;
  }

  /// The rule by the clock alone (as before MG).
  double _clockFraction(DateTime startUtc, Duration duration) {
    final t = placeFields(startUtc);
    final a = t.hour * 60 + t.minute + t.second / 60;
    final len = duration.inSeconds / 60;
    if (len <= 0) return 0;
    final b = a + len;
    double overlap(double from, double to) {
      final lo = a > from ? a : from, hi = b < to ? b : to;
      return hi > lo ? hi - lo : 0;
    }

    var shaded = 0.0;
    final u = untilMin, f = fromMin;
    if (u != null) shaded += overlap(0, u.toDouble());
    // A step that runs past midnight is at night: no sun to block.
    if (f != null) shaded += overlap(f.toDouble(), 1440);
    if (u != null && f != null && f < u) {
      // Overlapping rules: count each minute once.
      shaded -= overlap(f.toDouble(), u.toDouble());
    }
    return (shaded / len).clamp(0.0, 1.0);
  }

  /// The two times alone: the roof's fingerprint (Settings), so turning
  /// `kSeasonalShade` on or off does not start the learned yield over.
  String get clockKey => '${untilMin ?? '-'}-${fromMin ?? '-'}';

  /// For cache keys: with [sky] the converted places too.
  @override
  String toString() => sky == null ? clockKey : '$clockKey@${sky!.key}';
}

/// MG seasonal shade (internal notes, proposal 1;
/// internal notes §6: "de app onthoudt de dag van
/// invullen en rekent de tijd om"). A shade time is filled in on one day;
/// the sun stands elsewhere in other months. Here each time becomes the
/// sun's place at that moment of that day, and on other days the shade
/// follows that place, not the clock.
///
/// OWN ASSUMPTION, no source (the app cannot see the obstacle): the
/// obstacle is a block as high as the sun stood then, on the side where
/// the sun came from (the morning) or went to (the evening). In the
/// morning the sun is shaded while it is still before that direction AND
/// lower than that height; in the evening while it is past that direction
/// AND lower than that height. On the day itself this gives the time
/// that was filled in. A time on the other side of noon (shade until
/// 14:00) has no such height: then the direction alone counts. A tree
/// that loses its leaves does not follow this; the explanation says so.
class ShadeSky {
  final double lat, lon;

  /// The morning time as a place: the sun's direction ([alongOf]) and
  /// height (degrees); [untilElev] null = direction alone. [untilAlong]
  /// null: the morning time stays a clock time.
  final double? untilAlong, untilElev;

  /// The evening time as a place, as [untilAlong] and [untilElev].
  final double? fromAlong, fromElev;

  const ShadeSky._(this.lat, this.lon, this.untilAlong, this.untilElev,
      this.fromAlong, this.fromElev);

  /// OWN CHOICE, no source for the margins: only between these latitudes
  /// (degrees, north or south). The astronomy behind them: the sun can
  /// stand overhead up to the tropics (23.44°) and stays up all day
  /// beyond the polar circles (66.56°); 25 and 66 keep a margin inside. Nearer the equator the sun can pass on either side of
  /// the zenith, beyond the polar circles it can circle the sky; a
  /// direction then says too little. There the clock rule stays.
  static const minLat = 25.0, maxLat = 66.0;

  /// The sun's direction counted from the side of the equator, degrees
  /// (-180..180): negative before noon, positive after it, on both
  /// hemispheres (north: from the south; south: from the north, mirrored).
  static double alongOf(double azimuthDeg, double lat) {
    final d = lat >= 0 ? azimuthDeg - 180 : -azimuthDeg;
    return (d + 540) % 360 - 180;
  }

  /// The converted times, or null when none can be: no day known, a place
  /// outside [minLat]..[maxLat], or the sun below the horizon at both
  /// moments. [untilOn], [fromOn]: the day each time was filled in,
  /// 'yyyy-mm-dd' on the roof's clock.
  static ShadeSky? of({
    required double lat,
    required double lon,
    int? untilMin,
    String? untilOn,
    int? fromMin,
    String? fromOn,
  }) {
    if (!lat.isFinite || !lon.isFinite) return null;
    if (lat.abs() < minLat || lat.abs() > maxLat) return null;
    SolarPosition? at(int? min, String? on) {
      if (min == null || on == null) return null;
      final d = DateTime.tryParse(on);
      if (d == null) return null;
      final sun = solarPosition(
          placeDateUtc(d.year, d.month, d.day, min ~/ 60, min % 60), lat, lon);
      return sun.elevationDeg > 0 ? sun : null;
    }

    final u = at(untilMin, untilOn), f = at(fromMin, fromOn);
    if (u == null && f == null) return null;
    final ua = u == null ? null : alongOf(u.azimuthDeg, lat);
    final fa = f == null ? null : alongOf(f.azimuthDeg, lat);
    return ShadeSky._(
      lat,
      lon,
      ua,
      // Morning: a height only while the sun still climbs (before noon).
      ua == null || ua > 0 ? null : u!.elevationDeg,
      fa,
      // Evening: a height only once the sun sinks (after noon).
      fa == null || fa < 0 ? null : f!.elevationDeg,
    );
  }

  /// The morning obstacle blocks [sun].
  bool shadesMorning(SolarPosition sun) {
    final a = untilAlong;
    if (a == null) return false;
    final e = untilElev;
    return alongOf(sun.azimuthDeg, lat) < a &&
        (e == null || sun.elevationDeg < e);
  }

  /// The evening obstacle blocks [sun].
  bool shadesEvening(SolarPosition sun) {
    final a = fromAlong;
    if (a == null) return false;
    final e = fromElev;
    return alongOf(sun.azimuthDeg, lat) >= a &&
        (e == null || sun.elevationDeg < e);
  }

  /// For cache keys.
  String get key {
    String f(double? v) => v == null ? '-' : v.toStringAsFixed(2);
    return '${f(untilAlong)},${f(untilElev)},${f(fromAlong)},${f(fromElev)}';
  }
}

/// One roof plane with panels.
/// How panels are mounted, with PVsyst's constant heat-loss factor U_c in
/// W/m2K (no wind term), as listed in pvlib's pvsyst_cell documentation
/// (December 2026): free-standing 29, semi-integrated (air gap behind) 20,
/// insulated (no gap behind, e.g. in the roof) 15.
enum PanelMount {
  freeStanding(29.0),
  semiIntegrated(20.0),
  insulated(15.0);

  final double uc;
  const PanelMount(this.uc);
}

class RoofPlane {
  /// Compass direction the panels face, degrees from north, clockwise
  /// (90 = east, 180 = south, 270 = west). Stored from north so the same
  /// model works on both hemispheres (south of the equator panels face
  /// north).
  final double azimuthDeg;

  /// Tilt from horizontal in degrees (0 = flat, 90 = vertical).
  final double tiltDeg;

  /// Peak power of the panels on this plane, in kW (kWp).
  final double kwp;

  /// Plug-in (balcony) panels with their own micro-inverter: their output
  /// counts towards [PvSystem.plugInLimitKw], not the roof's.
  final bool plugIn;

  /// Review (PV model, trackers): the panels sit on a two-axis sun
  /// tracker that keeps them facing the sun; [azimuthDeg] and [tiltDeg]
  /// are then ignored. Only read while [trackersEnabled] is on.
  final bool dualAxis;

  /// How the panels are mounted, for their heat (cellTemperatureC in
  /// pv_model.dart); null = the open-rack model with roof wind. Only read
  /// while panelMountChoiceEnabled (config.dart) is on.
  final PanelMount? mount;

  const RoofPlane({
    this.mount,
    required this.azimuthDeg,
    required this.tiltDeg,
    required this.kwp,
    this.plugIn = false,
    this.dualAxis = false,
  });
}

/// The user's PV system. No personal data: only geometry and power.
class PvSystem {
  final List<RoofPlane> planes;

  /// Calibration factor the user refines over time ("Klopte het gisteren?").
  /// 1.0 = model as-is. Clamped to 0.6..1.2 by callers. Applies to the
  /// roof planes only, not to [RoofPlane.plugIn] planes ([plugInAcKw]),
  /// unless there are no roof planes: then it is the set's own factor.
  final double calibration;

  /// Max AC output of the inverter in kW, or null if unknown.
  final double? inverterLimitKw;

  /// Max AC output of all [RoofPlane.plugIn] planes together in kW (the
  /// set's inverter, never above the country's plug-in limit; one per
  /// household), or null. Roof planes
  /// next to them are not capped by it.
  final double? plugInLimitKw;

  /// System losses (wiring, soiling, inverter), as a fraction. PVGIS default
  /// is 14% -> 0.86 stays. The PVGIS user manual (JRC, "system loss")
  /// counts cables, inverters and dirt (sometimes snow) on the modules in
  /// it; the assumptions screen says so (S.aannameVerlies).
  final double systemEfficiency;

  /// Hours in which the sun is blocked ([RoofShade]); null = none.
  final RoofShade? shade;

  /// The share of sunlight the ground in front of the panels reflects;
  /// null = [kAlbedoGrass]. Read only with kGroundAlbedoChoice
  /// (config.dart) on.
  final double? groundAlbedo;

  const PvSystem({
    required this.planes,
    this.groundAlbedo,
    this.calibration = 1.0,
    this.inverterLimitKw,
    this.plugInLimitKw,
    this.systemEfficiency = 0.86,
    this.shade,
  });

  double get totalKwp => planes.fold(0.0, (s, p) => s + p.kwp);

  /// The same system with another [calibration]. Copies every field, so a
  /// new one (like [shade]) cannot be forgotten in a hand-written copy
  /// (update 1, C1: the frozen yardstick dropped the shade).
  PvSystem withCalibration(double calibration) => PvSystem(
        planes: planes,
        calibration: calibration,
        inverterLimitKw: inverterLimitKw,
        plugInLimitKw: plugInLimitKw,
        systemEfficiency: systemEfficiency,
        shade: shade,
        groundAlbedo: groundAlbedo,
      );

  /// The roof's AC from [roofAc] kW, capped by the roof's inverter
  /// ([inverterLimitKw]). Plug-in panels have their own micro-inverter and
  /// are added after this cap, never clipped by it (update 1, C2).
  double capRoofAc(double roofAc) {
    final limit = inverterLimitKw;
    return limit != null && roofAc > limit ? limit : roofAc;
  }

  /// AC output in kW of plug-in planes with [plugInDcKw] of DC power,
  /// capped by [plugInLimitKw]. Without [calibration]: that factor is
  /// measured on the roof planes only (the yearly yield and the day
  /// yields are the roof inverter's), so a shaded roof never lowers a
  /// balcony set next to it (audit a25 pv-1). Without roof planes it is
  /// the set's own factor and counts here (review 1000, PV): else a
  /// balcony-only household could never tune its forecast.
  double plugInAcKw(double plugInDcKw) {
    final own = planes.every((p) => p.plugIn) ? calibration : 1.0;
    final ac = plugInDcKw * systemEfficiency * own;
    final limit = plugInLimitKw;
    return limit != null && ac > limit ? limit : ac;
  }

  /// Highest AC output the hardware can deliver in kW: nameplate after
  /// losses, capped by the inverter. Deliberately without [calibration], so
  /// "Klopte het gisteren?" feedback moves the forecast, not the yardstick.
  double get ratedAcKw {
    var dc = 0.0, plugInDc = 0.0;
    for (final p in planes) {
      if (p.plugIn) {
        plugInDc += p.kwp;
      } else {
        dc += p.kwp;
      }
    }
    var ac = capRoofAc(dc * systemEfficiency);
    if (plugInDc > 0) {
      final plugIn = plugInDc * systemEfficiency;
      final cap = plugInLimitKw;
      ac += cap != null && cap < plugIn ? cap : plugIn;
    }
    return ac;
  }
}

/// One step of weather forecast, all in UTC and SI-ish units.
///
/// What each number means in time, per source (so that a new source is
/// held to the same meaning):
///
/// * Light ([ghi], [dni], [dhi]) is always the MEAN over the interval
///   [startUtc] .. [startUtc] + [duration], never the value at a moment:
///   [ghi] x the interval's seconds is its energy in J/m². Bright Sky
///   gives the sum of the 60 minutes BEFORE its timestamp, so its
///   timestamp is the interval's end. The weather files give hourly
///   means; the builder makes them from sums or means since the run start, from
///   three-hour sums, or (one model that gives the value at each whole
///   hour) as the mean of the hour's two ends.
/// * [dni] and [dhi] are split from the total with the sun's position at
///   the MIDDLE of the interval.
/// * [temperatureC] is not the same everywhere. From Bright Sky it is the
///   air temperature AT its timestamp, so at the END of the interval
///   (api.brightsky.dev/openapi.json, read 25 December 2026: "Air
///   temperature at timestamp", next to "Solar irradiation during
///   previous 60 minutes"). From the weather files it is the mean of the
///   hour, taken from the values at its two ends. The difference is at
///   most half an hour of temperature change and only feeds the panels'
///   temperature; it is not shown as the weather of a moment.
/// * [windMs] from Bright Sky is the mean over the interval ("Mean wind
///   speed during previous hour"); the weather files carry no wind and a
///   fixed value stands in.
/// * [estimated] is about the light of the whole interval; the cloud
///   cover it is estimated from is, as the temperature, the value at the
///   interval's end.
class WeatherStep {
  /// Start of the interval (UTC).
  final DateTime startUtc;
  final Duration duration;

  /// Global horizontal irradiance, W/m²: the mean over the interval.
  final double ghi;

  /// Direct normal irradiance, W/m² (beam, measured perpendicular to the sun).
  final double dni;

  /// Diffuse horizontal irradiance, W/m².
  final double dhi;

  /// Air temperature at 2 m, °C.
  final double temperatureC;

  /// Wind speed at 10 m, m/s.
  final double windMs;

  /// True when the sunlight is estimated from cloud cover instead of
  /// forecast as radiation (less precise).
  final bool estimated;

  /// False when the source gave no air temperature and [temperatureC] is
  /// only the stand-in for the panels' model: never shown as weather.
  final bool tempKnown;

  /// True when this hour comes (wholly or, at the seam, partly) from KNMI
  /// HARMONIE-AROME ([kKnmiForecastNl], data/knmi_nl.dart): then the app
  /// credits KNMI. Always false with that switch off.
  final bool knmi;

  const WeatherStep({
    required this.startUtc,
    required this.duration,
    required this.ghi,
    required this.dni,
    required this.dhi,
    required this.temperatureC,
    required this.windMs,
    this.estimated = false,
    this.tempKnown = true,
    this.knmi = false,
  });

  DateTime get midUtc => startUtc.add(duration ~/ 2);
}
