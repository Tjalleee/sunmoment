// Group AO (round 7): prices, tariffs and the money the app shows.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart' show priceAlertFor;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart' show Contract, ContractKind;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_quality.dart';
import 'package:sunmoment/data/german_proxy.dart';
import 'package:sunmoment/data/price_history.dart';
import 'package:sunmoment/data/savings.dart';

DayPrices _day(String zone, String day, double price,
        {bool estimate = false}) =>
    DayPrices(
        zone: zone,
        day: day,
        startUtc: DateTime.parse('${day}T00:00:00Z'),
        step: const Duration(hours: 1),
        prices: List.filled(24, price),
        estimate: estimate);

void main() {
  group('AO3 price history per source', () {
    test('an estimate is kept under the key it is asked by', () async {
      final h = PriceHistory.memory();
      for (var d = 1; d <= 20; d++) {
        final day = '2026-11-${d.toString().padLeft(2, '0')}';
        await h.note(_day('NL', day, 80, estimate: true));
      }
      expect(await h.usualMean(PriceZone.nlEstimate.historyKey, '2026-11-25'),
          80);
      // Never mixed with the exchange price of the same zone.
      expect(await h.usualMean(PriceZone.nl.historyKey, '2026-11-25'), isNull);
    });

    test('an exchange price under its zone, as before', () async {
      final h = PriceHistory.memory();
      for (var d = 1; d <= 20; d++) {
        final day = '2026-11-${d.toString().padLeft(2, '0')}';
        await h.note(_day('DE', day, 50));
      }
      expect(await h.usualMean(PriceZone.de.historyKey, '2026-11-25'), 50);
    });
  });

  group('AO5 typo guard where only a tariff is known', () {
    test('Costa Rica: 20 times the dearest official price', () {
      expect(maxPerKwh('CRC'), closeTo(20 * 134.62, 1e-9));
      expect(parsePerKwh('95', 'CRC'), 95);
      expect(parsePerKwh('95000', 'CRC'), isNull);
    });
    test('a researched gap still decides where there is one', () {
      expect(maxPerKwh('AUD') < 20 * 0.4, isTrue);
    });
    test('nothing known: any amount', () {
      expect(maxPerKwh('XAF'), 1e9);
    });
  });

  group('AO7 no low-price message on our own estimate', () {
    DayPrices file(bool estimate) => DayPrices(
        zone: 'NL',
        day: '2026-11-25',
        startUtc: cetMidnightUtc(DateTime.utc(2026, 11, 25)),
        step: const Duration(hours: 1),
        prices: [for (var h = 0; h < 24; h++) h >= 12 && h < 14 ? -20 : 80],
        estimate: estimate,
        chanceNegative:
            estimate ? [for (var h = 0; h < 24; h++) h >= 12 && h < 14 ? 0.9 : 0] : null);
    Settings nl() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        hasPanels: false,
        contract: const Contract(kind: ContractKind.dynamic),
        dynamicContract: true)
      ..priceAlert = true;
    setUp(() {
      usePlaceZone('Europe/Amsterdam');
      priceFilesUrl = 'https://cdn.example';
      priceEstimateEnabled = true;
      debugSetPriceQuality(const PriceQuality(zones: {
        'NL': ZoneQuality(published: true, method: EstimateMethod.nowcast)
      }));
    });
    tearDown(() {
      priceFilesUrl = '';
      priceEstimateEnabled = kPriceEstimate;
      debugSetPriceQuality(null);
      usePlaceZone(null);
    });
    test('the estimate: none', () {
      expect(
          priceAlertFor(nl(), DateTime(2026, 11, 25),
              nowUtc: placeToUtc(DateTime(2026, 11, 25, 8)),
              lockAtUtc: null,
              hours: rankHours(file(true))),
          isNull);
    });
    test('an exchange price below zero: the message, as before', () {
      expect(
          priceAlertFor(nl(), DateTime(2026, 11, 25),
              nowUtc: placeToUtc(DateTime(2026, 11, 25, 8)),
              lockAtUtc: null,
              hours: rankHours(file(false))),
          isNotNull);
    });
  });

  group('AO8 Germany: quarter hours below zero (EEG § 51)', () {
    final start = cetMidnightUtc(DateTime.utc(2026, 6, 10));
    final p = DayPrices(
        zone: 'DE',
        day: '2026-06-10',
        startUtc: start,
        step: const Duration(minutes: 15),
        prices: [
          for (var i = 0; i < 96; i++)
            i >= 48 && i < 52 ? (i.isEven ? -40.0 : 45.0) : 80.0
        ]);
    test('per step: the two quarters', () {
      final n = germanNegative(p, start, perStep: true);
      expect(n, hasLength(2));
      expect(n.first.fromUtc, start.add(const Duration(hours: 12)));
      expect(n.first.toUtc, start.add(const Duration(hours: 12, minutes: 15)));
    });
    test('per hour (the Dutch and Belgian signal): none, as before', () {
      expect(germanNegative(p, start), isEmpty);
    });
  });

  group('AO10 contract check: no verdict below what the card writes', () {
    test('yen: 0.4 apart on 2 kWh is the same', () {
      const c = ContractCheck(5, 1240.2, 1239.8, 'JPY', kwh: 2);
      expect(c.aboutEqual, isTrue);
      expect(c.singleCheaper, isFalse);
    });
    test('yen: 3 apart is a verdict', () {
      const c = ContractCheck(5, 1243, 1240, 'JPY', kwh: 2);
      expect(c.singleCheaper, isTrue);
    });
    test('euro: as before, a twentieth of a cent per kWh', () {
      const c = ContractCheck(5, 1.20, 1.10, 'EUR', kwh: 2);
      expect(c.singleCheaper, isTrue);
      const same = ContractCheck(5, 1.2004, 1.2, 'EUR', kwh: 2);
      expect(same.aboutEqual, isTrue);
    });
  });
}
