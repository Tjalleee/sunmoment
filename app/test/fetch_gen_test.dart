// An older load that answers last must not replace the newest forecast.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

/// Each call waits for its own gate; the steps are from [clouds] in turn.
class _GatedSource implements WeatherSource {
  final List<List<double>> clouds;
  final gates = <Completer<void>>[];
  _GatedSource(this.clouds);
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    final i = gates.length;
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return FakeWeatherSource(
            firstDayUtc: DateTime.utc(2027, 6, 15), cloudFactorPerDay: clouds[i])
        .forecast(latitude: latitude, longitude: longitude, days: days);
  }
}

void main() {
  test('3.3.1: a late older load keeps the newer forecast', () async {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetForecastFetch();
    await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 7))),
        () async {
      await Access.startTrialIfNeeded();
      final src = _GatedSource([
        List.filled(7, 0.1),
        List.filled(7, 1.0),
      ]);
      final c = TodayController(
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: true,
              panels: 10,
              applianceIds: {'wasmachine'}),
          weather: src);
      c.start();
      final first = c.future;
      await pumpEventQueue();
      // Fix 24.3.1 (merged): a forced refresh waits for the load that
      // runs, so the older one can no longer end last.
      c.refresh(force: true);
      final second = c.future;
      await pumpEventQueue();
      expect(src.gates, hasLength(1));
      src.gates[0].complete();
      await first;
      await pumpEventQueue();
      expect(src.gates, hasLength(2));
      src.gates[1].complete();
      final newer = await second;
      c.recompute();
      final after = await c.future;
      final want = newer.days[1].steps.map((s) => s.ghi).toList();
      expect(after.days[1].steps.map((s) => s.ghi).toList(), want);
      c.dispose();
    });
  });
}
