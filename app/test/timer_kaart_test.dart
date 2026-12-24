// The timer questions moved from the setup to under the first plan.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

void main() {
  test('older setups count as answered; new ones are saved as they are', () {
    final old = Settings.fromJson(
        {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
    expect(old.timersConfirmed, isTrue);
    final fresh = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, timersConfirmed: false);
    expect(Settings.fromJson(fresh.toJson()).timersConfirmed, isFalse);
  });

  testWidgets('asked under the plan, changes it, and goes away', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final now = roofToday();
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'},
        timersConfirmed: false);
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
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    expect(find.text(S.timerVraag), findsOneWidget);
    // Review 6, §4.2 (R6-D1): nothing chosen beforehand, the choices
    // under each other; stored with the button.
    await t.tap(find.byKey(const ValueKey('timer_wasmachine_none')));
    await settle();
    expect(s.timersConfirmed, isFalse);
    await t.tap(find.text(S.opslaan));
    await settle();
    expect(s.timersConfirmed, isTrue);
    expect(s.washerTimerKind, TimerKind.none);
    expect(find.text(S.timerVraag), findsNothing);
  });
}
