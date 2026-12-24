// Fixer 13 (launch review, roof_group.dart): the plug-in battery says it
// does not count grid charging, as the home battery does (r32); back from
// "Alleen stekker" to the roof without a remembered tilt is not upright
// (r33); no second "Vul de grootte in" as a snackbar (r34); "te veel voor
// één richting" stays ten seconds (r30).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/fixer13_roof_group_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'helpers_settings.dart';

Settings _home({BatteryKind battery = BatteryKind.none, double? kwh}) =>
    Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'},
        ownTariff: const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR'),
        battery: battery,
        plugBatteryKwh: kwh);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _open(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await t.pumpWidget(_app(SettingsScreen(settings: s)));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
  await openPart(t, 'groep2');
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    plugBatteryEstimateEnabled = true;
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    plugBatteryEstimateEnabled = kPlugBatteryEstimate;
    usePlaceZone(null);
  });

  for (final dynamic_ in [true, false]) {
    testWidgets('r32: plug-in battery, grid charging note ($dynamic_)',
        (t) async {
      final s = _home(battery: BatteryKind.plug, kwh: 2)
        ..dynamicContract = dynamic_;
      await _open(t, s);
      expect(find.byKey(const ValueKey('stekkerbatterij_net')),
          dynamic_ ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('r34: choosing a battery without its size: no snackbar, '
      'the line under the size says it', (t) async {
    final s = _home();
    await _open(t, s);
    await _tap(t, find.text(S.batterijStekker).first);
    expect(s.battery, BatteryKind.plug);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byKey(const ValueKey('stekkerbatterij_zonder')),
        findsOneWidget);
  });

  testWidgets('r33: back to the roof without a remembered tilt: sloped',
      (t) async {
    final s = _home()
      ..plugInSolar = true
      ..tiltDeg = RoofPart.uprightTiltDeg
      ..panels = 2;
    await _open(t, s);
    await _tap(t, find.byKey(const ValueKey('panelen_details')));
    await _tap(t, find.text(S.panelenOpDak));
    expect(s.plugInSolar, isFalse);
    expect(s.tiltDeg, 35);
  });
}
