// "Ook goed" on the price weighs a run as the plan does, and a coarse
// timer never puts two machines at the same moment without need.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';

final _day = DateTime(2027, 4, 10);
DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 4, 10, h, m);

List<PriceHour> _prices(double Function(int h) price,
        {PriceRank Function(int h)? rank}) =>
    [
      for (var h = 0; h < 24; h++)
        PriceHour(
            startUtc: _at(h),
            endUtc: _at(h + 1),
            mean: price(h),
            rank: rank?.call(h) ?? PriceRank.cheap)
    ];

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);

  test('not in the sun when feeding in pays more than the price', () {
    final hours = _prices((_) => 100);
    bool sun(DateTime u) => !u.isBefore(_at(7)) && u.isBefore(_at(19));
    DateTime? good({bool Function(DateTime)? cost}) => alsoGoodOnPrice(
            hours, washer, _at(19),
            notBeforeUtc: _at(15), sunCost: cost)
        ?.startUtc;
    expect(good(), isNotNull);
    expect(good()!.isBefore(_at(19)), isTrue);
    expect(good(cost: sun)?.isBefore(_at(19)) ?? false, isFalse);
  });

  test('a dear heating hour is not hidden in the mean', () {
    // At 14:00 the water heats in an hour that is dearer than the margin;
    // the mean of the whole run stays below it.
    const over = kFlatDaySpread * 1.4;
    final hours = _prices((h) => h == 14 ? 100 + over : 100,
        rank: (h) => h == 8 || h == 9 || h == 14 || h == 15
            ? PriceRank.cheap
            : PriceRank.normal);
    expect(alsoGoodOnPrice(hours, washer, _at(8), notBeforeUtc: _at(8)), isNull);
  });

  test('never where a timer step reaches a dear hour', () {
    final hours = _prices((_) => 100,
        rank: (h) => switch (h) {
              8 || 9 || 13 || 14 || 15 => PriceRank.cheap,
              16 => PriceRank.expensive,
              _ => PriceRank.normal,
            });
    final timer = Appliance.washer.copyWith(
        timerKind: TimerKind.readyIn, timerStep: const Duration(hours: 3));
    expect(alsoGoodOnPrice(hours, timer, _at(8), notBeforeUtc: _at(8)), isNull);
    // By hand the same moment is fine.
    expect(alsoGoodOnPrice(hours, washer, _at(8), notBeforeUtc: _at(8)),
        isNotNull);
  });

  test('steps of three hours: still not at the same moment', () {
    // Five hours that are not dear: with the timer's step there is no room
    // for both, by the planned starts there is.
    final hours = _prices((h) => h >= 10 && h < 15 ? 50 : 200,
        rank: (h) =>
            h >= 10 && h < 15 ? PriceRank.cheap : PriceRank.expensive);
    final coarse = [
      for (final a in [Appliance.washer, Appliance.dishwasher])
        a.copyWith(
            timerKind: TimerKind.startIn, timerStep: const Duration(hours: 3)),
    ];
    final plan = priceAdvice(
        hours: hours,
        plan: const DayPlan(
            verdict: DayVerdict.weinigZon,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: []),
        appliances: coarse,
        day: _day,
        nowUtc: _at(7),
        isToday: true,
        someoneHome: true,
        timers: false);
    final by = {
      for (final r in plan.cheapest)
        for (final id in r.applianceIds) id: r.startUtc
    };
    expect(by, hasLength(2));
    final first = coarse.firstWhere((a) =>
        by[a.id] == by.values.reduce((a, b) => a.isBefore(b) ? a : b));
    final second = by.values.reduce((a, b) => a.isAfter(b) ? a : b);
    expect(second.isBefore(by[first.id]!.add(first.peakDuration)), isFalse);
  });
}
