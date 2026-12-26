// "Wat is er nieuw" for 1.0.33: per kind of household the two or three new
// things since the store version 1.0.31 that are on in this release and
// apply to it (data/whats_new.dart): linking a meter, inverter or home
// battery (kDeviceLinkForAll), the charts under "Meer" (kCharts),
// housemates with an invite (kSafePairForAll) or else the device keys in
// the backup (kBackupSecretsForAll), and in Japan the JEPX hourly prices
// (kJepxPrices). The buttons open Settings at the place of the news.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/whats_new_1033_test.dart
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

Settings _panels() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

Settings _offGrid() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    offGrid: const OffGrid());

/// Hourly prices the app has (Germany has a price zone).
Settings _hourly() => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: false,
    dynamicContract: true);

/// A fixed cheap-hours schedule: no hourly prices to chart.
Settings _cheapHours() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(
        kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));

Settings _onePrice() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.single));

Settings _tokyo({bool hasPanels = true}) => Settings(
    country: Country.world,
    placeName: 'Tokyo',
    placeCc: 'JP',
    placeTz: 'Asia/Tokyo',
    lat: 35.68,
    lon: 139.69,
    hasPanels: hasPanels);

const _none = WhatsNewGo.none;
const _devices = WhatsNewGo.devices;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
    // The items per kind; the notice of changed terms that leads the list
    // has its own test (GROUP-Z).
    legalChangeNoticeEnabled = false;
    debugWhatsNewHousemates = true;
  });
  tearDown(() {
    legalChangeNoticeEnabled = kLegalChangeNotice;
    debugWhatsNewHousemates = null;
    debugWhatsNewBuildName = null;
    debugWhatsNewSeenBefore = null;
    deviceLinkOn = kDeviceLink;
    chartsEnabled = kCharts;
    backupSecretsOn = kBackupSecrets;
    jepxPricesEnabled = kJepxPrices;
    useLanguage(AppLanguage.nl);
  });

  test('the news of 1.0.33 is still told, and it is on in the release', () {
    // Later cards repeat it for a phone that did not see it
    // (test/whats_new_1035_test.dart).
    expect(kDeviceLinkForAll, isTrue);
    expect(kCharts, isTrue);
    expect(kSafePairForAll, isTrue);
    expect(kBackupSecretsForAll, isTrue);
    expect(kJepxPrices, isTrue);
    expect(kLegalChangeNotice, isTrue);
  });

  group('per kind of household', () {
    test('panels: linking, the charts, housemates', () {
      final s = _panels();
      expect(whatsNewKindOf(s), WhatsNewKind.panels);
      expect(whatsNewLinkingItems(s), [
        (text: S.nieuwKoppelenZon, go: _devices),
        (text: S.nieuwGrafieken, go: _none),
        (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
      ]);
    });

    test('off-grid: linking the battery, the charts, the keys', () {
      final s = _offGrid();
      expect(whatsNewKindOf(s), WhatsNewKind.offGrid);
      expect(whatsNewLinkingItems(s), [
        (text: S.nieuwKoppelenAccu, go: _devices),
        (text: S.nieuwGrafieken, go: _none),
        (text: S.nieuwSleutels, go: WhatsNewGo.appData),
      ]);
    });

    test('hourly prices: the price charts first, then the meter', () {
      final s = _hourly();
      expect(whatsNewKindOf(s), WhatsNewKind.cheapHours);
      expect(whatsNewLinkingItems(s), [
        (text: S.nieuwGrafiekenPrijzen, go: _none),
        (text: S.nieuwKoppelenMeter, go: _devices),
        (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
      ]);
    });

    test('a fixed cheap-hours schedule: the meter, then the charts', () {
      final s = _cheapHours();
      expect(whatsNewKindOf(s), WhatsNewKind.cheapHours);
      expect(whatsNewLinkingItems(s), [
        (text: S.nieuwKoppelenMeter, go: _devices),
        (text: S.nieuwGrafieken, go: _none),
        (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
      ]);
    });

    test('one price all day: the meter, the charts, housemates', () {
      final s = _onePrice();
      expect(whatsNewKindOf(s), WhatsNewKind.onePrice);
      expect(whatsNewLinkingItems(s), [
        (text: S.nieuwKoppelenMeter, go: _devices),
        (text: S.nieuwGrafieken, go: _none),
        (text: S.nieuwHuisgenoten, go: WhatsNewGo.household),
      ]);
    });

    test('Japan: the JEPX prices lead, with the way to the contract', () {
      for (final s in [_tokyo(), _tokyo(hasPanels: false)]) {
        final items = whatsNewLinkingItems(s);
        expect(items.first, (text: S.nieuwJapan, go: WhatsNewGo.contract));
        expect(items.length, 3);
        expect(items[1].go, _devices);
      }
      // Not elsewhere, and not with the prices off.
      for (final s in [_panels(), _hourly(), _onePrice()]) {
        expect(whatsNewLinkingItems(s).map((i) => i.text),
            isNot(contains(S.nieuwJapan)));
      }
      jepxPricesEnabled = false;
      expect(whatsNewLinkingItems(_tokyo()).map((i) => i.text),
          isNot(contains(S.nieuwJapan)));
    });

    test('without a sync server the keys take the housemates\' place', () {
      debugWhatsNewHousemates = false;
      for (final s in [_panels(), _hourly(), _onePrice()]) {
        final items = whatsNewLinkingItems(s);
        expect(items.map((i) => i.text), isNot(contains(S.nieuwHuisgenoten)));
        expect(items.last, (text: S.nieuwSleutels, go: WhatsNewGo.appData));
      }
    });

    test('two or three for every kind; a switch off takes its line out', () {
      final all = [
        _panels(),
        _offGrid(),
        _hourly(),
        _cheapHours(),
        _onePrice(),
        _tokyo()
      ];
      for (final s in all) {
        expect(whatsNewLinkingItems(s).length, inInclusiveRange(2, 3),
            reason: whatsNewKindOf(s).name);
      }
      deviceLinkOn = false;
      chartsEnabled = false;
      for (final s in all) {
        final texts = whatsNewLinkingItems(s).map((i) => i.text);
        for (final t in [
          S.nieuwKoppelenZon,
          S.nieuwKoppelenAccu,
          S.nieuwKoppelenMeter,
          S.nieuwGrafieken,
          S.nieuwGrafiekenPrijzen,
        ]) {
          expect(texts, isNot(contains(t)));
        }
      }
      debugWhatsNewHousemates = false;
      backupSecretsOn = false;
      expect(whatsNewLinkingItems(_offGrid()), isEmpty);
    });

    test('the notice of changed terms stays in front', () {
      legalChangeNoticeEnabled = true;
      for (final s in [_panels(), _offGrid(), _hourly(), _onePrice()]) {
        final items = whatsNewItems(s);
        expect(items.first, (text: S.nieuwJuridisch, go: _none));
        expect(items.length, inInclusiveRange(4, 5));
      }
    });
  });

  test('every language has the texts, all different from Dutch', () {
    List<String> texts() => [
          S.nieuwKoppelenZon,
          S.nieuwKoppelenAccu,
          S.nieuwKoppelenMeter,
          S.nieuwGrafieken,
          S.nieuwGrafiekenPrijzen,
          S.nieuwHuisgenoten,
          S.nieuwSleutels,
          S.nieuwJapan,
          S.nieuwTekst,
        ];
    useLanguage(AppLanguage.nl);
    final nl = texts();
    expect(nl.toSet().length, nl.length);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final (i, t) in texts().indexed) {
        expect(t.trim(), isNotEmpty, reason: l.name);
        expect(t, isNot(contains(r'$')), reason: l.name);
        if (l != AppLanguage.nl) expect(t, isNot(nl[i]), reason: l.name);
      }
      // The invite works 10 minutes in every language.
      expect(S.nieuwHuisgenoten, contains('10'), reason: l.name);
      expect(S.nieuwJapan, contains('JEPX'), reason: l.name);
    }
  });

  test('the Dutch texts', () {
    expect(S.nieuwTekst,
        'Je kunt nu je meter, omvormer of thuisbatterij koppelen, meestal in je eigen wifi. Dan zie je wat er nu echt gebeurt, ook in grafieken onder „Meer”.');
    expect(S.nieuwGrafieken,
        'Nieuw onder „Meer”: Grafieken. Daar zie je wat je gekoppelde apparaten hebben gemeten, ook per dag.');
  });

  group('the buttons go where the news is', () {
    Future<void> card(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(800, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      debugWhatsNewBuildName = kWhatsNewVersion;
      replanAfterSettings = () async {};
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(child: WhatsNewCard(settings: s)))));
      await t.pumpAndSettle();
    }

    Key? openGroup(WidgetTester t, String group) => SettingsAccordion.maybeOf(
            t.element(find.byKey(ValueKey(group))))
        ?.value;

    /// The button of the line [text] on the card of [s].
    Finder button(Settings s, String text) => find.byKey(ValueKey(
        'nieuw_${whatsNewItems(s).indexWhere((i) => i.text == text)}_knop'));

    Future<void> back(WidgetTester t) async {
      Navigator.of(t.element(find.byType(SettingsScreen))).pop();
      await t.pumpAndSettle();
    }

    testWidgets('panels: linking opens the devices, the charts have none',
        (t) async {
      await card(t, _panels());
      expect(find.text(S.nieuwKoppelenZon), findsOneWidget);
      expect(find.text(S.nieuwGrafieken), findsOneWidget);
      // The charts: the line says where ("Meer" on Today).
      expect(button(_panels(), S.nieuwGrafieken), findsNothing);
      await t.tap(button(_panels(), S.nieuwKoppelenZon));
      await t.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(openGroup(t, 'hoofd1'), const ValueKey('hoofd1'));
      expect(find.byKey(const ValueKey('groep_koppel')), findsOneWidget);
      expect(t.takeException(), isNull);
      await back(t);

      // Housemates: "App" open (the group itself needs a sync server).
      await t.tap(button(_panels(), S.nieuwHuisgenoten));
      await t.pumpAndSettle();
      expect(openGroup(t, 'hoofd5'), const ValueKey('hoofd5'));
      expect(t.takeException(), isNull);
    });

    testWidgets('off-grid: the keys open "Je gegevens"', (t) async {
      await card(t, _offGrid());
      expect(find.text(S.nieuwSleutels), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('nieuw_2_knop')));
      await t.pumpAndSettle();
      expect(openGroup(t, 'hoofd5'), const ValueKey('hoofd5'));
      expect(find.byKey(const ValueKey('groep_verhuis')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('Japan: the prices open "Stroom en prijs"', (t) async {
      await card(t, _tokyo());
      expect(find.text(S.nieuwJapan), findsOneWidget);
      await t.tap(button(_tokyo(), S.nieuwJapan));
      await t.pumpAndSettle();
      expect(openGroup(t, 'hoofd2'), const ValueKey('hoofd2'));
      expect(t.takeException(), isNull);
    });

    testWidgets('with the notice of changed terms: still the right places',
        (t) async {
      legalChangeNoticeEnabled = true;
      await card(t, _onePrice());
      expect(find.text(S.nieuwJuridisch), findsOneWidget);
      expect(find.byKey(const ValueKey('nieuw_0_knop')), findsNothing);
      await t.tap(find.byKey(const ValueKey('nieuw_1_knop')));
      await t.pumpAndSettle();
      expect(openGroup(t, 'hoofd1'), const ValueKey('hoofd1'));
      expect(find.byKey(const ValueKey('groep_koppel')), findsOneWidget);
    });
  });
}
