// Robustness review of 6 November 2026: a slow network keeps the last
// good plan on screen, a morning message from an old forecast says no
// times, and a clock set back does not hold the household sync back.

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/today.dart';

import 'achtergrond_2710_test.dart' as bg;
import 'helpers_clock.dart';

/// A forecast that takes [delay] (a network with one bar).
class _SlowSource implements WeatherSource {
  final WeatherSource inner;
  final Duration delay;
  _SlowSource(this.inner, this.delay);
  @override
  String get attribution => inner.attribution;
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    await Future<void>.delayed(delay);
    return inner.forecast(latitude: latitude, longitude: longitude, days: days);
  }
}

void main() {
  group('a slow network keeps the last good plan', () {
    Future<void> open(WidgetTester t, {required bool cache}) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      resetForecastFetch();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'},
        timersConfirmed: true,
      );
      final fake = FakeWeatherSource(firstDayUtc: roofTodayUtc());
      if (cache) {
        await ForecastCache(
          fetchedUtc: utcNow().subtract(const Duration(hours: 2)),
          lat: s.lat,
          lon: s.lon,
          steps: await fake.forecast(latitude: s.lat, longitude: s.lon, days: 4),
          source: 'st',
        ).save();
      }
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
            settings: s,
            weather: _SlowSource(fake, const Duration(seconds: 30))),
      ));
    }

    Future<void> settle(WidgetTester t, Duration step) async {
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(i == 0 ? step : const Duration(milliseconds: 50));
      }
    }

    testWidgets('the cache shows after a few seconds, marked old; then the '
        'new forecast', (t) async {
      await atRoofTime(9, 0, () async {
        await open(t, cache: true);
        await settle(t, kSlowForecast + const Duration(seconds: 1));
        // Cycle 3, group B (20): slow is not "Geen verbinding"
        // (test/invalshoeken_groep_b_test.dart).
        final old = find.textContaining('Nog geen nieuwe verwachting');
        expect(old, findsOneWidget);
        await settle(t, const Duration(seconds: 30));
        expect(old, findsNothing);
      });
    });

    testWidgets('without a cache it waits for the forecast', (t) async {
      await atRoofTime(9, 0, () async {
        await open(t, cache: false);
        await settle(t, kSlowForecast + const Duration(seconds: 1));
        expect(find.textContaining('Geen verbinding'), findsNothing);
        await settle(t, const Duration(seconds: 30));
        expect(find.textContaining('Geen verbinding'), findsNothing);
        expect(find.textContaining('Opnieuw'), findsNothing);
      });
    });
  });

  group('the morning message from an old forecast', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    Future<Map> planned(Duration age) async {
      await bg.setUpNotifications();
      final s = bg.settings();
      final now = DateTime(2027, 6, 15, 21, 0);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 14))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      await planMessages(
          s, byDay, now, buildWeekOutlook(s, byDay, DateTime(2027, 6, 15)),
          lockAtUtc: null,
          inRoofZone: true,
          fetchedUtc: placeToUtc(now).subtract(age));
      return bg.scheduled(1).single.arguments as Map;
    }

    test('a fresh forecast: times', () async {
      final m = await planned(Duration.zero);
      expect(m['title'], isNot(S.vooruitTitel));
      expect(m['title'], contains(':'));
    });

    test('a cache of 34 h (44 h old at 07:30): no times, no buttons',
        () async {
      final m = await planned(const Duration(hours: 34));
      expect(m['title'], S.vooruitTitel);
      expect(m['body'], S.vooruitTekst);
      expect('${m['payload']}', isNot(contains('wasmachine')));
    });
  });

  group('household sync and a clock set back', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      resetSyncThrottle();
      // A widget test above starts the measure store's read in its fake
      // time, where it never ends; saveMates waits for that read
      // (lib/data/measure_log.dart), so start from a clean memory.
      MeasureLog.debugReset();
    });

    test('a sync after the clock went back a day is not held back',
        () async {
      await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
      await startHousehold();
      var gets = 0;
      final client = MockClient((r) async {
        if (r.method == 'GET') gets++;
        return r.method == 'GET'
            ? http.Response('{"devices":{}}', 200)
            : http.Response('', 204);
      });
      final day = DateTime.utc(2027, 6, 15, 12);
      await withClock(Clock.fixed(day), () async {
        expect((await syncHousehold(client: client, url: 'https://x'))?.ok,
            isTrue);
        // Within two minutes: held back, as before.
        expect(await syncHousehold(client: client, url: 'https://x'), isNull);
      });
      await withClock(
          Clock.fixed(day.subtract(const Duration(days: 1))), () async {
        expect((await syncHousehold(client: client, url: 'https://x'))?.ok,
            isTrue);
      });
      expect(gets, 2);
      expect(await Household.load(), isNotNull);
    });
  });
}
