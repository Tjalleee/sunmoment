import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import '../core/place_clock.dart' show utcNow;
import '../data/access.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart' show SystemChannel;
import 'tip_jar.dart';

/// What the screens need from the store. A fake replaces it in tests.
abstract class Shop {
  /// The price as the store (Google Play or the App Store) shows it
  /// ("€ 2,99", "US$ 2.99"), or null when the store is not reachable.
  Future<String?> price();

  /// The same price as a number and its currency (ISO 4217), to compare
  /// with what the app counted; null when the store is not reachable.
  Future<StorePrice?> priceInfo();

  /// Opens the store's purchase sheet. The result arrives later through
  /// [changes] (bought, failed or cancelled).
  Future<bool> buy();

  /// Asks the store which purchases this account owns (new phone, reinstall):
  /// true = found, false = none on this account, null = no answer.
  Future<bool?> restore();

  /// Fires after the purchase state may have changed.
  Stream<ShopEvent> get changes;
}

enum ShopEvent {
  bought,
  failed,
  cancelled,
  pending,

  /// iOS: the App Store's free trial product was bought (or found again),
  /// so the trial runs (Access.appleTrial).
  trialStarted,

  /// iOS: the free trial product waits for approval (Ask to Buy). Update
  /// 4 (u4money, a50 #24): not [pending], which is about a payment.
  trialPending,

  /// The store no longer lists the purchase (a refund): the full version
  /// closed again (owner, 13 November 2026).
  refunded,

  /// 18.11.1: the store's answer could not be stored on this phone (a
  /// full phone): said as such, not as a failed purchase.
  storageFailed,
}

/// A store with a free trial product: the App Store (iOS). Apple wants a
/// trial of an app without subscription as a free Non-Consumable named
/// "XX-day Trial" (App Review Guidelines 3.1.1; internal notes, 2b).
abstract class TrialShop {
  /// Opens Apple's sheet for the free trial product. The result arrives
  /// through [Shop.changes] ([ShopEvent.trialStarted], or failed or
  /// cancelled). False when the store could not be asked.
  Future<bool> startTrial();

  /// Whether the store gives the trial product now (review 6, §11.10):
  /// false without network, when not signed in to the App Store, or while
  /// the product is not approved yet. Asked again at every call, so
  /// "Opnieuw proberen" on the purchase card is a real new try.
  Future<bool> trialAvailable();
}

/// A store where a code can be redeemed for the full version (E7): an
/// App Store offer code (Apple's own sheet) or a Google Play promo code
/// (Google's redeem page; the purchase then comes in as a normal one).
abstract class CodeShop {
  /// Opens the store's way to redeem a code; false when it could not.
  Future<bool> redeemCode();
}

/// Google Play's page to redeem a promo code (it opens the Play Store).
const playRedeemUrl = 'https://play.google.com/redeem';

/// A price as the store gives it: the text to show ("€ 2,99"), and the
/// amount and currency behind it.
class StorePrice {
  final String text;
  final double amount;
  final String currency;
  const StorePrice(this.text, this.amount, this.currency);
}

/// The tip jar (r4-m5, review 4 #49; [kTipJar]): one consumable product,
/// bought as often and as many at once as one likes (owner, 23 November
/// 2026), and a big tip, one at a time (owner, 28 November 2026). They
/// unlock nothing and need no restore (internal notes, "Fooienpot").
abstract class TipShop {
  /// The tip as the store sells it; null when the store is not reachable
  /// or the product does not exist.
  Future<TipOffer?> tipOffer();

  /// Opens the store's sheet for [quantity] tips in one transaction
  /// (clamped to 1 … [TipOffer.maxQuantity]); false when it could not.
  Future<bool> tip(int quantity);

  /// The big tip ([bigTipProductId]) as the store sells it, always one;
  /// null when the store is not reachable or the product does not exist.
  Future<TipOffer?> bigTipOffer();

  /// Opens the store's sheet for one big tip; false when it could not.
  Future<bool> bigTip();

  /// A tip's outcome (bought, pending, failed, cancelled). Never on
  /// [Shop.changes]: a tip must not look like the full version.
  Stream<ShopEvent> get tipChanges;
}

/// A tip product as the store gives it (the small or the big tip).
class TipOffer {
  /// The price of one tip: the store's text, amount and currency.
  final StorePrice price;

  /// How many tips the app itself can ask for in one transaction: up to
  /// [kAppleTipMaxQuantity] on the App Store, 1 on Google Play, where the
  /// app cannot pass a quantity at all ([storePicksQuantity]).
  final int maxQuantity;

  /// Google Play: the number is chosen in Play's own purchase sheet (when
  /// multi-quantity is on for the product in Play Console).
  final bool storePicksQuantity;

  const TipOffer(this.price,
      {this.maxQuantity = 1, this.storePicksQuantity = false});
}

/// The app-wide shop. Replaced in tests.
Shop shop = PlayShop();

/// Google Play Billing via the in_app_purchase plugin; on iOS the App
/// Store through the same plugin (StoreKit 2). No server: the purchase is
/// checked with the store on the phone itself. A deliberate choice for a
/// one-off purchase without accounts: on a rooted or jailbroken phone the
/// check can be bypassed, which costs at most one sale and needs no
/// server that stores purchase tokens or personal data.
///
/// What differs on iOS ([usesAppleTrial]):
/// - "Aankoop herstellen" asks the App Store with restorePurchases (the
///   Android addition does not exist there);
/// - no "cannot sell here" check ([checkCanSell] is Android only);
/// - the free trial is a purchase too ([TrialShop.startTrial]).
class PlayShop implements Shop, TrialShop, TipShop, CodeShop {
  final _events = StreamController<ShopEvent>.broadcast();
  final _tipEvents = StreamController<ShopEvent>.broadcast();
  final _tipProducts = <String, ProductDetails>{};
  // The one shop lives as long as the app, and so does its listener.
  // ignore: cancel_subscriptions
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _product;
  ProductDetails? _trialProduct;

  /// iOS: whether the App Store reported the full version since the last
  /// [_restoreApple] began.
  bool _appleFoundFull = false;

  /// iOS (fixer 49, review r132): whether an App Store list since the last
  /// [_restoreApple] began had the trial product but not the full version.
  /// [_restoreApple] acts on it only when the restore ended without an
  /// error: the plugin leaves an entitlement that fails verification out
  /// of the list and reports it as an error afterwards.
  bool _appleNotListed = false;

  /// Purchase lists being handled now, and how many were handled in all:
  /// [_restoreApple] waits for the App Store's answer with these.
  int _handling = 0;
  int _handled = 0;

  /// How long "Aankoop herstellen" waits for the App Store's answer
  /// (review 6, §1.7).
  @visibleForTesting
  Duration restoreLimit = const Duration(seconds: 5);

  /// 18.5.1: how long any other question to the store may take. No answer
  /// in time counts as no answer, so no button stays waiting for ever.
  /// None under `flutter test` (as JsonStore.acrossIsolates): widget tests
  /// use this shop without a store, and a waiting timer fails them; the
  /// tests of the limit set it.
  @visibleForTesting
  Duration? storeLimit = _inFlutterTest ? null : const Duration(seconds: 8);

  static final bool _inFlutterTest = () {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }();

  /// [f] within [storeLimit]: a [TimeoutException] when late.
  Future<T> _limited<T>(Future<T> f) {
    final limit = storeLimit;
    return limit == null ? f : f.timeout(limit);
  }

  /// [InAppPurchase.isAvailable] within [storeLimit]; false when late.
  Future<bool> _available() async {
    try {
      return await _limited(_iap.isAvailable());
    } on TimeoutException {
      return false;
    }
  }

  /// iOS: asks the App Store to synchronise this account's purchases
  /// (StoreKit 2, AppStore.sync; the plugin's own addition). Only behind
  /// the restore button: Apple may ask for the password. Replaced in
  /// tests.
  /// P043-0: how long AppStore.sync may take. It often shows Apple's
  /// sign-in sheet, and typing a password takes longer than [restoreLimit];
  /// the wait for the answer starts only after the sync returns.
  @visibleForTesting
  Duration appleSyncLimit = const Duration(minutes: 2);

  @visibleForTesting
  Future<void> Function() appleSync = () => InAppPurchase.instance
      .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
      .sync();

  InAppPurchase get _iap => InAppPurchase.instance;

  Future<void>? _starting;

  /// Listens to purchases and refreshes the stored state. Call once at
  /// start; safe without Google Play (it then does nothing). Calls while it
  /// runs share that run: two listeners would report every purchase twice.
  Future<void> start() {
    if (_sub != null) return Future.value();
    return _starting ??= _start().whenComplete(() => _starting = null);
  }

  AppLifecycleListener? _life;

  /// Group BR: from now on [resumed] at every return to the app (main.dart,
  /// once).
  void followApp() =>
      _life ??= AppLifecycleListener(onResume: () => unawaited(resumed()));

  /// Group BR: the app comes back to the front. A store that could not be
  /// reached at the start (no network yet) is asked again. And while a
  /// payment waits (cash, a slow bank), Google Play is asked whether it
  /// came through: before, the full version opened only after the app was
  /// closed and started anew.
  @visibleForTesting
  Future<void> resumed() async {
    if (_sub == null) return start();
    if (usesAppleTrial) return; // the App Store reports it on the stream
    try {
      if (!await Access.buyPending()) return;
      final owned = await _refreshOwned();
      // The payment was cancelled or never made: said, or the buy button
      // came back without a word.
      if (owned == false && !await Access.buyPending()) {
        _events.add(ShopEvent.failed);
      }
    } catch (e) {
      await logError('shop', e, typeOnly: true);
    }
  }

  Future<void> _start() async {
    try {
      if (!await _available()) return;
      // Cycle 2, round 6: an error from the store goes into the error log
      // (the feedback screen shows it), not nowhere.
      _sub = _iap.purchaseStream.listen(handlePurchases,
          onError: (Object e) => logError('shop.stream', e));
      if (usesAppleTrial) {
        // What this Apple account owns (the full version, the trial's
        // start). Silent: StoreKit 2 reads the current entitlements, no
        // sign-in sheet.
        await _restoreApple(limit: const Duration(seconds: 1));
      } else {
        await _refreshOwned();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('shop: $e');
      await logError('shop', e);
    }
    // Google Play only: the App Store gives no such answer.
    if (!usesAppleTrial) await checkCanSell();
  }

  /// iOS: asks the App Store for this account's purchases (StoreKit 2:
  /// Transaction.currentEntitlements). They come back through the
  /// purchase stream as "restored" ([_onPurchases]), around the time the
  /// call returns. True when the full version was among them.
  ///
  /// Review 6, §1.7: no fixed second of waiting. It waits until the full
  /// version was reported, or until an answer was handled completely after
  /// the call returned, at most [limit]. An account that owns nothing may
  /// send no answer at all: then the whole [limit] passes, and the caller
  /// says "nog niets gevonden", never "there is none" (a late answer still
  /// opens the app through its own event).
  ///
  /// [sync] (the button only): first AppStore.sync, so a phone that was
  /// just signed in gets its purchases; a failure there (cancelled
  /// sign-in, no network) does not stop the restore.
  ///
  /// An empty answer never takes a purchase away: it can also mean "not
  /// signed in", and a buyer must never be locked out by that. Only an
  /// answer that does list this account's trial product, and not the
  /// full version, counts as "not listed" ([_onPurchases]).
  Future<bool> _restoreApple({required Duration limit, bool sync = false}) async {
    _appleFoundFull = false;
    _appleNotListed = false;
    final before = _handled;
    if (sync) {
      try {
        await appleSync().timeout(appleSyncLimit);
      } catch (e) {
        await logError('shop.sync', e);
      }
    }
    // After the sync: a slow sign-in must not use up the wait (P043-0).
    final deadline = DateTime.now().add(limit);
    // Fixer 49 (r132): only a restore that ended without an error and in
    // time is a full answer. The plugin sends the list first and then an
    // error for every entitlement it could not verify (a jailbroken phone,
    // a damaged receipt): such a list may miss a real purchase.
    var clean = true;
    try {
      await _iap
          .restorePurchases()
          .timeout(limit, onTimeout: () => clean = false);
    } catch (_) {
      clean = false;
      rethrow;
    }
    const step = Duration(milliseconds: 50);
    while (!_appleFoundFull && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(step);
      // An answer came and is handled completely: that was it.
      if (_handled > before && _handling == 0) {
        await Future<void>.delayed(step);
        if (_handling == 0) break;
      }
    }
    // The purchase is stored before it counts as found.
    while (_handling > 0 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(step);
    }
    // iOS, a refund: see [_onPurchases].
    if (clean && _appleNotListed && !_appleFoundFull) {
      if (await Access.noteNotListed()) {
        // Review 9 #8 (R9B): Today says it once.
        await _noteRefund();
        _events.add(ShopEvent.refunded);
      }
    }
    return _appleFoundFull;
  }

  /// Asks Google Play whether it can sell the product to this account, and
  /// stores the answer ([Access.storeCannotSell]). Only a clear answer is
  /// stored; offline or any doubt keeps what we had.
  ///
  /// It uses the plugin's own connection. The plugin keeps ONE Play
  /// connection on the Android side: a second manager would take over the
  /// purchase callbacks, and closing it would close that connection too,
  /// after which nobody could buy (review of 25 October 2026).
  @visibleForTesting
  Future<void> checkCanSell() async {
    try {
      final platform = InAppPurchasePlatform.instance;
      if (platform is! InAppPurchaseAndroidPlatform) return;
      // ignore: invalid_use_of_visible_for_testing_member
      final m = platform.billingClientManager;
      // Not connected: no answer (and no retry loop on a broken Play).
      if (!await m.runWithClientNonRetryable((c) => c.isReady())) return;
      final r = await m.runWithClientNonRetryable((c) => c.queryProductDetails(
          productList: const [
            ProductWrapper(
                productId: Access.productId, productType: ProductType.inapp)
          ]));
      final verdict = cannotSellFrom(
          r.billingResult.responseCode, r.productDetailsList.isNotEmpty);
      if (verdict != null) await Access.setStoreCannotSell(verdict);
    } catch (e) {
      if (kDebugMode) debugPrint('shop: $e');
      await logError('shop', e);
    }
  }

  /// What a product query says about selling here: true = Google Play
  /// cannot sell to this account, false = it can, null = no clear answer.
  ///
  /// "Billing unavailable" includes "the user is in an unsupported
  /// country" (Google's BillingResponseCode documentation); "item
  /// unavailable" means the product is not offered in the user's country.
  /// An empty list without an error is no clear answer: it is also what a
  /// product that is not set up yet looks like, and that must never make
  /// the app free for everyone.
  @visibleForTesting
  static bool? cannotSellFrom(BillingResponse code, bool productFound) =>
      switch (code) {
        BillingResponse.billingUnavailable ||
        BillingResponse.itemUnavailable =>
          true,
        BillingResponse.ok when productFound => false,
        _ => null,
      };

  /// What the purchases Google Play lists say about the full version:
  /// true = bought, false = listed but not paid (pending, cancelled,
  /// refunded), null = not listed. Not listed (in a clear answer) is what
  /// a refund with "revoke" looks like: [Access.noteNotListed] takes the
  /// full version away at the second such answer, a day or more after
  /// the first (owner, 13 November 2026). One answer is no proof: a phone
  /// with several Google accounts may have asked another one.
  @visibleForTesting
  static bool? ownedFrom(Iterable<PurchaseDetails> purchases) {
    final full = [
      for (final p in purchases)
        if (p.productID == Access.productId) p
    ];
    if (full.isEmpty) return null;
    return full.any((p) =>
        p.status == PurchaseStatus.purchased ||
        p.status == PurchaseStatus.restored);
  }

  /// Whether this Google account owns the product (null: no answer); also
  /// undoes a purchase Play lists as not paid ([ownedFrom]), and notes a
  /// clear answer without the purchase ([Access.noteNotListed]: a refund).
  /// No answer (an error, no network): nothing changes.
  Future<bool?> _refreshOwned() async {
    final android =
        _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    final QueryPurchaseDetailsResponse past;
    try {
      past = await _limited(android.queryPastPurchases());
    } on TimeoutException {
      return null; // 18.5.1: no answer, keep what we had
    }
    if (past.error != null) return null; // unknown: keep what we had
    final verdict = ownedFrom(past.pastPurchases);
    // Logic cycle 2, round 2: listed only as waiting for the payment (cash,
    // a slow bank): the card keeps saying so. "Not bought" here cleared
    // that note at every start, and the buy button came back for a
    // purchase Google Play was still waiting on.
    final waiting = verdict == false &&
        past.pastPurchases.any((p) =>
            p.productID == Access.productId &&
            p.status == PurchaseStatus.pending);
    if (waiting) {
      await Access.setBuyPending(true);
    } else if (verdict == true) {
      // Update 1 (C35): found here for the first time (paid while the app
      // was closed, a promo code redeemed in the Play Store, a restore
      // after a revoke): news, so the screens and the morning pipeline
      // hear it (main.dart), as a purchase on the stream does.
      final full = past.pastPurchases.firstWhere(
          (p) =>
              p.productID == Access.productId &&
              p.status == PurchaseStatus.purchased,
          orElse: () => past.pastPurchases
              .firstWhere((p) => p.productID == Access.productId));
      if (await _nowBought(full, paidKnown: false)) _sayBought();
    } else if (verdict == false) {
      await Access.setPurchased(false);
    } else if (await Access.noteNotListed()) {
      // Review 9 #8 (R9B): Today says it once.
      await _noteRefund();
      _events.add(ShopEvent.refunded);
    }
    final owned = verdict ?? false;
    // Only a paid purchase is acknowledged: a pending one cannot be yet.
    for (final p in past.pastPurchases) {
      // Fixer 48 (r127): a tip Play still lists was never consumed (paid
      // after the app closed, or the app stopped first): only the
      // plugin's in-memory list consumes one, in the run that bought it.
      // Acknowledged only, it would stay "owned" and every later tip
      // would fail. Consumed here, and thanked for once.
      if (tipProductIds.contains(p.productID)) {
        if (p.status == PurchaseStatus.purchased) {
          if (await _consumeTip(p)) {
            _tipEvents.add(ShopEvent.bought);
          } else if (p.pendingCompletePurchase) {
            await _iap.completePurchase(p); // or Google refunds it
          }
        }
        continue;
      }
      if (p.pendingCompletePurchase && p.status == PurchaseStatus.purchased) {
        await _iap.completePurchase(p);
      }
    }
    return owned;
  }

  /// Fixer 49 (review r127): Today's card says the full version is off
  /// again. Only noted when that is true: still in the trial, free on
  /// request, nothing to lock or "cannot sell here" keep everything open.
  Future<void> _noteRefund() async {
    if ((await Access.load()).unlocked(utcNow())) return;
    await Access.noteRefund();
  }

  /// One list from the store's purchase stream. Public for the flow tests
  /// (review 6, §11.11): they send the lists a real store would.
  @visibleForTesting
  Future<void> handlePurchases(List<PurchaseDetails> list) async {
    _handling++;
    try {
      await _onPurchases(list);
    } finally {
      _handling--;
      _handled++;
    }
  }

  /// Update 2 (u2money, D76): how many times [ShopEvent.bought] was sent,
  /// so a [restore] does not send it again for what was just said, and
  /// the automatic restore after redeeming a code ([restoreAfterCode])
  /// never acknowledges a purchase the stream already announced (before:
  /// two events, two runs of the morning pipeline).
  int _boughtSaid = 0;

  void _sayBought() {
    _boughtSaid++;
    _events.add(ShopEvent.bought);
  }

  /// Update 2 (u2money, D76): [_nowBought] one at a time, so a list on
  /// the stream and a refresh at the same moment cannot both read "not
  /// bought yet" and both send it.
  Future<void> _boughtQueue = Future.value();

  /// Whether this run opened the store's purchase sheet ([buy]): only then
  /// is an iOS purchase known to be paid at the store's price. A purchase
  /// that comes in another way (an offer code, Ask to Buy approved later)
  /// may have cost nothing or another amount: then nothing is noted.
  bool _buyOpened = false;

  /// Google Play's sheet for a tip is open ([tip], [bigTip]) and has not
  /// answered yet.
  bool _tipSheetOpen = false;

  /// Update 4 (u4money, a50 #24): iOS, Apple's offer-code sheet was
  /// opened in this run ([redeemCode]) after the last own purchase
  /// sheet: a purchase that comes in now is the code's. What it cost is
  /// unknown (often nothing), so the earned-back card names no price.
  @visibleForTesting
  bool codeSheetOpened = false;

  /// Stores the full version as bought. True when it was not bought here
  /// before. Update 1 (audit 30, dim. 17): the card "De volledige versie
  /// staat weer uit" goes when the purchase comes back, and a purchase
  /// that comes back notes what was paid again (a revoke cleared it).
  ///
  /// What was paid ([Access.setPaid], for "SunMoment heeft zich
  /// terugverdiend") only when it is known to be a paid order ([paidOrder]):
  /// a Google Play promo code (E7) is a purchase without an order id and
  /// cost nothing.
  ///
  /// Update 2 (u2money, D76): a Google Play purchase known to be free (no
  /// order id) notes that ([Access.setPaidFree]), so the earned-back card
  /// never says it cost the store's price. One at a time ([_boughtQueue]).
  Future<bool> _nowBought(PurchaseDetails p, {bool paidKnown = true}) {
    final done = _boughtQueue.then((_) => _nowBoughtOnce(p, paidKnown));
    _boughtQueue = done.then((_) {}, onError: (_) {});
    return done;
  }

  Future<bool> _nowBoughtOnce(PurchaseDetails p, bool paidKnown) async {
    final before = (await Access.load()).purchased;
    await Access.setPurchased(true);
    if (!before) await Access.closeRefundNotice();
    if ((paidKnown || !before) && paidOrder(p, ownSheet: _buyOpened)) {
      final d = await _details();
      if (d != null && d.rawPrice > 0) {
        await Access.setPaid(d.price, d.rawPrice, d.currencyCode);
      }
    } else if (!before &&
        (knownFree(p) || (usesAppleTrial && codeSheetOpened))) {
      await Access.setPaidFree();
    }
    return !before;
  }

  /// Update 2 (u2money, D76): whether [p] is known to have cost nothing:
  /// a Google Play purchase without an order id (a promo code). An App
  /// Store purchase outside the own sheet may be a restore of a paid one:
  /// never known free.
  @visibleForTesting
  static bool knownFree(PurchaseDetails p) =>
      p is GooglePlayPurchaseDetails &&
      p.billingClientPurchase.orderId.isEmpty;

  /// Whether [p] is known to be paid at the store's price (E7).
  /// Google Play: a purchase with an order id (a promo code or a test
  /// purchase has none). App Store: only a purchase from this app's own
  /// purchase sheet ([ownSheet]); an offer code also arrives as
  /// "purchased". Any other store: as before.
  @visibleForTesting
  static bool paidOrder(PurchaseDetails p, {required bool ownSheet}) {
    if (p is GooglePlayPurchaseDetails) {
      return p.billingClientPurchase.orderId.isNotEmpty;
    }
    if (usesAppleTrial) return ownSheet;
    return true;
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    // Before any await: [_restoreApple] reads this while it waits.
    if (list.any((p) =>
        p.productID == Access.productId &&
        (p.status == PurchaseStatus.purchased ||
            p.status == PurchaseStatus.restored))) {
      _appleFoundFull = true;
    }
    // iOS, a refund (owner, 13 November 2026): the App Store's list of what this account owns has its trial
    // product (so the answer is real, and of this account) but not the
    // full version: a revoked purchase is no longer among the current
    // entitlements. An empty list says nothing.
    //
    // Update 1 (C34): so a buyer who never took the free trial product
    // keeps the full version after an Apple refund. That is a known,
    // accepted exemption (internal notes, "Geld terug"): an empty
    // list is also what a phone not signed in to the App Store gives, and
    // a buyer must never be locked out by that.
    if (usesAppleTrial &&
        list.any((p) =>
            p.productID == Access.trialProductId &&
            p.status == PurchaseStatus.restored) &&
        !list.any((p) => p.productID == Access.productId)) {
      // Fixer 49 (r132): [_restoreApple] decides once the restore ended
      // without an error.
      _appleNotListed = true;
    }
    for (final p in list) {
      if (p.productID == Access.trialProductId) {
        await _onTrial(p);
        continue;
      }
      if (tipProductIds.contains(p.productID)) {
        await _onTip(p);
        continue;
      }
      // Google Play: a cancelled or failed sheet (also "already owned")
      // comes with no product at all (in_app_purchase_android gives
      // productID '' when Play's list is empty). It is the answer of the
      // sheet that is open, or the buy button turned for ever.
      if (p.productID.isEmpty &&
          !usesAppleTrial &&
          (p.status == PurchaseStatus.canceled ||
              p.status == PurchaseStatus.error)) {
        if (_tipSheetOpen) {
          await _onTip(p);
          continue;
        }
        if (!_buyOpened) continue;
      } else if (p.productID != Access.productId) {
        continue;
      }
      // 18.11.1: a storage error never skips the acknowledgement (Google
      // refunds a purchase that is not acknowledged) and is always said.
      try {
        await _onFull(p);
      } catch (e) {
        await logError('shop.keep', e, typeOnly: true);
        _sheetAnswered();
        _events.add(ShopEvent.storageFailed);
      } finally {
        // Google refunds a purchase that is not acknowledged within 3 days.
        if (p.pendingCompletePurchase &&
            (p.status == PurchaseStatus.purchased ||
                p.status == PurchaseStatus.restored)) {
          await _iap.completePurchase(p);
        }
      }
    }
  }

  /// 18.9.1: Google Play's answer that this account owns the full
  /// version already (bought earlier, or on another phone).
  @visibleForTesting
  static bool alreadyOwned(PurchaseDetails p) {
    final e = p.error;
    if (e == null) return false;
    bool has(String s) => s.toLowerCase().contains('alreadyowned');
    return has(e.code) || has(e.message);
  }

  /// One purchase of the full version from the stream ([_onPurchases]).
  Future<void> _onFull(PurchaseDetails p) async {
    switch (p.status) {
      case PurchaseStatus.purchased:
        // Update 1 (audit 30, dim. 17): StoreKit 2 forwards every
        // Transaction.updates entry as "purchased", a revoked (refunded)
        // one too. When the full version is already bought here, that is
        // no new purchase: no "Gekocht", and the note of a store answer
        // without it ([Access.noteNotListed]) stays.
        if (usesAppleTrial && (await Access.load()).purchased) break;
        // Update 2 (u2money, D76): only news is an event.
        if (await _nowBought(p)) _sayBought();
        _sheetAnswered();
      case PurchaseStatus.restored:
        // iOS restores at every start ([_restoreApple]): only news is
        // an event (it runs the morning pipeline, main.dart).
        if (await _nowBought(p, paidKnown: false)) _sayBought();
      case PurchaseStatus.pending:
        // Review 9 #7 (R9B): kept, so the card keeps saying it.
        await Access.setBuyPending(true);
        _events.add(ShopEvent.pending);
      case PurchaseStatus.canceled:
        await Access.setBuyPending(false);
        _sheetAnswered();
        _events.add(ShopEvent.cancelled);
      case PurchaseStatus.error:
        await Access.setBuyPending(false);
        _sheetAnswered();
        // 18.9.1: "already owned" is no failure: restore it instead.
        if (!usesAppleTrial && alreadyOwned(p)) {
          final said = _boughtSaid;
          final owned = await _refreshOwned();
          if (owned == true) {
            if (_boughtSaid == said) _sayBought();
            return;
          }
        }
        _events.add(ShopEvent.failed);
    }
  }

  /// Update 4 (u4money, a50 #24): the purchase sheet (own or offer
  /// code) gave its answer: a later purchase is no longer known to come
  /// from it ([_buyOpened], [codeSheetOpened]).
  void _sheetAnswered() {
    _buyOpened = false;
    codeSheetOpened = false;
  }

  /// iOS: the free trial product. Its date (Apple's, the first purchase
  /// of this account) starts the trial; a restore never moves it later.
  Future<void> _onTrial(PurchaseDetails p) async {
    switch (p.status) {
      case PurchaseStatus.purchased || PurchaseStatus.restored:
        final ms = int.tryParse(p.transactionDate ?? '');
        final started = await Access.setAppleTrialStart(ms == null
            ? utcNow()
            : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));
        if (started || p.status == PurchaseStatus.purchased) {
          _events.add(ShopEvent.trialStarted);
        }
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      case PurchaseStatus.pending:
        _events.add(ShopEvent.trialPending);
      case PurchaseStatus.canceled:
        _events.add(ShopEvent.cancelled);
      case PurchaseStatus.error:
        _events.add(ShopEvent.failed);
    }
  }

  /// A tip (consumable): only said thanks for, whatever the quantity. It
  /// must still be completed, or Google refunds it after 3 days; the
  /// plugin consumes it ([tip], autoConsume), so the same tip can be given
  /// again. Consuming takes the purchase token, so a Play purchase of
  /// several tips is consumed whole.
  Future<void> _onTip(PurchaseDetails p) async {
    if (p.status != PurchaseStatus.pending) _tipSheetOpen = false;
    switch (p.status) {
      case PurchaseStatus.purchased:
        _tipEvents.add(ShopEvent.bought);
      case PurchaseStatus.restored:
        // A tip given earlier, handed back by a restore: no new tip, so
        // no second "thank you".
        break;
      case PurchaseStatus.pending:
        _tipEvents.add(ShopEvent.pending);
      case PurchaseStatus.canceled:
        _tipEvents.add(ShopEvent.cancelled);
      case PurchaseStatus.error:
        _tipEvents.add(ShopEvent.failed);
    }
    // Fixer 48 (r127): Google Play. A tip bought in an earlier run (a
    // payment that waited) is not on the plugin's list to consume.
    // Consumed here too; one the plugin consumed already gives an answer
    // that is not "ok", and nothing changes.
    if (!usesAppleTrial && p.status == PurchaseStatus.purchased) {
      await _consumeTip(p);
    }
    if (p.pendingCompletePurchase &&
        (p.status == PurchaseStatus.purchased ||
            p.status == PurchaseStatus.restored)) {
      await _iap.completePurchase(p);
    }
  }

  /// Fixer 48 (r127): consumes a Google Play tip, so it can be given
  /// again; whether Play said "ok".
  Future<bool> _consumeTip(PurchaseDetails p) async {
    try {
      final r = await _iap
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .consumePurchase(p);
      return r.responseCode == BillingResponse.ok;
    } catch (e) {
      await logError('shop.tip', e);
      return false;
    }
  }

  @override
  Future<TipOffer?> tipOffer() async {
    final d = await _tipDetails(tipProductId);
    if (d == null) return null;
    final apple = usesAppleTrial;
    return TipOffer(StorePrice(d.price, d.rawPrice, d.currencyCode),
        maxQuantity: apple ? min(kAppleTipMaxQuantity, kTipMaxQuantity) : 1,
        storePicksQuantity: !apple);
  }

  @override
  Future<TipOffer?> bigTipOffer() async {
    final d = await _tipDetails(bigTipProductId);
    if (d == null) return null;
    return TipOffer(StorePrice(d.price, d.rawPrice, d.currencyCode));
  }

  /// The store's tip product [id]; both tips are asked for at once.
  Future<ProductDetails?> _tipDetails(String id) async {
    if (_tipProducts[id] case final d?) return d;
    try {
      if (!await _available()) return null;
      final r = await _limited(
          _iap.queryProductDetails(tipProductIds.toSet()));
      for (final d in r.productDetails) {
        if (tipProductIds.contains(d.id)) _tipProducts[d.id] = d;
      }
    } catch (e) {
      await logError('shop.tip', e);
    }
    return _tipProducts[id];
  }

  @override
  Future<bool> tip(int quantity) async {
    await start();
    final d = await _tipDetails(tipProductId);
    if (d == null) return false;
    // iOS: the quantity goes with the payment (StoreKit, at most 10).
    // Android: launchBillingFlow takes no quantity; Play's sheet asks.
    final param = usesAppleTrial
        ? AppStorePurchaseParam(
            productDetails: d,
            quantity: quantity.clamp(1, kAppleTipMaxQuantity).toInt())
        : PurchaseParam(productDetails: d);
    return _tipOpened(await _iap.buyConsumable(purchaseParam: param));
  }

  bool _tipOpened(bool opened) {
    if (opened) {
      _tipSheetOpen = true;
      _buyOpened = false;
    }
    return opened;
  }

  @override
  Future<bool> bigTip() async {
    await start();
    final d = await _tipDetails(bigTipProductId);
    if (d == null) return false;
    return _tipOpened(await _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: d)));
  }

  @override
  Stream<ShopEvent> get tipChanges => _tipEvents.stream;

  Future<ProductDetails?> _trialDetails() async {
    if (_trialProduct != null) return _trialProduct;
    try {
      if (!await _available()) return null;
      final r = await _limited(
          _iap.queryProductDetails({Access.trialProductId}));
      if (r.productDetails.isNotEmpty) _trialProduct = r.productDetails.first;
    } catch (e) {
      await logError('shop.trial', e);
    }
    return _trialProduct;
  }

  @override
  Future<bool> trialAvailable() async {
    // A new question every time: an answer without the product is not
    // kept ([_trialDetails] only keeps a product it got).
    return await _trialDetails() != null;
  }

  @override
  Future<bool> startTrial() async {
    await start();
    final d = await _trialDetails();
    if (d == null) return false;
    return _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: d));
  }

  Future<ProductDetails?> _details() async {
    if (_product != null) return _product;
    try {
      if (!await _available()) return null;
      final r = await _limited(
          _iap.queryProductDetails({Access.productId}));
      if (r.productDetails.isNotEmpty) _product = r.productDetails.first;
    } catch (e) {
      await logError('shop.price', e);
    }
    return _product;
  }

  @override
  Future<String?> price() async => (await _details())?.price;

  @override
  Future<StorePrice?> priceInfo() async {
    final d = await _details();
    if (d == null || !(d.rawPrice > 0) || d.currencyCode.isEmpty) return null;
    return StorePrice(d.price, d.rawPrice, d.currencyCode);
  }

  @override
  Future<bool> buy() async {
    await start();
    final d = await _details();
    if (d == null) return false;
    final opened =
        await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: d));
    if (opened) {
      _buyOpened = true;
      _tipSheetOpen = false;
      codeSheetOpened = false;
    }
    return opened;
  }

  @override
  Future<bool?> restore() => _restore(ack: true);

  /// Update 2 (u2money, D76): the restore when the user comes back from
  /// redeeming a code (paywall.dart RedeemCodeButton): only news is an
  /// event, never "already bought" again.
  Future<bool?> restoreAfterCode() => _restore(ack: false);

  /// [ack]: the user asked; a purchase known already is acknowledged with
  /// [ShopEvent.bought] unless this restore said it itself.
  Future<bool?> _restore({required bool ack}) async {
    final said = _boughtSaid;
    await start();
    try {
      // The App Store's own way (Apple requires a restore button,
      // guideline 3.1.1). A found purchase sends its event itself.
      // "Not found" on iOS means "not found yet" (the purchase card says
      // so): the App Store's answer may still come.
      if (usesAppleTrial) {
        final found = await _restoreApple(limit: restoreLimit, sync: true);
        // Logic cycle 2, round 2: the App Store never lists a purchase
        // that waits (Ask to Buy, a slow payment), nor one that was
        // declined. Asked by the user ("Opnieuw kijken") and not found:
        // the buy button comes back, or a declined request kept it away
        // for ever. A request still waiting is simply asked again.
        if (!found && !(await Access.load()).purchased) {
          await Access.setBuyPending(false);
        }
        return found;
      }
      final owned = await _refreshOwned();
      // Already said by [_refreshOwned] when it is news (C35).
      if (owned == true && ack && _boughtSaid == said) _sayBought();
      return owned;
    } catch (e) {
      await logError('shop.restore', e);
      return null;
    }
  }

  /// Opens the system's link handler; replaced in tests.
  @visibleForTesting
  Future<bool> Function(String url) openUrl = SystemChannel.openUrl;

  /// iOS: Apple's sheet for an offer code (StoreKit; offer codes work for
  /// a one-time purchase since 29 October 2025, internal notes). The
  /// redeemed purchase arrives on the purchase stream. Android: Google
  /// Play's redeem page; the purchase is found when the user comes back
  /// ([restore]).
  @override
  Future<bool> redeemCode() async {
    try {
      if (usesAppleTrial) {
        await start();
        // Update 4 (u4money, a50 #24): what comes in now is the code's.
        _buyOpened = false;
        codeSheetOpened = true;
        await InAppPurchase.instance
            .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>()
            .presentCodeRedemptionSheet();
        return true;
      }
      return await openUrl(playRedeemUrl);
    } catch (e) {
      await logError('shop.code', e);
      return false;
    }
  }

  @override
  Stream<ShopEvent> get changes => _events.stream;
}
