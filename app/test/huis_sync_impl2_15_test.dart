// Household sync, round 2 (16.3.1, 16.4.1, 16.14.1, 16.14.2, 16.15.1,
// 16.19.1).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';

Widget _app(Widget home, {AppLanguage l = AppLanguage.nl}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home(int panels) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine'})
  ..panels = panels;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
    housemateSettingsReader = peekHousemateSettings;
  });

  test('16.3.1: starting twice keeps one household', () async {
    final a = await startHousehold();
    final b = await startHousehold();
    expect(b.id, a.id);
    expect(b.pairingCode, a.pairingCode);
  });

  test('16.4.1: keys that cannot be read are not written over', () async {
    _freshPrefs({OwnApplianceKeys.key: '{kapot'});
    final s = _home(10)
      ..customAppliances.add(const CustomAppliance(
          id: 'eigen_1', name: 'Oven', watt: 2000, minutes: 90));
    await OwnApplianceKeys.keepOldTag(s, '1a2b3c4d');
    expect(await OwnApplianceKeys.raw(), '{kapot');
    expect(await OwnApplianceKeys.healByName(s, '1a2b3c4d', const []), isFalse);
    expect(await OwnApplianceKeys.raw(), '{kapot');
    // None stored: written as before.
    _freshPrefs();
    await OwnApplianceKeys.keepOldTag(s, '1a2b3c4d');
    expect(await OwnApplianceKeys.forSettings(s), {'eigen_1': 'eigen_1@1a2b3c4d'});
  });

  testWidgets('16.15.1: the question names the own values that change',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await _home(12).save();
      await startHousehold();
      await SharedSettingsStore.save({
        '0123': sharedDataOf(sharedSettingsOf(_home(10)))!,
      });
    });
    await t.pumpWidget(_app(HouseholdScreen(onSettingsTaken: (_) {})));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('instellingen_0123')));
    await _settle(t);
    expect(find.textContaining('${S.aantalPanelen}: 12 → 10'), findsOneWidget);
    expect(find.textContaining(S.huisInstellingenUitleg), findsOneWidget);
  });

  testWidgets('16.14.1: a Hebrew name stands apart in an English sentence',
      (t) async {
    useLanguage(AppLanguage.en);
    await t.pumpWidget(_app(
        Scaffold(body: HouseholdMovedCard(by: 'דנה', onClose: () {})),
        l: AppLanguage.en));
    await t.pump();
    expect(find.text(S.huisNieuweCodeKaart('\u2068דנה\u2069')), findsOneWidget);
  });

  testWidgets('16.14.2: the code error follows a change of language',
      (t) async {
    await t.pumpWidget(_app(const HouseholdScreen(enterCode: true)));
    await _settle(t);
    await t.enterText(find.byType(TextField), 'geen code');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
    final nl = S.huisCodeFout;
    expect(t.widget<TextField>(find.byType(TextField)).decoration!.errorText,
        nl);
    useLanguage(AppLanguage.en);
    await t.pumpWidget(
        _app(const HouseholdScreen(enterCode: true), l: AppLanguage.en));
    await _settle(t);
    expect(S.huisCodeFout, isNot(nl));
    expect(t.widget<TextField>(find.byType(TextField)).decoration!.errorText,
        S.huisCodeFout);
  });

  group('16.19.1: starting from a housemate without internet', () {
    const url = 'https://sync.example.dev';

    test('no network: offline; no settings shared: not offline', () async {
      await joinHousehold(Household.create().pairingCode);
      final off = await peekHousemateSettings(
          client: MockClient((_) async => throw const SocketException('x')),
          url: url);
      expect(off.data, isNull);
      expect(off.offline, isTrue);
      final down = await peekHousemateSettings(
          client: MockClient((_) async => http.Response('', 503)), url: url);
      expect(down.offline, isTrue);
      final none = await peekHousemateSettings(
          client: MockClient((_) async =>
              http.Response(jsonEncode({'devices': {}}), 200)),
          url: url);
      expect(none.data, isNull);
      expect(none.offline, isFalse);
    });

    testWidgets('the welcome screen says so and offers to try again',
        (t) async {
      t.view.physicalSize = const Size(400, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        await joinHousehold(Household.create().pairingCode);
      });
      var asked = 0;
      housemateSettingsReader = () async {
        asked++;
        return (data: null, offline: true);
      };
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('al_elders')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('huisgenoot_start')));
      await _settle(t);
      expect(asked, 1);
      expect(find.text(S.huisgenootStartOffline), findsOneWidget);
      expect(find.text(S.huisgenootStartGeen), findsNothing);
      await t.tap(find.byKey(const ValueKey('huisgenoot_start_opnieuw')));
      await _settle(t);
      expect(asked, 2);
    });
  });
}
