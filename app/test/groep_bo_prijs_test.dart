// A new price or contract for someone who keeps the app for years: a new
// price from a day already past, the contract that ended, and the yearly
// question whether the prices changed.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/prices_reminder.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart' show PricesChangedCard;
import 'package:sunmoment/ui/settings/epsilon_fields.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';

import 'helpers_clock.dart';

const _own = OwnTariff(price: 0.30, export: 0.05, currency: 'EUR');

Settings _home({DateTime? end}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: _own)
  ..contractEnd = end;

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('nl'),
      supportedLocales: const [Locale('nl')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    _prefs();
  });

  group('the first day of a new price', () {
    test('January: the 1 January just past; else the coming one', () {
      final s = _home();
      expect(s.likelyPriceChangeDay(DateTime(2028, 1, 9)),
          DateTime(2028, 1, 1));
      expect(s.likelyPriceChangeDay(DateTime(2028, 2, 29)),
          DateTime(2028, 1, 1));
      expect(s.likelyPriceChangeDay(DateTime(2028, 3, 1)),
          DateTime(2029, 1, 1));
      expect(s.firstPriceChangeDay(DateTime(2028, 1, 9)),
          DateTime(2027, 1, 1));
    });

    test('a contract: the day after its end, ahead and just past', () {
      final s = _home(end: DateTime(2028, 5, 31));
      expect(s.likelyPriceChangeDay(DateTime(2028, 4, 20)),
          DateTime(2028, 6, 1));
      expect(s.likelyPriceChangeDay(DateTime(2028, 7, 20)),
          DateTime(2028, 6, 1));
      // Years ago: no longer a likely day.
      expect(s.likelyPriceChangeDay(DateTime(2031, 7, 20)),
          DateTime(2032, 1, 1));
    });

    test('never before the last change that came', () {
      final s = _home(end: DateTime(2028, 5, 31))
        ..takePriceChange(
            PriceChange(
                from: DateTime(2028, 6, 1), price: 0.28, currency: 'EUR'),
            DateTime(2028, 7, 20));
      expect(s.firstPriceChangeDay(DateTime(2028, 7, 20)),
          DateTime(2028, 6, 2));
      expect(s.likelyPriceChangeDay(DateTime(2028, 7, 20)),
          DateTime(2029, 1, 1));
      expect(s.likelyPriceChangeDay(DateTime(2029, 1, 5)),
          DateTime(2029, 1, 1));
    });

    test('a day already past: the old price keeps the days before it', () {
      final s = _home()
        ..takePriceChange(
            PriceChange(
                from: DateTime(2028, 1, 1), price: 0.40, currency: 'EUR'),
            DateTime(2028, 1, 9));
      expect(s.ownTariff!.price, 0.40);
      expect(s.ownTariff!.export, 0.05);
      expect(s.ownTariffOn(DateTime(2027, 12, 31))!.price, 0.30);
      expect(s.ownTariffOn(DateTime(2028, 1, 1))!.price, 0.40);
      // Still to come: planned, the price of now stays.
      s.takePriceChange(
          PriceChange(
              from: DateTime(2029, 1, 1), price: 0.50, currency: 'EUR'),
          DateTime(2028, 1, 9));
      expect(s.ownTariff!.price, 0.40);
      expect(s.ownTariffOn(DateTime(2027, 12, 31))!.price, 0.30);
      expect(s.ownTariffOn(DateTime(2029, 1, 1))!.price, 0.50);
    });
  });

  group('"Zijn je prijzen veranderd?"', () {
    test('after a contract that ended, once', () async {
      final s = _home(end: DateTime(2028, 5, 31));
      Future<bool> due(DateTime d, {bool card = false}) =>
          pricesCardDueNow(s, today: d, contractCard: () async => card);
      expect(await due(DateTime(2028, 2, 1)), isFalse); // first seen
      expect(await due(DateTime(2028, 5, 31)), isFalse);
      // The card about the contract asks the same: that one first.
      expect(await due(DateTime(2028, 6, 2), card: true), isFalse);
      expect(await due(DateTime(2028, 6, 2)), isTrue);
      await confirmPrices(s, today: DateTime(2028, 6, 2));
      expect(await due(DateTime(2028, 6, 3)), isFalse);
      expect(await due(DateTime(2028, 11, 1)), isFalse);
    });

    test('not with a new price planned soon', () async {
      final s = _home();
      expect(await pricesCardDueNow(s, today: DateTime(2027, 6, 1)), isFalse);
      expect(await pricesCardDueNow(s, today: DateTime(2028, 1, 5)), isTrue);
      s.planPriceChange(PriceChange(
          from: DateTime(2028, 2, 1), price: 0.28, currency: 'EUR'));
      expect(await pricesCardDueNow(s, today: DateTime(2028, 1, 5)), isFalse);
      s.planPriceChange(PriceChange(
          from: DateTime(2029, 1, 1), price: 0.28, currency: 'EUR'));
      expect(await pricesCardDueNow(s, today: DateTime(2028, 1, 5)), isTrue);
    });

    testWidgets('the card takes a new price from 1 January on', (t) async {
      final s = _home();
      await withClock(Clock.fixed(placeDateUtc(2028, 1, 9, 10)), () async {
        await t.pumpWidget(_app(Scaffold(body: PricesChangedCard(settings: s))));
        await t.tap(find.byKey(const ValueKey('prijzen_nieuw')));
        await t.pumpAndSettle();
        expect(find.text(S.datumMetJaar(DateTime(2028, 1, 1))), findsOneWidget);
        await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '0,40');
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('prijs_vanaf_opslaan')));
        await t.pumpAndSettle();
        expect(s.ownTariff!.price, 0.40);
        expect(s.ownTariffOn(DateTime(2027, 12, 31))!.price, 0.30);
        expect(find.byKey(const ValueKey('prijzen_veranderd')), findsNothing);
        expect(await pricesCardDueNow(s, today: DateTime(2028, 1, 9)), isFalse);
        expect(t.takeException(), isNull);
      });
    });
  });

  testWidgets('Settings: a new price from a past day fills the field, and '
      'can be undone', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final s = _home();
    await withClock(Clock.fixed(placeDateUtc(2028, 1, 9, 10)), () async {
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      final knop = find.byKey(const ValueKey('prijs_vanaf_knop'));
      await t.ensureVisible(knop);
      await t.tap(knop);
      await t.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      await t.enterText(
          find.descendant(
              of: sheet, matching: find.byKey(const ValueKey('tarief_prijs'))),
          '0,40');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('prijs_vanaf_opslaan')));
      await t.pumpAndSettle();
      expect(s.ownTariff!.price, 0.40);
      expect(s.ownTariffOn(DateTime(2027, 12, 31))!.price, 0.30);
      expect(find.text('0,40'), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.ownTariff!.price, 0.30);
      expect(s.priceChange, isNull);
      expect(find.text('0,40'), findsNothing);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('the contract ended: a way to the prices, and answered once',
      (t) async {
    final s = _home(end: DateTime(2028, 5, 31));
    await withClock(Clock.fixed(placeDateUtc(2028, 6, 10, 10)), () async {
      Widget card() => _app(Scaffold(
          body: ContractEndCard(
              key: UniqueKey(), settings: s, end: s.contractEnd!)));
      await t.pumpWidget(card());
      expect(find.byKey(const ValueKey('contract_einde_nakijken')),
          findsOneWidget);
      expect(find.text(S.prijzenKloppen), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('contract_einde_nieuwe_prijs')));
      await t.pumpAndSettle();
      expect(find.text(S.datumMetJaar(DateTime(2028, 6, 1))), findsOneWidget);
      await t.tap(find.text(S.annuleren));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('contract_einde_begrepen')));
      await t.pumpAndSettle();
      expect(await ContractEndCard.due(s, DateTime(2028, 6, 11)), isFalse);
      expect(await pricesCardDueNow(s, today: DateTime(2028, 6, 11)), isFalse);
    });
    // While it still runs: as before, no prices to check yet.
    await withClock(Clock.fixed(placeDateUtc(2028, 5, 10, 10)), () async {
      await t.pumpWidget(_app(Scaffold(
          body: ContractEndCard(
              key: UniqueKey(), settings: s, end: s.contractEnd!))));
      expect(find.byKey(const ValueKey('contract_einde_nakijken')),
          findsNothing);
      expect(find.text(S.begrepen), findsOneWidget);
    });
  });

  testWidgets('Settings: a contract that ended does not read as running',
      (t) async {
    final s = _home(end: DateTime(2028, 5, 31));
    final day = S.datumMetJaar(DateTime(2028, 5, 31));
    Widget row() => _app(Scaffold(
        body: ContractEndRow(key: UniqueKey(), settings: s, onChanged: () {})));
    await withClock(Clock.fixed(placeDateUtc(2028, 5, 31, 10)), () async {
      await t.pumpWidget(row());
      expect(find.text(day), findsOneWidget);
    });
    await withClock(Clock.fixed(placeDateUtc(2028, 6, 1, 10)), () async {
      await t.pumpWidget(row());
      expect(find.text(day), findsNothing);
      expect(find.text(S.contractLiepKop(day)), findsOneWidget);
    });
  });
}
