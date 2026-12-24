// Fixes 24.x (robustness): the kept settings with a clock ahead or one
// broken field, no sun in the battery without panels, the weekend in a
// week with a clock change, one fetch at a time, a Wi-Fi login page and
// a polar night.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/robuustheid_24_test.dart
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/ui/contract_fields.dart' show presetSummary;
import 'package:sunmoment/ui/today/today_controller.dart';

const _key = 'settings_before_take_v1';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

List<WeatherStep> _sky(DateTime day) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1)))
      () {
        final h = placeFields(t).hour + 0.5;
        final x = (h - 5) / 16;
        final g = x <= 0 || x >= 1 ? 0.0 : 900 * sin(pi * x);
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: g,
            dni: g * 0.8,
            dhi: g * 0.2,
            temperatureC: 18,
            windMs: 2);
      }(),
  ];
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('24.4.1 the settings of before', () {
    final now = DateTime.utc(2026, 11, 13, 10);

    test('a time ahead of the clock: kept, counted from now', () async {
      SharedPreferences.setMockInitialValues({
        _key: jsonEncode({
          'at': now.add(const Duration(hours: 5)).toIso8601String(),
          'settings': (_utrecht()..panels = 9).toJson(),
        }),
      });
      final got = await withClock(Clock.fixed(now), SettingsBefore.load);
      expect(got?.panels, 9);
      final raw = (await SharedPreferences.getInstance()).getString(_key)!;
      expect(DateTime.parse(jsonDecode(raw)['at'] as String), now);
    });

    test('one broken field: the settings still come back', () async {
      final j = (_utrecht()..panels = 9).toJson()..['panels'] = 'kapot';
      SharedPreferences.setMockInitialValues({
        _key: jsonEncode({'at': now.toIso8601String(), 'settings': j}),
      });
      final got = await withClock(Clock.fixed(now), SettingsBefore.load);
      expect(got, isNotNull);
      expect(got!.placeName, 'Utrecht');
    });
  });

  test('24.12.1 no panels: no sun in the home battery', () {
    final day = DateTime(2027, 6, 21);
    BatteryDayCharged run(bool panels) {
      final s = _utrecht()
        ..hasPanels = panels
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..homeBatteryKw = 5;
      final b = withClock(
          Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
          () => planDays(s, {day: _sky(day)}, day).first.plan.battery);
      return (charged: b?.chargedKwh ?? 0, sunEnd: b?.sunEndUtc);
    }

    expect(run(true).charged, greaterThan(0));
    final none = run(false);
    expect(none.charged, 0);
    expect(none.sunEnd, isNull);
  });

  test('24.2.1 the weekend in a week with a clock change', () {
    final il = presetsFor(const TariffPlace(Country.world, cc: 'IL'),
            now: DateTime(2026, 10, 25, 12))
        .firstWhere((p) => p.id == 'il_taoz');
    // Sunday 25 October 2026 (clocks back): the coming Friday is read,
    // not Thursday 23:00. The week before has no clock change.
    expect(presetSummary(il, now: DateTime(2026, 10, 25, 12)),
        presetSummary(il, now: DateTime(2026, 10, 18, 12)));
  });

  test('24.3.1 refresh while a fetch runs: no second fetch', () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetForecastFetch();
    await withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 12))),
        () async {
      await Access.startTrialIfNeeded();
      final c = TodayController(
          settings: _utrecht(),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(2026, 11, 18),
              cloudFactorPerDay: List.filled(5, 1.0)));
      c.start();
      final first = c.future;
      c.refresh();
      expect(identical(c.future, first), isTrue);
      await c.future;
      c.dispose();
    });
  });

  group('24.5.1 a Wi-Fi login page', () {
    Future<Object?> fetch(http.Response answer) async {
      try {
        await getWithTimeout(
            MockClient((_) async => answer), Uri.parse('https://x.test/a'),
            timeout: const Duration(seconds: 5));
        return null;
      } catch (e) {
        return e;
      }
    }

    test('a web page with 200, or 511: no connection', () async {
      for (final r in [
        http.Response('<html>Log in</html>', 200,
            headers: {'content-type': 'text/html; charset=utf-8'}),
        http.Response('', 511),
      ]) {
        final e = await fetch(r);
        expect(e, isA<http.ClientException>());
        expect(isNetworkFailure(e!), isTrue);
      }
    });

    test('JSON and XML pass', () async {
      expect(
          await fetch(http.Response('{}', 200,
              headers: {'content-type': 'application/json'})),
          isNull);
      expect(
          await fetch(http.Response('<a/>', 200,
              headers: {'content-type': 'text/xml'})),
          isNull);
    });
  });

  test('24.13.1 polar night: no sunset time', () {
    // Tromsø, 69.6°N, 15 December: the sun stays down.
    final noon = DateTime.utc(2026, 12, 15, 11);
    expect(sunDownAfter(noon, 69.6, 18.9), isNull);
    // Utrecht the same day: a time in the afternoon.
    expect(sunDownAfter(DateTime.utc(2026, 12, 15, 11), 52.1, 5.1),
        isNotNull);
  });
}

typedef BatteryDayCharged = ({double charged, DateTime? sunEnd});
