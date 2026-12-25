// The app earns itself back (internal notes §7b,
// brainstorm-2026-11.md §20): a trial that counts the days on which the
// app could help, the trial's own result on the purchase card, the one
// "terugverdiend" card, something to do on the first day, one
// explanation in the first week, and the right of withdrawal on the
// short buy banner.
import 'dart:async';
import 'dart:convert';

import 'helpers_box.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/feedback/review_ask.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';
import 'helpers_icon.dart';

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

DateTime _day(DateTime d, int add) => DateTime(d.year, d.month, d.day + add);

/// Belgium (Flanders): a researched amount per kWh, no netting.
Settings _be({Set<String>? appliances}) {
  final p = Country.be.defaultPlace;
  return Settings(
      country: Country.be,
      placeName: p.name,
      lat: p.lat,
      lon: p.lon,
      applianceIds: appliances ?? {'wasmachine', 'vaatwasser'});
}

/// Sarajevo: no amount known, the app asks for the tariff (Belgrade nets
/// since the research of 29 November 2026).
Settings _belgrade() {
  final p = placesWorld.firstWhere((p) => p.name == 'Sarajevo');
  return Settings(placeName: p.name, lat: p.lat, lon: p.lon)
    ..country = Country.world
    ..setPlace(p);
}

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    tipCardEnabled = true;
  });
  tearDown(() {
    tipCardEnabled = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    shop = _Shop();
    usePlaceZone(nlZone);
  });

  // Until 28 November 2026 the trial on Android counted the days on which
  // the app could help and ran on to at most 60 days. The owner made it 21
  // calendar days, as on iOS (internal notes): the tests below that
  // pinned the extension now pin 21 days whatever the usable days.
  group('the trial is 21 days; usable days are only noted', () {
    // 10:00 in Amsterdam on Sunday 1 November 2026.
    final start = DateTime.utc(2026, 11, 1, 9);
    DateTime at(int days, [int hours = 0]) =>
        start.add(Duration(days: days, hours: hours));
    String day(int n) => isoDay(placeTime(at(n)));
    Access a(Iterable<int> usable, {String? since}) => Access(
        trialStartUtc: start,
        purchased: false,
        usableSince: since ?? day(0),
        usableDays: {for (final n in usable) day(n)});

    test('without counting (installs from before): exactly 21 days', () {
      final old = Access(trialStartUtc: start, purchased: false);
      expect(old.trialDaysLeft(at(0)), 21);
      expect(old.trialDaysLeft(at(20)), 1);
      expect(old.unlocked(at(20, 23)), isTrue);
      expect(old.unlocked(at(21)), isFalse);
      expect(old.trialEndUtc, at(21));
    });

    test('enough usable days: 21 days, as before', () {
      final t = a([for (var i = 0; i < 14; i++) i]);
      expect(t.trialDaysLeft(at(0)), 21);
      expect(t.trialDaysLeft(at(20)), 1);
      expect(t.unlocked(at(21)), isFalse);
      expect(t.trialEndUtc, at(21));
    });

    test('grey weeks: no extension, it counts down every day', () {
      // 10 usable days in the first three weeks: before, 4 days were left
      // on day 21; now the trial is over then.
      final ten = [0, 1, 2, 5, 6, 9, 12, 15, 18, 20];
      expect(a(ten).trialDaysLeft(at(14)), 7);
      expect(a(ten).trialDaysLeft(at(20)), 1);
      expect(a(ten).trialDaysLeft(at(21)), 0);
      expect(a(ten).unlocked(at(21)), isFalse);
      // Three usable days count down the same as fourteen.
      expect(a([0, 1, 2]).trialDaysLeft(at(14)), 7);
    });

    test('no usable day at all: still 21 days, not 60', () {
      final none = a(const []);
      expect(none.trialDaysLeft(at(20)), 1);
      expect(none.unlocked(at(20, 23)), isTrue);
      expect(none.unlocked(at(21)), isFalse);
      expect(none.unlocked(at(59)), isFalse);
      expect(none.trialEndUtc, at(21));
    });

    test('the end the scheduler uses matches the screen at every hour', () {
      final t = a([0, 3, 4, 8, 13, 19, 22, 30, 31, 40, 44, 45, 50, 51]);
      for (var h = 0; h < 24 * 70; h += 5) {
        final now = start.add(Duration(hours: h));
        final end = t.trialEndUtc!;
        expect(t.unlocked(now), now.isBefore(end), reason: '$now');
        expect(t.trialDaysLeft(now) > 0, t.unlocked(now), reason: '$now');
        final lock = withClock(Clock.fixed(now), () => t.lockAtUtc);
        // One end for the screen and the background (since 28 November
        // 2026 always 21 days after the start).
        expect(lock, end);
      }
    });

    test('an update keeps every running trial as it was', () async {
      for (final ago in [0, 3, 10, 20, 21, 30, 70]) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final now = DateTime.utc(2026, 11, 2, 9);
        final began = now.subtract(Duration(days: ago));
        await SharedPreferencesAsync()
            .setString('access_trial_start_utc', began.toIso8601String());
        final before = await Access.load();
        expect(before.usableSince, isNull);
        final daysBefore = before.trialDaysLeft(now);
        // The new version starts: counting begins today.
        await withClock(Clock.fixed(now), () => Access.startTrialIfNeeded());
        final after = await Access.load();
        expect(after.trialStartUtc, began);
        expect(after.usableSince, isoDay(placeTime(now)));
        expect(after.trialDaysLeft(now), daysBefore, reason: '$ago days');
        expect(after.unlocked(now), before.unlocked(now), reason: '$ago days');
        // And never shorter later on.
        for (var d = 1; d < 30; d++) {
          final later = now.add(Duration(days: d));
          expect(after.trialDaysLeft(later),
              greaterThanOrEqualTo(before.trialDaysLeft(later)));
        }
      }
    });

    test('a start given in the past counts its earlier days as usable',
        () async {
      await withClock(Clock.fixed(at(30)),
          () => Access.startTrialIfNeeded(nowUtc: start));
      final t = await Access.load();
      expect(t.unlocked(at(30)), isFalse);
    });

    test('marked only during the trial, once, as a date', () async {
      await withClock(Clock.fixed(at(0)), () async {
        await Access.startTrialIfNeeded();
        await Access.markUsableDay(day(0));
        await Access.markUsableDay(day(0));
        await Access.markUsableDay('nonsense');
        expect((await Access.load()).usableDays, {day(0)});
      });
      // Bought: nothing more is kept.
      await Access.setPurchased(true);
      await withClock(
          Clock.fixed(at(1)), () => Access.markUsableDay(day(1)));
      expect((await Access.load()).usableDays, {day(0)});
    });

    test('a clock set ahead and back does not make the trial longer',
        () async {
      final t0 = a([0]);
      // A day marked "in the future" counts only once it is reached.
      final ahead = a([0, 30]);
      expect(ahead.trialDaysLeft(at(5)), t0.trialDaysLeft(at(5)));
      expect(ahead.trialDaysLeft(at(31)),
          lessThanOrEqualTo(t0.trialDaysLeft(at(31))));
      // Before the start: no more than 21 days.
      expect(t0.trialDaysLeft(start.subtract(const Duration(days: 9))), 21);
    });

    test('a counted run or tip marks its day', () async {
      await withClock(Clock.fixed(at(2)), () async {
        await Access.startTrialIfNeeded(nowUtc: start);
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        await SharedPreferencesAsync()
            .setString('access_trial_start_utc', start.toIso8601String());
        await SharedPreferencesAsync()
            .setString('access_usable_since_v1', day(0));
        final log = await ShiftLog.load();
        await log.add(ShiftEntry(day(2), 'tip:washEco', 0.16));
        expect((await Access.load()).usableDays, {day(2)});
      });
    });

    test('what counts as a day the app could help', () {
      final today = DateTime(2026, 11, 4);
      final sunny = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: DateTime.utc(2026, 11, 4, 10),
          windowEndUtc: DateTime.utc(2026, 11, 4, 14),
          maxSurplusKw: 2,
          runs: [
            PlannedRun(
                appliance: Appliance.washer,
                startUtc: DateTime.utc(2026, 11, 4, 10))
          ]);
      const grey = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
      expect(canHelpOn(sunPlan: sunny, day: today), isTrue);
      expect(canHelpOn(sunPlan: grey, day: today), isFalse);
      expect(canHelpOn(day: today), isFalse);
      // Cheap hours in the contract (Denmark's grid tariff: 0–6 cheap).
      expect(
          canHelpOn(
              sunPlan: grey,
              schedule: TariffSchedule(preset: dkGridSchedule),
              day: today),
          isTrue);
      // Hourly prices with a cheap hour.
      final h = DateTime.utc(2026, 11, 4, 2);
      PriceHour hour(int i, PriceRank r) => PriceHour(
          startUtc: h.add(Duration(hours: i)),
          endUtc: h.add(Duration(hours: i + 1)),
          mean: 50,
          rank: r);
      expect(
          canHelpOn(
              prices: [hour(0, PriceRank.cheap), hour(1, PriceRank.normal)],
              day: today),
          isTrue);
      expect(canHelpOn(prices: [hour(0, PriceRank.normal)], day: today),
          isFalse);
    });

    test('texts in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.proefUitlegVast(21), contains('21'), reason: l.name);
        expect(s.proefResultaat(9, 2, '14', '€2,10'),
            allOf(contains('9'), contains('2'), contains('14'),
                contains('€2,10')), reason: l.name);
        expect(s.proefResultaat(1, 0, '1,6', null), isNot(contains('€')),
            reason: l.name);
        expect(s.terugverdienNog(4, '€ 2,99'),
            allOf(contains('4'), contains('€ 2,99')), reason: l.name);
        expect(s.proefAlTerug('€ 2,99'), contains('€ 2,99'), reason: l.name);
        expect(s.terugverdiendTitel, contains('SunMoment'), reason: l.name);
        expect(s.terugverdiendTekst('€3,10', '€ 2,99'),
            allOf(contains('€3,10'), contains('€ 2,99')), reason: l.name);
        // r5-b (review 5, §5.6): the button with a timer.
        expect(s.eersteWeek(panelen: true), contains(s.timerGezet),
            reason: l.name);
        expect(s.eersteWeek(panelen: false), isNotEmpty, reason: l.name);
      }
    });
  });

  group('what the trial measured', () {
    test('sun runs, cheap runs and tips; money only when every item has it',
        () {
      final s = _be();
      expect(s.savings.gap, isNotNull);
      final sun = SunLog([
        '2026-11-01|wasmachine',
        '2026-11-03|vaatwasser',
        '2026-10-20|wasmachine', // before the trial
      ]);
      final shift = ShiftLog([
        const ShiftEntry('2026-11-02', 'tip:washEco', 0.16,
            money: 0.05, currency: 'EUR'),
      ]);
      final m = measuredBetween(
          settings: s,
          sun: sun,
          shift: shift,
          fromDay: '2026-11-01',
          toDay: '2026-11-21',
          today: DateTime(2026, 11, 4));
      expect(m.runs, 2);
      expect(m.tips, 1);
      expect(m.money, isNotNull);
      expect(m.money, greaterThan(0.05));
      // A tip without money: no amount at all (it would claim too much).
      final noMoney = measuredBetween(
          settings: s,
          sun: sun,
          shift: ShiftLog(
              [const ShiftEntry('2026-11-02', 'tip:washEco', 0.16)]),
          fromDay: '2026-11-01',
          toDay: '2026-11-21',
          today: DateTime(2026, 11, 4));
      expect(noMoney.money, isNull);
      expect(noMoney.kwh, closeTo(m.kwh, 1e-9));
    });

    test(
        'a sun run that saved nothing over an ordinary moment (honest rule) '
        'adds no money and does not hide the money of the rest', () {
      final sun = SunLog(['2026-11-01|wasmachine'], null, null, null, null,
          null, null, {'2026-11-01|wasmachine': 0.0});
      final m = measuredBetween(
          settings: _be(),
          sun: sun,
          shift: ShiftLog([
            const ShiftEntry('2026-11-02', 'tip:washEco', 0.16,
                money: 0.05, currency: 'EUR'),
          ]),
          fromDay: '2026-11-01',
          toDay: '2026-11-21',
          today: DateTime(2026, 11, 4));
      expect(m.runs, 1);
      expect(m.money, closeTo(0.05, 1e-9));
    });

    test('no money while the household nets, nor where none is known', () {
      final sun = SunLog(['2026-11-01|wasmachine']);
      final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      for (final s in [
        nl, // nets until 2027
        _be()
          ..setPlace(Country.be.places
              .firstWhere((p) => p.name == 'Bergen / Mons'))
          ..legacyNetting = true,
        _belgrade(),
      ]) {
        final m = measuredBetween(
            settings: s,
            sun: sun,
            shift: ShiftLog([]),
            fromDay: '2026-11-01',
            toDay: '2026-11-21',
            today: DateTime(2026, 11, 4));
        expect(m.runs, 1);
        expect(m.money, isNull, reason: s.placeName);
        expect(
            savedSinceStart(
                settings: s,
                sun: SunLog(['2026-11-01|wasmachine'], null, 500),
                shift: ShiftLog([]),
                today: DateTime(2026, 11, 4)),
            isNull,
            reason: s.placeName);
      }
    });

    test('runs to go: the rest of the price over the average per item', () {
      const m = Measured(runs: 2, tips: 0, kwh: 2, money: 0.42, currency: 'EUR');
      // 0.21 per run: (2.99 − 0.42) / 0.21 = 12.2 → 13.
      expect(runsToEarnBack(m, 2.99, 'EUR'), 13);
      expect(runsToEarnBack(m, 0.40, 'EUR'), 0);
      // Another currency, or no money: nothing to say.
      expect(runsToEarnBack(m, 2.99, 'GBP'), isNull);
      expect(
          runsToEarnBack(
              const Measured(runs: 2, kwh: 2, currency: 'EUR'), 2.99, 'EUR'),
          isNull);
    });
  });

  group('the purchase card', () {
    Future<void> pumpCard(WidgetTester t, Settings s,
        {List<String> sun = const [], VoidCallback? onOpenTariff}) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final today = roofToday();
      await Access.startTrialIfNeeded(
          nowUtc: placeToUtc(_day(today, -20).add(const Duration(hours: 9))));
      await SunLog([
        for (final d in sun) d,
      ]).save();
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [
        PaywallCard(
            onUnlocked: () {}, settings: s, onOpenTariff: onOpenTariff)
      ]))));
      await _settle(t);
    }

    testWidgets('shows the trial\'s own result, and the runs still to go',
        (t) => atRoofTime(9, 40, () async {
      final today = roofToday();
      await pumpCard(t, _be(), sun: [
        '${isoDay(_day(today, -3))}|wasmachine',
        '${isoDay(_day(today, -2))}|vaatwasser',
      ]);
      final result = t.widget<Text>(find.byKey(const ValueKey('proef_resultaat')));
      expect(result.data, startsWith('In je proef: 2\u00A0beurten, ongeveer\u00A0'));
      expect(result.data, contains('€'));
      final toGo = t.widget<Text>(find.byKey(const ValueKey('proef_terug')));
      expect(toGo.data, contains('€\u00A02,99'));
      expect(toGo.data, startsWith('Nog ongeveer\u00A0'));
      expect(find.byKey(const ValueKey('proef_tarief')), findsNothing);
    }));

    testWidgets('without a known amount: kWh and the way to the price',
        (t) => atRoofTime(9, 40, () async {
      final today = roofToday();
      var opened = 0;
      await pumpCard(t, _belgrade(),
          sun: ['${isoDay(_day(today, -3))}|wasmachine'],
          onOpenTariff: () => opened++);
      final result = t.widget<Text>(find.byKey(const ValueKey('proef_resultaat')));
      expect(result.data, isNot(contains('€')));
      expect(result.data, contains('kWh'));
      expect(find.byKey(const ValueKey('proef_terug')), findsNothing);
      await t.tap(find.byKey(const ValueKey('proef_tarief')));
      expect(opened, 1);
    }));

    // Pinned in 2026: Dutch net metering ends on 1 January 2027, and
    // with the real date this scenario no longer held from January 2027
    // (then the run is worth money, rightly).
    testWidgets('while netting: kWh only, no invitation',
        (t) => atRoofTime(9, 40, date: DateTime(2026, 11, 18), () async {
      final today = roofToday();
      await pumpCard(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          sun: ['${isoDay(_day(today, -3))}|wasmachine'],
          onOpenTariff: () {});
      final result = t.widget<Text>(find.byKey(const ValueKey('proef_resultaat')));
      expect(result.data, isNot(contains('€')));
      expect(find.byKey(const ValueKey('proef_terug')), findsNothing);
      expect(find.byKey(const ValueKey('proef_tarief')), findsNothing);
    }));

    // fixer 45 (r125): netting with feed-in costs in 2026: the money shows,
    // but no "Nog ± N beurten" (a kWh is worth more from 2027).
    testWidgets('value changes next year: no runs still to go', (t) async {
      final today = DateTime(2026, 11, 27);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 27, 9, 40))), () async {
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1,
            applianceIds: {'wasmachine', 'vaatwasser'})
          ..ownTariff = const OwnTariff(price: 0.30, export: 0.05,
              netMetering: true, exportCost: 0.10, currency: 'EUR');
        expect(s.savings.gap?.fromYear, 2027);
        await pumpCard(t, s, sun: [
          '${isoDay(_day(today, -3))}|wasmachine',
          '${isoDay(_day(today, -2))}|vaatwasser',
        ]);
        expect(find.byKey(const ValueKey('proef_resultaat')), findsOneWidget);
        expect(find.byKey(const ValueKey('proef_terug')), findsNothing);
      });
    });

    testWidgets('nothing measured: no result line',
        (t) => atRoofTime(9, 40, () async {
      await pumpCard(t, _be());
      expect(find.byKey(const ValueKey('proef_resultaat')), findsNothing);
    }));

    // Review 4, nr. 18 (r4-a2): not on Today, but in the purchase sheet
    // the banner's button opens, before the real buy button.
    testWidgets('the short banner says the right of withdrawal in its sheet',
        (t) async {
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [
        PaywallCard(onUnlocked: () {}, banner: S.proefBijnaOm(2))
      ]))));
      await t.pump();
      expect(find.text(moneyBackLine()), findsNothing);
      await t.tap(find.byKey(const ValueKey('koop_banner_knop')));
      await t.pumpAndSettle();
      final line = find.byKey(const ValueKey('koop_herroeping_kort'));
      expect(line, findsOneWidget);
      final buy = find.byKey(const ValueKey('koop_sheet_knop'));
      expect(buy, findsOneWidget);
      expect(t.getRect(line).bottom, lessThan(t.getRect(buy).top));
    });

    // Fixer 75: at 200 % text on a small phone, and in landscape, the
    // sheet scrolls, so the buy button can still be reached and tapped.
    for (final size in const [Size(360, 640), Size(640, 360)]) {
      testWidgets('the purchase sheet scrolls at large text ($size)',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MediaQuery(
            data: MediaQueryData(
                size: size, textScaler: const TextScaler.linear(2)),
            child: _app(Scaffold(
                body: ListView(children: [
              PaywallCard(onUnlocked: () {}, banner: S.proefBijnaOm(2))
            ])))));
        await t.pump();
        await t.ensureVisible(find.byKey(const ValueKey('koop_banner_knop')));
        await t.tap(find.byKey(const ValueKey('koop_banner_knop')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final buy = find.byKey(const ValueKey('koop_sheet_knop'));
        await t.ensureVisible(buy);
        await t.pumpAndSettle();
        expect(t.getRect(buy).bottom, lessThanOrEqualTo(size.height));
        await t.tap(buy);
        // The sheet closes; the card's buy button then shows a small
        // circle while the store works (fixer 51, r133), which never
        // settles with this fake store: pump past the sheet's close.
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(buy, findsNothing);
      });
    }
  });

  group('on Today', () {
    Future<void> pumpToday(WidgetTester t, Settings s,
        {List<double> clouds = const [1.0, 1.0]}) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final now = roofToday();
      // A fresh screen, as after a new start of the app.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: clouds),
      )));
      // The one box reads every card's state before it shows one.
      await _settle(t, 16);
    }

    Future<void> bought(Settings s, {double kwh = 0}) async {
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 40)));
      await Access.setPurchased(true);
      await SunLog(['${isoDay(roofToday())}|wasmachine'], null, kwh).save();
      // Kernflow A4: one card a day; here it is this card's turn.
      await boxTurn(BoxCard.earnedBack);
    }

    testWidgets('"terugverdiend": once, when the saving reaches the price',
        (t) async {
      final s = _be();
      await atRoofTime(9, 40, () async {
        // A lot of kWh on the own sun since the start.
        await bought(s, kwh: 200);
        await pumpToday(t, s);
        expect(find.text(S.terugverdiendTitel), findsOneWidget);
        expect(find.textContaining('€ 2,99'), findsWidgets);
      });
      // The same day it stays; the next day never again.
      await atRoofTime(15, 0, () async {
        await pumpToday(t, s);
        expect(find.text(S.terugverdiendTitel), findsOneWidget);
      });
      final tomorrow = _day(roofToday(), 1);
      await withClock(
          Clock.fixed(placeToUtc(tomorrow.add(const Duration(hours: 9)))),
          () async {
        await pumpToday(t, s);
        expect(find.text(S.terugverdiendTitel), findsNothing);
      });
    });

    testWidgets('"terugverdiend" closes for good',
        (t) => atRoofTime(9, 40, () async {
      final s = _be();
      await bought(s, kwh: 200);
      // Review 6, §22.10 (round 3): closing it asks the store for its
      // rating question, once.
      final asked = <String>[];
      const channel = MethodChannel('app.sunmoment/system');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        asked.add(call.method);
        return call.method == 'requestReview' ? true : null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      await pumpToday(t, s);
      expect(asked, isNot(contains('requestReview')));
      await t.tap(find.descendant(
          of: find.byKey(const ValueKey('terugverdiend')),
          matching: findIcon(Icons.close)));
      await _settle(t, 2);
      // Batch UI (P071-0): not from the close button itself, but the
      // next time the app comes to the front, once.
      expect(asked, isNot(contains('requestReview')));
      expect(await SharedPreferencesAsync().getBool(reviewAfterEarnedKey),
          isTrue);
      await t.runAsync(() async {
        expect(await askReviewIfDue(), isTrue);
        expect(await askReviewIfDue(), isFalse);
      });
      expect(asked.where((m) => m == 'requestReview'), hasLength(1));
      expect(find.text(S.terugverdiendTitel), findsNothing);
      expect(
          await SharedPreferencesAsync().getString(earnedBackKey), 'closed');
    }));

    testWidgets('not below the price, not while netting, not unbought',
        (t) => atRoofTime(9, 40, () async {
      await bought(_be(), kwh: 1);
      await pumpToday(t, _be());
      expect(find.text(S.terugverdiendTitel), findsNothing);
      // Below the price it is not "seen": it can still come later.
      expect(await SharedPreferencesAsync().getString(earnedBackKey), isNull);
      final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await bought(nl, kwh: 500);
      await pumpToday(t, nl);
      expect(find.text(S.terugverdiendTitel), findsNothing);
      await Access.setPurchased(false);
      await SunLog(const [], null, 500).save();
      await pumpToday(t, _be());
      expect(find.text(S.terugverdiendTitel), findsNothing);
    }));

    testWidgets('the first week: one explanation, closed for good',
        (t) => atRoofTime(9, 40, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded();
      // Kernflow A4: one card a day; here it is this card's turn. Without
      // it a dated card of a higher group took the day (the end of net
      // metering in December 2026, 3 Dec 2026), and the explanation came
      // the next day, as meant.
      await boxTurn(BoxCard.firstWeek);
      await pumpToday(t, s);
      expect(find.text(S.eersteWeek(panelen: true)), findsOneWidget);
      await t.tap(find.descendant(
          of: find.byKey(const ValueKey('eerste_week')),
          matching: find.text(S.begrepen)));
      await _settle(t, 2);
      expect(find.text(S.eersteWeek(panelen: true)), findsNothing);
      await pumpToday(t, s);
      expect(find.text(S.eersteWeek(panelen: true)), findsNothing);
    }));

    testWidgets('after the first week no explanation',
        (t) => atRoofTime(9, 40, () async {
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 8)));
      await pumpToday(t,
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1));
      expect(find.byKey(const ValueKey('eerste_week')), findsNothing);
    }));

    testWidgets('the first evening: the sun is over, still one thing to do',
        (t) => atRoofTime(21, 0, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(hours: 1)));
      await boxTurn(BoxCard.tip);
      await pumpToday(t, s);
      expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
    }));

    testWidgets('a later evening: no tip on a sunny day',
        (t) => atRoofTime(21, 0, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded(
          nowUtc: utcNow().subtract(const Duration(days: 3)));
      await pumpToday(t, s);
      expect(find.byKey(const ValueKey('tip_kaart')), findsNothing);
    }));

    testWidgets('a grey first day: one tip with its source',
        (t) => atRoofTime(9, 40, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded();
      await boxTurn(BoxCard.tip);
      await pumpToday(t, s, clouds: const [0.05, 0.05]);
      expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
      expect(find.text(S.bron('Milieu Centraal')), findsOneWidget);
    }));

    testWidgets('a sunny day in the trial is kept as usable',
        (t) => atRoofTime(9, 40, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded();
      await pumpToday(t, s);
      expect((await Access.load()).usableDays, {isoDay(roofToday())});
    }));

    testWidgets('a grey day is not',
        (t) => atRoofTime(9, 40, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {'wasmachine'});
      await Access.startTrialIfNeeded();
      await pumpToday(t, s, clouds: const [0.05, 0.05]);
      expect((await Access.load()).usableDays, isEmpty);
    }));
  });

  test('the paid price is kept as Google Play gave it', () async {
    expect(await Access.paid(), isNull);
    await Access.setPaid('€ 2,99', 2.99, 'EUR');
    final p = await Access.paid();
    expect(p?.text, '€ 2,99');
    expect(p?.amount, 2.99);
    expect(p?.currency, 'EUR');
    await SharedPreferencesAsync().setString('access_paid_v1', jsonEncode({}));
    expect(await Access.paid(), isNull);
  });
}
