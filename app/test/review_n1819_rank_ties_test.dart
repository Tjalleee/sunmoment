// Review-N1819 (review repo, 18 Dec 2026): when the cheap and the dear
// quarter meet at one price, the dearest hours are not called cheap.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';

DayPrices _day(List<double> prices) => DayPrices(
    zone: 'NL',
    day: '2027-05-01',
    startUtc: DateTime.utc(2027, 4, 30, 22),
    step: const Duration(hours: 1),
    prices: prices);

void main() {
  test('3 hours at 50, 21 at 100: the 3 are cheap, the rest normal', () {
    final hours =
        rankHours(_day([for (var h = 0; h < 24; h++) h < 3 ? 50.0 : 100.0]));
    expect(hours.where((h) => h.rank == PriceRank.cheap), hasLength(3));
    expect(hours.skip(3).every((h) => h.rank == PriceRank.normal), isTrue);
  });

  test('21 hours at 50, 3 at 100: the 3 are dear, the rest normal', () {
    final hours =
        rankHours(_day([for (var h = 0; h < 24; h++) h < 21 ? 50.0 : 100.0]));
    expect(hours.where((h) => h.rank == PriceRank.expensive), hasLength(3));
    expect(hours.take(21).every((h) => h.rank == PriceRank.normal), isTrue);
  });

  test('eight hours at one floor price are still all cheap (R12 #2)', () {
    final hours = rankHours(_day([
      for (var h = 0; h < 24; h++) h < 8 ? 20.0 : 60.0 + h,
    ]));
    expect(hours.take(8).every((h) => h.rank == PriceRank.cheap), isTrue);
    expect(hours.where((h) => h.rank == PriceRank.expensive), hasLength(6));
  });
}
