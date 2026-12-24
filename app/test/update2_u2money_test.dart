// Update 2, build agent u2money (internal notes
// D19, D20, D21, D22, D32, D47, D61, D68, D76 and lows of dims 11, 13).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update2_u2money_test.dart
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show InAppPurchase;
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/clear_share_store.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show evRestLineText;
import 'package:sunmoment/ui/why_text.dart';

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _utrecht() => Settings(
    country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// One local day of hourly steps; [kwAt] gives the AC power per hour.
BatteryDayInput _input(DateTime d, double Function(int h) kwAt) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(kwAt(h));
  }
  return (
    day: d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 10)),
      windowEndUtc: placeToUtc(DateTime(d.year, d.month, d.day, 16)),
      maxSurplusKw: 1,
      runs: const [],
    ),
    someoneHome: true, homeEvening: true,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

DayOutlook _day(int i, DayVerdict v,
        {double block = 2, double? wash, bool windowed = true}) =>
    DayOutlook(
      day: DateTime(2026, 12, 1 + i),
      index: i,
      hasForecast: true,
      verdict: v,
      blockKwh: block,
      fromUtc: DateTime.utc(2026, 12, 1 + i, 10),
      toUtc: DateTime.utc(2026, 12, 1 + i, 12),
      washKwh: wash,
      windowed: windowed,
    );

// The store fakes of test/update1_u1house_test.dart.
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

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadClearShares();
  });
  setUp(() {
    _fresh();
    useLanguage(AppLanguage.nl);
    HourlyWorth.debugReset();
    usePlaceZone('Europe/Amsterdam');
  });

  group('D19 one yardstick for the plan and the winter card', () {
    test('verdictBasis counts the heat pump on a capped roof', () {
      final plain = verdictBasis(capacityKw: 3.44, someoneHome: true);
      final heat =
          verdictBasis(capacityKw: 3.44, someoneHome: true, heatingKw: 2.2);
      // Before: min(0.7 + 0.4 + 2.2, 0.3 × 3.44) = 1.03, as without it.
      expect(heat.mixedKw, closeTo(plain.mixedKw + 2.2, 1e-9));
      expect(heat.sunnyKw, closeTo(plain.sunnyKw + 2.2, 1e-9));
    });

    test('a heat pump makes more months low, per month', () {
      final roof = PvSystem(
          planes: [const RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)]);
      int lows(List<bool> l) => l.where((x) => x).length;
      final none = lowSunMonths(roof, 52.1, 5.1, someoneHome: true);
      final heat = lowSunMonths(roof, 52.1, 5.1,
          someoneHome: true,
          heatingByMonth: [
            for (var m = 1; m <= 12; m++) 2.0 * heatingMonthShare(m)
          ]);
      // Before: the same months whatever the heat pump.
      expect(lows(heat), greaterThan(lows(none)));
      // Summer needs no heating: still no low month.
      expect(heat[6], isFalse);
    });

    test('the winter card and the paywall read one helper', () {
      final s = _utrecht()..heatPumpKw = 2.0;
      final plain = _utrecht();
      final jan = DateTime(2027, 3, 10, 12);
      final withPump = sunBackMonthFor(s, jan);
      final without = sunBackMonthFor(plain, jan);
      // March: low with a heat pump of 2 kW, not without one.
      expect(withPump, isNotNull);
      expect(without, isNull);
    });
  });

  group('D20 bestWashDay and the heat pump', () {
    test('a no-window day under a sunny label is no day to wait for', () {
      // Today: "wisselend", no window (the heat pump takes the sun).
      // Tomorrow: "zonnig", also no window, 0.18 kWh more for a wash.
      final week = WeekOutlook(days: [
        _day(0, DayVerdict.wisselend, wash: 0.0, windowed: false),
        _day(1, DayVerdict.zonnig, wash: 0.18, windowed: false),
        _day(2, DayVerdict.zonnig, wash: 0.18, windowed: false),
      ], floorKwh: 0.5);
      // Before: LowSun.waitFor naming tomorrow.
      expect(week.bestAfter(0), isNull);
      expect(week.lowSunAdvice(0, DateTime.utc(2026, 12, 1, 8)).kind,
          isNot(LowSun.waitFor));
    });

    test('a clear gain still names the day; windowed days as before', () {
      final gain = WeekOutlook(days: [
        _day(0, DayVerdict.wisselend, wash: 0.0, windowed: false),
        _day(1, DayVerdict.zonnig, wash: 0.4, windowed: false),
      ], floorKwh: 0.5);
      expect(gain.bestAfter(0)?.index, 1);
      final plain = WeekOutlook(days: [
        _day(0, DayVerdict.wisselend),
        _day(1, DayVerdict.zonnig),
      ], floorKwh: 0.5);
      expect(plain.bestAfter(0)?.index, 1);
    });
  });

  group('D21 / D22 the yield yardstick', () {
    test('a shaded roof gets a new fingerprint once (|y2)', () {
      final s = _utrecht()..shadeUntilMin = 12 * 60;
      expect(s.baselineFingerprint, contains('|y2'));
      expect(_utrecht().baselineFingerprint, isNot(contains('|y2')));
      // A factor learned for the old fingerprint no longer counts, and
      // the old log is not learned from until the morning run sets it
      // again (it clears the old expectations then).
      final old = s.baselineFingerprint.replaceAll('|y2', '');
      s
        ..yieldFactor = 0.7
        ..yieldFactorFor = old;
      expect(s.activeYieldFactor, isNull);
      final log = YieldLog(baselineK: 1, baselineFor: old);
      expect(updateYieldFactor(s, log, DateTime(2026, 11, 21)), isFalse);
    });

    test('roof + balcony: the yearly yardstick is the roof alone', () {
      const roof = RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 10);
      const set =
          RoofPart(azimuthDeg: 180, tiltDeg: 90, panels: 2, plugIn: true);
      final both = _utrecht()..roofParts = [roof, set];
      final alone = _utrecht()..roofParts = [roof];
      expect(both.hasPlugInParts, isTrue);
      // Before: about 14% more (the set counted, the inverter app not).
      expect(both.expectedYearlyKwh(),
          closeTo(alone.expectedYearlyKwh(), 1e-6));
      // The forecasts still have the set.
      expect(both.toPvSystem().planes.length, 2);
      expect(both.yieldYardstick(1).planes.length, 1);
      expect(both.baselineFingerprint, contains('|y2'));
      expect(typicalYearKwh(both.toPvSystem(), 52.1, 5.1),
          greaterThan(both.expectedYearlyKwh()));
    });
  });

  group('D32 money', () {
    test('the hourly worth is weighted by each day\'s kWh', () {
      HourlyWorth.add('2026-11-18', 0.30, 'EUR');
      expect(HourlyWorth.settle(2026, 1, 0.30, 'EUR'), isTrue);
      HourlyWorth.add('2026-11-19', 0.10, 'EUR');
      HourlyWorth.settle(2026, 11, 0.10, 'EUR');
      // update 4 (a50 #34): the first kWh is from before anything was
      // kept, so it follows the year's average gap (0.20), not the first
      // day's: 1 × 0.20 + 10 × 0.10 = 1.20 (D32 before: 1.30).
      expect(HourlyWorth.gapIn(2026, 'EUR')! * 11, closeTo(1.20, 1e-9));
      // A day with a low gap and no new kWh leaves the valued kWh alone;
      // only the kWh from before follow the new average.
      HourlyWorth.add('2026-11-20', 0.01, 'EUR');
      HourlyWorth.settle(2026, 11, 0.01, 'EUR');
      const avg = (0.30 + 0.10 + 0.01) / 3;
      expect(HourlyWorth.gapIn(2026, 'EUR')! * 11, closeTo(1.0 + avg, 1e-9));
      // Kept and read back (an old file without "pre" reads as before).
      HourlyWorth.debugReset('{"years":{"2026":{"gap":0.2,"days":2,'
          '"cur":"EUR","kwh":11,"money":1.3}}}');
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(1.3 / 11, 1e-9));
    });

    test('a run taken away takes its share of the money along', () {
      HourlyWorth.add('2026-11-18', 0.20, 'EUR');
      HourlyWorth.settle(2026, 4, 0.20, 'EUR');
      HourlyWorth.settle(2026, 2, 0.20, 'EUR');
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.20, 1e-9));
    });
  });

  group('D47 Romania', () {
    test('no own netting question; a stored tick does not wipe the money',
        () {
      expect(asksOwnNetting(Country.world, 'RO', null), isFalse);
      expect(asksOwnNetting(Country.world, 'ro', null), isFalse);
      expect(S.tariefSaldeerVraag, isNotEmpty);
    });
  });

  // D61 (the extended trial's last day and lock) is gone: since 28
  // November 2026 the trial is 21 calendar days on Android too
  // (internal notes), so it has no extended end to warn about; the
  // last two days have the banner (test/proef_grijs_test.dart).
  group('D61 the trial ends on its calendar day', () {
    test('grey or not, lockAt is 21 days after the start', () {
      final start = placeToUtc(DateTime(2026, 11, 1, 9));
      final grey = Access(
          trialStartUtc: start,
          purchased: false,
          usableSince: '2026-11-01',
          usableDays: const {'2026-11-01'});
      final night = placeToUtc(DateTime(2026, 11, 21, 20));
      withClock(Clock.fixed(night), () {
        expect(grey.lockAtUtc, start.add(const Duration(days: 21)));
        expect(grey.trialEndingSoon(night), isTrue);
      });
    });
  });

  group('D68 the battery evening from its start', () {
    final d = DateTime(2026, 6, 10);
    test('a reading at 22:00: the house counts from 22:00', () {
      final at = placeToUtc(DateTime(2026, 6, 10, 22));
      final level = batteryLevel(_big, 80, at, at)!;
      final b = planHomeBattery(
          _big, [_input(d, (h) => h >= 10 && h < 16 ? 0.8 : 0)],
          level: level)[0]!;
      expect(b.eveningFromUtc, at);
      // 22-23 at the evening's 0.4 kW, 23-24 at the night's 0.25 kW.
      // Before: from 16:00, about 3 kWh.
      expect(b.houseEveningKwh, closeTo(0.65, 0.05));
    });

    test('a reading at the very end of the sun counts', () {
      final at = placeToUtc(DateTime(2026, 6, 10, 16));
      final level = batteryLevel(_big, 50, at, at)!;
      final b = planHomeBattery(
          _big, [_input(d, (h) => h >= 10 && h < 16 ? 0.8 : 0)],
          level: level)[0]!;
      expect(b.eveningFromUtc, at);
      expect(b.eveningStoredKwh, closeTo(level.kwh, 1e-6));
    });

    test('one half hour of spare sun no longer starts the evening at 11:00',
        () {
      final b = planHomeBattery(_big, [
        _input(d, (h) => h == 10 ? 0.6 : (h > 10 && h < 17 ? 0.2 : 0))
      ])[0]!;
      // Before: 11:00, before hours of afternoon use.
      expect(b.eveningFromUtc, placeToUtc(DateTime(2026, 6, 10, 17)));
    });
  });

  group('D76 promo codes and the kept trial result', () {
    test('a purchase known to be free is noted as such', () async {
      expect(await Access.paidFree(), isFalse);
      await Access.setPaidFree();
      expect(await Access.paidFree(), isTrue);
      expect(await Access.paid(), isNull);
    });

    test('once over, the trial keeps its largest result', () async {
      const span = (from: '2026-06-01', to: '2026-06-21');
      const full = Measured(runs: 15, tips: 2, kwh: 9, currency: 'EUR');
      expect(identical(await keptTrialResult(full, span, over: false), full),
          isTrue);
      await keptTrialResult(full, span, over: true);
      // 70 days later the logs lost the oldest runs.
      const pruned = Measured(runs: 3, kwh: 2, currency: 'EUR');
      final shown = await keptTrialResult(pruned, span, over: true);
      expect(shown.runs, 15);
      expect(shown.tips, 2);
      // Everything pruned: still the trial's result, not "nothing".
      expect((await keptTrialResult(const Measured(), span, over: true)).runs,
          15);
    });
  });


  group('car: too little time for the rest', () {
    test('says so, with the hours (not only "from the grid")', () {
      final d = placeToUtc(DateTime(2027, 3, 10));
      final slots = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: d.add(Duration(hours: h)),
              endUtc: d.add(Duration(hours: h + 1)),
              mean: h == 22 ? 10 : 100,
              rank: h == 22 ? PriceRank.cheap : PriceRank.normal),
      ];
      final line = evRestLineText(52,
          slots: slots,
          nowUtc: placeToUtc(DateTime(2027, 3, 10, 12)),
          readyHour: 7,
          chargeKw: 2.3,
          afterUtc: placeToUtc(DateTime(2027, 3, 10, 15)));
      // Before: S.autoRest('52'), without a time.
      expect(line, isNot(S.autoRest('52')));
      expect(line, contains('07:00'));
    });
  });


  group('why: a past netting year', () {
    test('its own basis, not "met je prijzen van nu"', () {
      final s = _utrecht()
        ..ownTariff = const OwnTariff(
            price: 0.30, export: 0.05, exportCost: 0.12, currency: 'EUR');
      final jan = placeToUtc(DateTime(2027, 1, 3, 12));
      withClock(Clock.fixed(jan), () {
        final why = sunSavingWhy(
            settings: s,
            savedKwh: 20,
            logged: true,
            today: DateTime(2027, 1, 3, 12),
            byYear: {2026: 20});
        final lines = why.lines.map((l) => l.text).toList();
        final sum = lines.firstWhere((l) => l.contains('20,00'));
        // The 2026 kWh count at that year's value.
        expect(sum, isNot(contains('0,25')));
        // Before: "Ook eerdere beurten tellen met je prijzen van nu".
        expect(lines, isNot(contains(S.somPrijsVanNu)));
      });
    });
  });

  group('D76 bought once', () {
    late _PlayAddition play;
    setUpAll(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      InAppPurchase.instance;
      debugDefaultTargetPlatformOverride = null;
    });
    tearDown(() => debugDefaultTargetPlatformOverride = null);
    (PlayShop, List<ShopEvent>) open() {
      InAppPurchasePlatform.instance = _FakeStore();
      play = _PlayAddition();
      InAppPurchasePlatformAddition.instance = play;
      final s = PlayShop()..restoreLimit = const Duration(milliseconds: 300);
      final events = <ShopEvent>[];
      s.changes.listen(events.add);
      return (s, events);
    }

    test('a promo code: one event, noted as free', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = open();
      await s.handlePurchases(_play(orderId: ''));
      play.owned = _play(orderId: '');
      // Back from the Play Store: the automatic restore.
      await s.restoreAfterCode();
      await _tick();
      // Before: [bought, bought].
      expect(events, [ShopEvent.bought]);
      expect(await Access.paidFree(), isTrue);
      expect(await Access.paid(), isNull);
    });

    test('a list on the stream and a restore at once: one event', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final (s, events) = open();
      play.owned = _play();
      await Future.wait(
          [s.handlePurchases(_play()), s.restoreAfterCode()]);
      await _tick();
      expect(events, [ShopEvent.bought]);
      // A paid order is never "free".
      expect(await Access.paidFree(), isFalse);
      expect((await Access.paid())?.amount, 2.99);
    });
  });
}
