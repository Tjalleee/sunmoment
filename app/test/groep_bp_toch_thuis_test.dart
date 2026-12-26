// One day at home off the usual rhythm: "Vandaag is er wel iemand thuis"
// (HomeRhythm.homeDays) and its button and line on Today.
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

final _day = DateTime(2027, 6, 14); // a Monday

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  test('one day only; the rhythm stays; past days go; kept in the JSON', () {
    final week = [17, 17, 17, 17, 17, -1, -1];
    final r = HomeRhythm(weekHome: week, someoneHome: false)
        .withHomeDay(_day, true, localToday: _day);
    expect(r.homeOn(_day), isTrue);
    expect(r.homecomingOn(_day), isNull);
    expect(r.homeOn(DateTime(2027, 6, 15)), isFalse);
    expect(r.homecomingOn(DateTime(2027, 6, 21)), 17);
    expect(r, isNot(HomeRhythm(weekHome: week, someoneHome: false)));

    final tomorrow = DateTime(2027, 6, 15);
    final next = r.withHomeDay(tomorrow, true, localToday: tomorrow);
    expect(next.homeDays, {'2027-06-15'});
    expect(next.withHomeDay(tomorrow, false, localToday: tomorrow).homeDays,
        isEmpty);

    final s = Settings(placeName: 'X', lat: 52, lon: 5, someoneHome: false);
    expect(s.toJson().containsKey('homeDays'), isFalse);
    s.rhythm = r;
    expect(s.toJson()['homeDays'], ['2027-06-14']);
    expect(Settings.fromJson(s.toJson()).homeOn(_day), isTrue);
    expect(HomeRhythm.fromJson({'homeDays': 'x'}).homeDays, isEmpty);
    expect(
        HomeRhythm.fromJson({
          'homeDays': [3, '2027', '2027-06-14']
        }).homeDays,
        {'2027-06-14'});
  });

  group('on Today', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    Future<Settings> open(WidgetTester t, Set<String> ids,
        {bool home = false}) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: true,
          panels: 14,
          someoneHome: home,
          timersConfirmed: true,
          applianceIds: ids);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
              cloudFactorPerDay: List.filled(5, 1.0)),
        ),
      ));
      await _settle(t);
      return s;
    }

    final button = find.byKey(const ValueKey('toch_thuis'));
    final line = find.byKey(const ValueKey('toch_thuis_aan'));

    testWidgets('only a dryer, nobody home: one tap plans it, and back',
        (t) => atRoofTime(8, 0, () async {
              final s = await open(t, {'wasdroger'});
              expect(find.text(S.gedaan), findsNothing);
              await t.tap(button);
              await _settle(t);
              expect(s.homeOn(_day), isTrue);
              expect(s.someoneHome, isFalse);
              expect(line, findsOneWidget);
              expect(button, findsNothing);
              expect(find.text(S.applianceName('wasdroger')), findsWidgets);
              await t.tap(find.byKey(const ValueKey('toch_thuis_terug')));
              await _settle(t);
              expect(s.homeOn(_day), isFalse);
              expect(line, findsNothing);
              expect(button, findsOneWidget);
            }, date: _day));

    testWidgets('with a plan the button is under "Meer details"',
        (t) => atRoofTime(8, 0, () async {
              final s = await open(t, {'wasmachine', 'wasdroger'});
              expect(button, findsNothing);
              await t.tap(find.text(S.meerDetails).first);
              await _settle(t);
              await t.tap(button);
              await _settle(t);
              await _settle(t);
              expect(s.homeOn(_day), isTrue);
              expect(button, findsNothing);
              expect(line, findsOneWidget);
            }, date: _day));

    testWidgets('home already, or only timers: not offered',
        (t) => atRoofTime(8, 0, () async {
              for (final (ids, home) in [
                ({'wasmachine', 'wasdroger'}, true),
                ({'wasmachine'}, false),
              ]) {
                await open(t, ids, home: home);
                await t.tap(find.text(S.meerDetails).first);
                await _settle(t);
                expect(button, findsNothing);
                await t.pumpWidget(const SizedBox());
              }
            }, date: _day));
  });
}
