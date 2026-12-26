// Group BR: the trial, the free and the full version as the texts say: the
// last messages of the trial say that they stop, a payment that waited is
// asked again when the app comes back, and in Settings no closed part is
// silent about it.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/day_inputs.dart' show buildWeekOutlook;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_clock.dart';
import 'nep_meldingen.dart';

class _Store extends InAppPurchasePlatform {
  _Store(this.available);
  bool available;
  final stream = StreamController<List<PurchaseDetails>>.broadcast();
  int asked = 0;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => stream.stream;
  @override
  Future<bool> isAvailable() async {
    asked++;
    return available;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(productDetails: [], notFoundIDs: ids.toList());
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
      : super(BillingClientManager(
            billingClientFactory: (_, _) => _NoClient()));
  List<GooglePlayPurchaseDetails> owned = [];
  int asked = 0;
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
      {String? applicationUserName}) async {
    asked++;
    return QueryPurchaseDetailsResponse(pastPurchases: owned);
  }
}

List<GooglePlayPurchaseDetails> _full(PurchaseStateWrapper state) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
        orderId: 'o1',
        packageName: 'app',
        purchaseTime: 0,
        purchaseToken: 't',
        signature: '',
        products: const [Access.productId],
        isAutoRenewing: false,
        originalJson: '',
        isAcknowledged: true,
        purchaseState: state));

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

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

  group('the last messages of the trial', () {
    late FakeNotificationStore phone;
    setUp(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
    });

    Settings settings() => Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'morningNotification': true,
          'nudgeRhythm': 'every',
        })
          ..notifyHour = 7
          ..notifyMinute = 30;

    /// Every message planned now, with a trial that ends in [lockIn] days
    /// at 10:12.
    Future<List<String>> bodies(int? lockIn) async {
      final now = placeNow();
      final today = DateTime(now.year, now.month, now.day);
      final s = settings();
      final byDay = groupByLocalDay(await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10));
      await planMessages(s, byDay, now, buildWeekOutlook(s, byDay, today),
          lockAtUtc: lockIn == null
              ? null
              : placeDateUtc(
                  today.year, today.month, today.day + lockIn, 10, 12),
          inRoofZone: true,
          fetchedUtc: utcNow());
      return [
        for (final id in phone.pending.keys.toList()..sort())
          '${phone.pending[id]!['body']}'
      ];
    }

    const line =
        'Proefperiode: eindigt vandaag om 10:12. Daarna stoppen de meldingen.';

    test('the regular morning message', () => atRoofTime(18, 0, () async {
          final all = await bodies(1);
          expect(all, hasLength(1));
          expect(all.single, endsWith('\n$line'));
        }));

    test('one set ahead, only the last one', () => atRoofTime(18, 0, () async {
          final all = await bodies(4);
          expect(all.length, greaterThan(1));
          expect([for (final b in all) if (b.contains('stoppen')) b],
              hasLength(1));
          final ahead = [
            for (final e in phone.pending.entries)
              if (e.key >= aheadFirstId) '${e.value['body']}'
          ];
          expect(ahead.where((b) => b.endsWith('\n$line')), hasLength(1));
        }));

    test('bought or free: nothing about a trial', () =>
        atRoofTime(18, 0, () async {
          for (final b in await bodies(null)) {
            expect(b, isNot(contains('Proef')));
          }
        }));

    test('the evening before says "morgen"; earlier and later nothing', () {
      final lock = placeDateUtc(2027, 6, 16, 10, 12);
      expect(trialEndLine(placeDateUtc(2027, 6, 15, 20), lock),
          'Proefperiode: eindigt morgen om 10:12. Daarna stoppen de meldingen.');
      expect(trialEndLine(placeDateUtc(2027, 6, 15, 7), lock), isNull);
      expect(trialEndLine(placeDateUtc(2027, 6, 16, 11), lock), isNull);
      expect(trialEndLine(placeDateUtc(2027, 6, 16, 7), null), isNull);
    });

    test('in every language one line, never two full stops', () {
      final lock = placeDateUtc(2027, 6, 16, 10, 12);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = trialEndLine(placeDateUtc(2027, 6, 16, 7), lock)!;
        expect(t, contains(clockAt(lock).replaceAll(RegExp(r'\.$'), '')),
            reason: l.name);
        expect(t, isNot(contains('..')), reason: l.name);
        expect(t, isNot(contains('\n')), reason: l.name);
      }
    });
  });

  group('the store, when the app comes back', () {
    late _Store store;
    late _Play play;
    late List<ShopEvent> events;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    PlayShop open({bool available = true}) {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      InAppPurchasePlatform.instance = store = _Store(available);
      InAppPurchasePlatformAddition.instance = play = _Play();
      final s = PlayShop();
      events = [];
      addTearDown(s.changes.listen(events.add).cancel);
      return s;
    }

    test('a payment that waited and came through opens it', () async {
      final s = open();
      play.owned = _full(PurchaseStateWrapper.pending);
      await s.start();
      expect((await Access.load()).purchased, isFalse);
      expect(await Access.buyPending(), isTrue);
      play.owned = _full(PurchaseStateWrapper.purchased);
      await s.resumed();
      await Future<void>.delayed(Duration.zero);
      expect((await Access.load()).purchased, isTrue);
      expect(events, [ShopEvent.bought]);
      // Nothing waits any more: not asked at every return.
      final asked = play.asked;
      await s.resumed();
      expect(play.asked, asked);
    });

    test('a payment that was refused is said', () async {
      final s = open();
      play.owned = _full(PurchaseStateWrapper.pending);
      await s.start();
      await s.resumed();
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty, reason: 'still waiting');
      play.owned = [];
      await s.resumed();
      await Future<void>.delayed(Duration.zero);
      expect(events, [ShopEvent.failed]);
      expect(await Access.buyPending(), isFalse);
    });

    test('a store that was not there at the start is asked again', () async {
      final s = open(available: false);
      play.owned = _full(PurchaseStateWrapper.purchased);
      await s.start();
      expect((await Access.load()).purchased, isFalse);
      store.available = true;
      await s.resumed();
      expect((await Access.load()).purchased, isTrue);
    });
  });

  group('Settings', () {
    setUp(() => SettingsAccordion.debugAllOpen = true);
    tearDown(() => SettingsAccordion.debugAllOpen = false);

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> open(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 14000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      const channel = MethodChannel('app.sunmoment/widget');
      final asked = t.binding.defaultBinaryMessenger;
      asked.setMockMethodCallHandler(channel,
          (call) async => call.method == 'status' ? 'available' : null);
      addTearDown(() => asked.setMockMethodCallHandler(channel, null));
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: _utrecht()),
      ));
      await settle(t);
    }

    Future<void> trialStart(WidgetTester t, String at) => t.runAsync(() =>
        AccessStore.update((s) => s.put(AccessState.trialStartF, at)));

    testWidgets('after the trial the widget row and the car say it',
        (t) async {
      await trialStart(t, '2026-03-01T08:00:00.000Z');
      await open(t);
      expect(find.text('De widget hoort bij de volledige versie.'),
          findsOneWidget);
      expect(find.text('Auto en boiler horen bij de volledige versie.'),
          findsOneWidget);
    });

    testWidgets('in the trial neither, and the day it ends is there',
        (t) async {
      final now = DateTime.utc(2026, 12, 26, 9, 12);
      await withClock(Clock.fixed(now), () async {
        await trialStart(t, '2026-12-25T09:12:00.000Z');
        await open(t);
      });
      expect(find.byKey(const ValueKey('widget_volledig')), findsNothing);
      expect(find.byKey(const ValueKey('auto_volledig')), findsNothing);
      expect(find.text('Einde van je proef: vrijdag 15 januari, 10:12'),
          findsOneWidget);
    });

    testWidgets('bought: the way to the money back, and whose purchase',
        (t) async {
      await t.runAsync(() => Access.setPurchased(true));
      await open(t);
      expect(find.byKey(const ValueKey('gekocht_terug')), findsOneWidget);
      expect(find.text(S.koopAccountGoogle), findsOneWidget);
    });

    testWidgets('a purchase that cost nothing: no money back', (t) async {
      await t.runAsync(() async {
        await Access.setPurchased(true);
        await Access.setPaidFree();
      });
      await open(t);
      expect(find.byKey(const ValueKey('gekocht_terug')), findsNothing);
      expect(find.text(S.koopAccountGoogle), findsOneWidget);
    });
  });

  testWidgets('"Je besparing" after the trial names no button that is gone',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final log = (await t.runAsync(SunLog.load))!;
    for (final locked in [true, false]) {
      await t.pumpWidget(MaterialApp(
          home: SavingsScreen(
              key: ValueKey(locked),
              settings: _utrecht(),
              log: log,
              locked: locked)));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(
          find.textContaining(
              'Je beurten bijhouden hoort bij de volledige versie.'),
          locked ? findsOneWidget : findsNothing);
      expect(find.textContaining(S.zonweekLeegUitleg(S.timerGezet, S.gedaan)),
          locked ? findsNothing : findsOneWidget);
    }
  });
}
