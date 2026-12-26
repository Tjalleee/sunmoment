// What is set on the machine against the plan: a timer in steps of hours, and
// a dryer that waits for its laundry.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';

final _day = DateTime(2027, 6, 15);

DateTime _at(int h, [int m = 0]) =>
    placeDateUtc(_day.year, _day.month, _day.day, h, m);

/// A day with [surplus] kW above the base load from [from] o'clock on.
DayPlan _plan(int from, List<double> surplus, List<Appliance> apps,
    {double capacity = 4.2}) {
  final ac = List<double>.filled(24, 0);
  for (final (i, v) in surplus.indexed) {
    ac[from + i] = v + 0.4;
  }
  return buildDayPlan(
      steps: [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 10,
              windMs: 3)
      ],
      acKw: ac,
      appliances: apps,
      someoneHome: true,
      capacityKw: capacity,
      honest: true,
      afterSun: true);
}

DateTime _startOf(PlannedRun r, DateTime now) {
  final i = timerInstruction(r, now);
  return i.startNow
      ? now
      : readyAtUtc(r, i, now).subtract(r.appliance.programDuration);
}

void main() {
  // Also for the times below that are made before setUp runs.
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  const step3 = Duration(hours: 3);
  final startIn3 = Appliance.dishwasher
      .copyWith(timerKind: TimerKind.startIn, timerStep: step3);

  group('a timer in steps of three hours', () {
    PlannedRun run(Appliance a, {RunRoom? room}) =>
        PlannedRun(appliance: a, startUtc: _at(12), room: room);
    final room = (fromUtc: _at(10), untilUtc: _at(12, 30), notBeforeUtc: null);

    test('down when up would leave the good hours', () {
      final now = _at(7, 30); // +3 h = 10:30, +6 h = 13:30
      expect(_startOf(run(startIn3), now), _at(13, 30));
      expect(_startOf(run(startIn3, room: room), now), _at(10, 30));
    });

    test('up when down would leave them too, or up is as good', () {
      expect(_startOf(run(startIn3, room: room), _at(6, 30)), _at(12, 30));
      expect(_startOf(run(startIn3, room: room), _at(9, 30)), _at(12, 30));
      final wide = (fromUtc: _at(9), untilUtc: _at(15), notBeforeUtc: null);
      expect(_startOf(run(startIn3, room: wide), _at(7, 30)), _at(13, 30));
    });

    test('the lowest step is "now" when now is as good', () {
      final i = timerInstruction(run(startIn3, room: room), _at(10, 45));
      expect(i.startNow, isTrue);
    });

    test('"ready in" never below the length of the program', () {
      final readyIn = startIn3.copyWith(timerKind: TimerKind.readyIn);
      for (var m = 0; m < 6 * 60; m += 10) {
        final now = _at(6, m);
        final i = timerInstruction(run(readyIn, room: room), now);
        if (i.startNow) continue;
        expect(i.delay! >= readyIn.programDuration, isTrue, reason: '$now');
      }
    });

    test('the plan on the sun gives that room, its real start keeps the sun',
        () {
      final p = _plan(11, [2.5, 2.6, 2.5], [startIn3]);
      final r = p.runs.single;
      expect(r.room, isNotNull);
      final kept = p.savedKwhOf(r.appliance.id, r.startUtc);
      for (final t in [r.room!.fromUtc, r.room!.untilUtc]) {
        expect(p.savedKwhOf(r.appliance.id, t),
            greaterThanOrEqualTo(kept - kTooLittleSunKwh - 1e-9));
      }
    });
  });

  test('hourly prices: starts that cost the same are that room', () {
    // The lowest price from 13:00 on; from 10:00 to 13:00 it differs less
    // than counts as a difference. Dear before and after.
    double price(int h) => h >= 10 && h < 13
        ? 20 + kFlatDaySpread / 4
        : h >= 13 && h < 16
            ? 20
            : 120;
    var early = 0;
    for (var m = 0; m < 5 * 60; m += 10) {
      final now = _at(5, m);
      final c = priceAdvice(
          hours: [
            for (var h = 0; h < 24; h++)
              PriceHour(
                  startUtc: _at(h),
                  endUtc: _at(h + 1),
                  mean: price(h),
                  rank: h >= 10 && h < 16 ? PriceRank.cheap : PriceRank.normal)
          ],
          plan: _plan(12, const [], [startIn3]),
          appliances: [startIn3],
          day: _day,
          nowUtc: now,
          isToday: true,
          someoneHome: true).cheapest.single;
      double cost(DateTime t) => [
            for (var q = 0; q < startIn3.programDuration.inMinutes; q += 5)
              price(placeFields(t.add(Duration(minutes: q))).hour)
          ].fold(0.0, (a, b) => a + b);
      final up = _startOf(
          PlannedRun(appliance: startIn3, startUtc: c.startUtc), now);
      final real = _startOf(c.runOf(startIn3), now);
      expect(cost(real), lessThanOrEqualTo(cost(up) + 1e-9), reason: '$now');
      if (cost(real) < cost(up) - 1) early++;
    }
    expect(early, greaterThan(0));
  });

  test('the dryer never starts before the wash is done', () {
    // Done at 11:52, the dryer at 12:00.
    for (final kind in [
      TimerKind.startIn,
      TimerKind.readyIn,
      TimerKind.endTime
    ]) {
      for (final step in const [
        Duration(minutes: 30),
        Duration(hours: 1),
        step3
      ]) {
        final r = PlannedRun(
            appliance: Appliance.dryer.copyWith(timerKind: kind, timerStep: step),
            startUtc: _at(12),
            room: (
              fromUtc: _at(12),
              untilUtc: _at(12),
              notBeforeUtc: _at(11, 52)
            ));
        for (var m = 0; m < 6 * 60; m += 7) {
          final now = _at(6, m);
          expect(_startOf(r, now).isBefore(_at(11, 52)), isFalse,
              reason: '$kind $step $now');
        }
      }
    }
  });
}
