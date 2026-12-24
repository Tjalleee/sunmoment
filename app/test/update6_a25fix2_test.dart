// a25fix2: weather, sun model, pipeline and live link (25-expert logic
// audit of 22 November 2026, items weather-1..3, robust-1..2, pv-1..2,
// settings-3, logs-1, devices-1..3).
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/clear_share_towns.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/single_flight.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart'
    show WeatherUnavailable, groupByLocalDay;
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/knmi_nl.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/refind.dart';

import 'dart:io';

const _hour = Duration(hours: 1);

List<WeatherStep> _steps(DateTime first, int n, {double ghi = 100}) => [
      for (var i = 0; i < n; i++)
        WeatherStep(
            startUtc: first.add(_hour * i),
            duration: _hour,
            ghi: ghi,
            dni: 0,
            dhi: ghi,
            temperatureC: 8,
            windMs: 3)
    ];

class _Stations implements WeatherSource {
  final bool fail;
  _Stations({this.fail = false});
  @override
  String get attribution => 'Bright Sky';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    if (fail) throw WeatherUnavailable('Bright Sky gaf status 503');
    return _steps(DateTime.utc(2026, 11, 22), 96);
  }
}

String _pack(String run, {Map<String, Object>? k}) => jsonEncode({
      'v': 2,
      'res': 4,
      'run': run,
      'first': run,
      'hours': 120,
      'cells': {
        '208_20': {
          'b': List.filled(120, 0),
          'd': List.filled(120, 50),
          't': List.filled(120, 60),
          'k': ?k,
        }
      },
    });

Map<String, Object> _k(String f) => {
      'f': f,
      'b': List.filled(48, 0),
      'd': List.filled(48, 300),
      't': List.filled(48, 40),
    };

WorldTileSource _world(String pack, DateTime now,
        {Duration delay = Duration.zero}) =>
    WorldTileSource(
      baseUrl: 'https://weer.example.dev',
      now: () => now,
      store: WorldPackStore.memory(),
      client: MockClient((r) async {
        if (delay > Duration.zero) await Future<void>.delayed(delay);
        return http.Response(pack, 200);
      }),
    );

final class _FullDisk extends InMemorySharedPreferencesAsync {
  _FullDisk() : super.empty();
  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) async {
    if (key == 'forecast_cache_v1') throw Exception('No space left on device');
    return super.setString(key, value, options);
  }
}

class _Counting implements WeatherSource {
  int calls = 0;
  final _inner = FakeWeatherSource(firstDayUtc: DateTime.utc(2027, 6, 16));
  @override
  String get attribution => _inner.attribution;
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) {
    calls++;
    return _inner.forecast(
        latitude: latitude, longitude: longitude, days: days);
  }
}

class _R implements DeviceReader {
  _R(this.source, this.f);
  @override
  final String source;
  final Future<LiveReading> Function() f;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) => f();
}

class _Refinder extends DeviceRefinder {
  _Refinder() : super(browse: (_) async => const <FoundService>[], ios: false);
  @override
  Future<String?> identify(DeviceConfig d) async => 'aabbccddeeff';
}

DeviceConfig _dev(DeviceProtocol p, String host) => DeviceConfig(
    protocol: p, host: host, label: p.brand, addedAt: '2026-11-22');

void main() {
  tearDown(() {
    knmiForecastNlEnabled = kKnmiForecastNl;
    knmiExtraWait = const Duration(seconds: 4);
    debugForecastSource = null;
  });

  group('weather-1: an old KNMI run is not spliced in', () {
    test('KNMI run 31 h old: no hour from KNMI, usedKnmi false', () async {
      knmiForecastNlEnabled = true;
      final now = DateTime.utc(2026, 11, 22, 17);
      final world =
          _world(_pack('2026-11-21T12:00Z', k: _k('2026-11-21T10:00Z')), now);
      final src = KnmiNlWeatherSource(
          FallbackWeatherSource(_Stations(), world), world);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(world.lastKnmiRunUtc, DateTime.utc(2026, 11, 21, 10));
      expect(steps.any((s) => s.knmi), isFalse);
      expect(src.usedKnmi, isFalse);
      expect(src.attribution, 'Bright Sky');
    });

    test('a young KNMI run (3 h) is still used', () async {
      knmiForecastNlEnabled = true;
      final now = DateTime.utc(2026, 11, 22, 13);
      final world =
          _world(_pack('2026-11-22T12:00Z', k: _k('2026-11-22T10:00Z')), now);
      final src = KnmiNlWeatherSource(
          FallbackWeatherSource(_Stations(), world), world);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(steps.any((s) => s.knmi), isTrue);
      expect(src.usedKnmi, isTrue);
      // The stamp stays the base's (Bright Sky: current).
      expect(forecastStamp(src, nowUtc: now).runUtc, isNull);
    });

    test('knmiRunYoung', () {
      final now = DateTime.utc(2026, 11, 22, 12);
      expect(knmiRunYoung(null, now), isFalse);
      expect(knmiRunYoung(now.subtract(const Duration(hours: 12)), now), isTrue);
      expect(knmiRunYoung(now.subtract(const Duration(hours: 13)), now),
          isFalse);
    });
  });

  group('weather-2 / robust-1: what _fetch stores', () {
    test('a stale pack does not replace a newer cached forecast', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      resetForecastFetch();
      final now = DateTime.utc(2026, 11, 22, 9);
      await withClock(Clock.fixed(now), () async {
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
        await ForecastCache(
          fetchedUtc: now.subtract(_hour),
          lat: s.lat,
          lon: s.lon,
          steps: _steps(DateTime.utc(2026, 11, 22), 96, ghi: 400),
          source: 'st',
        ).save();
        final world = _world(_pack('2026-11-20T17:00Z'), now);
        final src = FallbackWeatherSource(_Stations(fail: true), world);
        final got = await fetchForecast(s, source: src);
        expect(got.steps.first.ghi, 400);
        expect(got.fetchedUtc, now.subtract(_hour));
        expect(got.staleSinceUtc, isNull);
        final cache = await ForecastCache.load();
        expect(cache!.fetchedUtc, now.subtract(_hour));
        expect(cache.steps.first.ghi, 400);
      });
    });

    test('impl3-23: a newer cache without a run but 50 h old shows as old',
        () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      resetForecastFetch();
      final now = DateTime.utc(2026, 11, 22, 9);
      await withClock(Clock.fixed(now), () async {
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
        final at = now.subtract(const Duration(hours: 50));
        await ForecastCache(
          fetchedUtc: at,
          lat: s.lat,
          lon: s.lon,
          steps: _steps(DateTime.utc(2026, 11, 20), 120, ghi: 400),
          source: 'st',
        ).save();
        final world = _world(_pack('2026-11-20T00:00Z'), now);
        final src = FallbackWeatherSource(_Stations(fail: true), world);
        final got = await fetchForecast(s, source: src);
        expect(got.steps.first.ghi, 400);
        expect(got.staleSinceUtc, at);
      });
    });

    test('a stale pack with no newer cache is still used and stored',
        () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      resetForecastFetch();
      final now = DateTime.utc(2026, 11, 22, 9);
      await withClock(Clock.fixed(now), () async {
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
        final world = _world(_pack('2026-11-20T17:00Z'), now);
        final src = FallbackWeatherSource(_Stations(fail: true), world);
        final got = await fetchForecast(s, source: src);
        expect(got.staleSinceUtc, DateTime.utc(2026, 11, 20, 17));
        expect((await ForecastCache.load())!.fetchedUtc,
            DateTime.utc(2026, 11, 20, 17));
      });
    });

    test('full storage: the fetched forecast is still returned', () async {
      SharedPreferencesAsyncPlatform.instance = _FullDisk();
      SharedPreferences.setMockInitialValues({});
      resetForecastFetch();
      final source = _Counting();
      debugForecastSource = (_) => source;
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final got = await withClock(
          Clock.fixed(DateTime.utc(2027, 6, 16, 8)), () => fetchForecast(s));
      expect(got.steps, isNotEmpty);
      expect(source.calls, 1);
    });
  });

  test('weather-3: a slow extra pack request still returns the base',
      () async {
    knmiForecastNlEnabled = true;
    knmiExtraWait = const Duration(milliseconds: 50);
    final now = DateTime.utc(2026, 11, 22, 13);
    final world = _world(
        _pack('2026-11-22T12:00Z', k: _k('2026-11-22T10:00Z')), now,
        delay: const Duration(seconds: 2));
    final src = KnmiNlWeatherSource(_Stations(), world);
    final watch = Stopwatch()..start();
    final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
    expect(steps, hasLength(96));
    expect(steps.any((s) => s.knmi), isFalse);
    expect(src.usedKnmi, isFalse);
  });

  test('robust-2: a call right after a run ends joins the queued run',
      () async {
    final sf = SingleFlight();
    var live = 0, maxLive = 0, runs = 0;
    Future<void> job() async {
      live++;
      runs++;
      if (live > maxLive) maxLive = live;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      live--;
    }

    final a = sf.run(job);
    final b = sf.run(job);
    await a;
    final c = sf.run(job);
    await Future.wait([b, c]);
    expect(maxLive, 1);
    expect(runs, 2);
    expect(sf.busy, isFalse);
  });

  group('pv-1: the roof factor leaves the balcony set alone', () {
    const roof = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4);
    const set = RoofPlane(azimuthDeg: 270, tiltDeg: 90, kwp: 0.9, plugIn: true);
    final w = WeatherStep(
        startUtc: DateTime.utc(2026, 6, 21, 15),
        duration: _hour,
        ghi: 300,
        dni: 300,
        dhi: 120,
        temperatureC: 20,
        windMs: 2);
    final sun = solarPosition(w.midUtc, 52.1, 5.1);

    test('roof + set at 0.74: the set part equals its value at k = 1', () {
      PvSystem both(double k) => PvSystem(
          planes: const [roof, set], calibration: k, plugInLimitKw: 0.8);
      PvSystem roofOnly(double k) =>
          PvSystem(planes: const [roof], calibration: k);
      final setAt1 = acPowerKw(both(1.0), w, sun) - acPowerKw(roofOnly(1.0), w, sun);
      final setAt074 =
          acPowerKw(both(0.74), w, sun) - acPowerKw(roofOnly(0.74), w, sun);
      expect(setAt1, greaterThan(0.1));
      expect(setAt074, closeTo(setAt1, 1e-9));
      // The roof itself still scales.
      expect(acPowerKw(roofOnly(0.74), w, sun),
          closeTo(0.74 * acPowerKw(roofOnly(1.0), w, sun), 1e-9));
    });
  });

  test('pv-2: a normal day is never brighter than a clear sky (63.8 N)', () {
    useClearShareTowns(ClearShareTowns.parse(
        File('assets/clear_share.bin').readAsBytesSync()));
    const lat = 63.8, lon = 20.2;
    for (var m = 1; m <= 12; m++) {
      for (final s
          in typicalDaySteps(lat, lon, DateTime.utc(2026, m, 15), hours: 24)) {
        final c = cos(solarPosition(s.midUtc, lat, lon).zenithDeg * pi / 180);
        final clear = c > 0.01 ? 1098 * c * exp(-0.059 / c) : 0.0;
        expect(s.ghi, lessThanOrEqualTo(clear + 1e-9),
            reason: 'month $m ${s.startUtc}');
      }
    }
  });

  test('settings-3: sameHouse reads the store again (wipe elsewhere)',
      () async {
    SharedPreferences.setMockInitialValues({'settings_v1': '{}'});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final house = (await Houses.load()).activeId;
    // This isolate's cache holds settings_v1.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('settings_v1'), isTrue);
    expect(await pipelineSameHouse(house), isTrue);
    // "Alles wissen" in another isolate: the store loses it, this cache
    // does not know.
    await SharedPreferencesStorePlatform.instance.remove('flutter.settings_v1');
    expect(prefs.containsKey('settings_v1'), isTrue);
    expect(await pipelineSameHouse(house), isFalse);
  });

  test('logs-1: what the app said yesterday survives a new yearly yield',
      () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final now = DateTime.utc(2026, 11, 22, 6);
    // The roof's clock, as the app sets it, whatever the phone's zone.
    usePlaceZone('Europe/Amsterdam');
    addTearDown(() => usePlaceZone(null));
    await withClock(Clock.fixed(now), () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final yesterday = isoDay(DateTime(2026, 11, 21));
      await YieldLog(
          baselineK: s.yearlyFactor(),
          baselineFor: s.baselineFingerprint,
          expected: {yesterday: 9},
          shown: {yesterday: 12}).save();
      s.yearlyKwh = 2500;
      final steps = await FakeWeatherSource(firstDayUtc: DateTime.utc(2026, 11, 22))
          .forecast(latitude: s.lat, longitude: s.lon);
      await recordExpectedYield(s, groupByLocalDay(steps), placeNow());
      final log = await YieldLog.load();
      expect(log.baselineFor, s.baselineFingerprint);
      expect(log.expected.containsKey(yesterday), isFalse);
      expect(log.shown[yesterday], 12);
    });
  });

  group('devices', () {
    setUp(() {
      deviceLinkBrands = kDeviceLinkBrands;
      deviceRefindEnabled = true;
    });
    tearDown(() {
      deviceLinkBrands = kDeviceLinkBrands;
      deviceRefindEnabled = kDeviceRefind;
    });

    test('devices-1: unlink right after Bewaar removes the learned link',
        () async {
      final shelly = _dev(DeviceProtocol.shellyEm, '192.168.1.20');
      var stored = DevicesConfig.empty.withDevice(shelly);
      final live = LiveService(
          readers: (d) => _R(
              'Shelly',
              () async => LiveReading(
                  at: clock.now().toUtc(), source: 'Shelly', gridW: -1500)),
          inForeground: () => true,
          refinder: _Refinder());
      live.onRelink = (old, moved) async {
        stored = stored.replaced(old, moved);
      };
      final shown = stored.usable.single;
      live.start(stored);
      await live.pollOnce();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      live.stop();
      expect(stored.usable.single.serial, 'aabbccddeeff');
      expect(stored.without(shown).usable, isEmpty);
      expect(stored.linksOf(shown), hasLength(1));
    });

    test('devices-1: another kind is never taken for the same link', () {
      final shelly = _dev(DeviceProtocol.shellyEm, '192.168.1.20');
      final fronius = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.20');
      final stored = DevicesConfig([shelly, fronius]);
      expect(stored.without(shelly).usable.single, same(fronius));
      expect(sameLink(shelly, shelly.moved(serial: 'a')), isTrue);
      expect(sameLink(shelly.moved(serial: 'a'), shelly.moved(serial: 'b')),
          isFalse);
    });

    testWidgets('devices-2: one missed meter round keeps the grid value',
        (tester) async {
      final shelly = _dev(DeviceProtocol.shellyEm, '192.168.1.20');
      final fronius = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.21');
      var shellyFails = false;
      deviceRefindEnabled = false;
      final live = LiveService(
          readers: (d) => d.protocol == DeviceProtocol.shellyEm
              ? _R('Shelly', () async {
                  if (shellyFails) {
                    throw const DeviceException(
                        DeviceFault.unreachable, 'timeout');
                  }
                  return LiveReading(
                      at: clock.now().toUtc(), source: 'Shelly', gridW: -1800);
                })
              : _R(
                  'Fronius',
                  () async => LiveReading(
                      at: clock.now().toUtc(), source: 'Fronius', pvW: 2600)),
          inForeground: () => true,
          refinder: _Refinder());
      live.start(DevicesConfig([shelly, fronius]));
      await tester.pump(const Duration(milliseconds: 10));
      expect(live.reading.value!.gridW, -1800);
      shellyFails = true;
      await tester.pump(const Duration(seconds: 11));
      expect(live.reading.value!.gridW, -1800);
      expect(live.reading.value!.pvW, 2600);
      // Gone once it is older than kLiveFreshFor.
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(seconds: 10));
      }
      expect(live.reading.value!.gridW, isNull);
      live.stop();
    });

    testWidgets('devices-3: one device away is retried at least every 60 s',
        (tester) async {
      final fronius = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.21');
      final times = <Duration>[];
      var t = Duration.zero;
      deviceRefindEnabled = false;
      final live = LiveService(
          readers: (d) => _R('Fronius', () async {
                times.add(t);
                throw const DeviceException(DeviceFault.unreachable, 'timeout');
              }),
          inForeground: () => true,
          refinder: _Refinder());
      live.start(DevicesConfig([fronius]));
      for (var i = 0; i < 20 * 60; i++) {
        await tester.pump(const Duration(seconds: 1));
        t += const Duration(seconds: 1);
      }
      live.stop();
      final gaps = [
        for (var i = 1; i < times.length; i++) times[i] - times[i - 1]
      ];
      expect(gaps, isNotEmpty);
      for (final g in gaps) {
        expect(g, lessThanOrEqualTo(const Duration(seconds: 60)));
      }
      // Still a backoff: not every 10 s.
      expect(gaps.last, greaterThan(const Duration(seconds: 30)));
    });
  });
}
