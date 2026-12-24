// Update 4 (u4money): the savings screen, the purchase card and the shop,
// after the 50-researcher audit (a50 #23 and #24).
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/savings_screen.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Widget _card(Widget card) =>
    _app(Scaffold(body: ListView(children: [card])));

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(400, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<T> _at<T>(DateTime day, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

const _withCost =
    OwnTariff(price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
const _noCost = OwnTariff(price: 0.25, export: 0.06, currency: 'EUR');

Settings _nl({OwnTariff? own}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    ownTariff: own);

Settings _de({bool hourly = false}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    dynamicContract: hourly,
    exportHourly: hourly,
    ownTariff: const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));

/// Twelve runs in 2026, 20 kWh since the start.
SunLog _log() => SunLog([
      for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
      '2026-11-02|wasmachine',
      '2026-11-03|vaatwasser',
    ], null, 20.0);

Finder _in(String key, Finder f) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: f);

/// A shop whose events the test sends; iOS's trial product, a code.
class _Shop implements Shop, TrialShop, CodeShop {
  _Shop({this.shown = '€ 2,99', this.found = false});
  String? shown;
  bool? found;
  int asked = 0;
  final events = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async {
    asked++;
    return shown;
  }

  @override
  Future<StorePrice?> priceInfo() async =>
      shown == null ? null : StorePrice(shown!, 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => found;
  @override
  Stream<ShopEvent> get changes => events.stream;
  @override
  Future<bool> trialAvailable() async => true;
  @override
  Future<bool> startTrial() async => true;
  @override
  Future<bool> redeemCode() async => true;
}

/// A store behind the real [PlayShop] (as test/update1_u1house_test.dart).
class _FakeStore extends InAppPurchasePlatform {
  final stream = StreamController<List<PurchaseDetails>>.broadcast();
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => stream.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(productDetails: [
        for (final id in ids)
          ProductDetails(
              id: id,
              title: id,
              description: '',
              price: '€ 2,99',
              rawPrice: 2.99,
              currencyCode: 'EUR'),
      ], notFoundIDs: const []);
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async =>
      true;
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}
  @override
  Future<void> restorePurchases({String? applicationUserName}) async {}
}

class _NoClient extends Fake implements BillingClient {
  @override
  Future<BillingResultWrapper> startConnection({
    required OnBillingServiceDisconnected onBillingServiceDisconnected,
    BillingChoiceMode billingChoiceMode = BillingChoiceMode.playBillingOnly,
    Object? pendingPurchasesParams,
  }) async =>
      const BillingResultWrapper(responseCode: BillingResponse.ok);

  @override
  Future<bool> isReady() async => false;
}

class _PlayAddition extends InAppPurchaseAndroidPlatformAddition {
  _PlayAddition()
      : super(BillingClientManager(billingClientFactory: (_, _) => _NoClient()));
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
          {String? applicationUserName}) async =>
      QueryPurchaseDetailsResponse(pastPurchases: const []);
}

PurchaseDetails _purchase(String id, PurchaseStatus status) => PurchaseDetails(
    productID: id,
    verificationData: PurchaseVerificationData(
        localVerificationData: '', serverVerificationData: '', source: ''),
    transactionDate: null,
    status: status)
  ..pendingCompletePurchase = false;

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() {
    _prefs();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    HourlyWorth.debugReset();
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    shop = PlayShop();
  });

  group('#23 Je besparing', () {
    testWidgets('2026: "Vanaf 2027" is about the same amount of sun, '
        'and says that until then it nets', (t) async {
      _tall(t);
      await _at(DateTime(2026, 12, 1), () async {
        await t.pumpWidget(
            _app(SavingsScreen(settings: _nl(own: _noCost), log: _log())));
        await t.pumpAndSettle();
        final line = S.waardVanaf('€ 3,80', 2027);
        expect(line, contains('evenveel eigen zon'));
        expect(line, contains('salderen'));
        expect(_in('overzicht_begin', find.textContaining('2027')),
            findsOneWidget);
        // Not yet the line about a past netting year.
        expect(
            find.textContaining(S.gesaldeerdTelt(2026, kosten: false)),
            findsNothing);
      });
    });

    testWidgets('2027: a netting year without costs says why it counts '
        'no money', (t) async {
      _tall(t);
      await _at(DateTime(2027, 1, 5), () async {
        await t.pumpWidget(
            _app(SavingsScreen(settings: _nl(own: _noCost), log: _log())));
        await t.pumpAndSettle();
        expect(
            _in('overzicht_begin',
                find.text(S.gesaldeerdTelt(2026, kosten: false))),
            findsOneWidget);
      });
    });

    testWidgets('2027: with feed-in costs, it says only those counted',
        (t) async {
      _tall(t);
      await _at(DateTime(2027, 1, 5), () async {
        await t.pumpWidget(
            _app(SavingsScreen(settings: _nl(own: _withCost), log: _log())));
        await t.pumpAndSettle();
        expect(
            _in('overzicht_begin',
                find.text(S.gesaldeerdTelt(2026, kosten: true))),
            findsOneWidget);
      });
    });

    test('nettedYearBefore: none in the year itself, none abroad', () {
      final day = DateTime(2027, 1, 5);
      expect(nettedYearBefore(_nl(), {2026: 5}, day)?.year, 2026);
      expect(nettedYearBefore(_nl(), {2027: 5}, day), isNull);
      expect(
          nettedYearBefore(_nl(), {2026: 5}, DateTime(2026, 12, 1)), isNull);
      expect(nettedYearBefore(_de(), {2026: 5}, day), isNull);
      final moved = _nl()..frozenWorth = {2026: (perKwh: null, currency: 'EUR')};
      expect(nettedYearBefore(moved, {2026: 5}, day), isNull);
    });

    testWidgets('a move this year: the week counts at the frozen value '
        '(nothing for a netting year), as "Sinds je begon"', (t) async {
      _tall(t);
      final s = _de()
        ..frozenWorth = {2026: (perKwh: null, currency: 'EUR')};
      await _at(DateTime(2026, 11, 3), () async {
        await t.pumpWidget(_app(SavingsScreen(settings: s, log: _log())));
        await t.pumpAndSettle();
        // Before: kWh × today's gap (0,27) on the week and the month.
        expect(_in('overzicht_week', find.textContaining('€')), findsNothing);
        expect(_in('overzicht_maand', find.textContaining('€')), findsNothing);
        expect(_in('overzicht_begin', find.textContaining('€')), findsNothing);
      });
    });

    testWidgets('kept hourly figures: the footnote names the money basis',
        (t) async {
      _tall(t);
      const kept = '{"years":{"2026":{"gap":0.2,"days":2,'
          '"cur":"EUR","kwh":20,"money":4}}}';
      HourlyWorth.debugReset(kept);
      // The screen reads the kept figures again.
      await t.runAsync(
          () => SharedPreferencesAsync().setString(hourlyWorthKey, kept));
      final s = _de(hourly: true);
      expect(s.savings.gap, isNull);
      expect(hourlyKeptHere(s), isTrue);
      await _at(DateTime(2026, 11, 3), () async {
        await t.pumpWidget(_app(SavingsScreen(settings: s, log: _log())));
        await t.pumpAndSettle();
        expect(_in('overzicht_begin', find.textContaining('€')),
            findsWidgets);
        expect(find.text(S.overzichtUitleg(geld: true)), findsOneWidget);
        expect(find.byKey(const ValueKey('overzicht_vergelijk')),
            findsOneWidget);
      });
    });

    // Fixer 47 (review 121): with a home battery of a known size the
    // footer says what the money is, as the (i) sheet does.
    testWidgets('a home battery: the footer counts as the sheet does',
        (t) async {
      _tall(t);
      const kept = '{"years":{"2026":{"gap":0.2,"days":2,'
          '"cur":"EUR","kwh":20,"money":4}}}';
      HourlyWorth.debugReset(kept);
      await t.runAsync(
          () => SharedPreferencesAsync().setString(hourlyWorthKey, kept));
      final s = _de(hourly: true)
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      expect(s.homeBatterySpec, isNotNull);
      await _at(DateTime(2026, 11, 3), () async {
        await t.pumpWidget(_app(SavingsScreen(settings: s, log: _log())));
        await t.pumpAndSettle();
        expect(find.text(S.overzichtUitleg(geld: true)), findsNothing);
        expect(find.text(S.overzichtUitleg(geld: false)), findsOneWidget);
        expect(find.text(S.zonVergelijk), findsNothing);
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('overzicht_vergelijk')),
                matchRoot: true,
                matching: find.textContaining(
                    S.accuBesparing('07:00', '22:00').substring(0, 20))),
            findsOneWidget);
      });
    });

    test('the first-week card names the screen by its title', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.eersteWeekBedrag('KOP'), contains(s.overzichtTitel),
            reason: l.name);
      }
    });
  });

  group('#24 the purchase card', () {
    testWidgets('iPhone, nothing to lock: the trial is started here, '
        'not by itself', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _Shop();
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(
          onUnlocked: () {},
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: false,
              contract: const Contract(kind: ContractKind.single)))));
      await _settle(t);
      expect(find.text(S.gratisVoorJou(Access.trialDays, zelf: true)),
          findsOneWidget);
      expect(find.text(S.gratisVoorJou(Access.trialDays)), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('iPhone trial offer: a car without panels stays a point',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _Shop();
      _tall(t);
      Settings home(int ev) => Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false,
          evPhases: ev,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)]));
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {}, settings: home(1))));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
      expect(find.text(S.koopPuntAuto), findsOneWidget);
      expect(find.text(S.koopPunten.last), findsNothing);
      await t.pumpWidget(_card(PaywallCard(
          key: const ValueKey('b'), onUnlocked: () {}, settings: home(0))));
      await _settle(t);
      expect(find.text(S.koopPuntAuto), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a balcony set: its line on Today is a point', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _Shop();
      _tall(t);
      Settings home(bool plugIn) => Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          plugInSolar: plugIn,
          panels: 2);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {}, settings: home(true))));
      await _settle(t);
      expect(find.text(S.koopPuntKlein), findsOneWidget);
      await t.pumpWidget(_card(PaywallCard(
          key: const ValueKey('b'), onUnlocked: () {}, settings: home(false))));
      await _settle(t);
      expect(find.text(S.koopPuntKlein), findsNothing);
      // 11 December 2026: where the hour does not matter for the bill,
      // Today shows no balcony line, so it is no point either.
      final quiet = home(true)
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR');
      expect(quiet.timingQuiet, isTrue);
      await t.pumpWidget(_card(PaywallCard(
          key: const ValueKey('c'), onUnlocked: () {}, settings: quiet)));
      await _settle(t);
      expect(find.text(S.koopPuntKlein), findsNothing);
      final onPrice = home(true)
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR')
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(22 * 60, 6 * 60)]);
      expect(onPrice.planOnPriceOnly, isTrue);
      await t.pumpWidget(_card(PaywallCard(
          key: const ValueKey('d'), onUnlocked: () {}, settings: onPrice)));
      await _settle(t);
      expect(find.text(S.koopPuntKlein), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('iPhone: a trial that waits for approval is no payment',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final s = _Shop();
      shop = s;
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      s.events.add(ShopEvent.trialPending);
      await _settle(t);
      expect(find.text(S.proefWachtGoedkeuring), findsOneWidget);
      expect(find.text(S.koopWacht), findsNothing);
      expect(find.text(S.opnieuwKijken), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('iPhone trial offer: no "Buy" without a price', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _Shop(shown: null);
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      final buy = find.widgetWithText(OutlinedButton, S.koopKnop(null));
      expect(buy, findsOneWidget);
      expect(t.widget<OutlinedButton>(buy).onPressed, isNull);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the banner without a price asks the store again, '
        'no sheet without an amount', (t) async {
      final s = _Shop(shown: null);
      shop = s;
      _tall(t);
      await t.pumpWidget(
          _card(PaywallCard(onUnlocked: () {}, banner: 'Nog 2 dagen')));
      await _settle(t);
      final before = s.asked;
      await t.tap(find.byKey(const ValueKey('koop_banner_knop')));
      await _settle(t);
      expect(s.asked, before + 1);
      expect(find.byKey(const ValueKey('koop_sheet_knop')), findsNothing);
      expect(find.text(S.winkelWegHier), findsOneWidget);
      // With a price the sheet opens, the amount on it.
      s.shown = '€ 2,99';
      await t.tap(find.byKey(const ValueKey('koop_banner_knop')));
      await _settle(t);
      expect(find.byKey(const ValueKey('koop_sheet_knop')), findsOneWidget);
    });

    testWidgets('Android: back from redeeming, nothing found: it says so',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      shop = _Shop(found: false);
      await t.pumpWidget(
          _app(const Scaffold(body: Center(child: RedeemCodeButton()))));
      await t.tap(find.byKey(const ValueKey('code_inwisselen')));
      await _settle(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(t);
      expect(find.text(S.herstelNogNiets), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    test('every language has the new texts', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final texts = [
          s.gesaldeerdTelt(2026, kosten: false),
          s.gesaldeerdTelt(2026, kosten: true),
          s.koopPuntAuto,
          s.proefNietGestartKort,
          s.proefWachtGoedkeuring,
          s.gratisVoorJou(21, zelf: true),
        ];
        for (final x in texts) {
          expect(x.trim(), isNotEmpty, reason: l.name);
        }
        expect(texts.toSet().length, texts.length, reason: l.name);
        expect(s.gesaldeerdTelt(2026, kosten: false), contains('2026'),
            reason: l.name);
        expect(s.gratisVoorJou(21, zelf: true), contains('21'),
            reason: l.name);
        expect(s.gratisVoorJou(21, zelf: true), isNot(s.gratisVoorJou(21)),
            reason: l.name);
        expect(s.waardVanaf('MONEY', 2027),
            allOf(contains('MONEY'), contains('2027')),
            reason: l.name);
      }
    });
  });

  group('#24 the shop', () {
    late _FakeStore store;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    (PlayShop, List<ShopEvent>) open() {
      store = _FakeStore();
      InAppPurchasePlatform.instance = store;
      InAppPurchasePlatformAddition.instance = _PlayAddition();
      final s = PlayShop()..restoreLimit = const Duration(milliseconds: 300);
      final events = <ShopEvent>[];
      s.changes.listen(events.add);
      return (s, events);
    }

    test('iOS: buy cancelled, then an offer code: no store price noted',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, _) = open();
      expect(await s.buy(), isTrue);
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.canceled)]);
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await _tick();
      expect((await Access.load()).purchased, isTrue);
      // Before: the full store price (the sheet flag stayed on).
      expect(await Access.paid(), isNull);
    });

    test('iOS: a purchase after the code sheet is noted as free', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, _) = open();
      s.codeSheetOpened = true;
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await _tick();
      expect(await Access.paid(), isNull);
      expect(await Access.paidFree(), isTrue);
      expect(s.codeSheetOpened, isFalse);
    });

    test('iOS: own sheet bought: the price is noted', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, _) = open();
      expect(await s.buy(), isTrue);
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await _tick();
      expect((await Access.paid())?.amount, 2.99);
    });

    test('iOS: the trial product waiting is its own event', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, events) = open();
      await s.handlePurchases(
          [_purchase(Access.trialProductId, PurchaseStatus.pending)]);
      await _tick();
      expect(events, [ShopEvent.trialPending]);
      expect(await Access.buyPending(), isFalse);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
