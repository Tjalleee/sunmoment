// "De zon is terug" (research of 28 October 2026, §3.4): after a grey
// stretch, one line on today's card, from the model's own expectations.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

final _today = DateTime(2027, 3, 1);

DateTime _ago(int days, [DateTime? from]) {
  final t = from ?? _today;
  return DateTime(t.year, t.month, t.day - days);
}

/// [grey] grey days right before [from] (4 kWh), and before them one day
/// with [sunnyKwh] (none when null).
YieldLog _log(
    {int grey = 40,
    double? sunnyKwh = 18,
    DateTime? from,
    double greyKwh = 4}) {
  final log = YieldLog(baselineK: 1);
  for (var i = 1; i <= grey; i++) {
    log.expected[isoDay(_ago(i, from))] = greyKwh;
  }
  if (sunnyKwh != null) log.expected[isoDay(_ago(grey + 1, from))] = sunnyKwh;
  return log;
}

SunBack? _check(YieldLog log,
        {double todayKwh = 20,
        bool sunny = true,
        double ratedKw = 4,
        DateTime? lastShown}) =>
    sunBackSince(log, _today,
        todayKwh: todayKwh,
        sunny: sunny,
        ratedKw: ratedKw,
        lastShown: lastShown);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the rule', () {
    test('after 40 grey days: since the last day as sunny', () {
      final b = _check(_log())!;
      expect(b.since, _ago(41));
      expect(b.beyondLog, isFalse);
    });

    test('80% of today is as sunny; less is not', () {
      expect(_check(_log(sunnyKwh: 16))!.since, _ago(41));
      // 15.9 is under 80% of 20: the log holds no such day, and goes back
      // only 41 days (under 60).
      expect(_check(_log(sunnyKwh: 15.9)), isNull);
    });

    test('a sunny day 10 days ago: nothing', () {
      expect(_check(_log(grey: 9)), isNull);
    });

    test('too few days stored in between: nothing', () {
      final log = YieldLog(baselineK: 1);
      log.expected[isoDay(_ago(30))] = 18;
      for (var i = 1; i <= 10; i++) {
        log.expected[isoDay(_ago(i))] = 4;
      }
      expect(_check(log), isNull);
    });

    test('no such day in a log of 70 days: "in 2 maanden"', () {
      final b = _check(_log(grey: 70, sunnyKwh: null))!;
      expect(b.beyondLog, isTrue);
      expect(b.since, _ago(70));
      expect(b.months, 2);
      expect(S.zonTerugMaanden(b.months),
          'Zoveel zon had je dak al 2 maanden niet meer.');
      // A shorter log does not know it.
      expect(_check(_log(grey: 50, sunnyKwh: null)), isNull);
    });

    test('not again within 30 days; the same day it stays', () {
      expect(_check(_log(), lastShown: _ago(20)), isNull);
      expect(_check(_log(), lastShown: _ago(31)), isNotNull);
      expect(_check(_log(), lastShown: _today), isNotNull);
    });

    test('only a sunny day with real sun', () {
      expect(_check(_log(), sunny: false), isNull);
      // A dark day is no record: under 1.5 kWh per kW.
      expect(_check(_log(sunnyKwh: 5), todayKwh: 5.9), isNull);
      // Plug-in panels: the bar scales with the roof.
      expect(
          _check(_log(sunnyKwh: 1.6, greyKwh: 0.4),
              todayKwh: 1.8, ratedKw: 0.8),
          isNotNull);
    });

    test('words in every language, without an exclamation mark', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('3'),
            reason: l.name);
        expect(s.zonTerugSinds(DateTime(2026, 10, 3)), isNot(contains('!')));
        // 3, not 2: Arabic and Hebrew say two months as a dual word
        // ("الشهرين", "חודשיים"), without the digit (review 4, #52).
        expect(s.zonTerugMaanden(3), contains('3'), reason: l.name);
      }
      expect(S.zonTerugSinds(DateTime(2026, 10, 3)),
          'Zoveel zon had je dak sinds 3 oktober niet meer.');
    });
  });

  group('on Today', () {
    Future<void> open(WidgetTester t, List<double> clouds) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final today = roofToday();
      final log = _log(from: today)..expected[isoDay(today)] = 22;
      await t.runAsync(log.save);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(today.year, today.month, today.day),
              cloudFactorPerDay: clouds),
        ),
      ));
      await _settle(t);
    }

    testWidgets('one line on the day card, kept for the day', (t) async {
      await atRoofTime(9, 40, () async {
        await open(t, const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
        final since = _ago(41, roofToday());
        expect(find.text(S.zonTerugSinds(since)), findsOneWidget);
        expect(
            await t.runAsync(
                () => SharedPreferencesAsync().getString('sun_back_v1')),
            isoDay(roofToday()));
      });
    });

    testWidgets('"Pak vandaag" goes first', (t) async {
      await atRoofTime(9, 40, () async {
        await open(t, const [1.0, 0.1, 0.1, 0.1, 0.1, 0.1]);
        expect(find.textContaining('Grijp vandaag je kans'), findsOneWidget);
        expect(find.textContaining('Zoveel zon had je dak'), findsNothing);
      });
    });
  });
}
