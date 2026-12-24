// Review review of 14 December 2026, Review-025/045: settings saved while the
// morning pipeline waits for the forecast are not overwritten in the plan
// by the copy the run started with: it plans again with the new ones.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/language.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

/// [inner], but only once [gate] completes.
class _Gated implements WeatherSource {
  final Completer<void> gate;
  final WeatherSource inner;
  _Gated(this.gate, this.inner);

  @override
  String get attribution => inner.attribution;

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    await gate.future;
    return inner.forecast(
        latitude: latitude, longitude: longitude, days: days);
  }
}

void main() {
  test('settings changed during the fetch: the run plans again', () async {
    final sc = Scenario(nlSun, sunny, DateTime(2028, 5, 8, 9, 0));
    await sc.setUp();
    final gate = Completer<void>();
    try {
      await sc.run(() async {
        await sc.install();
        final inner = debugForecastSource!;
        debugForecastSource = (s) => _Gated(gate, inner(s));
        resetForecastFetch();
        final p = await SharedPreferences.getInstance();
        await p.remove('forecast_cache_v1');
        await SharedPreferencesAsync().remove('forecast_cache_v1');
        final running = runMorningPipeline();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        // The user changes a setting in the meantime.
        final s = (await Settings.load())!..language = AppLanguage.en;
        await s.save();
        gate.complete();
        await running;
        final errors = await recentErrors();
        expect(errors.where((e) => e.contains('planned again')), hasLength(1));
        expect(await pipelineStoredSettings(), contains('"en"'));
      });
    } finally {
      if (!gate.isCompleted) gate.complete();
      sc.tearDown();
    }
  });

  test('nothing changed: no second run', () async {
    final sc = Scenario(nlSun, sunny, DateTime(2028, 5, 8, 9, 0));
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        await runMorningPipeline();
        final errors = await recentErrors();
        expect(errors.where((e) => e.contains('planned again')), isEmpty);
      });
    } finally {
      sc.tearDown();
    }
  });
}
