// Fixer 10: off-grid has no balcony chip (r26), a lower Wp floor at the
// grid (r35) and the move dialog says what "Nee" clears (r29).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  test('r35: at the grid the Wp per panel goes down to 100', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    expect(s.minWpPerPanel, 100);
  });

  test('r29: every language says what "same panels" clears', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.zelfdePanelenUitleg(batterij: true), isNotEmpty, reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });

  testWidgets('r26: off-grid offers no balcony set', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('iets_anders')));
    await t.tap(find.byKey(const ValueKey('iets_anders')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    // Only the roof is left: the choice of one is not shown at all.
    expect(find.byKey(const ValueKey('plek_roof')), findsNothing);
    expect(find.byKey(const ValueKey('plek_plugInOnly')), findsNothing);
    expect(find.byKey(const ValueKey('panelen_stepper')), findsOneWidget);
  });
}
