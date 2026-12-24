// Ronde 6, groep AC (V13): the "sticky" plan. Round 5 measured that
// about 15% of the forecast updates moved the advised start by an hour or
// more on mere noise. The planner now keeps the window and the starts it
// advised before ([PlanAnchor]) unless the new ones are clearly better
// ([stickyMarginKwh], [kStickyWindowSlack]).
//
// The year: the made-up year in Utrecht of
// test/extra_v3l_opbrengst_test.dart (the same sky generator: clear,
// mixed, grey, sun only in the morning or the afternoon; the same date
// gives the same sky). Each day gets six forecast updates: the true sky
// with ±10% noise per hour, as round 5 measured. Each update is planned
// with the advice of the update before ([keptPlanAnchors]) and without
// it; the own sun of the last advice is counted on the true sky.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show carWindowFor;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/plan_anchor_store.dart';
import 'package:sunmoment/data/settings.dart';

const _lat = 52.1, _lon = 5.1;

/// The made-up sky of test/extra_v3l_opbrengst_test.dart.
List<WeatherStep> _sky(DateTime day) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day);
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
  final out = <WeatherStep>[];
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
    final dhi = ghi * (hourK > 0.75 ? 0.2 : 0.8);
    final dni = cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz);
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: dni,
        dhi: dhi,
        temperatureC: 8,
        windMs: 3));
  }
  return out;
}

/// [truth] as a forecast update sees it: ±10% per hour.
List<WeatherStep> _noisy(List<WeatherStep> truth, Random r) => [
      for (final s in truth)
        () {
          final f = 1 + 0.10 * (r.nextDouble() * 2 - 1);
          return WeatherStep(
              startUtc: s.startUtc,
              duration: s.duration,
              ghi: s.ghi * f,
              dni: s.dni * f,
              dhi: s.dhi * f,
              temperatureC: s.temperatureC,
              windMs: s.windMs);
        }(),
    ];

/// The kWh of [plan]'s runs the true sun covers (the planner's measured
/// shape, runs sharing the sun).
double _ownSun(DayPlan plan, SunPower sun) {
  var kwh = 0.0;
  for (final r in plan.runs) {
    kwh += sunShareAfter(r.appliance, r.startUtc, sun,
            earlierRuns(plan.runs, r.appliance.id, r.startUtc),
            refit: true) *
        planRunKwh(r.appliance);
  }
  return kwh;
}

typedef _Year = ({
  int updates,
  int windowMoves,
  int startMoves,
  int backAndForth,
  int greyUpdates,
  int greyMoves,
  double ownSun,
});

/// The year, every [every]th day, with or without the kept advice.
_Year _year(Settings s, {required bool sticky, int every = 1}) {
  var updates = 0, windowMoves = 0, startMoves = 0, backAndForth = 0;
  var greyUpdates = 0, greyMoves = 0;
  var own = 0.0;
  const hour = Duration(hours: 1);
  for (var i = 0; i < 365; i += every) {
    final day = DateTime(2027, 1, 1 + i);
    final truth = _sky(day);
    final r = Random(i);
    keptPlanAnchors = const {};
    DayPlan? prev;
    final firstStarts = <String, DateTime>{};
    DayPlan? last;
    for (var u = 0; u < 6; u++) {
      final steps = _noisy(truth, r);
      final d = withClock(
          Clock.fixed(placeDateUtc(day.year, day.month, day.day, 5)),
          () => planDay(s, {day: steps}, day));
      final plan = d.plan;
      if (sticky) {
        final a = PlanAnchor.of(plan);
        keptPlanAnchors = a == null ? const {} : {isoDay(day): a};
      }
      if (prev != null) {
        updates++;
        final ws0 = prev.windowStartUtc, ws1 = plan.windowStartUtc;
        if (ws0 != null &&
            ws1 != null &&
            ws0.difference(ws1).abs() >= hour) {
          windowMoves++;
        }
        var moved = false, back = false;
        for (final run in plan.runs) {
          final p = prev.runs
              .where((x) => x.appliance.id == run.appliance.id)
              .firstOrNull;
          if (p == null) continue;
          if (p.startUtc.difference(run.startUtc).abs() >= hour) {
            moved = true;
            final f = firstStarts[run.appliance.id];
            if (f != null && f.difference(run.startUtc).abs() < hour) {
              back = true;
            }
          }
        }
        if (moved) startMoves++;
        // The moments a grey day names "if it must run today".
        if (prev.greyRuns.isNotEmpty && plan.greyRuns.isNotEmpty) {
          greyUpdates++;
          if (plan.greyRuns.any((g) => prev!.greyRuns.any((p) =>
              p.appliance.id == g.appliance.id &&
              p.startUtc.difference(g.startUtc).abs() >= hour))) {
            greyMoves++;
          }
        }
        if (back) backAndForth++;
      }
      for (final run in plan.runs) {
        firstStarts.putIfAbsent(run.appliance.id, () => run.startUtc);
      }
      prev = plan;
      last = plan;
    }
    final t = withClock(
        Clock.fixed(placeDateUtc(day.year, day.month, day.day, 5)),
        () => planDay(s, {day: truth}, day));
    final sun = SunPower(t.steps, t.acKw,
        baseLoadKw(someoneHome: s.homeOn(day), heatingKw: t.plan.heatingKw));
    own += _ownSun(last!, sun);
  }
  keptPlanAnchors = const {};
  return (
    updates: updates,
    windowMoves: windowMoves,
    startMoves: startMoves,
    backAndForth: backAndForth,
    greyUpdates: greyUpdates,
    greyMoves: greyMoves,
    ownSun: own,
  );
}

Settings _home() => Settings(placeName: 'Utrecht', lat: _lat, lon: _lon)
  ..panels = 12
  ..applianceIds = {
    Appliance.washer.id,
    Appliance.dishwasher.id,
    Appliance.dryer.id
  };

/// One clear day in May: hourly steps with [kw] per local hour.
(List<WeatherStep>, Map<DateTime, List<WeatherStep>>) _flat(
    DateTime day, double Function(int h) kw) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final steps = [
    for (var h = 0; h < 24; h++)
      WeatherStep(
          startUtc: from.add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: kw(h) * 250,
          dni: 0,
          dhi: kw(h) * 250,
          temperatureC: 15,
          windMs: 3),
  ];
  return (steps, {day: steps});
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    stickyPlanEnabled = kStickyPlan;
    keptPlanAnchors = const {};
  });

  test('a year of forecast updates: far fewer moves, the same own sun', () {
    final s = _home();
    final plain = _year(s, sticky: false);
    final sticky = _year(s, sticky: true);
    // ignore: avoid_print
    print('plain: $plain\nsticky: $sticky');
    final before = plain.startMoves / plain.updates;
    final after = sticky.startMoves / sticky.updates;
    expect(before, greaterThan(0.05), reason: 'the noise moves the start');
    expect(after, lessThan(before / 3), reason: '$before -> $after');
    expect(sticky.windowMoves, lessThan(plain.windowMoves / 3));
    expect(sticky.backAndForth, lessThanOrEqualTo(plain.backAndForth));
    expect(plain.greyMoves, greaterThan(0));
    expect(sticky.greyMoves, lessThan(plain.greyMoves / 2));
    // The own sun of the last advice, on the true sky: at most 0.5% less.
    expect(sticky.ownSun, greaterThan(plain.ownSun * 0.995),
        reason: '${plain.ownSun} -> ${sticky.ownSun}');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the car: its charging window sticks too, the same sun', () {
    // The car's window (one phase, 16 A) on the same year: with the
    // window and the plan advised before, and without.
    final s = _home();
    const hour = Duration(hours: 1);
    final out = <bool, (int, int, double)>{};
    for (final sticky in [false, true]) {
      var updates = 0, moves = 0;
      var kwh = 0.0;
      for (var i = 0; i < 365; i++) {
        final day = DateTime(2027, 1, 1 + i);
        final at = placeDateUtc(day.year, day.month, day.day, 5);
        final truth = _sky(day);
        final r = Random(i);
        keptPlanAnchors = const {};
        FlexAdvice? prev;
        for (var u = 0; u < 6; u++) {
          final d = withClock(
              Clock.fixed(at), () => planDay(s, {day: _noisy(truth, r)}, day));
          FlexAdvice? car(DayInputs x, DayPlan plan,
                  ({DateTime fromUtc, DateTime toUtc})? keep) =>
              evAdvice(
                  steps: x.steps,
                  residual: residualAfterRuns(x.steps,
                      surplusSeries(x.acKw, someoneHome: true), plan),
                  verdict: plan.verdict,
                  phases: 1,
                  maxAmps: 16,
                  keep: keep);
          final ev = car(d, d.plan, keptPlanAnchors[isoDay(day)]?.car);
          if (prev != null && ev != null) {
            updates++;
            if (prev.fromUtc.difference(ev.fromUtc).abs() >= hour) moves++;
          }
          prev = ev;
          if (sticky) {
            final c = ev == null ? null : (fromUtc: ev.fromUtc, toUtc: ev.toUtc);
            final a = PlanAnchor.of(d.plan)?.withCar(c) ??
                (c == null ? null : PlanAnchor(car: c));
            keptPlanAnchors = a == null ? const {} : {isoDay(day): a};
          }
          if (u < 5 || ev == null) continue;
          // What the last advice gives on the true sky, after the runs.
          final k = keptPlanAnchors;
          keptPlanAnchors = const {};
          final t = withClock(Clock.fixed(at), () => planDay(s, {day: truth}, day));
          keptPlanAnchors = k;
          final res = residualAfterRuns(
              t.steps, surplusSeries(t.acKw, someoneHome: true), d.plan);
          final kw = ev.amps! * kEvKwPerAmpPhase;
          for (var j = 0; j < t.steps.length; j++) {
            final a = t.steps[j].startUtc, b = a.add(t.steps[j].duration);
            final lo = a.isAfter(ev.fromUtc) ? a : ev.fromUtc;
            final hi = b.isBefore(ev.toUtc) ? b : ev.toUtc;
            if (hi.isAfter(lo)) {
              kwh += min(res[j], kw) * hi.difference(lo).inMinutes / 60;
            }
          }
        }
      }
      out[sticky] = (updates, moves, kwh);
    }
    // ignore: avoid_print
    print('car plain ${out[false]} sticky ${out[true]}');
    final (u0, m0, k0) = out[false]!;
    final (u1, m1, k1) = out[true]!;
    // Measured on 23 December 2026: 307 of 1066 updates moved the car's
    // window by an hour or more, 67 of 1080 with the kept window; the
    // car's own sun 1325.1 -> 1325.6 kWh.
    expect(m0 / u0, greaterThan(0.15));
    expect(m1 / u1, lessThan(m0 / u0 / 3));
    expect(k1, greaterThan(k0 * 0.995));
  }, timeout: const Timeout(Duration(minutes: 10)));

  group('the rule itself', () {
    final day = DateTime(2027, 5, 10);
    // A long, even day: every start between 10:00 and 15:00 is about as
    // good.
    double even(int h) => h >= 9 && h < 17 ? 3.0 : 0.0;

    DayPlan plan(Map<DateTime, List<WeatherStep>> byDay,
            {PlanAnchor? keep}) =>
        withClock(Clock.fixed(placeDateUtc(2027, 5, 10, 5)), () {
          keptPlanAnchors = keep == null ? const {} : {isoDay(day): keep};
          return planDay(_home(), byDay, day).plan;
        });

    test('an equally good start advised before stays', () {
      final (_, byDay) = _flat(day, even);
      final fresh = plan(byDay);
      final washer = fresh.runs.first;
      final later = washer.startUtc.add(const Duration(hours: 1));
      final kept = plan(byDay,
          keep: PlanAnchor(
              windowStartUtc: fresh.windowStartUtc,
              windowEndUtc: fresh.windowEndUtc,
              starts: {
                for (final r in fresh.runs)
                  if (!fresh.afterSun.containsKey(r.appliance.id))
                    r.appliance.id: r.startUtc.add(const Duration(hours: 1)),
              }));
      expect(kept.runs.first.startUtc, later);
      expect(kept.windowStartUtc, fresh.windowStartUtc);
    });

    test('a clearly better start wins: the old one lost its sun', () {
      final (_, byDay) = _flat(day, even);
      final fresh = plan(byDay);
      // The new forecast: clouds from 09:00 to 12:00.
      final (_, cloudy) =
          _flat(day, (h) => h >= 12 && h < 17 ? 3.0 : (h >= 9 ? 0.3 : 0.0));
      final now = plan(cloudy, keep: PlanAnchor.of(fresh));
      final plainNow = plan(cloudy);
      expect([for (final r in now.runs) (r.appliance.id, r.startUtc)],
          [for (final r in plainNow.runs) (r.appliance.id, r.startUtc)]);
      expect(now.windowStartUtc, plainNow.windowStartUtc);
    });

    test('switched off, the plan is made afresh', () {
      stickyPlanEnabled = false;
      final (_, byDay) = _flat(day, even);
      final fresh = plan(byDay);
      final kept = plan(byDay,
          keep: PlanAnchor(
              windowStartUtc: fresh.windowStartUtc,
              windowEndUtc: fresh.windowEndUtc,
              starts: {
                for (final r in fresh.runs)
                  r.appliance.id: r.startUtc.add(const Duration(hours: 1)),
              }));
      expect(kept.runs.first.startUtc, fresh.runs.first.startUtc);
    });

    test('a start that no longer passes the checks is not kept', () {
      final (_, byDay) = _flat(day, even);
      final fresh = plan(byDay);
      // The dryer advised at 16:30: it would heat after the sun.
      final kept = plan(byDay,
          keep: PlanAnchor(
              windowStartUtc: fresh.windowStartUtc,
              windowEndUtc: fresh.windowEndUtc,
              starts: {
                for (final r in fresh.runs)
                  r.appliance.id: r.appliance.id == Appliance.dryer.id
                      ? placeDateUtc(2027, 5, 10, 16, 30)
                      : r.startUtc,
              }));
      expect([for (final r in kept.runs) (r.appliance.id, r.startUtc)],
          [for (final r in fresh.runs) (r.appliance.id, r.startUtc)]);
    });

    test('an own end time never counts what keeping the advice costs', () {
      // The washer must be done by 13:00 on a long even day; the advice
      // of before has every run half an hour later than the new plan.
      final (steps, _) = _flat(day, even);
      final ac = [for (var h = 0; h < 24; h++) even(h)];
      final washer = Appliance.washer.copyWith(
          readyBy: const Duration(hours: 13));
      DayPlan p({PlanAnchor? keep}) => buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: [washer, Appliance.dishwasher],
          someoneHome: true,
          capacityKw: 4,
          keep: keep);
      final fresh = p();
      final kept = p(
          keep: PlanAnchor(
              windowStartUtc: fresh.windowStartUtc,
              windowEndUtc: fresh.windowEndUtc,
              starts: {
                for (final r in fresh.runs)
                  r.appliance.id: r.startUtc.add(const Duration(minutes: 30)),
              }));
      final w = kept.runs.firstWhere((r) => r.appliance.id == washer.id);
      expect(w.startUtc,
          fresh.runs.firstWhere((r) => r.appliance.id == washer.id).startUtc
              .add(const Duration(minutes: 30)),
          reason: 'the advice of before is kept');
      expect(kept.readyByLossKwh[washer.id]!,
          lessThanOrEqualTo(fresh.readyByLossKwh[washer.id]! + 1e-9));
    });

    test('the morning run reads and keeps the car\'s window as Today', () {
      final s = _home()..evPhases = 1;
      final (_, byDay) = _flat(day, even);
      final at = placeDateUtc(2027, 5, 10, 5);
      final d =
          withClock(Clock.fixed(at), () => planDay(s, byDay, day));
      final fresh = carWindowFor(s, d, at);
      expect(fresh.shown, isTrue);
      final ev = fresh.ev!;
      // The window advised before: half an hour later, still in the sun.
      final later = (
        fromUtc: ev.fromUtc.add(const Duration(minutes: 30)),
        toUtc: ev.toUtc
      );
      keptPlanAnchors = {isoDay(day): PlanAnchor(car: later)};
      final kept = carWindowFor(s, d, at).ev!;
      expect((kept.fromUtc, kept.toUtc), (later.fromUtc, later.toUtc));
      // No car line at all (no phases): nothing to keep.
      expect(carWindowFor(_home(), d, at).shown, isFalse);
    });

    test('the margin: 0.05 kWh or 5%, whichever is more', () {
      expect(stickyMarginKwh(0.2), closeTo(0.05, 1e-9));
      expect(stickyMarginKwh(3.0), closeTo(0.15, 1e-9));
    });
  });

  group('the store', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('keeps today and tomorrow, and reads them back', () async {
      await withClock(Clock.fixed(placeDateUtc(2027, 5, 10, 5)), () async {
        final s = _home();
        final (_, byDay) = _flat(DateTime(2027, 5, 10), (h) =>
            h >= 9 && h < 17 ? 3.0 : 0.0);
        final (_, byDay2) = _flat(DateTime(2027, 5, 11), (h) =>
            h >= 10 && h < 16 ? 3.0 : 0.0);
        final all = {...byDay, ...byDay2};
        final days = planDays(s, all, DateTime(2027, 5, 10));
        final car = FlexAdvice(
            fromUtc: placeDateUtc(2027, 5, 10, 11),
            toUtc: placeDateUtc(2027, 5, 10, 15),
            amps: 8,
            kwh: 5);
        await PlanAnchorStore.remember(s, days,
            cars: {DateTime(2027, 5, 10): car});
        expect(keptPlanAnchors.keys, ['2027-05-10', '2027-05-11']);
        final want = keptPlanAnchors;
        keptPlanAnchors = const {};
        await PlanAnchorStore.load();
        expect(keptPlanAnchors.keys, want.keys);
        final a = keptPlanAnchors['2027-05-10']!;
        expect(a.windowStartUtc, days.first.plan.windowStartUtc);
        expect(a.starts[Appliance.washer.id],
            days.first.plan.runs.first.startUtc);
        expect(a.car, (fromUtc: car.fromUtc, toUtc: car.toUtc));
        expect(keptPlanAnchors['2027-05-11']!.car, isNull);
        // A later remember without the car keeps the car's window.
        await PlanAnchorStore.remember(s, days);
        expect(keptPlanAnchors['2027-05-10']!.car, a.car);
      });
    });

    test('a day gone by is dropped; rubbish reads as nothing', () async {
      expect(PlanAnchorStore.anchorsOf('nonsense'), isEmpty);
      expect(PlanAnchorStore.anchorsOf('[{"d":1}]'), isEmpty);
      await PlanAnchorStore.write(
          '[{"d":"2027-05-09","ws":1,"we":2,"r":{}}]');
      await withClock(Clock.fixed(placeDateUtc(2027, 5, 10, 5)), () async {
        await PlanAnchorStore.load();
      });
      expect(keptPlanAnchors, isEmpty);
    });

    test('with a battery the app reckons with, nothing is kept', () async {
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      expect(sticksToAdvice(s), isFalse);
      expect(sticksToAdvice(_home()), isTrue);
      await withClock(Clock.fixed(placeDateUtc(2027, 5, 10, 5)), () async {
        final (_, byDay) = _flat(DateTime(2027, 5, 10), (h) =>
            h >= 9 && h < 17 ? 3.0 : 0.0);
        await PlanAnchorStore.remember(
            s, [planDay(_home(), byDay, DateTime(2027, 5, 10))]);
      });
      expect(keptPlanAnchors, isEmpty);
    });

    test('the messages keep what Today advised (another isolate)', () async {
      // The days on which the noise alone moves a start: Today plans and
      // keeps; the background loads what Today kept and plans the next
      // forecast.
      final s = _home();
      var moved = 0, kept = 0;
      // The same advice: no run moved an hour or more.
      bool same(DayPlan x, DayPlan y) => x.runs.every((r) => y.runs.any(
          (q) =>
              q.appliance.id == r.appliance.id &&
              q.startUtc.difference(r.startUtc).abs() <
                  const Duration(hours: 1)));
      for (var i = 0; i < 365; i += 2) {
        final day = DateTime(2027, 1, 1 + i);
        final truth = _sky(day);
        final r = Random(i);
        final a = _noisy(truth, r), b = _noisy(truth, r);
        final at = placeDateUtc(day.year, day.month, day.day, 5);
        keptPlanAnchors = const {};
        final (shown, plainNext) = withClock(Clock.fixed(at),
            () => (planDay(s, {day: a}, day), planDay(s, {day: b}, day)));
        if (shown.plan.runs.isEmpty || same(shown.plan, plainNext.plan)) {
          continue;
        }
        moved++;
        await withClock(Clock.fixed(at), () async {
          await PlanAnchorStore.remember(s, [shown]);
          keptPlanAnchors = const {};
          await PlanAnchorStore.load();
        });
        final next =
            withClock(Clock.fixed(at), () => planDay(s, {day: b}, day));
        if (same(next.plan, shown.plan)) kept++;
        // Exactly what the planner gives with Today's plan in memory: the
        // store loses nothing on the way.
        keptPlanAnchors = {isoDay(day): PlanAnchor.of(shown.plan)!};
        final direct =
            withClock(Clock.fixed(at), () => planDay(s, {day: b}, day));
        expect([for (final r in next.plan.runs) (r.appliance.id, r.startUtc)],
            [for (final r in direct.plan.runs) (r.appliance.id, r.startUtc)]);
        expect(next.plan.windowStartUtc, direct.plan.windowStartUtc);
      }
      // ignore: avoid_print
      print('moved by noise $moved, kept $kept');
      // Measured on 23 December 2026: 37 moves of an hour or more between
      // two updates, 23 of them kept (the others: the new forecast made
      // the old starts clearly worse, or the window really changed).
      expect(moved, greaterThan(10));
      expect(kept, greaterThan(moved * 0.5));
    });
  });
}
