// Group W (round 5): money on the savings screen and Today, measured
// against an independent sum (amounts, rounding, currencies, a move).
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/earn_back.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/why_text.dart';

Future<T> _at<T>(DateTime day, T Function() body) async => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

SunMonth _month(int year, int month, double saved) => SunMonth(
    year: year,
    month: month,
    runs: 5,
    days: 4,
    kwh: saved * 2,
    perAppliance: const {'wasmachine': 5},
    together: false,
    saved: saved);

const _currencies = [
  'EUR', 'DKK', 'SEK', 'NOK', 'GBP', 'CHF', 'AUD', 'NZD', 'JPY', 'CAD',
  'USD', 'HUF', 'CZK', 'PLN', 'KWD', 'VND', 'IDR',
];

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    useRegion(Country.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('W1: Today\'s month card after a move this year', () {
    test('counts the kept, lower value, as the overview does', () async {
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          ownTariff: const OwnTariff(
              price: 0.35, export: 0.08, currency: 'EUR'));
      // Moved from a place where a kWh was worth €0,05 this year.
      s.frozenWorth = {2026: (perKwh: 0.05, currency: 'EUR')};
      final day = DateTime(2026, 12, 3);
      final line = await _at(day,
          () => monthMoneyLine(_month(2026, 11, 40), s.savings, s, placeNow()));
      // Independent: 40 kWh at the lower of both (€0,05) = €2,00, not
      // 40 × €0,27 = €10,80.
      expect(line, contains(moneyText('EUR', 2.0)!));
      final overview = await _at(day,
          () => sunMoneyByYear(s, {2026: 40}, placeNow(), 'EUR',
              lenient: true));
      expect(overview, closeTo(2.0, 1e-9));
    });

    test('moved into another currency: no amount in the new one', () async {
      final s = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.15,
          lon: 10.2,
          ownTariff: const OwnTariff(
              price: 2.5, export: 0.5, currency: 'DKK'));
      s.frozenWorth = {2026: (perKwh: 0.10, currency: 'EUR')};
      final line = await _at(DateTime(2026, 12, 3),
          () => monthMoneyLine(_month(2026, 11, 40), s.savings, s, placeNow()));
      // The overview counts this year in euros (not shown in kroner):
      // Today no longer shows 80 kr.
      expect(line, isNull);
    });
  });

  group('W2: the least Today says as money', () {
    test('about a euro in every currency', () {
      expect(todayMoneyFloor('EUR'), 1);
      expect(todayMoneyFloor('GBP'), 1);
      expect(todayMoneyFloor('DKK'), 10);
      expect(todayMoneyFloor('SEK'), 10);
      expect(todayMoneyFloor('JPY'), 200);
      expect(todayMoneyFloor('HUF'), 400);
      expect(todayMoneyFloor('VND'), 100);
    });

    test('three yen since the start is not said on Today', () {
      const g = SavingsGap(30, 30, 'JPY');
      final line = monthMoneyLine(
          _month(2026, 11, 0.1), const SavingsChoice.gap(g), null,
          DateTime(2026, 12, 3));
      expect(line, isNull);
      final big = monthMoneyLine(
          _month(2026, 11, 10), const SavingsChoice.gap(g), null,
          DateTime(2026, 12, 3));
      expect(big, contains('300'));
    });
  });

  group('W3: an amount per kWh written back into its field', () {
    test('reads back the same in every language and currency', () {
      final r = Random(5);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final swiss in [false, true]) {
          useRegion(swiss ? Country.ch : Country.nl);
          for (final iso in _currencies) {
            final top = {'VND': 5000.0, 'IDR': 5000.0, 'JPY': 80.0,
                'HUF': 80.0}[iso] ?? 1.2;
            for (var i = 0; i < 60; i++) {
              final v = (r.nextDouble() * top * 10000).round() / 10000;
              if (v == 0) continue;
              final t = S.perKwhInput(v, iso);
              expect(perKwhNumber(t, iso), closeTo(v, 1e-9),
                  reason: '${l.name} $iso $v -> "$t"');
            }
          }
        }
      }
    });
  });

  group('W4/W5: amounts pasted from the app', () {
    test('an amount a year as the app writes it, in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final swiss in [false, true]) {
          useRegion(swiss ? Country.ch : Country.nl);
          for (final iso in _currencies) {
            for (final a in [12.0, 120.0, 1234.0, 12345.0]) {
              final text = S.moneyEstimate(iso, a, digits: 0);
              expect(parseYearAmount(text), a,
                  reason: '${l.name} swiss=$swiss $iso "$text"');
            }
          }
        }
      }
    });

    test('a price per kWh with the direction marks of Arabic', () {
      expect(perKwhNumber('\u20660.25 €\u2069', 'EUR'), 0.25);
      expect(perKwhNumber('\u200F0,25\u200F', 'EUR'), 0.25);
    });
  });

  group('W6: the sum per year adds up as written', () {
    test('parts that round apart get "≈"', () {
      // 0,494 + 0,494: "€0,49" twice, total "€0,99".
      expect(yearsTotal('EUR', [0.494, 0.494]), '≈ ${moneyText('EUR', 0.988)}');
      expect(yearsTotal('EUR', [0.50, 0.25]), moneyText('EUR', 0.75));
      // Over 10 the total is whole: €5,60 + €5,60 is €11.
      expect(yearsTotal('EUR', [5.6, 5.6]), moneyText('EUR', 11.2));
    });

    test('property: without "≈" the written parts add up', () {
      final r = Random(9);
      for (final iso in ['EUR', 'DKK', 'JPY', 'KWD']) {
        for (var i = 0; i < 500; i++) {
          final parts = [
            for (var k = 0; k < 2 + r.nextInt(2); k++) r.nextDouble() * 8
          ];
          final t = yearsTotal(iso, parts);
          if (t.startsWith('≈')) continue;
          final shown = parts.fold<double>(
              0, (a, v) => a + shownAmount(iso, v));
          final total = parts.fold<double>(0, (a, v) => a + v);
          expect(shownAmount(iso, shown), shownAmount(iso, total),
              reason: '$iso $parts');
        }
      }
    });
  });

  group('W7: the first week with the own tariff', () {
    test('names the own amounts, not the country\'s range', () async {
      final own = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          ownTariff: const OwnTariff(
              price: 0.35, export: 0.08, currency: 'EUR'));
      final p = await _at(DateTime(2026, 12, 3),
          () => firstWeekAmountParts(own));
      // Independent: 50 × €0,27 down to €10, 220 × €0,27 = €59,40 → €60.
      expect(p!.kop, contains(S.metJouwTarief));
      expect(p.kop, contains(S.moneyIso('EUR', '10\u2060–\u206060')));
      expect(p.uitleg, contains(S.moneyIso('EUR', '0,27')));
      final plain = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7);
      final q = await _at(DateTime(2026, 12, 3),
          () => firstWeekAmountParts(plain));
      expect(q!.kop, isNot(contains(S.metJouwTarief)));
    });

    test('Dutch netting until 2027 keeps the worked-out model', () async {
      final nl = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          ownTariff: const OwnTariff(
              price: 0.25, export: 0.06, currency: 'EUR'));
      final p = await _at(DateTime(2026, 12, 3),
          () => firstWeekAmountParts(nl));
      expect(p!.kop, isNot(contains(S.metJouwTarief)));
    });
  });

  group('W8: "Past je contract bij je?" amounts', () {
    test('an amount that rounds to nothing keeps the cents', () {
      final t = contractCheckTexts(
          const ContractCheck(3, 0.002, 0.04, 'EUR', kwh: 0.2));
      expect(t.own, S.moneyEstimate('EUR', 0, digits: 2));
      expect(t.one, moneyText('EUR', 0.04));
    });

    test('property: the shown order never contradicts the verdict', () {
      final r = Random(3);
      for (final iso in ['EUR', 'DKK', 'JPY']) {
        for (var i = 0; i < 2000; i++) {
          final kwh = 1 + r.nextDouble() * 60;
          final own = r.nextDouble() * 30;
          final single = own + (r.nextDouble() - 0.5) * 2;
          final c = ContractCheck(5, own, single < 0 ? 0 : single, iso,
              kwh: kwh);
          final t = contractCheckTexts(c);
          if (t.same) continue;
          expect(t.own, isNot(t.one), reason: '$iso $own $single');
          final a = shownAmount(iso, own), b = shownAmount(iso, c.single);
          if (c.singleCheaper) {
            expect(b <= a, isTrue, reason: '$iso $own ${c.single}');
          } else {
            expect(a <= b, isTrue, reason: '$iso $own ${c.single}');
          }
        }
      }
    });
  });

  group('W10: the years before keep their money when today has none', () {
    test('Denmark after the researched amount ran out', () async {
      usePlaceZone('Europe/Copenhagen');
      final s = Settings(
          country: Country.dk, placeName: 'Aarhus', lat: 56.15, lon: 10.2);
      final log = SunLog(['2028-01-20|wasmachine'], null, 100, null, null,
          1, null, {'2028-01-20|wasmachine': 1.0}, 51, {2027: 50, 2028: 1});
      final line = await _at(DateTime(2028, 2, 1), () {
        expect(s.savings.none, NoMoney.unknown);
        return zonweekMoneyLine(s, log, placeNow());
      });
      // Independent: 50 kWh of 2027 × 0,30 kr. = 15 kr.; 2028 counts 0.
      expect(line, S.zonweekBespaard(moneyText('DKK', 15)!));
      // "Zo rekenen we" beside it: each year, and the same 15 kr.
      final why = await _at(DateTime(2028, 2, 1),
          () => sunSavingWhy(
              settings: s,
              savedKwh: 51,
              logged: true,
              byYear: {2027: 50, 2028: 1}));
      final texts = why.lines.map((l) => l.text).join('\n');
      expect(texts, contains(moneyText('DKK', 15)!));
    });
  });

  group('W11: the hourly figures follow the house in use', () {
    test('a switch reads the other house\'s figures', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
      await SharedPreferencesAsync().setString(hourlyWorthKey,
          '{"years":{"2026":{"gap":0.2,"days":2,"cur":"EUR","kwh":0,"money":0,"pre":0}}}');
      await HourlyWorth.load();
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.2, 1e-9));
      // A second house has no figures of its own.
      await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
      expect(HourlyWorth.gapIn(2026, 'EUR'), isNull);
      // Back home: the first house's figure again.
      await Houses.switchTo('1');
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.2, 1e-9));
    });
  });
}
