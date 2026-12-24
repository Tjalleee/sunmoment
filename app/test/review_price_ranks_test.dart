// Review (stroomprijzen): an hour below zero is always cheap, also when
// more than a quarter of the day is below zero.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';

void main() {
  test('every hour below zero is cheap, also past the cheapest quarter', () {
    final p = DayPrices(
        zone: 'DE',
        day: '2027-05-01',
        startUtc: DateTime.utc(2027, 4, 30, 22),
        step: const Duration(hours: 1),
        prices: [
          for (var h = 0; h < 24; h++)
            h >= 8 && h < 18 ? -10.0 - h : 80.0 + h
        ]);
    final hours = rankHours(p);
    expect(hours, hasLength(24));
    for (final h in hours) {
      if (h.negative) expect(h.rank, PriceRank.cheap);
    }
    expect(hours.where((h) => h.rank == PriceRank.cheap), hasLength(10));
  });

  test('a flat day below zero stays normal', () {
    final p = DayPrices(
        zone: 'DE',
        day: '2027-05-01',
        startUtc: DateTime.utc(2027, 4, 30, 22),
        step: const Duration(hours: 1),
        prices: List.filled(24, -3.0));
    expect(rankHours(p).every((h) => h.rank == PriceRank.normal), isTrue);
  });
}
