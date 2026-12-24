// Usability review of 6 November 2026 (internal notes):
// no sun where there are no panels, a pasted message links a phone,
// honest summaries and an empty search that says so.

import 'dart:convert';
import 'dart:io';

import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'helpers_start.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: Scaffold(body: home),
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Settings _nl({bool panels = true}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    timersConfirmed: true);

/// The setup without panels through its last step (the contract), with
/// [contract] tapped (null: "Weet ik niet" stays); the settings it ends
/// with.
Future<Settings?> _setupNoPanels(WidgetTester t, {String? contract}) async {
  Settings? done;
  t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  _freshPrefs();
  useLanguage(AppLanguage.nl);
  await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('panelen_nee')));
  await t.pumpAndSettle();
  await answerPanelsYesIfOpen(t);
  await t.tap(find.text(S.verder));
  await t.pumpAndSettle();
  // The place step asks where the home is, not where the panels are.
  expect(find.text(S.plaatsVraag), findsOneWidget);
  expect(find.text(S.stap1Titel), findsNothing);
  // P001-2: and says the place is for the prices too, not only the
  // weather.
  expect(find.text(S.plaatsUitlegZonder), findsOneWidget);
  expect(find.text(S.stap1Uitleg), findsNothing);
  await t.tap(find.byType(TextField).first);
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).first, 'Utrecht');
  await t.pumpAndSettle();
  await t.tap(find.text('Utrecht').last);
  await t.pumpAndSettle();
  // v1first: the contract stands under the town, on the same screen.
  if (contract != null) {
    await t.tap(find.byKey(ValueKey('contract_$contract')));
    await t.pumpAndSettle();
    if (contract == 'timeOfUse') {
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.pumpAndSettle();
    }
  }
  // The last step (7 November 2026): no appliances, no switch for a
  // message; Today asks those when they matter.
  expect(find.text(S.verder), findsNothing);
  expect(find.text(S.apparatenVraag), findsNothing);
  expect(find.byKey(const ValueKey('melding_start')), findsNothing);
  // P001-6 (30 Nov 2026): without cheap hours there is no plan to show,
  // so the last button says "Klaar".
  await t.tap(find.text(contract == 'timeOfUse' ? S.zonderMelding : S.klaar));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  return done;
}

void main() {
  group('the setup without panels', () {
    testWidgets('"Weet ik niet": no switch for a message that never comes',
        (t) async {
      final s = (await _setupNoPanels(t))!;
      expect(find.text(S.meldingKnop), findsNothing);
      // Off until Today asks, where a message can come at all.
      expect(s.morningNotification, isFalse);
      expect(s.openAsks, contains(Settings.askNotify));
    });

    testWidgets('cheap hours: the switch speaks of the cheap hours',
        (t) async {
      final s = (await _setupNoPanels(t, contract: 'timeOfUse'))!;
      // Asked on Today (test/start_kort_test.dart), not in the setup.
      expect(find.text(S.meldingGoedkoop), findsNothing);
      expect(s.contract?.kind, ContractKind.timeOfUse);
      expect(s.openAsks,
          containsAll([Settings.askAppliances, Settings.askHome]));
    });

    testWidgets('with panels: the sun as before', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      _freshPrefs();
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.text(S.stap1Titel), findsOneWidget);
    });
  });

  group('pairing code', () {
    test('the whole shared message links the phone', () {
      final h = Household.create();
      final code = h.pairingCode;
      final message = S.huisBericht(code);
      expect(Household.codeIn(message), code);
      expect(Household.join(message)?.id, h.id);
      // A messenger that breaks the code over two lines.
      final broken = message.replaceFirst(
          code, '${code.substring(0, 30)}\n${code.substring(30)}');
      expect(Household.join(broken)?.id, h.id);
      // Text right after the code.
      expect(Household.join('$code\nGroetjes')?.id, h.id);
      expect(Household.codeIn('Geen code hier'), isNull);
      expect(Household.join('SM1-abc'), isNull);
    });
  });

  group('settings', () {
    testWidgets('on the grid: the off-grid group says so plainly', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(_app(SettingsScreen(settings: _nl())));
      await t.pumpAndSettle();
      // Off-grid is one of the answers to "Heb je zonnepanelen?" (7
      // November 2026); on the grid there is no battery group.
      expect(find.byKey(const ValueKey('groep_offgrid')), findsNothing);
      await openPart(t, 'groep2');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('panelen_offgrid')), findsOneWidget);
      // Car and boiler are there with panels.
      expect(find.byKey(const ValueKey('groep4')), findsOneWidget);
    });

    // Since top 10, 8 (7 November 2026) the car is there without panels
    // too, for the cheap hours; the boiler (it follows the sun) is not.
    testWidgets('without panels: the car, no boiler', (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(_app(SettingsScreen(settings: _nl(panels: false))));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('groep4')), findsOneWidget);
      await openPart(t, 'groep4');
      await t.pumpAndSettle();
      expect(find.text(S.autoVraag), findsOneWidget);
      expect(find.text(S.boilerVraag), findsNothing);
      await openPart(t, 'groep4');
      await t.pumpAndSettle();
      await openPart(t, 'groep3');
      await t.pumpAndSettle();
      expect(find.text(S.apparatenVraag), findsOneWidget);
      expect(find.text(S.stap3Titel), findsNothing);
    });
  });

  group('purchase card', () {
    testWidgets('without panels the sunny moment is not promised as free', (t) async {
      _freshPrefs();
      useLanguage(AppLanguage.nl);
      // With hourly prices (one price all day has nothing to lock:
      // review-4 #2, test/review4_b1_test.dart; fixed cheap hours keep
      // their hours for free since review 6, §25.1:
      // test/r6e_betalen_test.dart).
      await t.pumpWidget(_app(SingleChildScrollView(
          child: PaywallCard(
              onUnlocked: () {},
              settings: _nl(panels: false)..dynamicContract = true))));
      await t.pumpAndSettle();
      // Open points 16 Nov (competitor check #9): hourly prices keep the
      // cheap hours free too, so the card says that, never the sunny
      // moment.
      expect(find.text(S.koopGratis), findsNothing);
      expect(find.text(S.koopGratisDalUur), findsOneWidget);
      expect(find.text(S.koopOok), findsOneWidget);
      expect(find.text(S.koopPunten.last), findsNothing);
      expect(find.text(S.koopPunten.first), findsOneWidget);
    });

    testWidgets('with panels: today stays free', (t) async {
      _freshPrefs();
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(_app(SingleChildScrollView(
          child: PaywallCard(
              onUnlocked: () {},
              settings: _nl()
                ..evPhases = 3
                ..boiler = BoilerKind.electric))));
      await t.pumpAndSettle();
      expect(find.text(S.koopGratis), findsOneWidget);
      expect(find.text(S.koopOok), findsOneWidget);
      expect(find.text(S.koopPunten.last), findsOneWidget);
    });
  });

  testWidgets('Denmark: a search that finds no grid company says so',
      (t) async {
    _freshPrefs();
    useLanguage(AppLanguage.da);
    addTearDown(() {
      useLanguage(AppLanguage.nl);
      priceFilesUrl = '';
      priceHttpClient = http.Client.new;
    });
    priceFilesUrl = 'https://cdn.example';
    priceHttpClient = () => MockClient((_) async => http.Response.bytes(
        utf8.encode(File('test/fixtures/prijs_net_index_2026-11-03.json')
            .readAsStringSync()),
        200));
    await t.pumpWidget(_app(const GridCompanyScreen()));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const ValueKey('netbedrijf_geen')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('netbedrijf_zoek')), 'xyzzy');
    await t.pump();
    expect(find.text(S.netbedrijfGeen), findsOneWidget);
    // "Weet ik niet" stays to tap.
    expect(find.byKey(const ValueKey('netbedrijf_weet_niet')), findsOneWidget);
  });

  test('the new texts exist in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.plaatsVraag,
        s.apparatenVraag,
        s.meldingGoedkoop,
        s.ogOpHetNet,
        s.koopGeeftJe,
        s.netbedrijfGeen,
        s.welkomUitleg,
      ]) {
        expect(text.trim(), isNotEmpty, reason: l.name);
      }
      if (l != AppLanguage.en) {
        expect(s.plaatsVraag, isNot(Strings.of(AppLanguage.en).plaatsVraag),
            reason: l.name);
      }
    }
  });
}
