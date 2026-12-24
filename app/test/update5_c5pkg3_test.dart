// c5pkg3 (concurrentie build round, 21 November 2026; design p4,
// "vertrouwen: verwacht tegenover echt"):
// - step 1: the figure the user saw is stored each morning
//   (YieldLog.shown), next to the watchdog's frozen yardstick;
// - step 2a: "Gisteren: verwacht …, echt …" in Settings → Panelen →
//   Meer details (kYesterdayInSettings), from shown only;
// - step 3: a margin in words only from >= 10 of the user's own days
//   (yieldMargin, kYieldMargin);
// - the box change: "Klopte gisteren?" gives way to the week and month
//   cards (pickBox); kYesterdayOnToday stays off.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart' show dayKwh;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart' show acPowerSeries;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/extras.dart';

import 'helpers_clock.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

String _ago(DateTime today, int n) =>
    isoDay(DateTime(today.year, today.month, today.day - n));

/// A log with [n] days of shown 10 kWh and actual 10 × (1 + off[i]).
YieldLog _days(DateTime today, List<double> off, {int from = 1}) {
  final log = YieldLog(baselineK: 1);
  for (var i = 0; i < off.length; i++) {
    final k = _ago(today, from + i);
    log.shown[k] = 10;
    log.actual[k] = 10 * (1 + off[i]);
  }
  return log;
}

void main() {
  tearDown(() {
    yesterdayInSettingsEnabled = kYesterdayInSettings;
    yieldMarginEnabled = kYieldMargin;
    yesterdayOnTodayEnabled = kYesterdayOnToday;
  });

  test('flags: Settings line and margin on, Today on too (24 November)',
      () {
    expect(kYesterdayInSettings, isTrue);
    expect(kYieldMargin, isTrue);
    expect(kYesterdayOnToday, isTrue);
  });

  group('step 1: YieldLog.shown', () {
    setUp(_prefs);

    test('round-trips; an old log reads with none', () async {
      await YieldLog(baselineK: 1, shown: {'2026-11-20': 12.5}).save();
      expect((await YieldLog.load()).shown, {'2026-11-20': 12.5});
      await SharedPreferencesAsync().setString(
          'yield_log_v1',
          jsonEncode({
            'baselineK': 1.0,
            'expected': {'2026-11-20': 14.0},
            'actual': {'2026-11-20': 11.0},
          }));
      final old = await YieldLog.load();
      expect(old.shown, isEmpty);
      expect(old.expected['2026-11-20'], 14.0);
    });

    test('bad shown days are skipped, the rest kept, the log backed up',
        () async {
      await SharedPreferencesAsync().setString(
          'yield_log_v1',
          jsonEncode({
            'baselineK': 1.0,
            'shown': {'2026-11-20': 12.0, 'gisteren': 3.0, '2026-11-19': -1},
          }));
      final log = await YieldLog.load();
      expect(log.shown, {'2026-11-20': 12.0});
      expect(
          await SharedPreferencesAsync()
              .getString(YieldLog.corruptBackupKey),
          isNotNull);
    });

    test('a move to a new phone carries shown; a bad one is refused',
        () async {
      String file(Object shown) => phoneMoveText(
          note: 'note',
          createdUtc: DateTime.utc(2026, 11, 17),
          settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
              .toJson(),
          yieldLog: {
            'baselineK': 1.0,
            'expected': {'2026-11-10': 12.0},
            'shown': shown,
          });
      await applyPhoneMove(readPhoneMoveFile(file({'2026-11-10': 10.2})));
      expect((await YieldLog.load()).shown, {'2026-11-10': 10.2});
      expect(() => readPhoneMoveFile(file({'2026-11-10': 'veel'})),
          throwsA(isA<PhoneMoveException>()));
    });

    test('prune drops old shown days', () {
      final log = YieldLog(shown: {'2025-01-01': 5, '2026-11-20': 6});
      log.prune(DateTime(2026, 11, 21));
      expect(log.shown.keys, ['2026-11-20']);
    });
  });

  group('step 1: the morning task stores what the app showed', () {
    setUp(_prefs);

    Future<Map<DateTime, List<WeatherStep>>> week(Settings s) async {
      final steps = await FakeWeatherSource(firstDayUtc: roofTodayUtc())
          .forecast(latitude: s.lat, longitude: s.lon);
      return groupByLocalDay(steps);
    }

    test('with a learned factor of 0.85: shown is 0.85 × the frozen figure',
        () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      s
        ..yieldFactor = 0.85
        ..yieldFactorDays = 5
        ..yieldFactorFor = s.baselineFingerprint;
      expect(s.computedCalibration(), closeTo(0.85, 1e-9));
      final byDay = await week(s);
      await atRoofTime(6, 0, () async {
        await recordExpectedYield(s, byDay, placeNow());
        final log = await YieldLog.load();
        final k = isoDay(placeNow());
        expect(log.expected[k], greaterThan(1));
        expect(log.shown[k], closeTo(log.expected[k]! * 0.85, 0.02));
        // The same sum as the forecast, on the roof-only yardstick.
        final today = roofToday();
        final steps = byDay[today]!;
        final pv = s.yieldYardstick(s.computedCalibration(today: today));
        expect(log.shown[k],
            closeTo(dayKwh(steps, acPowerSeries(pv, steps, s.lat, s.lon)), 0.01));
      });
    });

    test('the first figure of the day stays; a new roof redoes today only',
        () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final byDay = await week(s);
      await atRoofTime(6, 0, () async {
        final k = isoDay(placeNow());
        await YieldLog(
            baselineK: s.yearlyFactor(),
            baselineFor: s.baselineFingerprint,
            shown: {k: 3.21, '2026-01-02': 4}).save();
        await recordExpectedYield(s, byDay, placeNow());
        var log = await YieldLog.load();
        expect(log.shown[k], 3.21, reason: 'not rewritten later that day');
        expect(log.expected[k], isNotNull);

        // Another roof: today's figure is stored anew; past days keep
        // what the app said then (audit a25 logs-1).
        s.panels = s.panels + 4;
        await recordExpectedYield(s, byDay, placeNow());
        log = await YieldLog.load();
        expect(log.shown['2026-01-02'], 4);
        expect(log.shown[k], isNot(3.21));
        expect(log.shown[k], greaterThan(0));
      });
    });

    test('a day of estimated sun: shown kept, the watchdog figure not',
        () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final byDay = {
        for (final e in (await week(s)).entries)
          e.key: [
            for (final w in e.value)
              WeatherStep(
                  startUtc: w.startUtc,
                  duration: w.duration,
                  ghi: w.ghi,
                  dni: w.dni,
                  dhi: w.dhi,
                  temperatureC: w.temperatureC,
                  windMs: w.windMs,
                  estimated: true)
          ]
      };
      await atRoofTime(6, 0, () async {
        await recordExpectedYield(s, byDay, placeNow());
        final log = await YieldLog.load();
        final k = isoDay(placeNow());
        expect(log.expected.containsKey(k), isFalse);
        expect(log.shown[k], greaterThan(0));
      });
    });
  });

  group('step 3: yieldMargin, only from the user\'s own days', () {
    final today = DateTime(2026, 11, 21);
    const kw = 3.0; // floor: 0.35 × 3 = 1.05 kWh

    test('null with 9 days, a value with 10', () {
      final nine = _days(today, List.filled(9, 0.1));
      expect(yieldMargin(nine, today: today, ratedKw: kw), isNull);
      final ten = _days(today, List.filled(10, 0.1));
      expect(yieldMargin(ten, today: today, ratedKw: kw),
          (pct: 10, days: 10));
    });

    test('the 80th percentile, rounded UP to 5, at least 5', () {
      int? pct(double p80) {
        // 8 days at or under p80, 2 far above it.
        final off = [...List.filled(7, 0.01), p80, 0.6, -0.5];
        return yieldMargin(_days(today, off), today: today, ratedKw: kw)?.pct;
      }

      expect(pct(0.112), 15);
      expect(pct(0.149), 15);
      expect(pct(0.15), 15);
      expect(pct(0.151), 20);
      expect(pct(-0.07), 10, reason: 'less counts as much as more');
      expect(pct(0.01), 5, reason: 'never under 5');
      expect(pct(0.0), 5);
    });

    test('dark, snow, outliers and days older than 60 are left out', () {
      final log = _days(today, List.filled(10, 0.1));
      expect(yieldMargin(log, today: today, ratedKw: kw)?.days, 10);
      // A dark day (under the floor), an outlier, a snow day, an old day:
      // each takes one away.
      log.shown[_ago(today, 1)] = 1.0;
      log.actual[_ago(today, 2)] = 25;
      expect(yieldMargin(log, today: today, ratedKw: kw), isNull);
      final log2 = _days(today, List.filled(10, 0.1));
      expect(
          yieldMargin(log2,
              today: today, ratedKw: kw, skipDays: {_ago(today, 3)}),
          isNull);
      final log3 = _days(today, List.filled(10, 0.1), from: 52); // the oldest is 61 days
      expect(yieldMargin(log3, today: today, ratedKw: kw), isNull);
    });

    test('uses shown, never the frozen expected', () {
      // The app showed 8.5 (a learned 0.85); the frozen yardstick said 10;
      // the roof gave 8.5: spot on.
      final log = YieldLog(baselineK: 1);
      for (var i = 1; i <= 10; i++) {
        final k = _ago(today, i);
        log.expected[k] = 10;
        log.shown[k] = 8.5;
        log.actual[k] = 8.5;
      }
      expect(yieldMargin(log, today: today, ratedKw: kw)?.pct, 5);
      final noShown = YieldLog(
          baselineK: 1, expected: {...log.expected}, actual: {...log.actual});
      expect(yieldMargin(noShown, today: today, ratedKw: kw), isNull);
    });

    test('the Dutch text', () {
      expect(
          S.margeEigenDagen(15, 12).replaceAll(' ', ' '),
          'Op 4 van de 5 dagen leverden je panelen hooguit 15% meer of minder '
          'dan verwacht. Dat zie je aan 12 dagen die je invulde.');
    });
  });

  group('the line: from shown only', () {
    test('no shown figure, no line (never the frozen one)', () {
      expect(yesterdayCompareLine(expected: null, actual: 10), isNull);
      expect(yesterdayCompareLine(expected: 12, actual: 10.4),
          S.gisterenVergeleken(S.approxKwh('12'), S.withKwh('10,4')));
    });
  });

  group('the card', () {
    Settings utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

    Future<void> card(WidgetTester t, YieldLog log,
        {required bool settings, Settings? s}) async {
      _prefs();
      await t.runAsync(log.save);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: YesterdayCard(
                      settings: s ?? utrecht(),
                      onChanged: () {},
                      alwaysEntry: settings,
                      compare: settings
                          ? yesterdayInSettingsEnabled
                          : yesterdayOnTodayEnabled)))));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    final line = find.byKey(const ValueKey('gisteren_vergeleken'));
    final margin = find.byKey(const ValueKey('marge_eigen_dagen'));

    testWidgets('Settings, nothing entered: "… weet de app niet"', (t) async {
      await atRoofTime(9, 40, () async {
        final y = _ago(roofToday(), 1);
        await card(t, YieldLog(baselineK: 1, shown: {y: 12}),
            settings: true);
        expect(line, findsOneWidget);
        expect(find.text(S.gisterenAlleenVerwacht(S.approxKwh('12'))),
            findsOneWidget);
      });
    });

    testWidgets('Settings: only the frozen figure, no line', (t) async {
      await atRoofTime(9, 40, () async {
        final y = _ago(roofToday(), 1);
        await card(t, YieldLog(baselineK: 1, expected: {y: 12}),
            settings: true);
        expect(line, findsNothing);
      });
    });

    testWidgets('Settings with the switch off: no line', (t) async {
      yesterdayInSettingsEnabled = false;
      await atRoofTime(9, 40, () async {
        final y = _ago(roofToday(), 1);
        await card(t, YieldLog(baselineK: 1, shown: {y: 12}),
            settings: true);
        expect(line, findsNothing);
      });
    });

    testWidgets('Settings with yields: the line and the margin', (t) async {
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        final log = _days(roofToday(), List.filled(12, 0.1))
          ..baselineFor = s.baselineFingerprint;
        await card(t, log, settings: true, s: s);
        expect(line, findsOneWidget);
        expect(find.textContaining('echt 11'), findsOneWidget);
        expect(margin, findsOneWidget);
        expect(find.text(S.margeEigenDagen(10, 12)), findsOneWidget);
      });
    });

    testWidgets('9 days: no margin, and no "nog N dagen"', (t) async {
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        final log = _days(roofToday(), List.filled(9, 0.1))
          ..baselineFor = s.baselineFingerprint;
        await card(t, log, settings: true, s: s);
        expect(line, findsOneWidget);
        expect(margin, findsNothing);
      });
    });

    testWidgets('margin switch off: no margin', (t) async {
      yieldMarginEnabled = false;
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        final log = _days(roofToday(), List.filled(12, 0.1))
          ..baselineFor = s.baselineFingerprint;
        await card(t, log, settings: true, s: s);
        expect(margin, findsNothing);
      });
    });

    testWidgets('Today (switch on): the line only with a real yield',
        (t) async {
      yesterdayOnTodayEnabled = true;
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        // Yields entered, but none for yesterday: the watchdog, no line.
        final log = _days(roofToday(), List.filled(12, 0.1), from: 2)
          ..baselineFor = s.baselineFingerprint
          ..shown[_ago(roofToday(), 1)] = 12;
        await card(t, log, settings: false, s: s);
        expect(line, findsNothing);
        expect(find.textContaining('weet de app niet'), findsNothing);
        expect(margin, findsOneWidget, reason: 'follows kYesterdayOnToday');
      });
    });

    testWidgets('Today with the switch off: no margin', (t) async {
      // On since 24 November 2026; the off-path stays guarded.
      yesterdayOnTodayEnabled = false;
      await atRoofTime(9, 40, () async {
        final s = utrecht();
        final log = _days(roofToday(), List.filled(12, 0.1))
          ..baselineFor = s.baselineFingerprint;
        await card(t, log, settings: false, s: s);
        expect(line, findsNothing);
        expect(margin, findsNothing);
      });
    });
  });

  group('pickBox: yesterday gives way to the other review cards', () {
    String day(int n) =>
        DateTime.utc(2026, 11, 1 + n).toIso8601String().substring(0, 10);

    test('week and yesterday due, neither seen: week', () {
      final p = pickBox({BoxCard.week, BoxCard.yesterday}, const BoxState(),
          today: day(0));
      expect(p.shown, BoxCard.week);
    });

    test('the month/week card wins even when yesterday waited longer', () {
      final state = BoxState(seen: {'week': day(0)});
      expect(
          pickBox({BoxCard.week, BoxCard.yesterday}, state, today: day(7))
              .shown,
          BoxCard.week);
      expect(
          pickBox({BoxCard.earnedBack, BoxCard.yesterday}, const BoxState(),
                  today: day(0))
              .shown,
          BoxCard.earnedBack);
    });

    test('alone it has its turn, at most once in 7 days', () {
      final first =
          pickBox({BoxCard.yesterday}, const BoxState(), today: day(0));
      expect(first.shown, BoxCard.yesterday);
      final soon =
          pickBox({BoxCard.yesterday}, first.state, today: day(3));
      expect(soon.shown, isNull);
      final week =
          pickBox({BoxCard.yesterday}, first.state, today: day(7));
      expect(week.shown, BoxCard.yesterday);
    });

    test('the look at yesterday does not hold the week card back', () {
      final state = BoxState(seen: {'yesterday': day(0), 'week': day(-10)});
      expect(
          pickBox({BoxCard.week, BoxCard.yesterday}, state, today: day(2))
              .shown,
          BoxCard.week);
      // Yesterday itself still waits a week after the week card.
      final after = BoxState(seen: {'week': day(0)});
      expect(pickBox({BoxCard.yesterday}, after, today: day(3)).shown,
          isNull);
    });

    test('the same day: a week card that becomes due takes the place', () {
      final first =
          pickBox({BoxCard.yesterday}, const BoxState(), today: day(0));
      expect(first.shown, BoxCard.yesterday);
      // A run marked "Gedaan": "Deze week 1× op eigen zon" is due now.
      final later = pickBox({BoxCard.yesterday, BoxCard.week}, first.state,
          today: day(0));
      expect(later.shown, BoxCard.week);
      expect(later.state.card, BoxCard.week);
      // And it stays for the day.
      expect(
          pickBox({BoxCard.yesterday, BoxCard.week}, later.state,
                  today: day(0))
              .shown,
          BoxCard.week);
      // Answered first: empty until tomorrow, as for every card.
      expect(
          pickBox({BoxCard.week}, first.state, today: day(0)).shown, isNull);
      // 24 November 2026 (the card is on Today): a question that becomes
      // due the same day takes the place too (the second chance for the
      // morning message after the first run, r6_d1 §2.2).
      expect(
          pickBox({BoxCard.yesterday, BoxCard.ask}, first.state,
                  today: day(0), askVariant: 'notify')
              .shown,
          BoxCard.ask);
    });

    test('the week card within a week of another review card: yesterday '
        'keeps its place', () {
      final state = BoxState(
          day: day(5), card: BoxCard.yesterday, seen: {'whatsNew': day(3)});
      expect(
          pickBox({BoxCard.yesterday, BoxCard.week}, state, today: day(5))
              .shown,
          BoxCard.yesterday);
    });

    test('the other review cards keep their order', () {
      final state = BoxState(seen: {'whatsNew': day(0)});
      expect(
          pickBox({BoxCard.week, BoxCard.whatsNew}, state, today: day(7))
              .shown,
          BoxCard.week);
    });
  });
}
