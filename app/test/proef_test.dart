// Free trial of 21 days, then a one-time purchase (lib/data/access.dart,
// lib/billing/shop.dart). After the trial only today's overview is free.
import 'package:clock/clock.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

class FakeShop implements Shop {
  final _events = StreamController<ShopEvent>.broadcast();
  int buys = 0;
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async {
    buys++;
    await Access.setPurchased(true);
    _events.add(ShopEvent.bought);
    return true;
  }

  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => _events.stream;
}

/// The button under a run: "Aangezet", or "Timer gezet" for a timer.
Finder _markButton() => find.byWidgetPredicate(
    (w) => w is Text && (w.data == S.gedaan || w.data == S.timerGezet));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    shop = FakeShop();
  });

  group('the trial', () {
    final start = DateTime.utc(2026, 11, 1, 9);
    Access a({bool bought = false}) =>
        Access(trialStartUtc: start, purchased: bought);

    test('21 days, counted on the phone', () {
      expect(a().trialDaysLeft(start), 21);
      expect(a().trialDaysLeft(start.add(const Duration(days: 20))), 1);
      expect(a().unlocked(start.add(const Duration(days: 20, hours: 23))),
          isTrue);
      expect(a().unlocked(start.add(const Duration(days: 21))), isFalse);
      expect(a(bought: true).unlocked(start.add(const Duration(days: 400))),
          isTrue);
      expect(a(bought: true).inTrial(start), isFalse);
    });

    test('starts once and never moves', () async {
      await Access.startTrialIfNeeded(nowUtc: start);
      await Access.startTrialIfNeeded(nowUtc: start.add(const Duration(days: 9)));
      expect((await Access.load()).trialStartUtc, start);
    });

    test('texts in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.proefNog(1), isNot(s.proefNog(2)));
        expect(s.koopKnop('€ 2,99'), contains('€ 2,99'));
        expect(s.koopKnop(null), isNotEmpty);
      }
    });
  });

  Future<void> pumpToday(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 5000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final now = roofToday();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'}),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: const [1.0, 1.0]),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  // Pinned in the morning on the roof's clock: today's runs are still ahead.
  testWidgets('during the trial everything is there, with the days left',
      (t) => atRoofTime(8, 0, () async {
    await Access.startTrialIfNeeded();
    await pumpToday(t);
    expect(find.byType(PaywallCard), findsNothing);
    expect(_markButton(), findsWidgets);
    expect(find.text(S.nogGratis(21)), findsOneWidget);
  }));

  // Pinned in the morning on the roof's clock: today's runs are still ahead.
  testWidgets('after the trial: today\'s overview, then the purchase',
      (t) => atRoofTime(8, 0, () async {
    await Access.startTrialIfNeeded(
        nowUtc: clock.now().toUtc().subtract(const Duration(days: 30)));
    await pumpToday(t);
    // The overview of today stays: the verdict and the chart.
    expect(find.byType(PaywallCard), findsOneWidget);
    expect(_markButton(), findsNothing);
    expect(find.text(S.koopKnop('€ 2,99')), findsOneWidget);
    // Tomorrow is a paid part.
    await t.tap(find.text(S.morgen));
    await t.pump();
    expect(find.byType(PaywallCard), findsOneWidget);
    await t.tap(find.text(S.vandaag));
    for (var i = 0; i < 3; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }

    await t.tap(find.text(S.koopKnop('€ 2,99')));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect((shop as FakeShop).buys, 1);
    expect(find.byType(PaywallCard), findsNothing);
    expect(_markButton(), findsWidgets);
  }));

  group('no way to buy on this phone (25 October 2026)', () {
    final start = DateTime.utc(2026, 11, 1, 9);
    final later = start.add(const Duration(days: 60));

    test('everything stays open, without a trial counter', () {
      const free = Access(
          trialStartUtc: null, purchased: false, storeCannotSell: true);
      final a = Access(
          trialStartUtc: start, purchased: false, storeCannotSell: true);
      expect(a.unlocked(later), isTrue);
      expect(a.inTrial(start), isFalse);
      expect(a.freeHere, isTrue);
      expect(free.freeHere, isTrue);
      // Bought earlier: that counts, not the free reason.
      final bought =
          Access(trialStartUtc: start, purchased: true, storeCannotSell: true);
      expect(bought.freeHere, isFalse);
      // Without the flag nothing changes.
      expect(Access(trialStartUtc: start, purchased: false).unlocked(later),
          isFalse);
    });

    test('stored, and taken back when buying works again', () async {
      expect((await Access.load()).storeCannotSell, isFalse);
      await Access.setStoreCannotSell(true);
      expect((await Access.load()).storeCannotSell, isTrue);
      await Access.setStoreCannotSell(false);
      expect((await Access.load()).storeCannotSell, isFalse);
    });

    test('only a clear answer from Google Play counts', () {
      // Unsupported country (and similar), or not offered in this country.
      expect(PlayShop.cannotSellFrom(BillingResponse.billingUnavailable, false),
          isTrue);
      expect(PlayShop.cannotSellFrom(BillingResponse.itemUnavailable, false),
          isTrue);
      // The product is there: buying works.
      expect(PlayShop.cannotSellFrom(BillingResponse.ok, true), isFalse);
      // An empty list is also a product not set up yet: no free app for
      // everyone because of that.
      expect(PlayShop.cannotSellFrom(BillingResponse.ok, false), isNull);
      // Offline or Play busy: keep what we had.
      for (final c in [
        BillingResponse.networkError,
        BillingResponse.serviceUnavailable,
        BillingResponse.serviceDisconnected,
        BillingResponse.error,
      ]) {
        expect(PlayShop.cannotSellFrom(c, false), isNull, reason: '$c');
      }
    });

    test('texts in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.gratisHierKort, isNotEmpty);
        expect(s.gratisHier, contains('Google Play'));
      }
    });

    // Pinned in the morning on the roof's clock: today's runs are still ahead.
    testWidgets('after the trial the plan is there, without a purchase card',
        (t) => atRoofTime(8, 0, () async {
      await Access.startTrialIfNeeded(
          nowUtc: clock.now().toUtc().subtract(const Duration(days: 30)));
      await Access.setStoreCannotSell(true);
      await pumpToday(t);
      expect(find.byType(PaywallCard), findsNothing);
      expect(_markButton(), findsWidgets);
    }));

    // Pinned in the morning on the roof's clock: today's runs are still ahead.
    testWidgets('during the trial no counter: there is nothing to run out',
        (t) => atRoofTime(8, 0, () async {
      await Access.startTrialIfNeeded();
      await Access.setStoreCannotSell(true);
      await pumpToday(t);
      expect(find.text(S.proefNog(21)), findsNothing);
      expect(_markButton(), findsWidgets);
    }));
  });

  testWidgets('restore without a purchase on this account says so',
      (t) async {
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      // In a list, as on Today: the card is taller than this test screen.
      home: Scaffold(
          body: ListView(children: [PaywallCard(onUnlocked: () {})])),
    ));
    await t.pump();
    await t.ensureVisible(find.text(S.herstelKnop));
    await t.pump();
    await t.tap(find.text(S.herstelKnop));
    await t.pump();
    await t.pump();
    expect(find.text(S.geenAankoop), findsOneWidget);
  });
}
