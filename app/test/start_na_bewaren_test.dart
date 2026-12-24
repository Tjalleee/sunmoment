// Onboarding: what happens after the settings are saved. A failure in
// the steps after the save (the trial's store) never keeps the user on
// the start screen; a save that answers false is said, not lost; a
// tariff preset of another place is forgotten.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/theme.dart';

/// A store that answers false on every write, without an error.
class _FalseStore extends InMemorySharedPreferencesStore {
  _FalseStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

/// The other store (the trial's state) throws on every write.
final class _BrokenAsync extends InMemorySharedPreferencesAsync {
  _BrokenAsync() : super.empty();
  @override
  Future<bool> setString(
          String key, String value, SharedPreferencesOptions options) =>
      Future.error(Exception('disk'));
  @override
  Future<bool> setBool(
          String key, bool value, SharedPreferencesOptions options) =>
      Future.error(Exception('disk'));
  @override
  Future<bool> setInt(String key, int value, SharedPreferencesOptions options) =>
      Future.error(Exception('disk'));
  @override
  Future<bool> setStringList(
          String key, List<String> value, SharedPreferencesOptions options) =>
      Future.error(Exception('disk'));
}

Widget _app(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<Settings?> _start(WidgetTester t, void Function() before) async {
  t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  Settings? done;
  await t.pumpWidget(_app(OnboardingScreen(onFinished: (s) => done = s)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('panelen_ja')));
  await t.pumpAndSettle();
  await t.tap(find.text(S.verder));
  await t.pumpAndSettle();
  await t.tap(find.byType(TextField).first);
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).first, 'Utrecht');
  await t.pumpAndSettle();
  await t.tap(find.text('Utrecht').last);
  await t.pumpAndSettle();
  before();
  await t.tap(find.text(find.text(S.zonderMelding).evaluate().isNotEmpty
      ? S.zonderMelding
      : S.klaar));
  await _settle(t);
  return done;
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  testWidgets('saved, but the trial cannot be stored: still on to Today',
      (t) async {
    final done = await _start(t, () {
      SharedPreferencesAsyncPlatform.instance = _BrokenAsync();
    });
    expect(done, isNotNull);
  });

  testWidgets('a save that answers false is said; no Today', (t) async {
    final done = await _start(t, () {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesStorePlatform.instance = _FalseStore();
    });
    expect(done, isNull);
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    // Lux round: the bar lies over the button; it has its own "Opnieuw".
    expect(find.byKey(const ValueKey('bewaren_opnieuw')), findsOneWidget);
  });

  testWidgets('a save that fails is said on iPhone too (VoiceOver)',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    debugAnnounced = [];
    try {
      await _start(t, () {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesStorePlatform.instance = _FalseStore();
      });
      expect(debugAnnounced, contains(S.bewarenMislukt));
    } finally {
      debugAnnounced = null;
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('a tariff preset of another place is forgotten', () {
    const c = Contract(kind: ContractKind.timeOfUse, preset: 'geen_preset_hier');
    final nl = Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(contractKeptAt(c, nl.tariffPlace), isNull);
    expect(contractKeptAt(null, nl.tariffPlace), isNull);
  });
}
