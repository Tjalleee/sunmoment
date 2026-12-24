// Small fixes from the research of 28 October 2026 (§2.15): the app opens
// on Morgen after today's window (also coming back to it), one place for
// "Deel met huisgenoot", one word for a grey day.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, List<double> clouds,
    {bool autoTomorrow = false}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final today = roofToday();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
      autoTomorrow: autoTomorrow,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(today.year, today.month, today.day),
          cloudFactorPerDay: clouds),
    ),
  ));
  await _settle(t);
}

int _tab(WidgetTester t) => t
    .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
    .selected
    .single;

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    dayShareEnabled = true;
  });
  tearDown(() {
    dayShareEnabled = false;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('open on Morgen after today\'s window', () {
    testWidgets('opened in the evening', (t) async {
      await atRoofTime(20, 0, () async {
        await _open(t, const [1.0, 1.0, 1.0], autoTomorrow: true);
        expect(_tab(t), 1);
      });
    });

    testWidgets('Vandaag chosen in the morning, back in the evening: Morgen',
        (t) async {
      await atRoofTime(9, 40, () async {
        await _open(t, const [1.0, 1.0, 1.0], autoTomorrow: true);
        expect(_tab(t), 0);
        // A choice (or a tap on the morning message) in the morning.
        await t.tap(find.text(S.morgen).first);
        await _settle(t);
        await t.tap(find.text(S.vandaag).first);
        await _settle(t);
        expect(_tab(t), 0);
      });
      final today = roofToday();
      await withClock(
          Clock.fixed(placeToUtc(
              DateTime(today.year, today.month, today.day, 20))), () async {
        // Android brings the app back (the screen was kept alive).
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await _settle(t);
        expect(_tab(t), 1);
      });
    });

    testWidgets('Vandaag chosen in the evening stays', (t) async {
      await atRoofTime(20, 0, () async {
        await _open(t, const [1.0, 1.0, 1.0], autoTomorrow: true);
        expect(_tab(t), 1);
        await t.tap(find.text(S.vandaag).first);
        await _settle(t);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await _settle(t);
        expect(_tab(t), 0);
      });
    });
  });

  group('"Deel met huisgenoot" in the day card\'s head', () {
    testWidgets('a sunny day', (t) async {
      await atRoofTime(9, 40, () async {
        await _open(t, const [1.0, 1.0, 1.0]);
        final share = find.byTooltip(S.deelKnop);
        expect(share, findsOneWidget);
        // Level with the verdict, above the window.
        final verdict = find.text(S.zonnig);
        expect((t.getCenter(share).dy - t.getCenter(verdict).dy).abs(),
            lessThan(16));
      });
    });

    testWidgets('a grey day', (t) async {
      await atRoofTime(9, 40, () async {
        await _open(t, const [0.05, 0.05, 0.05, 1.0, 1.0, 1.0]);
        final share = find.byTooltip(S.deelKnop);
        expect(share, findsOneWidget);
        final verdict = find.text(S.weinigZon);
        expect((t.getCenter(share).dy - t.getCenter(verdict).dy).abs(),
            lessThan(16));
      });
    });
  });

  test('one word for a grey day: the card and the strip agree', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.weinigZon.toLowerCase(),
          contains(s.dagKort(DayVerdict.weinigZon).toLowerCase()),
          reason: l.name);
    }
  });
}
