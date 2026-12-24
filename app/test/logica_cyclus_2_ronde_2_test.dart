// Logic cycle 2, round 2 (16 November 2026), state and reliability:
// internal notes. One group per finding;
// each test failed before its fix.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/l10n/strings.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// A store behind the real [PlayShop] (as test/r6e_betalen_test.dart).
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
  List<GooglePlayPurchaseDetails> owned = [];
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
          {String? applicationUserName}) async =>
      QueryPurchaseDetailsResponse(pastPurchases: owned);
}

PurchaseDetails _purchase(String id, PurchaseStatus status) => PurchaseDetails(
    productID: id,
    verificationData: PurchaseVerificationData(
        localVerificationData: '', serverVerificationData: '', source: ''),
    transactionDate: null,
    status: status)
  ..pendingCompletePurchase = false;

List<GooglePlayPurchaseDetails> _playPurchase(PurchaseStateWrapper state) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
        orderId: 'o1',
        packageName: 'app',
        purchaseTime: 0,
        purchaseToken: 't',
        signature: '',
        products: const [Access.productId],
        isAutoRenewing: false,
        originalJson: '',
        isAcknowledged: false,
        purchaseState: state));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    _prefs();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('1. a purchase waiting for its payment', () {
    late _PlayAddition play;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    PlayShop open() {
      InAppPurchasePlatform.instance = _FakeStore();
      play = _PlayAddition();
      InAppPurchasePlatformAddition.instance = play;
      return PlayShop()..restoreLimit = const Duration(milliseconds: 300);
    }

    test('Android: still listed as pending at the next start, the card '
        'keeps saying so', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.pending)]);
      expect(await Access.buyPending(), isTrue);
      play.owned = _playPurchase(PurchaseStateWrapper.pending);
      expect(await s.restore(), isFalse);
      expect(await Access.buyPending(), isTrue);
      expect((await Access.load()).purchased, isFalse);
    });

    test('Android: cancelled (no longer listed), the buy button comes back',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.pending)]);
      play.owned = [];
      expect(await s.restore(), isFalse);
      expect(await Access.buyPending(), isFalse);
    });

    test('iOS: declined (Ask to Buy), "Opnieuw kijken" brings the button '
        'back', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final s = open()..appleSync = () async {};
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.pending)]);
      expect(await Access.buyPending(), isTrue);
      expect(await s.restore(), isFalse);
      expect(await Access.buyPending(), isFalse);
    });

    test('the rule: a clear answer without it clears the note on Google '
        'Play only', () {
      final t0 = DateTime.utc(2026, 11, 16, 9);
      final s = nextAccess(const AccessState.empty(), const BuyPending(true),
          nowUtc: t0, nothingToLock: false);
      AccessState after(bool apple) => nextAccess(s, const StoreListsNothing(),
          nowUtc: t0, nothingToLock: false, apple: apple);
      expect(after(false).buyPending, isFalse);
      expect(after(true).buyPending, isTrue);
    });
  });

  group('2. the widget lost a run another isolate marked done', () {
    test('saveWidgetDays reads the done list fresh', () async {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime(2026, 11, 16);
      // This isolate's cache is made; then the message's isolate marks the
      // washing machine (written straight to the file).
      expect(prefs.getStringList('zn_done'), isNull);
      await SharedPreferencesStorePlatform.instance.setValue(
          'StringList', 'flutter.zn_done', ['2026-11-16|wasmachine']);
      await saveWidgetDays(
          today: null,
          tomorrow: null,
          nowLocal: today.add(const Duration(hours: 6)),
          todayLocal: today.add(const Duration(hours: 9)));
      final stored = await SharedPreferencesStorePlatform.instance.getAll();
      expect(stored['flutter.zn_done'], ['2026-11-16|wasmachine']);
    });
  });

  group('3. E2: a move within Denmark forgets the grid company', () {
    Settings dk() => Settings(
        country: Country.dk, placeName: 'Aarhus', lat: 56.1, lon: 10.2)
      ..dkGridId = '5790000000000'
      ..dkGridName = 'Net A'
      ..dkGridZone = 'DK1';

    test('another town: asked again; the same town: kept', () {
      final s = dk()..setPlace(const Place('Aarhus', 56.1, 10.2));
      expect(s.dkGridId, '5790000000000');
      s.setPlace(const Place('Odense', 55.4, 10.4));
      expect(s.dkGridId, isNull);
      expect(s.dkGridName, isNull);
      expect(s.dkGridZone, isNull);
      expect(s.dkGridTariff, isNull);
    });
  });

  group('4. the battery and the boiler card use one time switch', () {
    test('Settings.load reads the block the card keeps, for its kind',
        () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..boiler = BoilerKind.electric;
      await s.save();
      await SharedPreferencesAsync().setString(boilerClockKey,
          boilerClockMemoryText((kind: BoilerKind.electric,
              clock: const BoilerClock(11, 14), offset: 60)));
      final back = (await Settings.load())!;
      expect(back.boilerClockKept, const BoilerClock(11, 14));
      back.boiler = BoilerKind.heatPump;
      expect(back.boilerClockKept, isNull,
          reason: 'a block for another kind of boiler is not kept');
    });
  });

  group('5. a step back to this version kept newer settings', () {
    test('unknown keys are written back as read', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final newer = {...s.toJson(), 'aFutureSetting': {'x': 1}};
      final back = Settings.fromJson(newer).toJson();
      expect(back['aFutureSetting'], {'x': 1});
      // Known keys are this version's own.
      expect(Settings.fromJson(newer).unknownKeys.keys, ['aFutureSetting']);
    });
  });
  group('6. "Alles wissen" left the saving and the logs', () {
    test('the newer store is wiped too, but not the purchase, nor what '
        'other parts of the phone keep there', () async {
      final newer = SharedPreferencesAsync();
      await newer.setString('sun_log_v2', '{"own":["2026-11-10|wasmachine"]}');
      await newer.setString('net_log_v1', '[]');
      await newer.setString('sun_log_corrupt_backup', 'x');
      await newer.setString('access_v2', '{}');
      await newer.setString('household_leave_v1', '[]');
      await newer.setString('sync_tag_v1', '1a2b3c4d');
      // iOS: the notification plugin's own key in the same UserDefaults.
      await newer.setInt('callback_handle', 7);
      await wipeForStartOver();
      final left = await newer.getKeys();
      expect(left, isNot(contains('sun_log_v2')));
      expect(left, isNot(contains('net_log_v1')));
      expect(left, isNot(contains('sun_log_corrupt_backup')));
      expect(left, containsAll(['access_v2', 'household_leave_v1',
          'callback_handle']));
      // Update 2 (u2house, D41): the install's tag goes too.
      expect(left, isNot(contains('sync_tag_v1')));
    });
  });
}
