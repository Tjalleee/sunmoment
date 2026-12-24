// Review-N1811, Review-N1816, Review-N1817, Review-N1818 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/day_prices.dart';

void main() {
  test('N1816-N1818: HourBlock bounds from a file', () {
    expect(HourBlock.fromJson({'from': 0, 'to': 1440}), const HourBlock(0, 1440));
    expect(HourBlock.fromJson({'from': 1380, 'to': 420}),
        const HourBlock(1380, 420));
    expect(HourBlock.fromJson({'from': -1, 'to': 60}), isNull);
    expect(HourBlock.fromJson({'from': 1440, 'to': 60}), isNull);
    expect(HourBlock.fromJson({'from': 0, 'to': 1441}), isNull);
    expect(HourBlock.fromJson({'from': 600, 'to': 600}), isNull);
    expect(HourBlock.fromJson({'from': 60.0, 'to': 120}), isNull);
  });

  test('N1816: the start counts, the end does not, also over midnight', () {
    const night = HourBlock(1380, 420);
    expect(night.contains(1380), isTrue);
    expect(night.contains(1379), isFalse);
    expect(night.contains(419), isTrue);
    expect(night.contains(420), isFalse);
    expect(const HourBlock(0, 1440).contains(1439), isTrue);
  });

  test('N1811: a day without prices gives no ranked hours', () {
    final p = DayPrices(
        zone: 'DE',
        day: '2026-11-01',
        startUtc: DateTime.utc(2026, 10, 31, 23),
        step: const Duration(minutes: 15),
        prices: const []);
    expect(rankHours(p), isEmpty);
  });
}