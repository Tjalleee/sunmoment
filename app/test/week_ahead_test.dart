import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

// 13 December 2026 is a Sunday.
DayOutlook o(int i, double kwh,
        {bool forecast = true, DayVerdict verdict = DayVerdict.weinigZon}) =>
    DayOutlook(
      day: DateTime(2026, 12, 13 + i),
      index: i,
      hasForecast: forecast,
      verdict: verdict,
      blockKwh: kwh,
      fromUtc: DateTime.utc(2026, 12, 13 + i, 10),
      toUtc: DateTime.utc(2026, 12, 13 + i, 12),
    );

WeekOutlook week(List<double> kwh) => WeekOutlook(
      days: [for (var i = 0; i < kwh.length; i++) o(i, kwh[i])],
      floorKwh: 0.5,
    );

final morning = DateTime.utc(2026, 12, 13, 8);

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('bestBlock', () {
    List<WeatherStep> steps(int n) => [
          for (var h = 0; h < n; h++)
            WeatherStep(
              startUtc: DateTime.utc(2026, 12, 13, h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 5,
              windMs: 2,
            ),
        ];

    test('the strongest two hours, the earliest on a tie', () {
      final b = bestBlock(steps(6), [0, 1, 2, 2, 1, 2])!;
      expect(b.startUtc, DateTime.utc(2026, 12, 13, 2));
      expect(b.endUtc, DateTime.utc(2026, 12, 13, 4));
      expect(b.kwh, 4);
    });

    test('no sun, no block', () {
      expect(bestBlock(const [], const []), isNull);
      expect(bestBlock(steps(3), [0, 0, 0]), isNull);
    });

    test('the floor scales with the system', () {
      expect(usefulBlockKwh(3.7), 1.0);
      expect(usefulBlockKwh(0.74), closeTo(0.444, 0.001));
    });
  });

  group('lowSunAdvice', () {
    test('names the clearly better day', () {
      // Kernflow B6: within two days ([kWaitMaxDays]).
      final a = week([0.2, 0.3, 2.5, 0.4, 1.2, 0.3]).lowSunAdvice(0, morning);
      expect(a.kind, LowSun.waitFor);
      expect(a.day!.index, 2);
      expect(a.day!.uncertain, isTrue);
    });

    test('near-ties go to the earliest day', () {
      final a = week([0.2, 0.3, 2.2, 2.5, 0.3, 0.3]).lowSunAdvice(0, morning);
      expect(a.day!.index, 2);
    });

    test('a flat grey week: today is the best chance, while it lasts', () {
      final w = week([1.1, 1.0, 1.05, 0.9, 1.1, 1.0]);
      final a = w.lowSunAdvice(0, morning);
      expect(a.kind, LowSun.bestChance);
      expect(a.day!.index, 0);
      expect(w.lowSunAdvice(0, DateTime.utc(2026, 12, 13, 13)).kind,
          LowSun.generic);
    });

    test('nothing worth naming', () {
      expect(week([0.2, 0.2, 0.2, 0.2, 0.2, 0.2]).lowSunAdvice(0, morning).kind,
          LowSun.generic);
    });

    test('an old, short forecast never claims "no better day comes"', () {
      final w = WeekOutlook(days: [
        o(0, 1.1),
        o(1, 1.0),
        for (var i = 2; i < 6; i++) o(i, 0, forecast: false),
      ], floorKwh: 0.5);
      expect(w.lowSunAdvice(0, morning).kind, LowSun.generic);
    });
  });

  group('weekBest (Sunday message)', () {
    test('only when one day stands out and beats Monday', () {
      expect(week([1.1, 1.0, 1.05, 0.9, 1.1, 1.0]).weekBest(), isNull);
      expect(week([0.3, 0.3, 0.4, 2.5, 0.5, 0.3]).weekBest()!.index, 3);
      // Sunday is over at 19:00: a sunny Sunday does not hide Wednesday.
      expect(week([2.5, 0.3, 0.4, 2.5, 0.5, 0.3]).weekBest()!.index, 3);
      // Nothing beats Monday and Monday stands out: Monday itself.
      expect(week([0.3, 2.5, 0.4, 2.4, 0.5, 0.3]).weekBest()!.index, 1);
      expect(week([0.6, 1.9, 0.7, 0.8, 0.7, 0.6]).weekBest()!.index, 1);
      // A flat week: no message.
      expect(week([1.0, 1.0, 1.05, 0.95, 1.0, 1.0]).weekBest(), isNull);
    });

    test('Sunday names the same day as the widget and Monday', () {
      final w = WeekOutlook(days: [
        for (final (i, k) in [0.92, 0.57, 1.12, 1.23, 0.60, 0.59].indexed)
          o(i, k),
      ], floorKwh: 1.0);
      expect(w.weekBest()!.index, 2);
      expect(w.bestAfter(1)!.index, 2);
    });

    test('message: weekday name, fits in a notification', () {
      expect(buildWeekMessage(null), isNull);
      final thursday = o(4, 2.5); // 17 Dec 2026
      expect(buildWeekMessage(thursday)!.title,
          'Beste wasdag deze week: donderdag');
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (var wd = 1; wd <= 7; wd++) {
          expect(S.weekTitel(wd).length, lessThanOrEqualTo(80));
        }
        expect(S.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
      }
    });

    test('Sunday 19:00 in winter only, never once it has passed', () {
      expect(weeklySlotFor(DateTime(2026, 10, 18, 10)),
          DateTime(2026, 10, 18, 19));
      expect(weeklySlotFor(DateTime(2026, 10, 18, 19, 30)), isNull);
      expect(weeklySlotFor(DateTime(2026, 10, 17, 10)), isNull); // Saturday
      expect(weeklySlotFor(DateTime(2027, 5, 9, 10)), isNull); // May
      // Both DST changes fall on a Sunday.
      expect(weeklySlotFor(DateTime(2026, 10, 25, 6)),
          DateTime(2026, 10, 25, 19));
      expect(weeklySlotFor(DateTime(2027, 3, 28, 6)),
          DateTime(2027, 3, 28, 19));
    });
  });

  group('with the real planner', () {
    Future<WeekOutlook> outlook(Settings s, DateTime firstDay,
        List<double> clouds) async {
      final steps = await FakeWeatherSource(
              firstDayUtc: firstDay, cloudFactorPerDay: clouds)
          .forecast(latitude: s.lat, longitude: s.lon, days: 7);
      return buildWeekOutlook(s, groupByLocalDay(steps),
          DateTime(firstDay.year, firstDay.month, firstDay.day));
    }

    test('east-west roof in December: every day is grey, yet one is named',
        () async {
      final s = Settings(
          placeName: 'De Bilt',
          lat: 52.1,
          lon: 5.2,
          azimuthDeg: 90,
          twoSided: true);
      // The roof's clock, as the app sets it, whatever the phone's zone.
      usePlaceZone(s.tzName);
      addTearDown(() => usePlaceZone(null));
      final w = await outlook(s, DateTime.utc(2026, 12, 15),
          [0.15, 0.3, 1.0, 0.5, 0.3, 0.15, 0.2]);
      for (final d in w.days) {
        expect(d.verdict, DayVerdict.weinigZon, reason: '${d.day}');
      }
      final a = w.lowSunAdvice(0, DateTime.utc(2026, 12, 15, 8));
      expect(a.kind, LowSun.waitFor);
      expect(a.day!.index, 2);
      useLanguage(AppLanguage.nl);
      expect(
          S.bewaarVoor(
              weekday: a.day!.day.weekday,
              isTomorrow: false,
              venster: '11:00–13:00',
              onzeker: a.day!.uncertain),
          startsWith('Bewaar de was tot donderdag.'));
    });

    test('DST weeks: six separate local days, all with a forecast', () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      // Days on the roof's clock, not the phone's.
      usePlaceZone(s.tzName);
      addTearDown(() => usePlaceZone(null));
      for (final start in [DateTime.utc(2026, 10, 24), DateTime.utc(2027, 3, 27)]) {
        final w = await outlook(s, start, const []);
        expect(w.days, hasLength(kOutlookDays + 1));
        for (var i = 0; i < w.days.length; i++) {
          expect(w.days[i].day, DateTime(start.year, start.month, start.day + i));
          expect(w.days[i].hasForecast, isTrue, reason: '${w.days[i].day}');
        }
      }
    });
  });

  test('the widget names the better day on a grey day', () {
    final plan = DayPlan(
      verdict: DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0.1,
      runs: const [],
    );
    final day = DateTime(2026, 12, 15);
    final w = widgetDay(plan, day,
        lowSunLine: S.widgetBewaarVoor(DateTime.thursday),
        lowSunUntilUtc: DateTime.utc(2026, 12, 15, 12))!;
    expect(w.line, 'Bewaar de was tot donderdag');
    expect(w.untilUtc, DateTime.utc(2026, 12, 15, 12));
    // Without advice: the old line and the old end of the day.
    expect(widgetDay(plan, day)!.line, S.bewaarDeWas);
  });

  test('Bright Sky is asked for the whole outlook in one request', () async {
    final asked = <Uri>[];
    final client = MockClient((req) async {
      asked.add(req.url);
      return http.Response(
          File('test/fixtures/brightsky_sample.json').readAsStringSync(), 200);
    });
    // The sample's own day (P058-0: hours ahead are needed).
    await withClock(Clock.fixed(DateTime.utc(2026, 10, 13, 9)), () async {
      await BrightSkyWeatherSource(client: client)
          .forecast(latitude: 52.1, longitude: 5.1, days: kOutlookDays + 1);
    });
    expect(asked, hasLength(1));
    final first =
        DateTime.parse('${asked.single.queryParameters['date']}T00:00:00Z');
    final last = DateTime.parse(
        '${asked.single.queryParameters['last_date']}T00:00:00Z');
    expect(last.difference(first), const Duration(days: kOutlookDays + 2));
  });

  group('the outlook follows the day labels', () {
    const w = DayVerdict.wisselend;
    test('a "wisselend" tomorrow is never "no sunnier day comes"', () {
      final week = WeekOutlook(days: [
        o(0, 1.6),
        o(1, 2.05, verdict: w),
        for (var i = 2; i < 6; i++) o(i, 1.0),
      ], floorKwh: 1.0);
      final a = week.lowSunAdvice(0, morning);
      expect(a.kind, LowSun.waitFor);
      expect(a.day!.index, 1);
    });

    test('a grey day with more energy loses to an earlier "wisselend" day',
        () {
      final week = WeekOutlook(days: [
        o(0, 0.6),
        o(1, 1.45, verdict: w),
        o(2, 0.6),
        o(3, 2.1),
        o(4, 0.6),
        o(5, 0.6),
      ], floorKwh: 1.0);
      expect(week.lowSunAdvice(0, morning).day!.index, 1);
      expect(week.bestAfter(0)!.index, 1);
    });

    test('the advice no longer claims "the most sun"', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.bewaarVoor(
            weekday: 4, isTomorrow: false, venster: '11:00–13:00',
            onzeker: true);
        expect(t, isNot(contains('meeste')));
        expect(t, isNot(contains('meiste')));
        expect(t, isNot(contains('sunniest')));
      }
    });
  });
}
