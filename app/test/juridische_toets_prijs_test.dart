// The app side of the legal review of the price estimate and the new
// price sources (internal notes,
// 23 December 2026). All switches stay as they are: kPriceEstimate,
// kNzPrices and kIesoPrices off. Covered here:
// - section 4: the quality file only for a roof that can use an estimate
//   (data minimisation), [needsPriceQuality];
// - C9: a cheapest moment on our own forecast ahead says "Verwacht
//   goedkoop", never "Goedkoopste moment" as a fact;
// - C10: the widget adds " (schatting)" to a cheapest moment on an
//   estimate;
// - section 3.5: New Zealand's forecast prices say "verwachte
//   groothandelsprijs", never "beursprijs is onder nul";
// - C1, C4, the texts as the memo writes them (nl, en), and every new text
//   in all 23 languages.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show estimateMarked, runOnEstimate;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_quality.dart' show debugSetPriceQuality;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';

Settings _nl({bool dynamic = true}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      dynamicContract: dynamic,
      contract: Contract(
          kind: dynamic ? ContractKind.dynamic : ContractKind.single),
    );

PriceHour _hour(DateTime start, double mean,
        {PriceEstimate? est, PriceRank rank = PriceRank.normal}) =>
    PriceHour(
        startUtc: start,
        endUtc: start.add(const Duration(hours: 1)),
        mean: mean,
        rank: rank,
        est: est);

void main() {
  setUp(() {
    priceFilesUrl = 'https://example.test';
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    priceFilesUrl = '';
    priceEstimateEnabled = kPriceEstimate;
  });

  test('the switches: New Zealand on, the others stay off', () {
    expect(kPriceEstimate, isFalse);
    expect(kNzPrices, isTrue);
    expect(kIesoPrices, isFalse);
    expect(kNlPrices, isFalse);
  });

  group('section 4: the quality file only when it is needed', () {
    test('never with the switch off', () {
      priceEstimateEnabled = false;
      expect(needsPriceQuality(_nl()), isFalse);
      expect(needsPriceQuality(null), isFalse);
    });

    test('with the switch on: only a dynamic contract in an estimate zone',
        () {
      priceEstimateEnabled = true;
      expect(needsPriceQuality(_nl()), isTrue);
      expect(needsPriceQuality(_nl(dynamic: false)), isFalse,
          reason: 'no dynamic contract: the file is never used');
      expect(needsPriceQuality(null), isFalse);
      // Not whether the file publishes the zone: without a file (none read
      // yet) it must still be asked, or it never would be. A dynamic
      // contract chosen while the zone has no estimate yet counts.
      debugSetPriceQuality(null);
      expect(needsPriceQuality(_nl()..dynamicContract = false), isTrue);
      expect(
          needsPriceQuality(_nl()
            ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5)),
          isFalse);
      // Denmark has real prices, no estimate: no file.
      final dk = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.15,
          lon: 10.2,
          hasPanels: true,
          dynamicContract: true,
          contract: const Contract(kind: ContractKind.dynamic));
      expect(needsPriceQuality(dk), isFalse);
    });
  });

  group('C9: the forecast ahead', () {
    test('a file of the forecast ahead is marked ahead, after the auction not',
        () {
      final on = DayPrices.parse(
          File('test/fixtures/schatting_on_2026-12-22.json').readAsStringSync());
      expect(on.ahead, isTrue);
      final nl = DayPrices.parse(
          File('test/fixtures/schatting_nl_2026-12-21.json').readAsStringSync());
      expect(nl.estimate, isTrue);
      expect(nl.ahead, isFalse);
      expect(rankHours(on).every((h) => h.est?.ahead ?? false), isTrue);
      expect(rankHours(nl).any((h) => h.est?.ahead ?? false), isFalse);
    });

    test('the card says "Verwacht goedkoop" on the forecast ahead', () {
      final start = DateTime.utc(2026, 12, 24, 12);
      final run = CheapRun(const ['wasmachine'], start,
          start.add(const Duration(hours: 2)));
      final ahead = PriceAdvice(
          estimate: true,
          cheapest: [run],
          ahead: [(fromUtc: start, toUtc: start.add(const Duration(hours: 1)))]);
      final lines = PriceAdviceCard.lines(ahead,
          isToday: false, nowUtc: start.subtract(const Duration(days: 2)));
      expect(lines.single, startsWith('Verwacht goedkoop: '));
      final after = PriceAdvice(estimate: true, cheapest: [run]);
      expect(
          PriceAdviceCard.lines(after,
                  isToday: false,
                  nowUtc: start.subtract(const Duration(days: 1)))
              .single,
          startsWith('Goedkoopste moment: '));
    });
  });

  group('C10: " (schatting)" on the widget', () {
    final start = DateTime.utc(2026, 12, 21, 12);
    final run = CheapRun(
        const ['wasmachine'], start, start.add(const Duration(hours: 2)));
    test('on an estimate', () {
      final est = [
        [
          _hour(start, 40, est: const PriceEstimate()),
          _hour(start.add(const Duration(hours: 1)), 41,
              est: const PriceEstimate()),
        ]
      ];
      expect(runOnEstimate(run, est), isTrue);
      expect(runOnEstimate(run, est, aheadOnly: true), isFalse);
      expect(estimateMarked('Goedkoopste moment: 13:00–15:00 (Wasmachine)',
              run, est),
          'Goedkoopste moment: 13:00–15:00 (Wasmachine) (schatting)');
    });

    test('not on an exchange price', () {
      final real = [
        [_hour(start, 40), _hour(start.add(const Duration(hours: 1)), 41)]
      ];
      expect(runOnEstimate(run, real), isFalse);
      expect(estimateMarked('x', run, real), 'x');
    });
  });

  group('section 3.5: New Zealand says "verwachte groothandelsprijs"', () {
    test('the zones', () {
      expect(PriceZone.nzni.forecastPrices, isTrue);
      expect(PriceZone.nzsi.forecastPrices, isTrue);
      expect(PriceZone.de.forecastPrices, isFalse);
      expect(PriceZone.nsw1.forecastPrices, isFalse);
    });

    test('the card', () {
      final start = DateTime.utc(2026, 12, 21, 1);
      final neg = (fromUtc: start, toUtc: start.add(const Duration(hours: 2)));
      final advice = PriceAdvice(negative: [neg]);
      final now = start.subtract(const Duration(hours: 3));
      final nz = PriceAdviceCard.lines(advice,
          isToday: true, nowUtc: now, forecast: true);
      expect(nz.single, contains('verwachte groothandelsprijs onder nul'));
      expect(nz.single, isNot(contains('beursprijs')));
      final dk = PriceAdviceCard.lines(advice, isToday: true, nowUtc: now);
      expect(dk.single, contains('beursprijs onder nul'));
    });
  });

  group('the texts of the memo', () {
    test('C1: the forecast ahead uses no weather forecasts (nl, en)', () {
      expect(
          S.schattingMethodeVooruit,
          'Voor dagen die nog geen prijs hebben, rekenen we vooruit. We kijken '
          'alleen naar de echte prijzen van de laatste dagen in dat gebied, en '
          'naar de dag en het uur. Weersverwachtingen gebruiken we hier niet. '
          'Hoe verder vooruit, hoe onzekerder.');
      useLanguage(AppLanguage.en);
      expect(S.schattingMethodeVooruit, contains('We do not use weather forecasts here.'));
    });

    test('C4: the IP address, no "no data about you"', () {
      expect(S.schattingNiet, contains('Zoals bij elk verzoek ziet de server je IP-adres'));
      expect(S.schattingNiet, isNot(contains('Geen gegevens over jou')));
      useLanguage(AppLanguage.en);
      expect(S.schattingNiet, contains('the server sees your IP address'));
    });

    test('section 1.9: New Zealand with CC BY 4.0', () {
      expect(S.prijsBronNz, contains('CC BY 4.0'));
      expect(S.prijsBronNz, contains('Electricity Authority'));
    });

    test('every new text in all 23 languages, the values in it', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = <String>[
          S.schattingMethodeVooruit,
          S.schattingNiet,
          S.prijsBronNz,
          S.prijsOntarioRpp,
          S.schattingAchtervoegsel,
          S.schattingFout('0,7'),
          S.schattingFoutVergelijkbaar('0,7'),
          S.schattingTop3(8),
          S.schattingTop3Vooruit(3),
          S.prijsVerwachtGoedkoop('A', '13:00–15:00', nacht: false),
          S.prijsNegatiefVerwacht('13:00', '15:00', isToday: true),
          S.prijsNegatiefNuVerwacht('15:00'),
          S.beursBeurtVerwacht('1', '2', '07:00', '22:00'),
          S.prijsMeldingNegVerwachtTitel('13:00–15:00'),
        ];
        for (final s in t) {
          expect(s.trim(), isNotEmpty, reason: '$l');
          expect(s, isNot(contains(r'$')), reason: '$l: $s');
        }
        expect(S.schattingFoutVergelijkbaar('0,7'), contains('0,7'), reason: '$l');
        expect(S.schattingTop3Vooruit(3), contains('3'), reason: '$l');
        expect(S.prijsVerwachtGoedkoop('A', '13:00–15:00', nacht: false),
            contains('13:00–15:00'), reason: '$l');
        expect(S.prijsMeldingNegVerwachtTitel('13:00–15:00'),
            contains('13:00–15:00'), reason: '$l');
        expect(S.prijsBronNz, contains('CC BY 4.0'), reason: '$l');
        expect(S.schattingNiet, contains('IP'), reason: '$l');
        expect(S.schattingMethodeVooruit, isNot(equals(S.schattingMethodeNu)),
            reason: '$l');
      }
    });
  });
}
