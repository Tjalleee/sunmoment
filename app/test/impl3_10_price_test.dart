import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';

void main() {
  const f = AllInFormula(
      taxPerKwh: 0, markupPerKwh: 0, vatPercent: 0, currency: 'EUR');
  final start = DateTime.utc(2026, 11, 9, 13);
  final hour = PriceHour(
      startUtc: start,
      endUtc: start.add(const Duration(hours: 1)),
      mean: 2.5,
      rank: PriceRank.normal,
      steps: const [-40, 45, -40, 45]);

  test('a run is priced per quarter, not at the hour mean', () {
    final cost = allInRunCost('wasmachine',
        start.add(const Duration(minutes: 30)),
        const Duration(minutes: 15), 1, [hour], f);
    expect(cost, isNotNull);
    expect(cost!, lessThan(0));
    expect(priceStepAt(hour, start.add(const Duration(minutes: 50))), 45);
  });

  test('contract amounts above the screen limit are dropped', () {
    final c = Contract.fromJson({
      'kind': 'timeOfUse',
      'prices': {'peak': 2500, 'offPeak': 0.2},
      'price': 1e308,
      'currency': 'EUR',
    })!;
    expect(c.prices[Band.peak], isNull);
    expect(c.prices[Band.offPeak], 0.2);
    expect(c.price, isNull);
  });

  test('a contract keeps at most kMaxContractBlocks blocks', () {
    final c = Contract.fromJson({
      'kind': 'timeOfUse',
      'blocks': [
        for (var i = 0; i < 1000; i++) {'from': 1, 'to': 2}
      ],
    })!;
    expect(c.blocks.length, lessThanOrEqualTo(kMaxContractBlocks));
  });
}
