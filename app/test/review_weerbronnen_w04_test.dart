// W-04 of internal notes (20 December 2026): the cache
// check called windOk (km/h, 0..200) with the stored wind in m/s, so a
// damaged copy with 60 m/s (216 km/h) was still read back.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/forecast_cache.dart';

ForecastCache _cache(double windMs) => ForecastCache(
      fetchedUtc: DateTime.utc(2026, 7, 1, 6),
      lat: 52,
      lon: 5,
      steps: [
        for (var h = 0; h < 24; h++)
          WeatherStep(
            startUtc: DateTime.utc(2026, 7, 1, h),
            duration: const Duration(hours: 1),
            ghi: 300,
            dni: 100,
            dhi: 100,
            temperatureC: 15,
            windMs: h == 12 ? windMs : 3,
          ),
      ],
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test('a storm of 50 m/s (180 km/h) is still a possible hour', () async {
    await _cache(50).save();
    expect((await ForecastCache.load())?.steps, hasLength(24));
  });
  test('60 m/s (216 km/h) is no possible hour: no copy', () async {
    await _cache(60).save();
    expect(await ForecastCache.load(), isNull);
  });
}
