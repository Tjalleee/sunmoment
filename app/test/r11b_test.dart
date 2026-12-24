// R11B (review 11, 14 November 2026): the bugs of internal notes
// review-11-2026-11.md that need no widget or network: #1 (day/night
// savings), #4 (accessible names in 23 languages).
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/clock_style_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:sunmoment/config.dart' show playStoreUrl;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/ui/today/earn_back.dart' show neighbourShareText;
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/snow_chance.dart';
import 'package:sunmoment/feedback/review_ask.dart';
import 'package:sunmoment/feedback/error_log.dart' show logErrorLine;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _de({OwnTariff? own, Contract? contract}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: own,
    contract: contract);

Contract _tou(Map<Band, double> prices) => Contract(
    kind: ContractKind.timeOfUse,
    blocks: const [HourBlock(22 * 60, 6 * 60)],
    prices: prices,
    currency: 'EUR');

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('#1 day/night contract: the band a run would otherwise fall in', () {
    // Letters as in the review: day price D, night price N, export E.
    const d = 0.40, n = 0.25, e = 0.08;
    const own = OwnTariff(price: d, export: e, currency: 'EUR');

    test('one price all day: price − export, as before', () {
      final s = _de(own: own);
      expect(s.savings.gap!.low, closeTo(d - e, 1e-9));
    });

    test('D > N > E: the night price, not the day price', () {
      final s = _de(own: own, contract: _tou({Band.peak: d, Band.offPeak: n}));
      expect(s.savings.own, isTrue);
      expect(s.savings.gap!.low, closeTo(n - e, 1e-9));
    });

    test('N ≤ E: shifting gains nothing, so kWh only', () {
      final s = _de(
          own: own, contract: _tou({Band.peak: d, Band.offPeak: 0.07}));
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.noGain);
    });

    test('no band prices: no amount from one price, kWh only', () {
      final s = _de(own: own, contract: _tou(const {}));
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.timeOfUse);
    });
  });

  group('#4 the accessible name starts with the visible words', () {
    for (final l in AppLanguage.values) {
      test(l.name, () {
        final s = Strings.of(l);
        expect(s.markeerTimerGezet('X'), startsWith(s.timerGezet));
        expect(s.markeerAangezet('X'), startsWith(s.gedaan));
        expect(s.runKeuzes('X'), startsWith(s.andersMenu));
        for (final t in [
          s.markeerTimerGezet('X'),
          s.markeerAangezet('X'),
          s.runKeuzes('X')
        ]) {
          expect(t, contains('X'));
        }
      });
    }
  });

  group('#6 the rating: when the app comes back, any way of logging', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('the steps', () {
      expect(reviewStepDue(4, 0), isNull);
      expect(reviewStepDue(5, 0), 5);
      // The fifth came through a message: asked at the next return.
      expect(reviewStepDue(7, 0), 5);
      expect(reviewStepDue(7, 5), isNull);
      expect(reviewStepDue(25, 5), 25);
      expect(reviewStepDue(40, 0), 25);
      expect(reviewStepDue(40, 25), isNull);
    });

    test('five runs on the sun, logged outside the app: asked once', () async {
      await (SunLog(const [])..lifetimeRuns = 5).save();
      var asked = 0;
      Future<bool> ask() async => ++asked > 0;
      expect(await askReviewIfDue(request: ask), isTrue);
      expect(await askReviewIfDue(request: ask), isFalse);
      expect(asked, 1);
    });

    test('a home without panels: runs on the price count', () async {
      await ShiftLog([
        for (var i = 1; i <= 5; i++) ShiftEntry('2026-11-0$i', 'wasmachine', 1),
        // A tip is no run.
        const ShiftEntry('2026-11-06', 'tip:oven', 1),
      ]).save();
      var asked = 0;
      Future<bool> ask() async => ++asked > 0;
      expect(await askReviewIfDue(request: ask), isTrue);
      expect(asked, 1);
    });

    test('review 210: not shortly after an error', () {
      final now = DateTime.utc(2026, 12, 5, 12);
      expect(hasRecentError(const [], now), isFalse);
      expect(hasRecentError(['2026-12-04T09:00Z today.load StateError'], now),
          isTrue);
      expect(hasRecentError(['2026-11-30T09:00Z today.load StateError'], now),
          isFalse);
      expect(hasRecentError(['garbage'], now), isFalse);
    });

    test('an error dated after now (clock set back) does not hold it back',
        () {
      final now = DateTime.utc(2026, 12, 5, 12);
      expect(hasRecentError(['2027-12-05T09:00Z today.load StateError'], now),
          isFalse);
      expect(hasRecentError(['2026-12-05T12:00Z today.load StateError'], now),
          isTrue);
    });

    test('review 210: a due step waits after an error', () async {
      await (SunLog(const [])..lifetimeRuns = 5).save();
      await logErrorLine('2026-12-04T09:00Z today.load StateError');
      var asked = 0;
      Future<bool> ask() async => ++asked > 0;
      expect(
          await askReviewIfDue(
              request: ask, nowUtc: DateTime.utc(2026, 12, 5)),
          isFalse);
      expect(
          await askReviewIfDue(
              request: ask, nowUtc: DateTime.utc(2026, 12, 9)),
          isTrue);
      expect(asked, 1);
    });

    test('four runs: not yet', () async {
      await ShiftLog([
        for (var i = 1; i <= 4; i++) ShiftEntry('2026-11-0$i', 'wasmachine', 1),
      ]).save();
      expect(await askReviewIfDue(request: () async => true), isFalse);
    });
  });

  group('#7 the clock as the language writes it (CLDR)', () {
    tearDown(() => useClockStyle(const ClockStyle.h24()));
    final t = DateTime(2027, 6, 1, 9, 5);

    test('Finnish 9.05, Danish 09.05', () async {
      useClockStyle(await clockStyleForLocale(const Locale('fi')));
      expect(hhmm(t), '9.05');
      expect(clockTexts('klo 07:00–22:00'), 'klo 7.00–22.00');
      useClockStyle(await clockStyleForLocale(const Locale('da')));
      expect(hhmm(t), '09.05');
      expect(hhmm(DateTime(2027, 6, 1, 18)), '18.00');
    });

    test('the others keep 09:05', () async {
      for (final l in ['nl', 'de', 'sv', 'nb', 'pl', 'fr']) {
        useClockStyle(await clockStyleForLocale(Locale(l)));
        expect(hhmm(t), '09:05', reason: l);
      }
    });

    test('kept for the background, and technical text stays 09:05', () {
      const fi = ClockStyle.h24(sep: '.', pad: false);
      expect(ClockStyle.fromJson(fi.toJson()), fi);
      expect(ClockStyle.fromJson(const ClockStyle.h24().toJson()),
          const ClockStyle.h24());
      useClockStyle(fi);
      expect(hhmm24(t), '09:05');
    });
  });

  group('#20 days from the trial start to the first run', () {
    final start = DateTime(2026, 11, 2, 9).toUtc();
    final today = DateTime(2026, 11, 14);

    test('the first run on the sun or in the cheap hours', () {
      final sun = SunLog(['2026-11-06|wasmachine', '2026-11-09|vaatwasser']);
      final shift = ShiftLog([const ShiftEntry('2026-11-05', 'wasmachine', 1)]);
      expect(firstRunDays(start, sun, shift, today), (days: 3, none: false));
      expect(firstRunDays(start, sun, ShiftLog(const []), today),
          (days: 4, none: false));
    });

    test('none yet, unknown without a trial start or after the logs', () {
      expect(firstRunDays(start, SunLog(const []), ShiftLog(const []), today),
          (days: null, none: true));
      expect(firstRunDays(null, SunLog(const []), ShiftLog(const []), today),
          isNull);
      // The sun log dropped runs: the first one may be gone.
      final pruned = SunLog(['2026-11-10|wasmachine'])..lifetimeRuns = 9;
      expect(firstRunDays(start, pruned, ShiftLog(const []), today), isNull);
      expect(
          firstRunDays(start, SunLog(const []), ShiftLog(const []),
              DateTime(2027, 2, 1)),
          isNull);
    });
  });

  group('#10 two sentences: no space after 。', () {
    test('Japanese joins them, the others with a space', () {
      expect(Strings.of(AppLanguage.ja).zinnen('終了します。', '始まります。'),
          '終了します。始まります。');
      expect(Strings.of(AppLanguage.nl).zinnen('Klaar.', 'Start.'),
          'Klaar. Start.');
    });
  });

  group('#11 panels under snow (the user says so, one day)', () {
    test('that day plans no sun; other days as before', () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..applianceIds = {'wasmachine'};
      final day = DateTime(2027, 1, 12);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 1, 11),
              cloudFactorPerDay: List.filled(4, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 3);
      final byDay = groupByLocalDay(steps);
      final before = planDay(s, byDay, day);
      expect(before.acKw.any((v) => v > 0), isTrue);
      s.markSnow(day);
      expect(planDay(s, byDay, day).acKw.every((v) => v == 0), isTrue);
      final next = DateTime(2027, 1, 13);
      expect(planDay(s, byDay, next).acKw.any((v) => v > 0), isTrue);
      // Kept, and forgotten after the watchdog's window (120 days since
      // cycle 3, group D; was the learning window of 60).
      final back = Settings.fromJson(s.toJson());
      expect(back.snowOn(day), isTrue);
      back.markSnow(DateTime(2027, 6, 1));
      expect(back.snowOn(day), isFalse);
      s.markSnow(day, on: false);
      expect(s.snowDays, isEmpty);
    });

    test('a snow day teaches nothing', () {
      final log = YieldLog(expected: {
        '2027-01-10': 10,
        '2027-01-11': 10,
        '2027-01-12': 10,
      }, actual: {
        '2027-01-10': 9,
        '2027-01-11': 9,
        '2027-01-12': 4,
      });
      final today = DateTime(2027, 1, 13);
      expect(usableYieldDays(log, today: today, ratedKw: 3), hasLength(3));
      expect(
          usableYieldDays(log,
              today: today, ratedKw: 3, skipDays: {'2027-01-12'}),
          hasLength(2));
    });

    // Snow round (23 December 2026): offered when snow is a real chance
    // (core/snow_chance.dart), no longer by the calendar.
    List<WeatherStep> hours(List<double> temps, {bool known = true}) => [
          for (var i = 0; i < temps.length; i++)
            WeatherStep(
                startUtc: DateTime.utc(2026, 12, 23, i),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: temps[i],
                windMs: 3,
                tempKnown: known)
        ];

    test('a mild December day: no snow choice', () {
      expect(snowChance(hours([9, 8.4, 10, 11.5])), isFalse);
      // Just above the threshold is still no chance.
      expect(snowChance(hours([2.1, 3, 4])), isFalse);
    });

    test('one hour at or below 2 °C: offered', () {
      expect(kSnowAirTempC, 2.0);
      expect(snowChance(hours([6, 2.0, 5])), isTrue);
      expect(snowChance(hours([-3, -1])), isTrue);
    });

    test('the day before marked as snow keeps it, whatever the weather', () {
      expect(snowChance(hours([12, 14]), markedDayBefore: true), isTrue);
      expect(snowChance(const [], markedDayBefore: true), isTrue);
    });

    test('no real temperature (typical day, old cache): not offered', () {
      expect(snowChance(hours([-5, -5], known: false)), isFalse);
      expect(snowChance(const []), isFalse);
      // A known warm hour beside unknown cold stand-ins: still none.
      expect(
          snowChance([...hours([8]), ...hours([-5], known: false)]), isFalse);
    });

    test('between the tropics a forecast is never cold enough', () {
      // Darwin in July.
      expect(snowChance(hours([19, 24, 31])), isFalse);
    });
  });

  group('#15 tell a neighbour', () {
    test('the store link on Android, none on iPhone', () {
      expect(neighbourShareText(TargetPlatform.android), contains(playStoreUrl));
      expect(neighbourShareText(TargetPlatform.android), startsWith(S.buurTekst));
      expect(neighbourShareText(TargetPlatform.iOS),
          isNot(contains('play.google')));
    });
  });
}
