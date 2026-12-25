// "Wat is er nieuw" for 1.0.34 (data/whats_new.dart): the hourly prices
// stopped on 24 December 2026 in Germany, Luxembourg, Denmark and the
// places in Sweden and Norway. A household that chose them there reads it
// on the card, with the way to "Stroom en prijs". The line that the terms
// and the privacy statement changed leads. The news of 1.0.33 follows only
// on a phone that did not see that card.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/whats_new_1034_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/whats_new.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

/// Chose hourly prices in Germany, where they stopped.
Settings _berlin({bool hasPanels = false}) => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: hasPanels,
    dynamicContract: true);

/// The same choice in the Netherlands: the app never had hourly prices
/// there, so nothing stopped.
Settings _utrechtHourly() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    dynamicContract: true);

Settings _panels() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

const _legal = WhatsNewGo.none;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
    // As in the release: the hourly prices of Energinet are off.
    energinetPricesEnabled = false;
    legalChangeNoticeEnabled = true;
    debugWhatsNewHousemates = true;
    debugWhatsNewSeenBefore = null;
  });
  tearDown(() {
    energinetPricesEnabled = true;
    legalChangeNoticeEnabled = kLegalChangeNotice;
    debugWhatsNewHousemates = null;
    debugWhatsNewBuildName = null;
    debugWhatsNewSeenBefore = null;
    useLanguage(AppLanguage.nl);
  });

  test('the card is for 1.0.34, with the notice of changed terms', () {
    expect(kWhatsNewVersion, '1.0.34');
    expect(kWhatsNewPrevious, '1.0.33');
    // The terms and the privacy statement changed on 24 December 2026.
    expect(kLegalChangeNotice, isTrue);
    expect(kEnerginetPrices, isFalse);
  });

  group('the hourly prices that stopped', () {
    test('only where the household chose them and the app had them', () {
      expect(hourlyPricesStoppedFor(_berlin()), isTrue);
      expect(hourlyPricesStoppedFor(_berlin(hasPanels: true)), isTrue);
      // Never had them: nothing stopped.
      expect(hourlyPricesStoppedFor(_utrechtHourly()), isFalse);
      // Did not choose them.
      expect(hourlyPricesStoppedFor(_panels()), isFalse);
      expect(
          hourlyPricesStoppedFor(Settings(
              country: Country.de,
              placeName: 'Berlin',
              lat: 52.5,
              lon: 13.4,
              hasPanels: false)),
          isFalse);
      // Off-grid buys nothing.
      expect(
          hourlyPricesStoppedFor(Settings(
              country: Country.de,
              placeName: 'Berlin',
              lat: 52.5,
              lon: 13.4,
              dynamicContract: true,
              offGrid: const OffGrid())),
          isFalse);
      // With the prices on, nothing stopped.
      energinetPricesEnabled = true;
      expect(hourlyPricesStoppedFor(_berlin()), isFalse);
    });

    test('also after loading, which switches the hourly prices off', () async {
      final stored = _berlin()
        ..contract = const Contract(kind: ContractKind.dynamic)
        ..dynamicContract = true;
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(stored.toJson())});
      final s = (await Settings.load())!;
      expect(s.dynamicContract, isFalse);
      expect(hourlyPricesStoppedFor(s), isTrue);
      expect(whatsNewItems(s)[1].text, S.contractUurGestopt);
    });

    test('the card says so after the terms, with the way to the contract',
        () {
      debugWhatsNewSeenBefore = kWhatsNewPrevious;
      expect(whatsNewItems(_berlin()), [
        (text: S.nieuwJuridisch, go: _legal),
        (text: S.contractUurGestopt, go: WhatsNewGo.contract),
      ]);
      expect(S.contractUurGestopt,
          'De app toont hier voorlopig geen uurprijzen meer: we mogen die prijzen niet meer gebruiken. Kijk daarvoor in de app van je leverancier.');
    });

    test('the line is there in every language', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.contractUurGestopt.trim(), isNotEmpty, reason: '$l');
        seen.add(S.contractUurGestopt);
      }
      // Dialects share the text of their language; no language falls back
      // on another one's.
      expect(seen.length, greaterThanOrEqualTo(23));
    });
  });

  group('the news of 1.0.33', () {
    test('follows on a phone that did not see that card', () {
      for (final before in [null, '1.0.19', '1.0.3']) {
        debugWhatsNewSeenBefore = before;
        expect(whatsNewItems(_panels()), [
          (text: S.nieuwJuridisch, go: _legal),
          (text: S.nieuwKoppelenZon, go: WhatsNewGo.devices),
          (text: S.nieuwGrafieken, go: WhatsNewGo.none),
          (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
        ], reason: '$before');
      }
      // Without hourly prices the charts show no prices: the meter first.
      debugWhatsNewSeenBefore = null;
      expect(whatsNewItems(_berlin()), [
        (text: S.nieuwJuridisch, go: _legal),
        (text: S.contractUurGestopt, go: WhatsNewGo.contract),
        (text: S.nieuwKoppelenMeter, go: WhatsNewGo.devices),
        (text: S.nieuwGrafieken, go: WhatsNewGo.none),
        (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
      ]);
    });

    test('is not repeated on a phone that saw it', () {
      debugWhatsNewSeenBefore = kWhatsNewPrevious;
      expect(whatsNewItems(_panels()),
          [(text: S.nieuwJuridisch, go: _legal)]);
    });

    test('the card is never empty', () {
      // A later release without the notice: the news rather than nothing.
      legalChangeNoticeEnabled = false;
      debugWhatsNewSeenBefore = kWhatsNewPrevious;
      expect(whatsNewItems(_panels()), isNotEmpty);
      expect(whatsNewItems(_panels()).first.text, S.nieuwKoppelenZon);
    });
  });

  group('what the phone saw before', () {
    test('is read from storage, and kept once this card is seen', () async {
      debugWhatsNewBuildName = kWhatsNewVersion;
      await SharedPreferencesAsync()
          .setString(whatsNewSeenKey, kWhatsNewPrevious);
      expect(await whatsNewDue(), isTrue);
      expect(whatsNewItems(_panels()),
          [(text: S.nieuwJuridisch, go: _legal)]);
      // "Begrepen": the lines of an open card do not change.
      await markWhatsNewSeen();
      expect(await whatsNewDue(), isFalse);
      expect(whatsNewItems(_panels()),
          [(text: S.nieuwJuridisch, go: _legal)]);
    });

    test('an older card: the news of 1.0.33 as well', () async {
      debugWhatsNewBuildName = kWhatsNewVersion;
      await SharedPreferencesAsync().setString(whatsNewSeenKey, '1.0.19');
      expect(await whatsNewDue(), isTrue);
      expect(whatsNewItems(_panels()).length, 4);
    });

    test('a new installation sees no card', () async {
      debugWhatsNewBuildName = kWhatsNewVersion;
      await markWhatsNewSeen();
      expect(await whatsNewDue(), isFalse);
    });
  });

  testWidgets('the card: the stopped prices open "Stroom en prijs"', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    debugWhatsNewBuildName = kWhatsNewVersion;
    await SharedPreferencesAsync()
        .setString(whatsNewSeenKey, kWhatsNewPrevious);
    replanAfterSettings = () async {};
    final s = _berlin();
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(child: WhatsNewCard(settings: s)))));
    await t.pumpAndSettle();
    expect(find.text(S.nieuwJuridisch), findsOneWidget);
    expect(find.text(S.contractUurGestopt), findsOneWidget);
    // The terms first.
    expect(t.getTopLeft(find.text(S.nieuwJuridisch)).dy,
        lessThan(t.getTopLeft(find.text(S.contractUurGestopt)).dy));
    // Nothing of 1.0.33 on a phone that saw it.
    expect(find.text(S.nieuwKoppelenMeter), findsNothing);
    expect(find.byKey(const ValueKey('nieuw_0_knop')), findsNothing);
    await t.tap(find.byKey(const ValueKey('nieuw_1_knop')));
    await t.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(
        SettingsAccordion.maybeOf(
                t.element(find.byKey(const ValueKey('hoofd2'))))
            ?.value,
        const ValueKey('hoofd2'));
    expect(t.takeException(), isNull);
  });
}
