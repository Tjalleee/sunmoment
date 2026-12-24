// Review-N1763/N1783: a late answer for the old place must not overwrite the
// cache of the place the user moved to.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';

/// Each call waits for its own gate.
class _GatedSource implements WeatherSource {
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

Settings _at(double lat, double lon) => Settings(
    country: Country.nl, placeName: 'X', lat: lat, lon: lon, hasPanels: true);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetForecastFetch();
  });
  tearDown(() {
    debugForecastSource = null;
    resetForecastFetch();
  });

  test('a late answer for the old place keeps the new place in the cache',
      () async {
    await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 7))),
        () async {
      final src = _GatedSource();
      debugForecastSource = (_) => src;
      final old = fetchForecast(_at(52.1, 5.1));
      await pumpEventQueue();
      final moved = fetchForecast(_at(51.4, 5.5));
      await pumpEventQueue();
      expect(src.gates, hasLength(2));
      src.gates[1].complete();
      await moved;
      src.gates[0].complete();
      final late = await old;
      // The caller still gets its forecast.
      expect(late.steps, isNotEmpty);
      final cache = await ForecastCache.load();
      expect(cache, isNotNull);
      expect(cache!.lat, 51.4);
      expect(cache.lon, 5.5);
    });
  });

  test('the place asked for last is still kept', () async {
    await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 7))),
        () async {
      final src = _GatedSource();
      debugForecastSource = (_) => src;
      final f = fetchForecast(_at(52.1, 5.1));
      await pumpEventQueue();
      src.gates[0].complete();
      await f;
      final cache = await ForecastCache.load();
      expect(cache!.lat, 52.1);
    });
  });
}
