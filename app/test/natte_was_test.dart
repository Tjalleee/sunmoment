// Product decision of 27 November 2026 (internal notes): wet laundry
// waits at most [kMaxWetLaundryWait] between the washing machine's end
// and the dryer's start.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';

DayPrices _day(List<double> means, String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

final _dryer = Appliance.dryer.copyWith(timerKind: TimerKind.none);

PriceAdvice _advice(List<double> today, List<double> tomorrow, DateTime now,
        {Map<String, DateTime?> started = const {}}) =>
    priceAdvice(
        hours: rankHours(_day(today, '2026-11-27')),
        nextHours: rankHours(_day(tomorrow, '2026-11-28')),
        nextDaytime: true,
        nextDayHome: true,
        plan: _grey,
        appliances: [Appliance.washer, _dryer],
        day: DateTime(2026, 11, 27),
        nowUtc: placeToUtc(now),
        isToday: true,
        someoneHome: true,
        homecomingHour: null,
        started: started,
        timers: false);

DateTime _start(PriceAdvice a, String id) =>
    a.cheapest.firstWhere((r) => r.applianceIds.contains(id)).startUtc;

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
  });
  tearDown(() => usePlaceZone(null));

  // Cheap in the night and tomorrow late morning, dear in between.
  List<double> today() =>
      [for (var h = 0; h < 24; h++) h < 6 ? 20.0 : h < 22 ? 150.0 : 120.0];
  List<double> tomorrow() => [
        for (var h = 0; h < 24; h++)
          h < 6
              ? 20.0
              : h < 10
                  ? 120.0
                  : h < 14
                      ? 25.0
                      : 150.0
      ];

  test('no wash tonight with the dryer tomorrow at 11:00', () {
    final a = _advice(today(), tomorrow(), DateTime(2026, 11, 27, 18));
    final w = _start(a, Appliance.washer.id);
    final d = _start(a, _dryer.id);
    final done =
        washerDoneAt(PlannedRun(appliance: Appliance.washer, startUtc: w));
    expect(d.isBefore(done), isFalse);
    expect(d.difference(done), lessThanOrEqualTo(kMaxWetLaundryWait),
        reason: 'washer ${placeTime(w)}, dryer ${placeTime(d)}');
    expect(placeTime(d).day, 28);
  });

  test('the wait is at most three hours, by a later washer end', () {
    // The night is cheapest, the morning fair, the rest dear: the washer
    // ends late in the night, close to the dryer's first start (07:00),
    // not at 02:00.
    final flatDay = [
      for (var h = 0; h < 24; h++) h < 6 ? 20.0 : h < 10 ? 80.0 : 150.0
    ];
    final a = _advice(flatDay, flatDay, DateTime(2026, 11, 27, 18));
    final w = _start(a, Appliance.washer.id);
    final d = _start(a, _dryer.id);
    final done =
        washerDoneAt(PlannedRun(appliance: Appliance.washer, startUtc: w));
    expect(d.difference(done), lessThanOrEqualTo(kMaxWetLaundryWait),
        reason: 'washer ${placeTime(w)}, dryer ${placeTime(d)}');
    expect(placeTime(done).hour, greaterThanOrEqualTo(4));
  });

  test('a started wash: the dryer at the first moment, even when dearer', () {
    // The wash runs from 15:00 (done about 17:00); the evening is dear,
    // tomorrow's midday cheap: the dryer still goes this evening.
    final dear = [for (var h = 0; h < 24; h++) h < 17 ? 60.0 : 300.0];
    final a = _advice(dear, tomorrow(), DateTime(2026, 11, 27, 15, 30),
        started: {Appliance.washer.id: placeToUtc(DateTime(2026, 11, 27, 15))});
    final d = placeTime(_start(a, _dryer.id));
    expect(d.day, 27);
    expect(d.hour, 17);
  });
}
