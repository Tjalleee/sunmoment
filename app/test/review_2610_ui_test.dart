// Screen fixes from the critical review of 26 October 2026.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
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

Future<void> _open(WidgetTester t, Settings s,
    {Map<String, Object> prefs = const {}}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(prefs);
  final now = roofToday(s.tzName);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

Settings _utrecht(Set<String> ids) => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: ids);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  // Pinned at noon on the roof's clock (logic round 2): the days left
  // count calendar days, so a start 19 days and 1 hour back fell on the
  // day before between 00:00 and 01:00, and the test said "Nog 1 dag".
  testWidgets('the last trial days say so, with the way to buy',
      (t) => atRoofTime(12, 0, () async {
    final start = clock.now()
        .toUtc()
        .subtract(const Duration(days: 19, hours: 1));
    await _open(t, _utrecht({'wasmachine'}),
        prefs: {'access_trial_start_utc': start.toIso8601String()});
    expect(find.text(S.proefBijnaOm(2)), findsOneWidget);
    // A one-line banner with the buy button (review of 27 October 2026).
    expect(find.widgetWithText(FilledButton, S.koopKnop(null)),
        findsOneWidget);
  }));

  testWidgets('no trial card early in the trial', (t) async {
    await _open(t, _utrecht({'wasmachine'}), prefs: {
      'access_trial_start_utc': clock.now().toUtc().toIso8601String()
    });
    expect(find.text(S.proefBijnaOm(2)), findsNothing);
  });

  testWidgets('no appliances: one tap to choose them', (t) async {
    await _open(t, _utrecht({}));
    expect(find.text(S.apparatenKiezen), findsOneWidget);
  });

  // Pinned in the morning on the roof's clock: there is a run to log.
  testWidgets('"Aangezet" can be taken back',
      (t) => atRoofTime(8, 0, () async {
    await _open(t, _utrecht({'wasmachine'}));
    // The washer's timer is set now: "Timer gezet".
    final button = find.widgetWithText(FilledButton, S.timerGezet);
    await t.tap(button.first);
    await _settle(t);
    final day = roofToday();
    expect((await t.runAsync(SunLog.load))!.isLogged(day, 'wasmachine'),
        isTrue);
    // The card itself is the way back now (the snackbar says it too).
    await t.tap(find.descendant(
        of: find.byType(Card), matching: find.text(S.ongedaanMaken)));
    await _settle(t);
    expect((await t.runAsync(SunLog.load))!.isLogged(day, 'wasmachine'),
        isFalse);
    expect(find.widgetWithText(FilledButton, S.timerGezet), findsWidgets);
  }));

  test('tomorrow waits while a late run may still start', () {
    final end = DateTime.utc(2026, 6, 1, 14);
    final after = end.add(const Duration(minutes: 5));
    expect(
        TodayScreen.tomorrowFirst(
            windowEndUtc: end,
            nowUtc: after,
            wallHour: 16,
            tomorrowHasForecast: true),
        isTrue);
    expect(
        TodayScreen.tomorrowFirst(
            windowEndUtc: end,
            nowUtc: after,
            wallHour: 16,
            tomorrowHasForecast: true,
            runsLeft: true),
        isFalse);
  });
}
