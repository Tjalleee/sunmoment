// A home without panels plans on prices only: a failed weather fetch with
// no forecast kept must not stop the morning run (messages and widget).

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, sunny;

class _NoWeather implements WeatherSource {
  @override
  String get attribution => 'Sim';

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async =>
      throw http.ClientException('offline');
}

Settings _noPanels() => Settings(
      language: AppLanguage.de,
      country: Country.de,
      placeName: 'Köln',
      lat: 50.94,
      lon: 6.96,
      hasPanels: false,
      dynamicContract: true,
      cheapNowNotification: true,
    )
      ..morningNotification = true
      ..notifyHour = 8
      ..notifyMinute = 0;

void main() {
  late String? oldUrl;
  late http.Client Function() oldClient;
  setUp(() {
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
  });
  tearDown(() {
    priceFilesUrl = oldUrl ?? '';
    priceHttpClient = oldClient;
  });

  test('no weather and no cache: price messages and the widget still come',
      () async {
    final sc = Scenario(_noPanels, sunny, DateTime(2028, 5, 8, 0, 30));
    await sc.setUp();
    debugForecastSource = (_) => _NoWeather();
    try {
      await sc.run(() async {
        await sc.install();
        expect(await ForecastCache.load(), isNull);
        final p = await SharedPreferences.getInstance();
        await p.reload();
        expect(sc.phone.pending, isNotEmpty);
        expect(p.containsKey('zn_today_until'), isTrue);
      });
    } finally {
      sc.tearDown();
    }
  });
}
