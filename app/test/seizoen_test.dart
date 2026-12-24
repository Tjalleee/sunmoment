// Group "seizoen" (internal notes §2): E5 "Voor deze tijd
// van het jaar is dit een goede dag" (kSeasonGoodDay) and N12 with the
// month part of N2, the month's sun against an ordinary month
// (kMonthWeatherLine), both from the PVGIS typical year the app has
// (core/season_normal.dart).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/flag_messages.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart' show buildWeekOutlook;
import 'package:sunmoment/core/day_plan.dart' show DayVerdict;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart' show typicalYearKwh;
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/season_normal.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/extras.dart';

Settings utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    S = const StringsNl();
  });
  tearDown(() {
    usePlaceZone(null);
    seasonGoodDayEnabled = kSeasonGoodDay;
    monthWeatherLineEnabled = kMonthWeatherLine;
  });

  test('switches: E5 on, N12 off until the owner has looked', () {
    expect(kSeasonGoodDay, isTrue);
    expect(kMonthWeatherLine, isFalse);
  });

  group('the typical month (PVGIS)', () {
    test('months add up to the typical year; shares unchanged', () {
      final pv = utrecht().toPvSystem();
      final kwh = typicalMonthKwh(pv, 52.1, 5.1);
      expect(kwh, hasLength(12));
      expect(kwh.fold(0.0, (a, b) => a + b),
          closeTo(typicalYearKwh(pv, 52.1, 5.1), 1e-6));
      final shares = monthSunShares(pv, 52.1, 5.1)!;
      expect(shares.fold(0.0, (a, b) => a + b), closeTo(1, 1e-9));
      for (var m = 0; m < 12; m++) {
        expect(shares[m] * kwh.fold(0.0, (a, b) => a + b),
            closeTo(kwh[m], 1e-6));
      }
    });

    test('an ordinary June day gives far more than a December one', () {
      final pv = utrecht().toPvSystem();
      final june = typicalDayKwh(pv, 52.1, 5.1, 2026, 6)!;
      final dec = typicalDayKwh(pv, 52.1, 5.1, 2026, 12)!;
      expect(june, greaterThan(3 * dec));
      // Over the month's own days.
      expect(dec * 31, closeTo(typicalMonthKwh(pv, 52.1, 5.1)[11], 1e-6));
    });
  });

  group('E5: good for the time of year', () {
    // fixer 97: an ordinary day of the date, not the month's average day.
    test('the ordinary day follows the date within a month', () {
      final pv = utrecht().toPvSystem();
      double on(int m, int d) => typicalDayKwhOn(pv, 52.1, 5.1,
          DateTime(2026, m, d))!;
      double avg(int m) => typicalDayKwh(pv, 52.1, 5.1, 2026, m)!;
      // The middle of the month: the month's own average day.
      expect(on(3, 16), closeTo(avg(3), 1e-9));
      // Spring grows: the end of March is above March's average, towards
      // April's; the start below it, towards February's.
      expect(on(3, 31), greaterThan(avg(3)));
      expect(on(3, 31), lessThan(avg(4)));
      expect(on(3, 1), lessThan(avg(3)));
      expect(on(3, 1), greaterThan(avg(2)));
      // Autumn shrinks: the start of October above its average.
      expect(on(10, 1), greaterThan(avg(10)));
      // Across the turn of the year too (December is the darkest month).
      expect(on(1, 1), lessThan(avg(1) + 1e-9));
      expect(on(12, 31), greaterThan(avg(12) - 1e-9));
      // Every day of the year has a value, and it never jumps at a month's
      // turn.
      for (var m = 1; m <= 12; m++) {
        final last = DateTime(2026, m + 1, 0);
        final next = last.add(const Duration(days: 1));
        final a = typicalDayKwhOn(pv, 52.1, 5.1, last)!;
        final b = typicalDayKwhOn(pv, 52.1, 5.1, next)!;
        expect((a - b).abs(), lessThan(0.1 * a), reason: '$last');
      }
    });

    test('only a mixed day clearly above an ordinary one', () {
      expect(goodForTheSeason(mixed: true, todayKwh: 5, typicalKwh: 4),
          isTrue);
      expect(goodForTheSeason(mixed: true, todayKwh: 4.9, typicalKwh: 4),
          isFalse,
          reason: 'below a quarter above');
      expect(goodForTheSeason(mixed: false, todayKwh: 9, typicalKwh: 4),
          isFalse,
          reason: 'sunny or low-sun days have their own line');
      expect(goodForTheSeason(mixed: true, todayKwh: null, typicalKwh: 4),
          isFalse);
      expect(goodForTheSeason(mixed: true, todayKwh: 9, typicalKwh: null),
          isFalse);
      expect(goodForTheSeason(mixed: true, todayKwh: 9, typicalKwh: 0),
          isFalse);
    });
  });

  group('N12: the month against an ordinary one', () {
    Map<String, double> month(int days, double kwh,
            {int year = 2026, int m = 10}) =>
        {
          for (var d = 1; d <= days; d++)
            isoDay(DateTime(year, m, d)): kwh,
        };

    test('less, usual, more', () {
      expect(monthSunVsUsual(month(25, 7.9), 2026, 10, typicalKwh: 10),
          MonthSun.less);
      expect(monthSunVsUsual(month(25, 8.1), 2026, 10, typicalKwh: 10),
          MonthSun.usual);
      expect(monthSunVsUsual(month(25, 11.9), 2026, 10, typicalKwh: 10),
          MonthSun.usual);
      expect(monthSunVsUsual(month(25, 12.1), 2026, 10, typicalKwh: 10),
          MonthSun.more);
    });

    test('a missing day is no dark day; too few days say nothing', () {
      expect(
          monthSunVsUsual(month(kMonthSunMinDays, 10), 2026, 10,
              typicalKwh: 10),
          MonthSun.usual);
      expect(
          monthSunVsUsual(month(kMonthSunMinDays - 1, 1), 2026, 10,
              typicalKwh: 10),
          isNull);
      expect(monthSunVsUsual(month(30, 1), 2026, 10, typicalKwh: null),
          isNull);
    });

    test('only that month counts', () {
      final log = {
        ...month(25, 10),
        ...month(30, 1, m: 9),
        ...month(30, 1, m: 11),
        ...month(30, 1, year: 2025),
      };
      expect(monthSunVsUsual(log, 2026, 10, typicalKwh: 10), MonthSun.usual);
    });

    test('the line in two languages; the message adds it', () {
      expect(monthSunText(MonthSun.less),
          'Er was minder zon dan normaal voor deze tijd van het jaar. '
          'Dat lag aan het weer, niet aan jou.');
      S = const StringsEn();
      expect(monthSunText(MonthSun.more),
          'There was more sun than usual for this time of year.');
      S = const StringsNl();
      const m = SunMonth(
          year: 2026,
          month: 10,
          runs: 9,
          days: 6,
          kwh: 10,
          perAppliance: {'wasmachine': 9},
          together: false);
      expect(buildMonthMessage(m)!.body, S.maandBeurten(9, 6, samen: false));
      expect(buildMonthMessage(m, weather: MonthSun.usual)!.body,
          '${S.maandBeurten(9, 6, samen: false)}\n${S.maandZonGewoon}');
    });

    test('the message reads the stored log, only when switched on',
        () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = utrecht();
      final typical =
          typicalDayKwh(s.yieldYardstick(1), s.lat, s.lon, 2026, 10)!;
      final l = YieldLog(baselineK: 1)
        ..expected.addAll(month(25, typical * 0.5));
      await l.save();
      const m = SunMonth(
          year: 2026,
          month: 10,
          runs: 9,
          days: 6,
          kwh: 10,
          perAppliance: {},
          together: false);
      monthWeatherLineEnabled = false;
      expect(await monthWeatherFor(s, m), isNull);
      monthWeatherLineEnabled = true;
      expect(await monthWeatherFor(s, m), MonthSun.less);
    });

    testWidgets('the month card shows the line only when given', (t) async {
      const m = SunMonth(
          year: 2026,
          month: 10,
          runs: 9,
          days: 6,
          kwh: 10,
          perAppliance: {},
          together: false);
      Future<void> show(MonthSun? w) => t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MonthCard(month: m, onClose: () {}, weather: w))));
      await show(null);
      expect(find.byKey(const ValueKey('maand_weer')), findsNothing);
      await show(MonthSun.less);
      expect(find.text(S.maandZonMinder), findsOneWidget);
    });
  });

  group('E5 on Today', () {
    // A fixed autumn day, so the test does not depend on when it runs.
    final day = DateTime(2026, 10, 14);
    final at = DateTime(2026, 10, 14, 9, 40);

    /// The cloud factor that makes [day] a mixed day for Utrecht.
    Future<double> mixedFactor() async {
      for (final f in [0.3, 0.4, 0.5, 0.6, 0.7, 0.8]) {
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: [f, 1, 1, 1, 1, 1])
            .forecast(latitude: 52.1, longitude: 5.1, days: 6);
        final week = buildWeekOutlook(utrecht(), groupByLocalDay(steps), day);
        if (week.days.first.verdict == DayVerdict.wisselend) return f;
      }
      fail('no mixed day');
    }

    Future<void> open(WidgetTester t, {required double todayKwh}) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final f = (await t.runAsync(mixedFactor))!;
      final l = YieldLog(baselineK: 1);
      // Earlier days as bright as today: no "De zon is terug", no record.
      for (var i = 1; i <= 20; i++) {
        l.expected[isoDay(DateTime(day.year, day.month, day.day - i))] =
            todayKwh * 2;
      }
      l.expected[isoDay(day)] = todayKwh;
      await t.runAsync(l.save);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: utrecht(),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(day.year, day.month, day.day),
              cloudFactorPerDay: [f, 1, 1, 1, 1, 1]),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    double typical() =>
        typicalDayKwhOn(utrecht().yieldYardstick(1), 52.1, 5.1, day)!;

    testWidgets('a mixed day well above an ordinary October day', (t) async {
      seasonGoodDayEnabled = true;
      await withClock(Clock.fixed(placeToUtc(at)), () async {
        await open(t, todayKwh: typical() * 1.5);
        expect(find.byKey(const ValueKey('seizoen_goede_dag')),
            findsOneWidget);
        expect(find.text(S.seizoenGoedeDag), findsOneWidget);
      });
    });

    testWidgets('an ordinary day: no line', (t) async {
      seasonGoodDayEnabled = true;
      await withClock(Clock.fixed(placeToUtc(at)), () async {
        await open(t, todayKwh: typical());
        expect(find.byKey(const ValueKey('seizoen_goede_dag')), findsNothing);
      });
    });

    testWidgets('switched off: no line', (t) async {
      seasonGoodDayEnabled = false;
      await withClock(Clock.fixed(placeToUtc(at)), () async {
        await open(t, todayKwh: typical() * 1.5);
        expect(find.byKey(const ValueKey('seizoen_goede_dag')), findsNothing);
      });
    });
  });
}
