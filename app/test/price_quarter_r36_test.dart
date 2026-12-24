// Review round 36 (prices): the all-in line of a price below zero per
// quarter of the price file, not per hour.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/why_text.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('a stretch of quarters inside an hour gets its all-in amount', () {
    final prices = <double>[
      for (var h = 0; h < 24; h++)
        for (var q = 0; q < 4; q++) h == 11 && (q == 1 || q == 2) ? -50 : 80,
    ];
    final hours = rankHours(DayPrices(
        zone: 'NL',
        day: '2026-11-03',
        startUtc: placeToUtc(DateTime(2026, 11, 3)),
        step: const Duration(minutes: 15),
        prices: prices));
    const f = AllInFormula(
        taxPerKwh: 0.02, markupPerKwh: 0, vatPercent: 0, currency: 'EUR');
    final from = placeToUtc(DateTime(2026, 11, 3, 11, 15));
    final to = placeToUtc(DateTime(2026, 11, 3, 11, 45));
    // −0.05 + 0.02 = −0.03: you get money.
    expect(PriceAdviceCard.negativeAllIn((fromUtc: from, toUtc: to), f, hours),
        S.prijsNegatiefGeldToe(perKwhText('EUR', 0.03)));
  });
}
