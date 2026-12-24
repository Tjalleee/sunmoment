// R6-C (review 6, 12 November 2026): the price advice and the money
// texts. §1.10 runs on the price after each other, §1.11 no amount on a
// Dutch hourly contract, §1.12 the price below zero, §1.17 "Waarom?" in
// the user's currency, §1.18 the boiler text, §1.22 the tip's source,
// §7.1 hourly prices the app does not have, §7.2 the end of netting.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/price_notices.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/today/price_notices.dart';
import 'package:sunmoment/ui/why_text.dart';

DayPrices _day(List<double> means,
    {String zone = 'DE', String day = '2026-11-03'}) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: zone,
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

/// Night cheap (flat), evening dear.
final _night = <double>[
  for (var h = 0; h < 24; h++)
    h < 6
        ? 60.0
        : h >= 17 && h < 21
            ? 200
            : h >= 22
                ? 60
                : 100 + h.toDouble(),
];

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

DateTime _at(int day, int h, [int m = 0]) =>
    placeToUtc(DateTime(2026, 11, day, h, m));

Settings _nl({Contract? contract, bool panels = true}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    contract: contract);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
  });

  group('§1.10 runs on the price one after the other', () {
    List<CheapRun> plan(List<Appliance> apps,
            {Map<String, DateTime?> started = const {}, DateTime? now}) =>
        priceAdvice(
          hours: rankHours(_day(_night)),
          nextHours: rankHours(_day(_night, day: '2026-11-04')),
          plan: _grey,
          appliances: apps,
          day: DateTime(2026, 11, 3),
          nowUtc: now ?? _at(3, 21, 40),
          isToday: true,
          someoneHome: true,
          started: started,
        ).cheapest;

    test('washing machine and dishwasher do not heat at the same time', () {
      final runs = plan([Appliance.washer, Appliance.dishwasher]);
      expect(runs, hasLength(2));
      // Before the fix both started at 22:00, the first cheap moment.
      expect(runs[0].startUtc, _at(3, 22));
      // Review 6, §4.7 (R3-D): at one price the dishwasher goes first and
      // the washing machine is done just before getting up.
      expect(runs[0].applianceIds, [Appliance.dishwasher.id]);
      expect(runs[1].applianceIds, [Appliance.washer.id]);
      final next = nextStartAfter(PlannedRun(
          appliance: Appliance.dishwasher, startUtc: runs[0].startUtc));
      expect(runs[1].startUtc.isBefore(next), isFalse,
          reason: 'the washer waits for the dishwasher\'s heating');
      // Still in the cheap night: it costs nothing.
      expect(runs[1].startUtc.isBefore(_at(4, 6)), isTrue);
    });

    test('never one run with two appliances that both heat', () {
      const same = Appliance(
          id: 'vaatwasser',
          peakKw: 2,
          programDuration: Duration(minutes: 112),
          peakDuration: Duration(minutes: 23),
          timerKind: TimerKind.readyIn);
      final runs = plan([Appliance.washer, same]);
      expect(runs, hasLength(2));
      expect(runs.every((r) => r.applianceIds.length == 1), isTrue);
    });

    test('a run marked started just now keeps the next one away', () {
      final runs = plan([Appliance.washer, Appliance.dishwasher],
          started: {Appliance.washer.id: _at(3, 22)}, now: _at(3, 22, 5));
      expect(runs, hasLength(1));
      expect(runs.single.applianceIds, [Appliance.dishwasher.id]);
      expect(
          runs.single.startUtc.isBefore(nextStartAfter(PlannedRun(
              appliance: Appliance.washer, startUtc: _at(3, 22)))),
          isFalse);
    });

    test('the same rule on fixed cheap hours (tariff)', () {
      final nl = _nl(
          panels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 24 * 60), HourBlock(0, 7 * 60)]));
      final t = planTariffDay(nl.tariffSchedule!, DateTime(2026, 11, 3),
          nowUtc: _at(3, 20),
          appliances: [Appliance.washer, Appliance.dishwasher],
          someoneHome: true,
          timers: false);
      expect(t.runs, hasLength(2));
      final a = t.runs[0], b = t.runs[1];
      expect(a.startUtc == b.startUtc, isFalse);
      expect(b.startUtc.difference(a.startUtc) >= const Duration(hours: 1),
          isTrue);
    });

    test('the car: overlap with a run on the price is seen', () {
      final run = CheapRun(const ['wasmachine'], _at(3, 23), _at(4, 1));
      bool over(DateTime from, DateTime to) => evOverlapsRuns(
          EvCheapAdvice(fromUtc: from, toUtc: to), [run]);
      expect(over(_at(3, 23), _at(4, 7)), isTrue);
      expect(over(_at(4, 0, 30), _at(4, 3)), isTrue);
      expect(over(_at(4, 1), _at(4, 5)), isFalse);
      expect(over(_at(3, 20), _at(3, 23)), isFalse);
      expect(
          evOverlapsRuns(
              EvCheapAdvice(fromUtc: _at(3, 23), toUtc: _at(4, 7)), const []),
          isFalse);
    });
  });

  group('§1.11 Dutch hourly contract: no amount', () {
    const hourly = Contract(kind: ContractKind.dynamic);
    test('kWh only, with the reason', () {
      final s = _nl(contract: hourly)
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR');
      expect(s.savings.none, NoMoney.hourly);
      expect(s.savings.gap, isNull);
      expect(worthOf(s.savings, 2), isNull);
      // Also after the end of netting: still no amount.
      expect(s.savingsAt(DateTime(2027, 3, 1)).none, NoMoney.hourly);
      expect(moneyAllowed(s, DateTime(2027, 3, 1)), isFalse);
      expect(s.savings.invite, isFalse);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.uurprijsGeenBedrag, isNotEmpty, reason: l.name);
      }
    });

    test('other contracts and other countries keep their amount', () {
      final fixed = _nl(contract: const Contract(kind: ContractKind.single));
      expect(fixed.savingsAt(DateTime(2027, 3, 1)).gap, isNotNull);
      final de = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          contract: hourly);
      expect(de.savings.none == NoMoney.hourly, isFalse);
    });
  });

  group('§1.12 exchange price below zero', () {
    final neg = <double>[
      for (var h = 0; h < 24; h++) h >= 12 && h < 14 ? -20.0 : 80.0 + h,
    ];
    PriceAdvice advice() => priceAdvice(
        hours: rankHours(_day(neg)),
        plan: _grey,
        appliances: const [],
        day: DateTime(2026, 11, 3),
        nowUtc: _at(3, 8),
        isToday: true,
        someoneHome: true);

    test('no "switch on what you can"; no amount without the formula', () {
      final lines =
          PriceAdviceCard.lines(advice(), isToday: true, nowUtc: _at(3, 8));
      expect(lines.first,
          S.prijsNegatief('12:00', '14:00', isToday: true));
      expect(lines.first, isNot(contains('Zet dan aan wat kan')));
      expect(lines.first, contains('goedkoopst van de dag'));
    });

    test('with the own formula: the real price, "money back" only when it '
        'is really below zero', () {
      final hours = rankHours(_day(neg));
      // Taxes on top: the customer still pays.
      const pays = AllInFormula(
          taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');
      final a = PriceAdviceCard.lines(advice(),
              isToday: true, nowUtc: _at(3, 8), allIn: pays, hours: hours)
          .first;
      // (−0.02 + 0.10 + 0.02) × 1.21 = 0.121
      expect(a, endsWith(S.prijsNegatiefAllIn(perKwhText('EUR', 0.121))));
      expect(a, isNot(contains(S.prijsNegatiefGeldToe('x').split('x').first)));
      // Hardly anything on top: really below zero.
      const gets = AllInFormula(
          taxPerKwh: 0.005, markupPerKwh: 0, vatPercent: 0, currency: 'EUR');
      final b = PriceAdviceCard.lines(advice(),
              isToday: true, nowUtc: _at(3, 8), allIn: gets, hours: hours)
          .first;
      expect(b, endsWith(S.prijsNegatiefGeldToe(perKwhText('EUR', 0.015))));
    });

    test('some hours pay, some do not: no single amount', () {
      final mixed = <double>[
        for (var h = 0; h < 24; h++)
          h == 12
              ? -100.0
              : h == 13
                  ? -1.0
                  : 80.0 + h,
      ];
      const f = AllInFormula(
          taxPerKwh: 0.02, markupPerKwh: 0, vatPercent: 0, currency: 'EUR');
      expect(
          PriceAdviceCard.negativeAllIn(
              (fromUtc: _at(3, 12), toUtc: _at(3, 14)),
              f,
              rankHours(_day(mixed))),
          isNull);
    });

    test('every language has the new wording', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.prijsNegatief('12:00', '14:00', isToday: true),
            allOf(contains('12:00'), contains('14:00')),
            reason: l.name);
        expect(S.prijsNegatiefNu('14:00'), contains('14:00'), reason: l.name);
        expect(S.prijsNegatiefAllIn('X1'), contains('X1'), reason: l.name);
        expect(S.prijsNegatiefGeldToe('X1'), contains('X1'), reason: l.name);
      }
    });
  });

  group('§1.17 "Waarom?" in the user\'s currency', () {
    // Late: on the town's clock set by setUp, not the phone's.
    late final hours = rankHours(_day(_night));
    test('Denmark: kroner, not euros', () {
      usePlaceZone('Europe/Copenhagen');
      final dkHours = rankHours(_day(_night, zone: 'DK1'));
      final dk = Settings(
          country: Country.dk, placeName: 'Aarhus', lat: 56.1, lon: 10.2)
        ..dynamicContract = true;
      final why = priceRunWhy(
          settings: dk,
          appliance: Appliance.washer,
          startUtc: _at(3, 2),
          nowUtc: _at(3, 1),
          isToday: true,
          hours: dkHours);
      final first = why.lines.first.text;
      expect(first, isNot(contains('€')));
      expect(first, contains(perKwhText('DKK', 0.06 * kDkkPerEur)));
    });

    test('with the own formula the all-in price comes first', () {
      const f = AllInFormula(
          taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 19, currency: 'EUR');
      final de = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          allInFormula: f)
        ..dynamicContract = true;
      final why = priceRunWhy(
          settings: de,
          appliance: Appliance.washer,
          startUtc: _at(3, 2),
          nowUtc: _at(3, 1),
          isToday: true,
          hours: hours);
      // (0.06 + 0.12) × 1.19 = 0.2142
      expect(why.lines[0].text, contains(perKwhText('EUR', 0.2142)));
      expect(why.lines[0].strong, isTrue);
      // P052-2: the sum of the row's amount right under the price.
      expect(why.lines[1].sum, isTrue);
      expect(why.lines[2].text, contains(perKwhText('EUR', 0.06)));
      expect(why.lines[2].strong, isFalse);
    });
  });

  test('§1.18 the boiler text no longer says "leave it on at night"', () {
    expect(S.boilerVoet, isNot(contains('reserve')));
    expect(S.boilerVoet, contains('tweede blok'));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.boilerVoet, contains('60'), reason: l.name);
    }
  });

  test('§1.22 the line-dry tip names where its kWh come from', () {
    expect(S.tipEigenDroger, contains(S.grpApparaten));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.tipEigenDroger, contains(S.grpApparaten), reason: l.name);
    }
  });

  group('§7.1 hourly contract where the app has no hourly prices', () {
    const hourly = Contract(kind: ContractKind.dynamic);
    test('once, for a home with panels', () async {
      final s = _nl(contract: hourly);
      expect(hourlyNoPricesApplies(s), isTrue);
      expect(await hourlyNoPricesDue(s), isTrue);
      await closeHourlyNoPrices();
      expect(await hourlyNoPricesDue(s), isFalse);
    });
    test('not without panels, not with another contract', () {
      expect(hourlyNoPricesApplies(_nl(contract: hourly, panels: false)),
          isFalse);
      expect(
          hourlyNoPricesApplies(
              _nl(contract: const Contract(kind: ContractKind.single))),
          isFalse);
    });
    test('the texts promise no date', () {
      expect(S.contractUurGeen, isNot(contains('één prijs')));
      expect('${S.contractUurGeen} ${S.uurGeenZon}',
          isNot(matches(RegExp(r'binnenkort|straks|202\d'))));
    });
  });

  group('§7.2 1 January 2027', () {
    test('the notice: not before the date, then about two months', () {
      final s = _nl();
      expect(nettingEndedApplies(s, DateTime(2026, 12, 31)), isFalse);
      expect(nettingEndedApplies(s, DateTime(2027, 1, 1)), isTrue);
      expect(nettingEndedApplies(s, DateTime(2027, 1, 2)), isTrue);
      expect(nettingEndedApplies(s, DateTime(2027, 2, 28)), isTrue);
      expect(nettingEndedApplies(s, DateTime(2027, 3, 1)), isFalse);
      // Not without panels, not in a country without an end date.
      expect(nettingEndedApplies(_nl(panels: false), DateTime(2027, 1, 2)),
          isFalse);
      expect(
          nettingEndedApplies(
              Settings(
                  country: Country.de,
                  placeName: 'Berlin',
                  lat: 52.5,
                  lon: 13.4),
              DateTime(2027, 1, 2)),
          isFalse);
    });

    test('also without typed prices, and once', () async {
      final s = _nl();
      expect(s.ownTariff, isNull);
      expect(await nettingEndedDue(s, today: DateTime(2026, 12, 31)), isFalse);
      expect(await nettingEndedDue(s, today: DateTime(2027, 1, 1)), isTrue);
      await closeNettingEnded(s);
      expect(await nettingEndedDue(s, today: DateTime(2027, 1, 2)), isFalse);
    });

    test('F9: the notice says own use is worth more, with no amount', () {
      expect(S.salderenGestoptTekst, contains('zelf gebruikt'));
      expect(S.salderenGestoptTekst, contains('meer waard'));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.salderenGestoptTekst, isNot(matches(RegExp(r'[0-9]'))),
            reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });

    test('the amounts go from "from 2027" to "now" on the day itself', () {
      final s = _nl();
      expect(s.savingsAt(DateTime(2026, 12, 31)).gap!.fromYear, 2027);
      expect(moneyAllowed(s, DateTime(2026, 12, 31)), isFalse);
      expect(s.savingsAt(DateTime(2027, 1, 1)).gap!.fromYear, isNull);
      expect(s.savingsAt(DateTime(2027, 1, 2)).gap!.fromYear, isNull);
    });
  });

  group('the two notices on Today', () {
    testWidgets('"Salderen is gestopt": "Begrepen" closes it for good',
        (t) async {
      final s = _nl();
      var opened = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: NettingEndedCard(
                  settings: s, onOpenPrices: () => opened++))));
      expect(find.text(S.salderenGestoptTitel), findsOneWidget);
      expect(find.text(S.salderenGestoptTekst), findsOneWidget);
      expect(find.text(S.prijzenInvullen), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('prijs_melding_begrepen')));
      await t.pumpAndSettle();
      expect(find.text(S.salderenGestoptTitel), findsNothing);
      expect(opened, 0);
      expect(await nettingEndedDue(s, today: DateTime(2027, 1, 5)), isFalse);
    });

    testWidgets('hourly prices: the way on opens the prices, once',
        (t) async {
      var opened = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: HourlyNoPricesCard(onOpenPrices: () => opened++))));
      expect(find.text(S.contractUurGeen), findsOneWidget);
      expect(find.text(S.uurGeenZon), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('uur_kies_zelf')));
      await t.pumpAndSettle();
      expect(opened, 1);
      expect(find.text(S.contractUurGeen), findsNothing);
      expect(
          await hourlyNoPricesDue(
              _nl(contract: const Contract(kind: ContractKind.dynamic))),
          isFalse);
    });
  });
}
