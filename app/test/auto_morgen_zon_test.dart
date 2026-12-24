// Audit of 9 December 2026, error 5 (internal notes
// §3): on a grey day the car's line on the cheap hours said to charge it
// tonight, also when tomorrow's sun gives the car a good part of it. Now
// the line adds what tomorrow's roof gives the car, but only where that
// can count: the car must be full only after tomorrow's sun window, or the
// user said it is home in the daytime. Needed before the window and not
// said to be home: nothing changes.
//
//   cd app && TZ=UTC flutter test test/auto_morgen_zon_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/flex_card.dart';

import 'helpers_clock.dart';

// A Monday in June: a long, clear tomorrow.
final _day = DateTime(2027, 6, 14);

Settings _home({EvHome home = EvHome.daily, int ready = 7, int kwh = 30}) =>
    Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 16,
    applianceIds: {'wasmachine'},
    evPhases: 1,
    evKwh: kwh,
    evReadyHour: ready,
    evHome: home)
  ..contract = const Contract(
      kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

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

  /// The car's line on Today, at 18:00 on a grey day before a clear one.
  Future<String> carLine(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
    await t.pumpWidget(_app(TodayScreen(
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
          cloudFactorPerDay: const [0.1, 1.0, 1.0, 1.0, 1.0]),
    )));
    await _settle(t);
    final card = find.byType(FlexCard);
    expect(card, findsOneWidget);
    return [
      for (final e
          in find.descendant(of: card, matching: find.byType(Text)).evaluate())
        (e.widget as Text).data ?? '',
    ].join('\n');
  }

  final morgen = S.autoMorgenZon('X').split('X').first;

  testWidgets('home in the daytime: tonight only what the morning needs',
      (t) => atRoofTime(18, 0, () async {
            final line = await carLine(t, _home());
            expect(line, contains(morgen));
            // The line on the cheap hours stays.
            expect(line, contains('07:00'));
            expect(line, contains(S.autoMorgenZon('X').split('. ').last));
          }, date: _day));

  testWidgets('"varies" and full at 07:00: nothing changes',
      (t) => atRoofTime(18, 0, () async {
            final line = await carLine(t, _home(home: EvHome.varies));
            expect(line, isNot(contains(morgen)));
            expect(line, contains('07:00'));
          }, date: _day));

  testWidgets('"varies" but full only at 20:00, after the sun: the sun counts',
      (t) => atRoofTime(21, 0, () async {
            final line =
                await carLine(t, _home(home: EvHome.varies, ready: 20));
            expect(line, contains(morgen));
          }, date: _day));

  testWidgets('in the morning (before noon) nothing changes',
      (t) => atRoofTime(9, 0, () async {
            final line = await carLine(t, _home());
            expect(line, isNot(contains(morgen)));
          }, date: _day));

  testWidgets('full at 18:00 today, at 14:00: not tomorrow\'s sun',
      (t) => atRoofTime(14, 0, () async {
            final line = await carLine(t, _home(ready: 18));
            expect(line, isNot(contains(morgen)));
          }, date: _day));

  testWidgets('too short: no "tomorrow\'s sun" after it',
      (t) => atRoofTime(18, 0, () async {
            final line = await carLine(t, _home(kwh: 200));
            expect(line, contains(S.autoTeKortPast('X', 'Y').split('X').first));
            expect(line, isNot(contains(morgen)));
          }, date: _day));

  testWidgets('review 8.19.1: hourly contract without prices: the car says so',
      (t) => atRoofTime(18, 0, () async {
            t.view.physicalSize = const Size(1080, 6000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            final s = _home()
              ..contract = const Contract(kind: ContractKind.dynamic)
              ..dynamicContract = true;
            await t.pumpWidget(_app(TodayScreen(
              settings: s,
              weather: FakeWeatherSource(
                  firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
                  cloudFactorPerDay: const [0.1, 1.0, 1.0, 1.0, 1.0]),
            )));
            await _settle(t);
            expect(find.textContaining(S.autoPrijzenNogNiet), findsWidgets);
          }, date: _day));
}
