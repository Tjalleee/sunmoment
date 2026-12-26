// Product decisions of 6 November 2026 on the effectiveness review
// (internal notes): an honest own-sun saving (only
// the extra over an ordinary moment, 07:00–22:00), a smarter first start,
// one honest line when the panels give too little, washer and dryer planned
// together around a free block, Austria's range, and the 30 °C tip.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'helpers_preset.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/sync/sync.dart';

const _zone = 'Europe/Amsterdam';

/// The review's days: the 15th of [month] 2026 in Utrecht, hourly, a clear
/// sky (Haurwitz) times [k] (0.6: half-cloudy).
List<WeatherStep> reviewDay(int month, double k,
    {double lat = 52.1, double lon = 5.1}) {
  final start = placeToUtc(DateTime(2026, month, 15));
  final end = placeToUtc(DateTime(2026, month, 16));
  return [
    for (var t = start; t.isBefore(end); t = t.add(const Duration(hours: 1)))
      () {
        final sun =
            solarPosition(t.add(const Duration(minutes: 30)), lat, lon);
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi =
            cosZ <= 0.01 ? 0.0 : 1098 * cosZ * exp(-0.059 / cosZ) * k;
        final sp = erbsSplit(ghi, sun.zenithDeg);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: sp.dni,
            dhi: sp.dhi,
            temperatureC: 12,
            windMs: 3);
      }(),
  ];
}

Settings roof({int panels = 10, int wp = 430, Set<String>? ids}) => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: panels, yearlyKwh: 4000)
  ..wpPerPanel = wp
  ..someoneHome = true
  ..applianceIds = ids ?? {'wasmachine', 'vaatwasser', 'wasdroger'};

Settings balcony({Set<String>? ids}) =>
    roof(panels: 2, ids: ids)..plugInSolar = true;

DayPlan plan(Settings s, List<WeatherStep> steps,
    {bool old = false, bool honest = true}) {
  final pv = s.toPvSystem();
  final apps = s.toAppliances();
  debugStartAtWindow = old;
  try {
    return buildDayPlan(
        steps: steps,
        acKw: acPowerSeries(pv, steps, s.lat, s.lon),
        appliances: apps,
        someoneHome: s.someoneHome,
        capacityKw: pv.ratedAcKw,
        // The old plan had no "too little sun" either.
        honest: honest && !old && honestSunPlan(s),
        shareCaps: s.planContext().sunShares);
  } finally {
    debugStartAtWindow = false;
  }
}

SunPower power(Settings s, List<WeatherStep> steps) => SunPower(
    steps,
    acPowerSeries(s.toPvSystem(), steps, s.lat, s.lon),
    baseLoadKw(someoneHome: s.someoneHome));

double washerShare(Settings s, List<WeatherStep> steps, DayPlan p) {
  final r = p.runs.firstWhere((r) => r.appliance.id == 'wasmachine',
      orElse: () => throw StateError('no washer: ${s.applianceIds} '
          '${p.verdict} ${p.tooLittleSun} ${p.windowStartUtc}'));
  return sunShareAt(r.appliance, r.startUtc, power(s, steps));
}

void main() {
  setUp(() => usePlaceZone(_zone));
  tearDown(() => usePlaceZone(null));

  group('1. honest saving', () {
    test('never negative, never more than the old figure (sweep)', () {
      var checked = 0;
      for (final s in [roof(), roof(wp: 200), balcony()]) {
        for (final m in [1, 3, 6, 9, 12]) {
          for (final k in [1.0, 0.6, 0.3]) {
            final steps = reviewDay(m, k);
            final p = plan(s, steps);
            final gain = p.gain;
            if (gain == null) continue;
            final ctx = s.planContext();
            for (final a in s.toAppliances()) {
              final old = ctx.sunRunKwh(a.id);
              for (var h = 0; h < 48; h++) {
                final t = steps.first.startUtc
                    .add(Duration(minutes: 30 * h));
                final saved = gain.savedKwh(a.id, t);
                expect(saved, greaterThanOrEqualTo(0));
                expect(saved, lessThanOrEqualTo(old + 1e-9));
                checked++;
              }
            }
            expect(p.gainKwh, greaterThanOrEqualTo(0));
          }
        }
      }
      expect(checked, greaterThan(1000));
    });

    test('a sunny June day, 4.3 kWp: about a third of the old figure', () {
      final s = roof();
      final steps = reviewDay(6, 1.0);
      final p = plan(s, steps);
      final ctx = s.planContext();
      final old =
          p.runs.fold(0.0, (a, r) => a + ctx.sunRunKwh(r.appliance.id));
      // Old: every run whole (3.55 kWh; 4.55 with the dryer's label kWh,
      // kDryerLabelKwh, on at the launch: decision H1). Washing at an
      // ordinary moment already gets 63–71% from the own sun on this day.
      expect(old, closeTo(dryerLabelKwhEnabled ? 4.55 : 3.55, 0.01));
      expect(p.gainKwh, inInclusiveRange(0.2 * old, 0.45 * old));
      final washer = s.toAppliances().first;
      expect(p.gain!.ordinaryShare(washer), inInclusiveRange(0.55, 0.75));
    });

    test('the ordinary moment is 07:00 to 22:00 on the roof\'s clock', () {
      expect(kOrdinaryFromHour, 7);
      expect(kOrdinaryUntilHour, 22);
      // No sun at all: an ordinary moment gets nothing, nor does the plan.
      final s = roof();
      final steps = reviewDay(6, 0);
      final g = SunGain(power(s, steps), DateTime(2026, 6, 15),
          s.toAppliances());
      expect(g.savedKwh('wasmachine', steps[12].startUtc), 0);
      expect(g.savedKwh('onbekend', steps[12].startUtc), 0);
    });

    test('the cap of the panels holds (calibration above the model)', () {
      final s = balcony()..calibration = 1.5;
      final sunShares = s.planContext().sunShares;
      final steps = reviewDay(6, 1.0);
      final p = plan(s, steps);
      for (final a in s.toAppliances()) {
        for (var h = 8; h < 18; h++) {
          final t = steps[h].startUtc;
          expect(p.gain!.shareAt(a, t),
              lessThanOrEqualTo(sunShares[a.id] ?? 1.0));
        }
      }
    });

    test('runKwh and the planner agree on what a run uses', () {
      final s = roof()
        ..customAppliances.add(CustomAppliance(
            id: 'eigen_1', name: 'Pomp', watt: 1200, minutes: 90));
      for (final a in s.toAppliances()) {
        expect(planRunKwh(a), closeTo(s.planContext().runKwh(a.id), 1e-9),
            reason: a.id);
      }
    });
  });

  group('the log keeps old totals and counts new runs honestly', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('lifetime saved starts from the old total, then adds the extra',
        () async {
      double kwhOf(String id) => PlanContext.none.runKwh(id);
      final day = DateTime(2026, 11, 6);
      // An old log: two runs counted whole, as before.
      final log = SunLog(['2026-11-04|wasmachine', '2026-11-05|vaatwasser'],
          null, 1.55);
      await log.save();
      expect(log.lifetimeSavedOr(kwhOf), 1.55);
      final l = await SunLog.load();
      await l.logDone(day, 'wasdroger', kwhOf: kwhOf, savedKwh: 0.6);
      // The dryer whole: 2.0 kWh, or the label's 3.0 (decision H1).
      expect(l.lifetimeKwh, closeTo(1.55 + kwhOf('wasdroger'), 1e-9));
      expect(l.lifetimeSaved, closeTo(2.15, 1e-9));
      expect(l.savedOf('2026-11-06|wasdroger', kwhOf), 0.6);
      // An old entry counts as it was counted.
      expect(l.savedOf('2026-11-04|wasmachine', kwhOf), 0.65);
      // Back again.
      final back = await SunLog.load();
      expect(back.lifetimeSaved, closeTo(2.15, 1e-9));
      await back.unlogDone(day, 'wasdroger', kwhOf: kwhOf);
      expect(back.lifetimeSaved, closeTo(1.55, 1e-9));
      expect(back.saved, isEmpty);
    });

    test('a housemate\'s saved figure is used, the smallest of two', () async {
      double kwhOf(String id) => PlanContext.none.runKwh(id);
      await SunLog([]).save();
      await SunLog.mergeHousemates({
        'a': ['2026-11-06|wasmachine'],
        'b': ['2026-11-06|wasmachine', '2026-11-06|vaatwasser'],
      }, const {}, localToday: DateTime(2026, 11, 6), savedByDevice: {
        'a': {'2026-11-06|wasmachine': 0.2},
        'b': {'2026-11-06|wasmachine': 0.1, 'x': 5},
      });
      final l = await SunLog.load();
      expect(l.savedOf('2026-11-06|wasmachine', kwhOf), 0.1);
      // Without one (an older app): as before.
      expect(l.savedOf('2026-11-06|vaatwasser', kwhOf), 0.9);
    });

    test('a shrunk block keeps a saved figure it no longer carries',
        () async {
      double kwhOf(String id) => PlanContext.none.runKwh(id);
      await SunLog([]).save();
      const run = '2026-11-01|wasmachine';
      await SunLog.mergeHousemates({
        'a': [run],
      }, const {}, localToday: DateTime(2026, 11, 11), savedByDevice: {
        'a': {run: 0.4},
      });
      // The next block is shrunk: the run is still there, its figure not.
      await SunLog.mergeHousemates({
        'a': [run],
      }, const {}, localToday: DateTime(2026, 11, 11));
      expect((await SunLog.load()).savedOf(run, kwhOf), 0.4);
      // Once the run is gone, so is its figure.
      await SunLog.mergeHousemates({
        'a': ['2026-11-11|vaatwasser'],
      }, const {}, localToday: DateTime(2026, 11, 11));
      expect((await SunLog.load()).mateSaved['a'], isNull);
    });

    test('the housemates\' block carries what each run saved', () {
      final log = SunLog(['2026-11-06|wasmachine'], null, null, null, null,
          null, null, {'2026-11-06|wasmachine': 0.234});
      final p =
          buildPayload(log, PlanContext.none, '1a2b3c4d', DateTime(2026, 11, 6));
      expect(p['saved'], {'2026-11-06|wasmachine': 0.23});
    });
  });

  group('2. smarter start', () {
    test('never worse, never a run lost, inside the window (sweep)', () {
      for (final s in [
        roof(),
        roof(wp: 200),
        balcony(),
        roof(ids: {'wasmachine'}),
        roof(ids: {'wasmachine', 'vaatwasser'}),
      ]) {
        for (final m in [3, 6, 9, 12]) {
          for (final k in [1.0, 0.6]) {
            final steps = reviewDay(m, k);
            final old = plan(s, steps, old: true);
            final neu = plan(s, steps, honest: false);
            expect(neu.windowStartUtc, old.windowStartUtc);
            expect(neu.windowEndUtc, old.windowEndUtc);
            // Group L (round 3): never a run lost; on a short window the
            // other order may fit one more ([debugPlanOrderOnly]).
            expect({for (final r in neu.runs) r.appliance.id},
                containsAll({for (final r in old.runs) r.appliance.id}));
            final sp = power(s, steps);
            // Runs that overlap share the same sun, as the planner counts.
            double covered(DayPlan p) => p.runs.fold(
                0.0,
                (a, r) =>
                    a +
                    sunShareAfter(r.appliance, r.startUtc, sp,
                            earlierRuns(p.runs, r.appliance.id, r.startUtc),
                            refit: true) *
                        planRunKwh(r.appliance));
            expect(covered(neu), greaterThanOrEqualTo(covered(old) - 1e-9));
            for (final r in neu.runs) {
              expect(r.startUtc.isBefore(neu.windowEndUtc!), isTrue);
              // Group L (L6, product decision): the wash may be done
              // before the window so the dryer gets it; it says so.
              expect(r.startUtc.isBefore(neu.windowStartUtc!),
                  neu.beforeSun.contains(r.appliance.id));
              expect(placeTime(r.startUtc).minute % 30, 0);
            }
            // The dryer still waits for the washing machine.
            final w = neu.runs
                .where((r) => r.appliance.id == 'wasmachine')
                .firstOrNull;
            final d = neu.runs
                .where((r) => r.appliance.id == 'wasdroger')
                .firstOrNull;
            if (w != null && d != null) {
              expect(d.startUtc.isBefore(washerDoneAt(w)), isFalse);
            }
          }
        }
      }
    });

    test('a sunny day on a 4.3 kWp roof: as before', () {
      for (final m in [3, 6, 9]) {
        final steps = reviewDay(m, 1.0);
        expect(plan(roof(), steps).runs.map((r) => r.startUtc),
            plan(roof(), steps, old: true).runs.map((r) => r.startUtc));
      }
    });

    // The review's acceptance (§6.2): washer 60→69% (March), 71→86%
    // (June), 66→74% (September) on half-cloudy days, 4.3 kWp; 2 kWp on
    // sunny days 61→69%, 62→76%, 57→72%. Same model of the day here.
    test('the review\'s days: the washer gets more of its kWh from the sun',
        () {
      final s43 = roof(ids: {'wasmachine'});
      final s20 = roof(wp: 200, ids: {'wasmachine'});
      final want = {
        (s43, 3, 0.6): 0.05,
        (s43, 6, 0.6): 0.08,
        (s43, 9, 0.6): 0.04,
        (s20, 3, 1.0): 0.12,
        (s20, 6, 1.0): 0.15,
        (s20, 9, 1.0): 0.10,
      };
      for (final e in want.entries) {
        final (s, m, k) = e.key;
        final steps = reviewDay(m, k);
        final before = washerShare(s, steps, plan(s, steps, old: true));
        final after = washerShare(s, steps, plan(s, steps));
        expect(after - before, greaterThanOrEqualTo(e.value),
            reason: 'month $m, k $k: $before → $after');
      }
    });
  });

  group('3. too little sun', () {
    test('a balcony set on a half-cloudy day: no window, one honest line',
        () {
      final s = balcony();
      final p = plan(s, reviewDay(3, 0.6));
      expect(p.tooLittleSun, isTrue);
      expect(p.windowStartUtc, isNull);
      expect(p.runs, isEmpty);
      // The label is the sky's; the line under it is about the panels.
      expect(p.sky, DayVerdict.wisselend);
      // No "best chance" for it either.
      final o = dayOutlook(
          day: DateTime(2026, 3, 15),
          index: 0,
          steps: reviewDay(3, 0.6),
          acKw: acPowerSeries(
              s.toPvSystem(), reviewDay(3, 0.6), s.lat, s.lon),
          plan: p,
          hasForecast: true);
      expect(o.usable, isFalse);
    });

    test('a sunny day keeps its window, also on a balcony', () {
      expect(plan(balcony(), reviewDay(6, 1.0)).tooLittleSun, isFalse);
      expect(plan(balcony(), reviewDay(6, 1.0)).runs, isNotEmpty);
      for (final m in [3, 6, 9, 12]) {
        expect(plan(roof(), reviewDay(m, 1.0)).tooLittleSun, isFalse);
      }
    });

    test('only on the grid without a home battery', () {
      // R3-I: review 6, §1.45 (R3-B): the honest rule stays on with a
      // plug-in battery; only a home battery switches it off.
      final s = balcony()..battery = BatteryKind.home;
      expect(honestSunPlan(s), isFalse);
      expect(plan(s, reviewDay(3, 0.6)).tooLittleSun, isFalse);
      expect(honestSunPlan(balcony()), isTrue);
      expect(honestSunPlan(balcony()..battery = BatteryKind.plug), isTrue);
    });

    test('the threshold is what the app shows as 0,0 kWh', () {
      expect(kTooLittleSunKwh, 0.05);
    });
  });

  group('4. washer and dryer together around a free block', () {
    final t = TariffSchedule(
        preset: presetById('au_sharer_nsw'), ownPrice: 0.30, currency: 'AUD');
    double total(TariffDay d, List<Appliance> apps) {
      var sum = 0.0;
      for (final r in d.runs) {
        for (final id in r.applianceIds) {
          final a = apps.firstWhere((x) => x.id == id);
          sum += runSaving(t, r.startUtc, planRunKwh(a),
                  applianceId: id, length: a.programDuration) ??
              0;
        }
      }
      return sum;
    }

    test('Solar Sharer: the dryer gets the free hours (review §6.3)', () {
      usePlaceZone('Australia/Sydney');
      final apps = [
        const Appliance(
            id: 'wasmachine',
            peakKw: 2,
            programDuration: Duration(minutes: 112),
            peakDuration: Duration(minutes: 12)),
        Appliance.dryer,
      ];
      final d = planTariffDay(t, DateTime(2026, 11, 4),
          nowUtc: placeToUtc(DateTime(2026, 11, 4, 7)),
          appliances: apps,
          someoneHome: true);
      // Before: washer 11:00, dryer 13:00, together AUD 0.39.
      final byId = {
        for (final r in d.runs)
          for (final id in r.applianceIds) id: placeTime(r.startUtc)
      };
      expect(byId['wasmachine']!.hour, 9);
      expect(byId['wasmachine']!.minute, 30);
      expect(byId['wasdroger']!.hour, 11);
      expect(byId['wasdroger']!.minute, 30);
      expect(total(d, apps), closeTo(0.48, 0.005));
    });

    test('never worse than one after the other, dryer after the washer', () {
      usePlaceZone('Australia/Sydney');
      for (final kind in TimerKind.values) {
        final apps = [
          Appliance(
              id: 'wasmachine',
              peakKw: 2,
              programDuration: const Duration(minutes: 112),
              peakDuration: const Duration(minutes: 12),
              timerKind: kind,
              maxTimerAhead: const Duration(hours: 12)),
          Appliance.dryer,
        ];
        for (var h = 6; h <= 21; h++) {
          final now = placeToUtc(DateTime(2026, 11, 4, h));
          final d = planTariffDay(t, DateTime(2026, 11, 4),
              nowUtc: now, appliances: apps, someoneHome: true);
          // One after the other: the dryer alone, after the washer's run.
          final w = planTariffDay(t, DateTime(2026, 11, 4),
              nowUtc: now, appliances: [apps.first], someoneHome: true);
          final ws = w.runs.isEmpty ? null : w.runs.first.startUtc;
          var seq = total(w, apps);
          if (ws != null) {
            final dr = planTariffDay(t, DateTime(2026, 11, 4),
                nowUtc: now,
                appliances: [apps.last],
                someoneHome: true,
                started: {});
            // The dryer alone may start before the washer is done; only
            // compare when the order is right.
            if (dr.runs.isNotEmpty &&
                !dr.runs.first.startUtc.isBefore(washerDoneAt(
                    PlannedRun(appliance: apps.first, startUtc: ws)))) {
              seq += total(dr, apps);
            }
          }
          expect(total(d, apps), greaterThanOrEqualTo(seq - 1e-9),
              reason: '$kind at $h:00');
          DateTime? wStart, dStart;
          for (final r in d.runs) {
            if (r.applianceIds.contains('wasmachine')) wStart = r.startUtc;
            if (r.applianceIds.contains('wasdroger')) dStart = r.startUtc;
          }
          if (wStart != null && dStart != null) {
            expect(
                dStart.isBefore(washerDoneAt(
                    PlannedRun(appliance: apps.first, startUtc: wStart))),
                isFalse);
          }
        }
      }
    });
  });

  test('5. Austria: the low end follows the OeMAG price of October 2026',
      () {
    final g = Country.at.savingsGap!;
    // 0.26 − 0.14874 (OeMAG, October 2026), rounded down.
    expect(g.low, 0.11);
    expect(g.low, lessThanOrEqualTo(0.26 - 0.14874));
    expect(g.high, 0.28);
  });

  test('6. washing at 30 °C stays a tip without kWh (no per-run source)', () {
    final t = {for (final t in allTips(dryerKwh: 2)) t.id: t};
    expect(t[TipId.wash30]!.kwh, isNull);
  });
}
