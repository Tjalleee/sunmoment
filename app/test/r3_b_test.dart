// Review 6, round 3, build agent R3-B: home battery, off-grid, balcony
// set and the assumptions (core). §1.38 car and boiler as loads in the
// battery's sum, §1.45 the honest line with a plug-in battery, §6.5 the
// moment the battery is full, §9.3 lead-acid above 80%, §9.4 the fixed
// use while away, §9.7 the balcony set's small surplus, §25.7 the detail
// fields.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r3_b_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/small_surplus.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

final _d = DateTime(2026, 6, 10);

/// One local day of hourly steps with [kw] from 10:00 to 16:00.
(List<WeatherStep>, List<double>) _steps(DateTime day, double kw,
    {int from = 10, int to = 16}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= from && h < to ? kw : 0);
  }
  return (steps, ac);
}

DateTime _at(int hour, [int minute = 0]) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, hour, minute));

/// A sunny day of [kw] (10:00-16:00) with the washing machine at
/// [washAt]:00.
BatteryDayInput _input(double kw,
    {int washAt = 11, bool anchored = false, QuietHours? quiet}) {
  final (steps, ac) = _steps(_d, kw);
  final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
  final run = PlannedRun(appliance: Appliance.washer, startUtc: _at(washAt));
  return (
    day: _d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(16),
      maxSurplusKw: kw,
      runs: [run],
      anchoredRun: anchored ? run : null,
      quiet: quiet,
      gain: SunGain(sun, _d, [Appliance.washer]),
    ),
    someoneHome: true, homeEvening: true,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
const _small = Battery(capacityKwh: 2, usablePct: 100, powerKw: 2.5);

BudgetInput _sunDay(int i, double kwh, {bool away = false}) {
  final d = DateTime(2026, 6, 10 + i);
  final (steps, _) = _steps(d, 0);
  return BudgetInput(
      d,
      steps,
      [
        for (var h = 0; h < 24; h++) h >= 10 && h < 16 ? kwh / 6 : 0.0,
      ],
      away: away);
}

double _kwhOf(Appliance a) => 0.65;

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('§1.38 car, boiler and battery do not get the same surplus', () {
    test('a load in the sun leaves less for the battery', () {
      // 1.6 kW for six hours: the battery (9 kWh usable) does not fill.
      final d = _input(1.6);
      final plain = simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(plain.fullAtUtc, isNull);
      // A long load of 0.8 kW from 13:00 to 16:00: 2.4 kWh of the sun.
      final load = BatteryLoad(fromUtc: _at(13), toUtc: _at(16), kw: 0.8);
      final withLoad = simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty, loads: [load]);
      expect(plain.loadsSunKwh, 0);
      expect(withLoad.loadsSunKwh, closeTo(2.4, 0.01));
      // Before: the battery was promised the same kWh as the car.
      expect(withLoad.chargedKwh, closeTo(plain.chargedKwh - 2.4, 0.05));
      expect(withLoad.eveningKwh, lessThan(plain.eveningKwh - 2));
    });

    test('the load of half a slot counts for half', () {
      final l = BatteryLoad(fromUtc: _at(12), toUtc: _at(13), kw: 2);
      expect(l.drawKw(_at(12), _at(12, 30)), 2);
      expect(l.drawKw(_at(12, 45), _at(13, 15)), 1);
      expect(l.drawKw(_at(13), _at(13, 30)), 0);
    });

    test('flexLoadsOn: the car in its advised window, the boiler in its block',
        () {
      final d = _input(4.0);
      final loads = flexLoadsOn(
          steps: d.steps,
          acKw: d.acKw,
          plan: d.plan,
          day: d.day,
          someoneHome: true,
          evPhases: 1,
          evMaxAmps: 16,
          clock: const BoilerClock(12, 14),
          boiler: boilerProfile(BoilerKind.electric));
      expect(loads, hasLength(2));
      final car = loads.first, boiler = loads.last;
      expect(car.kw, greaterThanOrEqualTo(kEvMinAmps * kEvKwPerAmpPhase));
      expect(car.toUtc.isAfter(car.fromUtc), isTrue);
      expect(boiler.fromUtc, _at(12));
      expect(boiler.toUtc, _at(14));
      // 2 kW for 2 hours in a block of 2 hours.
      expect(boiler.kw, closeTo(2.0, 1e-9));
      // No car, no boiler: nothing.
      expect(
          flexLoadsOn(
              steps: d.steps,
              acKw: d.acKw,
              plan: d.plan,
              day: d.day,
              someoneHome: true),
          isEmpty);
    });
  });

  // Review (Dec 2026): the battery's sum takes the car as its card does,
  // with the car's own lowest current.
  test('flexLoadsOn: the car with its own minimum current, as the card',
      () {
    final d = _input(4.0);
    final residual = residualAfterRuns(
        d.steps,
        surplusSeries(d.acKw,
            someoneHome: true, heatingKw: d.plan.heatingKw),
        d.plan);
    final card = evAdvice(
        steps: d.steps,
        residual: residual,
        verdict: d.plan.verdict,
        phases: 1,
        maxAmps: 16,
        minAmps: 13)!;
    final car = flexLoadsOn(
            steps: d.steps,
            acKw: d.acKw,
            plan: d.plan,
            day: d.day,
            someoneHome: true,
            evPhases: 1,
            evMaxAmps: 16,
            evMinAmps: 13)
        .single;
    expect(car.fromUtc, card.fromUtc);
    expect(car.toUtc, card.toUtc);
    expect(car.kw, closeTo(card.amps! * kEvKwPerAmpPhase, 1e-9));
    expect(card.amps, greaterThanOrEqualTo(13));
  });

  group('§6.5 the moment the battery is full', () {
    test('a small battery fills; a big one does not on a modest day', () {
      final small = simulateBatteryDay(_small, _input(3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(small.fullAtUtc, isNotNull);
      expect(small.fullAtUtc!.isAfter(_at(10)), isTrue);
      expect(small.fullAtUtc!.isBefore(_at(13)), isTrue);
      final big = simulateBatteryDay(_big, _input(1.2),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(big.fullAtUtc, isNull);
      expect(big.movedAfterFull, isFalse);
    });

    test('the runs move to after it is full when that saves more', () {
      // 0.9 kW from 10:00, 0.5 kW over after the house: the wash at
      // 10:00 heats on more than the sun gives while the battery is
      // still empty, so part comes from the grid. After the battery
      // (1.5 kWh) is full it comes from the battery, which the sun
      // fills again with what would have gone to the grid.
      // Tester readyBy/battery (30 Nov 2026): with the loss split
      // (kBatterySplitEfficiency) it takes 1.5 / 0.943 kWh of sun to fill,
      // so it is full at 14:30 and the moved wash would end after the
      // sun's window: it stays (the test below). The move itself on the
      // whole loss on the way out, as this case was made.
      batterySplitEfficiencyEnabled = false;
      addTearDown(() => batterySplitEfficiencyEnabled = kBatterySplitEfficiency);
      const b = Battery(capacityKwh: 1.5, usablePct: 100, powerKw: 2.5);
      final d = _input(0.9, washAt: 10);
      final stay = planHomeBattery(b, [d]).single!;
      final moved = planHomeBattery(b, [d], moveAfterFull: true).single!;
      expect(stay.movedAfterFull, isFalse);
      expect(stay.fullAtUtc, isNotNull);
      expect(moved.movedAfterFull, isTrue);
      final run = moved.gain!.input.plan.runs.single;
      expect(run.startUtc.isBefore(stay.fullAtUtc!), isFalse);
      expect(run.endUtc.isAfter(_at(16)), isFalse);
      // It saves more by the battery's own sum.
      final before =
          stay.gain!.savedKwh('wasmachine', d.plan.runs.single.startUtc);
      final after = moved.gain!.savedKwh('wasmachine', run.startUtc);
      expect(after, greaterThanOrEqualTo(before + kBatteryMoveMinKwh));
    });

    test('never into the hours the plan keeps free', () {
      batterySplitEfficiencyEnabled = false;
      addTearDown(() => batterySplitEfficiencyEnabled = kBatterySplitEfficiency);
      const b = Battery(capacityKwh: 1.5, usablePct: 100, powerKw: 2.5);
      final moved = planHomeBattery(b, [
        _input(0.9, washAt: 10, quiet: QuietHours(13, 16)),
      ], moveAfterFull: true)
          .single!;
      expect(moved.movedAfterFull, isFalse);
    });

    test('with the loss split it fills later; past the window it stays', () {
      batterySplitEfficiencyEnabled = true;
      addTearDown(() => batterySplitEfficiencyEnabled = kBatterySplitEfficiency);
      const b = Battery(capacityKwh: 1.5, usablePct: 100, powerKw: 2.5);
      final d = _input(0.9, washAt: 10);
      final stay = planHomeBattery(b, [d]).single!;
      final moved = planHomeBattery(b, [d], moveAfterFull: true).single!;
      expect(placeTime(stay.fullAtUtc!), DateTime(2026, 6, 10, 14, 30));
      expect(moved.movedAfterFull, isFalse);
      expect(moved.gain!.input.plan.runs.single.startUtc, _at(10));
    });

    test('a run tied to coming home never moves', () {
      const b = Battery(capacityKwh: 1.5, usablePct: 100, powerKw: 2.5);
      final d = _input(0.9, washAt: 10, anchored: true);
      final day = planHomeBattery(b, [d], moveAfterFull: true).single!;
      expect(day.movedAfterFull, isFalse);
    });

    test('a battery that does not fill moves nothing', () {
      final day =
          planHomeBattery(_big, [_input(1.2)], moveAfterFull: true).single!;
      expect(day.fullAtUtc, isNull);
      expect(day.movedAfterFull, isFalse);
    });
  });

  group('§25.7 detail fields: empty = the assumption', () {
    Settings s0() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

    test('empty: everything as before', () {
      final s = s0();
      expect(s.houseDeltaKw, 0);
      expect(s.batteryHouse.eveningKw, isNull);
      expect(s.toPvSystem().inverterLimitKw, isNull);
      final j = s.toJson();
      for (final k in [
        'inverterKw',
        'baseLoadW',
        'eveningLoadW',
        'boilerKw',
        'boilerHours'
      ]) {
        expect(j.containsKey(k), isFalse, reason: k);
      }
      expect(s.planContext().houseDeltaKw, 0);
    });

    test('the five fields are stored and read back; nonsense is dropped',
        () {
      final s = s0()
        ..inverterKw = 3.6
        ..baseLoadW = 350
        ..eveningLoadW = 600
        ..boiler = BoilerKind.electric
        ..boilerKw = 1.5
        ..boilerHours = 3;
      final back = Settings.fromJson(s.toJson());
      expect(back.inverterKw, 3.6);
      expect(back.baseLoadW, 350);
      expect(back.eveningLoadW, 600);
      expect(back.boilerKw, 1.5);
      expect(back.boilerHours, 3);
      final j = s.toJson()
        ..['inverterKw'] = 500
        ..['baseLoadW'] = -3
        ..['eveningLoadW'] = 'veel'
        ..['boilerKw'] = 0
        ..['boilerHours'] = 40;
      final bad = Settings.fromJson(j);
      expect(bad.inverterKw, isNull);
      expect(bad.baseLoadW, isNull);
      expect(bad.eveningLoadW, isNull);
      expect(bad.boilerKw, isNull);
      expect(bad.boilerHours, isNull);
    });

    test('the inverter caps the roof; a balcony set keeps its own limit',
        () {
      final s = s0()..panels = 12;
      final free = s.toPvSystem().ratedAcKw;
      s.inverterKw = 3.0;
      expect(free, greaterThan(3.0));
      expect(s.toPvSystem().ratedAcKw, 3.0);
      s.plugInSolar = true;
      expect(s.toPvSystem().inverterLimitKw, s.plugInCapWatts / 1000);
    });

    test('the base load counts in every surplus, not as a heat pump', () {
      final s = s0()..baseLoadW = 450;
      expect(s.houseDeltaKw, closeTo(0.2, 1e-9));
      final ctx = s.planContext();
      expect(ctx.houseDeltaKw, closeTo(0.2, 1e-9));
      expect(ctx.baseLoadKwFor(someoneHome: false), closeTo(0.45, 1e-9));
      expect(ctx.baseLoadKwFor(someoneHome: true),
          closeTo(houseLoadKw(someoneHome: true) + 0.2, 1e-9));
      final (steps, ac) = _steps(_d, 3.0);
      final plan = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: [Appliance.washer],
          someoneHome: true,
          heatingKw: ctx.heatingLoadKw,
          houseDeltaKw: ctx.houseDeltaKw);
      expect(plan.heatingKw, closeTo(0.2, 1e-9));
      // The screen's heat pump line stays silent.
      expect(plan.heatPumpKw, 0);
      expect(plan.heatingTookTheSun, isFalse);
      // A lower base load than the app's is possible too.
      final low = s0()..baseLoadW = 100;
      expect(low.planContext().baseLoadKwFor(someoneHome: false),
          closeTo(0.1, 1e-9));
    });

    test('the evening\'s use decides how long the battery lasts', () {
      final d = _input(3.0);
      BatteryDay day(BatteryHouse h) => simulateBatteryDay(_small, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty, house: h);
      final normal = day(BatteryHouse.none);
      final heavy = day(const BatteryHouse(eveningKw: 1.0));
      final light = day(const BatteryHouse(eveningKw: 0.1));
      expect(normal.emptyAtUtc, isNotNull);
      expect(heavy.emptyAtUtc!.isBefore(normal.emptyAtUtc!), isTrue);
      expect(
          light.untilMorning ||
              light.emptyAtUtc!.isAfter(normal.emptyAtUtc!),
          isTrue);
      expect(const BatteryHouse(eveningKw: 1.0).shownEveningKw, 1.0);
      expect(const BatteryHouse(deltaKw: 0.1).shownEveningKw,
          closeTo(0.5, 1e-9));
      expect(const BatteryHouse(deltaKw: 0.1).shownNightKw,
          closeTo(0.35, 1e-9));
    });

    test('the boiler\'s own numbers set its block and its need', () {
      expect(boilerProfile(BoilerKind.electric).kw, 2.0);
      final own = boilerProfile(BoilerKind.electric, kw: 1.2, hours: 3.5);
      expect(own.kw, 1.2);
      expect(own.duration, const Duration(hours: 3, minutes: 30));
      expect(boilerClockHours(BoilerKind.electric), 2);
      expect(boilerClockHours(BoilerKind.electric, profile: own), 4);
      expect(boilerProfile(BoilerKind.none, kw: 3).kw, 0);
      final s = s0()
        ..boiler = BoilerKind.heatPump
        ..boilerHours = 4;
      expect(s.boilerProfileNow.kw, 0.6);
      expect(s.boilerProfileNow.duration, const Duration(hours: 4));
    });
  });

  test('§1.45 a plug-in battery keeps the honest "te weinig zon"', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(honestSunPlan(s), isTrue);
    s.battery = BatteryKind.plug;
    // Before: false, so the balcony set with a plug-in battery lost it.
    expect(honestSunPlan(s), isTrue);
    s.battery = BatteryKind.home;
    expect(honestSunPlan(s), isFalse);
    s.battery = BatteryKind.both;
    expect(honestSunPlan(s), isFalse);
  });

  group('§9.3 lead-acid charges slowly above 80%', () {
    OffGridOutlook outlook(BatteryChem chem) {
      // 10 kWh, all of it usable so only the kind differs; read at 20%
      // just after midnight; 9 kWh of sun.
      final og = OffGrid(
              batteryKwh: 10, chem: chem, usablePct: 100, baseKwhPerDay: 0)
          .withLevel(20, placeToUtc(DateTime(2026, 6, 10, 0, 1)));
      return planOffGrid(og, [_sunDay(0, 9)], [DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: const [],
      )],
              nowUtc: placeToUtc(DateTime(2026, 6, 10, 0, 5)), kwhOf: _kwhOf)
          .outlook;
    }

    test('lithium fills; lead-acid does not on the same day', () {
      final li = outlook(BatteryChem.lithium).days.first;
      final pb = outlook(BatteryChem.leadAcid).days.first;
      expect(li.endKwh, closeTo(10, 0.01));
      // From 20% to 80% in a straight line (6 kWh: four hours of 1.5),
      // then at most 20% / 4 h = 0.5 kWh per hour for the two hours of
      // sun that are left: 9, not 10. Before: "± 100%".
      expect(pb.endKwh, closeTo(9.0, 0.01));
      // What it did not take was over.
      expect(pb.spillKwh, greaterThan(li.spillKwh));
    });
  });

  group('§9.4 the fixed use while away', () {
    test('a quarter by default, or the own number', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 2);
      expect(og.awayKwhPerDay, 0.5);
      expect(og.copyWith(awayBaseKwh: 0.2).awayKwhPerDay, 0.2);
      expect(
          og.copyWith(awayBaseKwh: 0.2).copyWith(clearAwayBase: true)
              .awayKwhPerDay,
          0.5);
      final back =
          OffGrid.fromJson(og.copyWith(awayBaseKwh: 0.3).toJson())!;
      expect(back.awayBaseKwh, 0.3);
      expect(og.toJson().containsKey('awayBaseKwh'), isFalse);
    });

    test('an away day takes less from the battery', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2.4)
          .withLevel(80, placeToUtc(DateTime(2026, 6, 10, 0, 1)));
      BudgetDay first(bool away) => planOffGrid(
              og,
              [_sunDay(0, 0, away: away)],
              [
                const DayPlan(
                    verdict: DayVerdict.weinigZon,
                    windowStartUtc: null,
                    windowEndUtc: null,
                    maxSurplusKw: 0,
                    runs: [])
              ],
              nowUtc: placeToUtc(DateTime(2026, 6, 10, 0, 5)),
              kwhOf: _kwhOf)
          .outlook
          .days
          .first;
      final home = first(false), away = first(true);
      expect(home.baseKwh, closeTo(2.4, 0.11));
      expect(away.baseKwh, closeTo(0.6, 0.05));
      expect(away.endKwh, greaterThan(home.endKwh + 1.5));
    });
  });

  group('§9.7 the balcony set\'s small surplus', () {
    test('the hours it gives more than the house uses, in whole 50 W', () {
      final (steps, _) = _steps(_d, 0);
      final surplus = [
        for (var h = 0; h < 24; h++)
          h >= 11 && h < 15 ? 0.53 : (h == 10 || h == 15 ? 0.2 : 0.0),
      ];
      final w = smallSurplusWindow(steps, surplus)!;
      expect(w.fromUtc, _at(11));
      expect(w.toUtc, _at(15));
      expect(w.watts, 500);
      // Today after 13:00: only what is still to come, from the next
      // half hour (group Q, round 4: never a start that is over).
      final later = smallSurplusWindow(steps, surplus, nowUtc: _at(13, 10))!;
      expect(later.fromUtc, _at(13, 30));
      expect(later.toUtc, _at(15));
    });

    test('nothing when it is too little or too short', () {
      final (steps, _) = _steps(_d, 0);
      expect(smallSurplusWindow(steps, List.filled(24, 0.0)), isNull);
      expect(
          smallSurplusWindow(
              steps, [for (var h = 0; h < 24; h++) h == 12 ? 0.08 : 0.0]),
          isNull);
      // One hour of sun, half of it gone.
      expect(
          smallSurplusWindow(
              steps, [for (var h = 0; h < 24; h++) h == 12 ? 0.6 : 0.0],
              nowUtc: _at(13)),
          isNull);
      expect(smallSurplusWindow(steps, const [1.0]), isNull);
    });
  });

  test('the new texts exist in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.accuRegel('6', tot: '02:00'),
        S.accuRegel('6', ochtend: true),
        S.accuRegel('6'),
        S.accuVolRond('13:00'),
        S.accuVangtAlles,
        S.accuNietVol('2'),
        S.accuAutoBoiler('3'),
        S.omvormerGrens,
        S.omvormerGrensUitleg,
        S.basisVerbruik,
        S.leegIsAanname('250 W'),
        S.avondVerbruik,
        S.boilerVermogen,
        S.ogWegVerbruik,
        S.balkonMoment('11:00', '15:00', '500 W'),
        S.aannamesTitel,
        S.aannameEigen,
        S.aannameZelf,
        S.aannameHuis('400 W', '250 W'),
        S.aannameOmvormer(null),
        S.aannameOmvormer('3,6'),
        S.aannameVerlies(14),
        S.aannameBoiler('2', '2 uur'),
        S.controleTitel,
        S.controleOpbrengst,
        S.controleNet,
        S.controleBesparing,
      ]) {
        expect(t.trim(), isNotEmpty, reason: '$l');
        expect(t.contains('null'), isFalse, reason: '$l: $t');
      }
      expect(S.accuRegel('6', tot: '02:00'), contains('02:00'));
      expect(S.accuRegel('6', ochtend: true), isNot(contains('02:00')));
      expect(S.aannameOmvormer('3,6'), contains('3,6'));
      expect(S.balkonMoment('11:00', '15:00', '500 W'), contains('15:00'));
    }
    useLanguage(AppLanguage.nl);
    expect(S.accuRegel('6', tot: '02:00'),
        allOf(startsWith('Je batterij: vanavond'), endsWith('kWh, genoeg tot ongeveer 02:00')));
  });
}
