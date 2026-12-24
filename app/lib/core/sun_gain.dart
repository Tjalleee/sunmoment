import 'dart:math';

import 'appliance_spec.dart';
import 'day_plan.dart';
import 'place_clock.dart';
import 'pv_system.dart';
import 'run_shape.dart';
import 'step_index.dart';

/// What one washing machine and one dishwasher run use, kWh (the profiles
/// in internal notes, matching the Milieu Centraal yearly
/// use). The sun log counts the same ([PlanContext.runKwh]). Not
/// peak × peak length: the heavy phase (Appliance.washer: 2 kW × 12
/// minutes = 0.4 kWh; dishwasher 2 kW × 23 minutes = 0.77 kWh) is what
/// the planner keeps free on the sun; the rest (0.25 and 0.13 kWh: motor,
/// pump, a second heating, rinsing) falls in the quiet tail. Prices
/// spread the whole kWh over the run by the measured shape
/// ([ApplianceSpec.runShape], REFIT), which is why the dishwasher's first
/// three parts hold only part of it.
const kWasherRunKwh = 0.65;
const kDishwasherRunKwh = 0.9;

/// What one run of [a] uses in the planner's load model, kWh: the washer
/// and dishwasher as the sun log counts them; the dryer and own appliances
/// their power for their heavy phase (the dryer heats its whole program,
/// 2.0 kWh for 150 minutes). A number the user entered comes first
/// ([Appliance.runKwh], from the settings; review 5, §8.2: no longer a
/// process global), so the planner, the sun log ([PlanContext.runKwh])
/// and the price advice agree.
double planRunKwh(Appliance a) => switch (ApplianceSpec.of(a.id)?.runKwh) {
      final double kwh => a.runKwh ?? kwh,
      null => a.peakKw * a.peakDuration.inMinutes / 60,
    };

/// The day's solar power left for appliances: the roof's AC output per
/// weather step minus the house's base load ([baseLoadKw]), never below 0.
class SunPower {
  final List<WeatherStep> steps;
  final List<double> availKw;

  /// The step that holds a moment, in O(1) (r4-m2, review 4, #40).
  final StepIndex index;
  SunPower(this.steps, List<double> acKw, double baseKw)
      : availKw = [
          for (final v in acKw) v.isFinite ? max(0.0, v - baseKw) : 0.0
        ],
        index = StepIndex(steps);

  /// The power at [t] (UTC); 0 outside the steps.
  double at(DateTime t) {
    final i = index.indexOf(t);
    return i < 0 ? 0 : availKw[i];
  }
}

/// One stretch of a run's load: from [from] to [to] after its start, at
/// [kw].
typedef _Load = ({int fromSec, int toSec, double kw});

/// The planner's load model ([sunShareOf] in sun_week.dart): the heavy
/// phase at its power, the rest of the kWh spread over the rest.
List<_Load> _plannerLoad(Appliance a, double kwh) {
  final program = a.programDuration.inSeconds;
  if (program <= 0 || !(kwh > 0)) return const [];
  final peak = min(a.peakDuration.inSeconds, program);
  final peakKwh = min(a.peakKw * peak / 3600, kwh);
  final rest = kwh - peakKwh;
  if (peak >= program || peak <= 0) {
    return [(fromSec: 0, toSec: program, kw: kwh / (program / 3600))];
  }
  return [
    (fromSec: 0, toSec: peak, kw: peakKwh / (peak / 3600)),
    (fromSec: peak, toSec: program, kw: rest / ((program - peak) / 3600)),
  ];
}

/// The measured shape of a run ([kRunShapes], REFIT): its kWh per eighth
/// of the program. Null for an appliance without a shape.
List<_Load>? _refitLoad(Appliance a, double kwh) {
  final shape = kRunShapes[a.id];
  final program = a.programDuration.inSeconds;
  if (shape == null || program < 60 || !(kwh > 0)) return null;
  final n = shape.length;
  return [
    for (var i = 0; i < n; i++)
      if (program * (i + 1) ~/ n > program * i ~/ n)
        (
          fromSec: program * i ~/ n,
          toSec: program * (i + 1) ~/ n,
          kw: shape[i] *
              kwh /
              ((program * (i + 1) ~/ n - program * i ~/ n) / 3600),
        ),
  ];
}

/// The kWh of [load] from [start] that [sun] covers, per 5 minutes (each
/// piece at the power in its middle).
double _covered(List<_Load> load, DateTime start, SunPower sun) {
  var got = 0.0;
  for (final l in load) {
    for (var s = l.fromSec; s < l.toSec; s += 300) {
      final e = min(s + 300, l.toSec);
      final mid = start.add(Duration(seconds: (s + e) ~/ 2));
      got += min(l.kw, sun.at(mid)) * (e - s) / 3600;
    }
  }
  return got;
}

/// The power of [load] (a run's pieces) [sec] seconds after its start, kW;
/// 0 outside the run.
double _kwAt(List<_Load> load, int sec) {
  for (final l in load) {
    if (sec >= l.fromSec && sec < l.toSec) return l.kw;
  }
  return 0;
}

/// The kWh of [load] from [start] that [sun] covers after the [others]
/// (runs with their loads and starts) have taken their part of it: runs
/// that overlap share the same sun (simulation of 6 November 2026: on a
/// balcony set the app counted 12–22% too much by giving each run the
/// whole sun).
double _coveredAfter(List<_Load> load, DateTime start, SunPower sun,
    List<(List<_Load>, DateTime)> others) {
  if (others.isEmpty) return _covered(load, start, sun);
  var got = 0.0;
  for (final l in load) {
    for (var s = l.fromSec; s < l.toSec; s += 300) {
      final e = min(s + 300, l.toSec);
      final mid = start.add(Duration(seconds: (s + e) ~/ 2));
      var left = sun.at(mid);
      for (final (o, at) in others) {
        final sec = mid.difference(at).inSeconds;
        if (sec >= 0) left -= _kwAt(o, sec);
      }
      got += min(l.kw, max(0.0, left)) * (e - s) / 3600;
    }
  }
  return got;
}

List<_Load> _loadOf(Appliance a, {required bool refit}) {
  final kwh = planRunKwh(a);
  return (refit ? _refitLoad(a, kwh) : null) ?? _plannerLoad(a, kwh);
}

/// The share of a run of [a] from [start] that the forecast sun covers,
/// as [sunShareAt], when the runs [before] take their part of the sun
/// first (each in the same load model).
double sunShareAfter(Appliance a, DateTime start, SunPower sun,
    Iterable<PlannedRun> before,
    {bool refit = false}) {
  final kwh = planRunKwh(a);
  if (!(kwh > 0)) return 0;
  final others = [
    for (final r in before)
      (_loadOf(r.appliance, refit: refit), r.startUtc),
  ];
  return min(1.0,
      _coveredAfter(_loadOf(a, refit: refit), start, sun, others) / kwh);
}

/// The share of a run of [a] from [start] that the forecast sun covers
/// (0..1), in the planner's load model (the heavy phase, then the rest)
/// with the house's base load taken off ([SunPower]). With [refit]: in
/// the run's measured shape ([kRunShapes]) where there is one.
double sunShareAt(Appliance a, DateTime start, SunPower sun,
    {bool refit = false}) {
  final kwh = planRunKwh(a);
  if (!(kwh > 0)) return 0;
  final load = (refit ? _refitLoad(a, kwh) : null) ?? _plannerLoad(a, kwh);
  return min(1.0, _covered(load, start, sun) / kwh);
}

/// The kWh of a run of [a] from [start] that the forecast sun covers, in
/// the run's measured shape ([kRunShapes], REFIT): what the planner
/// maximises when it chooses the first start of the day.
double refitCoveredKwh(Appliance a, DateTime start, SunPower sun) =>
    sunShareAt(a, start, sun, refit: true) * planRunKwh(a);

/// The hours of "a normal moment" on the town's clock (design §5, and
/// the product decision of 6 November 2026): a run started at any quarter
/// hour from 07:00 up to 22:00.
const kOrdinaryFromHour = 7;
const kOrdinaryUntilHour = 22;

/// The honest gain of the own sun (effectiveness review of 6 November
/// 2026, product decision 1): a run on the plan counts only the EXTRA
/// share of its kWh that comes from the own panels, compared with the
/// same run started at an ordinary moment of that day (the mean over
/// every quarter hour from 07:00 to 22:00). Same load model as the
/// planner, with the house's base load, and never more than the panels
/// can give at all ([caps], [PlanContext.sunShares]). Never below
/// zero, never more than the run's own-sun kWh.
class SunGain {
  final SunPower sun;

  /// The local date the plan is for (07:00–22:00 on that date).
  final DateTime day;
  final Map<String, Appliance> _byId;

  /// The most of a run the panels can give, per appliance id (missing: 1).
  final Map<String, double> caps;
  final Map<String, double> _ordinary = {};

  SunGain(this.sun, this.day, Iterable<Appliance> appliances,
      {Map<String, double> caps = const {}})
      : caps = Map.of(caps),
        _byId = {for (final a in appliances) a.id: a};

  double _cap(String id) => caps[id] ?? 1.0;

  /// The mean share an ordinary start (07:00–22:00) of [a] gets from the
  /// sun that day.
  double ordinaryShare(Appliance a) => _ordinary.putIfAbsent(a.id, () {
        var from = placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
        var until = placeDateUtc(day.year, day.month, day.day, kOrdinaryUntilHour);
        // Fixer 34: today's steps may begin after 07:00 (outside Europe
        // the forecast starts a few hours before now, data/brightsky.dart
        // coversDaylight). Those past hours are unknown, not dark: they
        // do not count as "no sun at an ordinary moment".
        if (sun.steps.isNotEmpty && sun.steps.first.startUtc.isAfter(from)) {
          from = sun.steps.first.startUtc;
        }
        // The same at the end: steps that stop before 22:00 (the last,
        // half-filled day, a short source) leave hours that are unknown,
        // not dark.
        if (sun.steps.isNotEmpty) {
          final last = sun.steps.last;
          final end = last.startUtc.add(last.duration);
          if (end.isBefore(until)) until = end;
        }
        var sum = 0.0;
        var n = 0;
        for (var t = from;
            t.isBefore(until);
            t = t.add(const Duration(minutes: 15))) {
          // P053-5 (open findings, 30 Nov 2026): the mean of the capped
          // shares, as the run's own share ([shareAt]) is capped per
          // start; capping the mean made the baseline too high.
          sum += min(sunShareAt(a, t, sun), _cap(a.id));
          n++;
        }
        return n == 0 ? 0.0 : sum / n;
      });

  /// The share of a run from [start] that comes from the sun (0..1, at
  /// most what the panels can give).
  double shareAt(Appliance a, DateTime start) =>
      min(sunShareAt(a, start, sun), _cap(a.id));

  /// The extra share of a run of [a] from [start] (0..1): its own-sun
  /// share minus an ordinary moment's, never below zero.
  double extraShare(Appliance a, DateTime start) =>
      max(0.0, shareAt(a, start) - ordinaryShare(a));

  /// The extra own-sun kWh of the run [applianceId] from [startUtc]: what
  /// counts as saved. 0 for an appliance this plan does not know.
  ///
  /// [before]: the plan's runs that start earlier. They take their part
  /// of the sun first, so two runs that overlap never count the same sun
  /// twice ([DayPlan.savedKwhOf]). Without them, the run has the sun to
  /// itself.
  double savedKwh(String applianceId, DateTime startUtc,
      {Iterable<PlannedRun> before = const []}) {
    final a = _byId[applianceId];
    if (a == null) return 0;
    if (before.isEmpty) return planRunKwh(a) * extraShare(a, startUtc);
    final share =
        min(sunShareAfter(a, startUtc, sun, before), _cap(a.id));
    return planRunKwh(a) * max(0.0, share - ordinaryShare(a));
  }
}
