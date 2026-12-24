// 10 December 2026: a German balcony set's own amount (gap-de-plug-in,
// €0.28–0.36 per kWh) everywhere an amount is shown, not only in
// Settings: the first-week card on Today (besparingDelen) and the
// sentence about the savings (besparingFeit). Before, those showed the
// roof's gap-de (€0.20–0.30). A stale balcony rule gives no amount there,
// never the roof's.
//
//   cd app && TZ=UTC flutter test test/balkon_de_bedrag_overal_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/earn_back.dart';

Settings _frankfurt({required bool balcony}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    plugInSolar: balcony,
    panels: balcony ? 2 : 10);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('de')],
      locale: const Locale('de'),
      home: home,
    );

/// The first-week card's amount and basis on 9 December 2026, 09:00.
Future<(String?, String?)> _firstWeek(WidgetTester t, Settings s) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(const {});
  final now = placeToUtc(DateTime(2026, 12, 9, 9));
  final access = Access(
      trialStartUtc: now.subtract(const Duration(days: 1)), purchased: false);
  await withClock(Clock.fixed(now), () async {
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: FirstWeekCard(settings: s, access: access)))));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  });
  String? textOf(String key) {
    final w = find.byKey(ValueKey(key));
    if (w.evaluate().isEmpty) return null;
    return t
        .widget<Text>(find.descendant(of: w, matching: find.byType(Text)))
        .data;
  }

  return (textOf('eerste_week_bedrag'), textOf('eerste_week_basis'));
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.de);
  });
  tearDown(() {
    usePlaceZone(null);
    debugIgnoreShelfLife = true;
  });

  group('the sentences', () {
    test('besparingFeit: the balcony amount, not the roof amount', () {
      final set = S.besparingFeit(Country.de, plugIn: true);
      expect(set, contains('0,28'));
      expect(set, isNot(contains('0,20')));
      final roof = S.besparingFeit(Country.de);
      expect(roof, contains('0,20'));
    });

    test('besparingDelen: the balcony amount, not the roof amount', () {
      final set = S.besparingDelen(Country.de, plugIn: true)!;
      expect(set.uitleg, contains('0,28'));
      expect(set.uitleg, isNot(contains('0,20')));
      expect(S.besparingDelen(Country.de)!.uitleg, contains('0,20'));
    });

    test('stale balcony rule: no amount, never the roof amount', () {
      debugIgnoreShelfLife = false;
      withClock(Clock.fixed(DateTime.utc(2027, 9, 1, 8)), () {
        expect(S.besparingDelen(Country.de, plugIn: true), isNull);
        final set = S.besparingFeit(Country.de, plugIn: true);
        expect(set, S.besparingZonderBedrag);
      });
    });
  });

  group('what Today shows (the first-week card)', () {
    testWidgets('a balcony set in Germany: the balcony amount', (t) async {
      final (amount, basis) =
          await _firstWeek(t, _frankfurt(balcony: true));
      expect(amount, isNotNull);
      expect(basis, contains('0,28'));
      expect(basis, isNot(contains('0,20')));
    });

    testWidgets('a roof in Germany keeps the roof amount', (t) async {
      final (_, basis) = await _firstWeek(t, _frankfurt(balcony: false));
      expect(basis, contains('0,20'));
    });
  });

  // Open punten A9 (10 December 2026): the rare balcony set that is paid
  // for its export is pointed at the own tariff, under the amount.
  group('Settings: a paid balcony set', () {
    Future<void> open(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('de')],
        locale: const Locale('de'),
        home: SettingsScreen(settings: s, openTariff: true),
      ));
      await t.pumpAndSettle();
    }

    testWidgets('a balcony set in Germany: the line under the amount',
        (t) async {
      await open(t, _frankfurt(balcony: true));
      expect(find.byKey(const ValueKey('balkon_vergoeding_eigen_tarief')),
          findsOneWidget);
      expect(find.text(S.balkonVergoedingEigenTarief), findsOneWidget);
      expect(find.textContaining('0,28'), findsWidgets);
      expect(t.takeException(), isNull);
    });

    testWidgets('a roof in Germany: no such line', (t) async {
      await open(t, _frankfurt(balcony: false));
      expect(find.byKey(const ValueKey('balkon_vergoeding_eigen_tarief')),
          findsNothing);
    });
  });
}
