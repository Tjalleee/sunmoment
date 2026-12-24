// Fixer 12: Settings undo and memory after review findings: the undo of a
// run of − and + steps, the learned correction after a move, the yearly
// yield's stamp on an undo, and a second tap on "Weet ik niet".
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart' show CountryPicker;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show YearlyYieldField;

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'});

Future<void> _pump(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: SettingsScreen(settings: s)));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('a step after the bar timed out undoes to just before it',
      (t) async {
    final s = _utrecht();
    await _pump(t, s);
    await openPart(t, 'groep2');
    await t.tap(find.byTooltip(S.paneelMeer));
    await t.pumpAndSettle();
    expect(s.panels, 13);
    // The bar times out (ten seconds).
    await t.pump(const Duration(seconds: 12));
    await t.pumpAndSettle();
    expect(find.text(S.ongedaanMaken), findsNothing);
    await t.tap(find.byTooltip(S.paneelMeer));
    await t.pumpAndSettle();
    expect(s.panels, 14);
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(s.panels, 13, reason: 'not the 12 of an older run');
  });

  testWidgets('steps within one bar still undo to before the first',
      (t) async {
    final s = _utrecht();
    await _pump(t, s);
    await openPart(t, 'groep2');
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byTooltip(S.paneelMeer));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(s.panels, 14);
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(s.panels, 12);
  });

  Future<void> typeYearly(WidgetTester t, String v) async {
    final f = find.descendant(
        of: find.byType(YearlyYieldField), matching: find.byType(TextField));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.enterText(f, v);
    await t.pump();
  }

  Future<void> openDetails(WidgetTester t) async {
    await openPart(t, 'groep2');
    final more = find.byKey(const ValueKey('panelen_details'));
    if (more.evaluate().isNotEmpty) {
      await t.ensureVisible(more);
      await t.pumpAndSettle();
      await t.tap(more);
      await t.pumpAndSettle();
    }
  }

  testWidgets('the same yearly yield typed back keeps the correction',
      (t) async {
    final s = _utrecht()
      ..yearlyKwh = 3400
      ..calibration = 1.2;
    await _pump(t, s);
    await openDetails(t);
    await typeYearly(t, '3401');
    expect(s.calibration, 1.0);
    await typeYearly(t, '3400');
    expect(s.calibration, 1.2);
  });

  testWidgets('after a move the old correction does not come back',
      (t) async {
    final s = _utrecht()
      ..yearlyKwh = 3400
      ..calibration = 1.2;
    await _pump(t, s);
    await openDetails(t);
    // A move ("Nee, zelfde panelen") started the correction over.
    s.setPlace(Place('Perth', -31.95, 115.86, null, 'AU', 'Australia/Perth',
        null, null, null));
    s.calibration = 1.0;
    await typeYearly(t, '3401');
    await typeYearly(t, '3400');
    expect(s.calibration, 1.0);
  });

  test('restoreYearlyKwh keeps a stale yield stale', () {
    final s = _utrecht()..yearlyKwh = 3400;
    final kwp = s.yearlyKwhKwp;
    final at = s.yearlyKwhAt;
    s.panels = 20;
    expect(s.yearlyKwhForThesePanels, isFalse);
    s.restoreYearlyKwh(3400, kwp, at);
    expect(s.yearlyKwh, 3400);
    expect(s.yearlyKwhForThesePanels, isFalse);
    s.restoreYearlyKwh(null, kwp, at);
    expect(s.yearlyKwhKwp, isNull);
    expect(s.yearlyKwhAt, isNull);
  });

  testWidgets('"Weet ik niet" twice brings the size and level back',
      (t) async {
    final s = _utrecht()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 13.5
      ..homeBatteryLevelPct = 60
      ..homeBatteryLevelAtUtc = DateTime.now().toUtc();
    final at = s.homeBatteryLevelAtUtc;
    await _pump(t, s);
    await openDetails(t);
    final chip = find.byKey(const ValueKey('thuisbatterij_weetniet'));
    await t.ensureVisible(chip);
    await t.pumpAndSettle();
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(s.homeBatteryKwh, isNull);
    expect(s.homeBatteryLevelPct, isNull);
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(s.homeBatteryKwh, 13.5);
    expect(s.homeBatteryLevelPct, 60);
    expect(s.homeBatteryLevelAtUtc, at);
  });

  testWidgets('"Weet ik niet" without an earlier size starts at 5 kWh',
      (t) async {
    final s = _utrecht()..battery = BatteryKind.home;
    await _pump(t, s);
    await openDetails(t);
    final chip = find.byKey(const ValueKey('thuisbatterij_weetniet'));
    await t.ensureVisible(chip);
    await t.pumpAndSettle();
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(s.homeBatteryKwh, 5.0);
  });

  testWidgets('a change of country drops the own cheap hours, undo keeps them',
      (t) async {
    // A change of place takes the weekly message out of the shade.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async => call.method == 'initialize' ? true : null);
    const own = Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(23 * 60, 7 * 60)],
        currency: 'EUR');
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        contract: own);
    await _pump(t, s);
    await t.ensureVisible(find.text(S.grpPlaats));
    await t.tap(find.text(S.grpPlaats));
    await t.pumpAndSettle();
    t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('DE');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('zelfde_panelen')));
    await t.pumpAndSettle();
    expect(s.country, Country.de);
    expect(s.contract, isNull);
    expect(find.text(S.landGewijzigdPrijzen), findsOneWidget);
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(s.country, Country.nl);
    expect(s.contract, same(own));
  });
}
