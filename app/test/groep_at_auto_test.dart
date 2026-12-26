// The own power limit: the car waits only for what really does not fit
// beside it, at the current of its advice.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/settings.dart';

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
List<double> _ac(double kw) =>
    [for (var h = 0; h < 24; h++) h >= 10 && h < 16 ? kw : 0.0];

DayPlan _plan(List<PlannedRun> runs) => DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: _at(10),
    windowEndUtc: _at(16),
    maxSurplusKw: 4,
    runs: runs);

final _wash = PlannedRun(appliance: Appliance.washer, startUtc: _at(12));

Settings _car(double limit, {int amps = 32}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..evPhases = 1
      ..evMaxAmps = amps
      ..powerLimitKw = limit;

FlexAdvice? _ev(Settings s, DayPlan plan, List<double> ac,
    {bool limited = true}) {
  final residual =
      residualAfterRuns(_steps, surplusSeries(ac, someoneHome: true), plan);
  return evAdvice(
      steps: _steps,
      residual: residual,
      verdict: plan.verdict,
      phases: 1,
      maxAmps: s.evMaxAmps,
      room: limited
          ? carRoomFor(s, plan, _day, steps: _steps, acKw: ac)
          : const []);
}

void main() {
  late bool own, oneHouse;
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    own = ownPowerLimitEnabled;
    oneHouse = oneHousePlanEnabled;
    ownPowerLimitEnabled = true;
    oneHousePlanEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    ownPowerLimitEnabled = own;
    oneHousePlanEnabled = oneHouse;
  });

  test('the advised current fits beside the wash: no waiting', () {
    final s = _car(4), plan = _plan([_wash]), ac = _ac(5);
    // At the car's highest current (32 A) it would have to wait.
    expect(carBusyFor(s, plan, _day, steps: _steps, acKw: ac), isNotEmpty);
    final free = _ev(s, plan, ac, limited: false)!;
    final ev = _ev(s, plan, ac)!;
    expect((ev.fromUtc, ev.toUtc, ev.amps),
        (free.fromUtc, free.toUtc, free.amps));
  });

  test('what does not fit still waits', () {
    final s = _car(3), plan = _plan([_wash]), ac = _ac(5);
    final room = carRoomFor(s, plan, _day,
        steps: _steps, acKw: [for (final _ in ac) 0.0]);
    final ev = evAdvice(
        steps: _steps,
        residual: surplusSeries(ac, someoneHome: true),
        verdict: plan.verdict,
        phases: 1,
        maxAmps: 32,
        room: room)!;
    final heats = _at(12).add(Appliance.washer.peakDuration);
    expect(ev.fromUtc.isBefore(heats) && ev.toUtc.isAfter(_at(12)), isFalse);
  });

  test('loads that overlap count together, the first car too', () {
    final plan = _plan([_wash]);
    double least(List<CarRoom> r) =>
        r.map((x) => x.kw).reduce((a, b) => a < b ? a : b);
    final run = carRoom(plan, limitKw: 8, baseKw: 0.4);
    final both = carRoom(plan,
        limitKw: 8,
        baseKw: 0.4,
        boiler: (fromUtc: _at(11), toUtc: _at(15)),
        boilerKw: 2);
    expect(least(both), closeTo(least(run) - 2, 1e-9));
    final second = carRoom(plan,
        limitKw: 8,
        baseKw: 0.4,
        other: (fromUtc: _at(11), toUtc: _at(15)),
        otherKw: 3);
    expect(least(second), closeTo(least(run) - 3, 1e-9));
  });

  group('charging on the price beside the appliances', () {
    final runs = [
      CheapRun(const ['wasmachine'], _at(1), _at(3))
    ];
    test('they fit together under the own limit: nothing to wait for', () {
      expect(runsBesideCar(_car(17, amps: 16), runs, _day), isEmpty);
    });
    test('too much together, or no limit known: wait for them', () {
      expect(runsBesideCar(_car(5, amps: 16), runs, _day), runs);
      expect(
          runsBesideCar(_car(17, amps: 16)..powerLimitKw = null, runs, _day),
          runs);
    });
    test('a capacity tariff: every peak counts', () {
      final s = _car(17, amps: 16)
        ..country = Country.be
        ..placeRegion = Region.flanders;
      expect(s.hasPeakCharge, isTrue);
      expect(runsBesideCar(s, runs, _day), runs);
    });
  });
}
