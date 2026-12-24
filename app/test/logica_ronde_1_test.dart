// Logic round 1 (15 November 2026), core calculations:
// internal notes. One test per finding, each
// failing before its fix.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';

/// Hourly steps from [first], [n] of them, with some light.
List<WeatherStep> _hours(DateTime first, int n, {double ghi = 300}) => [
      for (var i = 0; i < n; i++)
        WeatherStep(
          startUtc: first.add(Duration(hours: i)),
          duration: const Duration(hours: 1),
          ghi: ghi,
          dni: 0,
          dhi: ghi,
          temperatureC: 20,
          windMs: 2,
        ),
    ];

/// Gives [steps], as a world pack of one model run would.
class _Pack implements WeatherSource {
  final List<WeatherStep> steps;
  _Pack(this.steps);
  @override
  String get attribution => 'test';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      steps;
}

void main() {
  tearDown(() => usePlaceZone(null));

  group('1. a world pack that starts in the afternoon', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      resetForecastFetch();
    });

    test('today keeps its morning from the forecast before', () async {
      usePlaceZone('Australia/Sydney');
      final s = Settings(
          placeName: 'Sydney',
          lat: -33.9,
          lon: 151.2,
          country: Country.world,
          placeCc: 'AU',
          placeTz: 'Australia/Sydney');
      // 16 November 2026, AEDT (UTC+11): local midnight is 13:00 UTC the
      // day before. The 12Z run of the 15th starts at 23:00 local; the
      // 00Z run of the 16th at 11:00 local.
      final run12 = DateTime.utc(2026, 11, 15, 12);
      final run00 = DateTime.utc(2026, 11, 16);
      await ForecastCache(
              fetchedUtc: run12.add(const Duration(hours: 4)),
              lat: s.lat,
              lon: s.lon,
              steps: _hours(run12, 120))
          .save();
      final now = run00.add(const Duration(hours: 5)); // 16:00 local
      final got = await withClock(Clock.fixed(now),
          () => fetchForecast(s, source: _Pack(_hours(run00, 120))));
      final today = groupByLocalDay(got.steps)[DateTime(2026, 11, 16)]!;
      // From local midnight, not from 11:00.
      expect(today.first.startUtc, DateTime.utc(2026, 11, 15, 13));
      expect(today, hasLength(24));
      expect(coversDaylight(today, DateTime(2026, 11, 16)), isTrue);
      // Nothing of the old run after the new one starts.
      expect(got.steps.where((x) => !x.startUtc.isBefore(run00)),
          hasLength(120));
      // Kept that way for the morning task.
      expect((await ForecastCache.load())!.steps.first.startUtc,
          DateTime.utc(2026, 11, 15, 13));
    });

    test('no forecast before it, another place or a gap: as it came',
        () async {
      usePlaceZone('Australia/Sydney');
      final s = Settings(placeName: 'Sydney', lat: -33.9, lon: 151.2);
      final run00 = DateTime.utc(2026, 11, 16);
      final now = run00.add(const Duration(hours: 5));
      Future<List<WeatherStep>> fetch() async {
        resetForecastFetch();
        return (await withClock(Clock.fixed(now),
                () => fetchForecast(s, source: _Pack(_hours(run00, 48)))))
            .steps;
      }

      expect((await fetch()).first.startUtc, run00);
      // Another place.
      await ForecastCache(
              fetchedUtc: run00,
              lat: 1,
              lon: 2,
              steps: _hours(DateTime.utc(2026, 11, 15, 12), 48))
          .save();
      expect((await fetch()).first.startUtc, run00);
      // A gap of an hour before the new run.
      await ForecastCache(
              fetchedUtc: run00,
              lat: s.lat,
              lon: s.lon,
              steps: _hours(DateTime.utc(2026, 11, 15, 12), 11))
          .save();
      expect((await fetch()).first.startUtc, run00);
    });
  });

  group('2. "Waarom?" of a run on hourly prices', () {
    test('each hour weighs as long as the run lies in it', () {
      usePlaceZone('Europe/Berlin');
      final day = DateTime(2026, 11, 16);
      // 07:00–22:00 at 100, but 14:00–15:00 at 0 and 13:00 and 15:00 dear.
      double price(int h) => switch (h) {
            13 || 15 => 200,
            14 => 0,
            _ => 100,
          };
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: placeToUtc(DateTime(2026, 11, 16, h)),
              endUtc: placeToUtc(DateTime(2026, 11, 16, h + 1)),
              mean: price(h),
              rank: PriceRank.normal),
      ];
      // A run 13:45–15:15: 15 min at 200, 60 at 0, 15 at 200.
      final from = placeToUtc(DateTime(2026, 11, 16, 13, 45));
      final to = placeToUtc(DateTime(2026, 11, 16, 15, 15));
      final f = hourlyRunFacts(hours, from, to, day)!;
      expect(f.atEurKwh, closeTo((200 * 15 + 200 * 15) / 90 / 1000, 1e-9));
      // Cheaper than an ordinary moment, as the plan chose it.
      expect(f.atEurKwh, lessThan(f.normalEurKwh));
      // A run past the known hours: no sum on half of it.
      expect(
          hourlyRunFacts(hours, placeToUtc(DateTime(2026, 11, 16, 23)),
              placeToUtc(DateTime(2026, 11, 17, 1)), day),
          isNull);
      // The own all-in price counts the same way.
      const own = AllInFormula(
          taxPerKwh: 0, markupPerKwh: 0, vatPercent: 0, currency: 'EUR');
      expect(
          allInMean(hours, own, weight: (h) => runOverlapMinutes(h, from, to)),
          closeTo(f.atEurKwh, 1e-9));
    });
  });

  group('3. "vaste zon" over the night the clocks change', () {
    test('the window is read on the clock, not as time since midnight', () {
      usePlaceZone('Europe/Amsterdam');
      // 26–30 March 2027; summer time starts on Sunday 28 March. Every
      // day 09:30–15:30 on the clock, the Sunday 09:00–15:30.
      DayOutlook day(int i) {
        final d = DateTime(2027, 3, 26 + i);
        final from = d.day == 28 ? 9 * 60 : 9 * 60 + 30;
        return DayOutlook(
            day: d,
            index: i,
            hasForecast: true,
            verdict: DayVerdict.zonnig,
            blockKwh: 5,
            fromUtc: placeToUtc(DateTime(d.year, d.month, d.day, 0, from)),
            toUtc: placeToUtc(DateTime(d.year, d.month, d.day, 15, 30)));
      }

      final week = WeekOutlook(
          days: [for (var i = 0; i < 6; i++) day(i)], floorKwh: 1);
      expect(steadyWindow(week, 0), '570|930');
      expect(wallMinutes(week.days[2].fromUtc!, week.days[2].day), 540);
      final was = debugSteadySunOff;
      debugSteadySunOff = false;
      addTearDown(() => debugSteadySunOff = was);
      expect(
          steadyQuiet(week, 2, stored: '2027-03-26|570|930',
              today: '2027-03-28'),
          isTrue);
    });
  });
}
