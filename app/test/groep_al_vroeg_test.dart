// A slow connection: Today shows the plan from the forecast of a few hours
// ago within a second, says after six that there is no newer one yet, and
// takes the new one when it comes.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_al_vroeg_test.dart
import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/ui/today/today_controller.dart';
import 'package:sunmoment/ui/today/today_model.dart';

import 'acties_2710_test.dart' as acties;

class _Gate implements WeatherSource {
  final gate = Completer<List<WeatherStep>>();
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) =>
      gate.future;
}

final _sunny = FakeWeatherSource(
    firstDayUtc: DateTime.utc(2027, 10, 26),
    cloudFactorPerDay: List.filled(6, 1.0));

void main() {
  final nine = acties.at(9, 0);

  Future<void> run(
      WidgetTester t,
      Duration age,
      Future<void> Function(TodayController c, _Gate net, List<TodayData> got,
              Future<void> Function(Duration) wait)
          body,
      {DateTime? run}) async {
    await withClock(Clock.fixed(nine), () async {
      await acties.setUpPhone();
      resetForecastFetch();
      final s = acties.settings();
      final net = _Gate();
      final c = TodayController(settings: s, weather: net);
      final got = <TodayData>[];
      Future<void> wait(Duration d) async {
        await t.pump(d);
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump();
        }
      }

      await t.runAsync(() async {
        await s.save();
        await Access.startTrialIfNeeded();
        await ForecastCache(
                fetchedUtc: nine.subtract(age),
                runUtc: run,
                lat: s.lat,
                lon: s.lon,
                steps: await _sunny.forecast(
                    latitude: s.lat, longitude: s.lon, days: 6))
            .save();
      });
      void take() => unawaited(c.future.then(got.add));
      c.addListener(take);
      c.start();
      take();
      await wait(Duration.zero);
      expect(got, isEmpty, reason: 'the network gets a moment first');
      await body(c, net, got, wait);
      c.dispose();
    });
  }

  testWidgets('the kept plan within a second, then the new one', (t) async {
    await run(t, const Duration(hours: 3), (c, net, got, wait) async {
      await wait(kQuickForecast);
      expect(got, hasLength(1));
      expect(got.last.forecast.staleSinceUtc, isNull);
      expect(got.last.forecast.fetchedUtc,
          nine.subtract(const Duration(hours: 3)));
      net.gate.complete(
          await _sunny.forecast(latitude: 52.1, longitude: 5.1, days: 6));
      await wait(const Duration(milliseconds: 100));
      expect(got.last.forecast.fetchedUtc, nine);
      // Nothing says later that it is old.
      await wait(kSlowForecast);
      expect(got.last.forecast.staleSinceUtc, isNull);
      expect(got.last.forecast.fetchedUtc, nine);
    });
  });

  testWidgets('still nothing after six seconds: said; offline: said', (t) async {
    await run(t, const Duration(hours: 3), (c, net, got, wait) async {
      await wait(kQuickForecast);
      await wait(kSlowForecast);
      expect(got.last.forecast.staleSinceUtc,
          nine.subtract(const Duration(hours: 3)));
      expect(got.last.forecast.staleOnline, isTrue);
      net.gate.completeError(const SocketException('offline'));
      await wait(const Duration(milliseconds: 100));
      expect(got.last.forecast.staleSinceUtc, isNotNull);
      expect(got.last.forecast.staleOnline, isFalse);
    });
  });

  testWidgets('offline right after the kept plan showed: said at once',
      (t) async {
    await run(t, const Duration(hours: 3), (c, net, got, wait) async {
      await wait(kQuickForecast);
      net.gate.completeError(const SocketException('offline'));
      await wait(const Duration(milliseconds: 100));
      expect(got.last.forecast.staleSinceUtc, isNotNull);
      expect(got.last.forecast.staleOnline, isFalse);
    });
  });

  testWidgets('yesterday\'s forecast, or an old model run, waits as before',
      (t) async {
    await run(t, const Duration(hours: 20), (c, net, got, wait) async {
      await wait(const Duration(seconds: 2));
      expect(got, isEmpty);
      await wait(kSlowForecast);
      expect(got.last.forecast.staleOnline, isTrue);
      net.gate.completeError(const SocketException('offline'));
      await wait(Duration.zero);
    });
    await run(t, const Duration(hours: 2), (c, net, got, wait) async {
      await wait(const Duration(seconds: 2));
      expect(got, isEmpty);
      net.gate.completeError(const SocketException('offline'));
      await wait(Duration.zero);
      expect(got, isNotEmpty);
    }, run: nine.subtract(const Duration(hours: 31)));
  });
}
