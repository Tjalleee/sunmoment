import 'dart:math';

import '../data/settings.dart';
import 'day_plan.dart';
import 'pv_model.dart';
import 'pv_system.dart';
import 'solar_position.dart';

/// The winter card (brainstorm-2-2026-11.md §4.1): in which months an
/// ordinary day gives this roof too little sun for a window, from the
/// app's own model, not from a fixed date.
///
/// An ordinary day of a month: per hour the expected power of the typical
/// year at this place ([clearSkyMixAt]: the town's share of clear hours in
/// that month, the rest cloudy at its cloudy level), averaged over the 8th,
/// 15th and 22nd. The month is low when that day's best hour stays below
/// the planner's own "wisselend" level ([verdictBasis]): then even an
/// ordinary day there has no window, and only sunny days do. [heatingKw]:
/// a heat pump's daytime load ([PlanContext.heatingLoadKw]), as the plan
/// counts it ([verdictBasis] raises the yardstick by it, as the plan
/// does: update 2, u2money, D19). [heatingByMonth] (12 values, January
/// first): that load per month instead, so January's heating is not
/// laid on April ([lowSunMonthsFor] gives it from the settings).
List<bool> lowSunMonths(PvSystem system, double latitude, double longitude,
    {required bool someoneHome,
    double heatingKw = 0,
    List<double>? heatingByMonth}) {
  final heat = heatingByMonth != null && heatingByMonth.length == 12
      ? heatingByMonth
      : List.filled(12, heatingKw);
  // Group N (round 3): everything the model reads of the roof
  // ([typicalYearKey]: also the mount, a tracker and the ground), shade
  // included, so a change gives a new answer, not the kept one.
  final key = '${typicalYearKey(system, latitude, longitude)}|$someoneHome'
      '${heat.every((h) => h == 0) ? '' : '|h${heat.join(',')}'}';
  final kept = _cache[key];
  if (kept != null) return kept;
  final peaks = ordinaryDayPeakKw(system, latitude, longitude);
  final low = [
    for (var m = 0; m < 12; m++)
      peaks[m] <
          verdictBasis(
                  capacityKw: system.ratedAcKw,
                  someoneHome: someoneHome,
                  heatingKw: heat[m])
              .mixedKw
  ];
  if (_cache.length > 20) _cache.clear();
  _cache[key] = low;
  return low;
}

final _cache = <String, List<bool>>{};

/// Update 2 (u2money, D19): the low months of [s]'s roof, for every
/// surface (the winter card and the paywall's low-sun line ask the same
/// question, so they give one answer): the week schedule's usual answer
/// for "someone home", and the heat pump's load per month
/// ([Settings.extraLoadKwOn] averaged over the same sample days as
/// [ordinaryDayPeakKw]: the 8th, 15th and 22nd) as the plan counts it.
List<bool> lowSunMonthsFor(Settings s) => lowSunMonths(
    s.toPvSystem(), s.lat, s.lon,
    someoneHome: s.homeMostDays,
    heatingByMonth: [
      for (var m = 1; m <= 12; m++)
        [8, 15, 22]
                .map((d) => s.extraLoadKwOn(DateTime(2023, m, d)))
                .reduce((a, b) => a + b) /
            3
    ]);

/// Update 2 (u2money, D19): the month (1..12) the sun comes back for
/// [s]'s roof when [nowPlace]'s month is a low one ([sunBackMonth]);
/// null without panels or when it is no low month.
int? sunBackMonthFor(Settings s, DateTime nowPlace) {
  if (!s.hasPanels) return null;
  return sunBackMonth(lowSunMonthsFor(s), nowPlace.month);
}

/// Per calendar month (index 0 = January), the best hour of an ordinary
/// day in kW (see [lowSunMonths]).
List<double> ordinaryDayPeakKw(
    PvSystem system, double latitude, double longitude) {
  final mix = clearSkyMixAt(latitude, longitude);
  final peaks = List.filled(12, 0.0);
  for (var m = 0; m < 12; m++) {
    // The hour of the day (UTC) -> the sum over the sample days.
    final byHour = List.filled(24, 0.0);
    const days = [8, 15, 22];
    for (final d in days) {
      for (var h = 0; h < 24; h++) {
        final mid = DateTime.utc(2023, m + 1, d, h, 30);
        final sun = solarPosition(mid, latitude, longitude);
        if (!sun.isUp) continue;
        final cosZ = cos(sun.zenithDeg * pi / 180);
        if (cosZ <= 0.01) continue;
        // Clear sky (Haurwitz), as typicalYearRuns.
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
                windMs: 3,
              ),
              sun);
        }

        final cloudy = kw(mix.cloudyLevel);
        final share = mix.monthly[m];
        byHour[h] += max(0.0, cloudy + share * (kw(1) - cloudy));
      }
    }
    peaks[m] = byHour.fold(0.0, max) / days.length;
  }
  return peaks;
}

/// The month (1..12) in which ordinary days give a window again, when
/// [month] (1..12) is a low month of [low] ([lowSunMonths]). Null when
/// [month] is not low, or when every month is low (then a month would be
/// a guess).
int? sunBackMonth(List<bool> low, int month) {
  if (!low[month - 1] || low.every((l) => l)) return null;
  for (var i = 1; i <= 12; i++) {
    final m = (month - 1 + i) % 12;
    if (!low[m]) return m + 1;
  }
  return null;
}

/// GROUP-O (angle 141): whether the days grow longer on [day] (a date on
/// the town's calendar) at [latitude]: whether the sun's declination at
/// noon (UTC) of [day] lies nearer to the town's own hemisphere than a
/// day before. From the exact solstice ([solarDeclinationDeg]), so the
/// line comes on the first longer day, also when the solstice falls on
/// the 20th. Never between the tropics ([kTropicLatitudeDeg]: there the
/// day hardly changes), and not in the polar night (the sun does not
/// rise at all that day). A plain fact, no forecast: more daylight is
/// not more sun on the roof yet.
bool daysGrowLonger(DateTime day, double latitude) {
  if (latitude.abs() < kTropicLatitudeDeg) return false;
  final noon = DateTime.utc(day.year, day.month, day.day, 12);
  final decl = solarDeclinationDeg(noon);
  final before =
      solarDeclinationDeg(noon.subtract(const Duration(days: 1)));
  if (isPolarNight(day, latitude)) return false;
  return latitude >= 0 ? decl > before : decl < before;
}

/// Polar night on [day] (a date on the town's calendar) at [latitude]:
/// the sun's highest point (noon, UTC) stays below the horizon, so the
/// sun does not rise at all that day.
///
/// Group AA (round 5): "rise" as sunrise is counted
/// ([kSunriseDepressionDeg]), not the geometric horizon the panels'
/// model uses: in Tromsø the sun is back above the horizon from about
/// 15 January, while the geometric centre stays under it until about
/// the 21st, and the week said "De zon komt hier deze dagen niet op" on
/// days the sun did rise.
bool isPolarNight(DateTime day, double latitude) {
  final noon = DateTime.utc(day.year, day.month, day.day, 12);
  return 90 - (latitude - solarDeclinationDeg(noon)).abs() <=
      -kSunriseDepressionDeg;
}

/// Group AA (round 5): how far below the geometric horizon the sun's
/// centre stands at sunrise and sunset, degrees: the refraction of the air
/// and the sun's upper edge. NOAA's solar equations (solareqns.PDF,
/// gml.noaa.gov/grad/solcalc; internal notes §1):
/// "the zenith is set to 90.833°".
const kSunriseDepressionDeg = 0.833;

/// GROUP-R (angles 172 and 173): the tropics end here, degrees of
/// latitude from the equator. Nearer to it there is no low-sun half year.
/// The earth's axial tilt: 23.44° in 2026 by NOAA's formula for the mean
/// obliquity ([solarPosition], gml.noaa.gov/grad/solcalc), not 23.5.
const kTropicLatitudeDeg = 23.44;

/// Whether [nowLocal] (the town's clock) lies in the low-sun half year at
/// [latitude]: October to March in the north, April to September in the
/// south, never between the tropics ([kTropicLatitudeDeg]). By the
/// calendar, not by the roof ([lowSunMonths] is the roof's own answer).
///
/// One rule for the winter Sunday message's slot (`weeklySlotFor`,
/// background) and the promise of that message on the notification card
/// (ui/today/ask_cards.dart): what is promised is what can come.
bool lowSunHalfYear(DateTime nowLocal, double latitude) {
  if (latitude.abs() < kTropicLatitudeDeg) return false;
  final northWinter = nowLocal.month <= 3 || nowLocal.month >= 10;
  return northWinter == (latitude >= 0);
}

/// The spring at [latitude] that [day] lies in: its first day (1 March in
/// the north, 1 September in the south; three months), or null outside
/// spring and between the tropics ([kTropicLatitudeDeg]). By the calendar,
/// as [lowSunHalfYear].
DateTime? springStart(DateTime day, double latitude) {
  if (latitude.abs() < kTropicLatitudeDeg) return null;
  final first = latitude >= 0 ? 3 : 9;
  return day.month >= first && day.month < first + 3
      ? DateTime(day.year, first)
      : null;
}

/// c5pkg4 (concurrentie p5-A): this roof's share of a typical year's
/// yield per calendar month (12 values, January first, together 1), from
/// the same model and town mix as [typicalYearKwh]. Null when the model
/// gives nothing (no panels, or the sun never rises far enough).
List<double>? monthSunShares(
    PvSystem system, double latitude, double longitude) {
  final kwh = typicalMonthKwh(system, latitude, longitude);
  final total = kwh.fold(0.0, (a, b) => a + b);
  return total > 0 ? [for (final k in kwh) k / total] : null;
}

/// Group "seizoen" (N2, E5, N12): this roof's kWh per calendar month in a
/// typical year (12 values, January first), from the same model and town
/// mix as [typicalYearKwh] (PVGIS typical years: clear_share_table.dart,
/// clear_share_towns.dart). [monthSunShares] gives it as shares.
List<double> typicalMonthKwh(
    PvSystem system, double latitude, double longitude) {
  // Group N (round 3): the same run as [typicalYearKwh]
  // ([typicalMonthRuns]: worked out once, kept between starts), under the
  // key that also holds the mount, a tracker and the ground.
  final key = typicalYearKey(system, latitude, longitude);
  final kept = _monthKwhCache[key];
  if (kept != null) return kept;
  final kwh = List<double>.unmodifiable([
    for (final k in typicalMonthRuns(system, latitude, longitude)) max(0.0, k)
  ]);
  if (_monthKwhCache.length > 20) _monthKwhCache.clear();
  _monthKwhCache[key] = kwh;
  return kwh;
}

final _monthKwhCache = <String, List<double>>{};

/// c5pkg4 (concurrentie p5-A): the share of a typical year's yield
/// ([shares], [monthSunShares]) that falls in the [days] calendar days up
/// to and including [end]: each day counts its month's share divided by
/// the month's days. A whole year gives 1 (or a hair more in a leap
/// year); four weeks of June give much more than four weeks of December.
/// Null without shares or days.
double? windowSunShare(List<double>? shares, DateTime end, int days) {
  if (shares == null || shares.length != 12 || days <= 0) return null;
  final last = DateTime.utc(end.year, end.month, end.day);
  var sum = 0.0;
  for (var i = 0; i < days; i++) {
    final d = last.subtract(Duration(days: i));
    final inMonth = DateTime.utc(d.year, d.month + 1, 0).day;
    sum += shares[d.month - 1] / inMonth;
  }
  return sum > 0 ? sum : null;
}
