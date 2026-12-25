// Review 6 (internal notes), build agent R6-E: payment
// and trial. §11.1 the test build's short trial, §11.2 Today after the
// trial, §11.4 a netting household's amount "from 2027", §11.5 a trial
// without a ticked run, §11.6 one purchase per phone, a refund closes the full version (owner,
// 13 November 2026), §11.8 and §11.9 the
// reassurance, §11.10 iOS without the trial product, §11.11 purchase
// flows through the real PlayShop with a fake store, §1.7 the iOS
// restore, §25.1 the free cheap-hours line.
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/whole_words.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _home({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    applianceIds: {'wasmachine', 'vaatwasser'},
    contract: contract ?? const Contract(kind: ContractKind.single));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Widget _card(Widget card) =>
    _app(Scaffold(body: ListView(children: [card])));

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(400, 2000);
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

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance = data.isEmpty
      ? InMemorySharedPreferencesAsync.empty()
      : InMemorySharedPreferencesAsync.withData(data);
}

String _iso(DateTime d) => isoDay(d);

/// The screens' shop: a price, nothing else.
class _PriceShop implements Shop {
  final String? shown = '€ 2,99';
  @override
  Future<String?> price() async => shown;
  @override
  Future<StorePrice?> priceInfo() async =>
      shown == null ? null : StorePrice(shown!, 2.99, 'EUR');
  @override
  Future<bool> buy() async => false;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

/// A store that has not answered yet.
class _SlowShop extends _PriceShop {
  final _never = Completer<StorePrice?>();
  @override
  Future<String?> price() => _never.future.then((p) => p?.text);
  @override
  Future<StorePrice?> priceInfo() => _never.future;
}

/// The App Store as the purchase card sees it; the trial product can be
/// missing (no network, not signed in).
class _AppleShop extends _PriceShop implements TrialShop {
  bool trialThere;
  int asked = 0;
  _AppleShop({this.trialThere = true});
  @override
  Future<bool> trialAvailable() async {
    asked++;
    return trialThere;
  }

  @override
  Future<bool> startTrial() async => trialThere;
}

/// A store behind the real [PlayShop]: the plugin's platform interface,
/// with a purchase stream the test feeds.
class _FakeStore extends InAppPurchasePlatform {
  final stream = StreamController<List<PurchaseDetails>>.broadcast();
  final completed = <String>[];
  int restores = 0;

  /// What a restore sends, and how long after the call returned.
  List<PurchaseDetails>? onRestore;
  Duration restoreDelay = Duration.zero;

  /// Fixer 49 (r132): the plugin's error after the list, for an
  /// entitlement that failed verification.
  Exception? restoreError;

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
  Future<bool> buyConsumable(
          {required PurchaseParam purchaseParam, bool autoConsume = true}) async =>
      true;
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);
  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restores++;
    final list = onRestore;
    if (list != null) {
      unawaited(Future<void>.delayed(restoreDelay, () => stream.add(list)));
    }
    final error = restoreError;
    if (error != null) {
      await Future<void>.delayed(restoreDelay + const Duration(milliseconds: 10));
      throw error;
    }
  }
}

class _NoClient extends Fake implements BillingClient {
  @override
  Future<BillingResultWrapper> startConnection({
    required OnBillingServiceDisconnected onBillingServiceDisconnected,
    BillingChoiceMode billingChoiceMode = BillingChoiceMode.playBillingOnly,
    Object? pendingPurchasesParams, // type not exported by the plugin
  }) async =>
      const BillingResultWrapper(responseCode: BillingResponse.ok);

  @override
  Future<bool> isReady() async => false;
}

/// Google Play's list of this account's purchases ("Aankoop herstellen",
/// and the check at every start).
class _PlayAddition extends InAppPurchaseAndroidPlatformAddition {
  _PlayAddition()
      : super(BillingClientManager(billingClientFactory: (_, _) => _NoClient()));
  List<GooglePlayPurchaseDetails> owned = [];

  /// Google Play gave no answer (no network, a billing error).
  IAPError? error;
  @override
  Future<QueryPurchaseDetailsResponse> queryPastPurchases(
          {String? applicationUserName}) async =>
      QueryPurchaseDetailsResponse(pastPurchases: owned, error: error);
}

PurchaseDetails _purchase(String id, PurchaseStatus status,
        {bool complete = true, String? date}) =>
    PurchaseDetails(
        productID: id,
        verificationData: PurchaseVerificationData(
            localVerificationData: '', serverVerificationData: '', source: ''),
        transactionDate: date,
        status: status)
      ..pendingCompletePurchase = complete;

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
        isAcknowledged: true,
        purchaseState: state));

void main() {
  late Shop oldShop;
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    _prefs();
    useLanguage(AppLanguage.nl);
    oldShop = shop;
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
    shop = oldShop;
  });

  group('§11.1 the test build\'s short trial', () {
    final start = DateTime.utc(2026, 11, 2, 9);

    test('a production build keeps 21 days; a test build its own, on the '
        'calendar', () {
      // Run with --dart-define=TEST_TRIAL_DAYS=3 to see the other half.
      if (!Access.testTrial) {
        expect(Access.trialDays, 21);
        return;
      }
      expect(Access.trialDays, inInclusiveRange(1, 20));
      // No usable day at all: the test build ends on the calendar (as
      // every trial does since 28 November 2026).
      final a = Access(
          trialStartUtc: start,
          purchased: false,
          usableSince: isoDay(placeTime(start)));
      final end = start.add(const Duration(days: Access.trialDays));
      expect(a.trialEndUtc, end);
      expect(a.inTrial(end.subtract(const Duration(hours: 1))), isTrue);
      expect(a.unlocked(end.add(const Duration(minutes: 1))), isFalse);
    });
  });

  group('§25.1 the free cheap hours', () {
    final friday = DateTime(2026, 11, 13);
    final monday = DateTime(2026, 11, 16);

    test('the night tariff: the morning\'s end and the night to come', () {
      final s = _home(panels: false, contract: _night);
      final cheap = freeCheapHours(s.tariffSchedule!, monday);
      expect(cheap.allDay, isFalse);
      expect([
        for (final w in cheap.spans)
          '${clockAt(w.fromUtc)}-${clockAt(w.toUtc)}'
      ], [
        '00:00-07:00',
        '23:00-07:00'
      ]);
      expect(FreeCheapLine.textOf(s, monday),
          S.prijsGoedkoopTitel('00:00–07:00, 23:00–07:00', isToday: true));
    });

    test('never "23:00–23:00" into a day that is cheap all day', () {
      final s = _home(
          panels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)],
              weekendCheap: true));
      final cheap = freeCheapHours(s.tariffSchedule!, friday);
      expect(clockAt(cheap.spans.last.fromUtc), '23:00');
      expect(clockAt(cheap.spans.last.toUtc), '07:00');
      // Saturday itself: cheap all day, said in words.
      expect(FreeCheapLine.textOf(s, DateTime(2026, 11, 14)),
          S.heleDagGoedkoop);
    });

    test('not with panels, hourly prices or one price', () {
      expect(FreeCheapLine.textOf(_home(contract: _night), monday), isNull);
      expect(
          FreeCheapLine.textOf(
              _home(panels: false, contract: _night)..dynamicContract = true,
              monday),
          isNull);
      expect(FreeCheapLine.textOf(_home(panels: false), monday), isNull);
    });

    Future<void> today(WidgetTester t, Settings s, {int daysAgo = 70}) async {
      t.view.physicalSize = const Size(400, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      shop = _PriceShop();
      await s.save();
      await SharedPreferencesAsync().setString(
          'access_trial_start_utc',
          utcNow().subtract(Duration(days: daysAgo)).toIso8601String());
      final now = roofToday();
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: const [1.0, 1.0]),
      )));
      await _settle(t);
    }

    testWidgets('Today after the trial, no panels, cheap hours: the hours '
        'and the purchase card, no timer and no plan',
        (t) => atRoofTime(9, 40, () async {
              final s = _home(panels: false, contract: _night);
              await today(t, s);
              expect(t.takeException(), isNull);
              expect(find.byKey(const ValueKey('gratis_daluren')),
                  findsOneWidget);
              expect(find.text(
                      keepRanges(FreeCheapLine.textOf(s, roofToday())!)),
                  findsOneWidget);
              expect(find.byType(PaywallCard), findsOneWidget);
              // What stays free is said on the card too.
              expect(find.text(S.koopGratisDal), findsOneWidget);
              expect(find.text(S.koopOok), findsOneWidget);
              // No run, no timer button: those are bought.
              expect(find.text(S.timerGezet), findsNothing);
              expect(find.text(S.gedaan), findsNothing);
            }));

    // Lux 11: panels with the plan on the price alone keep the free
    // cheap hours on Today's own tab (was: only on Tomorrow).
    testWidgets('Today after the trial, panels with the plan on the price '
        'alone: the free cheap hours on today\'s tab',
        (t) => atRoofTime(9, 40, () async {
              final s = _home(contract: _night)
                ..ownTariff =
                    const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR');
              expect(s.planOnPriceOnly, isTrue);
              await today(t, s);
              expect(t.takeException(), isNull);
              expect(find.byKey(const ValueKey('gratis_daluren')),
                  findsOneWidget);
              expect(find.byType(PaywallCard), findsOneWidget);
            }));

    // Open points 16 Nov (competitor check #9): hourly prices without
    // panels keep the cheap hours too (was: only the purchase card).
    testWidgets('hourly prices without panels: the cheap hours still to '
        'come, then the purchase card; tomorrow once its prices are known',
        (t) async {
      const dk = 'Europe/Copenhagen';
      final s = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.1,
          lon: 10.2,
          hasPanels: false,
          applianceIds: {'wasmachine', 'vaatwasser'})
        ..dynamicContract = true;
      final d = roofToday(dk);
      String iso(DateTime x) => isoDay(x);
      // Cheap 02–05 (gone at 09:40) and 12–15; dear 17–21.
      String file(DateTime day, {bool tomorrow = false}) => jsonEncode({
            'v': 1,
            'zone': 'DK1',
            'day': iso(day),
            'start': placeToUtc(day).toIso8601String(),
            'step': 60,
            'p': [
              for (var h = 0; h < 24; h++)
                (h >= 2 && h < 5) || (!tomorrow && h >= 12 && h < 15)
                    ? 20.0
                    : h >= 17 && h < 21
                        ? 200.0
                        : 100.0
            ],
          });
      final tomorrow = DateTime(d.year, d.month, d.day + 1);
      addTearDown(() {
        priceFilesUrl = '';
        priceHttpClient = http.Client.new;
      });
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((req) async => req.url.path
              .endsWith('/${iso(d)}.json')
          ? http.Response(file(d), 200)
          : req.url.path.endsWith('/${iso(tomorrow)}.json')
              ? http.Response(file(tomorrow, tomorrow: true), 200)
              : http.Response('', 404));
      await withClock(
          Clock.fixed(placeToUtc(DateTime(d.year, d.month, d.day, 16))),
          () async {
        t.view.physicalSize = const Size(400, 2400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        shop = _PriceShop();
        await s.save();
        await SharedPreferencesAsync().setString('access_trial_start_utc',
            utcNow().subtract(const Duration(days: 70)).toIso8601String());
        await t.pumpWidget(_app(TodayScreen(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(d.year, d.month, d.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        )));
        await _settle(t);
        usePlaceZone(dk);
        expect(t.takeException(), isNull);
        // 16:00: 12–15 is over; nothing cheap is left today.
        expect(find.byKey(const ValueKey('gratis_daluren')), findsNothing);
        expect(find.byType(PaywallCard), findsOneWidget);
        // The card says what stays free.
        expect(find.text(S.koopGratisDalUur), findsOneWidget);
        // Tomorrow: its cheap hours, free as well.
        await t.tap(find.text(S.morgen).first);
        await _settle(t);
        expect(find.byKey(const ValueKey('gratis_daluren')), findsOneWidget);
        // (The ranking of the day is price_advice's; here only that the
        // line is tomorrow's.)
        expect(
            find.textContaining(S.prijsGoedkoopTitel('', isToday: false)),
            findsOneWidget);
        expect(find.text(S.timerGezet), findsNothing);
      });
    });

    test('hourly prices: the free line is the cheap hours not yet over',
        () {
      usePlaceZone('Europe/Copenhagen');
      final s = Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.1,
          lon: 10.2,
          hasPanels: false)
        ..dynamicContract = true;
      final day = DateTime(2026, 11, 16);
      PriceHour h(int at, PriceRank r) => PriceHour(
          startUtc: placeToUtc(DateTime(2026, 11, 16, at)),
          endUtc: placeToUtc(DateTime(2026, 11, 16, at + 1)),
          mean: 1,
          rank: r);
      final hours = [
        for (var at = 0; at < 24; at++)
          h(
              at,
              (at >= 2 && at < 5) || (at >= 12 && at < 15)
                  ? PriceRank.cheap
                  : PriceRank.normal)
      ];
      expect(
          FreeCheapLine.textOf(s, day,
              hours: hours,
              nowUtc: placeToUtc(DateTime(2026, 11, 16, 9, 40))),
          S.prijsGoedkoopTitel('12:00–15:00', isToday: true));
      expect(
          FreeCheapLine.textOf(s, day,
              hours: hours,
              isToday: false,
              nowUtc: placeToUtc(DateTime(2026, 11, 15, 16))),
          S.prijsGoedkoopTitel('02:00–05:00, 12:00–15:00', isToday: false));
      // Nothing left, or no prices yet: no line.
      expect(
          FreeCheapLine.textOf(s, day,
              hours: hours,
              nowUtc: placeToUtc(DateTime(2026, 11, 16, 16))),
          isNull);
      expect(FreeCheapLine.textOf(s, day), isNull);
      // With panels: not this line (the sunny moment stays free there).
      expect(
          FreeCheapLine.textOf(s..hasPanels = true, day,
              hours: hours,
              nowUtc: placeToUtc(DateTime(2026, 11, 16, 9, 40))),
          isNull);
    });

    testWidgets('§11.2 Today after the trial with panels: the sunny moment '
        'stays, the plan is the purchase card',
        (t) => atRoofTime(9, 40, () async {
              await today(t, _home());
              expect(t.takeException(), isNull);
              expect(find.byKey(const ValueKey('gratis_daluren')),
                  findsNothing);
              expect(find.byType(PaywallCard), findsOneWidget);
              expect(find.text(S.koopGratis), findsOneWidget);
              expect(find.text(S.timerGezet), findsNothing);
              // No trial counter after the trial.
              expect(find.textContaining('Proefperiode'), findsNothing);
            }));

    testWidgets('§1.34 no panels, one price: no trial counter (the settings '
        'are stored, as in the app)',
        (t) => atRoofTime(9, 40, () async {
              await today(t, _home(panels: false), daysAgo: 0);
              expect(find.byType(PaywallCard), findsNothing);
              expect(find.textContaining('Proefperiode'), findsNothing);
            }));

    testWidgets('§11.8 the last days: the banner says that nothing is paid '
        'by itself and what stays free',
        (t) => atRoofTime(9, 40, () async {
              await today(t, _home(),
                  daysAgo: Access.trialDays - 1);
              final line = find.byKey(const ValueKey('proef_niets_doen'));
              expect(line, findsOneWidget);
              expect(t.widget<Text>(line).data,
                  '${S.nooitVanzelf} ${S.koopGratis}');
            }));
  });

  group('the purchase card', () {
    // Past the cap: over, however few usable days there were.
    Map<String, Object> afterTrial(DateTime now,
            {List<String> runs = const [], List<String> usable = const []}) =>
        {
          'access_trial_start_utc':
              now.toUtc().subtract(const Duration(days: 70)).toIso8601String(),
          'access_usable_since_v1':
              _iso(now.subtract(const Duration(days: 70))),
          if (usable.isNotEmpty) 'access_usable_days_v1': usable,
          if (runs.isNotEmpty)
            'sun_log_v2': jsonEncode({'own': runs, 'starts': {}}),
        };

    testWidgets('SCEN #9: at ×2.0 the button fits on one screen with the '
        'price', (t) async {
      shop = _PriceShop();
      // A phone: 412 × 915 dp.
      t.view.physicalSize = const Size(412, 915);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(Builder(
          builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: Scaffold(
                  body: ListView(
                      children: [PaywallCard(onUnlocked: () {})]))))));
      await _settle(t);
      final price = t.getRect(find.byKey(const ValueKey('koop_prijs_plek')));
      final button = t.getRect(find.byKey(const ValueKey('koop_knop')));
      // The money back stays before the tap (test/voorwaarden_test.dart).
      final back = t.getRect(find.byKey(const ValueKey('koop_herroeping')));
      expect(back.bottom, lessThan(button.top));
      expect(button.bottom - price.top, lessThan(915));
      expect(t.takeException(), isNull);
    });

    testWidgets('a screen reader hears that the price is still coming',
        (t) async {
      shop = _SlowShop();
      _tall(t);
      final handle = t.ensureSemantics();
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await t.pump();
      expect(find.byKey(const ValueKey('koop_prijs_wacht')), findsOneWidget);
      expect(find.bySemanticsLabel(S.winkelBezig), findsWidgets);
      handle.dispose();
    });

    testWidgets('§11.9 how one pays, that nothing happens by itself, and '
        'the money-back line, not the smallest', (t) async {
      shop = _PriceShop();
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      expect(find.text(S.koopVia('Google Play')), findsOneWidget);
      // SCEN #4: "Niets loopt door" stands under the price; no second
      // "Je hoeft niets te doen" under the button.
      expect(find.text(S.nooitVanzelf), findsNothing);
      final legal =
          t.widget<Text>(find.byKey(const ValueKey('koop_herroeping')));
      // Owner, 13 November 2026: the right of withdrawal stays; the
      // waiver went (internal notes, 43).
      expect(legal.data,
          'Niet tevreden? Binnen 14 dagen krijg je je geld terug. Stuur ons een bericht via Instellingen → Hulp en info → Vragen en hulp.');
      // 13 November 2026: no "made by one person" sentence any more.
      expect(S.koopMens,
          'Met je aankoop betaal je het weerbericht en blijft de app zonder reclame en zonder SunMoment-account.');
      final small = Theme.of(t.element(find.byType(PaywallCard)))
          .textTheme
          .bodySmall!
          .fontSize!;
      expect(legal.style!.fontSize!, greaterThan(small));
      // R5-B (user test, 7): said to everyone, linked or not; SCEN #5:
      // behind "Meer over kopen".
      await t.ensureVisible(find.text(S.meerOverKopen));
      await t.tap(find.text(S.meerOverKopen));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koop_per_telefoon')), findsOneWidget);
    });

    testWidgets('iOS names the App Store', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _PriceShop();
      await SharedPreferencesAsync().setString('access_apple_trial_v1',
          utcNow().subtract(const Duration(days: 30)).toIso8601String());
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      expect(find.text(S.koopVia('App Store')), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('§11.6 linked to housemates: one purchase per phone, on '
        'the card and on the housemates screen', (t) async {
      _prefs({
        'household_v1': jsonEncode({
          'id': '0123456789abcdef0123456789abcdef',
          'key': base64.encode(List.filled(32, 7)),
          'device': 'fedcba9876543210fedcba9876543210',
          'others': 1,
        }),
      });
      shop = _PriceShop();
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      await t.ensureVisible(find.text(S.meerOverKopen));
      await t.tap(find.text(S.meerOverKopen));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koop_per_telefoon')), findsOneWidget);
      expect(find.text(S.koopAccountGoogle), findsOneWidget);

      await t.pumpWidget(_app(const HouseholdScreen()));
      await _settle(t);
      expect(find.byKey(const ValueKey('huis_per_telefoon')), findsOneWidget);
    });

    testWidgets('§11.4 a netting Dutch household: what the kWh are worth '
        'from 2027, never "earned back"', (t) async {
      final now = DateTime(2026, 12, 8, 10);
      await withClock(Clock.fixed(now), () async {
        // In the trial's first days: inside a test build's short trial
        // too (§11.1).
        _prefs(afterTrial(now, runs: [
          for (final d in [69, 68])
            for (final id in ['wasmachine', 'vaatwasser'])
              '${_iso(now.subtract(Duration(days: d)))}|$id',
        ]));
        shop = _PriceShop();
        final s = _home();
        await t.pumpWidget(_card(
            PaywallCard(onUnlocked: () {}, settings: s, onOpenTariff: () {})));
        await _settle(t);
        expect(find.byKey(const ValueKey('proef_resultaat')), findsOneWidget);
        final later = find.byKey(const ValueKey('proef_waard_later'));
        expect(later, findsOneWidget);
        final text = t.widget<Text>(later).data!;
        expect(text, contains('2027'));
        expect(text, contains('€'));
        expect(find.byKey(const ValueKey('som_proef_later')), findsOneWidget);
        // No promise before 2027.
        expect(find.byKey(const ValueKey('proef_terug')), findsNothing);
      });
    });

    testWidgets('§11.5 no run ticked: the days the app had a plan',
        (t) async {
      final now = DateTime(2026, 12, 8, 10);
      await withClock(Clock.fixed(now), () async {
        _prefs(afterTrial(now, usable: [
          for (final d in [25, 22, 20, 14, 9, 8, 7, 3, 2])
            _iso(now.subtract(Duration(days: d))),
        ]));
        shop = _PriceShop();
        await t.pumpWidget(_card(PaywallCard(
            onUnlocked: () {}, settings: _home(), onOpenTariff: () {})));
        await _settle(t);
        expect(find.text(S.proefGeenTik(9)), findsOneWidget);
        expect(find.text(S.proefNietsGemeten(Access.trialDays)), findsNothing);
      });
    });

    testWidgets('§11.5 no plan either: the old sentence', (t) async {
      final now = DateTime(2026, 12, 8, 10);
      await withClock(Clock.fixed(now), () async {
        _prefs(afterTrial(now));
        shop = _PriceShop();
        await t.pumpWidget(_card(PaywallCard(
            onUnlocked: () {}, settings: _home(), onOpenTariff: () {})));
        await _settle(t);
        expect(
            find.text(S.proefNietsGemeten(Access.trialDays)), findsOneWidget);
      });
    });

    testWidgets('§11.10 iOS, no trial product from the App Store: a clear '
        'card with "Opnieuw proberen", and the app stays closed', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final store = _AppleShop(trialThere: false);
      shop = store;
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
      expect(find.byKey(const ValueKey('proef_winkel_weg')), findsOneWidget);
      expect(find.text(S.proefWinkelWeg), findsOneWidget);
      expect(
          t
              .widget<FilledButton>(find.byKey(const ValueKey('proef_start')))
              .onPressed,
          isNull);
      // Owner, 12 November 2026: not opened for free.
      final a = await t.runAsync(Access.load);
      expect(a!.trialNotStarted, isTrue);
      expect(a.unlocked(utcNow()), isFalse);

      // Still nothing: it stays, and says so.
      final retry = find.byKey(const ValueKey('proef_opnieuw'));
      await t.ensureVisible(retry);
      await t.tap(retry);
      await _settle(t);
      expect(store.asked, 2);
      expect(find.byKey(const ValueKey('proef_winkel_weg')), findsOneWidget);

      // The store is back: the trial can start.
      store.trialThere = true;
      await t.ensureVisible(retry);
      await t.tap(retry);
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_winkel_weg')), findsNothing);
      expect(
          t
              .widget<FilledButton>(find.byKey(const ValueKey('proef_start')))
              .onPressed,
          isNotNull);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('§1.7 iOS restore finds nothing: "not yet", never "none"',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      shop = _AppleShop();
      _tall(t);
      await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
      await _settle(t);
      final restore = find.text(S.herstelKnop);
      await t.ensureVisible(restore);
      await t.tap(restore);
      await _settle(t);
      expect(find.text(S.herstelNogNiets), findsOneWidget);
      expect(find.text(S.geenAankoopIos), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('§11.11 purchase flows through PlayShop', () {
    late _FakeStore store;
    late _PlayAddition play;

    // The plugin registers the real store the first time it is asked, on
    // Android and iOS: ask once on another platform, the fakes go in after.
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });

    Future<(PlayShop, List<ShopEvent>)> open() async {
      store = _FakeStore();
      InAppPurchasePlatform.instance = store;
      play = _PlayAddition();
      InAppPurchasePlatformAddition.instance = play;
      final s = PlayShop()..restoreLimit = const Duration(milliseconds: 600);
      final events = <ShopEvent>[];
      s.changes.listen(events.add);
      return (s, events);
    }

    Future<void> tick() => Future<void>.delayed(Duration.zero);

    test('a deferred payment: pending opens nothing; paid later (the app '
        'was closed) opens it, and the purchase is acknowledged', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.pending)]);
      await tick();
      expect(events, [ShopEvent.pending]);
      expect((await Access.load()).purchased, isFalse);
      expect(store.completed, isEmpty,
          reason: 'a pending purchase cannot be acknowledged');

      // Play still lists it as pending at the next start: not bought.
      play.owned = _playPurchase(PurchaseStateWrapper.pending);
      expect(await s.restore(), isFalse);
      expect((await Access.load()).purchased, isFalse);

      // Paid while the app was closed: a new shop (a new start) sees it.
      play.owned = _playPurchase(PurchaseStateWrapper.purchased);
      final (s2, events2) = await open();
      play.owned = _playPurchase(PurchaseStateWrapper.purchased);
      expect(await s2.restore(), isTrue);
      await tick();
      expect((await Access.load()).purchased, isTrue);
      expect(events2, [ShopEvent.bought]);

      // Or the app was open: the stream says "purchased".
      await s2.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await tick();
      expect(store.completed, [Access.productId]);
      expect((await Access.paid())?.amount, 2.99);
    });

    // Owner, 13 November 2026 (replaces "refunded stays bought"): after
    // a refund the full version closes again.
    Future<T> later<T>(Duration d, Future<T> Function() body) =>
        withClock(Clock.fixed(clock.now().toUtc().add(d)), body);

    test('bought, then refunded: Google Play no longer lists it, and the '
        'second clear answer a day later closes the full version', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      // The trial ended long ago.
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 90)));
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await tick();
      expect(events, [ShopEvent.bought]);
      expect((await Access.load()).purchased, isTrue);

      // After the refund ("revoke") Google Play no longer lists it. One
      // such answer is no proof (another account may have been asked).
      play.owned = [];
      expect(await s.restore(), isFalse);
      expect((await Access.load()).purchased, isTrue);
      // Again within the day: still nothing changes.
      await later(const Duration(hours: 5), () async {
        expect(await s.restore(), isFalse);
        expect((await Access.load()).purchased, isTrue);
      });
      // A day later, still not listed: the full version closes.
      await later(const Duration(hours: 25), () async {
        expect(await s.restore(), isFalse);
        await tick();
        final a = await Access.load();
        expect(a.purchased, isFalse);
        expect(a.unlocked(utcNow().add(const Duration(days: 400))), isFalse);
        expect(await Access.paid(), isNull);
      });
      expect(events, [ShopEvent.bought, ShopEvent.refunded]);
      // Fixer 49 (r127): the full version is off, so Today says so.
      expect(await Access.refundNoticeDue(), isTrue);
    });

    test('fixer 49 (r127): refunded while the trial still runs: no card '
        'that says the full version is off', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 3)));
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await tick();
      play.owned = [];
      expect(await s.restore(), isFalse);
      await later(const Duration(hours: 25), () async {
        expect(await s.restore(), isFalse);
        await tick();
        final a = await Access.load();
        expect(a.purchased, isFalse);
        expect(a.unlocked(utcNow()), isTrue, reason: 'the trial runs');
      });
      expect(events, [ShopEvent.bought, ShopEvent.refunded]);
      expect(await Access.refundNoticeDue(), isFalse);
    });

    test('no answer from Google Play (an error, no network) never takes '
        'the purchase away, however often', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      await Access.setPurchased(true);
      play
        ..owned = []
        ..error = IAPError(source: 'google_play', code: 'x', message: 'down');
      for (final h in [0, 30, 300, 3000]) {
        await later(Duration(hours: h), () async {
          expect(await s.restore(), isNull);
          expect((await Access.load()).purchased, isTrue, reason: '$h');
        });
      }
      expect(events, isEmpty);
    });

    test('not listed once, then listed again: the note is forgotten',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, _) = await open();
      await Access.setPurchased(true);
      play.owned = [];
      await s.restore();
      await later(const Duration(hours: 2), () async {
        play.owned = _playPurchase(PurchaseStateWrapper.purchased);
        expect(await s.restore(), isTrue);
      });
      // Much later one answer without it: only the first note again.
      await later(const Duration(days: 9), () async {
        play.owned = [];
        await s.restore();
        expect((await Access.load()).purchased, isTrue);
      });
    });

    test('iOS: a revoked purchase (the trial product is listed, the full '
        'version is not) closes at the second answer; an empty answer '
        'never does', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, events) = await open();
      await Access.setPurchased(true);
      final trial = [
        _purchase(Access.trialProductId, PurchaseStatus.restored,
            date: '${DateTime.utc(2026, 11, 1).millisecondsSinceEpoch}')
      ];
      // An empty answer: not signed in, or nothing at all. No proof.
      for (final h in [0, 30, 300]) {
        await later(Duration(hours: h), () async {
          await s.handlePurchases([]);
          expect((await Access.load()).purchased, isTrue, reason: '$h');
        });
      }
      // Fixer 49 (r132): the list counts only through a restore that
      // ended without an error.
      s
        ..appleSync = () async {}
        ..restoreLimit = const Duration(seconds: 2);
      store.onRestore = trial;
      await later(const Duration(hours: 400), () async {
        await s.handlePurchases(trial);
        await s.restore();
        expect((await Access.load()).purchased, isTrue);
      });
      await later(const Duration(hours: 430), () async {
        await s.handlePurchases(trial);
        await tick();
        expect((await Access.load()).purchased, isTrue,
            reason: 'a list outside a restore is no answer');
        await s.restore();
        await tick();
        expect((await Access.load()).purchased, isFalse);
      });
      expect(events, contains(ShopEvent.refunded));
    });

    test('iOS (fixer 49, r132): a restore that ends with the plugin\'s '
        'error (an entitlement failed verification) takes nothing away',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, events) = await open();
      await Access.setPurchased(true);
      s
        ..appleSync = () async {}
        ..restoreLimit = const Duration(seconds: 2);
      store
        ..onRestore = [
          _purchase(Access.trialProductId, PurchaseStatus.restored,
              date: '${DateTime.utc(2026, 11, 1).millisecondsSinceEpoch}')
        ]
        ..restoreError = PlatformException(code: 'storekit2_restore_failed');
      for (final h in [0, 30, 60]) {
        await later(Duration(hours: h), () async {
          await s.restore();
          await tick();
          expect((await Access.load()).purchased, isTrue, reason: '$h');
        });
      }
      expect(events, isNot(contains(ShopEvent.refunded)));
    });

    test('bought on phone A, restored on phone B', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      // Phone B: a fresh install, its trial long over.
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 90)));
      expect((await Access.load()).unlocked(utcNow()), isFalse);
      play.owned = _playPurchase(PurchaseStateWrapper.purchased);
      expect(await s.restore(), isTrue);
      await tick();
      expect(events, [ShopEvent.bought]);
      expect((await Access.load()).unlocked(utcNow()), isTrue);
    });

    test('a purchase while "the store cannot sell here" was noted: bought '
        'wins', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, _) = await open();
      await Access.setStoreCannotSell(true);
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      // Buying works again later: the flag goes, the purchase stays.
      await Access.setStoreCannotSell(false);
      final a = await Access.load();
      expect(a.purchased, isTrue);
      expect(a.freeHere, isFalse);
    });

    test('a failed and a cancelled purchase open nothing', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      await s.handlePurchases([
        _purchase(Access.productId, PurchaseStatus.error, complete: false)
      ]);
      await s.handlePurchases([
        _purchase(Access.productId, PurchaseStatus.canceled, complete: false)
      ]);
      await tick();
      expect(events, [ShopEvent.failed, ShopEvent.cancelled]);
      expect((await Access.load()).purchased, isFalse);
    });

    test('Play: a cancelled or failed sheet comes without a product id; '
        'it still answers the open sheet', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = await open();
      final tips = <ShopEvent>[];
      s.tipChanges.listen(tips.add);
      // Nothing open: an empty answer says nothing.
      await s.handlePurchases(
          [_purchase('', PurchaseStatus.canceled, complete: false)]);
      await tick();
      expect(events, isEmpty);
      expect(await s.buy(), isTrue);
      await s.handlePurchases(
          [_purchase('', PurchaseStatus.canceled, complete: false)]);
      await tick();
      expect(events, [ShopEvent.cancelled]);
      expect(await s.buy(), isTrue);
      await s.handlePurchases(
          [_purchase('', PurchaseStatus.error, complete: false)]);
      await tick();
      expect(events, [ShopEvent.cancelled, ShopEvent.failed]);
      // The tip sheet: the answer goes to the tip jar.
      expect(await s.tip(1), isTrue);
      await s.handlePurchases(
          [_purchase('', PurchaseStatus.canceled, complete: false)]);
      await tick();
      expect(tips, [ShopEvent.cancelled]);
      expect(events, [ShopEvent.cancelled, ShopEvent.failed]);
      expect((await Access.load()).purchased, isFalse);
    });

    group('§1.7 iOS restore', () {
      Future<(PlayShop, List<ShopEvent>, List<int>)> ios() async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final (s, events) = await open();
        final syncs = <int>[];
        s.appleSync = () async => syncs.add(1);
        return (s, events, syncs);
      }

      test('the answer comes later than the old fixed second: found',
          () async {
        final (s, events, syncs) = await ios();
        s.restoreLimit = const Duration(seconds: 4);
        await s.start();
        store
          ..onRestore = [_purchase(Access.productId, PurchaseStatus.restored)]
          ..restoreDelay = const Duration(milliseconds: 1300);
        final sw = Stopwatch()..start();
        expect(await s.restore(), isTrue);
        expect(sw.elapsed, lessThan(const Duration(seconds: 3)),
            reason: 'it returns when the answer is there, not at the limit');
        expect(syncs, hasLength(1), reason: 'the button asks AppStore.sync');
        expect((await Access.load()).purchased, isTrue);
        expect(events, [ShopEvent.bought]);
        expect(store.completed, [Access.productId]);
      });

      test('no answer within the limit: false ("not yet"), nothing taken '
          'away', () async {
        final (s, _, _) = await ios();
        await Access.setPurchased(true);
        await s.start();
        expect(await s.restore(), isFalse);
        expect((await Access.load()).purchased, isTrue);
      });

      test('an answer without the full version ends the wait early',
          () async {
        final (s, events, _) = await ios();
        s.restoreLimit = const Duration(seconds: 4);
        await s.start();
        store.onRestore = [
          _purchase(Access.trialProductId, PurchaseStatus.restored,
              date: '${DateTime.utc(2026, 11, 1).millisecondsSinceEpoch}')
        ];
        final sw = Stopwatch()..start();
        expect(await s.restore(), isFalse);
        expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
        // The trial's start came back with it.
        expect((await Access.load()).trialStartUtc, DateTime.utc(2026, 11, 1));
        expect(events, [ShopEvent.trialStarted]);
      });

      test('a failing AppStore.sync does not stop the restore', () async {
        final (s, _, _) = await ios();
        s.appleSync = () async => throw StateError('cancelled');
        await s.start();
        store.onRestore = [
          _purchase(Access.productId, PurchaseStatus.restored)
        ];
        expect(await s.restore(), isTrue);
      });

      test('P043-0: a slow sign-in in AppStore.sync does not use up the '
          'wait', () async {
        final (s, events, _) = await ios();
        s.restoreLimit = const Duration(milliseconds: 600);
        s.appleSync = () =>
            Future<void>.delayed(const Duration(milliseconds: 1200));
        await s.start();
        store
          ..onRestore = [_purchase(Access.productId, PurchaseStatus.restored)]
          ..restoreDelay = const Duration(milliseconds: 300);
        expect(await s.restore(), isTrue);
        expect(events, [ShopEvent.bought]);
      });

      test('the start does not ask AppStore.sync (no password sheet)',
          () async {
        final (s, _, syncs) = await ios();
        await s.start();
        expect(store.restores, 1);
        expect(syncs, isEmpty);
      });
    });
  });
}
