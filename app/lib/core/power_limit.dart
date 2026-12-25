// A-14 (cluster gamma, 29 Nov 2026; N24 in
// internal notes, point 3b of
// internal notes): the user's own power limit
// (a main fuse or an agreed power, Settings.powerLimitKw, flag
// kOwnPowerLimit). The app only warns: it never moves a planned run by
// itself. No country rule and no tariff are read here.
library;

import 'dart:math';

import 'day_plan.dart';
import 'ev_charge.dart' show evChargeKw;
import 'flex_load.dart';
import 'pv_system.dart' show WeatherStep;

/// The moment the plan's loads together draw the most, and how much.
/// [ids] are the appliances whose run draws at least [kSmallLoadKw] then,
/// [car] and [boiler] whether the car or the boiler block does (review
/// 2026-12: the warning names what runs at once, and advises a lower
/// charging current when the car is one of them).
typedef StackedPeak = ({
  DateTime atUtc,
  double kw,
  List<String> ids,
  bool car,
  bool boiler,
});

/// The highest draw of the house on [plan]'s day, in 5-minute slices:
/// the base load ([baseLoadKw]), each planned run (its peak while it
/// heats, at most 0.15 kW after, as core/flex_load.dart counts it), the
/// car in its advised window [ev] (its current on [evPhases] phases) and
/// a boiler block [boiler] at [boilerKw]. Only the slices in which at
/// least one run, the car or the boiler draws count; with [stacked] only
/// those in which two of them or more draw at least [kSmallLoadKw] at
/// once (tester gamma, 30 Nov 2026: the car alone above the limit is not
/// helped by "Zet één apparaat later"). Null when there is nothing
/// planned. A car window without its own current counts at [evMaxAmps]
/// (the car's highest current, as carBusyFor does), so the peak is not
/// underestimated.
///
/// Ronde 8 (AF22): the limit holds for what the house takes from the
/// grid. In the plan's sun window the panels' own power ([steps],
/// [acKw]; [ownSunKwAt]) comes off the draw: the net draw from the grid.
StackedPeak? stackedPeak(
  DayPlan plan, {
  required bool someoneHome,
  List<WeatherStep> steps = const [],
  List<double> acKw = const [],
  FlexAdvice? ev,
  int evPhases = 0,
  int evMaxAmps = kEvMinAmps,
  FlexAdvice? ev2,
  int ev2Phases = 0,
  BusySpan? boiler,
  double boilerKw = 0,
  bool stacked = false,
  String? cc,
}) {
  final spans = <(DateTime, DateTime)>[
    for (final r in plan.runs) (r.startUtc, r.endUtc),
    if (ev != null && evPhases > 0) (ev.fromUtc, ev.toUtc),
    if (ev2 != null && ev2Phases > 0) (ev2.fromUtc, ev2.toUtc),
    if (boiler != null && boilerKw > 0) (boiler.fromUtc, boiler.toUtc),
  ];
  if (spans.isEmpty) return null;
  var from = spans.first.$1, to = spans.first.$2;
  for (final (a, b) in spans) {
    if (a.isBefore(from)) from = a;
    if (b.isAfter(to)) to = b;
  }
  final base =
      baseLoadKw(someoneHome: someoneHome, heatingKw: plan.heatingKw);
  // Group AF (round 6): each car at the voltage its window was counted
  // with ([evChargeKw], [cc]: 120 V up to 16 A on one phase in the United
  // States), not the country's 240 V for every current.
  final carKw = ev == null || evPhases <= 0
      ? 0.0
      : evChargeKw(evPhases, ev.amps ?? evMaxAmps,
          cc: cc, maxAmps: ev.maxAmps);
  // kSecondCar: the second car's window always carries its current.
  final car2Kw = ev2 == null || ev2.amps == null || ev2Phases <= 0
      ? 0.0
      : evChargeKw(ev2Phases, ev2.amps!, cc: cc, maxAmps: ev2.maxAmps);
  bool inside(DateTime t, DateTime a, DateTime b) =>
      !t.isBefore(a) && t.isBefore(b);
  final sunAt = ownSunKwAt(plan, steps, acKw);
  StackedPeak? best;
  for (var t = from; t.isBefore(to); t = t.add(const Duration(minutes: 5))) {
    var kw = 0.0;
    var any = false;
    var heavy = 0;
    final ids = <String>[];
    var car = false, hot = false;
    void add(double v) {
      kw += v;
      any = true;
      if (v >= kSmallLoadKw) heavy++;
    }

    for (final r in plan.runs) {
      final heatEnd = r.startUtc.add(r.appliance.peakDuration);
      if (inside(t, r.startUtc, heatEnd)) {
        add(r.appliance.peakKw);
        if (r.appliance.peakKw >= kSmallLoadKw &&
            !ids.contains(r.appliance.id)) {
          ids.add(r.appliance.id);
        }
      } else if (inside(t, heatEnd, r.endUtc)) {
        add(min(0.15, r.appliance.peakKw));
      }
    }
    if (ev != null && evPhases > 0 && inside(t, ev.fromUtc, ev.toUtc)) {
      add(carKw);
      car = carKw >= kSmallLoadKw;
    }
    if (ev2 != null && ev2Phases > 0 && inside(t, ev2.fromUtc, ev2.toUtc)) {
      add(car2Kw);
      car = car || car2Kw >= kSmallLoadKw;
    }
    if (boiler != null &&
        boilerKw > 0 &&
        inside(t, boiler.fromUtc, boiler.toUtc)) {
      add(boilerKw);
      hot = boilerKw >= kSmallLoadKw;
    }
    if (!any || (stacked && heavy < 2)) continue;
    kw = max(0.0, kw + base - sunAt(t));
    if (best == null || kw > best.kw + 1e-9) {
      best = (atUtc: t, kw: kw, ids: ids, car: car, boiler: hot);
    }
  }
  return best;
}

/// [stackedPeak] when it is above [limitKw], else null: the moment for
/// the warning on Today. Null without a limit. With [stacked] false a
/// single heavy load above the limit counts too (then "one after
/// another" is no promise the app can make).
StackedPeak? overPowerLimit(
  DayPlan plan, {
  required double? limitKw,
  required bool someoneHome,
  List<WeatherStep> steps = const [],
  List<double> acKw = const [],
  FlexAdvice? ev,
  int evPhases = 0,
  int evMaxAmps = kEvMinAmps,
  FlexAdvice? ev2,
  int ev2Phases = 0,
  BusySpan? boiler,
  double boilerKw = 0,
  bool stacked = true,
  String? cc,
}) {
  if (limitKw == null || !(limitKw > 0)) return null;
  final peak = stackedPeak(plan,
      someoneHome: someoneHome,
      steps: steps,
      acKw: acKw,
      ev: ev,
      evPhases: evPhases,
      evMaxAmps: evMaxAmps,
      ev2: ev2,
      ev2Phases: ev2Phases,
      boiler: boiler,
      boilerKw: boilerKw,
      stacked: stacked,
      cc: cc);
  return peak != null && peak.kw > limitKw ? peak : null;
}
