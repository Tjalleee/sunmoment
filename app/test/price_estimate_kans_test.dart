// Our own price ESTIMATE behind kPriceEstimate (OFF), round 3 (22 December
// 2026, internal notes): negative hours come
// from the estimate's own chance ("kans_neg"), never from the estimated
// price, and the card says "kans op een negatieve prijs", never "onder
// nul"; where an amount would be shown ("Waarom dit moment?") the
// estimate comes with its 80% band. Every language has the texts.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';

const _day = '2026-12-21';

/// An estimate file as app/tool/prijsschatting writes it (24 hours from
/// 00:00 CET): the price dips below zero at 12-14, the chance of a
/// negative price is high only at 13-15.
String _file({
  bool estimate = true,
  Object? lo,
  Object? hi,
  Object? kansNeg,
  bool withExtras = true,
}) =>
    jsonEncode({
      'v': 1,
      'zone': 'NL',
      'day': _day,
      'start': '2026-12-20T23:00:00Z',
      'step': 60,
      'unit': 'EUR/MWh',
      'p': [
        for (var h = 0; h < 24; h++) h == 12 || h == 13 ? -5.0 : 80.0 + h,
      ],
      if (withExtras)
        'lo': lo ?? [for (var h = 0; h < 24; h++) 60.0 + h],
      if (withExtras)
        'hi': hi ?? [for (var h = 0; h < 24; h++) 100.0 + h],
      if (withExtras)
        'kans_neg': kansNeg ??
            [for (var h = 0; h < 24; h++) h == 13 || h == 14 ? 0.7 : 0.1],
      if (estimate) 'schatting': true,
    });

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

/// The start of hour [h] of the file (its day starts 23:00 UTC), and how
/// the card writes it on the test's clock.
DateTime _at(int h) => DateTime.utc(2026, 12, 20, 23).add(Duration(hours: h));
String _c(int h) => clockAt(_at(h));

PriceAdvice _advice(DayPrices p, {int nowHour = 8}) => priceAdvice(
    hours: rankHours(p),
    plan: _grey,
    appliances: const [],
    day: DateTime(2026, 12, 21),
    nowUtc: _at(nowHour),
    isToday: true,
    someoneHome: true);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('the file', () {
    test('band and chance are read for an estimate', () {
      final p = DayPrices.parse(_file());
      expect(p.lo, hasLength(24));
      expect(p.hi![0], 100.0);
      expect(p.chanceNegative![13], 0.7);
    });

    test('never for an exchange price', () {
      final p = DayPrices.parse(_file(estimate: false));
      expect(p.lo, isNull);
      expect(p.chanceNegative, isNull);
      expect(rankHours(p).every((h) => h.est == null), isTrue);
    });

    test('a wrong length or value drops only that extra', () {
      final p = DayPrices.parse(_file(
          lo: [1.0, 2.0],
          kansNeg: [for (var h = 0; h < 24; h++) h == 3 ? 1.5 : 0.2]));
      expect(p.lo, isNull);
      expect(p.hi, hasLength(24));
      expect(p.chanceNegative, isNull);
      expect(p.prices, hasLength(24));
    });
  });

  group('negative hours', () {
    test('from the chance, not from the estimated price', () {
      final hours = rankHours(DayPrices.parse(_file()));
      expect(hours[12].mean, lessThan(0));
      expect(hours[12].negative, isFalse); // chance 0.1
      expect(hours[13].negative, isTrue); // chance 0.7
      expect(hours[14].mean, greaterThan(0));
      expect(hours[14].negative, isTrue);
      expect(hours[13].est!.lo, 73.0);
    });

    test('an exchange price below zero stays "negative" as before', () {
      final hours = rankHours(DayPrices.parse(_file(estimate: false)));
      expect(hours[12].negative, isTrue);
      expect(hours[14].negative, isFalse);
    });

    test('no chance in the file: never a negative hour', () {
      final hours = rankHours(DayPrices.parse(_file(withExtras: false)));
      expect(hours.any((h) => h.negative), isFalse);
      expect(_advice(DayPrices.parse(_file(withExtras: false))).negative,
          isEmpty);
    });

    test('a copy of an hour keeps the estimate (quarters)', () {
      final hours = rankHours(DayPrices.parse(_file()));
      final steps = priceSteps(hours);
      expect(steps.every((h) => h.est != null), isTrue);
    });
  });

  group('the card', () {
    test('"kans op een negatieve prijs", never "onder nul"', () {
      final a = _advice(DayPrices.parse(_file()));
      expect(a.estimate, isTrue);
      expect(a.negative, hasLength(1));
      final lines = PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(8));
      expect(lines.first, S.prijsKansNegatief(_c(13), _c(15), isToday: true));
      expect(lines.first, contains('kans op een negatieve prijs'));
      expect(lines.join(' '), isNot(contains('onder nul')));
      expect(lines.join(' '), isNot(contains('beursprijs')));
    });

    test('going on now', () {
      final a = _advice(DayPrices.parse(_file()), nowHour: 13);
      final lines = PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(13));
      expect(lines.first, S.prijsKansNegatiefNu(_c(15)));
    });

    test('in the sun window: the chance, not a certainty', () {
      final a = _advice(DayPrices.parse(_file()));
      final lines = PriceAdviceCard.lines(a,
          isToday: true,
          nowUtc: _at(8),
          sunWindow: (fromUtc: _at(11), toUtc: _at(16)));
      expect(lines, contains(S.prijsKansNegatiefZon(_c(13), _c(15))));
      expect(lines, isNot(contains(S.prijsNegatiefZon(_c(13), _c(15)))));
    });

    test('an exchange price keeps its own words', () {
      final a = _advice(DayPrices.parse(_file(estimate: false)));
      expect(a.estimate, isFalse);
      final lines = PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(8));
      expect(lines.first, S.prijsNegatief(_c(12), _c(14), isToday: true));
    });
  });

  group('the band where an amount is shown', () {
    test('the run gets the band of its hours', () {
      final hours = rankHours(DayPrices.parse(_file()));
      final f = hourlyRunFacts(hours, _at(20), _at(22), DateTime(2026, 12, 21))!;
      // Hours 20 and 21: price 100/101, band 80..120 and 81..121.
      expect(f.atEurKwh, closeTo(0.1005, 1e-9));
      expect(f.loEurKwh, closeTo(0.0805, 1e-9));
      expect(f.hiEurKwh, closeTo(0.1205, 1e-9));
      expect(f.loEurKwh! < f.atEurKwh && f.atEurKwh < f.hiEurKwh!, isTrue);
    });

    test('no band for an exchange price', () {
      final hours = rankHours(DayPrices.parse(_file(estimate: false)));
      final f = hourlyRunFacts(hours, _at(20), _at(22), DateTime(2026, 12, 21))!;
      expect(f.loEurKwh, isNull);
      expect(f.hiEurKwh, isNull);
    });

    test('the text names the band and says it is an estimate', () {
      final t = S.schattingBeurt('€ 0,10', '€ 0,08', '€ 0,12', '€ 0,11',
          '07:00', '22:00');
      expect(t, contains('€ 0,08'));
      expect(t, contains('€ 0,12'));
      expect(t, contains('schatting'));
      expect(t, isNot(startsWith('Beursprijs')));
    });
  });

  test('every language has its own texts with all the values', () {
    final seen = <String>{};
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final a = S.prijsKansNegatief('13:00', '15:00', isToday: true);
      final b = S.prijsKansNegatiefNu('15:00');
      final c = S.prijsKansNegatiefZon('13:00', '15:00');
      final d = S.schattingBeurt('P1', 'L1', 'H1', 'G1', '07:00', '22:00');
      for (final t in [a, c]) {
        expect(t, contains('13:00'), reason: '$lang');
        expect(t, contains('15:00'), reason: '$lang');
      }
      expect(b, contains('15:00'), reason: '$lang');
      for (final v in ['P1', 'L1', 'H1', 'G1', '07:00', '22:00']) {
        expect(d, contains(v), reason: '$lang $v');
      }
      // Not the same words as the exchange price's "below zero".
      expect(a, isNot(S.prijsNegatief('13:00', '15:00', isToday: true)),
          reason: '$lang');
      expect(S.prijsKansNegatief('13:00', '15:00', isToday: false),
          isNot(a), reason: '$lang');
      seen.add(a);
    }
    // Regional variants (de-AT, de-CH, ...) share their language's text.
    expect(seen.length, greaterThanOrEqualTo(20));
    useLanguage(AppLanguage.nl);
  });
}
