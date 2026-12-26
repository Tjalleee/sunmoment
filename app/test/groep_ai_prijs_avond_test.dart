// Hourly prices late in the evening: the plan for tomorrow does not vanish
// in today's last hours.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  final day = DateTime(2027, 10, 1);
  DateTime at(int h, [int m = 0]) => placeDateUtc(2027, 10, 1, h, m);
  List<PriceHour> hours(int from, double Function(int h) price) => [
        for (var h = from; h < from + 24; h++)
          PriceHour(
              startUtc: at(h),
              endUtc: at(h + 1),
              mean: price(h % 24),
              rank: PriceRank.normal)
      ];

  bool flat(DateTime now, double Function(int h) next) => priceDayFlat(
      hours(0, (h) => h < 20 ? 90 : 50.0 + 9 * (h - 20)),
      nextHours: hours(24, next),
      day: day,
      nextDaytime: true,
      fromUtc: now);

  test('the answer is the same from the evening until midnight', () {
    // Tomorrow is dearer than tonight and has a clear dip at midday.
    double dip(int h) => h >= 12 && h < 16 ? 84 : 110;
    for (var m = 0; m < 4 * 60; m += 5) {
      expect(flat(at(20, m), dip), isFalse, reason: '20:00 + $m min');
    }
  });

  test('prices that hardly differ still do not matter', () {
    expect(flat(at(23, 5), (h) => 77 + h % 3), isTrue);
    expect(
        priceDayFlat(hours(0, (h) => 50.0 + h % 3),
            nextHours: hours(24, (h) => 120 - h * 2),
            day: day,
            nextDaytime: true,
            fromUtc: at(9)),
        isTrue);
  });

  test('without tomorrow\'s prices: as before', () {
    expect(
        priceDayFlat(hours(0, (h) => 50.0 + h * 9),
            day: day, nextDaytime: true, fromUtc: at(23, 5)),
        isTrue);
  });
}
