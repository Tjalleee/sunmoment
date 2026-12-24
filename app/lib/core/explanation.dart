import 'dart:math';

import 'day_plan.dart' show DayPlan, DayVerdict;
import 'pv_system.dart';
import 'solar_position.dart';

/// What kind of day it is, for the one-line "dagverslag". The wording lives
/// in the translations and stays humble ("estimate", "probably") on purpose —
/// see internal notes §1.2.
enum ExplanationKind {
  heat,
  heavyClouds,
  mixedClouds,

  /// Review (explanation): an even grey day (fog, stratus, a thin cloud
  /// layer): less light all day, without the sun coming and going.
  evenGrey,
  clearCool,
  clearLowSun,
}

/// Classifies a day's weather for the explanation line. [pct] is the
/// estimated heat loss in percent (only meaningful for [ExplanationKind.heat]).
/// Returns null when there is nothing worth saying. Heuristics only.
({ExplanationKind kind, int pct, double noonElevationDeg})? dayExplanation({
  required List<WeatherStep> steps,
  required double latitude,
  required double longitude,
}) {
  if (steps.isEmpty) return null;

  var ghiSum = 0.0, clearSum = 0.0;
  // Review (explanation): the heat loss is weighted by the light, so it
  // is a share of the day's output and not a plain mean over the steps
  // (a hot hour at 150 W/m² counted as much as one at 900 W/m²).
  var heatLossWeighted = 0.0, heatGhi = 0.0;
  var tempSum = 0.0, tempN = 0;
  var noonElevation = -90.0;
  // Review (explanation): "the sun comes and goes" needs the light to
  // change through the day. The day's sum alone cannot tell broken
  // clouds from an even thin layer or haze; the spread of the hours'
  // own share of a clear sky can.
  var minRatio = double.infinity, maxRatio = 0.0;
  for (final w in steps) {
    final sun = solarPosition(w.midUtc, latitude, longitude);
    if (!sun.isUp) continue;
    noonElevation = max(noonElevation, 90.0 - sun.zenithDeg);
    // GROUP-O (angle 142): a clear sky through the air the low sun shines
    // through (Haurwitz 1945, as season.dart and flex_load.dart). The
    // flat 950 W/m² x cos(zenith) left out that air: a cloudless
    // December day at 52° N came out at 0.8 of "clear" (no line at all)
    // and at 60° N at 0.7 ("wisselend bewolkt: de zon komt en gaat").
    // 0.059 is pvlib's constant (pvlib.clearsky.haurwitz, after Reno et
    // al., Sandia SAND2012-2389); some sources give 0.057 (~0.2 % apart).
    final cosZ = cos(sun.zenithDeg * pi / 180.0);
    final clear = haurwitzGhi(cosZ);
    clearSum += clear;
    if (clear > 100) {
      final r = w.ghi / clear;
      minRatio = min(minRatio, r);
      maxRatio = max(maxRatio, r);
    }
    ghiSum += w.ghi;
    tempSum += w.temperatureC;
    tempN++;
    if (w.ghi > 100) {
      // The coefficients of pv_model.dart, but on the horizontal light:
      // the roof is not known here, so this estimates the heat loss of a
      // flat-ish roof, not the forecast's own number. Below 25 °C the
      // cells gain a little; the line only names a loss.
      final windRoof = w.windMs * 0.6;
      final cellTemp = w.temperatureC + w.ghi / (25.0 + 6.84 * windRoof);
      final loss = 0.0035 * max(0.0, cellTemp - 25.0);
      heatLossWeighted += loss * w.ghi;
      heatGhi += w.ghi;
    }
  }
  if (clearSum <= 0) return null;
  final cloudRatio = (ghiSum / clearSum).clamp(0.0, 1.2);
  final heatLoss = heatGhi == 0 ? 0.0 : heatLossWeighted / heatGhi;
  final meanTemp = tempN == 0 ? 0.0 : tempSum / tempN;
  ({ExplanationKind kind, int pct, double noonElevationDeg}) say(
          ExplanationKind kind,
          [int pct = 0]) =>
      (kind: kind, pct: pct, noonElevationDeg: noonElevation);

  // Review (explanation): the clouds first. A warm grey day with a few
  // sunny moments is "heavy clouds", not "x % less because of heat".
  if (cloudRatio < 0.35) return say(ExplanationKind.heavyClouds);
  if (heatLoss >= 0.04) {
    return say(ExplanationKind.heat, (heatLoss * 100).round());
  }
  if (cloudRatio < 0.75) {
    // An even grey (fog, stratus, haze) is not "comes and goes".
    // Review (explanation): it got no line at all; now it is named.
    if (maxRatio - minRatio < kMixedCloudsMinSpread) {
      return say(ExplanationKind.evenGrey);
    }
    return say(ExplanationKind.mixedClouds);
  }
  // 0.75 to 0.85: no line on purpose, neither grey nor clear enough to
  // name (internal notes, step 5b).
  // "Cool enough" only when the daytime air is below 25 °C (the panels'
  // rated cell temperature); a warm day is not called cool.
  if (cloudRatio >= 0.85 && meanTemp < 25.0) {
    return say(ExplanationKind.clearCool);
  }
  return null;
}

/// Review (explanation): how far the hours' share of a clear sky must
/// differ (highest minus lowest) before a day is called "wisselend
/// bewolkt". OWN ASSUMPTION, no source.
const double kMixedCloudsMinSpread = 0.25;

/// Review (explanation): at or above this noon elevation the sun is not
/// "too low at this time of year" (at 52° N from about early April to
/// early September). A grey plan on such a day has another cause (use, a
/// full battery, the roof's direction), so no clearLowSun line.
const double kLowSunMaxElevationDeg = 40.0;

/// A clear sky on a day the roof still judges as "little sun" (an east-west
/// or north roof in winter) must not be called top conditions. GROUP-O
/// (angle 142): the controller also passes [lowSun] for a "wisselend" day
/// without a window, so a cloudless day under "Wisselend" says why too.
ExplanationKind explanationFor(ExplanationKind kind, {required bool lowSun}) =>
    kind == ExplanationKind.clearCool && lowSun
        ? ExplanationKind.clearLowSun
        : kind;

/// GROUP-O (angle 142): [explanationFor] for the day's [plan]: "little
/// sun" is a "weinig zon" day, or a "wisselend" one without a window (an
/// east roof in February under a cloudless sky). With a window the line
/// would contradict the plan: then no "too low".
///
/// Update 1, C48 (u1today): the reason the plan is grey is passed on.
/// [snow]: the user marked the panels as under snow; the weather is not
/// why, so no weather line at all (null; Today says "Panelen onder
/// sneeuw"). A heat pump that took the sun ([DayPlan.heatingTookTheSun])
/// is not a low sun either: then never [ExplanationKind.clearLowSun].
///
/// [noonElevationDeg]: the sun's highest elevation that day (from
/// [dayExplanation]); at or above [kLowSunMaxElevationDeg] the sun is
/// never called too low.
ExplanationKind? explanationForPlan(ExplanationKind kind, DayPlan plan,
    {bool snow = false, double? noonElevationDeg}) {
  if (snow) return null;
  if (plan.heatingTookTheSun) return kind;
  if (noonElevationDeg != null && noonElevationDeg >= kLowSunMaxElevationDeg) {
    return kind;
  }
  return explanationFor(kind,
      lowSun: plan.verdict == DayVerdict.weinigZon ||
          (plan.verdict == DayVerdict.wisselend &&
              plan.windowStartUtc == null));
}
