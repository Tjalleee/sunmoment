// Finding P028-4 (honderd perspectieven, 2026-11): on a phone in another
// zone the widget says whose clock its times are on, as Today's banner
// does. The phone's clock is Europe/Amsterdam (TZ in the test command).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/widget_tijd_thuis_test.dart

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Future<String> _widgetText(String zone) async {
  usePlaceZone(zone);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final s = Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.09,
      lon: 5.12,
      applianceIds: const {'wasmachine'});
  final wall = DateTime(2027, 6, 14, 7);
  return withClock(Clock.fixed(placeToUtc(wall)), () async {
    await Access.startTrialIfNeeded();
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day - 1),
            cloudFactorPerDay: List.filled(5, 0.05))
        .forecast(latitude: s.lat, longitude: s.lon, days: 5);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
    await syncWidgetForTest(s, groupByLocalDay(steps), wall);
    final p = await SharedPreferences.getInstance();
    return [
      for (final k in p.getKeys())
        if (k.contains('zn_today_')) '${p.get(k)}'
    ].join('\n');
  });
}

void main() {
  // A phone abroad: the machine's own clock decides (flutter_test_config
  // puts the phone in the town's zone).
  setUp(() => debugPhoneInPlaceZone = null);
  tearDown(() => debugPhoneInPlaceZone = true);
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => usePlaceZone(null));

  test('roof in New York, phone in Amsterdam: the widget names the clock',
      () async {
    expect(await _widgetText('America/New_York'),
        contains('Tijden op de klok van Utrecht.'));
  });

  // Fixer 29 (review 70): never glued to a fragment without a full stop.
  test('the note follows a whole sentence', () async {
    final text = await _widgetText('America/New_York');
    expect(text, isNot(matches(RegExp(r'[^.!?…:"]\s+Tijden op de klok'))));
  });

  test('phone in the town\'s own zone: no note', () async {
    // The town's zone is the phone's (the release check also runs in UTC).
    debugPhoneInPlaceZone = true;
    expect(await _widgetText('Europe/Amsterdam'),
        isNot(contains('Tijden op de klok van')));
  });

  test('every language has the note, with the place', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.widgetTijdThuis('Utrecht'), contains('Utrecht'), reason: l.name);
    }
  });
}
