// The short start (product decisions of 7 November 2026,
// internal notes §6): 3–4 questions with language and
// country as one line, the other questions once on Today, one price per
// kWh in Settings, off-grid as a direct answer, the missing cheap hours
// with panels too, the legal texts of review 2, the weather on iOS and
// the 12-hour clock.
import 'dart:convert';

import 'helpers_settings.dart';
import 'helpers_box.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show assumptionChipsEnabled;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/clock_format.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show resetGroupPath;
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart' show carAssumption, timersAnsweredDay, timersAnsweredDayKey;


Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

Settings _utrecht(
        {bool panels = true, Contract? contract, Set<String>? asks}) =>
    Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        contract: contract,
        timerMaxAheadHours: 24,
        timersConfirmed: true,
        openAsks: asks);

Future<void> _today(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day),
        cloudFactorPerDay: const [1.0, 1.0, 1.0]),
  )));
  await _settle(t);
}

/// The setup in Utrecht for [answer] ('ja', 'nee', 'offgrid'): the step
/// count seen on the first screen, and the settings it ends with.
Future<(int, Settings)> _setup(WidgetTester t, String answer) async {
  t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  Settings? done;
  await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
  await t.pumpAndSettle();
  // Kernflow B3: off-grid behind "Iets anders?".
  if (answer == 'offgrid') {
    await t.tap(find.byKey(const ValueKey('iets_anders')));
    await t.pumpAndSettle();
  }
  await t.tap(find.byKey(ValueKey('panelen_$answer')));
  await t.pumpAndSettle();
  var steps = 0;
  for (var n = 2; n <= 6; n++) {
    if (find.bySemanticsLabel(S.stapVan(1, n)).evaluate().isNotEmpty) {
      steps = n;
    }
  }
  await t.tap(find.text(S.verder));
  await t.pumpAndSettle();
  await t.tap(find.byType(TextField).first);
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).first, 'Utrecht');
  await t.pumpAndSettle();
  await t.tap(find.text('Utrecht').last);
  await t.pumpAndSettle();
  while (find.text(S.verder).evaluate().isNotEmpty) {
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
  }
  // The last step: no appliances and no notification switch.
  expect(find.text(S.stap3Titel), findsNothing);
  expect(find.text(S.apparatenVraag), findsNothing);
  expect(find.text(S.meldingKnop), findsNothing);
  // P001-6 (30 Nov 2026): "Klaar" when there is no plan to show.
  await t.tap(find.text(find.text(S.zonderMelding).evaluate().isNotEmpty
      ? S.zonderMelding
      : S.klaar));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  return (steps, done!);
}

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
  });

  group('the start: 3–4 questions', () {
    testWidgets('language and country as one line, open with "Wijzig"',
        (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 3000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      expect(find.textContaining('Nederland · Nederlands'), findsOneWidget);
      expect(find.text(S.taalMeertalig), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('taal_land_wijzig')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('taal_land_wijzig')));
      await t.pumpAndSettle();
      expect(find.text(S.taalMeertalig), findsOneWidget);
      expect(find.byKey(const ValueKey('taal_land_regel')), findsNothing);
      // The first screen's own question stays.
      expect(find.text(S.panelenVraag), findsOneWidget);
    });

    // Kernflow B3: with panels two steps (the contract only without).
    testWidgets('panels: 2 steps, defaults, the open questions for Today',
        (t) async {
      final (steps, s) = await _setup(t, 'ja');
      expect(steps, 2);
      expect(s.contract, isNull);
      expect(s.hasPanels, isTrue);
      expect(s.applianceIds, {'wasmachine', 'vaatwasser'});
      expect(s.someoneHome, isTrue);
      expect(s.timersConfirmed, isFalse);
      expect(s.morningNotification, isFalse);
      expect(s.eveningNotification, isFalse);
      expect(s.openAsks, {
        Settings.askAppliances,
        Settings.askHome,
        Settings.askNotify,
        // R3-I: review 6, §6 (R3-B): the battery question on Today.
        Settings.askBattery,
        // c5pkg2 (concurrentie p2-A): the car and the boilers, from day 8.
        Settings.askBigUsers,
        // advies N7 (kAssumptionChips): the panels' assumptions as chips.
        if (assumptionChipsEnabled) Settings.askAssumptions,
      });
      // Kept through a save.
      expect(Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).openAsks,
          s.openAsks);
    });

    // v1first (kQuickFirstAdvice): the place and the contract on one
    // screen, as the place and the panels.
    testWidgets('no panels: 2 steps', (t) async {
      final (steps, s) = await _setup(t, 'nee');
      expect(steps, 2);
      expect(s.hasPanels, isFalse);
    });

    // Review 6, §2.10 (R3-D): the battery is a step of its own, where
    // others have the contract; the welcome step stays without a form.
    testWidgets('off-grid: 3 steps (the battery as the last)', (t) async {
      final (steps, s) = await _setup(t, 'offgrid');
      expect(steps, 3);
      expect(s.offGrid, isNotNull);
      expect(s.contract, isNull);
    });

    test('older settings have no open questions', () {
      final old = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson()
        ..remove('openAsks');
      expect(Settings.fromJson(old).openAsks, isEmpty);
      expect(old.containsKey('openAsks'), isFalse);
    });
  });

  group('Today asks, once, one at a time', () {
    testWidgets('appliances, timers, someone home, notifications',
        (t) async {
      addTearDown(() => timersAnsweredDay = null);
      final s = _utrecht(asks: {
        Settings.askAppliances,
        Settings.askHome,
        Settings.askNotify,
      })
        ..timersConfirmed = false
        ..morningNotification = false;
      // The whole test on the fixed clock: a tap re-plans with it.
      await _at(9, 0, () async {
        await _today(t, s);
        // The plan is there right away, with the defaults.
        expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
        // Review 6, §1.8 (R6-D1): the appliances and the timers on one
        // card, nothing chosen beforehand, one button.
        expect(find.byKey(const ValueKey('vraag_apparaten')), findsNothing);
        expect(find.byKey(const ValueKey('vraag_timers')), findsOneWidget);
        expect(find.text(S.vraagApparatenTimer), findsOneWidget);
        expect(find.text(S.timerVraag), findsOneWidget);
        // The dryer too, with its own timer.
        await t.tap(find.text(S.applianceName('wasdroger')));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('timer_wasmachine_readyIn')));
        // Core batch (P055-0): the dishwasher has its own question.
        await t.ensureVisible(
            find.byKey(const ValueKey('timer_vaatwasser_readyIn')));
        await t.tap(find.byKey(const ValueKey('timer_vaatwasser_readyIn')));
        await t.ensureVisible(
            find.byKey(const ValueKey('timer_wasdroger_none')));
        await t.tap(find.byKey(const ValueKey('timer_wasdroger_none')));
        await _settle(t);
        expect(s.applianceIds, isNot(contains('wasdroger')));
        await t.tap(find.text(S.toonMijnPlan));
        await _settle(t);
        expect(s.applianceIds, contains('wasdroger'));
        expect(s.openAsks, isNot(contains(Settings.askAppliances)));
        expect(find.byKey(const ValueKey('vraag_timers')), findsNothing);
        expect(s.timersConfirmed, isTrue);
        // a25fix5 (today-3): one question card a day; on the day of the
        // timer answer no other question follows it.
        expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
        // The next day: who is home; the cross keeps the default.
        timersAnsweredDay = null;
        await t.runAsync(
            () => SharedPreferencesAsync().remove(timersAnsweredDayKey));
        await t.runAsync(boxNextDay);
        await _today(t, s);
        expect(find.byKey(const ValueKey('vraag_thuis')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('vraag_thuis_sluiten')));
        await _settle(t);
        expect(s.someoneHome, isTrue);
        expect(s.openAsks, isNot(contains(Settings.askHome)));
        // Kernflow A4 (§3.2, §5): never two questions on one day. The
        // box stays empty until tomorrow.
        expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
        await t.runAsync(boxNextDay);
        await _today(t, s);
        // Then the notifications, with the permission behind "Zet aan".
        expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
        expect(find.text(S.meldingKnop), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
        await _settle(t);
        expect(s.morningNotification, isTrue);
        expect(s.openAsks, isEmpty);
        expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('away during the day: the evening message comes along',
        (t) async {
      final s = _utrecht(asks: {Settings.askHome, Settings.askNotify});
      // The whole test on the fixed clock: a tap re-plans with it.
      await _at(9, 0, () async {
        await _today(t, s);
        await t.tap(find.text(S.nee).first);
        await _settle(t);
        expect(s.someoneHome, isFalse);
        expect(s.homecomingHour, 17);
        expect(find.text(S.brandveilig), findsWidgets);
        await t.tap(find.text(S.opslaan));
        await _settle(t);
        // Kernflow A4: the next question comes the next day.
        expect(find.byKey(const ValueKey('melding_aanzetten')), findsNothing);
        await t.runAsync(boxNextDay);
        await _today(t, s);
        // "Avond" is chosen beforehand when nobody is home (review 4,
        // nr. 9).
        await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
        await _settle(t);
        expect(s.morningNotification, isFalse);
        expect(s.eveningNotification, isTrue);
      });
    });

    testWidgets('one price without panels: only the appliances', (t) async {
      final s = _utrecht(
          panels: false,
          contract: const Contract(kind: ContractKind.single),
          asks: {
            Settings.askAppliances,
            Settings.askHome,
            Settings.askNotify,
          });
      await _at(9, 0, () => _today(t, s));
      expect(find.byKey(const ValueKey('vraag_apparaten')), findsOneWidget);
      expect(find.text(S.apparatenVraag), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vraag_apparaten_sluiten')));
      await _settle(t);
      expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
      expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
      expect(find.text(S.eenPrijs), findsOneWidget);
    });

    // Owner (December 2026): ticking the car says what the app assumes
    // and where in Settings to change it.
    testWidgets('appliances card: the car says where to change it',
        (t) async {
      final s = _utrecht(
          panels: false,
          contract: const Contract(kind: ContractKind.single),
          asks: {Settings.askAppliances});
      await _at(9, 0, () => _today(t, s));
      final where = resetGroupPath('evPhases', settings: s)!;
      expect(find.text(S.autoAanname(s.evMaxAmps, where)), findsNothing);
      await t.tap(find.byKey(const ValueKey('vraag_auto')));
      await _settle(t);
      expect(where, startsWith(S.grpApparaten));
      expect(find.text(carAssumption(s)), findsOneWidget);
    });

    testWidgets('cheap hours without panels: the cheap-hours message',
        (t) async {
      final s = _utrecht(
          panels: false,
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          asks: {Settings.askNotify});
      await _at(9, 0, () => _today(t, s));
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
      expect(find.text(S.meldingGoedkoop), findsOneWidget);
      expect(find.text(S.meldingSub), findsNothing);
    });

    testWidgets('answered in Settings: not asked again', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht(asks: {Settings.askAppliances, Settings.askHome});
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep3');
      await t.pumpAndSettle();
      await t.tap(find.text(S.applianceName('wasdroger')));
      await t.pumpAndSettle();
      // "Iemand thuis" is in "Thuis en weg" (review 5, §7, r5-f).
      await t.ensureVisible(find.byKey(const ValueKey('groep_thuis')));
      await t.pumpAndSettle();
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      final no = find.descendant(
          of: find.byKey(const ValueKey('groep_thuis')),
          matching: find.text(S.nee));
      await t.ensureVisible(no.first);
      await t.pumpAndSettle();
      await t.tap(no.first);
      await t.pumpAndSettle();
      expect(s.openAsks, isEmpty);
    });
  });

  group('one price per kWh', () {
    test('the contract\'s one price moves to "Je stroomprijs"', () {
      final base = _utrecht().toJson();
      final j = {
        ...base,
        'priceContract': const Contract(
                kind: ContractKind.single, price: 0.31, currency: 'EUR')
            .toJson(),
      };
      final s = Settings.fromJson(j);
      expect(s.ownTariff?.price, 0.31);
      expect(s.ownTariff?.currency, 'EUR');
      expect(s.contract?.price, isNull);
      expect(s.contract?.kind, ContractKind.single);
      // Where both had one, the own tariff's stays.
      final both = Settings.fromJson({
        ...j,
        'ownTariff':
            const OwnTariff(price: 0.28, export: 0.05, currency: 'EUR')
                .toJson(),
      });
      expect(both.ownTariff!.price, 0.28);
      expect(both.ownTariff!.export, 0.05);
      expect(both.contract?.price, isNull);
      // A comparison price of fixed hours keeps its own meaning.
      final tou = Settings.fromJson({
        ...base,
        'priceContract': const Contract(
                kind: ContractKind.timeOfUse,
                preset: 'nl_dubbel',
                price: 0.30,
                currency: 'EUR')
            .toJson(),
      });
      expect(tou.contract!.price, 0.30);
      expect(tou.ownTariff, isNull);
    });

    testWidgets('with panels one field, in "Je stroomprijs"', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht(contract: const Contract(kind: ContractKind.single));
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep_contract');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('prijs_een')), findsNothing);
      expect(find.byKey(const ValueKey('groep_prijs')), findsOneWidget);
    });

    testWidgets('without panels the field is under the contract',
        (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('groep_prijs')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('prijs_een')), '0,27');
      await t.pumpAndSettle();
      expect(s.ownTariff?.price, 0.27);
      expect(s.ownPrice, 0.27);
      expect(s.contract?.price, isNull);
      // The same price with panels: in "Je stroomprijs".
      s.hasPanels = true;
      expect(s.savings.own, isFalse); // no export pay yet
      expect(s.ownTariff!.price, 0.27);
    });
  });

  group('off-grid in Settings', () {
    testWidgets('Ja / Nee / Off-grid, as in the setup', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht(panels: false);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep2');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first.
      await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      await t.pumpAndSettle();
      expect(s.offGrid, isNotNull);
      expect(s.hasPanels, isTrue);
      expect(find.byKey(const ValueKey('groep_offgrid')), findsOneWidget);
      expect(find.byKey(const ValueKey('groep_contract')), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('panelen_nee')));
      await t.tap(find.byKey(const ValueKey('panelen_nee')));
      await t.pumpAndSettle();
      // R3-E (review 6, §12.1): asked first, in Settings.
      if (find.byKey(const ValueKey('plan_verandert_ja')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
        await t.pumpAndSettle();
      }
      expect(s.offGrid, isNull);
      expect(s.hasPanels, isFalse);
      expect(find.byKey(const ValueKey('groep_offgrid')), findsNothing);
    });

    test('one term: "goedkope uren" in every language', () {
      // Arabic writes the title with the article ("الساعات").
      for (final l in AppLanguage.values.where((l) => l != AppLanguage.ar)) {
        final s = Strings.of(l);
        // The band's name is the cheap-hours card's title without "… and
        // tips".
        expect(s.goedkoopTitel.toLowerCase(),
            startsWith(s.bandDal.toLowerCase()),
            reason: l.name);
      }
    });
  });

  testWidgets('panels and fixed hours without the hours: the way to them',
      (t) async {
    final s = _utrecht(
        contract: const Contract(kind: ContractKind.timeOfUse),
        asks: const {});
    expect(cheapHoursMissing(s.contract, s.tariffPlace), isTrue);
    await _at(9, 0, () => _today(t, s));
    expect(find.byKey(const ValueKey('uren_ontbreken_panelen')),
        findsOneWidget);
    expect(find.text(S.urenOntbreken), findsOneWidget);
    expect(find.text(S.urenKiezen), findsOneWidget);
  });

  group('legal texts (review 2)', () {
    test('nl and en as given', () {
      final nl = Strings.of(AppLanguage.nl), en = Strings.of(AppLanguage.en);
      expect(nl.brandveilig,
          'Voor de veiligheid: laat apparaten liever niet draaien als je '
          'slaapt of niet thuis bent. Gebruik de timer alleen als dat voor '
          'jouw apparaat veilig is. Zorg voor een werkende rookmelder.');
      expect(en.brandveilig,
          'For safety, better not to run appliances while you sleep or are '
          'out. Only use the timer if that is safe for your appliance. Make '
          'sure you have a working smoke alarm.');
      expect(nl.terugverdiendTitel,
          'SunMoment heeft zich naar schatting terugverdiend');
      expect(en.terugverdiendTitel, 'SunMoment has paid for itself (estimate)');
      expect(nl.terugverdienNog(4, '€ 2,99'),
          'Nog ongeveer\u00A04 beurten, dan heb je de € 2,99 terugverdiend.');
      expect(en.terugverdienNog(4, '€ 2,99'),
          'About\u00A04 more runs and you have earned back € 2,99.');
      // Owner, 13 November 2026: money back instead of the waiver.
      expect(nl.koopGeldTerug,
          'Niet tevreden? Binnen 14 dagen krijg je je geld terug.');
      expect(en.koopGeldTerug,
          'Not happy? You get your money back within 14 days.');
      expect(nl.beveiligingMail, 'Beveiligingsprobleem? Mail ons.');
      expect(en.beveiligingMail, 'Security problem? Email us.');
    });

    test('every language has its own words', () {
      final en = Strings.of(AppLanguage.en);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final v in [
          s.brandveilig,
          s.terugverdiendTitel,
          s.koopGeldTerug,
          s.beveiligingMail,
          s.taalLandWijzig,
          s.meldingAanzetten,
        ]) {
          expect(v.trim(), isNotEmpty, reason: l.name);
          expect(v, isNot(contains('\n')), reason: l.name);
        }
        if (l != AppLanguage.en) {
          expect(s.brandveilig, isNot(en.brandveilig), reason: l.name);
          expect(s.koopGeldTerug, isNot(en.koopGeldTerug), reason: l.name);
          expect(s.beveiligingMail, isNot(en.beveiligingMail),
              reason: l.name);
        }
        expect(s.terugverdiendTitel, contains('SunMoment'), reason: l.name);
        expect(s.koopGeldTerug, contains('14'), reason: l.name);
      }
    });

    testWidgets('Settings → Help: the security line', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingsScreen(settings: _utrecht())));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('groep7')));
      await openPart(t, 'groep7');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('beveiliging')), findsOneWidget);
      expect(find.text(S.beveiligingMail), findsOneWidget);
    });
  });

  group('iOS: only our own weather files', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('Android: our own files first, Bright Sky as the fallback', () {
      // kOwnWeatherFirst (10 December 2026): also in the ten countries.
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(brightSkyAllowed, isTrue);
      expect(weatherSourceFor(detailedCountry: true),
          isA<FallbackWeatherSource>());
      expect(weatherSourceFor(detailedCountry: false),
          isA<FallbackWeatherSource>());
      expect(forecastSourceKey(_utrecht()), 'w');
    });

    test('iOS: the world files, also in the ten countries', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(kBrightSkyOnIos, isFalse);
      expect(brightSkyAllowed, isFalse);
      expect(weatherSourceFor(detailedCountry: true), isA<WorldTileSource>());
      expect(weatherSourceFor(detailedCountry: false), isA<WorldTileSource>());
      // A cache from the stations is never used as fresh.
      expect(forecastSourceKey(_utrecht()), 'w');
    });
  });

  group('12 or 24 hours', () {
    test('24 hours by default', () {
      expect(hhmm(DateTime(2026, 11, 3, 9, 5)), '09:05');
      expect(clockTexts('22:00–08:00'), '22:00–08:00');
    });

    test('12 hours with the language\'s marks', () {
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      expect(hhmm(DateTime(2026, 11, 3, 9, 5)), '9:05\u00A0AM');
      expect(hhmm(DateTime(2026, 11, 3, 21, 30)), '9:30\u00A0PM');
      expect(hhmm(DateTime(2026, 11, 3, 0, 0)), '12:00\u00A0AM');
      expect(hhmm(DateTime(2026, 11, 3, 12, 0)), '12:00\u00A0PM');
      expect(clockHour(17), '5:00\u00A0PM');
      expect(clockTexts('22:00–08:00, 11:00–14:00'),
          '10:00\u00A0PM–8:00\u00A0AM, 11:00\u00A0AM–2:00\u00A0PM');
      // Technical text stays 24 hours.
      expect(hhmm24(DateTime(2026, 11, 3, 21, 30)), '21:30');
      // Kept for the background.
      final back =
          ClockStyle.fromJson(jsonDecode(jsonEncode(clockStyle.toJson())));
      expect(back, clockStyle);
      expect(ClockStyle.fromJson(null), const ClockStyle.h24());
    });

    Future<ClockStyle> styleFor(WidgetTester t, Locale locale,
        {required bool always24}) async {
      late ClockStyle style;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values)
            Locale(l.languageCode, l.countryCode)
        ],
        locale: locale,
        // The phone's 24-hour setting, as MediaQuery gives it.
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(alwaysUse24HourFormat: always24),
            child: ClockStyleScope(child: child!)),
        home: Builder(builder: (context) {
          style = clockStyleOf(context);
          return const SizedBox();
        }),
      ));
      return style;
    }

    testWidgets('English follows the phone\'s 24-hour setting', (t) async {
      _freshPrefs();
      final twelve = await styleFor(t, const Locale('en'), always24: false);
      expect(twelve.twelve, isTrue);
      expect(twelve.pm, 'PM');
      // The app's clock follows (ClockStyleScope) and keeps it.
      expect(clockStyle, twelve);
      await t.runAsync(() async {
        useClockStyle(const ClockStyle.h24());
        await loadClockStyle();
      });
      expect(clockStyle, twelve);
    });

    testWidgets('English with the phone on 24 hours', (t) async {
      _freshPrefs();
      final h24 = await styleFor(t, const Locale('en'), always24: true);
      expect(h24.twelve, isFalse);
      expect(clockStyle.twelve, isFalse);
    });

    testWidgets('Dutch stays 24 hours', (t) async {
      final style = await styleFor(t, const Locale('nl'), always24: false);
      expect(style.twelve, isFalse);
    });

    testWidgets('the plan in 12 hours', (t) async {
      useLanguage(AppLanguage.en);
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      final s = _utrecht(asks: const {})..language = AppLanguage.en;
      await _at(9, 0, () => _today(t, s));
      expect(find.textContaining(RegExp(r'\d:\d\d\u00A0(AM|PM)')),
          findsWidgets);
      expect(find.textContaining(RegExp(r'\b(1[3-9]|2[0-3]):\d\d\b')),
          findsNothing);
      expect(t.takeException(), isNull);
    });
  });
}
