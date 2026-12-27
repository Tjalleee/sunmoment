// R3-B (review 6, §9.7, E-46): a balcony set almost always hears "geen
// goed moment" for the washing machine. Honest, and that stays. But with
// 800 W the real advice is another one: the hours in which the set gives
// more than the house uses, for small things.
library;

import 'dart:math';

import 'day_plan.dart' show DayPlan, roundToHalfHour;
import 'flex_load.dart'
    show BoilerClock, FlexAdvice, residualAfterCar, residualAfterRuns;
import 'place_clock.dart' show placeDateUtc;
import 'pv_system.dart';

/// Below this the surplus is nothing to plan a small appliance on, watts
/// (an own choice).
const kSmallSurplusMinW = 100;

/// The stretch must last at least this long (an own choice).
const kSmallSurplusMinDuration = Duration(hours: 1);

/// The hours in which the set gives clearly more than the house uses:
/// the longest stretch of [steps] in which [surplus] (kW, after the
/// house's base load) stays at or above 60% of its peak (the share the
/// sun plan's window uses too), and what it gives there at least, in
/// whole 50 W. With [nowUtc] only the steps still to come count. Null
/// when the peak is too low, or the stretch too short.
///
/// With [needW] (what the chosen chargers draw, watts) the stretch is
/// where at least that much is left, instead of 60% of the peak: a laptop
/// fits the whole afternoon under a roof with a few kW to spare.
({DateTime fromUtc, DateTime toUtc, int watts})? smallSurplusWindow(
    List<WeatherStep> steps, List<double> surplus,
    {DateTime? nowUtc, double? needW}) {
  if (steps.isEmpty || surplus.length != steps.length) return null;
  final s = [
    for (var i = 0; i < steps.length; i++)
      nowUtc != null &&
              !steps[i].startUtc.add(steps[i].duration).isAfter(nowUtc)
          ? 0.0
          : surplus[i].isFinite
              ? max(0.0, surplus[i])
              : 0.0,
  ];
  final peak = s.fold(0.0, max);
  final floor = needW != null
      ? max(needW, kSmallSurplusMinW.toDouble()) / 1000
      : 0.6 * peak;
  if (floor * 1000 < kSmallSurplusMinW) return null;
  // Group L (yield, round 3): between equally long stretches the one with
  // the most sun wins, as the day's window does; before, the first did.
  var bestStart = -1, bestLen = 0, cur = -1;
  var bestSum = 0.0, curSum = 0.0;
  for (var i = 0; i <= s.length; i++) {
    final ok = i < s.length && s[i] >= floor;
    if (ok && cur < 0) {
      cur = i;
      curSum = 0;
    }
    if (ok) curSum += s[i];
    if (!ok && cur >= 0) {
      final len = i - cur;
      if (len > bestLen || (len == bestLen && curSum > bestSum)) {
        bestLen = len;
        bestStart = cur;
        bestSum = curSum;
      }
      cur = -1;
    }
  }
  if (bestStart < 0) return null;
  var from = steps[bestStart].startUtc;
  // Group Q (round 4): the hour under way counts, but the line never
  // names a start that is over ("van 11:00" at 11:20): from the next
  // half hour, as the car's window ([evAdvice]).
  if (nowUtc != null && from.isBefore(nowUtc)) {
    from = roundToHalfHour(nowUtc, up: true);
  }
  final last = steps[bestStart + bestLen - 1];
  final to = last.startUtc.add(last.duration);
  if (to.difference(from) < kSmallSurplusMinDuration) return null;
  final low = s.sublist(bestStart, bestStart + bestLen).reduce(min);
  final watts = (low * 1000 / 50).floor() * 50;
  if (watts < kSmallSurplusMinW) return null;
  return (fromUtc: from, toUtc: to, watts: watts);
}

/// Group Q (round 4): the surplus the small devices may use on [steps]:
/// what the plan's runs leave ([residualAfterRuns]), minus the first car
/// ([ev] on [evPhases]) and the second car ([ev2] on [ev2Phases]) in
/// their windows, each weighted by how much of a step it covers
/// ([residualAfterCar]), minus the boiler in its time switch's [boiler]
/// block on [day] ([boilerKw], its heat-up spread over the block, as the
/// home battery's sum counts it), and nothing in the hours of a run
/// (those are the machines'). Before, only the first car came off, on
/// whole steps: in a year of made-up days in Utrecht (16 panels, two
/// cars, an electric boiler) the e-bike and laptop line promised sun
/// the second car or the boiler already used on 146 days (95 kWh).
List<double> smallSurplusLeft({
  required List<WeatherStep> steps,
  required List<double> surplus,
  required DayPlan plan,
  FlexAdvice? ev,
  int evPhases = 0,
  FlexAdvice? ev2,
  int ev2Phases = 0,
  String? cc,
  BoilerClock? boiler,
  double boilerKw = 0,
  DateTime? day,
}) {
  if (steps.length != surplus.length) return surplus;
  var left = plan.runs.isEmpty
      ? surplus
      : residualAfterRuns(steps, surplus, plan);
  left = residualAfterCar(steps, left, ev, evPhases, cc: cc);
  left = residualAfterCar(steps, left, ev2, ev2Phases, cc: cc);
  final DateTime? bFrom, bTo;
  if (boiler != null && day != null && boiler.hours > 0 && boilerKw > 0) {
    bFrom = placeDateUtc(day.year, day.month, day.day, boiler.fromHour);
    bTo = placeDateUtc(day.year, day.month, day.day, boiler.toHour);
  } else {
    bFrom = bTo = null;
  }
  double share(WeatherStep s, DateTime a, DateTime b) {
    final end = s.startUtc.add(s.duration);
    final lo = s.startUtc.isAfter(a) ? s.startUtc : a;
    final hi = end.isBefore(b) ? end : b;
    return hi.isAfter(lo)
        ? hi.difference(lo).inSeconds / s.duration.inSeconds
        : 0.0;
  }

  // Nothing charges while the power is cut on a schedule.
  bool cut(WeatherStep s) =>
      plan.quiet?.allOutages
          ?.touches(s.startUtc, s.startUtc.add(s.duration)) ??
      false;
  return [
    for (var i = 0; i < steps.length; i++)
      cut(steps[i]) ||
              plan.runs.any((r) =>
                  r.startUtc.isBefore(
                      steps[i].startUtc.add(steps[i].duration)) &&
                  r.endUtc.isAfter(steps[i].startUtc))
          ? 0.0
          : max(
              0.0,
              left[i] -
                  (bFrom == null
                      ? 0.0
                      : boilerKw * share(steps[i], bFrom, bTo!))),
  ];
}
