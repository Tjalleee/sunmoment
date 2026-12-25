import 'dart:math';

import 'place_clock.dart';
import 'pv_model.dart' show clearBeamNormal, meanCosZenith;
import 'pv_system.dart';
import 'solar_position.dart';

/// For a household without panels: when the sun is strongest on a day,
/// for the line "Vandaag vooral zon tussen 11:00 en 14:00". Only the
/// weather, never a plan or a saving.

/// The share of the day's strongest sunlight that still counts as "the
/// sun is strong": around the peak, every step with at least this much.
/// Own choice: on a clear winter day in the Netherlands it gives about
/// 11:00–14:00, on a clear summer day about 10:00–17:00.
const kStrongSunShare = 0.6;

/// Below this the day has no sun worth naming a time for, W/m² (the
/// strongest step of the day). Own choice: thick clouds give less.
const kNameSunGhi = 120.0;

/// With a place: the floor is at most this share of the clear-sky light
/// (Haurwitz 1945, as in brightsky.dart) at the sunniest step. Far north in
/// winter a cloudless noon stays under [kNameSunGhi] (Helsinki in December
/// about 75 W/m² clear sky), so without this the line vanished on exactly
/// the clear days. Own choice: in the Netherlands in winter (clear sky
/// about 200 W/m² at noon) this stays close to [kNameSunGhi].
const kNameSunClearShare = 0.5;

/// The floor under the day's strongest step for a place: [kNameSunGhi], or
/// lower where even a clear sky gives less ([kNameSunClearShare]).
double nameSunFloor(DateTime peakMidUtc, double latitude, double longitude) {
  final sun = solarPosition(peakMidUtc, latitude, longitude);
  final cosZ = cos(sun.zenithDeg * pi / 180);
  final clear = cosZ <= 0.01 ? 0.0 : 1098 * cosZ * exp(-0.059 / cosZ);
  return min(kNameSunGhi, kNameSunClearShare * clear);
}

/// The stretch around the day's sunniest step where the sunlight stays at
/// [kStrongSunShare] of it or more, rounded to the nearest whole hours on
/// the town's clock (a half hour outward). Null when [steps] has no step with [kNameSunGhi] or more
/// (with [latitude] and [longitude]: [nameSunFloor] or more).
({DateTime fromUtc, DateTime toUtc})? strongestSun(List<WeatherStep> steps,
    {double? latitude, double? longitude}) {
  if (steps.isEmpty) return null;
  var peak = 0;
  for (var i = 1; i < steps.length; i++) {
    if (steps[i].ghi > steps[peak].ghi) peak = i;
  }
  final most = steps[peak].ghi;
  final peakMid = steps[peak].startUtc.add(steps[peak].duration ~/ 2);
  final nameFloor = latitude == null || longitude == null
      ? kNameSunGhi
      : nameSunFloor(peakMid, latitude, longitude);
  if (most < nameFloor || most <= 0) return null;
  final floor = most * kStrongSunShare;
  var a = peak, b = peak;
  while (a > 0 && steps[a - 1].ghi >= floor) {
    a--;
  }
  while (b < steps.length - 1 && steps[b + 1].ghi >= floor) {
    b++;
  }
  final from = steps[a].startUtc;
  final to = steps[b].startUtc.add(steps[b].duration);
  // R12 #12: strong sun around the clock (midnight sun): "02:00–02:00"
  // says nothing; no line then.
  if (to.difference(from) >= const Duration(hours: 23)) return null;
  // Whole hours on the town's clock (a half-hour zone too): each to the
  // nearest hour, a half hour outward. Rounding always outward made
  // quarter-hour steps up to nearly two hours wider than the sun.
  final fromMin = placeFields(from).minute;
  final toMin = placeFields(to).minute;
  var fromUtc = fromMin <= 30
      ? from.subtract(Duration(minutes: fromMin))
      : from.add(Duration(minutes: 60 - fromMin));
  var toUtc = toMin == 0
      ? to
      : toMin >= 30
          ? to.add(Duration(minutes: 60 - toMin))
          : to.subtract(Duration(minutes: toMin));
  // Never an empty stretch: at least the hour around it.
  if (!toUtc.isAfter(fromUtc)) toUtc = fromUtc.add(const Duration(hours: 1));
  return (fromUtc: fromUtc, toUtc: toUtc);
}

/// The part of the day with sun, 0 to 1: per step the direct light against
/// that of a clear sky ([clearBeamNormal]), averaged over the time the sun
/// is above 5 degrees. Null with less than [kSunShareMinHours] of such
/// time (deep winter in the north, or a day half known).
///
/// Against the measured share of minutes with more than 120 W/m² direct
/// light (the World Meteorological Organization's sunshine): correlation
/// 0.98, on average 0.05 too low (388 days of 2025, NOAA SURFRAD).
double? sunShareOfDay(
    List<WeatherStep> steps, double latitude, double longitude) {
  var share = 0.0, time = 0.0;
  for (final s in steps) {
    final cosZ = meanCosZenith(s.startUtc, s.duration, latitude, longitude);
    if (cosZ <= 0.087) continue;
    final hours = s.duration.inMinutes / 60;
    time += hours;
    share += hours * min(1.0, max(0.0, s.dni) / clearBeamNormal(cosZ));
  }
  return time < kSunShareMinHours ? null : share / time;
}

/// Own choice: below this [sunShareOfDay] says nothing.
const kSunShareMinHours = 3;
