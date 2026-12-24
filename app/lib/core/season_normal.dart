/// Group "seizoen" (internal notes §2; ideas N2 and N12
/// in internal notes, E5 in
/// internal notes): a day or a month set
/// against an ordinary one of the same time of year at this place.
///
/// "Ordinary" is the typical year the app already has: per month the
/// roof's kWh from PVGIS typical years ([typicalMonthKwh] in season.dart;
/// the tables in clear_share_table.dart and clear_share_towns.dart name
/// their source). The day's own figure is the morning's expectation the
/// app stores anyway ([YieldLog.expected], data/yield_log.dart: the
/// forecast through the model with the frozen yardstick). Both run the
/// same model on the same roof, so they compare fairly. Pure: no I/O, no
/// network, nothing stored.
library;

import '../l10n/strings.dart';
import 'pv_system.dart';
import 'place_clock.dart' show isoDay;
import 'season.dart' show typicalMonthKwh;

/// The kWh of an ordinary day in [month] (1..12) of [year] for [system]:
/// the typical month's kWh over its days. Null when the model gives
/// nothing then (no panels, or no sun that month).
///
/// Group AA (round 5): over the days the typical month was counted with
/// ([modelMonthDays]), not the days of [year]'s month: the typical year
/// has a February of 28 days, so in a leap year an ordinary February day
/// came out 1/29 too small (a day of 2028 then read as "better than
/// usual" sooner).
double? typicalDayKwh(PvSystem system, double latitude, double longitude,
    int year, int month) {
  final kwh = typicalMonthKwh(system, latitude, longitude)[month - 1];
  return kwh > 0 ? kwh / modelMonthDays(month) : null;
}

/// The days of [month] (1..12) in the typical year the model counts
/// ([typicalYearRuns]: 365 days, February with 28).
int modelMonthDays(int month) => DateTime.utc(2023, month + 1, 0).day;

/// fixer 97: the kWh of an ordinary [day] (its calendar date) for
/// [system]: the ordinary day of its month ([typicalDayKwh]) taken at the
/// middle of the month, and straight between the middles of two months
/// in between. Own choice, no source: in spring and autumn the sun grows
/// or shrinks fast within a month, and a month's average day is then
/// already far from an ordinary day at its start or end. Null when the
/// model gives nothing then.
double? typicalDayKwhOn(
    PvSystem system, double latitude, double longitude, DateTime day) {
  final months = typicalMonthKwh(system, latitude, longitude);
  final days = DateTime.utc(day.year, day.month + 1, 0).day;
  // Group AA (round 5): the kWh per day over the model's own days
  // ([modelMonthDays]); [days] only places [day] in its month.
  final own = months[day.month - 1] / modelMonthDays(day.month);
  if (!(own > 0)) return null;
  // The middle of the month, in days from its first day (0-based).
  final mid = (days - 1) / 2;
  final pos = day.day - 1;
  // The neighbour on the side of [day]: the month before or after.
  final before = pos < mid;
  final other = DateTime.utc(day.year, day.month + (before ? -1 : 1), 1);
  final otherDays = DateTime.utc(other.year, other.month + 1, 0).day;
  final otherKwh = months[other.month - 1] / modelMonthDays(other.month);
  // The distance between the two middles, and [day]'s share of it.
  final span = before
      ? mid + 1 + (otherDays - 1) / 2
      : (days - 1 - mid) + 1 + (otherDays - 1) / 2;
  final w = (pos - mid).abs() / span;
  final kwh = own + (otherKwh - own) * w;
  return kwh > 0 ? kwh : null;
}

/// E5: today counts as a good day for the time of year from this share of
/// an ordinary day's kWh ([typicalDayKwh]) on. Own choice, no source: a
/// quarter above the average day, so an average day never gets the line.
const kSeasonGoodDayShare = 1.25;

/// E5 ("Voor deze tijd van het jaar is dit een goede dag"): only on a day
/// the plan calls mixed ([mixed]: not sunny, not low-sun, so the line
/// never stands beside "Pak vandaag" or beside advice to wait), when the
/// morning's expectation [todayKwh] is at least [kSeasonGoodDayShare] of
/// an ordinary day ([typicalKwh]) of this date ([typicalDayKwhOn]).
bool goodForTheSeason(
        {required bool mixed,
        required double? todayKwh,
        required double? typicalKwh}) =>
    mixed &&
    todayKwh != null &&
    typicalKwh != null &&
    typicalKwh > 0 &&
    todayKwh >= kSeasonGoodDayShare * typicalKwh;

/// N12 and N2: how a month's sun compared with an ordinary month.
enum MonthSun { less, usual, more }

/// N12: a month counts as having less (or more) sun from this distance to
/// the ordinary month on. Own choice, no source: a fifth either way is
/// clear enough to name the weather as the cause; anything closer is
/// "about usual".
const kMonthSunMargin = 0.2;

/// N12: the fewest days of the month with a stored expectation. Own
/// choice: fewer, and the app was not there for a large part of it (the
/// morning task did not run, or the roof changed and the log restarted),
/// so the month says too little.
const kMonthSunMinDays = 20;

/// N12 ("Waarom was deze maand anders?"): [month] of [year] against an
/// ordinary one, from the morning expectations in [expected]
/// ('yyyy-mm-dd' -> kWh, [YieldLog.expected]) and the ordinary day
/// [typicalKwh] of that month ([typicalDayKwh], the same yardstick).
/// The average stored day against the ordinary day, so a missing day does
/// not count as a dark one. Null with fewer than [kMonthSunMinDays] days
/// or without an ordinary day: then no line.
MonthSun? monthSunVsUsual(Map<String, double> expected, int year, int month,
    {required double? typicalKwh}) {
  if (typicalKwh == null || !(typicalKwh > 0)) return null;
  final prefix = isoDay(DateTime(year, month, 1)).substring(0, 8);
  var n = 0;
  var sum = 0.0;
  for (final e in expected.entries) {
    if (!e.key.startsWith(prefix)) continue;
    n++;
    sum += e.value;
  }
  if (n < kMonthSunMinDays) return null;
  final ratio = sum / n / typicalKwh;
  if (ratio <= 1 - kMonthSunMargin) return MonthSun.less;
  if (ratio >= 1 + kMonthSunMargin) return MonthSun.more;
  return MonthSun.usual;
}

/// The month card's and the month message's line for [m].
String monthSunText(MonthSun m) => switch (m) {
      MonthSun.less => S.maandZonMinder,
      MonthSun.more => S.maandZonMeer,
      MonthSun.usual => S.maandZonGewoon,
    };
