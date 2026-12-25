// "Weer aan" on "Melding komt niet?": when the phone cannot store it,
// that is said and the pause stays, as on Today.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';

import 'helpers_clock.dart';

class _FalseStore extends InMemorySharedPreferencesStore {
  _FalseStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('not stored: said, nothing planned, the pause stays',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await atRoofTime(9, 0, () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final d = roofToday(s.tzName);
      final until = isoDay(DateTime(d.year, d.month, d.day + 2));
      s.quietUntil = until;
      await t.runAsync(s.save);
      var planned = 0;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: MeldingHulpScreen(settings: s, replan: () async => planned++),
      ));
      await _settle(t);
      SharedPreferencesStorePlatform.instance = _FalseStore();
      await t.tap(find.text(S.pauzeWeerAan));
      await _settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
      expect(s.quietUntil, until);
      expect(planned, 0);
    });
  });
}
