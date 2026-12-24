// Fixer 48: the cheap-hours week card on Today has the same money floor
// as the overview and a "Zo rekenen we" (r121); a Google Play tip that
// is still listed at the next start is consumed, not only acknowledged
// (r127).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/billing/tip_jar.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart' show SunMonth;
import 'package:sunmoment/data/earn_back.dart' show HourlyWorth;
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart' show kwhText, moneyText;
import 'package:sunmoment/ui/today/extras.dart' show monthMoneyLine;
import 'package:sunmoment/ui/today/tariff_day.dart';

class _FakeStore extends InAppPurchasePlatform {
  final stream = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String>[];
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => stream.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(productDetails: const [], notFoundIDs: const []);
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);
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
  List<GooglePlayPurchaseDetails> owned = [];
  final consumed = <String>[];
  BillingResponse answer = BillingResponse.ok;
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
          {String? applicationUserName}) async =>
      QueryPurchaseDetailsResponse(pastPurchases: owned);
  @override
  Future<BillingResultWrapper> consumePurchase(PurchaseDetails purchase) async {
    consumed.add(purchase.productID);
    // Consumed: Play no longer lists it.
    if (answer == BillingResponse.ok) owned = [];
    return BillingResultWrapper(responseCode: answer);
  }
}

List<GooglePlayPurchaseDetails> _tip(PurchaseStateWrapper state) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
        orderId: 'o1',
        packageName: 'app',
        purchaseTime: 0,
        purchaseToken: 't',
        signature: '',
        products: const [tipProductId],
        isAutoRenewing: false,
        originalJson: '',
        isAcknowledged: false,
        purchaseState: state));

Settings _nl() => Settings(
    country: Country.nl, placeName: 'Utrecht', lat: 52.09, lon: 5.12)
  ..hasPanels = false;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('r127: a tip Play still lists at the next start', () {
    late _PlayAddition play;
    late _FakeStore store;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    PlayShop open() {
      InAppPurchasePlatform.instance = store = _FakeStore();
      play = _PlayAddition();
      InAppPurchasePlatformAddition.instance = play;
      return PlayShop()..restoreLimit = const Duration(milliseconds: 300);
    }

    test('paid: consumed and thanked for, not only acknowledged', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      final events = <ShopEvent>[];
      final sub = s.tipChanges.listen(events.add);
      play.owned = _tip(PurchaseStateWrapper.purchased);
      await s.restore();
      await Future<void>.delayed(Duration.zero);
      expect(play.consumed, [tipProductId]);
      expect(events, [ShopEvent.bought]);
      expect(store.completed, isEmpty);
      await sub.cancel();
    });

    test('consuming fails: acknowledged, so Google does not refund it',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      final events = <ShopEvent>[];
      final sub = s.tipChanges.listen(events.add);
      play
        ..owned = _tip(PurchaseStateWrapper.purchased)
        ..answer = BillingResponse.error;
      await s.restore();
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);
      expect(store.completed, contains(tipProductId));
      await sub.cancel();
    });

    test('still waiting for the payment: left alone', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      play.owned = _tip(PurchaseStateWrapper.pending);
      await s.restore();
      expect(play.consumed, isEmpty);
      expect(store.completed, isEmpty);
    });

    test('paid on the stream in a later run: consumed too', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      await s.handlePurchases([_tip(PurchaseStateWrapper.purchased).single]);
      expect(play.consumed, [tipProductId]);
    });
  });

  group('r121: the cheap-hours week card on Today', () {
    String? stored;
    setUp(() {
      stored = null;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
    });

    Future<void> pump(WidgetTester t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ShiftWeekCard(settings: _nl(), onOpen: () {}))));
      await t.pumpAndSettle();
    }

    testWidgets('an amount worth saying has "Zo rekenen we"', (t) async {
      await t.runAsync(() async {
        final log = await ShiftLog.load();
        await log.add(ShiftEntry(isoDay(placeNow()), 'wasmachine', 1.0,
            money: 0.30, currency: 'EUR'));
      });
      await pump(t);
      final info = find.byKey(const ValueKey('som_dal_week_vandaag'));
      expect(info, findsOneWidget);
      await t.tap(info);
      await t.pumpAndSettle();
      expect(find.text(S.zoRekenenWe), findsWidgets);
      expect(find.text(S.somGoedkoopBeurt), findsOneWidget);
    });

    testWidgets('below the floor: no amount, the kWh say it, as the '
        'overview', (t) async {
      await t.runAsync(() async {
        final log = await ShiftLog.load();
        await log.add(ShiftEntry(isoDay(placeNow()), 'wasmachine', 1.0,
            money: 0.05, currency: 'EUR'));
      });
      await pump(t);
      expect(find.byKey(const ValueKey('som_dal_week_vandaag')), findsNothing);
      expect(find.textContaining('€'), findsNothing);
      expect(find.text(S.dalKwh(kwhText(1.0))), findsOneWidget);
    });
  });

  group('r118: paid per hour for export, a day without today\'s gap', () {
    setUp(HourlyWorth.debugReset);
    tearDown(HourlyWorth.debugReset);

    test('the month card counts at the kept figure, as the overview',
        () {
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          dynamicContract: true,
          exportHourly: true,
          ownTariff: const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));
      expect(s.exportHourlyHere, isTrue);
      final today = DateTime(2026, 11, 27);
      const october = SunMonth(
          year: 2026,
          month: 10,
          runs: 10,
          days: 8,
          kwh: 100,
          perAppliance: {},
          together: false,
          saved: 100);
      // Before: no gap today, so no amount on Today (the overview had one).
      expect(monthMoneyLine(october, s.savings, s, today), isNull);
      HourlyWorth.add('2026-11-03', 0.20, 'EUR');
      HourlyWorth.add('2026-11-04', 0.40, 'EUR');
      expect(monthMoneyLine(october, s.savings, s, today),
          S.eigenTarief(S.maandBespaard(moneyText('EUR', 30)!)));
    });
  });
}
