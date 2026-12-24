// Review-N1751, Review-N1771 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';

class _Empty implements WeatherSource {
  int calls = 0;
  @override
  String get attribution => 'test';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    calls++;
    return const [];
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    resetForecastFetch();
  });
  tearDown(() => debugForecastSource = null);

  test('N1751/N1771: an answer without hours is not kept nor served as fresh',
      () async {
    final src = _Empty();
    debugForecastSource = (_) => src;
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect((await fetchForecast(s)).steps, isEmpty);
    expect(await ForecastCache.load(), isNull);
    resetForecastFetch(); // as another isolate: only the stored cache
    await fetchForecast(s);
    expect(src.calls, 2);
  });
}