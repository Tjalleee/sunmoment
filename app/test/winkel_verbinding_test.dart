// The "can Google Play sell here?" check must use the plugin's own Play
// connection and never close it. In review (25 October 2026) a second
// connection that was closed afterwards took the one connection of the
// plugin down with it: after that nobody could buy.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/data/access.dart';

class _FakeClient extends Fake implements BillingClient {
  BillingResponse answer = BillingResponse.billingUnavailable;
  int ends = 0;
  int queries = 0;

  @override
  Future<BillingResultWrapper> startConnection({
    required OnBillingServiceDisconnected onBillingServiceDisconnected,
    BillingChoiceMode billingChoiceMode = BillingChoiceMode.playBillingOnly,
    Object? pendingPurchasesParams, // type not exported by the plugin
  }) async =>
      const BillingResultWrapper(responseCode: BillingResponse.ok);

  @override
  Future<bool> isReady() async => true;

  @override
  Future<ProductDetailsResponseWrapper> queryProductDetails(
      {required List<ProductWrapper> productList}) async {
    queries++;
    return ProductDetailsResponseWrapper(
        billingResult: BillingResultWrapper(responseCode: answer),
        productDetailsList: const []);
  }

  @override
  Future<void> endConnection() async => ends++;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('asks through the plugin\'s connection and leaves it open',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final client = _FakeClient();
    var made = 0;
    final manager = BillingClientManager(billingClientFactory: (_, _) {
      made++;
      return client;
    });
    InAppPurchasePlatform.instance =
        InAppPurchaseAndroidPlatform(manager: manager);

    await PlayShop().checkCanSell();
    expect(client.queries, 1);
    expect(made, 1, reason: 'no second Play connection');
    expect(client.ends, 0, reason: 'the shared connection stays open');
    expect((await Access.load()).storeCannotSell, isTrue);

    // Buying works again: the flag goes, still on the same connection.
    client.answer = BillingResponse.ok;
    await PlayShop().checkCanSell();
    expect(client.ends, 0);
    expect(made, 1);
  });
}
