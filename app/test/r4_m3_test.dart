// Review 4 (internal notes), build agent r4-m3:
// #44 the own all-in price for hourly prices, #41 the NL export preview,
// #51 the balcony trial and the price map, and prices per kWh written
// with two decimals in the contract comparison.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/why_text.dart' show perKwhText;
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today.dart';

Widget _app(Widget home, {bool scroll = true}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: scroll ? Scaffold(body: SingleChildScrollView(child: home)) : home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home(
        {Country country = Country.de,
        bool panels = false,
        bool dynamic = true,
        AllInFormula? allIn}) =>
    Settings(
        country: country,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: panels,
        contract: dynamic ? const Contract(kind: ContractKind.dynamic) : null,
        dynamicContract: dynamic,
        allInFormula: allIn);

const _f = AllInFormula(
    taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');

/// A day of hours from [startUtc], each with the exchange price of [eur]
/// (EUR per MWh) and the rank of [ranks].
List<PriceHour> _hours(DateTime startUtc, List<double> eur,
        [List<PriceRank>? ranks]) =>
    [
      for (var i = 0; i < eur.length; i++)
        PriceHour(
            startUtc: startUtc.add(Duration(hours: i)),
            endUtc: startUtc.add(Duration(hours: i + 1)),
            mean: eur[i],
            rank: ranks?[i] ?? PriceRank.normal),
    ];

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('#44 own all-in price', () {
    test('the formula: (exchange + tax + markup) × (1 + VAT)', () {
      // 100 EUR/MWh = 0.10 per kWh: (0.10 + 0.10 + 0.02) × 1.21.
      expect(_f.perKwh(100), closeTo(0.2662, 1e-9));
      // Below zero the exchange price lowers the sum, as on a bill.
      expect(_f.perKwh(-50), closeTo((0.07) * 1.21, 1e-9));
    });

    test('kept in the settings JSON; only whole and sane formulas', () {
      final s = _home(allIn: _f)..exportedKwhLastYear = 2600;
      final back = Settings.fromJson(s.toJson());
      expect(back.allInFormula, _f);
      expect(back.exportedKwhLastYear, 2600);
      expect(AllInFormula.fromJson({'c': 'EUR', 'tax': 0.1, 'markup': 0.02}),
          isNull);
      expect(
          AllInFormula.fromJson(
              {'c': 'EUR', 'tax': 0.1, 'markup': 0.02, 'vat': 80}),
          isNull);
      expect(
          AllInFormula.fromJson(
              {'c': 'EUR', 'tax': -1, 'markup': 0.02, 'vat': 21}),
          isNull);
      final j = s.toJson()..['exportedKwh'] = -3;
      expect(Settings.fromJson(j).exportedKwhLastYear, isNull);
      // Not stored when not set.
      expect(_home().toJson().containsKey('allIn'), isFalse);
      expect(_home().toJson().containsKey('exportedKwh'), isFalse);
    });

    test('only in EUR (the exchange prices are in EUR)', () {
      expect(_home(allIn: _f).allInHere, _f);
      // Denmark pays in kroner: no money from the formula.
      final dk = _home(country: Country.dk, allIn: _f);
      expect(dk.currency, isNot('EUR'));
      expect(dk.allInHere, isNull);
      // A formula typed in another currency does not count.
      const sek = AllInFormula(
          taxPerKwh: 0.4, markupPerKwh: 0.1, vatPercent: 25, currency: 'SEK');
      expect(_home(allIn: sek).allInHere, isNull);
    });

    test('a run costs its kWh at the all-in price of its hours', () {
      final start = DateTime.utc(2026, 11, 9, 1);
      final hours = _hours(start, [50, 50, 50, 50]);
      final cost = allInRunCost('wasmachine', start,
          const Duration(hours: 2), 0.65, hours, _f);
      // Every hour the same: 0.65 kWh × (0.05 + 0.12) × 1.21.
      expect(cost, closeTo(0.65 * 0.17 * 1.21, 1e-9));
      // An hour without a price: no amount.
      expect(
          allInRunCost('wasmachine', start.add(const Duration(hours: 3)),
              const Duration(hours: 2), 0.65, hours, _f),
          isNull);
      expect(allInMean(hours, _f), closeTo(0.17 * 1.21, 1e-9));
      expect(allInMean(const [], _f), isNull);
    });

    testWidgets('the formula screen saves only a whole formula',
        (t) async {
      _freshPrefs();
      final s = _home();
      await t.pumpWidget(
          _app(AllInFormulaScreen(settings: s), scroll: false));
      await t.enterText(find.byKey(const ValueKey('allin_belasting')), '0,10');
      await t.enterText(find.byKey(const ValueKey('allin_opslag')), '0,02');
      await t.pump();
      expect(s.allInFormula, isNull);
      expect(find.byKey(const ValueKey('allin_voorbeeld')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('allin_btw')), '21');
      await t.pump();
      expect(s.allInFormula, _f);
      final example = t
          .widget<Text>(find.byKey(const ValueKey('allin_voorbeeld')))
          .data!;
      // 0.10 exchange → 0.2662 → "€ 0,27".
      expect(example, contains('0,27'));
      expect(example, isNot(contains('0,266')));
      // All fields empty: removed.
      for (final k in ['allin_belasting', 'allin_opslag', 'allin_btw']) {
        await t.enterText(find.byKey(ValueKey(k)), '');
      }
      await t.pump();
      expect(s.allInFormula, isNull);
    });

    testWidgets('a wrong VAT percentage says why in words, not only with '
        'a red line', (t) async {
      _freshPrefs();
      final s = _home();
      await t.pumpWidget(
          _app(AllInFormulaScreen(settings: s), scroll: false));
      await t.enterText(find.byKey(const ValueKey('allin_btw')), '75');
      await t.pump();
      expect(find.text(S.btwFout), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('allin_btw')), '21');
      await t.pump();
      expect(find.text(S.btwFout), findsNothing);
    });

    testWidgets('P020-0: the screen refuses what the stored formula would '
        'drop, and says what was meant', (t) async {
      _freshPrefs();
      final s = _home();
      await t.pumpWidget(
          _app(AllInFormulaScreen(settings: s), scroll: false));
      // "11,5" (cents or øre from the bill) is above the limit.
      await t.enterText(find.byKey(const ValueKey('allin_belasting')), '11,5');
      await t.enterText(find.byKey(const ValueKey('allin_opslag')), '0,02');
      await t.enterText(find.byKey(const ValueKey('allin_btw')), '21');
      await t.pump();
      expect(s.allInFormula, isNull);
      expect(find.textContaining('0,115'), findsOneWidget);
      // Within the limit: kept, and read back after a restart.
      await t.enterText(find.byKey(const ValueKey('allin_belasting')), '0,115');
      await t.pump();
      expect(s.allInFormula, isNotNull);
      expect(AllInFormula.fromJson(s.allInFormula!.toJson()),
          s.allInFormula);
      expect(
          AllInFormula.fromJson(const {
            'c': 'DKK',
            'tax': 11.5,
            'markup': 0.0,
            'vat': 25.0,
          }),
          isNull);
    });

    testWidgets('25.6.1: an amount that is probably cents gets the hint, '
        'but is kept', (t) async {
      _freshPrefs();
      final s = _home();
      await t.pumpWidget(
          _app(AllInFormulaScreen(settings: s), scroll: false));
      await t.enterText(find.byKey(const ValueKey('allin_belasting')), '1,5');
      await t.enterText(find.byKey(const ValueKey('allin_opslag')), '0,30');
      await t.enterText(find.byKey(const ValueKey('allin_btw')), '21');
      await t.pump();
      expect(find.textContaining('0,015'), findsOneWidget);
      expect(find.textContaining('0,003'), findsNothing);
      expect(s.allInFormula?.taxPerKwh, 1.5);
      // Danish crowns: 1,5 kr is a normal amount, no hint.
      _freshPrefs();
      final dk = _home(country: Country.dk);
      await t.pumpWidget(
          _app(AllInFormulaScreen(settings: dk), scroll: false));
      await t.enterText(find.byKey(const ValueKey('allin_belasting')), '1,5');
      await t.pump();
      expect(find.textContaining('0,015'), findsNothing);
    });

    testWidgets('the comparison writes money with two decimals', (t) async {
      _freshPrefs();
      await t.pumpWidget(_app(ContractCompareCard(
          settings: _home(), onOpenTariff: () async {})));
      await _settle(t);
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,25');
      await t.enterText(find.byKey(const ValueKey('vergelijk_b')), '0,30');
      await t.pump();
      final text = t
          .widget<Text>(find.byKey(const ValueKey('vergelijk_uitkomst')))
          .data!;
      expect(text, contains('€ 0,05'));
      expect(text, isNot(contains('0,050')));
      // Below a cent: three decimals, so it does not read "€ 0,00".
      await t.enterText(find.byKey(const ValueKey('vergelijk_b')), '0,254');
      await t.pump();
      expect(
          t
              .widget<Text>(find.byKey(const ValueKey('vergelijk_uitkomst')))
              .data!,
          contains('0,004'));
      // The way to the own formula (EUR); the average from it only with
      // a formula.
      expect(find.byKey(const ValueKey('vergelijk_formule_open')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('vergelijk_formule')), findsNothing);
    });

    test('perKwhMoney: two decimals, three below a cent', () {
      expect(perKwhMoney('EUR', 0.05), '€ 0,05');
      expect(perKwhMoney('EUR', 0.2662), '€ 0,27');
      expect(perKwhMoney('EUR', 0.004), '€ 0,004');
      expect(perKwhMoney('JPY', 31.4), isNot(contains(',')));
      // P060-3: the same digits as the why texts.
      expect(perKwhMoney('EUR', 0.045), perKwhText('EUR', 0.045));
      expect(perKwhMoney('EUR', 0.045), contains('0,045'));
    });
  });

  group('#41 export preview (NL)', () {
    test('runs a week and the kWh they take off a year', () {
      expect(
          exportPreview(exportedKwh: null, runs: 8, kwh: 5, days: 28), isNull);
      // 8 runs in 28 days: 2 a week; 5 kWh in 28 days ≈ 65 kWh a year.
      final p = exportPreview(exportedKwh: 2600, runs: 8, kwh: 5, days: 28)!;
      expect(p.runsPerWeek, 2);
      expect(p.lessKwhPerYear, closeTo(5 / 28 * 365, 1e-9));
      // Too few days, or no runs: no rate (only the export itself).
      expect(
          exportPreview(exportedKwh: 2600, runs: 3, kwh: 2, days: 4)!
              .runsPerWeek,
          0);
      expect(
          exportPreview(exportedKwh: 2600, runs: 0, kwh: 0, days: 28)!
              .runsPerWeek,
          0);
      // Never more than what was exported.
      expect(
          exportPreview(exportedKwh: 100, runs: 28, kwh: 50, days: 28)!
              .lessKwhPerYear,
          100);
    });

    test('the last four weeks of the log, or fewer days from its start', () {
      final today = DateTime(2026, 11, 9);
      final r = recentSunRuns(
          ['2026-11-01|wasmachine', '2026-11-08|vaatwasser', '2026-09-01|x'],
          today,
          (id) => 1.0);
      expect(r.runs, 2);
      expect(r.kwh, 2);
      expect(r.days, exportPreviewDays);
      final short = recentSunRuns(['2026-11-03|wasmachine'], today, (_) => 1);
      expect(short.days, 7);
      expect(recentSunRuns(const [], today, (_) => 1).runs, 0);
    });

    testWidgets('on the overview for NL panel owners only', (t) async {
      _freshPrefs();
      final s = _home(country: Country.nl, panels: true, dynamic: false);
      final log = SunLog([
        for (var d = 1; d <= 8; d++)
          '2026-11-0$d|${d.isEven ? 'wasmachine' : 'vaatwasser'}',
      ]);
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 9, 11)), () async {
        await t.pumpWidget(_app(SavingsScreen(settings: s, log: log),
            scroll: false));
        await _settle(t);
        // Review 6, §3.31 (R3-D): no field in the middle of the figures:
        // one line with the way to Settings ("Stroom en prijs").
        final link = find.byKey(const ValueKey('voorproef_invullen'));
        await t.scrollUntilVisible(link, 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.byKey(const ValueKey('voorproef_kwh')), findsNothing);
        expect(find.text(S.exportWeetJe), findsOneWidget);
        expect(find.text(S.invullen), findsOneWidget);
        expect(find.byKey(const ValueKey('voorproef_tekst')), findsNothing);
      });
      s.exportedKwhLastYear = 2600;
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 9, 11)), () async {
        await t.pumpWidget(_app(
            SavingsScreen(key: UniqueKey(), settings: s, log: log),
            scroll: false));
        await _settle(t);
        await t.scrollUntilVisible(
            find.byKey(const ValueKey('voorproef_tekst')), 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.text(S.exportWeetJe), findsNothing);
        expect(find.text(S.voorproefTekst('2600')), findsOneWidget);
        expect(find.byKey(const ValueKey('voorproef_minder')), findsOneWidget);
        expect(find.text(S.voorproefStaffels), findsOneWidget);
        // Fixer 46 (r120): "Aanpassen" after the figures it changes.
        expect(
            t.getTopLeft(find.byKey(const ValueKey('voorproef_invullen'))).dy,
            greaterThan(t
                .getTopLeft(find.byKey(const ValueKey('voorproef_tekst')))
                .dy));
      });
      // Germany: not shown.
      await t.pumpWidget(_app(
          SavingsScreen(
              key: UniqueKey(),
              settings: _home(panels: true, dynamic: false),
              log: SunLog(const [])),
          scroll: false));
      await _settle(t);
      expect(find.byKey(const ValueKey('voorproef')), findsNothing);
    });
  });

  group('#51 balcony trial and price map', () {
    test('the trial set: more with a bigger inverter, nothing changes', () {
      final small = typicalYearKwh(
          balconySystem(watts: 300, azimuthDeg: 180, tiltDeg: 30), 52.5, 13.4);
      final big = typicalYearKwh(
          balconySystem(watts: 800, azimuthDeg: 180, tiltDeg: 30), 52.5, 13.4);
      expect(small, greaterThan(100));
      expect(big, greaterThan(small));
      // 860 Wp in Berlin: well under 1000 kWh a year.
      expect(big, lessThan(1000));
    });

    test('a day of steps gives kWh; half a day gives none', () {
      final day = DateTime(2026, 6, 21);
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: DateTime.utc(2026, 6, 20, 22).add(Duration(hours: h)),
              duration: const Duration(hours: 1),
              ghi: 500,
              dni: 400,
              dhi: 150,
              temperatureC: 20,
              windMs: 2),
      ];
      final system = balconySystem(watts: 800, azimuthDeg: 180, tiltDeg: 90);
      final kwh = balconyDayKwh(system, steps, day, 52.5, 13.4);
      expect(kwh, isNotNull);
      expect(kwh!, greaterThan(0));
      expect(balconyDayKwh(system, steps.take(10).toList(), day, 52.5, 13.4),
          isNull);
    });

    testWidgets('the trial screen changes no settings', (t) async {
      _freshPrefs();
      final s = _home();
      final before = s.toJson().toString();
      await t.pumpWidget(_app(BalconyTrialScreen(settings: s), scroll: false));
      await _settle(t);
      expect(find.text(S.balkonTitel(800)), findsOneWidget);
      // The screen grew since this test was written: the year figure
      // is below the fold of the list, which builds it only when seen.
      final year = find.byKey(const ValueKey('balkon_jaar'));
      await t.scrollUntilVisible(year, 200,
          scrollable: find.byType(Scrollable).first);
      expect(year, findsOneWidget);
      final first = t.widget<Text>(year).data;
      final dir = find.byKey(const ValueKey('balkon_richting_2'));
      await t.ensureVisible(dir);
      await t.pump();
      await t.tap(dir);
      await t.pump();
      await t.scrollUntilVisible(year, 200,
          scrollable: find.byType(Scrollable).first);
      expect(t.widget<Text>(year).data, isNot(first));
      expect(s.toJson().toString(), before);
    });

    test('the cheap and dear stretches, for the screen reader', () {
      final start = DateTime.utc(2026, 11, 9, 0); // 01:00 in Amsterdam
      final ranks = [
        PriceRank.cheap, PriceRank.cheap, PriceRank.normal,
        PriceRank.expensive, PriceRank.cheap,
      ];
      final h = _hours(start, [1, 2, 3, 4, 5], ranks);
      expect(rankSpans(h, PriceRank.cheap).length, 2);
      expect(rankSpans(h, PriceRank.expensive).length, 1);
      expect(rankSpans(h, PriceRank.cheap).first, contains('01:00'));
      final r = allInRange(h, _f)!;
      expect(r.low, closeTo(_f.perKwh(1), 1e-9));
      expect(r.high, closeTo(_f.perKwh(5), 1e-9));
    });

    testWidgets('the price map: no amounts without the own formula',
        (t) async {
      final start = DateTime.utc(2026, 11, 8, 23);
      final h = _hours(start, [for (var i = 0; i < 24; i++) i * 5.0], [
        for (var i = 0; i < 24; i++)
          i < 6 ? PriceRank.cheap : (i >= 18 ? PriceRank.expensive : PriceRank.normal)
      ]);
      await t.pumpWidget(_app(PriceStrip(
          settings: _home(),
          hours: h,
          isToday: false,
          onFormulaChanged: () {})));
      expect(find.byKey(const ValueKey('stroomkaart')), findsOneWidget);
      expect(find.byKey(const ValueKey('stroomkaart_bereik')), findsNothing);
      expect(find.textContaining('€'), findsNothing);
      await t.pumpWidget(_app(PriceStrip(
          key: UniqueKey(),
          settings: _home(allIn: _f),
          hours: h,
          isToday: false,
          onFormulaChanged: () {})));
      final range = t
          .widget<Text>(find.byKey(const ValueKey('stroomkaart_bereik')))
          .data!;
      // 0 EUR/MWh → (0.12) × 1.21 ≈ € 0,15; 115 → € 0,28.
      expect(range, contains('0,15'));
      expect(range, contains('0,28'));
    });
  });

  group('Today with hourly prices (no panels)', () {
    Future<void> today(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      final n = placeNow();
      final day = isoDay(n);
      final hourly = <double>[
        for (var h = 0; h < 24; h++)
          h < 6 ? 60.0 + h : (h >= 17 && h < 21 ? 200.0 : 100.0 + h),
      ];
      final body = jsonEncode({
        'v': 1,
        'zone': 'DE',
        'day': day,
        'start': placeToUtc(DateTime(n.year, n.month, n.day))
            .toIso8601String(),
        'step': 60,
        'p': hourly,
      });
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((req) async =>
          req.url.path.endsWith('/$day.json')
              ? http.Response(body, 200)
              : http.Response('', 404));
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: TodayScreen(
            key: UniqueKey(),
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(n.year, n.month, n.day),
                cloudFactorPerDay: const [0.05, 0.05]),
          )));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    tearDown(() {
      priceFilesUrl = '';
      priceHttpClient = http.Client.new;
    });

    testWidgets('with panels: the price map behind "Meer details"',
        (t) async {
      final at = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      await withClock(Clock.fixed(at), () async {
        await today(t, _home(panels: true)..applianceIds = {'wasmachine'});
        expect(find.byKey(const ValueKey('stroomkaart')), findsNothing);
        final links = find.byKey(const ValueKey('meer_details'));
        var shown = false;
        for (var i = 0; i < links.evaluate().length && !shown; i++) {
          await t.tap(links.at(i));
          await t.pumpAndSettle();
          shown = find
              .byKey(const ValueKey('stroomkaart'))
              .evaluate()
              .isNotEmpty;
          if (!shown) {
            Navigator.of(t.element(find.byType(BottomSheet))).pop();
            await t.pumpAndSettle();
          }
        }
        expect(shown, isTrue);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('the price map always; cents per run only with the formula',
        (t) async {
      final at = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      await withClock(Clock.fixed(at), () async {
        await today(t, _home()..applianceIds = {'wasmachine'});
        expect(find.byKey(const ValueKey('stroomkaart')), findsOneWidget);
        expect(find.byKey(const ValueKey('goedkoop_wasmachine')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('goedkoop_kost_wasmachine')),
            findsNothing);
        expect(find.byKey(const ValueKey('stroomkaart_bereik')), findsNothing);

        await today(t, _home(allIn: _f)..applianceIds = {'wasmachine'});
        final cost = t
            .widget<Text>(
                find.byKey(const ValueKey('goedkoop_kost_wasmachine')))
            .data!;
        expect(cost, contains('€'));
        expect(cost, contains(S.beurtKost('').trim()));
        expect(find.byKey(const ValueKey('stroomkaart_bereik')),
            findsOneWidget);
      });
      expect(t.takeException(), isNull);
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.allInTitel, isNotEmpty);
      expect(S.voorproefMinder(3, '120'), contains('120'));
      expect(S.balkonTitel(800), contains('800'));
      expect(S.vergelijkFormuleUitleg(48), contains('48'));
      expect(S.stroomkaartBereik('a', 'b'), allOf(contains('a'), contains('b')));
    }
    useLanguage(AppLanguage.nl);
  });
}
