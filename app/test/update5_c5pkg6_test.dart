// c5pkg6 (concurrentie build round, 21 November 2026; design p3 steps A,
// B and C1): at home and away.
//   A  "Alleen als er iemand thuis is" for the washing machine and the
//      dishwasher (Settings only, off per appliance; kAttendedRuns);
//   B  an appliance left out because nobody is home never drops out
//      silently: one grey line with the next home day with sun in the
//      forecast (kNotHomeLine);
//   C1 under "Nee" in Thuis en weg: "Weekend instellen" (kWeekendHint).
// The roof's clock is set explicitly, so this runs the same in any zone.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update5_c5pkg6_test.dart
//   cd app && TZ=UTC flutter test test/update5_c5pkg6_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart' show batteryCandidates;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

// Monday 14 June 2027 .. Sunday 20 June 2027.
final _monday = DateTime(2027, 6, 14);
DateTime _wd(int weekday) =>
    DateTime(_monday.year, _monday.month, _monday.day + weekday - 1);

const _washer = 'wasmachine', _dish = 'vaatwasser', _dryer = 'wasdroger';

Settings _s({Set<String>? attended, bool home = true, int? homecoming}) =>
    Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      applianceIds: {_washer, _dish, _dryer},
      attendedOnly: attended,
      someoneHome: home,
      homecomingHour: homecoming,
    );

Future<Map<DateTime, List<WeatherStep>>> _sunny(DateTime first,
    {List<double>? clouds}) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(first.year, first.month, first.day - 1),
          cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
      .forecast(latitude: 52.1, longitude: 5.1, days: 10);
  return groupByLocalDay(steps);
}

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

DayOutlook _day(int index,
        {bool forecast = true,
        DayVerdict verdict = DayVerdict.zonnig,
        bool away = false,
        bool windowed = true}) =>
    DayOutlook(
      day: DateTime(_monday.year, _monday.month, _monday.day + index),
      index: index,
      hasForecast: forecast,
      verdict: verdict,
      blockKwh: 1,
      away: away,
      windowed: windowed,
    );

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    attendedRunsEnabled = kAttendedRuns;
    notHomeLineEnabled = kNotHomeLine;
    weekendHintEnabled = kWeekendHint;
  });

  group('A: the setting', () {
    test('default off, JSON round trip, only washer and dishwasher', () {
      final s = _s();
      expect(s.attendedOnly, isEmpty);
      // Not written while empty: an older file stays byte for byte.
      expect(s.toJson().containsKey('attendedOnly'), isFalse);
      // An old file without the key: empty.
      expect(Settings.fromJson(s.toJson()).attendedOnly, isEmpty);

      final on = _s(attended: {_washer, _dish});
      final back = Settings.fromJson(on.toJson());
      expect(back.attendedOnly, {_washer, _dish});
      // The dryer always waits already; an unknown id means nothing.
      final odd = Settings.fromJson({
        ...on.toJson(),
        'attendedOnly': [_dryer, 'eigen_1', 7, _dish],
      });
      expect(odd.attendedOnly, {_dish});
    });

    test('the planner gets needsSomeoneHome; with the switch off, never',
        () {
      Appliance of(Settings s, String id) =>
          s.toAppliances().firstWhere((a) => a.id == id);
      final s = _s(attended: {_washer});
      attendedRunsEnabled = true;
      expect(of(s, _washer).needsSomeoneHome, isTrue);
      expect(of(s, _dish).needsSomeoneHome, isFalse);
      expect(of(s, _dryer).needsSomeoneHome, isTrue);
      attendedRunsEnabled = false;
      expect(of(s, _washer).needsSomeoneHome, isFalse);
      expect(of(s, _dryer).needsSomeoneHome, isTrue);
    });

    // Fixer 16: Settings hides the switch without a usable timer; the
    // stored choice then no longer holds the machine (hand start).
    test('without a usable timer the hidden switch does nothing', () {
      Appliance of(Settings s, String id) =>
          s.toAppliances().firstWhere((a) => a.id == id);
      final s = _s(attended: {_washer, _dish})
        ..washerTimerKind = TimerKind.none;
      attendedRunsEnabled = true;
      // The dishwasher follows the washer's timer: both by hand now.
      expect(of(s, _washer).timerKind, TimerKind.none);
      expect(of(s, _washer).needsSomeoneHome, isFalse);
      expect(of(s, _dish).needsSomeoneHome, isFalse);
      // The dryer always waits for someone.
      expect(of(s, _dryer).needsSomeoneHome, isTrue);
      // The choice itself is kept: with a timer again it holds again.
      expect(s.attendedOnly, {_washer, _dish});
      s.washerTimerKind = TimerKind.readyIn;
      expect(of(s, _washer).needsSomeoneHome, isTrue);
    });

    test('it travels with the housemates and to a new phone', () {
      expect(settingsKeyInfo['attendedOnly']!.shared, isTrue);
      expect(settingsKeyInfo['attendedOnly']!.scope, KeyScope.house);
      final s = _s(attended: {_dish});
      final shared = sharedSettingsOf(s)['data'] as Map;
      expect(shared['attendedOnly'], [_dish]);
      // "Naar een nieuwe telefoon" carries the whole settings_v1.
      expect(Settings.fromJson(s.toJson()).attendedOnly, {_dish});
    });

    test('the evening heads-up does not count an attended washer', () {
      // A timer that reaches the next day ([kEveningDefaultMinTimerHours]).
      final s = _s(home: false, homecoming: 17)
        ..applianceIds = {_washer}
        ..timerMaxAheadHours = 24;
      attendedRunsEnabled = true;
      expect(s.defaultNotifyWhen, NotifyWhen.evening);
      s.attendedOnly.add(_washer);
      expect(s.defaultNotifyWhen, isNot(NotifyWhen.evening));
    });

    test('the empty plan names several appliances, not only the dryer', () {
      attendedRunsEnabled = true;
      expect(_s().emptyPlanText, S.drogerNaThuiskomst);
      expect(_s(attended: {_washer}).emptyPlanText, S.alleenAlsThuis);
      attendedRunsEnabled = false;
      expect(_s(attended: {_washer}).emptyPlanText, S.drogerNaThuiskomst);
    });

    test('sun plan: nobody home, an attended washer waits as the dryer',
        () async {
      attendedRunsEnabled = true;
      final byDay = await _sunny(_monday);
      // Away all day with no fixed time: left out.
      final away = _s(attended: {_washer}, home: false)..homecomingHour = null;
      final p = planDay(away, byDay, _wd(2)).plan;
      expect(p.skipped[_washer], SkipReason.notHome);
      expect(p.runs.map((r) => r.appliance.id), isNot(contains(_washer)));
      // Never a run "uit je batterij" with nobody home to start it.
      expect(batteryCandidates(p), isNot(contains(_washer)));
      // Without the switch: the timer runs it while away (as before).
      final before = planDay(_s(home: false)..homecomingHour = null, byDay,
              _wd(2))
          .plan;
      expect(before.runs.map((r) => r.appliance.id), contains(_washer));

      // Home at 17:00: never before the homecoming.
      final at17 = _s(attended: {_washer}, home: false, homecoming: 17);
      final p17 = planDay(at17, byDay, _wd(2)).plan;
      for (final r in p17.runs.where((r) => r.appliance.id == _washer)) {
        expect(placeTime(r.startUtc).hour, greaterThanOrEqualTo(17));
      }
      // Someone home: planned as always.
      final home = planDay(_s(attended: {_washer}), byDay, _wd(2)).plan;
      expect(home.runs.map((r) => r.appliance.id), contains(_washer));
    });

    test('price plan: an attended washer stays out of the night', () {
      final day = DateTime(2027, 6, 15);
      DateTime w(int h) => placeToUtc(DateTime(day.year, day.month, day.day, h));
      // Cheap only from 00:00 to 06:00.
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: w(h),
              endUtc: w(h + 1),
              mean: h < 6 ? 10 : 100,
              rank: h < 6 ? PriceRank.cheap : PriceRank.normal),
      ];
      const grey = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
      CheapRun? washerRun(Settings s) => priceAdvice(
              hours: hours,
              plan: grey,
              appliances: s.toAppliances(),
              day: day,
              nowUtc: w(0),
              isToday: true,
              someoneHome: true)
          .cheapest
          .where((r) => r.applianceIds.contains(_washer))
          .firstOrNull;
      attendedRunsEnabled = true;
      final free = washerRun(_s()..applianceIds = {_washer});
      expect(free, isNotNull);
      expect(placeTime(free!.startUtc).hour, lessThan(6));
      final attended =
          washerRun(_s(attended: {_washer})..applianceIds = {_washer});
      if (attended != null) {
        final start = placeTime(attended.startUtc);
        final end = placeTime(attended.startUtc
            .add(Appliance.washer.programDuration));
        expect(start.hour, greaterThanOrEqualTo(7));
        expect(end.day, start.day);
        expect(end.hour * 60 + end.minute, lessThanOrEqualTo(22 * 60));
      }
    });
  });

  group('B: the next home day with sun', () {
    final week = WeekOutlook(days: [
      _day(0),
      _day(1, verdict: DayVerdict.weinigZon), // grey
      _day(2, away: true), // in the away period
      _day(3, windowed: false), // no window of its own
      _day(4), // Friday: sunny
      _day(5, forecast: false), // beyond the forecast
    ], floorKwh: 0);

    test('only days the forecast covers, sunny, home, not away', () {
      // Home every day: Friday is the first good one.
      expect(nextHomeSunDay(week, 0, (_) => true)?.index, 4);
      // Not home on Friday: nothing in the forecast (never day 5).
      expect(
          nextHomeSunDay(week, 0, (d) => d.weekday != DateTime.friday),
          isNull);
      // From the day shown on (tomorrow's tab): after it.
      expect(nextHomeSunDay(week, 4, (_) => true), isNull);
    });

    test('from the week planned like the screen: the home day named',
        () async {
      final byDay = await _sunny(_monday);
      final s = _s(home: false)
        ..weekHome = [
          ...List.filled(5, Settings.awayNoHour),
          Settings.homeAllDay,
          Settings.homeAllDay,
        ];
      final week = buildWeekOutlook(s, byDay, _wd(2));
      final next = nextHomeSunDay(week, 0, s.homeOn)!;
      expect(next.day.weekday, DateTime.saturday);
      expect(S.thuisMetZon(next.day.weekday, isTomorrow: next.index == 1),
          'Zaterdag is er wel iemand thuis en er is zon voorspeld.');
    });

    test('the Dutch words', () {
      expect(S.nietThuisOpDag('Wasdroger', isToday: true),
          'Wasdroger: vandaag is er overdag niemand thuis.');
      expect(S.thuisMetZon(DateTime.saturday, isTomorrow: true),
          'Morgen is er wel iemand thuis en er is zon voorspeld.');
      expect(S.weekroosterThuisOp(S.weekroosterTitel, DateTime.saturday),
          'Bij „Thuis per weekdag” staat dat er op zaterdag overdag iemand thuis is.');
    });

    // Today: away today and tomorrow, home the day after; the dryer waits.
    // The real date is used (the screen reads the clock), pinned at 08:00.
    Settings todaySettings(DateTime today, {bool homeLater = true}) {
      final week = List.filled(7, Settings.awayNoHour);
      if (homeLater) {
        week[today.add(const Duration(days: 2)).weekday - 1] =
            Settings.homeAllDay;
      }
      return Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          panels: 24,
          applianceIds: {_washer, _dryer},
          someoneHome: false,
          weekHome: week);
    }

    Future<List<String>> detailLines(WidgetTester t, Settings s,
        {List<double>? clouds}) async {
      t.view.physicalSize = const Size(1080, 8000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      final today = roofToday();
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(today.year, today.month, today.day),
            cloudFactorPerDay: clouds ?? List.filled(8, 1.0)),
      )));
      await _settle(t);
      final more = find.byKey(const ValueKey('meer_details'));
      if (more.evaluate().isEmpty) return const [];
      await t.ensureVisible(more.first);
      await t.tap(more.first);
      await t.pumpAndSettle();
      return [
        for (final w in t.widgetList<Text>(find.byType(Text)))
          if (w.data != null) w.data!,
      ];
    }

    testWidgets('Today: one line, with the day, under "Meer details"',
        (t) => atRoofTime(8, 0, () async {
              final today = roofToday();
              final s = todaySettings(today);
              final lines = await detailLines(t, s);
              final dryer = S.applianceName(_dryer);
              final first = S.nietThuisOpDag(dryer, isToday: true);
              final day = today.add(const Duration(days: 2)).weekday;
              final full =
                  '$first ${S.thuisMetZon(day, isTomorrow: false)}';
              expect(lines.where((l) => l == full), hasLength(1),
                  reason: lines.join('\n'));
              // Where that day comes from, with the way to change it.
              expect(
                  lines.where((l) => l.startsWith(
                      S.weekroosterThuisOp(S.weekroosterTitel, day))),
                  hasLength(1));
              // The washing machine is still on the plan.
              expect(lines.any((l) => l.startsWith(first)), isTrue);
            }));

    testWidgets('Today: a grey home day is not named; no promise',
        (t) => atRoofTime(8, 0, () async {
              final today = roofToday();
              final lines = await detailLines(t, todaySettings(today),
                  clouds: [1.0, 1.0, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]);
              final first = S.nietThuisOpDag(S.applianceName(_dryer),
                  isToday: true);
              expect(lines.where((l) => l == first), hasLength(1),
                  reason: lines.join('\n'));
            }));

    testWidgets('Today: with the switch off, no line',
        (t) => atRoofTime(8, 0, () async {
              notHomeLineEnabled = false;
              final lines = await detailLines(t, todaySettings(roofToday()));
              final first = S.nietThuisOpDag(S.applianceName(_dryer),
                  isToday: true);
              expect(lines.where((l) => l.startsWith(first)), isEmpty);
            }));
  });

  group('Settings', () {
    Future<void> pumpSettings(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 16000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _fresh();
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await _settle(t);
      await openSettingsGroups(t);
    }

    for (final on in [true, false]) {
      testWidgets('A: the switch for washer and dishwasher only ($on)',
          (t) async {
        attendedRunsEnabled = on;
        // A dryer without a timer: always attended, so no switch.
        final s = _s()..dryerTimerKind = TimerKind.none;
        await pumpSettings(t, s);
        final washer = find.byKey(const ValueKey('alleen_thuis_$_washer'));
        if (!on) {
          expect(washer, findsNothing);
          expect(find.text(S.thuisAlleenTitel), findsNothing);
          return;
        }
        expect(washer, findsOneWidget);
        expect(find.byKey(const ValueKey('alleen_thuis_$_dish')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('alleen_thuis_$_dryer')),
            findsNothing);
        expect(find.text(S.thuisAlleenUit), findsNWidgets(2));
        await t.ensureVisible(washer);
        await t.tap(washer);
        await t.pump();
        expect(s.attendedOnly, {_washer});
        expect(find.text(S.thuisAlleenAan), findsOneWidget);
        final saved = Settings.fromJson(s.toJson());
        expect(saved.attendedOnly, {_washer});
      });
    }

    testWidgets('A: no switch for a machine without a timer', (t) async {
      attendedRunsEnabled = true;
      final s = _s()..washerTimerKind = TimerKind.none;
      await pumpSettings(t, s);
      expect(find.byKey(const ValueKey('alleen_thuis_$_washer')),
          findsNothing);
    });

    for (final on in [true, false]) {
      testWidgets('C1: "Weekend instellen" under "Nee" ($on)', (t) async {
        weekendHintEnabled = on;
        final s = _s(home: false, homecoming: 17);
        await pumpSettings(t, s);
        final button = find.byKey(const ValueKey('weekend_instellen'));
        if (!on) {
          expect(button, findsNothing);
          return;
        }
        expect(find.text(S.weekendHint(S.weekroosterTitel, droger: true)),
            findsOneWidget);
        // Opens "Thuis per weekdag", fills in nothing.
        expect(find.byKey(const ValueKey('weekrooster_6')), findsNothing);
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('weekrooster_6')), findsOneWidget);
        expect(s.weekHome, isNull);
      });
    }

    testWidgets('C1: not with someone home, nor with a week schedule',
        (t) async {
      weekendHintEnabled = true;
      await pumpSettings(t, _s());
      expect(find.byKey(const ValueKey('weekend_hint')), findsNothing);
      final week = _s(home: false)
        ..weekHome = List.filled(7, Settings.homeAllDay);
      await pumpSettings(t, week);
      expect(find.byKey(const ValueKey('weekend_hint')), findsNothing);
    });
  });

  test('every language has the texts, none of them Dutch', () {
    useLanguage(AppLanguage.nl);
    final nl = [
      S.thuisAlleenTitel,
      S.thuisAlleenUit,
      S.thuisAlleenAan,
      S.weekendInstellen,
      S.weekendHint('X', droger: true),
    ];
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final text in [
        S.thuisAlleenTitel,
        S.thuisAlleenUit,
        S.thuisAlleenAan,
        S.weekendInstellen,
      ]) {
        expect(text.trim(), isNotEmpty, reason: '$l');
        if (l != AppLanguage.nl) expect(nl, isNot(contains(text)), reason: '$l');
      }
      expect(S.nietThuisOpDag('NAME', isToday: true), contains('NAME'));
      expect(S.nietThuisOpDag('NAME', isToday: true),
          isNot(S.nietThuisOpDag('NAME', isToday: false)));
      for (var d = 1; d <= 7; d++) {
        expect(S.thuisMetZon(d, isTomorrow: false), isNotEmpty);
        expect(S.weekroosterThuisOp('TILE', d), contains('TILE'));
      }
      expect(S.thuisMetZon(6, isTomorrow: true),
          isNot(S.thuisMetZon(6, isTomorrow: false)));
      expect(S.weekendHint('TILE', droger: true), contains('TILE'));
      expect(S.weekendHint('TILE', droger: false),
          isNot(S.weekendHint('TILE', droger: true)));
    }
    useLanguage(AppLanguage.nl);
  });

  test('flags: on by the coordinator choice of 21 November', () {
    expect(kAttendedRuns, isTrue);
    expect(kNotHomeLine, isTrue);
    expect(kWeekendHint, isTrue);
    // Clock untouched by the tests above.
    expect(clock.now(), isNotNull);
  });
}
