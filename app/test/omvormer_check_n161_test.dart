// Review-N161 (15 December 2026): the own inverter number far from the
// panels' total gets a question under the field; the number itself is
// used as typed.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/omvormer_check_n161_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

/// 10 panels of the app's default size.
Settings _roof({double? inverterKw, int panels = 10}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: panels)
      ..inverterKw = inverterKw;

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
  });

  group('Settings.inverterCheck', () {
    test('nothing to say without an own number or within 0.5–1.5 times',
        () {
      final s = _roof();
      expect(s.inverterCheck, isNull);
      final kwp = s.inverterPanelsKwp;
      expect(kwp, greaterThan(0));
      for (final f in [0.5, 0.8, 1.0, 1.2, 1.5]) {
        expect((_roof()..inverterKw = kwp * f).inverterCheck, isNull,
            reason: '$f');
      }
    });

    test('a slip of the comma or watts as kW: much more', () {
      final s = _roof();
      expect((s..inverterKw = s.inverterPanelsKwp * 10).inverterCheck,
          InverterCheck.muchMore);
      expect((s..inverterKw = s.inverterPanelsKwp * 1.6).inverterCheck,
          InverterCheck.muchMore);
    });

    test('far below the panels: much less', () {
      final s = _roof();
      expect((s..inverterKw = s.inverterPanelsKwp * 0.1).inverterCheck,
          InverterCheck.muchLess);
    });

    test('not for a balcony set, off-grid or without panels', () {
      final plug = _roof(inverterKw: 30)..plugInSolar = true;
      expect(plug.inverterCheck, isNull);
      final none = _roof(inverterKw: 30, panels: 0);
      expect(none.inverterCheck, isNull);
    });

    test('plug-in parts next to a roof do not count for the roof inverter',
        () {
      final s = _roof()
        ..roofParts = [
          const RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 10),
          const RoofPart(
              azimuthDeg: 180, tiltDeg: 90, panels: 2, plugIn: true),
        ];
      expect(s.inverterPanelsKwp, closeTo(10 * s.wpPerPanel / 1000, 1e-9));
    });
  });

  test('every language names the panels\' total in both notes', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.omvormerVeelMeer('6,4 kWp'),
        S.omvormerVeelMinder('6,4 kWp'),
      ]) {
        expect(t, contains('6,4'), reason: l.name);
        expect(t.length, greaterThan(30), reason: l.name);
      }
      expect(S.omvormerVeelMeer('x'), isNot(S.omvormerVeelMinder('x')),
          reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  testWidgets('the note shows under the field and follows the number',
      (t) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final s = _roof();
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s)));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await openPart(t, 'groep2');
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('panelen_details')));
    await t.tap(find.byKey(const ValueKey('panelen_details')));
    await t.pumpAndSettle();
    final field = find.descendant(
        of: find.byKey(const ValueKey('detail_omvormer')),
        matching: find.byType(TextField));
    expect(find.byKey(const ValueKey('omvormer_check')), findsNothing);
    // 10 panels of a few hundred Wp; "29" is far above them.
    await t.enterText(field, '29');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('omvormer_check')), findsOneWidget);
    expect(find.textContaining('veel meer dan je panelen'), findsOneWidget);
    expect(s.inverterKw, 29, reason: 'the number is used as typed');
    // A sensible number: the note goes.
    final ok = (s.inverterPanelsKwp * 10).round() / 10;
    await t.enterText(field, '$ok'.replaceAll('.', ','));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('omvormer_check')), findsNothing);
  });
}
