// Round C2 (B1, 7 December 2026): the export side of "Past je contract
// bij je?". After netting, what feeding in brings or costs differs per
// contract; the card compares it with an offer the user found, with the
// user's own numbers only (last year's export from the bill, the own
// tariff, the offer as typed). The sum, the fields, where it shows, the
// way from the contract-end card, and every language at 200 % text on a
// 360-dp phone.
//
//   cd app && TZ=UTC flutter test test/export_compare_b1_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart' show perKwhMoney;
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';

const _own = OwnTariff(
    price: 0.27, export: 0.05, exportCost: 0.10, currency: 'EUR');

Settings _nl({bool panels = true, OwnTariff? own = _own, int? kwh = 2000}) =>
    Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels,
      contract:
          const Contract(kind: ContractKind.single, price: 0.27, currency: 'EUR'),
      ownTariff: own,
      exportedKwhLastYear: kwh,
    );

Widget _app(Widget home, AppLanguage l, double scale) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

/// Pumps until [done] holds (real time for the stored prices, fake time
/// for the frames); bounded by a minute of real time.
Future<void> _until(WidgetTester t, FutureOr<bool> Function() done) async {
  final clock = Stopwatch()..start();
  await t.pump();
  while (clock.elapsed < const Duration(minutes: 1)) {
    if (await t.runAsync(() async => await done()) ?? false) break;
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pump(const Duration(milliseconds: 50));
}

final _card = find.byKey(const ValueKey('contract_vergelijk'));
final _out = find.byKey(const ValueKey('terug_vergelijk_uitkomst'));
String _text(WidgetTester t, Finder f) => t.widget<Text>(f).data!;

void main() {
  setUp(() {
    contractCheckAllEnabled = true;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() {
    contractCheckAllEnabled = kContractCheckAll;
    useLanguage(AppLanguage.nl);
  });

  group('exportCompare', () {
    ExportCompare? cmp(
            {int? kwh = 2000,
            OwnTariff? own = _own,
            String? cur = 'EUR',
            double? pay = 0.07,
            double? cost,
            double? fixed,
            double? ownFixed,
            bool withCosts = true}) =>
        exportCompare(
            exportedKwh: kwh,
            own: own,
            currency: cur,
            otherPay: pay,
            otherCost: cost,
            otherFixedPerYear: fixed,
            ownFixedPerYear: ownFixed,
            withCosts: withCosts);

    test('per kWh: pay minus costs, times last year\'s kWh', () {
      final r = cmp(cost: 0.05)!;
      expect(r.kwh, 2000);
      expect(r.own, closeTo(2000 * (0.05 - 0.10), 1e-9));
      expect(r.other, closeTo(2000 * (0.07 - 0.05), 1e-9));
      expect(r.difference, closeTo(140, 1e-9));
    });

    test('the same numbers: no difference', () {
      expect(cmp(pay: 0.05, cost: 0.10)!.difference, closeTo(0, 1e-9));
    });

    test('the own contract can be the better one', () {
      expect(cmp(pay: 0.01, cost: 0.20)!.difference, lessThan(0));
    });

    test('a fixed amount or bands a year counts once, not per kWh', () {
      final r = cmp(pay: 0.05, cost: 0, fixed: 120)!;
      expect(r.other, closeTo(2000 * 0.05 - 120, 1e-9));
      // Empty costs count as 0, as in the own tariff.
      expect(cmp(pay: 0.05)!.other, closeTo(100, 1e-9));
    });

    test('own costs as a fixed amount need their amount a year', () {
      const fixedOwn = OwnTariff(
          price: 0.27, export: 0.05, exportCostFixed: true, currency: 'EUR');
      expect(cmp(own: fixedOwn), isNull);
      final r = cmp(own: fixedOwn, ownFixed: 90)!;
      expect(r.own, closeTo(2000 * 0.05 - 90, 1e-9));
    });

    test('without costs asked (outside the Netherlands) only the pay', () {
      final r = cmp(cost: 0.05, fixed: 100, withCosts: false)!;
      expect(r.own, closeTo(100, 1e-9));
      expect(r.other, closeTo(140, 1e-9));
    });

    test('nothing made up: null without every number', () {
      expect(cmp(kwh: null), isNull);
      expect(cmp(kwh: 0), isNull);
      expect(cmp(own: null), isNull);
      expect(cmp(pay: null), isNull);
      expect(
          cmp(own: const OwnTariff(price: 0.27, currency: 'EUR')), isNull);
      // Another currency than the own tariff's.
      expect(cmp(cur: 'CHF'), isNull);
      expect(cmp(cost: -0.01), isNull);
      expect(cmp(fixed: double.nan), isNull);
    });
  });

  test('parseYearAmount', () {
    expect(parseYearAmount('120'), 120);
    expect(parseYearAmount('85,50'), 85.5);
    expect(parseYearAmount('85.5'), 85.5);
    expect(parseYearAmount('1.200'), 1200);
    expect(parseYearAmount('1 200'), 1200);
    expect(parseYearAmount('0'), 0);
    expect(parseYearAmount(''), isNull);
    expect(parseYearAmount('-5'), isNull);
    expect(parseYearAmount('abc'), isNull);
    expect(parseYearAmount('99999999'), isNull);
  });

  test('the offer is kept in the stored compare prices; old ones still read',
      () {
    const p = ComparePrices(
        cheap: 0.2,
        exportPay: 0.07,
        exportCost: 0,
        exportFixed: 120,
        ownExportFixed: 90,
        currency: 'EUR');
    final back = ComparePrices.fromJson(jsonDecode(jsonEncode(p.toJson())))!;
    expect(back.cheap, 0.2);
    expect(back.exportPay, 0.07);
    expect(back.exportCost, 0);
    expect(back.exportFixed, 120);
    expect(back.ownExportFixed, 90);
    final old = ComparePrices.fromJson({'c': 'EUR', 'cheap': 0.2})!;
    expect(old.exportPay, isNull);
    expect(old.exportFixed, isNull);
  });

  test('who gets the export part', () {
    expect(showsExportCompare(_nl()), isTrue);
    expect(showsExportCompare(_nl(panels: false)), isFalse);
    expect(
        showsExportCompare(_nl()
          ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5)),
        isFalse);
    // Netting without end (Germany, own answer): no card at all.
    expect(
        showsExportCompare(Settings(
            country: Country.de,
            placeName: 'Berlin',
            lat: 52.5,
            lon: 13.4,
            hasPanels: true,
            contract: const Contract(
                kind: ContractKind.single, price: 0.30, currency: 'EUR'),
            ownTariff: const OwnTariff(
                price: 0.30,
                export: 0.08,
                netMetering: true,
                currency: 'EUR'))),
        isFalse);
    // Netting up to and including 2026: from 2027 it shows.
    final until2026 = _nl(
        own: const OwnTariff(
            price: 0.27,
            export: 0.05,
            exportCost: 0.10,
            netMetering: true,
            nettingEndsYear: 2026,
            currency: 'EUR'));
    withClock(Clock.fixed(DateTime(2027, 1, 15, 9)),
        () => expect(showsExportCompare(until2026), isTrue));
    // Cheap hours of its own: the export part too (8 Dec 2026; the
    // export side does not depend on the import tariff).
    final cheap = _nl()
      ..contract = const Contract(
          kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);
    expect(showsExportCompare(cheap), isTrue);
  });

  testWidgets('NL with panels: the offer typed, the outcome from own numbers',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 6000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractCompareCard(settings: _nl(), onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _until(t, () => _out.evaluate().isNotEmpty);
    expect(_card, findsOneWidget);
    // The own numbers, as typed in the own tariff.
    expect(find.text(S.terugVergelijkJouw(perKwhMoney('EUR', 0.05))),
        findsOneWidget);
    expect(find.text(S.terugVergelijkJouwKosten(perKwhMoney('EUR', 0.10))),
        findsOneWidget);
    expect(_text(t, _out), S.terugVergelijkNodig);
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,07');
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_kosten')), '0,05');
    await t.pump();
    final kwh = S.decimal(2000, digits: 0);
    expect(_text(t, _out),
        S.terugVergelijkAnder(kwh, S.moneyEstimate('EUR', 140, digits: 0)));
    expect(_text(t, _out), contains('schatting'));
    // A fixed amount a year on top: 2000 × 0,02 − 200 = −160, against −100.
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vast')), '200');
    await t.pump();
    expect(_text(t, _out),
        S.terugVergelijkEigen(kwh, S.moneyEstimate('EUR', 60, digits: 0)));
    // The same as now: about the same.
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,05');
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_kosten')), '0,10');
    await t.enterText(find.byKey(const ValueKey('terug_vergelijk_vast')), '');
    await t.pump();
    expect(_text(t, _out), S.vergelijkGelijk);
    // Kept with the compare prices, on the phone.
    final raw = await t.runAsync(
        () => SharedPreferencesAsync().getString('contract_compare_v1'));
    expect(jsonDecode(raw!)['xPay'], 0.05);
    expect(t.takeException(), isNull);
  });

  testWidgets('without last year\'s export or own pay: no amount', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 6000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractCompareCard(
            settings: _nl(kwh: null), onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _until(t, () => _out.evaluate().isNotEmpty);
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,07');
    await t.pump();
    expect(_text(t, _out), S.terugVergelijkNodig);
    // The kWh field is the one of Settings: typed here, the outcome comes.
    await t.enterText(find.byKey(const ValueKey('voorproef_kwh')), '2000');
    await _until(t, () => _text(t, _out) != S.terugVergelijkNodig);
    expect(_text(t, _out), contains(S.decimal(2000, digits: 0)));

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(
        ContractCompareCard(
            settings: _nl(own: const OwnTariff(price: 0.27, currency: 'EUR')),
            onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _until(t, () => _out.evaluate().isNotEmpty);
    expect(_text(t, _out), S.terugVergelijkEigenNodig);
    expect(find.byKey(const ValueKey('terug_vergelijk_tarief')),
        findsOneWidget);
  });

  testWidgets('own costs as a fixed amount: asked a year, never per kWh',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 6000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractCompareCard(
            settings: _nl(
                own: const OwnTariff(
                    price: 0.27,
                    export: 0.05,
                    exportCostFixed: true,
                    currency: 'EUR')),
            onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _until(t, () => _out.evaluate().isNotEmpty);
    expect(find.byKey(const ValueKey('terug_vergelijk_jouw_kosten')),
        findsNothing);
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,05');
    await t.pump();
    expect(_text(t, _out), S.terugVergelijkNodig);
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_eigen_vast')), '90');
    await t.pump();
    expect(_text(t, _out),
        S.terugVergelijkAnder(S.decimal(2000, digits: 0),
            S.moneyEstimate('EUR', 90, digits: 0)));
  });

  testWidgets('no panels: no export part', (t) async {
    useLanguage(AppLanguage.nl);
    await t.pumpWidget(_app(
        ContractCompareCard(
            settings: _nl(panels: false), onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _until(t, () => _card.evaluate().isNotEmpty);
    expect(_card, findsOneWidget);
    expect(_out, findsNothing);
  });

  testWidgets('outside the Netherlands: only the export pay is asked',
      (t) async {
    useLanguage(AppLanguage.de);
    t.view.physicalSize = const Size(720, 6000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final de = Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: true,
        contract: const Contract(
            kind: ContractKind.single, price: 0.30, currency: 'EUR'),
        ownTariff:
            const OwnTariff(price: 0.30, export: 0.08, currency: 'EUR'),
        exportedKwhLastYear: 3000);
    await t.pumpWidget(_app(
        ContractCompareCard(settings: de, onOpenTariff: () async {}),
        AppLanguage.de,
        1));
    await _until(t, () => _out.evaluate().isNotEmpty);
    expect(find.byKey(const ValueKey('terug_vergelijk_kosten')), findsNothing);
    expect(find.byKey(const ValueKey('terug_vergelijk_vast')), findsNothing);
    await t.enterText(
        find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,06');
    await t.pump();
    expect(_text(t, _out),
        S.terugVergelijkEigen(S.decimal(3000, digits: 0),
            S.moneyEstimate('EUR', 60, digits: 0)));
  });

  testWidgets('the contract-end card opens the export part', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final end = DateTime(2027, 1, 31);
    await t.pumpWidget(_app(
        ContractEndCard(settings: _nl(), end: end), AppLanguage.nl, 1));
    expect(find.text(S.contractKijkTerug), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('contract_einde_terug')));
    await _until(t, () => _out.evaluate().isNotEmpty);
    expect(find.byType(ContractCompareScreen), findsOneWidget);
    // Scrolled into view: the export part's outcome is on screen.
    final box = t.getRect(_out);
    expect(box.top, greaterThanOrEqualTo(0));
    expect(box.bottom, lessThanOrEqualTo(1200));
    expect(t.takeException(), isNull);

    // No panels: the point and the button are not there.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(
        ContractEndCard(settings: _nl(panels: false), end: end),
        AppLanguage.nl,
        1));
    expect(find.byKey(const ValueKey('contract_einde_terug')), findsNothing);
  });

  for (final l in AppLanguage.values) {
    testWidgets('${l.name} 200 % on a 360-dp phone: no overflow, translated',
        (t) async {
      useLanguage(l);
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(
          ContractCompareCard(settings: _nl(), onOpenTariff: () async {}),
          l,
          2));
      await _until(t, () => _out.evaluate().isNotEmpty);
      await t.enterText(
          find.byKey(const ValueKey('terug_vergelijk_vergoeding')), '0,07');
      await t.enterText(
          find.byKey(const ValueKey('terug_vergelijk_kosten')), '0,05');
      await t.enterText(
          find.byKey(const ValueKey('terug_vergelijk_vast')), '25');
      await t.pump();
      expect(t.takeException(), isNull);
      final out = _text(t, _out);
      expect(out, isNot(contains(r'$')));
      expect(out, isNot(S.terugVergelijkNodig), reason: l.name);
      if (l != AppLanguage.en) {
        final mine = [S.terugVergelijkUitleg, S.terugVergelijkGrens];
        useLanguage(AppLanguage.en);
        expect(mine[0], isNot(S.terugVergelijkUitleg), reason: l.name);
        expect(mine[1], isNot(S.terugVergelijkGrens), reason: l.name);
        useLanguage(l);
      }
    });
  }

  testWidgets('right to left: the end card button and the part', (t) async {
    useLanguage(AppLanguage.ar);
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractEndCard(settings: _nl(), end: DateTime(2027, 1, 31)),
        AppLanguage.ar,
        2));
    expect(find.text(S.contractKijkTerugOpen), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
