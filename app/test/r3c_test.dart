// R3-C (review 6, round 3, 13 November 2026): the price advice and the
// flexible loads. §7.3 the calm netting line, §7.4 "echt duur", a real
// peak and a flat day, §7.5 below zero in the sun window, §7.7 the car in
// the contract check, §7.8 short help under the price fields, §1.11 the
// feed-in value per hour (Germany, Denmark), §1.39 the car on a day
// nobody is home, §1.42 fixed feed-in costs, §1.43 the dishwasher heats
// twice, §1.44 the washing outside, §8.1 the rest of the charge, §8.2 the
// car on a mixed day, §8.3 the charger that picks its own hours, §8.5 the
// heat pump's hot-water program, §8.6 the heat pump by temperature.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_history.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/price_card.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/flex_card.dart';
import 'package:sunmoment/ui/today/sky_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';
import 'package:sunmoment/ui/why_text.dart';
import 'helpers_icon.dart';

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

/// A day at [base] with the evening (17–21) at [evening].
List<double> _evening(double base, double evening) => [
      for (var h = 0; h < 24; h++) h >= 17 && h < 21 ? evening : base + h / 10,
    ];

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

DateTime _at(int day, int h, [int m = 0]) =>
    placeToUtc(DateTime(2026, 11, day, h, m));

PriceAdvice _advice(List<double> means,
        {double? noticeable = kNoticeableSpread,
        double? usual,
        String zone = 'DE'}) =>
    priceAdvice(
        hours: rankHours(_day(means, zone: zone)),
        plan: _grey,
        appliances: const [],
        day: DateTime(2026, 11, 3),
        nowUtc: _at(3, 8),
        isToday: true,
        someoneHome: true,
        noticeable: noticeable,
        usualMean: usual);

WeatherStep _step(DateTime t, double ghi, {double temp = 10, bool known = true}) =>
    WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: 0,
        dhi: ghi,
        temperatureC: temp,
        windMs: 2,
        tempKnown: known);

/// A day with light from 06 to 20 UTC at [temp] °C.
List<WeatherStep> _steps(DateTime dayUtc, {double temp = 10}) => [
      for (var h = 0; h < 24; h++)
        _step(dayUtc.add(Duration(hours: h)), h >= 6 && h < 20 ? 500 : 0,
            temp: temp),
    ];

const _sunny = DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 3,
    runs: []);

Future<void> _pump(WidgetTester t, Widget child) => t.pumpWidget(MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child))));

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    factsEnabled = true;
  });
  tearDown(() {
    factsEnabled = false;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('§7.4 "duur" only when it is felt', () {
    test('an evening 3 cent above the mean is not named', () {
      final a = _advice(_evening(100, 135));
      expect(a.expensive, isNull);
      expect(a.flat, isTrue, reason: 'the hours differ less than 5 cent');
      expect(a.peak, isFalse);
    });

    test('before (no threshold) the same evening was "duur"', () {
      final a = _advice(_evening(100, 135), noticeable: null);
      expect(a.expensive, isNotNull);
      expect(a.flat, isFalse);
    });

    test('an evening well above the mean is named, not as a peak', () {
      final a = _advice(_evening(100, 200), usual: 110);
      expect(a.expensive, isNotNull);
      expect(a.peak, isFalse, reason: '200 is not twice 110');
      expect(a.flat, isFalse);
      final lines = PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(3, 8));
      expect(lines.single, S.prijsDuur('17:00–21:00', isToday: true));
    });

    test('a real peak against the last 30 days gets its own words', () {
      final a = _advice(_evening(100, 260), usual: 110);
      expect(a.peak, isTrue);
      final lines = PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(3, 8));
      expect(lines.single, S.prijsPiek('17:00–21:00', isToday: true));
      expect(lines.single, contains('veel duurder dan anders'));
    });

    test('without a history there is never a peak', () {
      expect(_advice(_evening(100, 400)).peak, isFalse);
    });

    test('a flat day says so; a day below zero does not', () {
      final flat = _advice(_evening(100, 120));
      expect(
          PriceAdviceCard.lines(flat, isToday: true, nowUtc: _at(3, 8)),
          [S.prijsVlak(isToday: true)]);
      expect(flat.isEmpty, isFalse);
      final neg = _advice([
        for (var h = 0; h < 24; h++) h >= 12 && h < 14 ? -5.0 : 20.0,
      ]);
      expect(neg.flat, isFalse);
      expect(neg.negative, isNotEmpty);
    });

    test('Denmark: the tariff hours 17–21 stay dear on a calm day', () {
      final a = _advice(_evening(100, 102), zone: 'DK1');
      expect(a.expensive, isNotNull);
    });

    test('the history: a mean only with enough days', () async {
      final h = PriceHistory.memory();
      for (var d = 1; d <= 13; d++) {
        await h.note(_day(List.filled(24, 100),
            day: '2026-10-${d.toString().padLeft(2, '0')}'));
      }
      expect(await h.usualMean('DE', '2026-10-14'), isNull);
      await h.note(_day(List.filled(24, 128), day: '2026-10-14'));
      expect(await h.usualMean('DE', '2026-10-15'), closeTo(102, 1e-9));
      // Another zone, and days longer ago than 30, do not count.
      expect(await h.usualMean('DK1', '2026-10-15'), isNull);
      expect(await h.usualMean('DE', '2026-12-20'), isNull);
    });
  });

  group('§7.5 below zero in the sun window', () {
    // Made in the tests: the town's zone is set in setUp.
    late PriceAdvice a;
    late Span sun;
    setUp(() {
      a = _advice([
        for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? -10.0 : 80.0,
      ]);
      sun = (fromUtc: _at(3, 12), toUtc: _at(3, 16));
    });

    test('the overlap gets the line, only with a sun window', () {
      final lines = PriceAdviceCard.lines(a,
          isToday: true, nowUtc: _at(3, 8), sunWindow: sun);
      expect(lines, contains(S.prijsNegatiefZon('12:00', '15:00')));
      expect(
          PriceAdviceCard.lines(a, isToday: true, nowUtc: _at(3, 8)),
          isNot(contains(S.prijsNegatiefZon('12:00', '15:00'))));
    });

    test('not once it is over', () {
      expect(PriceAdviceCard.negativeInSun(a, sun, _at(3, 15, 30)), isEmpty);
    });
  });

  group('§1.11 the feed-in value per hour (Germany, Denmark)', () {
    const f = AllInFormula(
        taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 19, currency: 'EUR');

    test('the gap of an hour: own price minus the exchange price', () {
      final hours = rankHours(_day(List.filled(24, 100)));
      // (0.10 + 0.10 + 0.02) × 1.19 − 0.10 = 0.1618
      expect(hourlyGapOf(hours, f), closeTo(0.1618, 1e-9));
    });

    test('below zero in the sun window the gap is larger', () {
      final hours = rankHours(_day([
        for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? -50.0 : 100.0,
      ]));
      final inSun =
          hourlyGapOf(hours, f, fromUtc: _at(3, 11), toUtc: _at(3, 15))!;
      // (−0.05 + 0.12) × 1.19 + 0.05 = 0.1333
      expect(inSun, closeTo(0.1333, 1e-9));
      expect(hourlyGapOf(const [], f), isNull);
    });

    // R11B (review 11, #14): against an ordinary moment (07–22), with the
    // exchange price of the sunny hours weighed by the sun.
    test('against an ordinary moment, weighed by the sun', () {
      final hours = rankHours(_day([
        for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? -50.0 : 100.0,
      ]));
      // Buy: 07–22, 11 hours at 100 and 4 at −50 (all-in each).
      const at100 = (0.10 + 0.10 + 0.02) * 1.19;
      const atMinus = (-0.05 + 0.10 + 0.02) * 1.19;
      const buy = (11 * at100 + 4 * atMinus) / 15;
      // Fed in only from 11 to 15, all at −50: −0.05 whatever the weight.
      final g = hourlyGapOf(hours, f,
          fromUtc: _at(3, 11),
          toUtc: _at(3, 15),
          ordinaryFromUtc: _at(3, 7),
          ordinaryToUtc: _at(3, 22),
          sunKw: (h) => h.startUtc == _at(3, 12) ? 3 : 1)!;
      expect(g, closeTo(buy + 0.05, 1e-9));
      // The weight counts when the exchange price differs per hour.
      final mixed = rankHours(_day([
        for (var h = 0; h < 24; h++) h == 12 ? 0.0 : 100.0,
      ]));
      final w = hourlyGapOf(mixed, f,
          fromUtc: _at(3, 11),
          toUtc: _at(3, 13),
          ordinaryFromUtc: _at(3, 7),
          ordinaryToUtc: _at(3, 22),
          sunKw: (h) => h.startUtc == _at(3, 12) ? 3 : 1)!;
      final b2 = (14 * at100 + (0.10 + 0.02) * 1.19) / 15;
      // Exchange: (1 × 0.10 + 3 × 0.0) / 4 = 0.025.
      expect(w, closeTo(b2 - 0.025, 1e-9));
    });

    Settings de() => Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        dynamicContract: true,
        exportHourly: true,
        allInFormula: f,
        ownTariff:
            const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));

    test('without the day\'s gap: kWh, no amount from a fixed price', () {
      final s = de();
      expect(s.exportHourlyHere, isTrue);
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.hourly);
      // Switched off: the own tariff as before.
      s.exportHourly = false;
      expect(s.savings.gap!.low, closeTo(0.27, 1e-9));
    });

    test('with today\'s gap: that amount, today only', () {
      final s = de()
        ..hourlyGap = 0.16
        ..hourlyGapDay = '2026-11-03';
      withClock(Clock.fixed(_at(3, 9)), () {
        final c = s.savings;
        expect(c.own, isTrue);
        expect(c.gap!.low, 0.16);
        expect(moneyBasis(c, s).single.text,
            S.somUurTerug(perKwhText('EUR', 0.16)));
        expect(s.savingsAt(DateTime(2026, 10, 3)).none, NoMoney.hourly);
      });
      withClock(Clock.fixed(_at(4, 9)), () {
        expect(s.savings.gap, isNull);
      });
    });

    test('stored and read back', () {
      final back = Settings.fromJson(de().toJson());
      expect(back.exportHourly, isTrue);
      expect(Settings(placeName: 'x', lat: 1, lon: 1).toJson(),
          isNot(contains('exportHourly')));
    });
  });

  group('§1.42 feed-in costs as a fixed amount', () {
    test('a fixed amount never counts per kWh', () {
      const t = OwnTariff(
          price: 0.25,
          export: 0.06,
          exportCost: 0.12,
          exportCostFixed: true,
          currency: 'EUR');
      expect(t.gap, closeTo(0.19, 1e-9));
      expect(t.gapWhileNetting, isNull);
      final back = OwnTariff.fromJson(t.toJson())!;
      expect(back.exportCostFixed, isTrue);
      expect(back.exportCost, isNull);
      expect(back.gap, closeTo(0.19, 1e-9));
    });

    test('per kWh as before', () {
      const t = OwnTariff(
          price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
      expect(t.gap, closeTo(0.31, 1e-9));
      expect(t.gapWhileNetting, 0.12);
      expect(t.toJson(), isNot(contains('exportCostFixed')));
    });

    test('from the fields: the typed amount is dropped when fixed', () {
      final t = tariffFromFields('0,25', '0,06', 'EUR',
          exportCost: '0,12', exportCostFixed: true)!;
      expect(t.exportCost, isNull);
      expect(t.exportCostFixed, isTrue);
      // Where the costs are not asked, the answer is not stored.
      expect(
          tariffFromFields('0,25', '0,06', 'EUR', exportCostFixed: true)!
              .exportCostFixed,
          isFalse);
    });

    testWidgets('the fields: the choice, the sentence, no amount field',
        (t) async {
      final price = TextEditingController(text: '0,25');
      final export = TextEditingController(text: '0,06');
      final cost = TextEditingController();
      var fixed = false;
      await _pump(
          t,
          StatefulBuilder(
              builder: (context, setState) => TariffFields(
                  price: price,
                  export: export,
                  currency: 'EUR',
                  exportCost: cost,
                  costFixed: fixed,
                  onCostFixed: (v) => setState(() => fixed = v))));
      // §7.8: one short line per field, the long text behind (i).
      expect(find.text(S.tariefStaatOp), findsNWidgets(3));
      expect(find.text(S.tariefPrijsVraag), findsNothing);
      expect(find.textContaining('Deel het door'), findsNothing);
      expect(find.byKey(const ValueKey('tarief_kosten')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('tarief_kosten_vast')));
      await t.pumpAndSettle();
      expect(fixed, isTrue);
      expect(find.byKey(const ValueKey('tarief_kosten')), findsNothing);
      expect(find.text(S.tariefKostenVastUitleg), findsOneWidget);
      // The long question after a tap on (i).
      await t.tap(find.byKey(const ValueKey('tarief_prijs_info')));
      await t.pumpAndSettle();
      expect(find.text(S.tariefPrijsVraag), findsOneWidget);
    });
  });

  group('§1.43 the dishwasher heats twice', () {
    /// A day with [hours] of strong sun from 10:00 UTC, in quarters.
    DayPlan plan(double hours) {
      final d = DateTime.utc(2026, 11, 20);
      final steps = <WeatherStep>[];
      final ac = <double>[];
      for (var q = 0; q < 96; q++) {
        final h = q / 4;
        final on = h >= 10 && h < 10 + hours;
        steps.add(WeatherStep(
            startUtc: d.add(Duration(minutes: 15 * q)),
            duration: const Duration(minutes: 15),
            ghi: on ? 400 : (h > 8 && h < 15 ? 30 : 0),
            dni: 0,
            dhi: 100,
            temperatureC: 8,
            windMs: 2));
        ac.add(on ? 3.2 : (h > 8 && h < 15 ? 0.1 : 0));
      }
      return buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer, Appliance.dishwasher],
          someoneHome: true);
    }

    test('a start near the end of a short window is left out', () {
      // The dishwasher would start at 11:00 in a window until 13:00: its
      // rinse and drying heat (over 60% of the run) would come after the
      // sun. Before, the start in the window was enough.
      // Group L (round 3): in the fixed order (washer first), as the
      // rule was made for.
      debugPlanOrderOnly = true;
      final p = plan(3);
      debugPlanOrderOnly = false;
      expect([for (final r in p.runs) r.appliance.id], [Appliance.washer.id]);
      expect(p.skipped[Appliance.dishwasher.id], SkipReason.heatsAfterSun);
      // Since group L the other order is tried too: the dishwasher at the
      // window's start, its rinse still in the sun, the washer after it.
      final both = plan(3);
      expect([for (final r in both.runs) r.appliance.id],
          [Appliance.dishwasher.id, Appliance.washer.id]);
      expect(both.runs.first.startUtc, both.windowStartUtc);
    });

    test('with room for the whole run it is planned as before', () {
      final p = plan(4);
      expect([for (final r in p.runs) r.appliance.id],
          [Appliance.washer.id, Appliance.dishwasher.id]);
      expect(p.skipped, isEmpty);
    });
  });

  group('§1.44 the washing outside', () {
    DayData day(DateTime dayUtc, {double temp = 20}) => DayData(
        DateTime(dayUtc.year, dayUtc.month, dayUtc.day),
        _steps(dayUtc, temp: temp),
        const [],
        _sunny,
        null);

    test('not in November, however sunny', () {
      final d = DateTime.utc(2026, 11, 12);
      expect(
          washingWeather(day(d, temp: 13),
              latitude: 52, nowUtc: d.add(const Duration(hours: 7))),
          isFalse);
    });

    test('the dark months, north and south', () {
      expect(darkMonth(11, southern: false), isTrue);
      expect(darkMonth(2, southern: false), isTrue);
      expect(darkMonth(3, southern: false), isFalse);
      expect(darkMonth(6, southern: true), isTrue);
      expect(darkMonth(12, southern: true), isFalse);
    });

    test('in June: with five hours of daylight left, not with three', () {
      final d = DateTime.utc(2026, 6, 12);
      expect(
          washingWeather(day(d),
              latitude: 52, nowUtc: d.add(const Duration(hours: 9))),
          isTrue);
      expect(
          washingWeather(day(d),
              latitude: 52, nowUtc: d.add(const Duration(hours: 17))),
          isFalse);
      expect(
          washingWeather(day(d, temp: 9),
              latitude: 52, nowUtc: d.add(const Duration(hours: 9))),
          isFalse);
    });

    test('weak low sun does not count as drying hours (P038-1)', () {
      // Far north at midsummer: real sun until 19:00, then only low sun
      // (60 W/m²) until midnight. Five hours of ghi > 0 are left at
      // 19:00, but none of them dries washing.
      final d = DateTime.utc(2026, 6, 21);
      final steps = [
        for (var h = 0; h < 24; h++)
          _step(d.add(Duration(hours: h)),
              h >= 6 && h < 19 ? 500 : 60,
              temp: 20),
      ];
      final dd = DayData(DateTime(2026, 6, 21), steps, const [], _sunny, null);
      expect(
          washingWeather(dd,
              latitude: 69.65, nowUtc: d.add(const Duration(hours: 19))),
          isFalse);
      expect(
          washingWeather(dd,
              latitude: 69.65, nowUtc: d.add(const Duration(hours: 12))),
          isTrue);
    });
  });

  group('§8.2 the car on a mixed day', () {
    final d = DateTime.utc(2026, 6, 12);
    final steps = _steps(d);
    final residual = [
      for (var h = 0; h < 24; h++) h >= 10 && h < 14 ? 1.8 : 0.0,
    ];

    test('a window when the minimum current is there for an hour', () {
      final ev = evAdvice(
          steps: steps,
          residual: residual,
          verdict: DayVerdict.wisselend,
          phases: 1,
          maxAmps: 16);
      expect(ev, isNotNull);
      expect(ev!.amps, greaterThanOrEqualTo(kEvMinAmps));
      expect(evPartGrid(DayVerdict.wisselend), isTrue);
      expect(evPartGrid(DayVerdict.zonnig), isFalse);
    });

    test('too little for the minimum: still none', () {
      expect(
          evAdvice(
              steps: steps,
              residual: List.filled(24, 1.0),
              verdict: DayVerdict.wisselend,
              phases: 1,
              maxAmps: 16),
          isNull);
    });

    test('a stored max below 6 A gives no advice instead of a crash', () {
      expect(
          evAdvice(
              steps: steps,
              residual: residual,
              verdict: DayVerdict.wisselend,
              phases: 1,
              maxAmps: 4),
          isNull);
    });
  });

  group('§1.39, §8.1, §8.5 the car and boiler card', () {
    final d = DateTime.utc(2026, 6, 12);
    DayData data(DayVerdict verdict) => DayData(
        DateTime(2026, 6, 12),
        const [],
        const [],
        DayPlan(
            verdict: verdict,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 3,
            runs: const []),
        null,
        hasForecast: false,
        ev: FlexAdvice(
            fromUtc: d.add(const Duration(hours: 8)),
            toUtc: d.add(const Duration(hours: 14)),
            amps: 7,
            kwh: 9));
    Settings s({bool home = true, int? kwh}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        someoneHome: home,
        evPhases: 1,
        evKwh: kwh);

    testWidgets('someone home: the sun window, and the rest of the charge',
        (t) async {
      await withClock(Clock.fixed(d.add(const Duration(hours: 5))), () async {
        double? asked;
        await _pump(
            t,
            FlexCard(
                data: data(DayVerdict.zonnig),
                settings: s(kwh: 40),
                evRest: (rest, _) {
                  asked = rest;
                  return S.autoRest('31', from: '01:00', to: '06:00');
                }));
        await t.pump();
        // P005-3: 6 hours at 7 A on 1 phase put ± 9 kWh into the car
        // after charging losses (evKwhIn), as much as the sun gives: 31 to go.
        expect(asked, 31);
        expect(find.textContaining('van 10:00 tot 16:00'), findsOneWidget);
        expect(
            find.textContaining(
                S.autoRest('31', from: '01:00', to: '06:00')),
            findsOneWidget);
        expect(S.autoRest('31', from: '01:00', to: '06:00'),
            allOf(startsWith('De rest ('), endsWith('van 01:00 tot 06:00.')));
        expect(find.textContaining(S.autoDeelsNet), findsNothing);
      });
    });

    testWidgets('the grid part of the window is in the car already (P005-3)',
        (t) async {
      // 6 h at 7 A on 3 phases: ± 29 kWh into the car, 9 from the sun. A
      // usual charge of 20 kWh is full: no rest line.
      await withClock(Clock.fixed(d.add(const Duration(hours: 5))), () async {
        await _pump(
            t,
            FlexCard(
                data: data(DayVerdict.wisselend),
                settings: s(kwh: 20)..evPhases = 3,
                evRest: (_, _) => fail('the car is full')));
        await t.pump();
        expect(find.textContaining(S.autoDeelsNet), findsOneWidget);
      });
    });

    testWidgets('"Weet ik niet" for the charge: the night line stays (P005-1)',
        (t) async {
      await withClock(Clock.fixed(d.add(const Duration(hours: 5))), () async {
        await _pump(
            t,
            FlexCard(
                data: data(DayVerdict.wisselend),
                settings: s(),
                evPrice: 'Auto: laad van 23:00 tot 07:00.'));
        await t.pump();
        expect(find.textContaining('van 10:00 tot 16:00'), findsOneWidget);
        expect(find.textContaining('Auto: laad van 23:00 tot 07:00.'),
            findsOneWidget);
      });
    });

    testWidgets('a mixed day: "een deel komt van het net"', (t) async {
      await withClock(Clock.fixed(d.add(const Duration(hours: 5))), () async {
        await _pump(
            t, FlexCard(data: data(DayVerdict.wisselend), settings: s()));
        await t.pump();
        expect(find.textContaining(S.autoDeelsNet), findsOneWidget);
      });
    });

    testWidgets('nobody home that day: the cheap hours, the sun as a question',
        (t) async {
      await withClock(Clock.fixed(d.add(const Duration(hours: 5))), () async {
        await _pump(
            t,
            FlexCard(
                data: data(DayVerdict.zonnig),
                settings: s(home: false, kwh: 40),
                evPrice: 'Auto: laad van 23:00 tot 05:00.',
                evRest: (_, _) => fail('no rest line on a day away')));
        await t.pump();
        expect(find.textContaining('Auto: laad van 23:00 tot 05:00.'),
            findsOneWidget);
        expect(
            find.textContaining(S.autoNietThuis('10:00', '16:00', 7)),
            findsOneWidget);
        expect(find.textContaining('laadstroom'), findsNothing,
            reason: 'not the plain sun advice');
      });
    });

    test('the heat pump\'s line names its hot-water program', () {
      expect(S.warmtepompProgramma('11:00', '15:00'),
          contains('warmwaterprogramma van je warmtepomp'));
      expect(S.boilerWarmtepomp, contains('eigen tijdprogramma'));
    });
  });

  group('§8.3 the charger that picks its own hours', () {
    test('stored with no phases, and read back', () {
      final s = Settings(placeName: 'x', lat: 1, lon: 1, evSelf: true);
      expect(s.toJson()['evSelf'], isTrue);
      final back = Settings.fromJson(s.toJson());
      expect(back.evSelf, isTrue);
      expect(back.evPhases, 0);
      // Phases chosen: not "regelt het zelf".
      final j = {...s.toJson(), 'evPhases': 3};
      expect(Settings.fromJson(j).evSelf, isFalse);
      expect(Settings(placeName: 'x', lat: 1, lon: 1).toJson(),
          isNot(contains('evSelf')));
    });
  });

  group('§8.6 the heat pump by the day\'s temperature', () {
    test('nothing from 18 °C, everything at frost, a line between', () {
      expect(heatingTempShare(18), 0);
      expect(heatingTempShare(25), 0);
      expect(heatingTempShare(0), 1);
      expect(heatingTempShare(-5), 1);
      expect(heatingTempShare(9), closeTo(0.5, 1e-9));
      expect(heatingTempShare(12), lessThan(heatingTempShare(-5)));
    });

    test('the daytime mean, only real temperatures', () {
      final d = DateTime.utc(2026, 11, 12);
      expect(daytimeMeanTemp(_steps(d, temp: 12)), 12);
      expect(
          daytimeMeanTemp([_step(d, 300, temp: 12, known: false)]), isNull);
      expect(daytimeMeanTemp([_step(d, 0, temp: 12)]), isNull);
    });

    test('a mild November day takes less than a day of frost', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..heatPumpKw = 2.0;
      final day = DateTime(2026, 11, 12);
      final d = DateTime.utc(2026, 11, 12);
      final mild = s.heatingLoadKwFor(day, _steps(d, temp: 12));
      final frost = s.heatingLoadKwFor(day, _steps(d, temp: -5));
      expect(mild, closeTo(2.0 / 3, 1e-9));
      expect(frost, 2.0);
      // Without a temperature: the month, as before.
      expect(s.heatingLoadKwFor(day, const []), s.heatingLoadKwOn(day));
      expect(
          Settings(placeName: 'x', lat: 1, lon: 1)
              .heatingLoadKwFor(day, _steps(d, temp: -5)),
          0);
    });
  });

  group('§7.3 the calm netting line', () {
    testWidgets('one shape, no countdown', (t) async {
      await withClock(Clock.fixed(_at(12, 9)), () async {
        final s = Settings(
            country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
        final end = DateTime(2027, 1, 1);
        for (final quiet in [true, false]) {
          await _pump(t, SalderingLine(end: end, settings: s, quiet: quiet));
          expect(find.text(S.salderingStraks(end)), findsOneWidget);
          expect(findIcon(Icons.chevron_right), findsOneWidget);
          expect(find.textContaining('nog'), findsNothing);
        }
        expect(S.salderingStraks(end), startsWith('Vanaf 1 januari krijg je minder'));
      });
    });
  });

  group('the new texts in every language', () {
    for (final lang in AppLanguage.values) {
      test(lang.name, () {
        final s = Strings.of(lang);
        final end = DateTime(2027, 1, 1);
        final texts = [
          s.salderingStraks(end),
          s.prijsPiek('17:00–21:00', isToday: true),
          s.prijsPiek('17:00–21:00', isToday: false),
          s.prijsVlak(isToday: true),
          s.prijsVlak(isToday: false),
          s.prijsNegatiefZon('12:00', '15:00'),
          s.uurWilIk,
          s.contractCheckAuto,
          s.tariefStaatOp,
          s.tariefResultaat('€0,25'),
          s.exportPerUur,
          s.exportPerUurUitleg,
          s.uurTerugGeenBedrag,
          s.somUurTerug('€0,16'),
          s.tariefKostenHoe,
          s.tariefKostenPerKwh,
          s.tariefKostenVast,
          s.tariefKostenVastUitleg,
          s.autoRest('31'),
          s.autoRest('31', from: '01:00', to: '06:00'),
          s.autoDeelsNet,
          s.autoZelf,
          s.warmtepompProgramma('11:00', '15:00'),
          s.warmtepompTemperatuur,
          s.autoNietThuis('10:00', '16:00', 7),
          s.boilerWarmtepomp,
        ];
        for (final x in texts) {
          expect(x.trim(), isNotEmpty);
          expect(x, isNot(matches(RegExp(r'\bnull\b'))));
          expect(x, isNot(contains(r'$')));
        }
        expect(s.prijsPiek('17:00–21:00', isToday: true), contains('17:00'));
        expect(s.prijsNegatiefZon('12:00', '15:00'), contains('15:00'));
        expect(s.tariefResultaat('€0,25'), contains('0,25'));
        expect(s.somUurTerug('€0,16'), contains('0,16'));
        expect(s.autoRest('31'), contains('31'));
        expect(s.autoRest('31', from: '01:00', to: '06:00'), contains('06:00'));
        expect(s.warmtepompProgramma('11:00', '15:00'), contains('11:00'));
        expect(s.warmtepompTemperatuur, contains('18'));
        expect(s.autoNietThuis('10:00', '16:00', 7), contains('16:00'));
        expect(s.autoNietThuis('10:00', '16:00', 7), contains('7'));
        expect(s.prijsPiek('x', isToday: true),
            isNot(s.prijsPiek('x', isToday: false)));
      });
    }
  });
}
