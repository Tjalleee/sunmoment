// Zuiniger (28 October 2026): less data, fewer wake-ups, a faster start.
// One shared forecast fetch, a compact cache, "not modified" for the world
// packs, fewer household writes and checks, the typical year kept, and the
// startup pipeline skipped when it just ran.
import 'dart:convert';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/typical_year_store.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';

/// Counts its calls; answers after [delay], or fails.
class _Counting implements WeatherSource {
  int calls = 0;
  bool fail = false;
  Duration delay = Duration.zero;
  @override
  String get attribution => 'test';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    calls++;
    await Future<void>.delayed(delay);
    if (fail) throw WeatherUnavailable('offline');
    return FakeWeatherSource(firstDayUtc: DateTime.utc(2027, 6, 16))
        .forecast(latitude: latitude, longitude: longitude, days: days);
  }
}

Settings _nl() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
Settings _world() => Settings(
    placeName: 'Sydney',
    lat: -33.9,
    lon: 151.2,
    country: Country.world,
    placeCc: 'AU',
    placeTz: 'Australia/Sydney');

void _prefs() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
}

final _t0 = DateTime.utc(2027, 6, 16, 8);
Future<T> _at<T>(Duration after, Future<T> Function() body) =>
    withClock(Clock.fixed(_t0.add(after)), body);

void main() {
  late _Counting source;
  setUp(() {
    _prefs();
    resetForecastFetch();
    source = _Counting();
    debugForecastSource = (_) => source;
  });
  tearDown(() => debugForecastSource = null);

  group('1. one forecast fetch for everyone', () {
    test('Today and the startup pipeline at once: one request', () async {
      source.delay = const Duration(milliseconds: 20);
      final s = _nl();
      final results = await _at(Duration.zero,
          () => Future.wait([fetchForecast(s), fetchForecast(s)]));
      expect(source.calls, 1);
      expect(identical(results[0].steps, results[1].steps), isTrue);
    });

    test('again within 10 minutes (world) from memory, later anew', () async {
      final s = _world();
      await _at(Duration.zero, () => fetchForecast(s));
      await _at(const Duration(minutes: 9), () => fetchForecast(s));
      expect(source.calls, 1);
      await _at(const Duration(minutes: 11), () => fetchForecast(s));
      expect(source.calls, 2);
    });

    // Since own weather first (kOwnWeatherFirst, 10 December 2026) a
    // detailed country also asks our world files first, so it gets the
    // 10 minutes of the world files, not the 30 of the stations.
    test('own weather first: Utrecht is used again for 10 minutes, as the '
        'world', () async {
      final s = _nl();
      expect(forecastSourceKey(s), 'w');
      await _at(Duration.zero, () => fetchForecast(s));
      await _at(const Duration(minutes: 9), () => fetchForecast(s));
      expect(source.calls, 1);
      await _at(const Duration(minutes: 11), () => fetchForecast(s));
      expect(source.calls, 2);
    });

    test('a pull on Today always asks the network', () async {
      final s = _nl();
      await _at(Duration.zero, () => fetchForecast(s));
      await _at(const Duration(minutes: 1), () => fetchForecast(s, force: true));
      expect(source.calls, 2);
    });

    test('another isolate (the morning task) uses the young cache', () async {
      final s = _nl();
      await _at(Duration.zero, () => fetchForecast(s));
      resetForecastFetch(); // as a new isolate: nothing in memory
      final got = await _at(const Duration(minutes: 5), () => fetchForecast(s));
      expect(source.calls, 1);
      expect(got.fetchedUtc, _t0);
      expect(got.staleSinceUtc, isNull);
      expect(got.steps, isNotEmpty);
    });

    test('another place, or a cache of the other kind: fetched', () async {
      await _at(Duration.zero, () => fetchForecast(_nl()));
      final moved = _nl()
        ..lat = 51.9
        ..lon = 4.5;
      await _at(const Duration(minutes: 1), () => fetchForecast(moved));
      expect(source.calls, 2);
      // A cache without a kind (from an older version) is not "fresh".
      resetForecastFetch();
      final old = await ForecastCache.load();
      await ForecastCache(
              fetchedUtc: old!.fetchedUtc,
              lat: old.lat,
              lon: old.lon,
              steps: old.steps)
          .save();
      await _at(const Duration(minutes: 2), () => fetchForecast(moved));
      expect(source.calls, 3);
    });

    test('an error reaches the caller, and is not kept', () async {
      source.fail = true;
      final s = _nl();
      await expectLater(_at(Duration.zero, () => fetchForecast(s)),
          throwsA(isA<WeatherUnavailable>()));
      source.fail = false;
      await _at(const Duration(seconds: 5), () => fetchForecast(s));
      expect(source.calls, 2);
    });

    test('a source of a test or preview is always asked', () async {
      final own = _Counting();
      final s = _nl();
      await _at(Duration.zero, () => fetchForecast(s, source: own));
      await _at(Duration.zero, () => fetchForecast(s, source: own));
      expect(own.calls, 2);
      expect(source.calls, 0);
    });

    test('an old world pack keeps its stale stamp', () async {
      if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
        markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export');
        return;
      }
      final pack =
          File('test/fixtures/wereldweer_p_50_0.json').readAsStringSync();
      final run = DateTime.utc(2026, 10, 23);
      final now = run.add(const Duration(hours: 34));
      debugForecastSource = (_) => WorldTileSource(
          baseUrl: 'https://tiles.example',
          now: () => now,
          store: WorldPackStore.memory(),
          client: MockClient((_) async => http.Response(pack, 200)));
      final s = _world()
        ..lat = 52.1
        ..lon = 5.1;
      final got = await withClock(Clock.fixed(now), () => fetchForecast(s));
      expect(got.fetchedUtc, run);
      expect(got.staleSinceUtc, run);
      expect((await ForecastCache.load())!.fetchedUtc, run);
    });
  });

  group('15. a compact forecast cache', () {
    test('a third of the size, the same forecast', () async {
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 16),
              cloudFactorPerDay: [1, 0.4, 0.7, 0.2, 0.9, 1])
          .forecast(latitude: 52.1, longitude: 5.1, days: 6);
      final cache = ForecastCache(
          fetchedUtc: _t0, lat: 52.1, lon: 5.1, steps: steps, source: 'st');
      final json = jsonEncode(cache.toJson());
      final back = ForecastCache.fromJson(
          jsonDecode(json) as Map<String, dynamic>);
      expect(back.fetchedUtc, _t0);
      expect(back.source, 'st');
      expect(back.steps, hasLength(steps.length));
      for (var i = 0; i < steps.length; i++) {
        final a = steps[i], b = back.steps[i];
        expect(b.startUtc, a.startUtc);
        expect(b.duration, a.duration);
        expect(b.ghi, closeTo(a.ghi, 0.05));
        expect(b.dni, closeTo(a.dni, 0.05));
        expect(b.dhi, closeTo(a.dhi, 0.05));
        expect(b.temperatureC, closeTo(a.temperatureC, 0.05));
        expect(b.windMs, closeTo(a.windMs, 0.05));
      }
      // The old format of the same forecast, for the size.
      final old = jsonEncode({
        'fetchedUtc': _t0.toIso8601String(),
        'lat': 52.1,
        'lon': 5.1,
        'steps': [
          for (final s in steps)
            {
              't': s.startUtc.toIso8601String(),
              'd': s.duration.inMinutes,
              'g': s.ghi,
              'b': s.dni,
              'h': s.dhi,
              'c': s.temperatureC,
              'w': s.windMs,
            }
        ],
      });
      expect(json.length, lessThan(old.length / 2));
    });

    test('an old cache is still read', () {
      final old = {
        'fetchedUtc': '2027-06-16T08:00:00.000Z',
        'lat': 52.1,
        'lon': 5.1,
        'steps': [
          {
            't': '2027-06-16T10:00:00.000Z',
            'd': 60,
            'g': 512.25,
            'b': 600.5,
            'h': 100.125,
            'c': 18.5,
            'w': 3.25,
            'e': true,
          }
        ],
      };
      final c = ForecastCache.fromJson(old);
      expect(c.fetchedUtc, _t0);
      expect(c.source, isNull);
      expect(c.steps.single.ghi, 512.25);
      expect(c.steps.single.estimated, isTrue);
    });

    test('irregular steps keep their own times', () {
      final steps = [
        WeatherStep(
            startUtc: DateTime.utc(2027, 6, 16, 10),
            duration: const Duration(minutes: 30),
            ghi: 1,
            dni: 2,
            dhi: 3,
            temperatureC: 4,
            windMs: 5,
            estimated: true),
        WeatherStep(
            startUtc: DateTime.utc(2027, 6, 16, 10, 30),
            duration: const Duration(minutes: 30),
            ghi: 1,
            dni: 2,
            dhi: 3,
            temperatureC: -4.5,
            windMs: 5),
      ];
      final back = ForecastCache.fromJson(jsonDecode(jsonEncode(
          ForecastCache(fetchedUtc: _t0, lat: 1, lon: 2, steps: steps)
              .toJson())) as Map<String, dynamic>);
      expect(back.steps.map((s) => s.startUtc), steps.map((s) => s.startUtc));
      expect(back.steps.map((s) => s.duration.inMinutes), [30, 30]);
      expect(back.steps.map((s) => s.estimated), [true, false]);
      expect(back.steps.last.temperatureC, -4.5);
    });
  });

  group('4. world packs: "not modified"', () {
    if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export'));
      return;
    }
    final pack =
        File('test/fixtures/wereldweer_p_50_0.json').readAsStringSync();
    DateTime clock() => DateTime.utc(2026, 10, 23, 12);

    test('the second time asked with the validators; a 304 is used',
        () async {
      final asked = <Map<String, String>>[];
      final store = WorldPackStore.memory();
      final client = MockClient((r) async {
        asked.add(r.headers);
        if (r.headers['If-None-Match'] == '"v1"') {
          return http.Response('', 304);
        }
        return http.Response(pack, 200, headers: {
          'etag': '"v1"',
          'last-modified': 'Thu, 22 Oct 2026 20:49:23 GMT',
        });
      });
      WorldTileSource src() => WorldTileSource(
          baseUrl: 'https://tiles.example',
          now: clock,
          client: client,
          store: store);
      final first = await src().forecast(latitude: 52.1, longitude: 5.1);
      expect(asked.first.containsKey('If-None-Match'), isFalse);
      final second = src();
      final again = await second.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked.last['If-None-Match'], '"v1"');
      expect(asked.last['If-Modified-Since'], 'Thu, 22 Oct 2026 20:49:23 GMT');
      expect(again.length, first.length);
      for (var i = 0; i < first.length; i++) {
        expect(again[i].startUtc, first[i].startUtc);
        expect(again[i].ghi, first[i].ghi);
        expect(again[i].dni, first[i].dni);
      }
      expect(second.lastRunUtc, DateTime.utc(2026, 10, 23));
      // Only the cell of the place is kept, not the whole pack.
      final kept = await store.read();
      expect(kept!.cell.keys.toSet(), {'run', 'first', 'b', 'd', 't'});
      expect(kept.place, '104_10');
    });

    test('another place in the pack asks for all of it', () async {
      final asked = <Map<String, String>>[];
      final store = WorldPackStore.memory();
      final client = MockClient((r) async {
        asked.add(r.headers);
        return http.Response(pack, 200, headers: {'etag': '"v1"'});
      });
      final src = WorldTileSource(
          baseUrl: 'https://tiles.example',
          now: clock,
          client: client,
          store: store);
      await src.forecast(latitude: 52.1, longitude: 5.1);
      await src.forecast(latitude: 51.4, longitude: 5.5);
      expect(asked.last.containsKey('If-None-Match'), isFalse);
    });

    test('a 304 for a pack that is too old by now: refused', () async {
      final store = WorldPackStore.memory();
      var now = DateTime.utc(2026, 10, 23, 12);
      final client = MockClient((r) async => r.headers['If-None-Match'] != null
          ? http.Response('', 304)
          : http.Response(pack, 200, headers: {'etag': '"v1"'}));
      final src = WorldTileSource(
          baseUrl: 'https://tiles.example',
          now: () => now,
          client: client,
          store: store);
      await src.forecast(latitude: 52.1, longitude: 5.1);
      // More than 72 hours after the run (review 6, §19.2; was 48).
      now = DateTime.utc(2026, 10, 26, 1);
      expect(() => src.forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<WeatherUnavailable>()));
    });
  });

  group('3. fewer household writes', () {
    test('an unchanged log is not written again, but once a day', () async {
      final seen = <String>[];
      final store = <String, String>{};
      final client = MockClient((r) async {
        seen.add('${r.method} ${r.url}');
        if (r.method == 'GET') {
          return http.Response(jsonEncode({'devices': store}), 200);
        }
        store[r.url.pathSegments.last] = r.body;
        return http.Response('', 204);
      });
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(_nl().toJson())});
      final h = await startHousehold();
      Future<SyncResult?> run(Duration after) {
        resetSyncThrottle();
        return _at(after,
            () => syncHousehold(client: client, url: 'https://s.example'));
      }

      expect((await run(Duration.zero))!.ok, isTrue);
      expect(seen.first,
          'GET https://s.example/v1/${h.id}?except=${h.deviceId}');
      expect(seen.where((c) => c.startsWith('PUT')), hasLength(1));
      // Nothing new: no write, still "bijgewerkt".
      final r = await run(const Duration(hours: 2));
      expect(r!.ok, isTrue);
      expect(seen.where((c) => c.startsWith('PUT')), hasLength(1));
      // A new run: written.
      await _at(const Duration(hours: 3), () async {
        final today = placeNow();
        await SunLog([]).logDone(
            DateTime(today.year, today.month, today.day), 'wasmachine');
      });
      await run(const Duration(hours: 3));
      expect(seen.where((c) => c.startsWith('PUT')), hasLength(2));
      // Nothing new, but a day later: written, so the others keep
      // counting this phone.
      await run(const Duration(hours: 4));
      expect(seen.where((c) => c.startsWith('PUT')), hasLength(2));
      await run(const Duration(hours: 24));
      expect(seen.where((c) => c.startsWith('PUT')), hasLength(3));
      expect((await Household.load())!.lastSyncUtc, isNotNull);
    });

    test('the hash leaves out only the time of writing', () async {
      final a = {'v': 1, 'entries': ['x'], 'at': 1};
      final b = {'v': 1, 'entries': ['x'], 'at': 2};
      final c = {'v': 1, 'entries': ['y'], 'at': 1};
      expect(await payloadHash(a), await payloadHash(b));
      expect(await payloadHash(a), isNot(await payloadHash(c)));
    });
  });

  test('2. household checks: 30 s, 60 s, then every 2 minutes, 10 minutes',
      () {
    final d = pollDelays();
    expect(d.map((x) => x.inSeconds), [30, 60, 120, 120, 120, 120]);
    expect(d.fold(Duration.zero, (a, b) => a + b),
        lessThanOrEqualTo(const Duration(minutes: 10)));
  });

  group('6. the startup pipeline after a recent run', () {
    test('skipped within an hour for the same settings, not after', () async {
      final s = _nl();
      await _at(Duration.zero, () => markPipelineRan(s));
      expect(await _at(const Duration(minutes: 30), () => pipelineRanRecently(s)),
          isTrue);
      expect(await _at(const Duration(minutes: 61), () => pipelineRanRecently(s)),
          isFalse);
      // A changed setting (a new notification time): plan again.
      final changed = _nl()..notifyHour = 6;
      expect(
          await _at(const Duration(minutes: 30),
              () => pipelineRanRecently(changed)),
          isFalse);
    });

    // Fixer 29 (review 72): a run before tomorrow's prices are asked for
    // does not stand for an app start after.
    test('not across the hour tomorrow\'s prices are asked for', () async {
      final s = _nl();
      // 14:30 on the place's clock (the phone's zone in a UTC run too).
      final local = await _at(Duration.zero, () async => placeNow());
      final to1430 = Duration(minutes: (14 * 60 + 30) -
          (local.hour * 60 + local.minute));
      await _at(to1430, () => markPipelineRan(s));
      expect(
          await _at(to1430 + const Duration(minutes: 20),
              () => pipelineRanRecently(s)),
          isTrue);
      expect(
          await _at(to1430 + const Duration(minutes: 40),
              () => pipelineRanRecently(s)),
          isFalse);
    });

    test('never ran: runs', () async {
      expect(await pipelineRanRecently(_nl()), isFalse);
    });
  });

  test('7. the typical year is kept for the next start', () async {
    await loadTypicalYears();
    final system = (_nl()..yearlyKwh = 4000).toPvSystem();
    final computed = <String>[];
    final keep = onTypicalYearComputed;
    onTypicalYearComputed = (k, v) {
      computed.add(k);
      keep?.call(k, v);
    };
    addTearDown(() => onTypicalYearComputed = keep);
    final kwh = typicalYearKwh(system, 50.123, 4.567);
    expect(computed, hasLength(1));
    // Kept on the phone, for this app build.
    await Future<void>.delayed(Duration.zero);
    final raw = await SharedPreferencesAsync().getString('typical_year_v1');
    expect((jsonDecode(raw!)['kwh'] as Map).values, contains(kwh));
    // Seeded (as at the next start): no computation.
    seedTypicalYears({computed.single: kwh});
    expect(typicalYearKwh(system, 50.123, 4.567), kwh);
    expect(computed, hasLength(1));
  });

  test('5. the time zone database is loaded once', () {
    ensureTzLoaded();
    final sw = Stopwatch()..start();
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    expect(sw.elapsedMilliseconds, lessThan(20));
  });
}
