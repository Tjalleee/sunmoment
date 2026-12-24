// The coming days ("Morgen en de komende dagen"), December 2026:
//   3.12.1 no "beste" when the card gives no advice to wait;
//   3.20.1 "meeste zon" on the sunniest day at home;
//   3.17.1 the widget's day to wait for keeps the reserve;
//   3.13.1 the polar night: the sun does not rise;
//   3.14.1 tomorrow's chevron in the rows (large text).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/weekvoorspelling_2026_12_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/widget_texts.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/week_strip.dart';

Settings _town({double lat = 52.1, double lon = 5.1}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: lat,
    lon: lon,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

DayOutlook _d(DateTime first, int i, DayVerdict v, double kwh,
        {double? wash}) =>
    DayOutlook(
        day: DateTime(first.year, first.month, first.day + i),
        index: i,
        hasForecast: true,
        fromUtc: kwh > 0 ? DateTime.utc(first.year, first.month, first.day + i, 10) : null,
        toUtc: kwh > 0 ? DateTime.utc(first.year, first.month, first.day + i, 12) : null,
        verdict: v,
        blockKwh: kwh,
        washKwh: wash);

Future<String> _strip(WidgetTester t, WeekOutlook week, Settings s,
    {double scale = 1}) async {
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final handle = t.ensureSemantics();
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
            body: ListView(children: [
          WeekStrip(
              week: week,
              tab: 0,
              onTomorrow: () {},
              settings: s,
              onHabitsChanged: () {}),
        ])),
      )));
  await t.pump();
  final labels = [
    for (final e in t.widgetList<Semantics>(find.byType(Semantics)))
      e.properties.label ?? '',
  ].join('\n');
  final texts = t
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
      .join('\n');
  handle.dispose();
  return '$labels\n$texts';
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 14; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Today's screen on a grey Wednesday with a sunny Thursday: the strip's
/// texts and labels.
Future<String> _today(WidgetTester t, Settings s) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  resetForecastFetch();
  final day = DateTime(2026, 11, 18);
  return withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 9))),
      () async {
    await Access.startTrialIfNeeded();
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final handle = t.ensureSemantics();
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl', 'NL')],
        locale: const Locale('nl', 'NL'),
        home: TodayScreen(
            key: UniqueKey(),
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: const [0.05, 1.0, 0.05, 0.05, 0.05, 0.05]))));
    await _settle(t);
    final strip = find.byType(WeekStrip);
    expect(strip, findsOneWidget);
    final labels = [
      for (final e in t.widgetList<Semantics>(
          find.descendant(of: strip, matching: find.byType(Semantics))))
        e.properties.label ?? '',
    ].join('\n');
    final texts = t
        .widgetList<Text>(
            find.descendant(of: strip, matching: find.byType(Text)))
        .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
        .join('\n');
    handle.dispose();
    return '$labels\n$texts';
  });
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });

  group('3.12.1 no "beste" without advice to wait', () {
    testWidgets('a grey day with advice to wait marks "beste"', (t) async {
      expect(await _today(t, _town()), contains(S.besteLabel));
    });

    testWidgets('timing saves nothing: no "beste"', (t) async {
      final s = _town()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.30, currency: 'EUR');
      expect(s.timingQuiet, isTrue);
      expect(await _today(t, s), isNot(contains(S.besteLabel)));
    });

    testWidgets('a day away: no "beste"', (t) async {
      final s = _town()
        ..awayFrom = '2026-11-17'
        ..awayUntil = '2026-11-18';
      expect(await _today(t, s), isNot(contains(S.besteLabel)));
    });
  });

  testWidgets('3.20.1 "meeste zon" moves on to the sunniest day at home',
      (t) async {
    final first = DateTime(2026, 11, 18);
    final week = WeekOutlook(floorKwh: 1, days: [
      _d(first, 0, DayVerdict.zonnig, 5.0, wash: 0.6),
      _d(first, 1, DayVerdict.wisselend, 1.0, wash: 0.2),
      _d(first, 2, DayVerdict.zonnig, 8.0, wash: 0.8),
      _d(first, 3, DayVerdict.zonnig, 6.0, wash: 0.7),
      _d(first, 4, DayVerdict.wisselend, 1.0, wash: 0.2),
      _d(first, 5, DayVerdict.wisselend, 1.0, wash: 0.2),
    ]);
    // Away on the sunniest day (the 20th).
    final s = _town()
      ..awayFrom = '2026-11-20'
      ..awayUntil = '2026-11-20';
    final shown = await _strip(t, week, s);
    expect(shown, contains(S.meesteZon));
    final top = [
      for (final e in t.widgetList<Semantics>(find.byType(Semantics)))
        if ((e.properties.label ?? '').contains(S.meesteZon))
          e.properties.label!,
    ];
    expect(top, isNotEmpty);
    expect(top.first.toLowerCase(),
        contains(S.weekdagLang(DateTime(2026, 11, 21).weekday).toLowerCase()));
  });

  group('3.17.1 the widget\'s day to wait for', () {
    WeekOutlook week(int at) {
      final first = DateTime(2026, 11, 3);
      return WeekOutlook(floorKwh: 1, days: [
        for (var i = 0; i < 4; i++)
          i == at
              ? _d(first, i, DayVerdict.zonnig, 3)
              : _d(first, i, DayVerdict.weinigZon, 0),
      ]);
    }

    final now = placeToUtc(DateTime(2026, 11, 3, 8));

    test('an uncertain day says so', () {
      expect(widgetLowSunLine(week(2), 0, now),
          S.widgetBewaarVoor(DateTime.thursday, onzeker: true));
      expect(S.widgetBewaarVoor(DateTime.thursday, onzeker: true),
          'Bewaar de was tot donderdag (nog onzeker)');
      expect(widgetLowSunLine(week(2), 0, now, laundry: false),
          'Wacht tot donderdag (nog onzeker)');
    });

    test('a sure day (tomorrow) does not', () {
      expect(widgetLowSunLine(week(1), 0, now), 'Bewaar de was tot woensdag');
    });
  });

  group('3.13.1 polar night', () {
    test('Tromsø in December, not Utrecht', () {
      expect(isPolarNight(DateTime(2026, 12, 15), 69.65), isTrue);
      expect(isPolarNight(DateTime(2026, 12, 15), 52.1), isFalse);
      expect(isPolarNight(DateTime(2026, 6, 15), 69.65), isFalse);
    });

    final first = DateTime(2026, 12, 15);
    final dark = WeekOutlook(floorKwh: 1, days: [
      for (var i = 0; i < 5; i++) _d(first, i, DayVerdict.weinigZon, 0),
    ]);

    testWidgets('the line says the sun does not rise', (t) async {
      final shown = await _strip(t, dark, _town(lat: 69.65, lon: 18.96));
      expect(shown, contains(S.zonKomtNietOp));
      expect(shown, isNot(contains(S.gebruikGoedkopeUren)));
      expect(shown, isNot(contains('tot en met')));
    });

    testWidgets('with a price that changes: the cheap hours', (t) async {
      final s = _town(lat: 69.65, lon: 18.96)..dynamicContract = true;
      final shown = await _strip(t, dark, s);
      expect(shown, contains('${S.zonKomtNietOp} ${S.gebruikGoedkopeUren}'));
    });

    testWidgets('Utrecht keeps "tot en met"', (t) async {
      final shown = await _strip(t, dark, _town());
      expect(shown, isNot(contains(S.zonKomtNietOp)));
    });

    test('every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.zonKomtNietOp.trim(), isNotEmpty, reason: l.name);
        expect(s.gebruikGoedkopeUren.trim(), isNotEmpty, reason: l.name);
      }
    });
  });

  testWidgets('3.14.1 the rows (large text) show tomorrow\'s chevron',
      (t) async {
    final first = DateTime(2026, 11, 18);
    final week = WeekOutlook(floorKwh: 1, days: [
      _d(first, 0, DayVerdict.weinigZon, 0.5, wash: 0.05),
      _d(first, 1, DayVerdict.zonnig, 4.0, wash: 0.6),
      _d(first, 2, DayVerdict.weinigZon, 0.5, wash: 0.05),
      _d(first, 3, DayVerdict.weinigZon, 0.5, wash: 0.05),
    ]);
    await _strip(t, week, _town(), scale: 2.0);
    expect(find.byKey(const ValueKey('morgen_pijl')), findsOneWidget);
  });
}
