// Cluster gamma (29 Nov 2026): planner and battery, each behind its own
// switch (config.dart): A-13 one house plan (kOneHousePlan), A-15 "klaar
// vóór" (kReadyBy), A-12 the feed-in limit in the planner
// (kExportLimitPlan), A-14 the own power limit (kOwnPowerLimit), A-17
// the battery's grid advice (kBatteryGridAdvice), A-18 B5 the split
// efficiency (kBatterySplitEfficiency), A-20 the contract comparison with
// panels (kContractCheckAll).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/gamma_planner_battery_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/battery_grid_advice.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/day_inputs.dart' show carBusyFor;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/export_limit_charge.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/power_limit.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';

final _day = DateTime(2027, 6, 15);

DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m));

/// One local day of hourly steps; the sun from 06:00 to 18:00 with its
/// top ([peak] kW) at noon.
(List<WeatherStep>, List<double>) _sunDay({double peak = 6}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    final x = (h + 0.5 - 6) / 12;
    ac.add(x <= 0 || x >= 1 ? 0 : peak * sin(pi * x));
  }
  return (steps, ac);
}

DayPlan _plan(List<Appliance> appliances,
    {double peak = 6, double? exportLimitKw}) {
  final (steps, ac) = _sunDay(peak: peak);
  return buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: appliances,
      someoneHome: true,
      capacityKw: peak,
      exportLimitKw: exportLimitKw);
}

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void _allOff() {
  oneHousePlanEnabled = false;
  readyByEnabled = false;
  exportLimitPlanEnabled = false;
  ownPowerLimitEnabled = false;
  batteryGridAdviceEnabled = false;
  batterySplitEfficiencyEnabled = false;
  contractCheckAllEnabled = false;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    _allOff();
  });
  tearDown(() {
    usePlaceZone(null);
    _allOff();
  });

  test('the switches in the build (tester gamma, 30 Nov 2026)', () {
    // Off: the car loses own sun (A-13). See internal notes, 30
    // November 2026. On after the price plan kept the end time (A-15) and
    // the pass over the battery's texts (A-18 B5), tester readyBy/battery.
    expect(kOneHousePlan, isFalse);
    expect(kReadyBy, isTrue);
    expect(kBatterySplitEfficiency, isTrue);
    // On after the stress tests.
    expect(kExportLimitPlan, isTrue);
    expect(kOwnPowerLimit, isTrue);
    expect(kBatteryGridAdvice, isTrue);
    expect(kContractCheckAll, isTrue);
  });

  group('A-13 one house plan', () {
    List<double> flat(List<WeatherStep> steps) =>
        [for (final _ in steps) 4.0];

    test('off: the car ignores the runs and the boiler', () {
      final plan = _plan([Appliance.washer, Appliance.dishwasher]);
      expect(carBusy(plan), isEmpty);
      final s = _utrecht()..boiler = BoilerKind.electric;
      expect(carBusyFor(s, plan, _day), isEmpty);
    });

    test('on: the car keeps out of the heavy runs\' heating', () {
      oneHousePlanEnabled = true;
      final plan = _plan([Appliance.washer, Appliance.dishwasher]);
      expect(plan.runs, isNotEmpty);
      final (steps, _) = _sunDay();
      final busy = carBusy(plan);
      expect(busy.length, plan.runs.length);
      final ev = evAdvice(
          steps: steps,
          residual: flat(steps),
          verdict: plan.verdict,
          phases: 1,
          maxAmps: 16,
          busy: busy)!;
      for (final b in busy) {
        final overlaps =
            b.fromUtc.isBefore(ev.toUtc) && b.toUtc.isAfter(ev.fromUtc);
        expect(overlaps, isFalse, reason: '$b vs ${ev.fromUtc}-${ev.toUtc}');
      }
      // Off again: the same input gives the whole day's stretch.
      // (carWaitFor hands over the runs only with the switch on; hours
      // without power count on their own switch.)
      oneHousePlanEnabled = false;
      outageWindowsEnabled = false;
      addTearDown(() => outageWindowsEnabled = kOutageWindows);
      final free = evAdvice(
          steps: steps,
          residual: flat(steps),
          verdict: plan.verdict,
          phases: 1,
          maxAmps: 16,
          busy: busy)!;
      expect(free.toUtc.difference(free.fromUtc),
          greaterThan(ev.toUtc.difference(ev.fromUtc)));
    });

    test('a boiler\'s block counts from 0.5 kW, a smaller one not', () {
      oneHousePlanEnabled = true;
      const plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
      const clock = BoilerClock(12, 14);
      final e = carBusy(plan, boiler: clock, boilerKw: 2.0, day: _day);
      expect(e.single.fromUtc, _at(12));
      expect(e.single.toUtc, _at(14));
      expect(carBusy(plan, boiler: clock, boilerKw: 0.4, day: _day), isEmpty);
    });
  });

  group('A-15 klaar vóór', () {
    test('off: an end time changes nothing', () {
      final a = Appliance.washer.copyWith(readyBy: const Duration(hours: 8));
      final plan = _plan([a]);
      expect(plan.runs.single.appliance.id, a.id);
      expect(plan.readyByLossKwh, isEmpty);
      expect(readyByFirst([Appliance.dishwasher, a]).first.id,
          Appliance.dishwasher.id);
    });

    test('on: the run ends before its time, and what that costs', () {
      readyByEnabled = true;
      final free = _plan([Appliance.dishwasher, Appliance.washer]);
      final washerFree =
          free.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
      // The free plan runs the dishwasher first; done by the free run's
      // end (with the timer's step it would not be), the washer goes
      // first.
      final freeEnd = placeTime(washerFree.endUtc);
      final by = Duration(hours: freeEnd.hour, minutes: freeEnd.minute);
      expect(free.runs.first.appliance.id, Appliance.dishwasher.id);
      final a = Appliance.washer.copyWith(readyBy: by);
      final plan = _plan([Appliance.dishwasher, a]);
      final run = plan.runs.firstWhere((r) => r.appliance.id == a.id);
      expect(plan.runs.first.appliance.id, a.id);
      expect(plan.runs, hasLength(2));
      final deadline = _at(by.inHours, by.inMinutes % 60);
      expect(
          run.endUtc.add(timerSlackOf(run.appliance)).isAfter(deadline),
          isFalse);
      expect(plan.readyByLossKwh.containsKey(a.id), isTrue);
      expect(plan.readyByLossKwh[a.id], greaterThanOrEqualTo(0));
    });

    test('on: a time that cannot be met: not planned, the whole saving lost',
        () {
      readyByEnabled = true;
      final free = _plan([Appliance.washer]);
      final saved = free.savedKwhOf(
          Appliance.washer.id, free.runs.single.startUtc);
      final a = Appliance.washer.copyWith(readyBy: const Duration(hours: 7));
      final plan = _plan([a]);
      expect(plan.runs.where((r) => r.appliance.id == a.id), isEmpty);
      expect(plan.readyByLossKwh[a.id], closeTo(saved, 1e-9));
    });

    test('the ones with an end time go first; the washer before the dryer',
        () {
      readyByEnabled = true;
      final dryer = Appliance.dryer.copyWith(readyBy: const Duration(hours: 17));
      final out = readyByFirst(
          [Appliance.dishwasher, Appliance.washer, dryer]);
      expect([for (final a in out) a.id],
          [Appliance.washer.id, Appliance.dryer.id, Appliance.dishwasher.id]);
    });

    test('settings: stored, read back, only with the switch on the plan',
        () {
      final s = _utrecht()..readyBy[Appliance.washer.id] = 18 * 60;
      final back = Settings.fromJson(s.toJson());
      expect(back.readyBy, {Appliance.washer.id: 18 * 60});
      expect(settingsKeyInfo['readyBy'], isNotNull);
      expect(_utrecht().toJson().containsKey('readyBy'), isFalse);
      final bad = s.toJson()..['readyBy'] = {'wasmachine': 99999, 'x': 'y'};
      expect(Settings.fromJson(bad).readyBy, isEmpty);
      Appliance washerOf(Settings x) =>
          x.toAppliances().firstWhere((a) => a.id == Appliance.washer.id);
      expect(washerOf(back).readyBy, isNull);
      readyByEnabled = true;
      expect(washerOf(back).readyBy, const Duration(hours: 18));
    });
  });

  group('A-12 feed-in limit in the planner', () {
    test('the sun above the limit that runs use', () {
      final (steps, _) = _sunDay();
      final surplus = [for (final _ in steps) 3.0];
      final run = PlannedRun(appliance: Appliance.washer, startUtc: _at(12));
      // Per step the run's mean draw, up to the 1 kW above a 2 kW limit:
      // 12:00-13:00 12 min at 2 kW and 48 min at 0.15 kW (0.52 kW), then
      // 52 min at 0.15 kW (0.13 kW).
      expect(rescuedAboveLimitKwh(steps, surplus, [run], 2.0),
          closeTo(0.52 + 0.13, 1e-9));
      expect(rescuedAboveLimitKwh(steps, surplus, [run], 2.6),
          closeTo(0.4 + 0.13, 1e-9));
      expect(rescuedAboveLimitKwh(steps, surplus, [run], 5.0), 0);
    });

    test('off: the limit changes nothing; on: the runs use more of it', () {
      final apps = [Appliance.washer, Appliance.dishwasher];
      final none = _plan(apps);
      final withLimit = _plan(apps, exportLimitKw: 4.5);
      expect([for (final r in withLimit.runs) r.startUtc],
          [for (final r in none.runs) r.startUtc]);
      exportLimitPlanEnabled = true;
      final on = _plan(apps, exportLimitKw: 4.5);
      expect(on.runs.length, none.runs.length);
      final (steps, ac) = _sunDay();
      final surplus = surplusSeries(ac, someoneHome: true);
      final before = rescuedAboveLimitKwh(steps, surplus, none.runs, 4.5);
      final after = rescuedAboveLimitKwh(steps, surplus, on.runs, 4.5);
      expect(after, greaterThan(before));
    });
  });

  group('A-14 own power limit', () {
    test('the stacked peak of runs, car and boiler', () {
      final plan = _plan([Appliance.washer]);
      final run = plan.runs.single;
      final ev = FlexAdvice(
          fromUtc: run.startUtc,
          toUtc: run.startUtc.add(const Duration(hours: 2)),
          amps: 16,
          kwh: 0);
      final peak = stackedPeak(plan, someoneHome: true, ev: ev, evPhases: 1)!;
      final want = Appliance.washer.peakKw +
          16 * kEvKwPerAmpPhase +
          baseLoadKw(someoneHome: true);
      expect(peak.kw, closeTo(want, 1e-9));
      expect(peak.atUtc, run.startUtc);
      // Review 2026-12: the warning names what draws at once.
      expect(peak.ids, [Appliance.washer.id]);
      expect(peak.car, isTrue);
      expect(peak.boiler, isFalse);
      expect(
          overPowerLimit(plan,
              limitKw: want + 0.1, someoneHome: true, ev: ev, evPhases: 1),
          isNull);
      expect(
          overPowerLimit(plan,
                  limitKw: want - 0.1, someoneHome: true, ev: ev, evPhases: 1)
              ?.kw,
          closeTo(want, 1e-9));
      expect(
          overPowerLimit(plan, limitKw: null, someoneHome: true, ev: ev),
          isNull);
    });

    test('with a limit entered the car waits for the heavy runs', () {
      final plan = _plan([Appliance.washer]);
      Settings car() => _utrecht()
        ..evPhases = 1
        ..evMaxAmps = 16;
      final s = car()..powerLimitKw = 5.8;
      expect(carBusyFor(s, plan, _day), isEmpty);
      ownPowerLimitEnabled = true;
      expect(carBusyFor(s, plan, _day), hasLength(1));
      expect(carBusyFor(car(), plan, _day), isEmpty);
      // Tester gamma (30 Nov 2026): only when the car and the run would
      // come above the limit together; a high limit costs the car no sun.
      expect(carBusyFor(car()..powerLimitKw = 25, plan, _day), isEmpty);
      expect(
          carBusyFor(_utrecht()..powerLimitKw = 5.8, plan, _day), isEmpty);
    });

    test('settings: stored, bad values dropped, cleared on a move', () {
      final s = _utrecht()..powerLimitKw = 5.8;
      expect(Settings.fromJson(s.toJson()).powerLimitKw, 5.8);
      expect(settingsKeyInfo['powerLimitKw'], isNotNull);
      final bad = s.toJson()..['powerLimitKw'] = 0.2;
      expect(Settings.fromJson(bad).powerLimitKw, isNull);
      expect(_utrecht().toJson().containsKey('powerLimitKw'), isFalse);
    });
  });

  group('A-17 battery grid advice', () {
    const b = Battery(capacityKwh: 10, usablePct: 90, powerKw: 3);
    BatteryDay day(
            {double charged = 1,
            double start = 0,
            bool full = false,
            List<BatterySpare> spare = const []}) =>
        BatteryDay(
          day: _day,
          battery: b,
          startKwh: start,
          startFrom: BatteryStart.carried,
          chargedKwh: charged,
          sunEndUtc: null,
          sunsetKwh: 0,
          runs: const [],
          runBatteryKwh: const {},
          runSavedKwh: const {},
          houseEveningKwh: 0,
          emptyAtUtc: null,
          eveningHours: 0,
          untilMorning: false,
          carFromBatteryKwh: 0,
          endKwh: 0,
          fullAtUtc: full ? _at(13) : null,
          spare: spare,
        );
    final from = _at(23).subtract(const Duration(days: 1));
    final to = _at(7);

    test('the sun fills it tomorrow: no need tonight', () {
      final a = gridChargeAdvice(day(charged: 24, full: true),
          cheapFromUtc: from, cheapToUtc: to)!;
      expect(a.kind, GridChargeKind.notNeeded);
    });

    // Review (Dec 2026): the simulation's chargedKwh stops at "full"
    // (about the room / inEff), so the sun after full has to count too.
    test('a sunny day as simulated: the sun after full counts', () {
      final spare = [
        for (var h = 9; h < 17; h++)
          for (final m in [0, 30])
            (atUtc: _at(h).add(Duration(minutes: m)), kw: 4.0, socKwh: 0.0),
      ];
      final a = gridChargeAdvice(
          day(charged: 9 / b.inEff, full: true, spare: spare),
          cheapFromUtc: from,
          cheapToUtc: to)!;
      expect(a.kind, GridChargeKind.notNeeded);
      // Little sun after full: still nothing.
      expect(
          gridChargeAdvice(
              day(charged: 9 / b.inEff, full: true, spare: spare.sublist(0, 7)),
              cheapFromUtc: from,
              cheapToUtc: to),
          isNull);
    });

    test('charging never pays: not even "no need"', () {
      expect(
          gridChargeAdvice(day(charged: 12, full: true),
              cheapFromUtc: from, cheapToUtc: to, worthIt: false),
          isNull);
    });

    // Review (Dec 2026): "not needed" only when it holds with the sun's
    // spread, a known start and no dear morning the battery cannot last.
    test('full only on the forecast, or an unknown start: nothing', () {
      expect(
          gridChargeAdvice(day(charged: 12, full: true),
              cheapFromUtc: from, cheapToUtc: to),
          isNull);
      expect(
          gridChargeAdvice(day(charged: 24, full: true),
              cheapFromUtc: from, cheapToUtc: to, morningNeedKwh: 1),
          isNull);
    });

    test('a grey day: a range of whole kWh, never above the room', () {
      final a =
          gridChargeAdvice(day(charged: 2), cheapFromUtc: from, cheapToUtc: to)!;
      expect(a.kind, GridChargeKind.charge);
      // Room 9 kWh; the sun 2 kWh ± 50 %: 9 − 3 = 6 to 9 − 1 = 8.
      expect((a.loKwh, a.hiKwh), (6, 8));
      expect(a.hiKwh, lessThanOrEqualTo(b.usableKwh));
      expect(a.loKwh, lessThan(a.hiKwh));
    });

    test('little room or no night: nothing', () {
      expect(
          gridChargeAdvice(day(charged: 1, start: 8.6),
              cheapFromUtc: from, cheapToUtc: to),
          isNull);
      expect(
          gridChargeAdvice(day(charged: 1), cheapFromUtc: to, cheapToUtc: to),
          isNull);
    });

    test('never "about 0 to 1 kWh"', () {
      // Need 1.5 kWh, no sun: both ends round to 1, the range would
      // start at 0.
      expect(
          gridChargeAdvice(day(charged: 0),
              cheapFromUtc: from, cheapToUtc: to, needKwh: 1.5),
          isNull);
      final a = gridChargeAdvice(day(charged: 0),
          cheapFromUtc: from, cheapToUtc: to, needKwh: 2.5)!;
      expect((a.loKwh, a.hiKwh), (1, 2));
    });

    // Review (Dec 2026): the room at the end of the cheap hours, after
    // what the house took from the battery since midnight.
    test('the house\'s use after midnight adds room', () {
      final a = gridChargeAdvice(day(charged: 2, start: 3),
          cheapFromUtc: from, cheapToUtc: to, blockDrawKwh: 1)!;
      // Room 9 − 3 + 1 = 7 kWh; the sun 2 kWh ± 50 %: 7 − 3 = 4 to
      // 7 − 1 = 6.
      expect((a.loKwh, a.hiKwh), (4, 6));
      // Never below empty.
      final e = gridChargeAdvice(day(charged: 2, start: 3),
          cheapFromUtc: from, cheapToUtc: to, blockDrawKwh: 5)!;
      expect((e.loKwh, e.hiKwh), (6, 8));
    });

    test('the power over the cheap hours caps it', () {
      final a = gridChargeAdvice(day(charged: 0),
          cheapFromUtc: _at(4), cheapToUtc: _at(6))!;
      // 3 kW × 2 h = 6 kWh.
      expect(a.hiKwh, 6);
    });

    test('every language says "without a link"', () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l);
        expect(t.accuNetLaden('23:00', '07:00', '3', '5'), contains('3'));
        expect(t.accuNetNiet, isNotEmpty);
      }
    });
  });

  group('A-18 B5 split efficiency', () {
    test('off: no loss in, the round trip out; on: half each way', () {
      expect(batteryInEff, 1.0);
      expect(batteryOutEff, kBatteryRoundTrip);
      batterySplitEfficiencyEnabled = true;
      expect(batteryInEff, closeTo(sqrt(kBatteryRoundTrip), 1e-12));
      expect(batteryInEff * batteryOutEff, closeTo(kBatteryRoundTrip, 1e-12));
    });

    test('on: the same sun stores less; the evening gives the same', () {
      const b = Battery(capacityKwh: 20, usablePct: 100, powerKw: 5);
      final (steps, ac) = _sunDay(peak: 2);
      final input = (
        day: _day,
        steps: steps,
        acKw: ac,
        plan: const DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: []),
        someoneHome: true,
        homeEvening: true,
      );
      final off = planHomeBattery(b, [input]).single!;
      // A getter: read it while the switch is still off.
      final offEvening = off.eveningKwh;
      batterySplitEfficiencyEnabled = true;
      final on = planHomeBattery(b, [input]).single!;
      expect(on.chargedKwh, closeTo(off.chargedKwh, 1e-9));
      expect(on.sunsetKwh, lessThan(off.sunsetKwh));
      expect(on.sunsetKwh,
          closeTo(off.sunsetKwh * sqrt(kBatteryRoundTrip), 1e-6));
      // In and out together still lose the round trip.
      expect(on.eveningKwh, closeTo(offEvening, 1e-6));
    });

    test('the feed-in limit sentence still works with it on', () {
      batterySplitEfficiencyEnabled = true;
      const b = Battery(capacityKwh: 5, usablePct: 100, powerKw: 5);
      final (steps, ac) = _sunDay(peak: 6);
      final input = (
        day: _day,
        steps: steps,
        acKw: ac,
        plan: const DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: []),
        someoneHome: true,
        homeEvening: true,
      );
      final d = planHomeBattery(b, [input]).single!;
      final advice = limitChargeStart(d, 3.0);
      expect(advice, isNotNull);
      expect(advice!.keptKwh, greaterThan(0));
    });
  });

  group('A-20 contract comparison with panels', () {
    test('without panels as before; with panels only with the switch', () {
      final none = _utrecht()..hasPanels = false;
      final roof = _utrecht();
      expect(compareKindFor(roof), CompareKind.onePrice);
      expect(showsContractCompare(none), isTrue);
      expect(showsContractCompare(roof), isFalse);
      contractCheckAllEnabled = true;
      expect(showsContractCompare(roof), isTrue);
    });
  });

  test('every language has the cluster\'s texts, with their values', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l);
      for (final s in [
        t.terugleverGrensUitlegPlan,
        t.eigenGrens,
        t.eigenGrensUitleg,
        t.klaarVoor,
        t.klaarVoorUitleg,
        t.klaarVoorGeen,
        t.vergelijkMetPanelen,
        t.eigenGrensDeAuto,
        t.eigenGrensDeBoiler,
        t.eigenGrensAuto('x'),
      ]) {
        expect(s.trim(), isNotEmpty, reason: '$l');
      }
      expect(t.eigenGrensNotitie('5,8 kW'), contains('5,8 kW'), reason: '$l');
      expect(t.eigenGrensTegelijk('W, X'), contains('W, X'), reason: '$l');
      final over = t.eigenGrensBoven('12:30', '7,4 kW', '5,8 kW');
      expect(over, allOf(contains('12:30'), contains('7,4 kW'),
          contains('5,8 kW')), reason: '$l');
      expect(t.klaarVoorKost('W', '18:00', '0,4 kWh'),
          allOf(contains('W'), contains('18:00'), contains('0,4 kWh')),
          reason: '$l');
      expect(t.klaarVoorPastNiet('W', '18:00'),
          allOf(contains('W'), contains('18:00')), reason: '$l');
      expect(t.accuNetLaden('23:00', '07:00', '3', '5'),
          allOf(contains('23:00'), contains('07:00'), contains('5')),
          reason: '$l');
      expect(t.accuNetPct('30', '50'),
          allOf(contains('30'), contains('50'), contains('%')),
          reason: '$l');
    }
  });
}
