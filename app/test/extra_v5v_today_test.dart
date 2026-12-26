// Ronde 5, groep V: Today on a kept forecast (offline): the moment shown,
// how sure the days are, and why a forecast went.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/ui/today/today_controller.dart';
import 'acties_2710_test.dart' as acties;

class _Offline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      throw const SocketException('offline');
}

/// Answers only after [kSlowForecast], then has no connection.
class _SlowOffline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    await Future<void>.delayed(kSlowForecast + const Duration(seconds: 1));
    throw const SocketException('offline');
  }
}

Future<void> _keep(
    {required DateTime fetched, DateTime? run, required int fromDay}) async {
  final s = acties.settings();
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 10, fromDay),
          cloudFactorPerDay: List.filled(6, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 6);
  await ForecastCache(
          fetchedUtc: fetched, runUtc: run, lat: s.lat, lon: s.lon, steps: steps)
      .save();
}

Future<TodayController> _open() async {
  final s = acties.settings();
  await s.save();
  await Access.startTrialIfNeeded();
  final c = TodayController(settings: s, weather: _Offline());
  c.start();
  return c;
}

void main() {
  final eight = acties.at(8, 0);
  setUp(resetForecastFetch);

  test('V5: "Waarom?" shows the model run, as the stale banner does',
      () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      final fetched = eight.subtract(const Duration(hours: 2));
      final run = eight.subtract(const Duration(hours: 9));
      await _keep(fetched: fetched, run: run, fromDay: 26);
      final c = await _open();
      final loaded = await c.future;
      expect(loaded.forecast.typical, isFalse);
      expect(loaded.forecast.fetchedUtc, fetched);
      expect(loaded.forecast.staleSinceUtc, run);
      expect(loaded.forecast.shownUtc, run);
      c.viewOf(loaded, heroAct: (_, _, {help = false}) => null);
      expect(c.forecastAt, run);
      c.dispose();
    });
  });

  test('V3: on yesterday\'s kept forecast tomorrow says "nog onzeker"',
      () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      await _keep(
          fetched: acties.at(18, 0, day: 26), fromDay: 26);
      final c = await _open();
      final loaded = await c.future;
      expect(loaded.week.days[1].hasForecast, isTrue);
      expect(loaded.week.days[1].madeDaysAgo, 1);
      expect(loaded.week.days[1].uncertain, isTrue);
      c.dispose();
    });
  });

  test('V3: a forecast of this morning keeps tomorrow an estimate',
      () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      await _keep(fetched: acties.at(7, 0), fromDay: 26);
      final c = await _open();
      final loaded = await c.future;
      expect(loaded.week.days[1].uncertain, isFalse);
      expect(loaded.week.days[2].uncertain, isTrue);
      c.dispose();
    });
  });

  test('V4: a kept forecast "from tomorrow" (clock set back) is not called '
      'three days old', () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      await _keep(fetched: acties.at(8, 0, day: 28), fromDay: 27);
      final c = await _open();
      final loaded = await c.future;
      expect(loaded.forecast.typical, isTrue);
      expect(loaded.forecast.typicalAfterOld, isFalse);
      c.dispose();
    });
  });

  test('V4: four days old: it says why it went', () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      await _keep(fetched: acties.at(8, 0, day: 23), fromDay: 23);
      final c = await _open();
      final loaded = await c.future;
      expect(loaded.forecast.typical, isTrue);
      expect(loaded.forecast.typicalAfterOld, isTrue);
      c.dispose();
    });
  });

  test('V6: a slow fetch that ends offline: the calm note becomes '
      '"Geen verbinding" with a button', () async {
    await withClock(Clock.fixed(eight), () async {
      await acties.setUpPhone();
      // Of last evening: one of this morning shows sooner, without the
      // note (test/groep_al_vroeg_test.dart).
      await _keep(fetched: acties.at(19, 0, day: 26), fromDay: 26);
      final s = acties.settings();
      await s.save();
      await Access.startTrialIfNeeded();
      final c = TodayController(settings: s, weather: _SlowOffline());
      var changes = 0;
      c.addListener(() => changes++);
      c.start();
      final first = await c.future;
      expect(first.forecast.staleSinceUtc, isNotNull);
      expect(first.forecast.staleOnline, isTrue,
          reason: 'slow, not yet known to be offline');
      for (var i = 0; i < 40 && changes == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(changes, greaterThan(0));
      final again = await c.future;
      expect(again.forecast.staleSinceUtc, first.forecast.staleSinceUtc);
      expect(again.forecast.staleOnline, isFalse);
      c.dispose();
    });
  }, timeout: const Timeout(Duration(seconds: 60)));

  test('V11: no forecast (a typical day): the evening stays on today',
      () async {
    final evening = acties.at(20, 0);
    await withClock(Clock.fixed(evening), () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await s.save();
      await Access.startTrialIfNeeded();
      final c = TodayController(
          settings: s, weather: _Offline(), autoTomorrow: true);
      c.start();
      final loaded = await c.future;
      expect(loaded.forecast.typical, isTrue);
      expect(loaded.days[1].hasForecast, isTrue,
          reason: 'the typical day covers tomorrow too');
      expect(c.tabFor(loaded, utcNow()), 0);
      c.dispose();
    });
  });
}
