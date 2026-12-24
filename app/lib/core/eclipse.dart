// N13 "Zonsverduistering" (internal notes,
// N13; werklijst-later-2026-11.md §2; flag kEclipseLine): the solar
// eclipses of 2027 to 2030 (first 2 August 2027 and 26 January 2028;
// the rest added for A-08 on 29 November 2026), and how much of the sun
// the moon covers at the user's own place.
//
// The eclipses are NASA's: the Besselian elements below are copied from
// NASA's Javascript Solar Eclipse Explorer, data file
// https://eclipse.gsfc.nasa.gov/JSEX/SE2001.js (opened 27 November 2026),
// which takes them from Espenak and Meeus, "Five Millennium Canon of Solar
// Eclipses: -1999 to +3000", NASA/TP-2006-214141. Only the numbers are
// copied, not NASA's program.
//
// The calculation is the classical one of the Besselian elements
// (Explanatory Supplement to the Astronomical Almanac; Meeus, "Elements
// of Solar Eclipses 1951-2200"): the observer's place in the fundamental
// plane (xi, eta, zeta), the distance m to the shadow axis and the radii
// L1' and L2' of the penumbra and umbra there. Magnitude
// (L1' - m) / (L1' + L2'), the moon/sun ratio (L1' - L2') / (L1' + L2'),
// and the share of the sun's disc covered (obscuration) as the overlap of
// two circles. Checked against NASA in test/eclipse_test.dart: the
// central line and the limits of the path of 2027 Aug 02
// (eclipse.gsfc.nasa.gov/SEpath/SEpath2001/SE2027Aug02Tpath.html), the
// end of the central line of 2028 Jan 26 (SE2028Jan26Apath.html), and
// London 0.968 and Paris 0.992 at 10:23 UT on 1999 Aug 11 (NASA,
// eclipse.gsfc.nasa.gov/OH/OH1999.html), and the obscuration, time and
// sun height of every eclipse of 2027-2030 at three places or more
// against IMCCE's local circumstances (opale.imcce.fr, 29 Nov 2026).
//
// Pure: no Flutter, no storage, no network.
library;

import 'dart:math';

import 'place_clock.dart' show placeFields;

/// One solar eclipse as NASA's Besselian elements give it: the
/// polynomials in t, the hours from [t0] (Terrestrial Dynamical Time on
/// [date]).
class SolarEclipse {
  /// The date of greatest eclipse, in UTC (year, month, day).
  final DateTime date;

  /// The hour (TDT) on [date] the polynomials start from.
  final double t0;

  /// ΔT = TDT − UT, seconds.
  final double deltaT;
  final List<double> x, y, d, mu, l1, l2;
  final double tanF1, tanF2;

  const SolarEclipse({
    required this.date,
    required this.t0,
    required this.deltaT,
    required this.x,
    required this.y,
    required this.d,
    required this.mu,
    required this.l1,
    required this.l2,
    required this.tanF1,
    required this.tanF2,
  });

  /// The moment t hours after [t0], in UTC.
  DateTime utcAt(double t) {
    final seconds = ((t0 + t) * 3600 - deltaT).round();
    return DateTime.utc(date.year, date.month, date.day)
        .add(Duration(seconds: seconds));
  }
}

/// Annular solar eclipse of 2027 Feb 06 (NASA, SE2001.js).
final eclipse2027Feb06 = SolarEclipse(
  date: DateTime.utc(2027, 2, 6),
  t0: 16.0,
  deltaT: 75.7,
  x: const [0.1116760, 0.4664952, -3.370e-05, -5.270e-06],
  y: const [-0.2732930, 0.2031856, 1.025e-04, -2.460e-06],
  d: const [-15.5479403, 0.0123830, 4.000e-06],
  mu: const [56.4930687, 15.0005093, 0],
  l1: const [0.5719280, -0.0000653, -1.010e-05],
  l2: const [0.0256620, -0.0000650, -1.000e-05],
  tanF1: 0.0047426,
  tanF2: 0.0047190,
);

/// Total solar eclipse of 2027 Aug 02 (NASA, SE2001.js; greatest eclipse
/// 10:06:28.6 UT, SE2027Aug02T.GIF).
final eclipse2027Aug02 = SolarEclipse(
  date: DateTime.utc(2027, 8, 2),
  t0: 10.0,
  deltaT: 76.0,
  x: const [-0.0197720, 0.5447123, -4.460e-05, -9.220e-06],
  y: const [0.1600610, -0.2111582, -1.217e-04, 3.760e-06],
  d: const [17.7624702, -0.0101810, -4.000e-06],
  mu: const [328.4225464, 15.0020962, 0],
  l1: const [0.5305960, 0.0000138, -1.280e-05],
  l2: const [-0.0154640, 0.0000137, -1.280e-05],
  tanF1: 0.0046064,
  tanF2: 0.0045834,
);

/// Annular solar eclipse of 2028 Jan 26 (NASA, SE2001.js).
final eclipse2028Jan26 = SolarEclipse(
  date: DateTime.utc(2028, 1, 26),
  t0: 15.0,
  deltaT: 76.3,
  x: const [-0.2052830, 0.4742570, -3.900e-05, -5.270e-06],
  y: const [0.3402800, 0.1738587, 9.680e-05, -2.090e-06],
  d: const [-18.7282505, 0.0100740, 5.000e-06],
  mu: const [41.8912811, 14.9989634, 0],
  l1: const [0.5741170, 0.0000420, -9.900e-06],
  l2: const [0.0278400, 0.0000418, -9.900e-06],
  tanF1: 0.0047501,
  tanF2: 0.0047264,
);

/// Total solar eclipse of 2028 Jul 22 (NASA, SE2001.js).
final eclipse2028Jul22 = SolarEclipse(
  date: DateTime.utc(2028, 7, 22),
  t0: 3.0,
  deltaT: 76.6,
  x: const [-0.1544090, 0.5449892, -2.140e-05, -8.690e-06],
  y: const [-0.5864240, -0.1746085, -1.021e-04, 2.960e-06],
  d: const [20.1823101, -0.0079740, -5.000e-06],
  mu: const [223.3786774, 15.0010176, 0],
  l1: const [0.5352370, -0.0000859, -1.230e-05],
  l2: const [-0.0108460, -0.0000854, -1.220e-05],
  tanF1: 0.0046016,
  tanF2: 0.0045786,
);

/// Partial solar eclipse of 2029 Jan 14 (NASA, SE2001.js).
final eclipse2029Jan14 = SolarEclipse(
  date: DateTime.utc(2029, 1, 14),
  t0: 17.0,
  deltaT: 76.9,
  x: const [-0.4074440, 0.5081525, -3.930e-05, -6.460e-06],
  y: const [0.9810550, 0.1455283, 9.210e-05, -1.990e-06],
  d: const [-21.1630096, 0.0072410, 6.000e-06],
  mu: const [72.6928864, 14.9976320, 0],
  l1: const [0.5626660, 0.0001189, -1.090e-05],
  l2: const [0.0164460, 0.0001183, -1.080e-05],
  tanF1: 0.0047541,
  tanF2: 0.0047304,
);

/// Partial solar eclipse of 2029 Jun 12 (NASA, SE2001.js).
final eclipse2029Jun12 = SolarEclipse(
  date: DateTime.utc(2029, 6, 12),
  t0: 4.0,
  deltaT: 77.2,
  x: const [-0.0107990, 0.5247606, 1.040e-05, -6.540e-06],
  y: const [1.2954130, -0.0176365, -2.057e-04, 2.900e-07],
  d: const [23.1593208, 0.0025910, -5.000e-06],
  mu: const [240.0355835, 14.9991999, 0],
  l1: const [0.5566620, -0.0001027, -1.040e-05],
  l2: const [0.0104720, -0.0001022, -1.030e-05],
  tanF1: 0.0046048,
  tanF2: 0.0045819,
);

/// Partial solar eclipse of 2029 Jul 11 (NASA, SE2001.js).
final eclipse2029Jul11 = SolarEclipse(
  date: DateTime.utc(2029, 7, 11),
  t0: 16.0,
  deltaT: 77.2,
  x: const [-0.1373470, 0.5252634, -9.600e-06, -7.100e-06],
  y: const [-1.4271491, -0.1280417, -7.690e-05, 1.890e-06],
  d: const [22.0024509, -0.0054230, -5.000e-06],
  mu: const [58.6025696, 15.0000067, 0],
  l1: const [0.5487560, -0.0001269, -1.100e-05],
  l2: const [0.0026050, -0.0001263, -1.090e-05],
  tanF1: 0.0045994,
  tanF2: 0.0045765,
);

/// Partial solar eclipse of 2029 Dec 05 (NASA, SE2001.js).
final eclipse2029Dec05 = SolarEclipse(
  date: DateTime.utc(2029, 12, 5),
  t0: 15.0,
  deltaT: 77.5,
  x: const [-0.0638330, 0.5766353, -2.700e-06, -9.510e-06],
  y: const [-1.0596660, -0.0140165, 2.295e-04, 1.100e-07],
  d: const [-22.4454498, -0.0050540, 6.000e-06],
  mu: const [47.3098488, 14.9971743, 0],
  l1: const [0.5406420, 0.0000699, -1.280e-05],
  l2: const [-0.0054690, 0.0000695, -1.280e-05],
  tanF1: 0.0047446,
  tanF2: 0.0047209,
);

/// Annular solar eclipse of 2030 Jun 01 (NASA, SE2001.js): seen early
/// in the morning in every supported country (product decision 27 Nov
/// 2026, internal notes; internal notes).
final eclipse2030Jun01 = SolarEclipse(
  date: DateTime.utc(2030, 6, 1),
  t0: 6.0,
  deltaT: 77.8,
  x: const [-0.2693910, 0.5056371, 1.820e-05, -5.680e-06],
  y: const [0.5519770, 0.0210150, -1.586e-04, -1.600e-07],
  d: const [22.0613003, 0.0055810, -5.000e-06],
  mu: const [270.5398254, 14.9997025, 0],
  l1: const [0.5661500, -0.0000130, -9.700e-06],
  l2: const [0.0199120, -0.0000129, -9.700e-06],
  tanF1: 0.0046120,
  tanF2: 0.0045890,
);

/// Total solar eclipse of 2030 Nov 25 (NASA, SE2001.js).
final eclipse2030Nov25 = SolarEclipse(
  date: DateTime.utc(2030, 11, 25),
  t0: 7.0,
  deltaT: 78.1,
  x: const [0.0441500, 0.5787798, 1.770e-05, -9.780e-06],
  y: const [-0.3926600, -0.0551891, 1.744e-04, 8.300e-07],
  d: const [-20.7609997, -0.0079890, 5.000e-06],
  mu: const [288.2745972, 14.9983616, 0],
  l1: const [0.5382130, -0.0000379, -1.300e-05],
  l2: const [-0.0078850, -0.0000377, -1.300e-05],
  tanF1: 0.0047361,
  tanF2: 0.0047125,
);

/// The eclipses the app knows: every solar eclipse from 2027 to 2030 in
/// NASA's SE2001.js (A-08, 29 Nov 2026). A later one needs its elements
/// from the same NASA file.
final kSolarEclipses = [
  eclipse2027Feb06,
  eclipse2027Aug02,
  eclipse2028Jan26,
  eclipse2028Jul22,
  eclipse2029Jan14,
  eclipse2029Jun12,
  eclipse2029Jul11,
  eclipse2029Dec05,
  eclipse2030Jun01,
  eclipse2030Nov25,
];

/// The eclipse seen from one place at one moment.
class EclipseMoment {
  /// The eclipse magnitude: the part of the sun's diameter covered.
  final double magnitude;

  /// The moon's apparent diameter over the sun's.
  final double ratio;

  /// The part of the sun's disc covered, 0..1 (obscuration).
  final double cover;

  /// The sun's height above the horizon, degrees (geometric).
  final double sunAltitude;

  /// Hours to the moment of greatest eclipse at this place (Newton step).
  final double toGreatest;
  const EclipseMoment(this.magnitude, this.ratio, this.cover,
      this.sunAltitude, this.toGreatest);
}

double _poly(List<double> c, double t) {
  var r = 0.0;
  for (var i = c.length - 1; i >= 0; i--) {
    r = r * t + c[i];
  }
  return r;
}

double _dpoly(List<double> c, double t) {
  var r = 0.0;
  for (var i = c.length - 1; i >= 1; i--) {
    r = r * t + i * c[i];
  }
  return r;
}

const _rad = pi / 180;

/// The eclipse [e] at [lat], [lonEast] (degrees, east positive), [t]
/// hours after [SolarEclipse.t0]; at sea level.
EclipseMoment eclipseMomentAt(
    SolarEclipse e, double lat, double lonEast, double t) {
  final phi = lat * _rad;
  final u0 = atan(0.99664719 * tan(phi));
  final rhoSin = 0.99664719 * sin(u0);
  final rhoCos = cos(u0);
  final x = _poly(e.x, t), y = _poly(e.y, t);
  final dx = _dpoly(e.x, t), dy = _dpoly(e.y, t);
  final d = _poly(e.d, t) * _rad, dd = _dpoly(e.d, t) * _rad;
  final h = (_poly(e.mu, t) + lonEast - 0.00417807 * e.deltaT) * _rad;
  final dmu = _dpoly(e.mu, t) * _rad;
  final xi = rhoCos * sin(h);
  final eta = rhoSin * cos(d) - rhoCos * cos(h) * sin(d);
  final zeta = rhoSin * sin(d) + rhoCos * cos(h) * cos(d);
  final dxi = dmu * rhoCos * cos(h);
  final deta = dmu * xi * sin(d) - zeta * dd;
  final u = x - xi, v = y - eta;
  final a = dx - dxi, b = dy - deta;
  final l1 = _poly(e.l1, t) - zeta * e.tanF1;
  final l2 = _poly(e.l2, t) - zeta * e.tanF2;
  final m = sqrt(u * u + v * v);
  final alt =
      asin(sin(phi) * sin(d) + cos(phi) * cos(d) * cos(h)) / _rad;
  return EclipseMoment(
    (l1 - m) / (l1 + l2),
    (l1 - l2) / (l1 + l2),
    _cover(m, l1, l2),
    alt,
    -(u * a + v * b) / (a * a + b * b),
  );
}

/// The part of the sun's disc behind the moon: the overlap of a sun of
/// radius 1 and a moon of radius k at distance c (both in sun radii).
double _cover(double m, double l1, double l2) {
  final sun = (l1 + l2) / 2;
  final k = (l1 - l2) / (l1 + l2);
  final c = m / sun;
  if (c >= 1 + k) return 0;
  if (c <= (k - 1).abs()) return k >= 1 ? 1 : k * k;
  final a1 = acos(((c * c + 1 - k * k) / (2 * c)).clamp(-1.0, 1.0));
  final a2 = acos(((c * c + k * k - 1) / (2 * c * k)).clamp(-1.0, 1.0));
  final lens = a1 +
      k * k * a2 -
      0.5 * sqrt(max(0.0, (-c + 1 + k) * (c + 1 - k) * (c - 1 + k) * (c + 1 + k)));
  return (lens / pi).clamp(0.0, 1.0);
}

/// The moment of greatest eclipse at a place, wherever the sun stands
/// (as NASA's tables give it): t in hours after [SolarEclipse.t0].
({double t, EclipseMoment at}) greatestEclipse(
    SolarEclipse e, double lat, double lonEast) {
  var t = 0.0;
  for (var i = 0; i < 50; i++) {
    final step = eclipseMomentAt(e, lat, lonEast, t).toGreatest;
    t += step;
    if (step.abs() < 1e-6) break;
  }
  return (t: t, at: eclipseMomentAt(e, lat, lonEast, t));
}

/// What a place sees of an eclipse while the sun is up: from [fromUtc] to
/// [toUtc] the moon covers part of the sun, at most [cover] (0..1) at
/// [maxUtc], with the sun [maxAltitude] degrees high then.
class EclipseAtPlace {
  final SolarEclipse eclipse;
  final DateTime fromUtc, toUtc, maxUtc;
  final double cover, maxAltitude;
  const EclipseAtPlace(this.eclipse, this.fromUtc, this.toUtc, this.maxUtc,
      this.cover, this.maxAltitude);
}

/// [e] at [lat], [lonEast] in daylight, by the minute over the eight
/// hours of the elements; null when the moon covers nothing of the sun
/// while it is above the horizon there.
EclipseAtPlace? eclipseInDaylight(
    SolarEclipse e, double lat, double lonEast) {
  int? first, last, best;
  var bestCover = 0.0, bestAlt = 0.0;
  for (var i = -240; i <= 240; i++) {
    final at = eclipseMomentAt(e, lat, lonEast, i / 60);
    if (at.sunAltitude <= 0 || at.cover <= 0) continue;
    first ??= i;
    last = i;
    if (at.cover > bestCover) {
      bestCover = at.cover;
      bestAlt = at.sunAltitude;
      best = i;
    }
  }
  if (best == null) return null;
  return EclipseAtPlace(e, e.utcAt(first! / 60), e.utcAt(last! / 60),
      e.utcAt(best / 60), bestCover, bestAlt);
}

/// The smallest share of the sun covered for the line on Today: below it
/// panels lose little. OWN CHOICE, not from a source (owner may change).
const kEclipseMinCover = 0.2;

/// The sun must stand at least this high at the greatest cover: lower,
/// panels give little anyway (the eclipse of 26 January 2028 reaches
/// Europe at sunset). OWN CHOICE, not from a source.
const kEclipseMinSunAltitude = 10.0;

/// The eclipse whose greatest cover falls on [day] (the place's calendar
/// day; [dayOf] turns a UTC moment into it) at [lat], [lonEast], when it
/// is noticeable for panels there ([kEclipseMinCover],
/// [kEclipseMinSunAltitude]); null on every other day.
EclipseAtPlace? noticeableEclipseOn(DateTime day, double lat, double lonEast,
    {required DateTime Function(DateTime utc) dayOf,
    List<SolarEclipse>? eclipses}) {
  for (final e in eclipses ?? kSolarEclipses) {
    // An eclipse is over within a few hours of its date in UTC.
    final near = DateTime(e.date.year, e.date.month, e.date.day);
    if ((DateTime(day.year, day.month, day.day).difference(near).inDays)
            .abs() >
        1) {
      continue;
    }
    final seen = eclipseInDaylight(e, lat, lonEast);
    if (seen == null ||
        seen.cover < kEclipseMinCover ||
        seen.maxAltitude < kEclipseMinSunAltitude) {
      continue;
    }
    final d = dayOf(seen.maxUtc);
    if (d.year == day.year && d.month == day.month && d.day == day.day) {
      return seen;
    }
  }
  return null;
}

/// [utc] rounded down ([up] false) or up to the half hour: the rough band
/// the line shows (N13: "een ruwe band, geen minuten"). On the town's
/// clock, as the planner's half hours (roundToHalfHour): rounded on UTC,
/// a town 45 minutes off a half hour (Kathmandu, Chatham, Eucla) got a
/// band such as "11:45–13:15" (group U, ronde 4).
DateTime halfHour(DateTime utc, {required bool up}) {
  const half = 30 * 60 * 1000;
  final off = placeFields(utc).timeZoneOffset.inMilliseconds;
  final ms = utc.millisecondsSinceEpoch + off;
  final r = (up ? (ms + half - 1) ~/ half : ms ~/ half) * half;
  return DateTime.fromMillisecondsSinceEpoch(r - off, isUtc: true);
}

/// The covered share for the line: to the nearest ten percent, at least
/// ten.
int coverPercent(double cover) => max(10, (cover * 10).round() * 10);
