// r4-d: in Settings, "Stroom en prijs" opens the own price per kWh (all-in,
// only with hourly prices in EUR) and holds last year's export (NL, with
// panels); the safe-start card names the group of the new settings.
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/settings_screen.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  Future<void> pump(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 8000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await openPart(t, 'groep_contract');
    await t.pumpAndSettle();
  }

  Settings utrecht() => Settings(
      placeName: 'Utrecht', lat: 52.1, lon: 5.1, country: Country.nl);

  testWidgets('hourly prices in EUR: the own price per kWh opens',
      (t) async {
    final s = utrecht()..dynamicContract = true;
    await pump(t, s);
    final row = find.byKey(const ValueKey('instellingen_allin'));
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(S.tariefWeetNiet)),
        findsOneWidget);
    await t.ensureVisible(row);
    await t.tap(row);
    await t.pumpAndSettle();
    expect(find.byType(AllInFormulaScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no hourly prices: no own price row', (t) async {
    await pump(t, utrecht());
    expect(find.byKey(const ValueKey('instellingen_allin')), findsNothing);
  });

  // Fixer 21 (review r49): a contract with hourly prices where the app has
  // none for the place: the hint says so, and no formula is asked.
  testWidgets('hourly contract without prices here: no own price row',
      (t) async {
    final s = utrecht()
      ..contract = const Contract(kind: ContractKind.dynamic)
      ..dynamicContract = false;
    await pump(t, s);
    expect(find.byKey(const ValueKey('instellingen_allin')), findsNothing);
  });

  testWidgets('NL with panels: last year\'s export, saved', (t) async {
    final s = utrecht();
    await pump(t, s);
    final field = find.byKey(const ValueKey('instellingen_teruggeleverd'));
    expect(field, findsOneWidget);
    await t.ensureVisible(field);
    await t.enterText(
        find.descendant(of: field, matching: find.byType(TextField)), '1200');
    await t.pumpAndSettle();
    expect(s.exportedKwhLastYear, 1200);
  });

  testWidgets('without panels or outside NL: no export field', (t) async {
    await pump(t, utrecht()..hasPanels = false);
    expect(find.byKey(const ValueKey('instellingen_teruggeleverd')),
        findsNothing);
    await pump(
        t,
        Settings(
            placeName: 'Berlin', lat: 52.5, lon: 13.4, country: Country.de));
    expect(find.byKey(const ValueKey('instellingen_teruggeleverd')),
        findsNothing);
  });

  test('safe start: the new settings have their group', () {
    expect(resetGroupName('allIn'), S.stroomEnPrijs);
    expect(resetGroupName('exportedKwh'), S.stroomEnPrijs);
    // r5-a (review 5, §6.3): asked with the car and the boiler now.
    expect(resetGroupName('heatPumpKw'), S.autoBoilerWarmtepompTitel);
    expect(resetGroupName('homeBattery'), S.grpDak);
    // "Thuis en weg" since review 5, §7 (r5-f).
    expect(resetGroupName('weekHome'), S.grpThuisWeg);
    expect(resetGroupName('quietHours'), S.grpThuisWeg);
    expect(resetGroupName('washerRunKwh'), S.grpApparaten);
    expect(resetGroupName('dryerProgramMinutes'), S.grpApparaten);
    expect(resetGroupName('away'), S.grpThuisWeg);
    expect(resetGroupName('evKwh'), S.autoBoilerTitel(car: true, boiler: true));
  });

  test('safe start: every key a user sets has a group', () {
    final s = utrecht()
      ..dynamicContract = true
      ..exportedKwhLastYear = 1000
      ..heatPumpKw = 2
      ..weekHome = List.filled(7, Settings.homeAllDay)
      ..awayFrom = '2026-12-01'
      ..awayUntil = '2026-12-05'
      ..quietHours = true
      ..washerRunKwh = 1.0
      ..homeBatteryKwh = 5;
    // Internal bookkeeping, not a setting the user sees.
    const internal = {
      'v', 'schema', 'calibration', 'calibrationAnsweredDay', 'calibrationV2',
      'yieldFactor', 'yieldFactorFor', 'yieldFactorDays',
      'lastCustomApplianceNo', 'openAsks', 'timersConfirmed',
      // update 4 (u4plan): bookkeeping beside timersConfirmed.
      'timerReachConfirmed',
    };
    for (final k in s.toJson().keys) {
      if (internal.contains(k)) continue;
      expect(resetGroupName(k), isNotNull, reason: k);
    }
  });
}
