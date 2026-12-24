// Update 1 (u1house): household sync, phone move, billing, onboarding and
// diagnostics fixes from internal notes
// (C25, C34–C37, C40, C45, C46, E7 and verified lows of dims 17–21, 26).
import 'dart:async';
import 'dart:convert';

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
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/morning_why.dart' show NotificationFix;
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/onboarding.dart' show looksAway;

void _prefs([Map<String, Object> legacy = const {}]) {
  SharedPreferences.setMockInitialValues(legacy);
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

List<GooglePlayPurchaseDetails> _play({String orderId = 'GPA.1'}) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
        orderId: orderId,
        packageName: 'app',
        purchaseTime: 0,
        purchaseToken: 't',
        signature: '',
        products: const [Access.productId],
        isAutoRenewing: false,
        originalJson: '',
        isAcknowledged: true,
        purchaseState: PurchaseStateWrapper.purchased));

PurchaseDetails _purchase(String id, PurchaseStatus status) => PurchaseDetails(
    productID: id,
    verificationData: PurchaseVerificationData(
        localVerificationData: '', serverVerificationData: '', source: ''),
    transactionDate: null,
    status: status)
  ..pendingCompletePurchase = false;

Future<void> _tick() => Future<void>.delayed(Duration.zero);

Settings _home() =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, country: Country.nl);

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

  group('billing (C35, E7, refund lows)', () {
    late _PlayAddition play;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    (PlayShop, List<ShopEvent>) open() {
      InAppPurchasePlatform.instance = _FakeStore();
      play = _PlayAddition();
      InAppPurchasePlatformAddition.instance = play;
      final s = PlayShop()..restoreLimit = const Duration(milliseconds: 300);
      final events = <ShopEvent>[];
      s.changes.listen(events.add);
      return (s, events);
    }

    test('C35: a purchase found at start-up says "bought" once', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = open();
      play.owned = _play();
      await s.start();
      await _tick();
      expect((await Access.load()).purchased, isTrue);
      expect(events, [ShopEvent.bought]);
      // Known already: a restore says it (the user asked), no double event.
      events.clear();
      expect(await s.restore(), isTrue);
      await _tick();
      expect(events, [ShopEvent.bought]);
    });

    test('E7: a Play promo code (no order id) unlocks, notes no price',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = open();
      await s.handlePurchases(_play(orderId: ''));
      await _tick();
      expect((await Access.load()).purchased, isTrue);
      expect(events, [ShopEvent.bought]);
      expect(await Access.paid(), isNull);
      // Found at start-up the same way.
      _prefs();
      final (s2, _) = open();
      play.owned = _play(orderId: '');
      await s2.start();
      expect((await Access.load()).purchased, isTrue);
      expect(await Access.paid(), isNull);
    });

    test('E7: a paid Play order notes the price', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, _) = open();
      await s.handlePurchases(_play());
      expect((await Access.paid())?.amount, 2.99);
    });

    test('the purchase back after a refund: the card goes, paid again',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, _) = open();
      await Access.noteRefund();
      play.owned = _play();
      expect(await s.restore(), isTrue);
      expect(await Access.refundNoticeDue(), isFalse);
      expect((await Access.paid())?.amount, 2.99);
    });

    test('iOS: a "purchased" while already bought is no new purchase '
        '(a revoked transaction)', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, events) = open();
      await Access.setPurchased(true);
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await _tick();
      expect(events, isEmpty);
    });

    test('iOS: a purchase outside the own sheet (offer code) notes no price',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final (s, events) = open();
      await s.handlePurchases(
          [_purchase(Access.productId, PurchaseStatus.purchased)]);
      await _tick();
      expect((await Access.load()).purchased, isTrue);
      expect(events, [ShopEvent.bought]);
      expect(await Access.paid(), isNull);
      expect(
          PlayShop.paidOrder(
              _purchase(Access.productId, PurchaseStatus.purchased),
              ownSheet: true),
          isTrue);
    });

    test('E7: Android "Code inwisselen" opens Google Play\'s redeem page',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, _) = open();
      String? opened;
      s.openUrl = (u) async {
        opened = u;
        return true;
      };
      expect(await s.redeemCode(), isTrue);
      expect(opened, 'https://play.google.com/redeem');
    });
  });

  group('C25: own appliances keep one key across phones', () {
    test('toWire uses a taken-over key; fromMate maps it back', () {
      expect(toWire('2026-11-20|eigen_1', 'aaaa1111'),
          '2026-11-20|eigen_1@aaaa1111');
      expect(toWire('2026-11-20|eigen_3', 'bbbb2222', {'eigen_3': 'eigen_1@aaaa1111'}),
          '2026-11-20|eigen_1@aaaa1111');
      // On A: B's run on A's own appliance is A's eigen_1.
      expect(
          fromMate('2026-11-20|eigen_1@aaaa1111', 'aaaa1111', const {},
              otherInstall: true),
          '2026-11-20|eigen_1');
      // An older app passing on A's runs (no tag in the block): skipped.
      expect(
          fromMate('2026-11-20|eigen_1@aaaa1111', 'aaaa1111', const {},
              otherInstall: false),
          isNull);
      // On B: A's run is B's eigen_3.
      expect(
          fromMate('2026-11-20|eigen_1@aaaa1111', 'bbbb2222',
              {'eigen_1@aaaa1111': 'eigen_3'},
              otherInstall: true),
          '2026-11-20|eigen_3');
      expect(fromMate('2026-11-20|wasmachine', 'bbbb2222', const {},
          otherInstall: true), '2026-11-20|wasmachine');
    });

    test('the payload names its tag and the appliances\' keys', () {
      final s = _home()
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'));
      final today = DateTime(2026, 11, 20);
      final p = buildPayload(SunLog(['2026-11-20|eigen_1']), s.planContext(),
          'aaaa1111', today,
          settings: sharedSettingsOf(s, tag: 'aaaa1111'));
      expect(p['tag'], 'aaaa1111');
      expect(p['entries'], ['2026-11-20|eigen_1@aaaa1111']);
      expect((p['settings'] as Map)['wire'], {'eigen_1': 'eigen_1@aaaa1111'});
    });

    test('a take-over keeps the housemate\'s key; taken back it is the own '
        'id again', () async {
      final a = _home()
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Boiler'));
      final b = _home()
        ..customAppliances.add(const CustomAppliance(id: 'eigen_2', name: 'Fiets'))
        ..lastCustomApplianceNo = 2;
      final shared = sharedDataOf(sharedSettingsOf(a, tag: 'aaaa1111'))!;
      final taken = takeOverSettings(b, shared, tag: 'bbbb2222')!;
      final boiler = taken.customAppliances.single;
      expect(boiler.name, 'Boiler');
      expect(boiler.id, isNot('eigen_1'), reason: 'a fresh id on B');
      await OwnApplianceKeys.keep(taken);
      final keys = await OwnApplianceKeys.forSettings(taken);
      expect(keys, {boiler.id: 'eigen_1@aaaa1111'});
      // A takes B's settings back: its own Boiler keeps eigen_1, no key.
      final back = takeOverSettings(
          a,
          sharedDataOf(
              sharedSettingsOf(taken, tag: 'bbbb2222', ownKeys: keys))!,
          tag: 'aaaa1111')!;
      expect(back.customAppliances.single.id, 'eigen_1');
      // Renamed: the key no longer applies.
      taken.customAppliances[0] =
          CustomAppliance.fromJson({...boiler.toJson(), 'name': 'Geiser'})!;
      expect(await OwnApplianceKeys.forSettings(taken), isEmpty);
    });

    test('low: two own appliances with one name stay two', () {
      final mine = _home()
        ..customAppliances.add(const CustomAppliance(id: 'eigen_1', name: 'Lader'))
        ..lastCustomApplianceNo = 1;
      final theirs = _home()
        ..customAppliances.addAll(const [
          CustomAppliance(id: 'eigen_1', name: 'Lader', watt: 500),
          CustomAppliance(id: 'eigen_2', name: 'Lader', watt: 900),
        ]);
      final taken =
          takeOverSettings(mine, sharedDataOf(sharedSettingsOf(theirs))!)!;
      final again = Settings.fromJson(
          jsonDecode(jsonEncode(taken.toJson())) as Map<String, dynamic>);
      expect(again.customAppliances.map((c) => c.id).toSet().length, 2);
    });

    test('low: a key the sender does not know keeps this phone\'s value',
        () {
      final mine = _home()..panels = 14;
      final block = sharedSettingsOf(_home()..panels = 6);
      final data = (block['data'] as Map<String, dynamic>)..remove('panels');
      block['keys'] = [
        for (final k in block['keys'] as List)
          if (k != 'panels') k
      ];
      block['data'] = data;
      final taken = takeOverSettings(mine, sharedDataOf(block)!)!;
      expect(taken.panels, 14);
      // The meta keys never count as a change.
      expect(
          SharedSettingsStore.changedFrom(
              {'~keys': ['a'], 'panels': 6}, {'~keys': ['a', 'b'], 'panels': 6}),
          isFalse);
    });
  });

  group('C45: the block always fits', () {
    test('a busy household with saved values shrinks under the limit',
        () async {
      final s = _home()
        ..customAppliances.addAll([
          for (var i = 1; i <= 12; i++)
            CustomAppliance(id: 'eigen_$i', name: 'Apparaat nummer $i')
        ])
        ..roofParts = [
          for (var i = 0; i < Settings.maxRoofParts; i++)
            RoofPart(azimuthDeg: 90.0 * i, tiltDeg: 30, panels: 5)
        ];
      final ids = ['wasmachine', 'vaatwasser', 'wasdroger',
          ...s.customAppliances.map((c) => c.id)];
      final today = DateTime(2027, 6, 14);
      final own = [
        for (var d = 0; d < 70; d++)
          for (final id in ids)
            '${SunLog.dayKey(DateTime(today.year, today.month, today.day - d))}|$id'
      ];
      final log = SunLog(own, null, null, null, null, null, null,
          {for (final e in own) e: 1.23});
      final full = buildPayload(log, s.planContext(), '1a2b3c4d', today,
          settings: sharedSettingsOf(s, tag: '1a2b3c4d'));
      expect(sealedSize(full), greaterThan(kBlockLimit),
          reason: 'the case the audit measured: over the server limit');
      final fit = fitPayload(full, today);
      final h = Household.create();
      final blob = await seal(h, h.deviceId, fit);
      expect(blob.length, sealedSize(fit));
      expect(blob.length, lessThanOrEqualTo(kBlockAim));
      final todayKey = SunLog.dayKey(today);
      expect((fit['entries'] as List).where((e) => '$e'.startsWith(todayKey)),
          hasLength(ids.length), reason: 'today always goes along');
      // Small blocks are not touched.
      final small = buildPayload(SunLog(own.take(5).toList()),
          s.planContext(), '1a2b3c4d', today);
      expect(fitPayload(small, today), same(small));
      // The shared settings go only at the very last step.
      expect(shrinkPayload(full, today, kShrinkSteps - 1)['settings'],
          isNotNull);
      expect(shrinkPayload(full, today, kShrinkSteps)['settings'], isNull);
    });
  });

  group('C46 and C25: the phone move file', () {
    test('one unreadable field: the file still reads, the field resets', () {
      final j = _home().toJson()..['twoSided'] = 'yes';
      expect(() => Settings.fromJson(j), throwsA(anything));
      final text = phoneMoveText(
          note: '', createdUtc: DateTime.utc(2026, 11, 20), settings: j);
      final d = readPhoneMoveFile(text);
      expect(d.settings.placeName, 'Utrecht');
    });

    test('the export writes the settings as the app runs with them',
        () async {
      final j = _home().toJson()..['twoSided'] = 'yes';
      _prefs({'settings_v1': jsonEncode(j)});
      final text = await buildPhoneMoveFile(note: '');
      final file = jsonDecode(text) as Map<String, dynamic>;
      expect((file['settings'] as Map)['twoSided'], isNot('yes'));
      expect(() => readPhoneMoveFile(text), returnsNormally);
    });

    test('the sync tag travels and is written on the new phone', () async {
      await SharedPreferencesAsync().setString('sync_tag_v1', 'aaaa1111');
      _prefs({'settings_v1': jsonEncode(_home().toJson())});
      await SharedPreferencesAsync().setString('sync_tag_v1', 'aaaa1111');
      final text = await buildPhoneMoveFile(note: '');
      _prefs();
      await SharedPreferencesAsync().setString('sync_tag_v1', 'bbbb2222');
      await applyPhoneMove(readPhoneMoveFile(text));
      // a25fix5 (sync-3): written, then replaced by a tag of this install
      // (the old phone may stay in the household); the own appliances
      // keep the old key (update6_a25fix5_test.dart).
      final tag = await Household.installTag();
      expect(tag, isNot('aaaa1111'));
      expect(tag, isNot('bbbb2222'));
      // Not a tag: never written.
      final bad = (jsonDecode(text) as Map<String, dynamic>);
      (bad['other'] as Map)['syncTag'] = 'nope';
      expect(readPhoneMoveFile(jsonEncode(bad)).extras['syncTag'], isNull);
    });

    test('low: a write that fails puts back what was there', () async {
      final before = _home()..placeName = 'Zwolle';
      _prefs({'settings_v1': jsonEncode(before.toJson())});
      final write = ShiftLog.write;
      ShiftLog.write = (_) async => throw StateError('disk full');
      addTearDown(() => ShiftLog.write = write);
      final d = readPhoneMoveFile(phoneMoveText(
          note: '',
          createdUtc: DateTime.utc(2026, 11, 20),
          settings: _home().toJson()));
      await expectLater(
          applyPhoneMove(d), throwsA(isA<PhoneMoveWriteError>()));
      expect((await Settings.load())!.placeName, 'Zwolle');
      expect(await phoneMoveTodoDue(), isFalse);
    });
  });

  group('C36: a region whose own clock it is, is no guess "far away"', () {
    test('Saudi Arabia, Israel, South Africa, Egypt, Russia', () {
      expect(looksAway('SA', const Duration(hours: 3)), isFalse);
      expect(looksAway('IL', const Duration(hours: 2)), isFalse);
      expect(looksAway('ZA', const Duration(hours: 2)), isFalse);
      expect(looksAway('EG', const Duration(hours: 3)), isFalse);
      expect(looksAway('RU', const Duration(hours: 3)), isFalse);
      // Still away: the US region in Utrecht, Saudi Arabia at +1.
      expect(looksAway('US', const Duration(hours: 1)), isTrue);
      expect(looksAway('SA', const Duration(hours: 1)), isTrue);
      expect(looksAway('NL', const Duration(hours: 1)), isFalse);
    });
  });

  group('C37: the housemate start keeps the first-start state', () {
    test('messages off and askNotify open after a take-over', () {
      final base = Settings(
          placeName: 'Amsterdam',
          lat: 52.37,
          lon: 4.9,
          openAsks: {Settings.askHome, Settings.askNotify},
          morningNotification: false,
          eveningNotification: false);
      final theirs = _home()..morningNotification = true;
      final taken =
          takeOverSettings(base, sharedDataOf(sharedSettingsOf(theirs))!)!;
      expect(taken.morningNotification, isFalse);
      expect(taken.eveningNotification, isFalse);
      expect(taken.openAsks, contains(Settings.askNotify));
      expect(taken.placeName, 'Utrecht');
    });
  });

  group('C40: the notification check', () {
    Diagnostics diag(Settings s, {bool allowed = true}) => Diagnostics(
          app: const SystemInfo(
              versionName: '1.0.5',
              versionCode: 60,
              android: '15',
              sdk: 35,
              device: 'x'),
          settings: s,
          notificationsAllowed: allowed,
          batteryUnrestricted: true,
          morningScheduled: false,
          lastForecastUtc: null,
          lastBackgroundRunUtc: null,
        );

    test('evening only: the permission is named, not "morning off"', () {
      final s = _home()
        ..morningNotification = false
        ..eveningNotification = true;
      final p = notificationProblem(diag(s, allowed: false),
          nowUtc: utcNow())!;
      expect(p.text, S.checkToestemming(false));
      expect(p.fix, NotificationFix.notifications);
    });

    test('both off: "off", as before', () {
      final s = _home()
        ..morningNotification = false
        ..eveningNotification = false;
      expect(notificationProblem(diag(s), nowUtc: utcNow())!.text,
          S.checkGeplandUit);
    });
  });
}
