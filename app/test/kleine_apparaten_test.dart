// 9 December 2026 (owner: the app must work for everyone with panels):
// "Kleine apparaten" in Settings (e-bike, laptop, phone, tool batteries,
// robot mower), and on Today one line: "Je panelen geven van 11:00 tot
// 15:00 genoeg voor: e-bike, laptop." For a roof as for a balcony set;
// for a balcony set it takes the place of the balcony line.
//
//   cd app && TZ=UTC flutter test test/kleine_apparaten_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

final _day = DateTime(2027, 6, 14);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<TodayScreen> open(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
    final screen = TodayScreen(
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
          cloudFactorPerDay: List.filled(5, 1.0)),
    );
    await t.pumpWidget(_app(screen));
    await _settle(t);
    return screen;
  }

  Settings balcony({required int panels, Set<String>? appliances}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      plugInSolar: true,
      panels: panels,
      applianceIds: appliances ?? {'vaatwasser'});

  test('stored only when chosen, unknown ids dropped, in the registry', () {
    final s = Settings(placeName: 'X', lat: 52, lon: 5, smallDevices: {'laptop', 'ebike', 'toaster'});
    expect(s.smallDevices, {'laptop', 'ebike'});
    expect(s.toJson()['smallDevices'], ['ebike', 'laptop']);
    expect(Settings(placeName: 'X', lat: 52, lon: 5).toJson().containsKey('smallDevices'), isFalse);
    final back = Settings.fromJson(s.toJson());
    expect(back.smallDevices, {'ebike', 'laptop'});
    expect(settingsRegistry.any((k) => k.key == 'smallDevices'), isTrue);
  });

  testWidgets('balcony set with e-bike and laptop: one line names them',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 2, appliances: {})
              ..smallDevices.addAll({'ebike', 'laptop', 'phone'}));
            final f = find.byKey(const ValueKey('kleine_apparaten'));
            expect(f, findsOneWidget);
            final text = t.widget<Text>(f).data!;
            expect(text, startsWith('Je panelen geven van '));
            expect(text, contains('genoeg voor: '));
            expect(text, contains('telefoon of powerbank'));
            // One message, not two.
            expect(find.byKey(const ValueKey('balkon_moment')), findsNothing);
          }, date: _day));

  testWidgets('a roof may use it too', (t) => atRoofTime(7, 0, () async {
        await open(t, balcony(panels: 10, appliances: {})
          ..plugInSolar = false
          ..smallDevices.addAll({'ebike', 'laptop'}));
        final f = find.byKey(const ValueKey('kleine_apparaten'));
        expect(f, findsOneWidget);
        final text = t.widget<Text>(f).data!;
        expect(text, contains('e-bike, laptop'));
      }, date: _day));

  testWidgets('nothing chosen: a roof shows no such line',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 10, appliances: {})
              ..plugInSolar = false);
            expect(find.byKey(const ValueKey('kleine_apparaten')),
                findsNothing);
          }, date: _day));

  testWidgets('Settings: a box per device, with "±" watts', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = balcony(panels: 2);
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('groep3')));
    await t.pumpAndSettle();
    await openPart(t, 'groep3');
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('klein_ebike')));
    await t.pumpAndSettle();
    expect(find.text(S.kleineApparatenVraag), findsOneWidget);
    expect(find.text(S.kleinApparaatWatt(100, 250)), findsOneWidget);
    expect(S.kleinApparaatWatt(100, 250), contains('100\u2060–\u2060250'));
    await t.tap(find.byKey(const ValueKey('klein_ebike')));
    await t.pumpAndSettle();
    expect(s.smallDevices, {'ebike'});
  });
}
