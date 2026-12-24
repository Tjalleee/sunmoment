// Review (widget, round 3; flag kWidgetCarLine, default off): a car set up
// in the app gets its charging window on the widget's extra line, the same
// sum as the morning message's car line ([carChargeLine]).
//
//   cd app && TZ=UTC flutter test test/widget_car_line_test.dart
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/background/scheduler/common.dart'
    show carChargeLine;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _home({int phases = 1}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine'},
    timersConfirmed: true)
  ..panels = 10
  ..evPhases = phases;

Future<(Map<String, Object?>, String?)> _widget(Settings s) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  resetForecastFetch();
  final wall = DateTime(2027, 6, 15, 7, 30); // a sunny Tuesday morning
  return withClock(Clock.fixed(placeToUtc(wall)), () async {
    await Access.startTrialIfNeeded();
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(2027, 6, 14),
            cloudFactorPerDay: const [1, 1, 1, 1])
        .forecast(latitude: s.lat, longitude: s.lon, days: 4);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
    final byDay = groupByLocalDay(steps);
    await syncWidgetForTest(s, byDay, wall);
    final car =
        carChargeLine(s, planDay(s, byDay, DateTime(2027, 6, 15)), utcNow());
    final p = await SharedPreferences.getInstance();
    return (
      {for (final k in p.getKeys()) k.replaceFirst('flutter.', ''): p.get(k)},
      car
    );
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    widgetCarLineEnabled = kWidgetCarLine;
  });

  test('off by default: no new widget text before the owner has seen it',
      () async {
    expect(kWidgetCarLine, isTrue); // on since 5 December 2026
    widgetCarLineEnabled = false;
    final (p, car) = await _widget(_home());
    expect(car, isNotNull, reason: 'a sunny June day has a car window');
    expect(p.values.map((v) => '$v'), isNot(contains(car)));
  });

  test('on: the car window on the extra line of today', () async {
    widgetCarLineEnabled = true;
    final (p, car) = await _widget(_home());
    expect(car, startsWith('Auto: laden kan van '));
    expect(p.values.map((v) => '$v'), contains(car));
  });

  test('on, without a car: no line', () async {
    widgetCarLineEnabled = true;
    final (p, car) = await _widget(_home(phases: 0));
    expect(car, isNull);
    expect(p.values.map((v) => '$v').where((v) => v.startsWith('Auto:')),
        isEmpty);
  });

  test('on, but the time does not matter here: no sun window', () async {
    widgetCarLineEnabled = true;
    final s = _home()
      ..ownTariff = const OwnTariff(price: 0.30, export: 0.30, currency: 'EUR');
    expect(s.timingQuiet, isTrue);
    final (p, car) = await _widget(s);
    expect(car, isNull);
    expect(p.values.map((v) => '$v').where((v) => v.startsWith('Auto:')),
        isEmpty);
  });
}
