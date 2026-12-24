// Group AB, round 5 (22 December 2026): network, files and offline.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5ab_netwerk_test.dart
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
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show missingHourlyPricesNote;
import 'package:sunmoment/ui/today/today_controller.dart';
import 'package:sunmoment/ui/today/today_model.dart';

import 'helpers_clock.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

const _radiusId = '5790000705689';

void _memoryPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Settings _copenhagen() => Settings(
    country: Country.dk,
    language: AppLanguage.nl,
    placeName: 'København',
    lat: 55.68,
    lon: 12.57,
    dkGridId: _radiusId,
    dkGridName: 'Radius Elnet A/S',
    timersConfirmed: true);

/// A forecast that fails after [delay] for want of a connection.
class _FailsLate implements WeatherSource {
  final Duration delay;
  _FailsLate(this.delay);
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    await Future<void>.delayed(delay);
    throw const SocketException('offline');
  }
}

/// A forecast that fails at once for want of a connection.
class _Offline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      throw http.ClientException('offline');
}

/// A NEM file of [day] (New South Wales, AUD per MWh, per half hour).
String _nemFile(String day, double price) {
  final d = DateTime.parse(day);
  return jsonEncode({
    'v': 1,
    'zone': 'NSW1',
    'day': day,
    'start': nemMidnightUtc(d).toIso8601String(),
    'step': 30,
    'unit': 'AUD/MWh',
    'p': List.filled(48, price),
  });
}

void main() {
  tearDown(() {
    priceFilesUrl = '';
    priceHttpClient = http.Client.new;
    DkGridStore.debugResetFailed();
  });

  group('AB1: the Danish grid tariff after a failed ask', () {
    Future<int> asksOver(http.Response Function() answer,
        List<Duration> opens) async {
      _memoryPrefs();
      priceFilesUrl = 'https://cdn.example';
      var asks = 0;
      var first = true;
      priceHttpClient = () => MockClient((r) async {
            asks++;
            if (first) {
              first = false;
              return http.Response.bytes(
                  utf8.encode(
                      _fixture('prijs_net_${_radiusId}_2026-11-03.json')),
                  200,
                  headers: {'etag': '"a"'});
            }
            return answer();
          });
      final start = DateTime.utc(2026, 11, 3, 6);
      final s = _copenhagen();
      for (final later in opens) {
        await withClock(Clock.fixed(start.add(later)),
            () => DkGridStore.refreshFor(s));
      }
      return asks;
    }

    test('offline: not again within half an hour, then once more',
        () async {
      final asks = await asksOver(
          () => throw http.ClientException('offline'), const [
        Duration.zero,
        Duration(hours: 13), // the copy is old: asked, offline
        Duration(hours: 13, minutes: 5), // every open after it: not
        Duration(hours: 13, minutes: 20),
        Duration(hours: 13, minutes: 31), // half an hour on: asked
      ]);
      expect(asks, 3);
    });

    test('a login page or a server error counts as a failed ask too',
        () async {
      for (final answer in [
        () => http.Response('<html>login</html>', 200,
            headers: {'content-type': 'text/html'}),
        () => http.Response('', 503),
      ]) {
        DkGridStore.debugResetFailed();
        final asks = await asksOver(answer, const [
          Duration.zero,
          Duration(hours: 13),
          Duration(hours: 13, minutes: 1),
          Duration(hours: 13, minutes: 2),
        ]);
        expect(asks, 2);
      }
    });

    test('the kept tariff stays in use after the failed ask', () async {
      await asksOver(() => http.Response('', 500),
          const [Duration.zero, Duration(hours: 13)]);
      expect((await DkGridStore.load())?.id, _radiusId);
    });

    test('without a tariff of the company (picked offline) every open '
        'still asks', () async {
      _memoryPrefs();
      priceFilesUrl = 'https://cdn.example';
      var asks = 0;
      priceHttpClient = () => MockClient((r) async {
            asks++;
            throw http.ClientException('offline');
          });
      final s = _copenhagen();
      for (final m in [0, 1, 2]) {
        await withClock(
            Clock.fixed(DateTime.utc(2026, 11, 3, 6, m)),
            () => DkGridStore.refreshFor(s));
      }
      expect(asks, 3);
      expect(s.dkGridTariff, isNull);
    });

    test('a pick in Settings always asks', () async {
      _memoryPrefs();
      priceFilesUrl = 'https://cdn.example';
      var asks = 0;
      priceHttpClient = () => MockClient((r) async {
            asks++;
            throw http.ClientException('offline');
          });
      await DkGridStore.refresh(_radiusId);
      await DkGridStore.refresh(_radiusId);
      expect(asks, 2);
    });
  });

  test('AB2: a new plan from what is here does not ask for the grid tariff',
      () async {
    _memoryPrefs();
    usePlaceZone('Europe/Copenhagen');
    addTearDown(() => usePlaceZone(null));
    useLanguage(AppLanguage.nl);
    resetForecastFetch();
    priceFilesUrl = 'https://cdn.example';
    var gridAsks = 0;
    priceHttpClient = () => MockClient((r) async {
          if (r.url.path.contains('/net/')) gridAsks++;
          return http.Response('', 500);
        });
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 3, 9)), () async {
      await Access.startTrialIfNeeded();
      final c = TodayController(
          settings: _copenhagen(),
          weather: FakeWeatherSource(firstDayUtc: DateTime.utc(2026, 11, 3)));
      c.start();
      await c.future;
      expect(gridAsks, 1);
      // A failed ask is remembered; forget it, so only the recompute
      // itself could ask now.
      DkGridStore.debugResetFailed();
      c.recompute();
      await c.future;
      c.recompute(keepTab: true);
      await c.future;
      expect(gridAsks, 1);
      c.dispose();
    });
  });

  test('AB3: the price file of a background run stops at its time-out',
      () async {
    priceFilesUrl = 'https://cdn.example';
    final hang = Completer<http.Response>();
    priceHttpClient = () => MockClient((r) => hang.future);
    final s = Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        timersConfirmed: true);
    final watch = Stopwatch()..start();
    final p = await fetchHourlyDayPrices(s, '2026-12-22',
        timeout: const Duration(milliseconds: 200));
    watch.stop();
    expect(p, isNull);
    // Before: the file's own 8 s, whatever the run had left.
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    expect(kPriceFileTimeout, const Duration(seconds: 8));
  });

  test('AB4: a NEM copy is fresh on the app\'s clock', () async {
    final store = PriceFileStore.memory();
    var asks = 0;
    final client = MockClient((r) async {
      asks++;
      return http.Response(_nemFile('2026-12-22', 80), 200);
    });
    final at = DateTime.utc(2026, 12, 21, 20);
    Future<DayPrices?> fetch(Duration later) => withClock(
        Clock.fixed(at.add(later)),
        () => fetchDayPrices(PriceZone.nsw1, '2026-12-22',
            client: client, store: store, baseUrl: 'https://cdn.example'));
    expect(await fetch(Duration.zero), isNotNull);
    expect(asks, 1);
    // Twenty minutes later on the app's clock: the copy, no ask.
    expect(await fetch(const Duration(minutes: 20)), isNotNull);
    expect(asks, 1);
    // Two hours later: the NEM file is remade, so asked again.
    expect(await fetch(const Duration(hours: 2)), isNotNull);
    expect(asks, 2);
  });

  test('AB5: a Wi-Fi login page is not "Gelukt" in the network list',
      () async {
    _memoryPrefs();
    await clearNetLog();
    final c = netLogged(
        MockClient((r) async => http.Response('<html>log in</html>', 200,
            headers: {'content-type': 'text/html; charset=utf-8'})),
        NetService.prices,
        NetSent.priceZone);
    await expectLater(
        getWithTimeout(c, Uri.parse('https://cdn.example/p.json'),
            timeout: const Duration(seconds: 5)),
        throwsA(isA<http.ClientException>()));
    await pumpEventQueue();
    final e = (await recentNetLog()).first;
    expect(e.status, isNull);
    expect(e.ok, isFalse);
    // A real answer still is.
    final ok = netLogged(
        MockClient((r) async => http.Response('{}', 200,
            headers: {'content-type': 'application/json'})),
        NetService.prices,
        NetSent.priceZone);
    await getWithTimeout(ok, Uri.parse('https://cdn.example/p.json'),
        timeout: const Duration(seconds: 5));
    await pumpEventQueue();
    expect((await recentNetLog()).first.ok, isTrue);
  });

  testWidgets(
      'AB6: the kept forecast first says "nothing to do", then "no '
      'connection" once the slow fetch fails for want of one', (t) async {
    await atRoofTime(9, 0, () async {
      _memoryPrefs();
      resetForecastFetch();
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      final fake = FakeWeatherSource(firstDayUtc: roofTodayUtc());
      await ForecastCache(
        fetchedUtc: utcNow().subtract(const Duration(hours: 2)),
        lat: s.lat,
        lon: s.lon,
        steps: await fake.forecast(latitude: s.lat, longitude: s.lon, days: 4),
        source: 'st',
      ).save();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
            settings: s, weather: _FailsLate(const Duration(seconds: 30))),
      ));
      Future<void> settle(Duration step) async {
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump(i == 0 ? step : const Duration(milliseconds: 50));
        }
      }

      await settle(kSlowForecast + const Duration(seconds: 1));
      expect(find.textContaining('Nog geen nieuwe verwachting'),
          findsOneWidget);
      expect(find.textContaining('Geen verbinding'), findsNothing);
      await settle(const Duration(seconds: 30));
      expect(find.textContaining('Nog geen nieuwe verwachting'), findsNothing);
      expect(find.textContaining('Geen verbinding'), findsOneWidget);
    });
  });

  test('AB7: a forecast kept with a time still to come is not "three days '
      'old"', () async {
    _memoryPrefs();
    usePlaceZone('Europe/Amsterdam');
    addTearDown(() => usePlaceZone(null));
    useLanguage(AppLanguage.nl);
    resetForecastFetch();
    final now = placeToUtc(DateTime(2027, 6, 15, 9));
    await withClock(Clock.fixed(now), () async {
      await Access.startTrialIfNeeded();
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      Future<TodayData> openWith(DateTime fetched) async {
        await ForecastCache(
          fetchedUtc: fetched,
          lat: s.lat,
          lon: s.lon,
          steps: await FakeWeatherSource(firstDayUtc: DateTime.utc(2027, 6, 15))
              .forecast(latitude: s.lat, longitude: s.lon, days: 4),
          source: 'w',
        ).save();
        final c = TodayController(settings: s, weather: _Offline());
        c.start();
        final d = await c.future;
        c.dispose();
        return d;
      }

      // Fetched "the day after tomorrow" (the clock ran ahead then).
      final ahead = await openWith(now.add(const Duration(days: 2)));
      expect(ahead.forecast.typical, isTrue);
      expect(ahead.forecast.typicalAfterOld, isFalse);
      // Really four days old: said so.
      final old = await openWith(now.subtract(const Duration(days: 4)));
      expect(old.forecast.typical, isTrue);
      expect(old.forecast.typicalAfterOld, isTrue);
    });
  });

  test('AB8: Today fetches again after a clock set back', () {
    final loaded = DateTime(2026, 12, 22, 14, 0);
    // Forward, as before.
    expect(todayRefreshDue(DateTime(2026, 12, 22, 14, 20), loaded), isFalse);
    expect(todayRefreshDue(DateTime(2026, 12, 22, 14, 31), loaded), isTrue);
    expect(todayRefreshDue(DateTime(2026, 12, 23, 0, 1), loaded), isTrue);
    // Set back two hours: before, never until the next day.
    expect(todayRefreshDue(DateTime(2026, 12, 22, 12, 0), loaded), isTrue);
    expect(todayRefreshDue(DateTime(2026, 12, 22, 13, 50), loaded), isFalse);
  });

  test('AB9: tomorrow\'s prices missing offline say "no connection", not '
      '"not in yet"', () async {
    useLanguage(AppLanguage.nl);
    debugResetUnreachedPrices();
    priceFilesUrl = 'https://cdn.example';
    final s = Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        timersConfirmed: true);
    final tomorrow = DateTime(2026, 12, 23);
    http.Response Function() answer = () => throw http.ClientException('x');
    priceHttpClient = () => MockClient((r) async => answer());
    // No answer at all: no connection.
    expect(await fetchHourlyDayPrices(s, '2026-12-23'), isNull);
    expect(hourlyPricesUnreached(s, '2026-12-23'), isTrue);
    final offline = missingHourlyPricesNote(s, tomorrow, isToday: false);
    expect(offline, contains(S.abUurprijzenGeenVerbinding));
    expect(offline, contains(S.trekOmlaag));
    expect(offline, isNot(contains('middag of avond')));
    // Today keeps its own note (it says to check the internet already).
    expect(missingHourlyPricesNote(s, DateTime(2026, 12, 22), isToday: true),
        S.uurprijzenVandaagNiet);
    // The server answers "not there yet": the usual note again.
    answer = () => http.Response('', 404);
    expect(await fetchHourlyDayPrices(s, '2026-12-23'), isNull);
    expect(hourlyPricesUnreached(s, '2026-12-23'), isFalse);
    expect(missingHourlyPricesNote(s, tomorrow, isToday: false),
        S.uurprijzenNogNiet);
    // Every language has the sentence.
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      expect(S.abUurprijzenGeenVerbinding.trim(), isNotEmpty);
      if (lang != AppLanguage.nl) {
        expect(S.abUurprijzenGeenVerbinding,
            isNot(contains('uurprijzen')), reason: lang.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });

  test('AB11: forced loads on a hanging network are not queued one after '
      'another', () async {
    _memoryPrefs();
    usePlaceZone('Europe/Amsterdam');
    addTearDown(() => usePlaceZone(null));
    useLanguage(AppLanguage.nl);
    resetForecastFetch();
    await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 9))),
        () async {
      await Access.startTrialIfNeeded();
      final src = _Gated();
      final c = TodayController(
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'},
              timersConfirmed: true),
          weather: src);
      c.start();
      await pumpEventQueue();
      expect(src.gates, hasLength(1));
      // Back to the app three times, and "Opnieuw" twice, while the
      // first load hangs: one forced load waits behind it, not five.
      for (var i = 0; i < 5; i++) {
        c.refresh(force: true);
        await pumpEventQueue();
      }
      src.gates[0].complete();
      await pumpEventQueue(times: 50);
      expect(src.gates, hasLength(2));
      final last = c.future;
      src.gates[1].complete();
      await last;
      await pumpEventQueue(times: 50);
      expect(src.gates, hasLength(2));
      // Once it is done, a new forced load asks again.
      c.refresh(force: true);
      await pumpEventQueue();
      expect(src.gates, hasLength(3));
      src.gates[2].complete();
      await c.future;
      c.dispose();
    });
  });

  testWidgets('AB12: no "nothing to do" while the phone\'s clock keeps the '
      'forecast out', (t) async {
    useLanguage(AppLanguage.nl);
    Widget host(Widget child) =>
        MaterialApp(home: Scaffold(body: ListView(children: [child])));
    final since = DateTime.utc(2026, 12, 4, 8);
    // A clock a few minutes off: the forecast still comes by itself.
    await t.pumpWidget(host(StaleBanner(
        since: since, online: true, clockSkew: const Duration(minutes: 20))));
    expect(find.textContaining(S.verouderdOnlineVervolg), findsOneWidget);
    // Two days off: the servers refuse it until the clock is right.
    await t.pumpWidget(host(StaleBanner(
        since: since, online: true, clockSkew: const Duration(days: -2))));
    expect(find.textContaining(S.verouderdOnlineVervolg), findsNothing);
    expect(find.textContaining('Nog geen nieuwe verwachting'), findsOneWidget);
    expect(phoneClockRefuses(const Duration(hours: 25)), isTrue);
    expect(phoneClockRefuses(const Duration(hours: 23)), isFalse);
    expect(phoneClockRefuses(null), isFalse);
  });

  test('AB13: "Waarom?" gives the forecast the time the stale note gives '
      '(the model run), not the fetch', () async {
    _memoryPrefs();
    usePlaceZone('Europe/Amsterdam');
    addTearDown(() => usePlaceZone(null));
    useLanguage(AppLanguage.nl);
    resetForecastFetch();
    final now = DateTime.utc(2027, 6, 15, 8);
    final run = DateTime.utc(2027, 6, 15);
    const lat = 52.1, lon = 5.1;
    final (ci, cj) = cellOf(lat, lon, 4);
    final pack = jsonEncode({
      'v': 2,
      'res': 4,
      'run': '2027-06-15T00:00:00Z',
      'first': '2027-06-15T00:00:00Z',
      'cells': {
        '${ci}_$cj': {
          'b': List.filled(120, 200),
          'd': List.filled(120, 100),
          't': List.filled(120, 180),
        }
      },
    });
    final cdn = MockClient((r) async => r.url.path.contains('/v2/')
        ? http.Response(pack, 200, headers: {'content-type': 'application/json'})
        : http.Response('', 404));
    await withClock(Clock.fixed(now), () async {
      await Access.startTrialIfNeeded();
      final c = TodayController(
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: lat,
              lon: lon,
              applianceIds: {'wasmachine'},
              timersConfirmed: true),
          weather: WorldTileSource(
              client: cdn,
              baseUrl: 'https://cdn.example',
              now: clock.now,
              store: WorldPackStore.memory(),
              fineStore: WorldPackStore.memory()));
      c.start();
      final d = await c.future;
      expect(d.forecast.typical, isFalse);
      expect(d.forecast.staleSinceUtc, isNull);
      expect(d.forecast.fetchedUtc, now);
      expect(d.forecast.shownUtc, run);
      c.viewOf(d, heroAct: (_, _, {help = false}) => null);
      expect(c.forecastAt, run);
      c.dispose();
    });
  });
}

/// Each forecast waits for its own gate.
class _Gated implements WeatherSource {
  final gates = <Completer<void>>[];
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return FakeWeatherSource(firstDayUtc: DateTime.utc(2027, 6, 15))
        .forecast(latitude: latitude, longitude: longitude, days: days);
  }
}
