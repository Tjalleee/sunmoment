// Purchase card, trial and free use (December 2026, group 18): a read
// error never locks; no store question waits for ever; "already owned" is
// a restore; a storage error still acknowledges; the free line follows
// the price plan; the trial's result is kept while it runs; the money is
// a saving; "little sun" only when the sun was the cause; earned back is
// judged on the amounts as shown.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/paywall_proef_2612_test.dart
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
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';

/// Storage that can fail on purpose.
final class _Prefs extends InMemorySharedPreferencesAsync {
  _Prefs() : super.empty();
  bool failFree = false;
  bool failWrites = false;
  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) {
    if (failFree && key == Access.freeOnRequestKey) {
      throw StateError('unreadable');
    }
    return super.getBool(key, options);
  }

  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) {
    if (failWrites) throw StateError('full');
    return super.setString(key, value, options);
  }
}

class _Store extends InAppPurchasePlatform {
  bool silent = false;
  final completed = <String>[];
  @override
  Stream<List<PurchaseDetails>> get purchaseStream =>
      const Stream<List<PurchaseDetails>>.empty();
  @override
  Future<bool> isAvailable() =>
      silent ? Completer<bool>().future : Future.value(true);
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) =>
      silent
          ? Completer<ProductDetailsResponse>().future
          : Future.value(ProductDetailsResponse(
              productDetails: const [], notFoundIDs: const []));
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);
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

class _Play extends InAppPurchaseAndroidPlatformAddition {
  _Play()
      : super(BillingClientManager(billingClientFactory: (_, _) => _NoClient()));
  List<GooglePlayPurchaseDetails> owned = [];
  bool silent = false;
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
          {String? applicationUserName}) =>
      silent
          ? Completer<QueryPurchaseDetailsResponse>().future
          : Future.value(QueryPurchaseDetailsResponse(pastPurchases: owned));
}

GooglePlayPurchaseDetails _full(PurchaseStateWrapper state) =>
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
        purchaseState: state)).single;

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    hasPanels: true,
    panels: 10);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Prefs prefs;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = prefs = _Prefs();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('18.4.1: an unreadable free_on_request_v1 never locks', () async {
    final s = _utrecht();
    await s.save();
    await Access.startTrialIfNeeded(
        nowUtc: utcNow().subtract(const Duration(days: 60)), settings: s);
    expect((await Access.load(settings: s)).unlocked(utcNow()), isFalse);
    prefs.failFree = true;
    expect((await Access.load(settings: s)).unlocked(utcNow()), isTrue);
    // Other callers still hear "not chosen".
    expect(await Access.freeOnRequestChosen(), isFalse);
  });

  group('the shop', () {
    late _Store store;
    late _Play play;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    PlayShop open() {
      InAppPurchasePlatform.instance = store = _Store();
      play = _Play();
      InAppPurchasePlatformAddition.instance = play;
      return PlayShop()
        ..restoreLimit = const Duration(milliseconds: 300)
        ..storeLimit = const Duration(milliseconds: 200);
    }

    test('18.5.1/18.19.1: a store that never answers: no price, no hang',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      store.silent = true;
      play.silent = true;
      expect(await s.price().timeout(const Duration(seconds: 2)), isNull);
      expect(await s.tipOffer().timeout(const Duration(seconds: 2)), isNull);
      expect(await s.restore().timeout(const Duration(seconds: 2)), isNull);
    });

    test('18.9.1: "already owned" restores the purchase', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      final events = <ShopEvent>[];
      final sub = s.changes.listen(events.add);
      play.owned = [_full(PurchaseStateWrapper.purchased)];
      final error = _full(PurchaseStateWrapper.unspecified_state)
        ..status = PurchaseStatus.error
        ..error = IAPError(
            source: 'google_play',
            code: 'purchase_error',
            message: 'BillingResponse.itemAlreadyOwned');
      expect(PlayShop.alreadyOwned(error), isTrue);
      await s.handlePurchases([error]);
      await Future<void>.delayed(Duration.zero);
      expect(events, [ShopEvent.bought]);
      expect((await Access.load()).purchased, isTrue);
      await sub.cancel();
    });

    test('18.11.1: a storage error still acknowledges and says so', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final s = open();
      final events = <ShopEvent>[];
      final sub = s.changes.listen(events.add);
      prefs.failWrites = true;
      final p = _full(PurchaseStateWrapper.purchased)
        ..pendingCompletePurchase = true;
      await s.handlePurchases([p]);
      await Future<void>.delayed(Duration.zero);
      expect(store.completed, [Access.productId]);
      expect(events, [ShopEvent.storageFailed]);
      await sub.cancel();
    });
  });

  group('18.12.1: the free line after the trial', () {
    Settings priceOnly() => _utrecht()
      ..ownTariff = const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR')
      ..dynamicContract = true;
    test('plan on the price (hourly prices): the cheap hours', () {
      final s = priceOnly();
      expect(s.planOnPriceOnly, isTrue);
      expect(freeAfterTrialLine(s), S.koopGratisDalUur);
    });
    test('timing quiet: no sunniest moment', () {
      final s = _utrecht()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR');
      expect(s.timingQuiet, isTrue);
      expect(freeAfterTrialLine(s), isNot(S.koopGratis));
    });
    test('an ordinary home with panels: unchanged', () {
      expect(freeAfterTrialLine(_utrecht()), S.koopGratis);
    });
  });

  group('18.16.1: the trial result is kept while the trial runs', () {
    const span = (from: '2026-11-01', to: '2026-11-03');
    test('kept during the trial, shown after the logs forgot', () async {
      const m = Measured(runs: 2, kwh: 3);
      expect((await keptTrialResult(m, span, over: false)).runs, 2);
      // 100 days later: the logs no longer have the runs.
      final later = await keptTrialResult(const Measured(),
          (from: '2026-11-01', to: '2026-11-21'),
          over: true);
      expect(later.runs, 2);
    });
    test('a larger fresh result wins and is kept', () async {
      await keptTrialResult(const Measured(runs: 1), span, over: false);
      expect(
          (await keptTrialResult(const Measured(runs: 3), span, over: false))
              .runs,
          3);
      expect((await keptTrialResult(const Measured(), span)).runs, 3);
    });
  });

  test('18.17.1: the money is said as a saving, in every language', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final with_ = S.proefResultaat(9, 2, '14', '€2,10');
      final without = S.proefResultaat(9, 2, '14', null);
      expect(with_, isNot(without), reason: l.name);
      expect(with_, contains('€2,10'), reason: l.name);
      expect(with_, startsWith(without), reason: l.name);
      // Not right after the word for "used".
      expect(with_.substring(without.length, without.length + 2),
          isNot(', '),
          reason: l.name);
    }
  });

  group('18.13.1: "little sun" only when the sun was the cause', () {
    const span = (from: '2026-11-01', to: '2026-11-21');
    test('a trial that was away: no cause named', () {
      final s = _utrecht();
      s.rhythm = s.rhythm.copyWith(
          awayFrom: '2026-10-30', awayUntil: '2026-11-25');
      expect(sunNotTheCause(s, span), isTrue);
    });
    test('an ordinary trial: the sun', () {
      expect(sunNotTheCause(_utrecht(), span), isFalse);
    });
    test('no panels: no cause named', () {
      expect(sunNotTheCause(_utrecht()..hasPanels = false, span), isTrue);
    });
    test('every language has the line without a cause', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.proefNietsGeteld(21), isNot(S.proefNietsGemeten(21)),
            reason: l.name);
        expect(S.bewarenMislukt, isNotEmpty, reason: l.name);
      }
    });
  });

  group('18.6.1: earned back on the amounts as shown', () {
    test('2,986 against 2,99: shown alike, so earned back', () {
      const m = Measured(runs: 5, money: 2.986, currency: 'EUR');
      expect(runsToEarnBack(m, 2.99, 'EUR'), 0);
    });
    test('an ordinary case', () {
      const m = Measured(runs: 5, money: 1.0, currency: 'EUR');
      expect(runsToEarnBack(m, 2.99, 'EUR'), 10);
    });
  });
}
