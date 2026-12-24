// Fixer 17 (r39, r40): Settings → Apparaten asks the timer with the same
// five answers as Today's card. "Weet ik niet" shows as picked when it is
// stored, can be picked there, and "Geen timer" clears it. The help
// "Hoe zie ik dat aan mijn machine?" sits under the first machine.
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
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
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('groep3')));
    await t.pumpAndSettle();
    await openPart(t, 'groep3');
    await t.pumpAndSettle();
  }

  Finder inApparaten(Finder f) =>
      find.descendant(of: find.byKey(const ValueKey('groep3')), matching: f);

  Future<void> tap(WidgetTester t, String label) async {
    final f = inApparaten(find.text(label)).first;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('"Weet ik niet" in Settings: shown, picked, cleared',
      (t) async {
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'},
        timerUnknownIds: {'wasmachine'})
      ..washerTimerKind = TimerKind.none;
    await pump(t, s);
    expect(inApparaten(find.text(S.tariefWeetNiet)), findsWidgets);
    expect(inApparaten(find.byKey(const ValueKey('timer_hulp_knop'))),
        findsOneWidget);

    // "Geen timer" now really means no timer.
    await tap(t, S.timerGeen);
    expect(s.washerTimerKind, TimerKind.none);
    expect(s.timerUnknownIds, isEmpty);

    // And "Weet ik niet" can be picked here too.
    await tap(t, S.tariefWeetNiet);
    expect(s.washerTimerKind, TimerKind.none);
    expect(s.timerUnknownIds, {'wasmachine'});

    // A real timer replaces it.
    await tap(t, S.timerKlaarOver);
    expect(s.washerTimerKind, TimerKind.readyIn);
    expect(s.timerUnknownIds, isEmpty);
  });

  testWidgets('the dishwasher that follows the washer follows its answer',
      (t) async {
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine', 'vaatwasser'});
    await pump(t, s);
    expect(s.dishwasherTimerKind, isNull);
    await tap(t, S.tariefWeetNiet);
    expect(s.timerUnknownIds, {'wasmachine', 'vaatwasser'});
    await tap(t, S.timerGeen);
    expect(s.timerUnknownIds, isEmpty);
  });
}
