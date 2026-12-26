// Group "prijs" (prijs1, 27 November 2026; internal notes
// §2, items E3, E4 and E8 of internal notes):
// E3 an own window for today, E4 a margin at the edge of the cheap hours,
// E8 a new price from a date on.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/price_change.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/special_window_sheet.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart' show SkipMenu;
import 'package:sunmoment/ui/why_text.dart' show priceRunWhy;

/// Own night hours 23:00–07:00 (Economy 7 style).
const _night = TariffSchedule(blocks: [HourBlock(23 * 60, 7 * 60)]);

TariffDay _plan(TariffSchedule t, DateTime now, List<Appliance> apps,
        {bool? margin}) =>
    planTariffDay(t, DateTime(now.year, now.month, now.day),
        nowUtc: placeToUtc(now),
        appliances: apps,
        someoneHome: true,
        timers: false,
        edgeMargin: margin);

Settings _nl({OwnTariff? own, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    ownTariff: own,
    contract: contract,
    timersConfirmed: true);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

DayPrices _day(List<double> means, String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    cheapEdgeMarginEnabled = kEdgeMargin;
    specialWindowEnabled = kSpecialWindow;
    priceChangeEnabled = kPriceChange;
  });

  group('E4: margin at the edge of the cheap hours', () {
    test('the flag is on (besluiten 29 November 2026)', () {
      expect(kEdgeMargin, isTrue);
    });

    test('the quarters within 30 minutes of the edge, and no others', () {
      DateTime u(int d, int h, int m) => placeToUtc(DateTime(2026, 12, d, h, m));
      expect(nearCheapEdge(_night, u(1, 23, 0)), isTrue);
      expect(nearCheapEdge(_night, u(1, 23, 15)), isTrue);
      expect(nearCheapEdge(_night, u(1, 23, 30)), isFalse);
      expect(nearCheapEdge(_night, u(2, 3, 0)), isFalse);
      expect(nearCheapEdge(_night, u(2, 6, 15)), isFalse);
      expect(nearCheapEdge(_night, u(2, 6, 30)), isTrue);
      expect(nearCheapEdge(_night, u(2, 6, 45)), isTrue);
      // Not cheap at all: no edge of the cheap hours.
      expect(nearCheapEdge(_night, u(1, 22, 45)), isFalse);
    });

    test('a run that touches the margin, and one that does not', () {
      final w = Appliance.washer.programDuration;
      expect(
          runAtCheapEdge(_night, placeToUtc(DateTime(2026, 12, 1, 23)), w),
          isTrue);
      expect(
          runAtCheapEdge(
              _night, placeToUtc(DateTime(2026, 12, 1, 23, 30)), w),
          isFalse);
    });

    test('the bias only picks between moments of the same price', () {
      final hours = withCheapEdge(
          _night, tariffQuarters(_night, DateTime(2026, 12, 1)));
      final biased = hours.where((h) => h.planBias > 0).toList();
      // 23:00 and 23:15 tonight, 06:30 and 06:45 this morning.
      expect(biased.length, 4);
      expect(biased.every((h) => h.planBias == kCheapEdgeBias), isTrue);
      // The band and rank stay: the card's cheap hours do not change.
      final plain = tariffQuarters(_night, DateTime(2026, 12, 1));
      for (var i = 0; i < hours.length; i++) {
        expect(hours[i].rank, plain[i].rank);
        expect(hours[i].mean, plain[i].mean);
      }
      // Far smaller than one step between two bands.
      expect(kCheapEdgeBias, lessThan(0.001));
    });

    test('off: the run starts on the edge; on: half an hour in', () {
      // Cheap 13:00–17:00; at 09:00 the earliest cheapest start was
      // 13:00 sharp, on the minute the cheap hours begin.
      const day = TariffSchedule(blocks: [HourBlock(13 * 60, 17 * 60)]);
      final now = DateTime(2026, 12, 1, 9);
      final off = _plan(day, now, [Appliance.washer], margin: false);
      final on = _plan(day, now, [Appliance.washer], margin: true);
      final w = Appliance.washer.programDuration;
      final a = off.runs.single.startUtc, b = on.runs.single.startUtc;
      expect(placeTime(a).hour, 13);
      expect(placeTime(a).minute, 0);
      expect(runAtCheapEdge(day, a, w), isTrue);
      expect(placeTime(b).hour, 13);
      expect(placeTime(b).minute, 30);
      expect(runAtCheapEdge(day, b, w), isFalse);
      // Still in the cheap hours, never in the dear ones.
      expect(day.bandAt(placeFields(b.add(w))).cheap, isTrue);
    });

    test('the night: the late start stays where it was', () {
      final now = DateTime(2026, 12, 1, 18);
      final off = _plan(_night, now, [Appliance.washer], margin: false);
      final on = _plan(_night, now, [Appliance.washer], margin: true);
      expect(on.runs.single.startUtc, off.runs.single.startUtc);
    });

    test('a program that does not fit with the margin stays planned', () {
      // Two cheap hours: the 150-minute dishwasher never fits inside,
      // the 112-minute washer only touching the margin.
      const short = TariffSchedule(blocks: [HourBlock(13 * 60, 15 * 60)]);
      final now = DateTime(2026, 12, 1, 9);
      final off = _plan(short, now, [Appliance.washer], margin: false);
      final on = _plan(short, now, [Appliance.washer], margin: true);
      expect(on.runs.single.startUtc, off.runs.single.startUtc);
      expect(
          runAtCheapEdge(short, on.runs.single.startUtc,
              Appliance.washer.programDuration),
          isTrue);
    });

    test('"Waarom?" names the margin as an own choice, or that it did not fit',
        () {
      cheapEdgeMarginEnabled = true;
      final s = _nl(
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)]));
      String why(DateTime start) => priceRunWhy(
              settings: s,
              appliance: Appliance.washer,
              startUtc: placeToUtc(start),
              nowUtc: placeToUtc(DateTime(2026, 12, 1, 18)),
              isToday: true,
              schedule: _night)
          .lines
          .map((l) => l.text)
          .join('\n');
      expect(why(DateTime(2026, 12, 2, 1)), contains(S.margeRand(30)));
      expect(why(DateTime(2026, 12, 1, 23)), contains(S.margeRandPastNiet(30)));
      cheapEdgeMarginEnabled = false;
      expect(why(DateTime(2026, 12, 2, 1)), isNot(contains(S.margeRand(30))));
    });
  });

  group('E3: an own window for today', () {
    final day = DateTime(2026, 12, 1);
    SpecialWindow w(int from, int to, {bool avoid = true}) => SpecialWindow(
        day: day, fromMin: from * 60, toMin: to * 60, avoid: avoid);

    test('the flag is on (besluiten 29 November 2026)', () {
      expect(kSpecialWindow, isTrue);
    });

    test('JSON both ways; a broken window is none', () {
      final a = w(17, 19);
      final b = SpecialWindow.fromJson(a.toJson())!;
      expect(b.day, day);
      expect((b.fromMin, b.toMin, b.avoid), (17 * 60, 19 * 60, true));
      expect(SpecialWindow.fromJson({'day': '2026-12-01', 'from': 600, 'to': 600}),
          isNull);
      expect(SpecialWindow.fromJson({'day': 'x', 'from': 1, 'to': 2}), isNull);
      expect(
          SpecialWindow.fromJson({'day': '2026-12-01', 'from': 60, 'to': 1500}),
          isNull);
    });

    test('the period changes in the window, the price does not', () {
      const base = TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)],
          ownPrices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      final avoid = base.withSpecial(w(17, 19));
      final free = base.withSpecial(w(13, 15, avoid: false));
      expect(avoid.bandAt(DateTime(2026, 12, 1, 18)), Band.peak);
      expect(free.bandAt(DateTime(2026, 12, 1, 14)), Band.low);
      expect(free.bandAt(DateTime(2026, 12, 1, 15)), Band.peak);
      // Another day: as before.
      expect(free.bandAt(DateTime(2026, 12, 2, 14)), Band.peak);
      // No price the user did not give.
      expect(free.priceAt(DateTime(2026, 12, 1, 14)), 0.30);
    });

    test('"juist": the plan picks the free hours today', () {
      final t = _night.withSpecial(w(13, 16, avoid: false));
      final d = _plan(t, DateTime(2026, 12, 1, 9), [Appliance.washer]);
      final start = placeTime(d.runs.single.startUtc);
      expect(start.day, 1);
      expect(start.hour, inInclusiveRange(13, 14));
    });

    test('"liever niet": no run touches the window', () {
      const day12to17 = TariffSchedule(blocks: [HourBlock(12 * 60, 17 * 60)]);
      final t = day12to17.withSpecial(w(12, 14));
      final d = _plan(t, DateTime(2026, 12, 1, 9), [Appliance.washer]);
      final r = d.runs.single;
      expect(r.startUtc.isBefore(w(12, 14).endUtc), isFalse);
    });

    test('hourly prices: dear in the window, cheapest in a free one', () {
      final hours = rankHours(_day(
          [for (var h = 0; h < 24; h++) h < 6 ? 50.0 : 100.0], '2026-12-01'));
      final avoid = withSpecialWindow(hours, w(0, 2));
      expect(avoid.take(2).every((h) => h.rank == PriceRank.expensive), isTrue);
      expect(avoid[2].rank, hours[2].rank);
      final free = withSpecialWindow(hours, w(13, 15, avoid: false));
      final lo = hours.map((h) => h.cost).reduce((a, b) => a < b ? a : b);
      expect(free[13].rank, PriceRank.cheap);
      expect(free[13].cost, lessThan(lo));
      // The exchange price itself stays.
      expect(free[13].mean, hours[13].mean);
      expect(withSpecialWindow(hours, null), same(hours));
    });

    test('Settings: today only, with the switch, stored and read back', () {
      withClock(Clock.fixed(placeDateUtc(2026, 12, 1, 10)), () {
        final s = _nl(
            contract: const Contract(
                kind: ContractKind.timeOfUse,
                blocks: [HourBlock(23 * 60, 7 * 60)]));
        s.specialWindow = w(17, 19);
        specialWindowEnabled = false;
        expect(s.specialToday, isNull);
        expect(s.specialOffered, isFalse);
        expect(s.tariffSchedule!.special, isNull);
        specialWindowEnabled = true;
        expect(s.specialToday, isNotNull);
        expect(s.specialOffered, isTrue);
        expect(s.tariffSchedule!.bandAt(DateTime(2026, 12, 1, 18)), Band.peak);
        final back = Settings.fromJson(s.toJson());
        expect(back.specialWindow?.fromMin, 17 * 60);
        // One price all day: the plan does not look at the price.
        expect(_nl().specialOffered, isFalse);
      });
      // The next day it is gone, and dropped on reading.
      withClock(Clock.fixed(placeDateUtc(2026, 12, 2, 10)), () {
        specialWindowEnabled = true;
        final s = _nl()..specialWindow = w(17, 19);
        expect(s.specialToday, isNull);
        expect(Settings.fromJson(s.toJson()).specialWindow, isNull);
      });
    });

    test('registered, so it travels in the backup', () {
      expect(settingsKeyInfo['specialWindow']?.group, ResetGroup.price);
      expect(settingsKeyInfo['priceChange']?.group, ResetGroup.price);
    });

    testWidgets('the menu item and the sheet store a window for today',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      specialWindowEnabled = true;
      final s = _nl(
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)]));
      // 10:00 in Amsterdam, whatever zone the suite runs in.
      await withClock(Clock.fixed(DateTime.utc(2026, 12, 1, 9)), () async {
        var picked = false;
        await t.pumpWidget(_app(Scaffold(
            body: Builder(
                builder: (context) => SkipMenu(
                    applianceId: 'wasmachine',
                    onPick: (_) {},
                    onSpecial: () async =>
                        picked = await pickSpecialWindow(context, s))))));
        await t.tap(find.text(S.andersMenu));
        await t.pumpAndSettle();
        expect(find.text(S.specialMenu), findsOneWidget);
        await t.tap(find.text(S.specialMenu));
        await t.pumpAndSettle();
        expect(find.text(S.specialUitleg), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('speciaal_niet')));
        await t.pumpAndSettle();
        // The two time pickers: the proposed times (11:00 and 13:00).
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        expect(picked, isTrue);
        expect(s.specialWindow?.avoid, isTrue);
        expect((s.specialWindow?.fromMin, s.specialWindow?.toMin),
            (11 * 60, 13 * 60));
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('no menu item without the callback', (t) async {
      await t.pumpWidget(_app(Scaffold(
          body: SkipMenu(applianceId: 'wasmachine', onPick: (_) {}))));
      await t.tap(find.text(S.andersMenu));
      await t.pumpAndSettle();
      expect(find.text(S.specialMenu), findsNothing);
    });
  });

  group('E8: a new price from a date', () {
    const own = OwnTariff(price: 0.25, export: 0.05, currency: 'EUR');
    final change = PriceChange(
        from: DateTime(2027, 1, 1), price: 0.30, export: 0.02, currency: 'EUR');

    test('the flag is on by default', () {
      expect(kPriceChange, isTrue);
    });

    test('JSON both ways; a broken change is none', () {
      final b = PriceChange.fromJson(change.toJson())!;
      expect(b.from, DateTime(2027, 1, 1));
      expect((b.price, b.export, b.currency, b.done), (0.30, 0.02, 'EUR', false));
      expect(PriceChange.fromJson({'from': '2027-01-01', 'currency': 'EUR'}),
          isNull);
      expect(
          PriceChange.fromJson(
              {'from': '1-1-2027', 'currency': 'EUR', 'price': 0.3}),
          isNull);
      expect(PriceChange.fromJson({'from': '2027-01-01', 'price': 0.3}),
          isNull);
    });

    test('before the day the old price, from it the new one', () {
      final s = _nl(own: own)..priceChange = change;
      expect(s.ownTariffOn(DateTime(2026, 12, 31))!.price, 0.25);
      expect(s.ownTariffOn(DateTime(2027, 1, 1))!.price, 0.30);
      expect(s.ownTariffOn(DateTime(2027, 1, 1))!.export, 0.02);
      // Another currency (a move): not used.
      final other = _nl(own: own)
        ..priceChange = PriceChange(
            from: DateTime(2027, 1, 1), price: 9, currency: 'GBP');
      expect(other.ownTariffOn(DateTime(2027, 6, 1))!.price, 0.25);
    });

    test('the day comes: the tariff takes the new price, the old one stays '
        'for the days before', () {
      final s = _nl(own: own)..priceChange = change;
      s.applyPriceChange(DateTime(2026, 12, 31));
      expect(s.ownTariff!.price, 0.25);
      s.applyPriceChange(DateTime(2027, 1, 1));
      expect(s.ownTariff!.price, 0.30);
      expect(s.ownTariff!.export, 0.02);
      expect(s.priceChange!.done, isTrue);
      expect(s.ownTariffOn(DateTime(2026, 12, 31))!.price, 0.25);
      expect(s.ownTariffOn(DateTime(2026, 12, 31))!.export, 0.05);
      expect(s.ownTariffOn(DateTime(2027, 3, 1))!.price, 0.30);
      // Once more: nothing changes.
      s.applyPriceChange(DateTime(2027, 2, 1));
      expect(s.ownTariff!.price, 0.30);
    });

    test('the money of 2026 keeps the old gap, 2027 counts the new one', () {
      withClock(Clock.fixed(placeDateUtc(2026, 12, 1, 12)), () {
        final s = _nl(own: own)..priceChange = change;
        // Dutch netting ends in 2027: compare the gaps of the tariff.
        expect(s.ownTariffOn(DateTime(2026, 12, 31, 12))!.gap,
            closeTo(0.20, 1e-9));
        expect(s.ownTariffOn(DateTime(2027, 12, 31, 12))!.gap,
            closeTo(0.28, 1e-9));
      });
    });

    test('Germany: the money of each year at the price that held then', () {
      withClock(Clock.fixed(placeDateUtc(2026, 12, 1, 12)), () {
        final s = Settings(
            country: Country.de,
            placeName: 'Frankfurt am Main',
            lat: 50.1,
            lon: 8.7,
            ownTariff: own)
          ..priceChange = change;
        // What earn_back.dart asks for a past year and for today.
        expect(s.savingsAt(DateTime(2026, 12, 31, 12)).gap!.low,
            closeTo(0.20, 1e-9));
        expect(s.savingsAt(DateTime(2027, 12, 31, 12)).gap!.low,
            closeTo(0.28, 1e-9));
        expect(s.savings.gap!.low, closeTo(0.20, 1e-9));
      });
    });

    test('read on or after the day: the change is applied', () {
      final stored = (_nl(own: own)..priceChange = change).toJson();
      // 23:00 in Amsterdam, whatever zone the suite runs in.
      withClock(Clock.fixed(DateTime.utc(2026, 12, 31, 22)), () {
        expect(Settings.fromJson(stored).ownTariff!.price, 0.25);
      });
      withClock(Clock.fixed(placeDateUtc(2027, 1, 1, 8)), () {
        final s = Settings.fromJson(stored);
        expect(s.ownTariff!.price, 0.30);
        expect(s.priceChange!.done, isTrue);
        expect(s.priceChange!.price, 0.25);
        // And back to a file and in again: the same.
        final again = Settings.fromJson(s.toJson());
        expect(again.ownTariff!.price, 0.30);
        expect(again.ownTariffOn(DateTime(2026, 6, 1))!.price, 0.25);
      });
    });

    test('the coming 1 January is the first day offered', () {
      final s = _nl(own: own);
      expect(s.likelyPriceChangeDay(DateTime(2026, 11, 27)),
          DateTime(2027, 1, 1));
      expect(s.likelyPriceChangeDay(DateTime(2027, 3, 1)),
          DateTime(2028, 1, 1));
    });

    testWidgets('Settings: the button under the price; "Wissen" takes the '
        'planned price along', (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          ownTariff: own)
        ..priceChange = change;
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('prijs_vanaf_gepland')), findsOneWidget);
        priceChangeEnabled = false;
        await t.pumpWidget(_app(SettingsScreen(
            key: const ValueKey('again'), settings: s, openTariff: true)));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('prijs_vanaf')), findsNothing);
        await t.ensureVisible(find.text(S.prijzenWissen));
        await t.tap(find.text(S.prijzenWissen));
        await t.pumpAndSettle();
        expect(s.ownTariff, isNull);
        expect(s.priceChange, isNull);
        // Fixer 20 (r47): "Ongedaan maken" brings both back.
        await t.tap(find.text(S.ongedaanMaken));
        await t.pumpAndSettle();
        expect(s.ownTariff, own);
        expect(s.priceChange, change);
        expect(t.takeException(), isNull);
      });
    });

    // Fixer 99 (r261): a day/night contract with band prices counts the
    // cheap band's price, not this one: no new one to plan here; a change
    // planned before stays, to take away.
    testWidgets('day/night with band prices: no button, a planned one stays',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      const bands = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          prices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        final s = _nl(own: own, contract: bands);
        expect(s.otherwiseBandPrice, 0.20);
        await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('prijs_vanaf_knop')), findsNothing);
        final planned = _nl(own: own, contract: bands)..priceChange = change;
        await t.pumpWidget(_app(SettingsScreen(
            key: const ValueKey('again'),
            settings: planned,
            openTariff: true)));
        await t.pumpAndSettle();
        expect(
            find.byKey(const ValueKey('prijs_vanaf_gepland')), findsOneWidget);
        // Without band prices: the button, as before.
        await t.pumpWidget(_app(SettingsScreen(
            key: const ValueKey('third'),
            settings: _nl(own: own),
            openTariff: true)));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('prijs_vanaf_knop')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('the row: plan a price, see it, take it away', (t) async {
      PriceChange? got;
      var calls = 0;
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await t.pumpWidget(_app(Scaffold(
            body: StatefulBuilder(
                builder: (context, setState) => PriceChangeRow(
                    settings: _nl(own: own),
                    own: own,
                    pending: got,
                    onChanged: (c) => setState(() {
                          got = c;
                          calls++;
                        }))))));
        await t.tap(find.byKey(const ValueKey('prijs_vanaf_knop')));
        await t.pumpAndSettle();
        expect(find.text(S.prijsVanafUitleg), findsOneWidget);
        expect(find.text(S.datumMetJaar(DateTime(2027, 1, 1))), findsOneWidget);
        // Nothing filled in: nothing to save.
        final save = find.byKey(const ValueKey('prijs_vanaf_opslaan'));
        expect(t.widget<FilledButton>(save).onPressed, isNull);
        await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '0,30');
        await t.pumpAndSettle();
        // Review 3-5: an export amount that is not used (in cents, above
        // the price) keeps "Opslaan" off; the field says why.
        await t.enterText(find.byKey(const ValueKey('tarief_terug')), '7');
        await t.pumpAndSettle();
        expect(t.widget<FilledButton>(save).onPressed, isNull);
        await t.enterText(find.byKey(const ValueKey('tarief_terug')), '');
        await t.pumpAndSettle();
        await t.tap(save);
        await t.pumpAndSettle();
        expect(got?.price, 0.30);
        expect(got?.from, DateTime(2027, 1, 1));
        expect(find.byKey(const ValueKey('prijs_vanaf_gepland')), findsOneWidget);
        expect(find.textContaining(S.datumMetJaar(DateTime(2027, 1, 1))),
            findsOneWidget);
        await t.tap(find.byKey(const ValueKey('prijs_vanaf_weg')));
        await t.pumpAndSettle();
        expect(got, isNull);
        expect(calls, 2);
        expect(t.takeException(), isNull);
      });
    });

    // Fixer 21 (reviews r48, r51, r52).
    Settings frankfurt() => Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        ownTariff: own)
      ..priceChange = change;

    Future<void> openSettings(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
    }

    testWidgets('"Weghalen" can be undone', (t) async {
      final s = frankfurt();
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await openSettings(t, s);
        final weg = find.byKey(const ValueKey('prijs_vanaf_weg'));
        await t.ensureVisible(weg);
        await t.tap(weg);
        await t.pumpAndSettle();
        expect(s.priceChange, isNull);
        expect(find.text(S.gewijzigd(S.prijsVanafKnop)), findsOneWidget);
        await t.tap(find.text(S.ongedaanMaken));
        await t.pumpAndSettle();
        expect(s.priceChange?.price, 0.30);
        expect(find.byKey(const ValueKey('prijs_vanaf_gepland')),
            findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('every field emptied by hand: the planned price goes too',
        (t) async {
      final s = frankfurt();
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await openSettings(t, s);
        await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '');
        await t.pumpAndSettle();
        expect(s.priceChange, isNotNull);
        await t.enterText(find.byKey(const ValueKey('tarief_terug')), '');
        await t.pumpAndSettle();
        expect(s.ownTariff, isNull);
        expect(s.priceChange, isNull);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('with the own result, no country estimate under it',
        (t) async {
      final prefix = S.tariefSchatting('\u0000').split('\u0000').first;
      final estimate = find.byWidgetPredicate(
          (w) => w is Text && (w.data?.startsWith(prefix) ?? false));
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await openSettings(t, frankfurt());
        expect(find.byKey(const ValueKey('tarief_resultaat')), findsOneWidget);
        expect(estimate, findsNothing);
        await openSettings(
            t,
            Settings(
                country: Country.de,
                placeName: 'Frankfurt am Main',
                lat: 50.1,
                lon: 8.7));
        expect(find.byKey(const ValueKey('tarief_resultaat')), findsNothing);
        expect(estimate, findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('the sheet\'s buttons fit at large text', (t) async {
      t.view.physicalSize = const Size(320 * 3, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.de);
      addTearDown(() => useLanguage(AppLanguage.nl));
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 27, 10)), () async {
        await t.pumpWidget(_app(MediaQuery(
            data: const MediaQueryData(
                size: Size(320, 800), textScaler: TextScaler.linear(2)),
            child: Scaffold(
                body: PriceChangeRow(
                    settings: _nl(own: own),
                    own: own,
                    pending: null,
                    onChanged: (_) {})))));
        await t.tap(find.byKey(const ValueKey('prijs_vanaf_knop')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final save = find.byKey(const ValueKey('prijs_vanaf_opslaan'));
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        expect(t.getRect(save).right, lessThanOrEqualTo(320));
      });
    });
  });
}
