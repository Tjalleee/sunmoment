// Review 4 (internal notes), build agent r4-b1:
// #2 nothing to lock without panels and with one price, "Past je contract
// bij je?" for one price and hourly prices; #30 the paywall's human line
// and the empty trial; #27 "Zijn je prijzen veranderd?" and the rule
// check date; #55 the home battery under the amounts.
import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/prices_reminder.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/savings_screen.dart';

class _Shop implements Shop {
  final _events = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => _events.stream;
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

void _freshPrefs([Map<String, Object> async = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(async);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

Settings _home(
        {bool panels = false,
        Contract? contract = const Contract(kind: ContractKind.single),
        bool dynamic = false,
        OwnTariff? own}) =>
    Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        contract: contract,
        dynamicContract: dynamic,
        ownTariff: own);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    shop = _Shop();
  });
  tearDown(() => usePlaceZone(null));

  group('#2 nothing to lock', () {
    test('no panels and one price: nothing to lock; anything else: the trial',
        () {
      expect(Access.nothingToLockFor(_home()), isTrue);
      expect(Access.nothingToLockFor(_home(contract: null)), isTrue);
      expect(Access.nothingToLockFor(_home(contract: _night)), isFalse);
      expect(Access.nothingToLockFor(_home(dynamic: true)), isFalse);
      expect(Access.nothingToLockFor(_home(panels: true)), isFalse);
      final offGrid = _home()..offGrid = const OffGrid(batteryKwh: 5);
      expect(Access.nothingToLockFor(offGrid), isFalse);
    });

    test('everything open, no trial counter, no lock time', () {
      final long = DateTime.utc(2026, 1, 1);
      final a = Access(
          trialStartUtc: long, purchased: false, nothingToLock: true);
      final now = DateTime.utc(2026, 11, 8);
      expect(a.unlocked(now), isTrue);
      expect(a.inTrial(now), isFalse);
      expect(a.lockAtUtc, isNull);
      expect(a.freeNothingToLock, isTrue);
      // iOS: no trial offer either.
      const ios = Access(
          trialStartUtc: null,
          purchased: false,
          appleTrial: true,
          nothingToLock: true);
      expect(ios.trialNotStarted, isFalse);
      expect(ios.unlocked(now), isTrue);
    });

    test('the trial starts only once there is something to lock', () async {
      _freshPrefs();
      final s = _home();
      await s.save();
      final day1 = DateTime.utc(2026, 11, 1, 9);
      await Access.startTrialIfNeeded(nowUtc: day1);
      var a = await Access.load();
      expect(a.trialStartUtc, isNull);
      expect(a.nothingToLock, isTrue);
      expect(a.unlocked(day1.add(const Duration(days: 200))), isTrue);
      // Cheap hours added: review 5, §2.3 (r5-a): not the next start of
      // the app, but the first day the app can help starts the trial.
      s.contract = _night;
      await s.save();
      final day9 = DateTime.utc(2026, 11, 9, 9);
      await Access.startTrialIfNeeded(nowUtc: day9);
      a = await Access.load();
      expect(a.nothingToLock, isFalse);
      expect(a.trialStartUtc, isNull);
      expect(a.unlocked(day9), isTrue);
      await withClock(Clock.fixed(day9),
          () => Access.markUsableDay(isoDay(placeTime(day9))));
      a = await Access.load();
      expect(a.trialStartUtc, day9);
      // Back to one price and again cheap hours: the start never moves.
      s.contract = const Contract(kind: ContractKind.single);
      await s.save();
      await Access.startTrialIfNeeded(nowUtc: day9.add(const Duration(days: 30)));
      s.contract = _night;
      await s.save();
      await Access.startTrialIfNeeded(nowUtc: day9.add(const Duration(days: 40)));
      expect((await Access.load()).trialStartUtc, day9);
    });

    testWidgets('the card says "free for you", no price and no buy button',
        (t) async {
      _freshPrefs();
      await t.pumpWidget(_app(PaywallCard(onUnlocked: () {}, settings: _home())));
      await _settle(t);
      expect(find.text(S.gratisVoorJouTitel), findsOneWidget);
      expect(find.text(S.gratisVoorJou(Access.trialDays)), findsOneWidget);
      expect(find.text(S.koopKnop('€ 2,99')), findsNothing);
      expect(find.text(S.proefVoorbijTitel), findsNothing);
    });
  });

  group('#30 the paywall', () {
    testWidgets('one human line on the card', (t) async {
      _freshPrefs();
      await t.pumpWidget(
          _app(PaywallCard(onUnlocked: () {}, settings: _home(panels: true))));
      await _settle(t);
      // SCEN #5: behind "Meer over kopen".
      expect(find.byKey(const ValueKey('koop_mens')), findsNothing);
      await t.ensureVisible(find.text(S.meerOverKopen));
      await t.tap(find.text(S.meerOverKopen));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('koop_mens')), findsOneWidget);
      expect(find.text(S.koopMens), findsOneWidget);
      expect(find.text(S.koopKnop('€ 2,99')), findsOneWidget);
    });

    testWidgets('a trial that measured nothing says why', (t) async {
      final start = DateTime.utc(2026, 8, 1, 9);
      _freshPrefs({
        'access_trial_start_utc': start.toIso8601String(),
        'access_usable_since_v1': '2026-08-01',
      });
      await t.runAsync(() => _home(contract: _night).save());
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 8, 9)), () async {
        await t.pumpWidget(_app(
            PaywallCard(onUnlocked: () {}, settings: _home(contract: _night))));
        await _settle(t);
      });
      expect(find.byKey(const ValueKey('proef_niets_gemeten')), findsOneWidget);
      // 18.13.1: no panels, so no "little sun" as the cause.
      expect(find.text(S.proefNietsGeteld(Access.trialDays)), findsOneWidget);
    });
  });

  group('#2 Past je contract bij je? (one price, hourly)', () {
    test('which comparison', () {
      expect(compareKindFor(_home()), CompareKind.onePrice);
      expect(compareKindFor(_home(dynamic: true)), CompareKind.hourly);
      expect(
          compareKindFor(
              _home(contract: const Contract(kind: ContractKind.dynamic))),
          CompareKind.hourly);
      expect(compareKindFor(_home(contract: _night)), isNull);
      expect(compareKindFor(_home()..offGrid = const OffGrid(batteryKwh: 5)),
          isNull);
    });

    test('one price against cheap hours: only arithmetic on typed prices',
        () {
      expect(onePriceCompare(one: 0.30, cheap: null, dear: 0.35), isNull);
      expect(onePriceCompare(one: 0.30, cheap: 0.40, dear: 0.35), isNull);
      expect(onePriceCompare(one: 0.30, cheap: 0.31, dear: 0.40),
          isA<OnePriceAlwaysCheaper>());
      expect(onePriceCompare(one: 0.30, cheap: 0.20, dear: 0.29),
          isA<CheapHoursAlwaysCheaper>());
      final r = onePriceCompare(one: 0.30, cheap: 0.20, dear: 0.35)
          as CheapHoursAbove;
      // At a third of the kWh in cheap hours: 0.20/3 + 0.35·2/3 = 0.30.
      expect(r.share, closeTo(1 / 3, 1e-9));
    });

    test('one price against cheap hours: a tie is not "cheaper"', () {
      expect(onePriceCompare(one: 0.30, cheap: 0.30, dear: 0.30),
          isA<OnePriceSame>());
      // The dear price equal to the own one: not "even the dear hours are
      // lower", the cheap hours win from the first kWh in them.
      final r = onePriceCompare(one: 0.30, cheap: 0.20, dear: 0.30)
          as CheapHoursAbove;
      expect(r.share, 0);
    });

    test('hourly against fixed', () {
      expect(hourlyCompare(averageAllIn: null, fixed: 0.3), isNull);
      expect(hourlyCompare(averageAllIn: 0.25, fixed: 0.30),
          closeTo(0.05, 1e-9));
    });

    testWidgets('one price: own price first, then the threshold', (t) async {
      _freshPrefs();
      await t.pumpWidget(_app(ContractCompareCard(
          settings: _home(), onOpenTariff: () async {})));
      await _settle(t);
      expect(find.text(S.vergelijkEigenPrijsNodig), findsOneWidget);
      expect(find.byKey(const ValueKey('vergelijk_tarief')), findsOneWidget);

      final s = _home(own: const OwnTariff(price: 0.30, currency: 'EUR'));
      await t.pumpWidget(_app(ContractCompareCard(
          key: UniqueKey(), settings: s, onOpenTariff: () async {})));
      await _settle(t);
      expect(find.text(S.vergelijkZonderPrijzen), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,20');
      await t.enterText(find.byKey(const ValueKey('vergelijk_b')), '0,35');
      await t.pump();
      expect(find.text(S.vergelijkDrempel(33)), findsOneWidget);
      // fixer 45 (r123): the two prices swapped: say so, not "without
      // your prices".
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,40');
      await t.pump();
      expect(find.text(S.vergelijkGoedkoopHoger), findsOneWidget);
      expect(find.text(S.vergelijkZonderPrijzen), findsNothing);
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,20');
      await t.pump();
      expect(find.text(S.vergelijkGrens), findsOneWidget);
      // Kept on the phone, for the next time.
      final raw = await t.runAsync(() =>
          SharedPreferencesAsync().getString('contract_compare_v1'));
      final j = jsonDecode(raw!) as Map;
      expect(j['cheap'], 0.20);
      expect(j['dear'], 0.35);
    });

    testWidgets('hourly: honest without prices, then the difference',
        (t) async {
      _freshPrefs();
      await t.pumpWidget(_app(ContractCompareCard(
          settings: _home(dynamic: true), onOpenTariff: () async {})));
      await _settle(t);
      expect(find.text(S.vergelijkZonderPrijzen), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,25');
      await t.enterText(find.byKey(const ValueKey('vergelijk_b')), '0,30');
      await t.pump();
      expect(find.byKey(const ValueKey('vergelijk_uitkomst')), findsOneWidget);
      final text = t
          .widget<Text>(find.byKey(const ValueKey('vergelijk_uitkomst')))
          .data!;
      expect(text, contains('0,05'));
      // r4-n (#11): Dutch money as "€ 0,05", never broken after the sign.
      expect(text, contains('€\u00A0'));
      expect(text, startsWith('Met uurprijzen'));
    });
  });

  group('#27 Zijn je prijzen veranderd?', () {
    test('a year after, or in January; never in the first two weeks', () {
      final seen = DateTime(2026, 3, 10);
      expect(pricesCardDue(today: DateTime(2026, 12, 31), seen: seen), isFalse);
      expect(pricesCardDue(today: DateTime(2027, 1, 2), seen: seen), isTrue);
      expect(pricesCardDue(today: DateTime(2027, 2, 2), seen: seen), isFalse);
      expect(pricesCardDue(today: DateTime(2027, 3, 10), seen: seen), isTrue);
      // Entered on 28 December: not again on 2 January.
      expect(
          pricesCardDue(
              today: DateTime(2027, 1, 2), seen: DateTime(2026, 12, 28)),
          isFalse);
      // Confirmed in January: not again that January.
      expect(
          pricesCardDue(
              today: DateTime(2027, 1, 30), seen: DateTime(2027, 1, 3)),
          isFalse);
    });

    test('new prices are noted, not asked; confirmed prices wait a year',
        () async {
      _freshPrefs();
      final s = _home(own: const OwnTariff(price: 0.30, currency: 'EUR'));
      expect(await pricesCardDueNow(_home()), isFalse); // no prices
      expect(await pricesCardDueNow(s, today: DateTime(2026, 3, 1)), isFalse);
      expect(await pricesCardDueNow(s, today: DateTime(2027, 3, 1)), isTrue);
      await confirmPrices(s, today: DateTime(2027, 3, 1));
      expect(await pricesCardDueNow(s, today: DateTime(2027, 4, 1)), isFalse);
      // Changed prices: from today on.
      s.setOwnPrice(0.32);
      expect(await pricesCardDueNow(s, today: DateTime(2028, 6, 1)), isFalse);
      expect(await pricesCardDueNow(s, today: DateTime(2029, 6, 1)), isTrue);
    });

    testWidgets('the card: "Klopt nog" closes it and confirms', (t) async {
      _freshPrefs();
      final s = _home(own: const OwnTariff(price: 0.30, currency: 'EUR'));
      await t.pumpWidget(_app(PricesChangedCard(settings: s)));
      expect(find.text(S.prijzenVeranderdTitel), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('prijzen_klopt')));
      await _settle(t);
      expect(find.text(S.prijzenVeranderdTitel), findsNothing);
      final raw =
          await t.runAsync(() => SharedPreferencesAsync().getString(pricesSeenKey));
      expect(jsonDecode(raw!)['day'], isoDay(placeNow()));
    });

    testWidgets('rule check date per country under the sources', (t) async {
      _freshPrefs();
      await t.pumpWidget(_app(const SizedBox(
          // 4000: the sources list grew with DMI, ECMWF and NOAA (28 Nov 2026).
          height: 4000,
          child: PrivacyScreen(languageCode: 'nl', country: Country.de))));
      await _settle(t);
      // Verbeteringen I: the oldest check of the German rules in use,
      // from the rule book (was a table by hand: 29 November).
      expect(find.text(S.regelsNagekeken(oldestRuleCheck('DE')!)),
          findsOneWidget);
      await t.pumpWidget(_app(const SizedBox(
          height: 4000,
          child: PrivacyScreen(languageCode: 'nl', country: Country.world))));
      await _settle(t);
      expect(find.byKey(const ValueKey('regels_nagekeken')), findsNothing);
      // Every worked-out country has a date, none after today.
      for (final c in Country.values) {
        if (c == Country.world) continue;
        expect(ruleCheckDates[c], isNotNull, reason: c.name);
        expect(ruleCheckDates[c]!.isAfter(DateTime.now()), isFalse);
      }
    });
  });

  group('#55 home battery', () {
    testWidgets('one honest sentence under the amounts', (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      final log = SunLog([
        for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
      ], null, 20.0);
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          ownTariff:
              const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: SavingsScreen(settings: s, log: log)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('overzicht_thuisbatterij')),
          findsNothing);
      s.battery = BatteryKind.home;
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: SavingsScreen(key: UniqueKey(), settings: s, log: log)));
      await t.pumpAndSettle();
      // R6-B (review 6, §1.3): without the battery's size there is no
      // amount at all, and the screen says why; with the size the saving
      // is counted with the battery, so the old sentence ("je echte
      // besparing is waarschijnlijk kleiner") is gone.
      expect(find.text(S.geldBatterijOnbekend), findsOneWidget);
      // Tester gamma (30 Nov 2026): only "Past je contract bij je?"
      // (kContractCheckAll, with panels) names the user's own price.
      expect(
          find.textContaining('€').evaluate().length,
          find
              .descendant(
                  of: find.byKey(const ValueKey('contract_vergelijk')),
                  matching: find.textContaining('€'))
              .evaluate()
              .length);
      // Fixer 46 (r119): the way to the size, one tap under the line.
      expect(find.byKey(const ValueKey('overzicht_waarom_batterij')),
          findsOneWidget);
      s.homeBatteryKwh = 5;
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: SavingsScreen(key: UniqueKey(), settings: s, log: log)));
      await t.pumpAndSettle();
      expect(find.text(S.geldBatterijOnbekend), findsNothing);
      expect(find.textContaining('€'), findsWidgets);
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final texts = [
        s.gratisVoorJouTitel,
        s.gratisVoorJou(21),
        s.koopMens,
        s.proefNietsGemeten(21),
        s.vergelijkEenUitleg,
        s.vergelijkJouwPrijs('€0,30'),
        s.vergelijkGoedkoop,
        s.vergelijkDuur,
        s.vergelijkEigenPrijsNodig,
        s.vergelijkEenAltijd,
        s.vergelijkUrenAltijd,
        s.vergelijkDrempel(34),
        s.vergelijkUurUitleg,
        s.vergelijkGemiddeld,
        s.vergelijkVast,
        s.vergelijkUurGoedkoper('€0,05'),
        s.vergelijkVastGoedkoper('€0,05'),
        s.vergelijkGelijk,
        s.vergelijkZonderPrijzen,
        s.vergelijkGrens,
        s.prijzenVeranderdTitel,
        s.prijzenVeranderdTekst,
        s.prijzenNakijken,
        s.prijzenKloppen,
        s.regelsNagekeken(DateTime(2026, 11, 2)),
      ];
      for (final x in texts) {
        expect(x.trim(), isNotEmpty, reason: l.name);
      }
      expect(texts.toSet().length, texts.length, reason: l.name);
      expect(s.gratisVoorJou(21), contains('21'), reason: l.name);
      expect(s.vergelijkDrempel(34), contains('34'), reason: l.name);
      expect(s.vergelijkUurGoedkoper('€0,05'), contains('0,05'),
          reason: l.name);
      expect(s.regelsNagekeken(DateTime(2026, 11, 2)), contains('2026'),
          reason: l.name);
      // No supplier is named anywhere in the comparison.
      expect(s.vergelijkGrens.toLowerCase(), isNot(contains('vattenfall')));
    }
  });
}
