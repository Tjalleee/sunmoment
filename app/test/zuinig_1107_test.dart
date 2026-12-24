// Battery, network and start (7 November 2026,
// internal notes):
//  1. the time zone database can be read on another core (main() starts
//     it before the settings are read);
//  2. a whole copy of a day's prices is used without asking again (every
//     open and every return to the app asked, and got 304);
//  3. the Danish grid tariff: a "not modified" also counts as checked, so
//     the next ask waits 12 hours again (it asked on every open);
//  4. Today asks for the price files next to the forecast, not after it.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/zuinig_1107_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:timezone/timezone.dart' as tz;

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

const _radiusId = '5790000705689';

Settings _copenhagen({String? grid, bool dynamic = false}) => Settings(
    country: Country.dk,
    language: AppLanguage.nl,
    placeName: 'København',
    lat: 55.68,
    lon: 12.57,
    dkGridId: grid,
    dkGridName: grid == null ? null : 'Radius Elnet A/S',
    timersConfirmed: true)
  ..dynamicContract = dynamic;

/// A forecast that comes only when [done] completes.
class _Slow implements WeatherSource {
  final done = Completer<void>();
  final FakeWeatherSource inner;
  _Slow(this.inner);
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    await done.future;
    return inner.forecast(latitude: latitude, longitude: longitude, days: days);
  }
}

void main() {
  tearDown(() {
    priceFilesUrl = '';
    priceHttpClient = http.Client.new;
  });

  // First: before any other test reads the database here.
  test('1. the time zones, read on another core', () async {
    expect(tz.timeZoneDatabase.locations, isEmpty,
        reason: 'read before this test');
    await loadTzInBackground();
    expect(tz.timeZoneDatabase.locations.length, greaterThan(500));
    expect(tz.local.name, 'Etc/UTC');
    usePlaceZone('Pacific/Auckland');
    expect(placeZoneName, 'Pacific/Auckland');
    // 1 November 2026 12:00 UTC is 01:00 the next day in Auckland (NZDT).
    expect(placeTime(DateTime.utc(2026, 11, 1, 12)),
        DateTime(2026, 11, 2, 1));
    usePlaceZone(null);
    // Again: the same load, nothing read twice.
    expect(identical(loadTzInBackground(), loadTzInBackground()), isTrue);
  });

  test('2. a day\'s prices: the copy, without asking again', () async {
    final store = PriceFileStore.memory();
    var asks = 0;
    final client = MockClient((_) async {
      asks++;
      return http.Response(_fixture('prijs_DK1_2026-11-01.json'), 200,
          headers: {'etag': '"a"'});
    });
    for (var k = 0; k < 3; k++) {
      final p = await fetchDayPrices(PriceZone.dk1, '2026-11-01',
          client: client, store: store, baseUrl: 'https://cdn.example');
      expect(p!.day, '2026-11-01');
    }
    expect(asks, 1);
    // Another day is asked for.
    await fetchDayPrices(PriceZone.dk1, '2026-11-02',
        client: MockClient((_) async {
          asks++;
          return http.Response('', 404);
        }),
        store: store,
        baseUrl: 'https://cdn.example');
    expect(asks, 2);
  });

  test('3. the grid tariff: "not modified" counts as checked', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    priceFilesUrl = 'https://cdn.example';
    var asks = 0, notModified = 0;
    priceHttpClient = () => MockClient((r) async {
          asks++;
          if (r.headers['If-None-Match'] == '"a"') {
            notModified++;
            return http.Response('', 304);
          }
          return http.Response.bytes(
              utf8.encode(_fixture('prijs_net_${_radiusId}_2026-11-03.json')),
              200,
              headers: {'etag': '"a"'});
        });
    final start = DateTime.utc(2026, 11, 3, 6);
    // The settings as the app holds them (Settings.load sets the kept
    // tariff on them).
    final s = _copenhagen(grid: _radiusId);
    Future<void> openAt(Duration later) => withClock(
        Clock.fixed(start.add(later)), () => DkGridStore.refreshFor(s));
    await openAt(Duration.zero);
    expect(asks, 1);
    // 13 hours later: asked, "not modified".
    await openAt(const Duration(hours: 13));
    expect((asks, notModified), (2, 1));
    // Every open after that, for 12 hours: nothing.
    for (final h in [14, 18, 24]) {
      await openAt(Duration(hours: h));
    }
    expect(asks, 2);
    await openAt(const Duration(hours: 26));
    expect(asks, 3);
  });

  testWidgets('4. Today asks for the prices next to the forecast',
      (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    usePlaceZone('Europe/Copenhagen');
    addTearDown(() => usePlaceZone(null));
    useLanguage(AppLanguage.nl);
    final day = DateTime(2026, 11, 1);
    final asked = <String>[];
    priceFilesUrl = 'https://cdn.example';
    priceHttpClient = () => MockClient((r) async {
          asked.add(r.url.path);
          // Copenhagen is in DK2: the same file, for that zone.
          return http.Response(
              _fixture('prijs_DK1_2026-11-01.json')
                  .replaceFirst('"zone":"DK1"', '"zone":"DK2"'),
              200);
        });
    final slow = _Slow(FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day),
        cloudFactorPerDay: const [0.1, 0.1]));
    await withClock(
        Clock.fixed(placeToUtc(DateTime(2026, 11, 1, 9, 30))), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values)
            Locale(l.languageCode, l.countryCode)
        ],
        home: TodayScreen(
            settings: _copenhagen(dynamic: true)..hasPanels = true,
            weather: slow),
      ));
      for (var k = 0; k < 5; k++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      // The forecast has not come yet; the price file was asked for.
      expect(slow.done.isCompleted, isFalse);
      expect(asked, ['/prijs/v1/DK2/2026-11-01.json']);
      slow.done.complete();
      for (var k = 0; k < 8; k++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      // Back in the app: the plan again, the prices from the copy.
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      for (var k = 0; k < 8; k++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(asked, hasLength(1));
    });
    expect(t.takeException(), isNull);
  });
}
