// Animation pass (27 November 2026, implementer 2): switching Vandaag and
// Morgen is one calm motion. The date cross-fades with the day below it,
// the chart's bars grow only the first time, and with "less movement" on
// the phone the switch is instant.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/vandaag_wissel_animatie_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, {bool still = false}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final now = roofToday();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    builder: still
        ? (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!)
        : null,
    home: TodayScreen(
      key: UniqueKey(),
      settings: _utrecht(),
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

Finder _dateText(DateTime day) => find.descendant(
    of: find.byKey(const ValueKey('dag_datum')),
    matching: find.text(S.datumLang(day)));

/// The bars' grow animation (day_cards.dart, _growUp).
final _growers = find.byWidgetPredicate((w) =>
    w is TweenAnimationBuilder<double> &&
    w.duration == const Duration(milliseconds: 300) &&
    w.curve == Curves.easeOutCubic);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    resetChartGrowForTest();
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
    newLookEnabled = false;
    resetChartGrowForTest();
  });

  testWidgets('the date cross-fades with the day, then one date',
      (t) async {
    await atRoofTime(9, 40, () async {
      await _open(t);
      final today = roofToday();
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      expect(_dateText(today), findsOneWidget);
      await t.tap(find.text(S.morgen).first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      // Mid-switch both dates are there, fading.
      expect(_dateText(today), findsOneWidget);
      expect(_dateText(tomorrow), findsOneWidget);
      await t.pump(const Duration(milliseconds: 300));
      expect(_dateText(today), findsNothing);
      expect(_dateText(tomorrow), findsOneWidget);
    });
  });

  testWidgets('less movement: the date and the day switch at once',
      (t) async {
    await atRoofTime(9, 40, () async {
      await _open(t, still: true);
      final today = roofToday();
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      await t.tap(find.text(S.morgen).first);
      await t.pump();
      expect(_dateText(today), findsNothing);
      expect(_dateText(tomorrow), findsOneWidget);
      // The tabs' fill changes at once too.
      final button =
          t.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>));
      expect(button.style?.animationDuration, Duration.zero);
    });
  });

  testWidgets('the bars grow the first time only, not on every tab',
      (t) async {
    newLookEnabled = true;
    await atRoofTime(9, 40, () async {
      await _open(t);
      await t.pump(const Duration(milliseconds: 400));
      expect(_growers, findsWidgets);
      await t.tap(find.text(S.morgen).first);
      await _settle(t);
      expect(_growers, findsNothing);
      await t.tap(find.text(S.vandaag).first);
      await _settle(t);
      expect(_growers, findsNothing);
    });
  });
}
