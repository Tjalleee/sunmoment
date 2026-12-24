// c5pkg4 (concurrentie build round, 21 November 2026): design p5 (the
// contract of 2027) and p1 step 1 (hourly prices in the Netherlands).
// p5-A the amount on "Teruglevering per jaar" ([kExportYearMoney], off),
// weighted by the roof's sun per month and capped; p5-B the feed-in costs
// field in the calculator; p1 step 1a "Laat weten dat je dit wilt" in NL
// and 1b the NL sentence in the hourly-prices notice ([kNlUurWens], on);
// and the guard that the Netherlands has no price zone.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/price_notices.dart';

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

Settings _utrecht({bool panels = true}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    applianceIds: {'wasmachine', 'vaatwasser'});

/// Runs on the own sun on every day of November 2026 up to the 20th.
SunLog _novemberLog() => SunLog([
      for (var d = 1; d <= 20; d++)
        '2026-11-${d.toString().padLeft(2, '0')}|${d.isEven ? 'wasmachine' : 'vaatwasser'}',
    ]);

void main() {
  setUp(() {
    _freshPrefs();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    exportYearMoneyEnabled = kExportYearMoney;
    nlUurWensEnabled = kNlUurWens;
  });

  test('defaults: the amount a year on (legal check 21 Nov), the NL wish on', () {
    expect(kExportYearMoney, isTrue);
    expect(kNlUurWens, isTrue);
  });

  group('p5-A season and cap', () {
    test('the roof\'s sun per month: twelve shares, together 1', () {
      final shares =
          monthSunShares(_utrecht().toPvSystem(), 52.1, 5.1)!;
      expect(shares, hasLength(12));
      expect(shares.fold(0.0, (a, b) => a + b), closeTo(1, 1e-9));
      // June gives far more than December in Utrecht.
      expect(shares[5], greaterThan(3 * shares[11]));
    });

    test('a whole year of days is the whole year; June weighs more', () {
      final shares = monthSunShares(_utrecht().toPvSystem(), 52.1, 5.1);
      expect(windowSunShare(shares, DateTime(2023, 12, 31), 365),
          closeTo(1, 1e-9));
      final june = windowSunShare(shares, DateTime(2026, 6, 28), 28)!;
      final december = windowSunShare(shares, DateTime(2026, 12, 28), 28)!;
      expect(june, greaterThan(28 / 365));
      expect(december, lessThan(28 / 365));
      expect(windowSunShare(null, DateTime(2026, 6, 28), 28), isNull);
      expect(windowSunShare(shares, DateTime(2026, 6, 28), 0), isNull);
    });

    test('a sunny June is not taken for every month of the year', () {
      final shares = monthSunShares(_utrecht().toPvSystem(), 52.1, 5.1);
      final june = windowSunShare(shares, DateTime(2026, 6, 28), 28)!;
      final plain =
          exportPreview(exportedKwh: 2600, runs: 16, kwh: 20, days: 28)!;
      final weighted = exportPreview(
          exportedKwh: 2600,
          runs: 16,
          kwh: 20,
          days: 28,
          windowShare: june,
          fullKwh: 24)!;
      expect(weighted.lessKwhPerYear, closeTo(20 / june, 1e-9));
      expect(weighted.lessKwhPerYear, lessThan(plain.lessKwhPerYear));
      // Without a window share: as before (28 days × 365/28).
      expect(plain.lessKwhPerYear, closeTo(20 / 28 * 365, 1e-9));
    });

    test('a dark window cannot blow up: capped by the runs\' own kWh', () {
      // 4 kWh of sun of 20 kWh run in a window with 1% of the year's sun
      // would be 400 kWh a year; the runs use 20 kWh in 28 days at most.
      final p = exportPreview(
          exportedKwh: 2600,
          runs: 16,
          kwh: 4,
          days: 28,
          windowShare: 0.01,
          fullKwh: 20)!;
      expect(p.lessKwhPerYear, closeTo(20 / 28 * 365, 1e-9));
      // And never more than was exported.
      expect(
          exportPreview(
                  exportedKwh: 50,
                  runs: 16,
                  kwh: 20,
                  days: 28,
                  windowShare: 0.1,
                  fullKwh: 20)!
              .lessKwhPerYear,
          50);
    });
  });

  group('p5-A the amount', () {
    const p = ExportPreview(2600, 4, 120);
    SavingsChoice nlOwn(OwnTariff t, DateTime now) =>
        chooseSavings(Country.nl, null, own: t, now: now);

    test('own tariff 0,25 / 0,06 / 0,12: 120 kWh × 0,31 = € 37, down', () {
      const t =
          OwnTariff(price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
      final before = exportPreviewWorth(p, nlOwn(t, DateTime(2026, 11, 21)))!;
      expect(before.amount, 37);
      expect(before.fromYear, 2027);
      final after = exportPreviewWorth(p, nlOwn(t, DateTime(2027, 2, 1)))!;
      expect(after.amount, 37);
      expect(after.fromYear, isNull);
    });

    test('no amount without an own tariff, a gain, kWh or one euro', () {
      // The country's range: no amount here.
      expect(
          exportPreviewWorth(p,
              chooseSavings(Country.nl, null, now: DateTime(2026, 11, 21))),
          isNull);
      // Export pays as much as the price and the costs: no gain.
      expect(
          exportPreviewWorth(
              p,
              nlOwn(const OwnTariff(price: 0.20, export: 0.25, currency: 'EUR'),
                  DateTime(2027, 2, 1))),
          isNull);
      // Only the feed-in costs while it nets (no export entered).
      expect(
          exportPreviewWorth(
              p,
              nlOwn(
                  const OwnTariff(
                      price: 0.25, exportCost: 0.10, currency: 'EUR'),
                  DateTime(2026, 11, 21))),
          isNull);
      const t = OwnTariff(price: 0.25, export: 0.06, currency: 'EUR');
      expect(
          exportPreviewWorth(const ExportPreview(2600, 0, 0),
              nlOwn(t, DateTime(2027, 2, 1))),
          isNull);
      // 4 kWh × 0,19 = 0,76: below one euro.
      expect(
          exportPreviewWorth(
              const ExportPreview(2600, 1, 4), nlOwn(t, DateTime(2027, 2, 1))),
          isNull);
    });

    test('fixed costs or bands never count per kWh', () {
      const t = OwnTariff(
          price: 0.25, export: 0.06, exportCostFixed: true, currency: 'EUR');
      // 120 × 0,19 = 22,8 → 22.
      expect(exportPreviewWorth(p, nlOwn(t, DateTime(2027, 2, 1)))!.amount,
          22);
    });

    test('never more than the export times the gap', () {
      const t = OwnTariff(price: 0.30, export: 0.10, currency: 'EUR');
      // A preview made by hand with more kWh less than exported.
      final w = exportPreviewWorth(
          const ExportPreview(100, 4, 500), nlOwn(t, DateTime(2027, 2, 1)))!;
      expect(w.amount, 20);
    });
  });

  group('p5-A on "Je besparing"', () {
    Future<void> pumpSavings(WidgetTester t, Settings s) async {
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 21, 11)), () async {
        await t.pumpWidget(_app(
            SavingsScreen(key: UniqueKey(), settings: s, log: _novemberLog()),
            scroll: false));
        await _settle(t);
        await t.scrollUntilVisible(
            find.byKey(const ValueKey('voorproef_staffels')), 200,
            scrollable: find.byType(Scrollable).first);
      });
    }

    testWidgets('flag on: the amount from 2027 with the own tariff',
        (t) async {
      exportYearMoneyEnabled = true;
      final s = _utrecht()
        ..exportedKwhLastYear = 2600
        ..ownTariff = const OwnTariff(
            price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
      await pumpSavings(t, s);
      final line =
          t.widget<Text>(find.byKey(const ValueKey('voorproef_geld'))).data!;
      expect(line, contains('2027'));
      expect(line, contains('€'));
      // Feed-in costs entered: no grey line about them.
      expect(find.byKey(const ValueKey('voorproef_zonder_kosten')),
          findsNothing);
    });

    testWidgets('flag on, no feed-in costs: the grey line', (t) async {
      exportYearMoneyEnabled = true;
      final s = _utrecht()
        ..exportedKwhLastYear = 2600
        ..ownTariff =
            const OwnTariff(price: 0.25, export: 0.06, currency: 'EUR');
      await pumpSavings(t, s);
      expect(find.byKey(const ValueKey('voorproef_geld')), findsOneWidget);
      expect(find.text(S.voorproefZonderKosten), findsOneWidget);
    });

    testWidgets('flag on, bands: no grey line, the band line stays',
        (t) async {
      exportYearMoneyEnabled = true;
      final s = _utrecht()
        ..exportedKwhLastYear = 2600
        ..ownTariff = const OwnTariff(
            price: 0.25,
            export: 0.06,
            exportCostFixed: true,
            currency: 'EUR');
      await pumpSavings(t, s);
      expect(find.byKey(const ValueKey('voorproef_geld')), findsOneWidget);
      expect(find.byKey(const ValueKey('voorproef_zonder_kosten')),
          findsNothing);
      expect(find.text(S.voorproefStaffels), findsOneWidget);
    });

    testWidgets('flag on, no own tariff: kWh only', (t) async {
      exportYearMoneyEnabled = true;
      final s = _utrecht()..exportedKwhLastYear = 2600;
      await pumpSavings(t, s);
      expect(find.byKey(const ValueKey('voorproef_minder')), findsOneWidget);
      expect(find.byKey(const ValueKey('voorproef_geld')), findsNothing);
    });

    testWidgets('flag off: no amount, the kWh line as before', (t) async {
      exportYearMoneyEnabled = false;
      final s = _utrecht()
        ..exportedKwhLastYear = 2600
        ..ownTariff = const OwnTariff(
            price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
      await pumpSavings(t, s);
      expect(find.byKey(const ValueKey('voorproef_geld')), findsNothing);
      expect(find.byKey(const ValueKey('voorproef_zonder_kosten')),
          findsNothing);
      // 20 runs in 20 days: 7 a week (as before the flag).
      expect(find.byKey(const ValueKey('voorproef_minder')), findsOneWidget);
    });
  });

  test('p5-A texts: from 2027, and after it without a year', () {
    expect(S.voorproefGeldVanaf('€ 37', 2027), contains('vanaf 2027'));
    expect(S.voorproefGeld('€ 37'), isNot(contains('2027')));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.voorproefGeldVanaf('X37', 2027), allOf(contains('X37'),
          contains('2027')), reason: l.name);
      expect(S.voorproefGeld('X37'), contains('X37'), reason: l.name);
      expect(S.voorproefZonderKosten, isNotEmpty, reason: l.name);
      expect(S.uurZonWintNl, isNotEmpty, reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  group('p5-B the calculator has the feed-in costs (NL)', () {
    testWidgets('the same field and the same stored tariff', (t) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 21, 12)), () async {
        final s = _utrecht();
        await t.pumpWidget(_app(OwnPowerScreen(settings: s), scroll: false));
        expect(find.byKey(const ValueKey('tarief_kosten')), findsOneWidget);
        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(3));
        await t.enterText(fields.at(0), '0,30');
        await t.enterText(fields.at(1), '0,08');
        await t.enterText(fields.at(2), '0,0576');
        await t.pump();
        expect(s.ownTariff!.exportCost, closeTo(0.0576, 1e-9));
        expect(s.ownTariff!.price, closeTo(0.30, 1e-9));
        expect(
            find.byKey(const ValueKey('rekenhulp_kosten'), skipOffstage: false),
            findsOneWidget);
      });
    });

    testWidgets('costs typed in Settings stay when only the price changes',
        (t) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 21, 12)), () async {
        final s = _utrecht()
          ..ownTariff = const OwnTariff(
              price: 0.30, export: 0.08, exportCost: 0.06, currency: 'EUR');
        await t.pumpWidget(_app(OwnPowerScreen(settings: s), scroll: false));
        await t.enterText(find.byType(TextField).at(0), '0,28');
        await t.pump();
        expect(s.ownTariff!.price, closeTo(0.28, 1e-9));
        expect(s.ownTariff!.exportCost, closeTo(0.06, 1e-9));
      });
    });

    testWidgets('a fixed amount (bands) is kept as Settings keeps it',
        (t) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 21, 12)), () async {
        final s = _utrecht()
          ..ownTariff = const OwnTariff(
              price: 0.30,
              export: 0.08,
              exportCostFixed: true,
              currency: 'EUR');
        await t.pumpWidget(_app(OwnPowerScreen(settings: s), scroll: false));
        await t.enterText(find.byType(TextField).at(0), '0,28');
        await t.pump();
        expect(s.ownTariff!.exportCostFixed, isTrue);
        expect(s.ownTariff!.exportCost, isNull);
      });
    });

    testWidgets('outside the Netherlands: no costs field', (t) async {
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          hasPanels: true);
      await t.pumpWidget(_app(OwnPowerScreen(settings: s), scroll: false));
      expect(find.byKey(const ValueKey('tarief_kosten')), findsNothing);
      expect(find.byType(TextField), findsNWidgets(2));
    });
  });

  group('p1 step 1: hourly prices in the Netherlands', () {
    Future<void> pumpFields(WidgetTester t, Settings s) => t.pumpWidget(
        MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: ContractFields(
                        value: const Contract(kind: ContractKind.dynamic),
                        place: s.tariffPlace,
                        currency: 'EUR',
                        offersDynamic: false,
                        hasPanels: s.hasPanels,
                        onChanged: (_) {})))));

    testWidgets('NL, flag on: the wish and the sentence', (t) async {
      nlUurWensEnabled = true;
      await pumpFields(t, _utrecht());
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
      expect(find.byKey(const ValueKey('uur_kies_zelf')), findsOneWidget);
      expect(find.byKey(const ValueKey('uur_wil_ik')), findsOneWidget);
      expect(find.text(S.uurZonWintNl), findsOneWidget);
    });

    testWidgets('NL without panels: the wish, not the sun sentence',
        (t) async {
      nlUurWensEnabled = true;
      await pumpFields(t, _utrecht(panels: false));
      expect(find.byKey(const ValueKey('uur_wil_ik')), findsOneWidget);
      expect(find.text(S.uurZonWintNl), findsNothing);
    });

    testWidgets('NL, flag off: as before (no wish, no sentence)', (t) async {
      nlUurWensEnabled = false;
      await pumpFields(t, _utrecht());
      expect(find.byKey(const ValueKey('uur_wil_ik')), findsNothing);
      expect(find.text(S.uurZonWintNl), findsNothing);
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
    });

    testWidgets('Belgium: the wish as before, never the NL sentence',
        (t) async {
      for (final on in [true, false]) {
        nlUurWensEnabled = on;
        await pumpFields(
            t,
            Settings(
                country: Country.be,
                placeName: 'Gent',
                lat: 51.05,
                lon: 3.7,
                hasPanels: true));
        expect(find.byKey(const ValueKey('uur_wil_ik')), findsOneWidget);
        expect(find.text(S.uurZonWintNl), findsNothing);
      }
    });

    testWidgets('Today\'s notice: one card, the sentence only in NL',
        (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: HourlyNoPricesCard(onOpenPrices: () {}, nlLine: true))));
      expect(find.byKey(const ValueKey('uur_geen_prijzen')), findsOneWidget);
      expect(find.text(S.contractUurGeen), findsOneWidget);
      expect(find.text(S.uurGeenZon), findsOneWidget);
      expect(find.text(S.uurZonWintNl), findsOneWidget);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: HourlyNoPricesCard(onOpenPrices: () {}))));
      expect(find.text(S.uurZonWintNl), findsNothing);
    });

    test('which places get the line and the wish', () {
      nlUurWensEnabled = true;
      expect(showsUurZonWintNl(netherlands: true), isTrue);
      expect(showsUurZonWintNl(netherlands: false), isFalse);
      expect(showsUurWilIk('NL'), isTrue);
      expect(showsUurWilIk('BE'), isTrue);
      nlUurWensEnabled = false;
      expect(showsUurZonWintNl(netherlands: true), isFalse);
      expect(showsUurWilIk('NL'), isFalse);
      expect(showsUurWilIk('BE'), isTrue);
    });

    test('the Netherlands has no price zone', () {
      // Only change after written permission, see internal notes
      // (internal notes §3: no source may be
      // mirrored for NL without a written "yes").
      final s = _utrecht()
        ..contract = const Contract(kind: ContractKind.dynamic);
      expect(priceZoneFor(s), isNull);
      expect(offersDynamicPrices(s), isFalse);
    });
  });
}
