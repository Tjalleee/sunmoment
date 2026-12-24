// Fixer 15 (review 42): a change under "Meer details" in Settings
// (programme length, kWh per run, dryer type) does not confirm the
// guessed timer, so the timer question on Today stays.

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

import 'helpers_settings.dart' show openApplianceDetails, openPart;
import 'helpers_icon.dart';

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('details change keeps the timer question open', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine', 'wasdroger'},
        timersConfirmed: false);
    expect(timerUnknown(s), isTrue);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: SettingsScreen(settings: s),
    ));
    await t.pumpAndSettle();
    await openPart(t, 'groep3');
    await t.pumpAndSettle();
    await openApplianceDetails(t);
    final washer = find.byKey(const ValueKey('kwh_wasmachine'));
    await t.ensureVisible(washer);
    await t.tap(
        find.descendant(of: washer, matching: findIcon(Icons.remove)));
    await t.pumpAndSettle();
    expect(s.washerRunKwh, closeTo(0.6, 1e-9));
    final program = find.byKey(const ValueKey('programma_duur')).first;
    await t.ensureVisible(program);
    await t.tap(find.descendant(of: program, matching: findIcon(Icons.add)));
    await t.pumpAndSettle();
    expect(s.washerProgramMinutes, 135); // 4.9.1: from the shown 2 hours
    final hp = find.byKey(const ValueKey('droger_warmtepomp'));
    await t.ensureVisible(hp);
    await t.tap(hp);
    await t.pumpAndSettle();
    expect(s.dryerRunKwh, Settings.heatPumpDryerKwh);
    // None of these answered the timer question.
    expect(s.timersConfirmed, isFalse);
    expect(timerUnknown(s), isTrue);
    expect(t.takeException(), isNull);
  });
}
