// Update 4 (u4plan): planner, timers, appliances, car, home battery,
// boiler and off-grid findings of the 50-researcher audit (#13-#18).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_shape.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

final _d = DateTime(2026, 6, 10);

DateTime _at(int hour, [int minute = 0]) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, hour, minute));

/// One local day of hourly steps with [kw] from [from] to [to].
(List<WeatherStep>, List<double>) _steps(double kw,
    {int from = 10, int to = 16}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(_d.year, _d.month, _d.day, h)),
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

BatteryDayInput _input(double kw, {int from = 10, int to = 16}) {
  final (steps, ac) = _steps(kw, from: from, to: to);
  final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
  return (
    day: _d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: kw > 0 ? DayVerdict.zonnig : DayVerdict.weinigZon,
      windowStartUtc: kw > 0 ? _at(from) : null,
      windowEndUtc: kw > 0 ? _at(to) : null,
      maxSurplusKw: kw,
      runs: const [],
      gain: SunGain(sun, _d, const []),
    ),
    someoneHome: true, homeEvening: true,
  );
}

Future<DayPlan> _sunPlan(Settings s) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 6, 15),
          cloudFactorPerDay: const [1.0])
      .forecast(latitude: s.lat, longitude: s.lon, days: 1);
  final sys = s.toPvSystem();
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(sys, steps, s.lat, s.lon),
    appliances: s.toAppliances(),
    someoneHome: s.someoneHome,
    capacityKw: sys.ratedAcKw,
  );
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('#13 timers', () {
    final endTimer = Appliance.washer.copyWith(
        timerKind: TimerKind.endTime,
        programDuration: const Duration(minutes: 112),
        maxTimerAhead: const Duration(hours: 24));

    test('an end time is a half hour, never to the minute', () {
      final now = _at(7);
      // 10:00 + 112 min = 11:52 -> 12:00.
      final i = timerInstruction(
          PlannedRun(appliance: endTimer, startUtc: _at(10)), now);
      expect(i.atUtc, _at(12));
      expect(readyAtUtc(
              PlannedRun(appliance: endTimer, startUtc: _at(10)), i, now),
          _at(12));
      // 10:00 + 105 min = 11:45: a tie goes later (P055-4, 30 Nov 2026),
      // so the run never starts before its planned start.
      final short = endTimer.copyWith(
          programDuration: const Duration(minutes: 105));
      expect(
          timerInstruction(
                  PlannedRun(appliance: short, startUtc: _at(10)), now)
              .atUtc,
          _at(12));
      // 10:00 + 100 min = 11:40: the nearest half hour is 11:30.
      final shorter = endTimer.copyWith(
          programDuration: const Duration(minutes: 100));
      expect(
          timerInstruction(
                  PlannedRun(appliance: shorter, startUtc: _at(10)), now)
              .atUtc,
          _at(11, 30));
      // Never earlier than the program can still make (late branch).
      final late = timerInstruction(
          PlannedRun(appliance: short, startUtc: _at(10)), _at(10, 20));
      expect(late.atUtc, _at(12, 30));
    });

    test('the timer card on Today does not confirm the reach', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..timersConfirmed = true
        ..timerReachConfirmed = false;
      expect(timerReachAssumed(s, 'wasmachine'), isTrue);
      // An own appliance's reach is asked on its own screen.
      expect(timerReachAssumed(s, 'eigen_1'), isFalse);
      s.timerReachConfirmed = true;
      expect(timerReachAssumed(s, 'wasmachine'), isFalse);
      s.timersConfirmed = false;
      expect(timerReachAssumed(s, 'eigen_1'), isTrue);
      // Stored: kept; missing (an existing user): as before.
      final back = Settings.fromJson(
          (Settings(placeName: 'U', lat: 52.1, lon: 5.1)
                ..timerReachConfirmed = false)
              .toJson());
      expect(back.timerReachConfirmed, isFalse);
      expect(
          Settings.fromJson({'placeName': 'U', 'lat': 52.1, 'lon': 5.1})
              .timerReachConfirmed,
          isTrue);
    });

    test('the reminder of a "klaar over" timer gives the ready time', () {
      final washer = Appliance.washer.copyWith(
          timerKind: TimerKind.readyIn,
          maxTimerAhead: const Duration(hours: 3));
      final run = PlannedRun(appliance: washer, startUtc: _at(16));
      final from = timerInstruction(run, _at(9)).settableFromUtc!;
      final body = TimerReminderButton.textFor(run, from).body;
      // P054-2: the ready time of the setting it gives ("3 uur" from
      // 15:00), not the planned end (17:50): the card says the same then.
      expect(body, contains(S.klaarRondZin('18:00')));
      expect(body, isNot(contains('Start rond')));
    });

    test('the reminder gives the ready time of the setting it names (P054-2)',
        () {
      // A 2-hour program planned 15:45-17:45 on a "klaar over" timer in
      // whole hours that reaches 3 hours: from 15:00 it can be set, and
      // then it says 3 hours, so the run is ready around 18:00, not 17:45.
      final washer = Appliance.washer.copyWith(
          timerKind: TimerKind.readyIn,
          timerStep: const Duration(hours: 1),
          programDuration: const Duration(hours: 2),
          maxTimerAhead: const Duration(hours: 3));
      final run = PlannedRun(appliance: washer, startUtc: _at(15, 45));
      final from = timerInstruction(run, _at(9)).settableFromUtc!;
      expect(clockAt(from), '15:00');
      final body = TimerReminderButton.textFor(run, from).body;
      expect(body, contains(S.zetTimerOp(S.uren(const Duration(hours: 3)))));
      expect(body, contains(S.klaarRondZin('18:00')));
    });
  });

  group('#14 own appliances', () {
    test('an own run spreads its kWh over the run, not the start quarter',
        () {
      final start = DateTime.utc(2026, 6, 10, 8);
      final pieces = runPieces('eigen_1', start, const Duration(hours: 8));
      expect(pieces.length, 32);
      expect(pieces.fold(0.0, (a, p) => a + p.share), closeTo(1, 1e-9));
      // Hour 0 at 0, the rest at 200: the mean, not the first price.
      final p = runPrice('eigen_1', start, const Duration(hours: 8),
          (u) => u.isBefore(start.add(const Duration(hours: 1))) ? 0 : 200);
      expect(p, closeTo(175, 1e-6));
    });

    test('two small steady loads both fit in a big sunny window', () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..applianceIds = {}
        ..customAppliances = const [
          CustomAppliance(
              id: 'eigen_1', name: 'E-bike', watt: 150, minutes: 270),
          CustomAppliance(
              id: 'eigen_2', name: 'Droger', watt: 250, minutes: 360),
        ];
      final p = await _sunPlan(s);
      expect(p.runs.map((r) => r.appliance.id).toSet(),
          {'eigen_1', 'eigen_2'});
    });
  });

  group('#15 car', () {
    test('a self-regulating charger counts as a load, without a line', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..evSelf = true
        ..evPhases = 0;
      expect(s.evLoadPhases, 1);
      expect(s.evLoadAmps, kEvMinAmps);
      s
        ..evSelf = false
        ..evPhases = 3
        ..evMaxAmps = 16;
      expect(s.evLoadPhases, 3);
      expect(s.evLoadAmps, 16);
      final d = _input(4.0);
      final loads = flexLoadsOn(
          steps: d.steps,
          acKw: d.acKw,
          plan: d.plan,
          day: d.day,
          someoneHome: true,
          evPhases: 1,
          evMaxAmps: kEvMinAmps);
      expect(loads.single.car, isTrue);
    });
  });

  group('#16 home battery', () {
    test('a slow battery sends sun to the grid while not full', () {
      const slow = Battery(capacityKwh: 5, usablePct: 90, powerKw: 1.2);
      final d = _input(5.0, from: 10, to: 13);
      final day = simulateBatteryDay(slow, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.fullAtUtc, isNull);
      expect(day.exportsFromUtc, _at(10));
      final plan = d.plan.withBattery(day);
      expect(BatteryPlanLine.timingText(plan), S.accuTeTraag('10:00'));
      expect(BatteryPlanLine.timingText(plan), isNot(S.accuVangtAlles));
    });

    test('P004-1: not on the power the app assumed', () {
      const assumed = Battery(
          capacityKwh: 5, usablePct: 90, powerKw: 1.2, powerAssumed: true);
      final d = _input(5.0, from: 10, to: 13);
      final day = simulateBatteryDay(assumed, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.exportsFromUtc, isNull);
      expect(BatteryPlanLine.timingText(d.plan.withBattery(day)),
          isNot(S.accuTeTraag('10:00')));
      // Fixer 38 (review 104): nor "vangt alles" on that guessed power.
      expect(BatteryPlanLine.timingText(d.plan.withBattery(day)),
          isNot(S.accuVangtAlles));
      // The settings: the default 2.5 kW is an assumption, a typed one not.
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          battery: BatteryKind.home,
          homeBatteryKwh: 10);
      expect(s.homeBatterySpec!.powerAssumed, isTrue);
      s.homeBatteryKw = 5;
      expect(s.homeBatterySpec!.powerAssumed, isFalse);
    });

    test('a battery that keeps up says nothing of the kind', () {
      const big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
      final day = simulateBatteryDay(big, _input(1.6),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.exportsFromUtc, isNull);
    });

    test('a dark day: a morning reading is not the evening', () {
      const b = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
      final day = simulateBatteryDay(b, _input(0),
          startKwh: 9,
          startFrom: BatteryStart.level,
          level: (kwh: 9.0, atUtc: _at(8)));
      expect(day.eveningFromUtc, _at(kBatteryDarkEveningHour));
      // The day's use until 17:00 is gone from the evening's figure.
      expect(day.eveningStoredKwh, lessThan(9 - 3));
    });

    test('a dark day with light until 15:00 starts its evening then', () {
      const b = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
      final i = _input(0);
      final steps = [
        for (final w in i.steps)
          WeatherStep(
              startUtc: w.startUtc,
              duration: w.duration,
              ghi: w.startUtc.isBefore(_at(9)) || !w.startUtc.isBefore(_at(15))
                  ? 0
                  : 40,
              dni: 0,
              dhi: 40,
              temperatureC: 15,
              windMs: 2),
      ];
      final day = simulateBatteryDay(
          b,
          (day: i.day, steps: steps, acKw: i.acKw, plan: i.plan,
              someoneHome: true, homeEvening: true),
          startKwh: 9,
          startFrom: BatteryStart.level,
          level: (kwh: 9.0, atUtc: _at(8)));
      expect(day.eveningFromUtc, _at(15));
    });

    test('the explanation names only the car or the boiler', () {
      expect(S.accuAutoBoiler('3', car: true, boiler: false),
          startsWith('Je auto neemt'));
      expect(S.accuAutoBoiler('3', car: false, boiler: true),
          startsWith('Je boiler neemt'));
      expect(S.accuAutoBoiler('3'), startsWith('Je auto en boiler'));
      const b = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);
      final d = _input(1.6);
      final day = simulateBatteryDay(b, d,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          loads: [
            BatteryLoad(fromUtc: _at(12), toUtc: _at(14), kw: 0.5, car: true)
          ]);
      expect(day.loadsSunCarKwh, closeTo(day.loadsSunKwh, 1e-9));
      expect(day.loadsSunKwh, greaterThan(0.5));
    });
  });

  group('#17 heat pump', () {
    test('the heat-pump line never says 0,0 kW', () {
      expect(kHeatPumpNoticeKw, greaterThanOrEqualTo(0.05));
      expect(S.decimal(kHeatPumpNoticeKw + 0.001, digits: 1), '0,1');
    });
  });

  group('#18 off-grid', () {
    BudgetDay tight(DateTime day) => BudgetDay(
        day: day,
        pvKwh: 0.5,
        baseKwh: 3,
        loadKwh: 0,
        startKwh: 2,
        endKwh: 0.5,
        minKwh: 0.5,
        spillKwh: 0,
        shortKwh: 0,
        spareKwh: 0,
        tight: true);

    test('the evening warning has no exact % from a guessed level', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 3.5);
      final day = DateTime(2027, 12, 16);
      final known = OffGridOutlook(og, [tight(day)],
          nowKwh: 5, estimated: false);
      final guessed = OffGridOutlook(og, [tight(day)],
          nowKwh: 5, estimated: true);
      expect(buildOffGridWarning(known, tight(day))!.body, contains('%'));
      expect(buildOffGridWarning(guessed, tight(day))!.body,
          S.ogMeldingSchatting);
    });

    test('batch 23: an empty battery at a known hour gives that hour', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 3.5);
      final day = DateTime(2027, 12, 16);
      final empty = BudgetDay(
          day: day,
          pvKwh: 0.5,
          baseKwh: 3,
          loadKwh: 0,
          startKwh: 1,
          endKwh: 0,
          minKwh: 0,
          spillKwh: 0,
          shortKwh: 1,
          spareKwh: 0,
          tight: true,
          emptyHour: 7);
      final known =
          OffGridOutlook(og, [empty], nowKwh: 5, estimated: false);
      expect(buildOffGridWarning(known, empty)!.body,
          S.ogMeldingLeegOm('07:00'));
    });

    test('no "de was" without a laundry machine', () {
      expect(S.ogOverApparaten('2', isToday: true), isNot(contains('was')));
      expect(S.ogKrapMorgen(washToday: false), isNot(contains('was')));
    });

    test('every language has the new texts', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.accuTeTraag('10:00'), contains('10:00'), reason: l.name);
        expect(s.ogOverApparaten('2,5', isToday: false), contains('2,5'),
            reason: l.name);
        for (final t in [
          s.warmtepompBoilerSeizoen,
          s.warmtepompBoilerVoet,
          s.ogMeldingSchatting,
          s.accuAutoBoiler('3', car: true, boiler: false),
          s.accuAutoBoiler('3', car: false, boiler: true),
        ]) {
          expect(t.trim(), isNotEmpty, reason: l.name);
        }
        expect(s.accuAutoBoiler('3', car: true, boiler: false),
            isNot(s.accuAutoBoiler('3', car: false, boiler: true)),
            reason: l.name);
      }
    });
  });
}
