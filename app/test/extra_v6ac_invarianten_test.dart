// Ronde 6, groep AC: the day plan and the timer advice checked against
// their own rules over many days and settings: the made-up year in
// Utrecht (test/extra_v3l_opbrengst_test.dart's sky), every timer kind
// and step, nobody home, quiet hours, a zonwekker, a heat pump, a feed-in
// limit; each with and without the advice of an update before
// ([PlanAnchor], V13). What must hold on every plan:
// - the runs are in time order, each appliance once;
// - a run in the window starts in it; a run outside it is a wash before
//   the sun ([DayPlan.beforeSun]) or after it ([DayPlan.afterSun]);
// - no run touches the quiet hours;
// - the dryer starts after the washing machine is done;
// - no two runs heat at the same time (outside a wash before the sun);
// - the window starts before it ends, on the half hours of the town;
// - every timer instruction starts the run at most a quarter of an hour
//   early and at most one timer step late.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/solar_position.dart';

/// The towns: (zone, latitude, longitude). Kathmandu (UTC+5:45) and
/// Adelaide (+9:30, summer time in the southern summer) put the half
/// hours of UTC off the town's half hours; Santiago and New York change
/// their clocks on other days than Europe.
const _towns = [
  ('Europe/Amsterdam', 52.1, 5.1),
  ('Asia/Kathmandu', 27.7, 85.3),
  ('Australia/Adelaide', -34.9, 138.6),
  ('America/Santiago', -33.4, -70.7),
  ('America/New_York', 40.7, -74.0),
];
var _lat = 52.1, _lon = 5.1;

(List<WeatherStep>, List<double>) _sky(DateTime day, double kwp, int seed) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day + seed);
  final pick = r.nextDouble();
  final type = pick < 0.25
      ? 0
      : pick < 0.55
          ? 1
          : pick < 0.75
              ? 2
              : pick < 0.87
                  ? 3
                  : 4;
  final k = switch (type) {
    0 => 0.9 + 0.08 * r.nextDouble(),
    1 => 0.4 + 0.3 * r.nextDouble(),
    _ => 0.1 + 0.15 * r.nextDouble(),
  };
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, _lat, _lon).zenithDeg * pi / 180);
    final clear = cz <= 0.02 ? 0.0 : 1098 * cz * exp(-0.057 / cz);
    final h = placeFields(t).hour;
    var kk = k;
    if (type == 3) kk = h < 12 ? 0.92 : 0.15;
    if (type == 4) kk = h >= 13 ? 0.92 : 0.15;
    final hourK = (kk * (0.85 + 0.3 * r.nextDouble())).clamp(0.05, 1.0);
    final ghi = clear * hourK;
    steps.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: 0,
        dhi: ghi,
        temperatureC: 10,
        windMs: 3));
    ac.add(ghi / 1000 * kwp * 0.85);
  }
  return (steps, ac);
}

/// The settings combinations: (name, appliances, home, quiet, kwp,
/// zonwekker hour, heat pump kW, feed-in limit).
typedef _Case = ({
  String name,
  List<Appliance> apps,
  bool home,
  QuietHours? quiet,
  double kwp,
  int? anchorHour,
  double heatingKw,
  double? exportLimit,
});

List<_Case> _cases() {
  const w = Appliance.washer, d = Appliance.dishwasher, dr = Appliance.dryer;
  Appliance t(Appliance a, TimerKind k,
          {Duration step = Appliance.halfHourSteps, Duration? reach}) =>
      a.copyWith(timerKind: k, timerStep: step, maxTimerAhead: reach);
  const hour = Duration(hours: 1);
  return [
    (name: 'standard', apps: [w, d, dr], home: true, quiet: null, kwp: 4.3,
        anchorHour: null, heatingKw: 0, exportLimit: null),
    (name: 'hour steps', apps: [t(w, TimerKind.readyIn, step: hour),
        t(d, TimerKind.startIn, step: hour), dr], home: true, quiet: null,
        kwp: 4.3, anchorHour: null, heatingKw: 0, exportLimit: null),
    (name: 'end time', apps: [t(w, TimerKind.endTime),
        t(d, TimerKind.endTime, reach: const Duration(hours: 24))],
        home: false, quiet: null, kwp: 3, anchorHour: null, heatingKw: 0,
        exportLimit: null),
    (name: 'no timer, away', apps: [t(w, TimerKind.none),
        t(d, TimerKind.none), dr], home: false, quiet: null, kwp: 6,
        anchorHour: null, heatingKw: 0, exportLimit: null),
    (name: 'quiet 9-13', apps: [w, d, dr], home: true,
        quiet: const QuietHours(9, 13), kwp: 4.3, anchorHour: null,
        heatingKw: 0, exportLimit: null),
    (name: 'zonwekker 17h', apps: [w, d, dr], home: false, quiet: null,
        kwp: 5, anchorHour: 17, heatingKw: 0, exportLimit: null),
    (name: 'heat pump', apps: [w, d], home: true, quiet: null, kwp: 4.3,
        anchorHour: null, heatingKw: 0.8, exportLimit: null),
    (name: 'feed-in limit', apps: [w, d, dr], home: true, quiet: null,
        kwp: 8, anchorHour: null, heatingKw: 0, exportLimit: 2.0),
    (name: 'balcony', apps: [w, d], home: true, quiet: null, kwp: 0.8,
        anchorHour: null, heatingKw: 0, exportLimit: null),
  ];
}

DayPlan _plan(_Case c, DateTime day, (List<WeatherStep>, List<double>) sky,
        {PlanAnchor? keep}) =>
    buildDayPlan(
        steps: sky.$1,
        acKw: sky.$2,
        appliances: c.apps,
        someoneHome: c.home,
        anchorEndUtc: c.anchorHour == null
            ? null
            : placeDateUtc(day.year, day.month, day.day, c.anchorHour!),
        capacityKw: c.kwp * 0.85,
        honest: true,
        afterSun: true,
        heatingKw: c.heatingKw,
        quiet: c.quiet,
        exportLimitKw: c.exportLimit,
        keep: keep);

List<String> _broken(_Case c, DayPlan p) {
  final out = <String>[];
  final ws = p.windowStartUtc, we = p.windowEndUtc;
  if (ws == null || we == null) {
    if (p.runs.isNotEmpty) out.add('runs without a window');
    return out;
  }
  if (!we.isAfter(ws)) out.add('window ends before it starts');
  if (placeFields(ws).minute % 30 != 0) out.add('window start off the half hour');
  final ids = <String>{};
  for (var i = 0; i < p.runs.length; i++) {
    final r = p.runs[i];
    final id = r.appliance.id;
    if (!ids.add(id)) out.add('$id twice');
    if (i > 0 && r.startUtc.isBefore(p.runs[i - 1].startUtc)) {
      out.add('runs out of order');
    }
    final inWindow = !r.startUtc.isBefore(ws) && r.startUtc.isBefore(we);
    if (!inWindow &&
        !p.beforeSun.contains(id) &&
        !p.afterSun.containsKey(id) &&
        p.anchoredRun == null) {
      out.add('$id at ${placeFields(r.startUtc)} outside the window');
    }
    if (p.beforeSun.contains(id) && !r.startUtc.isBefore(ws)) {
      out.add('$id "before the sun" in the window');
    }
    if (runTouchesQuiet(c.quiet, r.appliance, r.startUtc)) {
      out.add('$id in the quiet hours');
    }
    final s = p.afterSun[id];
    if (s != null && s < kAfterSunMinShare) out.add('$id after-sun share $s');
  }
  final washer =
      p.runs.where((r) => r.appliance.id == Appliance.washer.id).firstOrNull;
  final dryer =
      p.runs.where((r) => r.appliance.id == Appliance.dryer.id).firstOrNull;
  if (dryer != null) {
    if (washer == null && c.apps.any((a) => a.id == Appliance.washer.id)) {
      out.add('dryer without the washer');
    }
    if (washer != null && dryer.startUtc.isBefore(washerDoneAt(washer))) {
      out.add('dryer before the washing is done');
    }
  }
  // No two heavy runs heat together (a wash before the sun aside).
  final heavy = [
    for (final r in p.runs)
      if (r.appliance.peakKw >= kSmallLoadKw && !p.beforeSun.contains(r.appliance.id)) r
  ];
  for (var i = 1; i < heavy.length; i++) {
    final a = heavy[i - 1], b = heavy[i];
    if (b.startUtc.isBefore(a.startUtc.add(a.appliance.peakDuration))) {
      out.add('${a.appliance.id} and ${b.appliance.id} heat together');
    }
  }
  return out;
}

List<String> _timerBroken(PlannedRun r, DateTime now) {
  final i = timerInstruction(r, now);
  final a = r.appliance;
  final slack = timerSlackOf(a);
  final out = <String>[];
  if (i.startNow) return out;
  final ready = readyAtUtc(r, i, now);
  final start = ready.subtract(a.programDuration);
  // More than a quarter of an hour early only within the room around the
  // start, and never before what the run waits for.
  var first = r.startUtc.subtract(kStartNowEarly);
  final room = r.room;
  if (room != null && room.fromUtc.isBefore(first)) first = room.fromUtc;
  final hard = room?.notBeforeUtc;
  if (hard != null && hard.isAfter(first)) first = hard;
  if (start.isBefore(first)) {
    out.add('${a.id} ${a.usableTimerKind} at $now starts $start, planned '
        '${r.startUtc}: too early');
  }
  final late = a.usableTimerKind == TimerKind.endTime
      ? const Duration(minutes: 15)
      : slack;
  if (start.isAfter(r.startUtc.add(late))) {
    out.add('${a.id} ${a.usableTimerKind} at $now starts $start, planned '
        '${r.startUtc}: too late');
  }
  if (i.delay != null && i.delay!.isNegative) out.add('negative delay');
  return out;
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  test('every plan of the year keeps its own rules', () {
    final problems = <String>[];
    var plans = 0, runs = 0;
    for (final (zone, lat, lon) in _towns) {
    usePlaceZone(zone);
    _lat = lat;
    _lon = lon;
    final amsterdam = zone == 'Europe/Amsterdam';
    for (final c in _cases()) {
      // Every third day in Amsterdam; elsewhere every ninth (with the
      // clock changes on other days: the offset 4 lands on them).
      // And every day on which the town's clock changes.
      final days = [
        for (var i = 0; i < 365; i++)
          if (i % (amsterdam ? 3 : 9) == (amsterdam ? 0 : 4) ||
              placeDateUtc(2027, 1, 2 + i)
                      .difference(placeDateUtc(2027, 1, 1 + i)) !=
                  const Duration(hours: 24))
            DateTime(2027, 1, 1 + i),
      ];
      for (final day in days) {
        final a = _plan(c, day, _sky(day, c.kwp, 0));
        final b = _plan(c, day, _sky(day, c.kwp, 1), keep: PlanAnchor.of(a));
        for (final (tag, p) in [('fresh', a), ('kept', b)]) {
          plans++;
          for (final e in _broken(c, p)) {
            problems.add('$zone ${c.name} $day $tag: $e');
          }
          for (final r in p.runs) {
            runs++;
            for (var m = 16; m <= 14 * 60; m += 7) {
              final now = r.startUtc.subtract(Duration(minutes: m));
              for (final e in _timerBroken(r, now)) {
                problems.add('$zone ${c.name} $day $tag: $e');
              }
            }
          }
        }
      }
    }
    }
    // ignore: avoid_print
    print('plans $plans, runs $runs, problems ${problems.length}');
    expect(problems.take(20), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
