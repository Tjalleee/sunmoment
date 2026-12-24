// Review 4, build agent r4-b2: #5 quiet hours and #12 kWh per run in
// Settings, #22 "Stroom en prijs", no "Je panelen" without panels, the car
// without the boiler, the language under App, #24 labels above the price
// fields.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart' show openApplianceDetails, openPart;
import 'helpers_icon.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('#22 Settings', () {
    Future<void> pump(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
    }

    testWidgets('one card "Stroom en prijs"; language under App',
        (t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await pump(t, s);
      expect(find.text(S.stroomEnPrijs), findsOneWidget);
      // "Je stroomprijs" is a part of it, no card of its own.
      await openPart(t, 'groep_contract');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('groep_prijs')), findsOneWidget);
      expect(find.text(S.contractVraag), findsOneWidget);
      expect(find.text(S.tariefTitel), findsOneWidget);
      // The price field's name above the box, whole.
      expect(find.text(S.tariefTerugKort), findsOneWidget);
      // Language and look below the home's cards.
      final lang = t.getRect(find.byKey(const ValueKey('groep0')));
      final place = t.getRect(find.byKey(const ValueKey('groep1')));
      expect(lang.top, greaterThan(place.top));
      expect(t.takeException(), isNull);
    });

    testWidgets('without panels: no "Je panelen", no boiler in the car',
        (t) async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false);
      await pump(t, s);
      expect(find.text(S.grpDak), findsNothing);
      expect(find.text(S.zonnepanelenGeen), findsOneWidget);
      expect(find.text(S.geenAutoBoiler), findsNothing);
      expect(find.text(S.geenAuto), findsOneWidget);
    });

    testWidgets('quiet hours: off, then on at 22–07', (t) async {
      // r5-a (review 5, §3.6): only where a plan on the price runs (cycle
      // 3, group G: or on the sun, with panels): no panels, one price.
      final one = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false);
      await pump(t, one);
      // Review 5, §7 (r5-f): under "Thuis en weg".
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('stille_uren')), findsNothing);
      await t.pumpWidget(const SizedBox());
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          evPhases: 1,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)]));
      await pump(t, s);
      await openPart(t, 'groep_thuis');
      await t.pumpAndSettle();
      final sw = find.byKey(const ValueKey('stille_uren'));
      await t.ensureVisible(sw);
      expect(find.byKey(const ValueKey('stille_uren_van')), findsNothing);
      await t.tap(sw);
      await t.pumpAndSettle();
      expect(s.quietHours, isTrue);
      expect(s.quietRange, const QuietHours(22, 7));
      expect(find.byKey(const ValueKey('stille_uren_van')), findsOneWidget);
      // The car charges quietly at night anyway: said once.
      expect(find.textContaining(S.stilleUrenAuto), findsOneWidget);
    });

    testWidgets('dryer: heat pump is an estimate, kWh adjustable',
        (t) async {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine', 'wasdroger'});
      await pump(t, s);
      await openPart(t, 'groep3');
      await t.pumpAndSettle();
      // Under each appliance's "Meer details" (review 5, §7, r5-f).
      await openApplianceDetails(t);
      final hp = find.byKey(const ValueKey('droger_warmtepomp'));
      await t.ensureVisible(hp);
      await t.tap(hp);
      await t.pumpAndSettle();
      expect(s.dryerRunKwh, Settings.heatPumpDryerKwh);
      expect(find.byKey(const ValueKey('droger_schatting')), findsOneWidget);
      // The washing machine: 0.65 → 0.60 kWh.
      final washer = find.byKey(const ValueKey('kwh_wasmachine'));
      await t.ensureVisible(washer);
      await t.tap(find.descendant(
          of: washer, matching: findIcon(Icons.remove)));
      await t.pumpAndSettle();
      expect(s.washerRunKwh, closeTo(0.6, 1e-9));
      // The program: one quarter longer.
      final program = find.byKey(const ValueKey('programma_duur')).first;
      await t.ensureVisible(program);
      await t.tap(find.descendant(
          of: program, matching: findIcon(Icons.add)));
      await t.pumpAndSettle();
      expect(s.washerProgramMinutes, 135); // 4.9.1: from the shown 2 hours
      expect(t.takeException(), isNull);
    });
  });

}
