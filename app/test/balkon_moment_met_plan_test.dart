// 9 December 2026 (owner: the app must work for everyone with panels,
// also the many German balcony sets): "Je set geeft tussen … meer dan je
// huis gebruikt. Goed moment voor: opladen …" came only on days without a
// plan. Now also on a day with a plan, from what the plan's runs leave,
// when that stretch lies apart from the runs (no second message about the
// machines' own hours).
//
//   cd app && TZ=UTC flutter test test/balkon_moment_met_plan_test.dart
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
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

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

  testWidgets('a day with a plan: the line for the hours the runs leave',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 6));
            // The plan is there (a run on the sun) …
            expect(find.textContaining(S.applianceName('vaatwasser')),
                findsWidgets);
            // … and the balcony line too, once.
            expect(find.byKey(const ValueKey('balkon_moment')),
                findsOneWidget);
            // Its stretch starts after the dishwasher's run (09:00–11:30
            // here): the run's hours are the machine's.
            final text = t
                .widget<Text>(find.byKey(const ValueKey('balkon_moment')))
                .data!;
            final from = RegExp(r'\d\d:\d\d').firstMatch(text)!.group(0)!;
            expect(from.compareTo('11:30') >= 0, isTrue, reason: text);
          }, date: _day));

  testWidgets('a day without a plan keeps its line',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 2, appliances: {}));
            expect(find.byKey(const ValueKey('balkon_moment')),
                findsOneWidget);
          }, date: _day));

  testWidgets('a roof (no balcony set) shows no such line',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 10)..plugInSolar = false);
            expect(find.byKey(const ValueKey('balkon_moment')),
                findsNothing);
          }, date: _day));

  // A set too small for a stretch of its own: one honest line instead of
  // silence; a larger set keeps the line with the hours.
  testWidgets('a small set: "gebruikt je huis al zelf"',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 1, appliances: {}));
            expect(find.byKey(const ValueKey('balkon_zelf')), findsOneWidget);
            expect(find.text(S.balkonAllesZelf), findsOneWidget);
            expect(find.byKey(const ValueKey('balkon_moment')), findsNothing);
          }, date: _day));

  testWidgets('a larger set: the moment, not "al zelf"',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 2, appliances: {}));
            expect(find.byKey(const ValueKey('balkon_moment')),
                findsOneWidget);
            expect(find.byKey(const ValueKey('balkon_zelf')), findsNothing);
          }, date: _day));

  testWidgets('a roof never shows "al zelf"',
      (t) => atRoofTime(7, 0, () async {
            await open(t, balcony(panels: 1, appliances: {})..plugInSolar = false);
            expect(find.byKey(const ValueKey('balkon_zelf')), findsNothing);
          }, date: _day));

  // 11 December 2026: after today's sunny stretch, no "al zelf".
  testWidgets('after the stretch: no line, not "al zelf"',
      (t) => atRoofTime(19, 0, () async {
            await open(t, balcony(panels: 2, appliances: {}));
            expect(find.byKey(const ValueKey('balkon_zelf')), findsNothing);
            expect(find.byKey(const ValueKey('balkon_moment')), findsNothing);
          }, date: _day));

  test('balkonMoment names no vacuum cleaner', () {
    for (final l in [AppLanguage.nl, AppLanguage.en]) {
      useLanguage(l);
      final text = S.balkonMoment('11:00', '15:00', S.watt(300));
      expect(text.contains('stofzuig') || text.contains('vacuum'), isFalse,
          reason: text);
    }
    useLanguage(AppLanguage.nl);
  });
}
