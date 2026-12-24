// Savings in every country (1 November 2026): a currency for every country
// (CLDR), the own tariff in Settings and the setup, and one source for the
// gap that every amount uses (data/savings.dart).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/world_countries.dart';
import 'package:sunmoment/data/world_currencies.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart' show CountryPicker, codeOf;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show tariffFromFields;
import 'package:sunmoment/ui/today.dart';

import 'helpers_land.dart';

const _eur = OwnTariff(price: 0.35, export: 0.08, currency: 'EUR');

Settings _de({OwnTariff? own}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: own);

/// Sarajevo: a world country without a researched amount, in the same
/// time as Amsterdam.
Settings _rs({OwnTariff? own}) => Settings(
    country: Country.world,
    placeName: 'Sarajevo',
    lat: 43.9,
    lon: 18.4,
    placeCc: 'BA',
    placeTz: 'Europe/Sarajevo',
    ownTariff: own);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
      locale: Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

Future<void> _today(WidgetTester t, Settings s, SunLog log, DateTime day,
    {Map<String, Object> prefs = const {}}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(prefs);
  await t.runAsync(log.save);
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day)),
  )));
  await _settle(t);
}

Future<T> _at<T>(DateTime day, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('currency for every country', () {
    test('every listed country has one (CLDR), but Antarctica', () {
      final codes = {
        ...worldCountryNames.keys,
        for (final c in Country.values)
          if (c != Country.world) codeOf(c),
      };
      for (final cc in codes) {
        if (countriesWithoutCurrency.contains(cc)) continue;
        expect(worldCurrencies[cc], matches(RegExp(r'^[A-Z]{3}$')),
            reason: cc);
      }
      expect(countriesWithoutCurrency, {'AQ'});
      // The territories added on 1 November too.
      for (final cc in ['AI', 'BL', 'GG', 'JE', 'MC', 'PN', 'SH', 'WF']) {
        expect(worldCurrencies[cc], isNotNull, reason: cc);
      }
      expect(worldCurrencies['JP'], 'JPY');
      expect(worldCurrencies['US'], 'USD');
      expect(worldCurrencies['MC'], 'EUR');
    });

    test('the detailed countries and the amounts agree with it', () {
      for (final c in Country.values) {
        if (c == Country.world) continue;
        expect(currencyFor(c, null), worldCurrencies[codeOf(c)],
            reason: c.name);
      }
      worldSavingsGaps.forEach((cc, g) {
        expect(g.currency, worldCurrencies[cc], reason: cc);
      });
    });

    test('decimals: JPY, IDR and HUF without, KWD three', () {
      expect(currencyDecimals('JPY'), 0);
      expect(currencyDecimals('IDR'), 0);
      expect(currencyDecimals('HUF'), 0);
      expect(currencyDecimals('KWD'), 3);
      expect(currencyDecimals('EUR'), 2);
      expect(currencySymbols['EUR'], '€');
    });
  });

  group('typing an amount per kWh', () {
    test('comma or point, no cents typed as euros', () {
      expect(parsePerKwh('0,35', 'EUR'), 0.35);
      expect(parsePerKwh(' 0.35 ', 'EUR'), 0.35);
      expect(parsePerKwh(',3', 'EUR'), 0.3);
      expect(parsePerKwh('0', 'EUR'), isNull);
      expect(parsePerKwh('0', 'EUR', zeroOk: true), 0);
      // 35 cents typed as 35 euros per kWh: no believable price.
      expect(parsePerKwh('35', 'EUR'), isNull);
      expect(parsePerKwh('-1', 'EUR'), isNull);
      expect(parsePerKwh('abc', 'EUR'), isNull);
      expect(parsePerKwh('', 'EUR'), isNull);
    });

    test('what the field shows, typed along: symbol, code, kWh', () {
      expect(parsePerKwh('€0,25', 'EUR'), 0.25);
      expect(parsePerKwh('0,25 €/kWh', 'EUR'), 0.25);
      expect(parsePerKwh('EUR 0.25', 'EUR'), 0.25);
      expect(parsePerKwh('£0.25', 'GBP'), 0.25);
      expect(parsePerKwh('2,5 kr', 'SEK'), 2.5);
      expect(parsePerKwh('¥31', 'JPY'), 31);
      expect(parsePerKwh('31円', 'JPY'), 31);
      // A Japanese or Arabic keyboard.
      expect(parsePerKwh('３１', 'JPY'), 31);
      expect(parsePerKwh('٠٫٢٥', 'EUR'), 0.25);
    });

    test('cents: with the word they count, without it a question', () {
      expect(parsePerKwh('25 ct', 'EUR'), 0.25);
      expect(parsePerKwh('25p', 'GBP'), 0.25);
      expect(parsePerKwh('31 cent', 'EUR'), 0.31);
      // Without decimals there are no cents.
      expect(parsePerKwh('31p', 'JPY'), isNull);
      // "25" for 0.25: too much for 1 kWh, so the field asks.
      expect(parsePerKwh('25', 'EUR'), isNull);
      expect(perKwhFromCents('25', 'EUR'), 0.25);
      expect(perKwhFromCents('250', 'SEK'), 2.5);
      expect(perKwhFromCents('0,25', 'EUR'), isNull);
      expect(perKwhFromCents('5000', 'JPY'), isNull);
      expect(perKwhFromCents('99999', 'EUR'), isNull);
      // Export in cents next to a price in euros.
      expect(exportTooHigh(0.30, 7), isTrue);
      expect(exportTooHigh(0.30, 0.40), isFalse);
      expect(exportTooHigh(null, 7), isFalse);
      // A pence rate with no price: '4.1' is no £4.10 per kWh.
      expect(exportTooHigh(null, 4.1, iso: 'GBP'), isTrue);
      expect(exportTooHigh(null, 0.15, iso: 'GBP'), isFalse);
      final t = tariffFromFields('0,30', '7', 'EUR');
      expect((t!.price, t.export), (0.30, null));
    });

    test('a currency without decimals groups thousands', () {
      expect(parsePerKwh('2.000', 'VND'), 2000);
      expect(parsePerKwh('1.500', 'IDR'), 1500);
      expect(parsePerKwh('31', 'JPY'), 31);
      expect(parsePerKwh('31,5', 'JPY'), 31.5);
    });
  });

  group('one source for the gap', () {
    final now = DateTime(2026, 11, 3);

    test('own tariff before the country, the country before nothing', () {
      final own = chooseSavings(Country.de, null, own: _eur, now: now);
      expect(own.own, isTrue);
      expect(own.gap!.low, closeTo(0.27, 1e-9));
      expect(own.gap!.currency, 'EUR');

      final country = chooseSavings(Country.de, null, now: now);
      expect(country.own, isFalse);
      expect(country.gap!.low, 0.20);

      // Research of 29 November 2026: Serbia nets now; Kazakhstan has no
      // rule.
      final none = chooseSavings(Country.world, 'KZ', now: now);
      expect(none.gap, isNull);
      expect(none.invite, isTrue);
    });

    test('an own tariff in another currency does not count', () {
      final c = chooseSavings(Country.world, 'KZ', own: _eur, now: now);
      expect(c.invite, isTrue);
    });

    test('half a tariff is no tariff', () {
      const half = OwnTariff(price: 0.35, currency: 'EUR');
      expect(chooseSavings(Country.de, null, own: half, now: now).own,
          isFalse);
    });

    test('net metering: no money, until its end year', () {
      const nets = OwnTariff(
          price: 0.35, export: 0.08, netMetering: true, currency: 'EUR');
      final c = chooseSavings(Country.de, null, own: nets, now: now);
      expect(c.gap, isNull);
      expect(c.none, NoMoney.netting);
      expect(c.invite, isFalse);

      const ends = OwnTariff(
          price: 0.35,
          export: 0.08,
          netMetering: true,
          nettingEndsYear: 2028,
          currency: 'EUR');
      // "Tot en met 2028": the money counts from 2029.
      final later = chooseSavings(Country.de, null, own: ends, now: now);
      expect(later.gap!.fromYear, 2029);
      final last =
          chooseSavings(Country.de, null, own: ends, now: DateTime(2028, 12, 31));
      expect(last.gap!.fromYear, 2029);
      final after =
          chooseSavings(Country.de, null, own: ends, now: DateTime(2029, 1, 2));
      expect(after.gap!.fromYear, isNull);
      expect(after.own, isTrue);
    });

    test('an own netting answer counts only where it is asked', () {
      const nets = OwnTariff(
          price: 0.35,
          export: 0.08,
          netMetering: true,
          nettingEndsYear: 2030,
          currency: 'EUR');
      // The Netherlands: its own end (2027) holds, not the answer.
      expect(chooseSavings(Country.nl, null, own: nets, now: now).gap!.fromYear,
          2027);
      // Italy asks its old scheme instead: answered no, so money now.
      final it = chooseSavings(Country.world, 'IT', own: nets, now: now);
      expect(it.gap!.low, closeTo(0.27, 1e-9));
      expect(it.gap!.fromYear, isNull);
      expect(asksOwnNetting(Country.world, 'IT', null), isFalse);
      expect(asksOwnNetting(Country.de, null, null), isTrue);
    });

    test('the old scheme of the country nets, own tariff or not', () {
      const it = OwnTariff(price: 0.40, export: 0.10, currency: 'EUR');
      final c = chooseSavings(Country.world, 'IT',
          own: it, legacyNetting: true, now: now);
      expect(c.none, NoMoney.netting);
    });

    test('the Dutch end of netting holds for an own tariff too', () {
      final c = chooseSavings(Country.nl, null, own: _eur, now: now);
      expect(c.gap!.fromYear, 2027);
      final y2027 =
          chooseSavings(Country.nl, null, own: _eur, now: DateTime(2027, 1, 2));
      expect(y2027.gap!.fromYear, isNull);
    });

    test('export pays as much: no gain, no money', () {
      const same = OwnTariff(price: 0.10, export: 0.10, currency: 'EUR');
      final c = chooseSavings(Country.de, null, own: same, now: now);
      expect(c.none, NoMoney.noGain);
      expect(c.invite, isFalse);
    });

    test('Settings.savings is the same answer', () {
      expect(_de(own: _eur).savings.own, isTrue);
      expect(_de().savings.own, isFalse);
      expect(_rs().savings.invite, isTrue);
      expect(_de(own: _eur).savingsGap!.low, closeTo(0.27, 1e-9));
    });
  });

  group('settings', () {
    test('round trip, and older settings have no own tariff', () {
      final s = _de(
          own: const OwnTariff(
              price: 0.35,
              export: 0,
              netMetering: true,
              nettingEndsYear: 2030,
              currency: 'EUR'));
      final back = Settings.fromJson(s.toJson());
      final t = back.ownTariff!;
      expect((t.price, t.export, t.netMetering, t.nettingEndsYear, t.currency),
          (0.35, 0.0, true, 2030, 'EUR'));

      final old = _de().toJson();
      expect(old.containsKey('ownTariff'), isFalse);
      expect(Settings.fromJson(old).ownTariff, isNull);
      // Broken or empty: simply none.
      for (final bad in [
        'x',
        <String, Object>{},
        {'price': 0.3},
        {'currency': 'EUR'},
        {'price': -1, 'currency': 'EUR'},
      ]) {
        expect(
            Settings.fromJson({...old, 'ownTariff': bad}).ownTariff, isNull,
            reason: '$bad');
      }
    });
  });

  group('formatting per currency', () {
    test('yen without decimals, euro with cents, dinar with three', () {
      // P060-5: English groups four digits too.
      final s = Strings.of(AppLanguage.en);
      expect(s.moneyEstimate('JPY', 1234.6, digits: 2), 'JPY 1,235');
      expect(s.moneyEstimate('IDR', 1500.4, digits: 2), 'IDR 1,500');
      expect(s.gapText(const SavingsGap(0.27, 0.27, 'EUR')), '€0.27');
      expect(s.gapText(const SavingsGap(0.012, 0.025, 'KWD')),
          'KWD 0.012⁠–⁠0.025');
      expect(Strings.of(AppLanguage.ja).moneyEstimate('JPY', 12.4, digits: 2),
          '12円');
    });

    test('an amount back in its field', () {
      final nl = Strings.of(AppLanguage.nl);
      expect(nl.perKwhInput(0.35, 'EUR'), '0,35');
      expect(nl.perKwhInput(0.3, 'EUR'), '0,30');
      expect(nl.perKwhInput(0.2534, 'EUR'), '0,2534');
      expect(nl.perKwhInput(31, 'JPY'), '31');
      expect(nl.perKwhInput(0, 'EUR'), '0');
    });

    test('the new texts in every language use what they are given', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.tariefSchatting('QQa'), contains('QQa'), reason: l.name);
        expect(s.maandBespaard('QQa'), contains('QQa'), reason: l.name);
        expect(s.eigenTarief('QQa'), allOf(contains('QQa'), contains(s.metJouwTarief)),
            reason: l.name);
        for (final t in [
          s.tariefTitel, s.tariefPrijsKort, s.tariefPrijsVraag,
          s.tariefTerugKort, s.tariefTerugVraag, s.tariefSaldeerVraag,
          s.tariefSaldeerUitleg, s.tariefSaldeerTot, s.tariefWeetNiet,
          s.tariefFout, s.tariefUitnodiging, s.tariefInvullen,
          s.metJouwTarief, s.tariefSaldeert,
          s.tariefGeenVerschil, s.tariefWissen,
        ]) {
          expect(t.trim(), isNotEmpty, reason: l.name);
        }
        if (l != AppLanguage.nl) {
          expect(s.tariefUitnodiging,
              isNot(Strings.of(AppLanguage.nl).tariefUitnodiging),
              reason: l.name);
        }
      }
    });
  });

  group('screens', () {
    // r5-b (review 5, §5.6): the welcome has no money card, so no tariff
    // fields either; the own tariff is asked on Today and in Settings.
    testWidgets('setup: no tariff fields on the welcome',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.en);
      addTearDown(() => useLanguage(AppLanguage.nl));
      Settings? done;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
      await pickCountry(t, 'Serbia');
      expect(find.byKey(const ValueKey('tarief_prijs')), findsNothing);
      expect(find.textContaining('per year'), findsNothing);
      expect(done, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('setup: skipping the fields is fine', (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.en);
      addTearDown(() => useLanguage(AppLanguage.nl));
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await pickCountry(t, 'Serbia');
      final next = t.widget<FilledButton>(find.ancestor(
          of: find.text('Next'), matching: find.byType(FilledButton)));
      expect(next.onPressed, isNotNull);
    });

    final nov3 = DateTime(2026, 11, 3);
    // October: 20 runs of the washing machine and the dishwasher.
    final october = [
      for (var d = 1; d <= 20; d++)
        ('2026-10-${d.toString().padLeft(2, '0')}|'
            '${d.isEven ? 'wasmachine' : 'vaatwasser'}'),
    ];

    testWidgets('week and month card: "met jouw tarief"', (t) async {
      await _at(nov3, () async {
        // r5-g (review 5, §5.1): in the first days of a month the month
        // card stands in the week card's place; closed, the week card.
        await _today(t, _de(own: _eur), SunLog(october, null, 50.0), nov3);
        expect(find.textContaining('Dat scheelde je ongeveer\u00A0€'), findsOneWidget);
        expect(find.textContaining('(met jouw tarief)'), findsOneWidget);
        await _today(t, _de(own: _eur), SunLog(october, null, 50.0), nov3,
            prefs: {'month_card_closed_v1': '2026-10'});
        // 50 kWh since the start × €0.27 (0.35 − 0.08, a hair under).
        expect(find.text('Sinds je begon bespaard: ongeveer\u00A0€\u00A013 (met jouw tarief)'),
            findsOneWidget);
      });
    });

    testWidgets('the country range: no "met jouw tarief"', (t) async {
      await _at(nov3, () async {
        await _today(t, _de(), SunLog(october, null, 50.0), nov3,
            prefs: {'month_card_closed_v1': '2026-10'});
        expect(find.text('Sinds je begon bespaard: ongeveer\u00A0€\u00A010'), findsOneWidget);
        expect(find.textContaining(S.metJouwTarief), findsNothing);
      });
    });

    testWidgets('net metering: no money, no invitation', (t) async {
      await _at(nov3, () async {
        await _today(
            t,
            _de(
                own: const OwnTariff(
                    price: 0.35,
                    export: 0.08,
                    netMetering: true,
                    currency: 'EUR')),
            SunLog(october, null, 50.0),
            nov3);
        expect(find.textContaining('€'), findsNothing);
        expect(find.text(S.tariefUitnodiging), findsNothing);
      });
    });

    testWidgets('no amount known: the invitation opens the fields',
        (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(nov3, () async {
        await _today(t, _rs(), SunLog(october, null, 50.0), nov3);
        expect(find.text(S.tariefUitnodiging), findsOneWidget);
        expect(find.textContaining('RSD'), findsNothing);
        await t.tap(find.byKey(const ValueKey('tarief_invullen')));
        await _settle(t);
        await t.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('tarief_prijs')), findsOneWidget);
      });
    });

    testWidgets('settings: entered, shown as hint first, saved, cleared',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = _de();
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      // The country's range as a hint, nothing stored yet.
      expect(find.text(S.tariefSchatting('€\u00A00,20⁠–⁠0,30')),
          findsOneWidget);
      expect(s.ownTariff, isNull);

      await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '0,35');
      await t.enterText(find.byKey(const ValueKey('tarief_terug')), '0.08');
      await t.pumpAndSettle();
      expect(s.ownTariff!.price, 0.35);
      expect(s.ownTariff!.export, 0.08);
      expect(s.savings.own, isTrue);
      // In the summary of "Stroom en prijs", after the contract.
      expect(find.textContaining(S.tariefKortKaal('€\u00A00,35', '€\u00A00,08')),
          findsOneWidget);

      // A wrong amount: an error, and it is not used.
      await t.enterText(find.byKey(const ValueKey('tarief_prijs')), 'x');
      await t.pumpAndSettle();
      expect(find.text(S.tariefFout), findsOneWidget);
      expect(s.ownTariff!.price, isNull);
      // Cents for euros: the field asks what was meant.
      await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '35');
      await t.pumpAndSettle();
      expect(find.text(S.tariefBedoelJe(S.perKwhInput(0.35, 'EUR'))), findsOneWidget);
      expect(s.ownTariff!.price, isNull);

      await t.tap(find.byKey(const ValueKey('tarief_saldeer')));
      await t.pumpAndSettle();
      expect(s.ownTariff!.netMetering, isTrue);
      expect(s.savings.none, NoMoney.netting);

      await t.ensureVisible(find.text(S.prijzenWissen));
      await t.tap(find.text(S.prijzenWissen));
      await t.pumpAndSettle();
      expect(s.ownTariff, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('settings: another country, also with the euro, clears it',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      // Already at the spot of Austria's first town: no weekly message to
      // take away (no notifications in a test).
      final at = Country.at.defaultPlace;
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: at.lat,
          lon: at.lon,
          ownTariff: _eur);
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      expect(s.savings.own, isTrue);
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first.
      // update 4 (u4settings, a50 #33): with panels a change of
      // country asks "Ook een ander dak?", as a new town does.
      await t.tap(find.byKey(const ValueKey('zelfde_panelen')));
      await t.pumpAndSettle();
      expect(s.country, Country.at);
      expect(s.ownTariff, isNull);
      expect(s.savings.own, isFalse);
      expect(t.takeException(), isNull);
    });

    testWidgets('settings: a netting end year that has passed stays shown',
        (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = _de(
          own: const OwnTariff(
              price: 0.35,
              export: 0.08,
              netMetering: true,
              nettingEndsYear: 2020,
              currency: 'EUR'));
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      final menu = t.widget<DropdownMenu<int?>>(
          find.byKey(const ValueKey('tarief_saldeer_tot')));
      expect(menu.initialSelection, 2020);
      expect([for (final e in menu.dropdownMenuEntries) e.value],
          contains(2020));
      // Netting is over: the money counts.
      expect(s.savings.own, isTrue);
      expect(s.savings.gap!.fromYear, isNull);
      expect(t.takeException(), isNull);
    });
  });
}
