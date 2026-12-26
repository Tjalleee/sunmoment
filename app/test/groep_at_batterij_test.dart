// Runs "uit je batterij" keep the rules of every other run: someone home
// to start them, the wash before the dryer, no quiet hours at the timer's
// step; and a second good moment never heats together with another run.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart' show planRunKwh;

final _day = DateTime(2027, 6, 15);
DateTime _at(int h, [int m = 0]) =>
    placeDateUtc(_day.year, _day.month, _day.day, h, m);

final _steps = [
  for (var h = 0; h < 24; h++)
    WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2)
];

BatteryDay _battery(List<Appliance> skipped,
    {List<PlannedRun> runs = const [],
    DateTime? homeFromUtc,
    QuietHours? quiet}) {
  final BatteryDayInput d = (
    day: _day,
    steps: _steps,
    acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 15 ? 4.0 : 0.0],
    plan: DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(9),
        windowEndUtc: _at(15),
        maxSurplusKw: 3.6,
        runs: runs,
        skipped: {for (final a in skipped) a.id: SkipReason.noRoom}),
    someoneHome: true,
    homeEvening: true,
  );
  return simulateBatteryDay(
      const Battery(capacityKwh: 15, usablePct: 90, powerKw: 5), d,
      startKwh: 5,
      startFrom: BatteryStart.level,
      appliances: {for (final a in skipped) a.id: a},
      quiet: quiet,
      homeFromUtc: homeFromUtc);
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  final byHand = Appliance.washer.copyWith(timerKind: TimerKind.none);

  test('started by hand: only from the homecoming', () {
    expect(_battery([byHand]).runs.single.startUtc.isBefore(_at(17)), isTrue);
    expect(
        _battery([byHand], homeFromUtc: _at(17)).runs.single.startUtc, _at(17));
  });

  test('the dryer comes after the wash, also when it is listed first', () {
    final dryer = Appliance.dryer.copyWith(needsSomeoneHome: false);
    final r = {
      for (final x in _battery([dryer, Appliance.washer]).runs)
        x.appliance.id: x
    };
    expect(r.keys, containsAll([dryer.id, Appliance.washer.id]));
    final wash = r[Appliance.washer.id]!, dry = r[dryer.id]!;
    expect(dry.startUtc.isBefore(washerDoneAt(wash)), isFalse);
    expect(dry.room?.notBeforeUtc, washerDoneAt(wash));
  });

  test('no dryer for laundry that would lie wet for hours', () {
    final dryer = Appliance.dryer.copyWith(needsSomeoneHome: false);
    final early = PlannedRun(appliance: Appliance.washer, startUtc: _at(8));
    expect(washerDoneAt(early).add(kMaxWetLaundryWait).isBefore(_at(15)),
        isTrue);
    expect(_battery([dryer], runs: [early]).runs, isEmpty);
  });

  test('a coarse timer keeps out of the quiet hours too', () {
    final dish = Appliance.dishwasher.copyWith(
        timerKind: TimerKind.readyIn, timerStep: const Duration(hours: 3));
    final free = _battery([dish]).runs.single;
    // Quiet from just after the end: a later step would run into it.
    final end = placeFields(free.endUtc);
    final quiet = QuietHours(end.hour + 1, 7);
    expect(quiet.touches(free.startUtc, free.endUtc), isFalse);
    expect(_battery([dish], quiet: quiet).runs, isEmpty);
  });

  test('off-grid: no dryer on a day without a wash', () {
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(9),
        windowEndUtc: _at(17),
        maxSurplusKw: 4,
        runs: [
          PlannedRun(appliance: Appliance.washer, startUtc: _at(9)),
          PlannedRun(
              appliance: Appliance.dryer.copyWith(needsSomeoneHome: false),
              startUtc: _at(12)),
        ]);
    // The inverter carries the dryer, not the washing machine.
    final watt = ((Appliance.dryer.peakKw + Appliance.washer.peakKw) / 2 * 1000)
        .round();
    final og = OffGrid(batteryKwh: 20, baseKwhPerDay: 0.5, inverterW: watt);
    final r = planOffGrid(
        og,
        [
          BudgetInput(_day, _steps,
              [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 5.0 : 0.0])
        ],
        [plan],
        nowUtc: _at(6),
        kwhOf: planRunKwh);
    expect(Appliance.dryer.peakKw * 1000 + 25, lessThan(watt));
    expect(r.plans.single.runs, isEmpty);
    expect(r.plans.single.skipped['wasdroger'], SkipReason.inverter);
  });

  test('nobody can start the wash: no dryer either', () {
    DayPlan day(TimerKind washerTimer) => buildDayPlan(
        steps: _steps,
        acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 4.0 : 0.0],
        appliances: [
          Appliance.washer.copyWith(timerKind: washerTimer),
          Appliance.dryer.copyWith(
              timerKind: TimerKind.readyIn, needsSomeoneHome: false),
        ],
        someoneHome: false,
        capacityKw: 4);
    expect(day(TimerKind.readyIn).runs, hasLength(2));
    final none = day(TimerKind.none);
    expect(none.runs, isEmpty);
    expect(none.skipped['wasdroger'], SkipReason.notHome);
  });

  test('the second good moment does not heat together with another run', () {
    final plan = buildDayPlan(
        steps: _steps,
        acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 19 ? 8.0 : 0.0],
        appliances: [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
        someoneHome: true,
        capacityKw: 8,
        honest: true);
    expect(plan.runs, hasLength(3));
    var found = 0;
    for (final r in plan.runs) {
      final g = alsoGoodOnSun(plan, r, notBeforeUtc: _at(7));
      if (g == null) continue;
      found++;
      final o = PlannedRun(appliance: r.appliance, startUtc: g.startUtc);
      for (final x in plan.runs) {
        if (x.appliance.id == r.appliance.id) continue;
        expect(
            o.startUtc.isBefore(nextStartAfter(x)) &&
                x.startUtc.isBefore(nextStartAfter(o)),
            isFalse,
            reason: '${r.appliance.id} beside ${x.appliance.id}');
      }
    }
    expect(found, greaterThan(0));
  });
}
