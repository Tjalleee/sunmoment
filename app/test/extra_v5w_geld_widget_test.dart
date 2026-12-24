// Group W (round 5): money on the screens, as a reader sees it.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    useRegion(Country.nl);
    _prefs();
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('W9: the own result as every other sum writes it', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final s = Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        ownTariff: const OwnTariff(
            price: 0.2875, export: 0.0612, currency: 'EUR'));
    await withClock(Clock.fixed(DateTime(2026, 11, 27, 10)), () async {
      await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      final line = t.widget<Text>(find.byKey(const ValueKey('tarief_resultaat')));
      // 0,2875 − 0,0612 = 0,2263: "€ 0,23", as "Zo rekenen we" writes it.
      expect(line.data, S.tariefResultaat(S.moneyIso('EUR', '0,23')));
      expect(t.takeException(), isNull);
    });
  });
}
