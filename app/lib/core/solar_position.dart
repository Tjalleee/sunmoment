import 'dart:math';

/// Position of the sun at a moment in time, seen from a point on earth.
class SolarPosition {
  /// Angle between the sun and the vertical, in degrees (0 = straight up).
  final double zenithDeg;

  /// Compass direction of the sun in degrees from north, clockwise
  /// (90 = east, 180 = south, 270 = west).
  final double azimuthDeg;

  const SolarPosition({required this.zenithDeg, required this.azimuthDeg});

  double get elevationDeg => 90.0 - zenithDeg;
  bool get isUp => zenithDeg < 90.0;
}

double _rad(double deg) => deg * pi / 180.0;
double _deg(double rad) => rad * 180.0 / pi;

final _j2000 = DateTime.utc(2000, 1, 1, 12);

/// The sun's position by the formulas of NOAA's Solar Calculator (Jean
/// Meeus, Astronomical Algorithms; the spreadsheet
/// NOAA_Solar_Calculations_day.xls, gml.noaa.gov/grad/solcalc). Without
/// refraction: the geometric sun, which is what lights a panel.
///
/// Until 7 November 2026 this was NOAA's shorter "general solar position"
/// series (solareqns.PDF). Measured against the calculator over a world
/// grid that was up to 0.46° off around the equinoxes (sunrise up to
/// 8 minutes at 78° N), partly because the time of day was counted twice
/// in the fractional year. Now within 0.01° (internal notes
/// wereld-zon-2026-11.md).
/// [utc] must be a UTC DateTime; latitude north-positive, longitude east-positive.
SolarPosition solarPosition(DateTime utc, double latitude, double longitude) {
  assert(utc.isUtc, 'solarPosition expects a UTC DateTime');
  // Julian century from J2000.0 (2000-01-01 12:00 UTC).
  final jc = utc.difference(_j2000).inMicroseconds /
      Duration.microsecondsPerDay /
      36525.0;
  final meanLong = (280.46646 + jc * (36000.76983 + jc * 0.0003032)) % 360;
  final meanAnom = 357.52911 + jc * (35999.05029 - 0.0001537 * jc);
  final ecc = 0.016708634 - jc * (0.000042037 + 0.0000001267 * jc);
  final m = _rad(meanAnom);
  final center = sin(m) * (1.914602 - jc * (0.004817 + 0.000014 * jc)) +
      sin(2 * m) * (0.019993 - 0.000101 * jc) +
      sin(3 * m) * 0.000289;
  final omega = _rad(125.04 - 1934.136 * jc);
  final appLong = meanLong + center - 0.00569 - 0.00478 * sin(omega);
  final meanObliq = 23 +
      (26 + (21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60) /
          60;
  final obliq = _rad(meanObliq + 0.00256 * cos(omega));
  final decl = asin(sin(obliq) * sin(_rad(appLong)));
  final y = pow(tan(obliq / 2), 2).toDouble();
  final l0 = _rad(meanLong);
  // Equation of time, minutes.
  final eqTime = 4 *
      _deg(y * sin(2 * l0) -
          2 * ecc * sin(m) +
          4 * ecc * y * sin(m) * cos(2 * l0) -
          0.5 * y * y * sin(4 * l0) -
          1.25 * ecc * ecc * sin(2 * m));

  // True solar time in minutes, then hour angle in degrees.
  final minutes = utc.hour * 60.0 +
      utc.minute +
      utc.second / 60.0 +
      utc.millisecond / 60000.0;
  final trueSolarTime = minutes + eqTime + 4.0 * longitude; // UTC: no zone
  var hourAngleDeg = trueSolarTime / 4.0 - 180.0;
  hourAngleDeg = (hourAngleDeg + 180) % 360 - 180;

  final lat = _rad(latitude);
  final ha = _rad(hourAngleDeg);

  final cosZen = sin(lat) * sin(decl) + cos(lat) * cos(decl) * cos(ha);
  final zen = acos(cosZen.clamp(-1.0, 1.0));

  // Azimuth from north, clockwise. Guard the division near zenith/horizon.
  final sinZen = sin(zen);
  double az;
  if (sinZen < 1e-6) {
    az = 180.0;
  } else {
    final sinAz = -cos(decl) * sin(ha) / sinZen;
    final cosAz = (sin(decl) - sin(lat) * cosZen) / (cos(lat) * sinZen);
    az = _deg(atan2(sinAz, cosAz));
    if (az < 0) az += 360.0;
  }
  return SolarPosition(zenithDeg: _deg(zen), azimuthDeg: az);
}

/// The sun's declination at [utc] in degrees (north-positive), by the
/// same NOAA formulas as [solarPosition].
double solarDeclinationDeg(DateTime utc) {
  final jc = utc.difference(_j2000).inMicroseconds /
      Duration.microsecondsPerDay /
      36525.0;
  final meanLong = (280.46646 + jc * (36000.76983 + jc * 0.0003032)) % 360;
  final m = _rad(357.52911 + jc * (35999.05029 - 0.0001537 * jc));
  final center = sin(m) * (1.914602 - jc * (0.004817 + 0.000014 * jc)) +
      sin(2 * m) * (0.019993 - 0.000101 * jc) +
      sin(3 * m) * 0.000289;
  final omega = _rad(125.04 - 1934.136 * jc);
  final appLong = meanLong + center - 0.00569 - 0.00478 * sin(omega);
  final meanObliq = 23 +
      (26 + (21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60) /
          60;
  final obliq = _rad(meanObliq + 0.00256 * cos(omega));
  return _deg(asin(sin(obliq) * sin(_rad(appLong))));
}

/// Global horizontal light on a cloudless sky, W/m², for the sun at
/// [cosZ] (the cosine of its zenith angle): Haurwitz (1945), with pvlib's
/// constants (pvlib.clearsky.haurwitz, after Reno et al., Sandia
/// SAND2012-2389). 0 when the sun is (nearly) down. It knows neither the
/// height above sea level nor haze, and is too dark at low sun; the
/// typical-year model absorbs that in its per-town clear share, fitted on
/// PVGIS's typical year. One place for the formula that the forecast
/// estimate, the typical year, the season and the explanation all use.
double haurwitzGhi(double cosZ) =>
    cosZ <= 0.01 ? 0.0 : 1098.0 * cosZ * exp(-0.059 / cosZ);

/// Audit of 9 December 2026, error 3: the first moment after [fromUtc]
/// (best: the town's noon) at which the geometric sun is below the
/// horizon, in steps of five minutes: when the panels stop giving power.
/// Null when the sun does not set within a day (polar summer), and when
/// it is down already at [fromUtc] (polar night: no "rond 12:00").
DateTime? sunDownAfter(DateTime fromUtc, double latitude, double longitude) {
  if (solarPosition(fromUtc, latitude, longitude).elevationDeg <= 0) {
    return null;
  }
  for (var m = 5; m <= 24 * 60; m += 5) {
    final t = fromUtc.add(Duration(minutes: m));
    if (solarPosition(t, latitude, longitude).elevationDeg <= 0) return t;
  }
  return null;
}
