// P070-2 (honderd perspectieven, 27 November 2026): the morning
// pipeline's offline branches had no test. When the fetch fails:
// - the cached forecast is for another place (the user moved while
//   offline): every planned message is cancelled and the widget's days
//   are cleared, with a "no forecast" record;
// - the cache is too old: the widget's days are cleared while the app is
//   unlocked, and the locked widget's own text stays after the trial.
// And pipelineIdle ("Alles wissen") waits for a running pipeline, at most
// its limit.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

/// A source that answers only when [gate] completes.
class _Blocking implements WeatherSource {
  final Completer<void> gate;
  _Blocking(this.gate);

  @override
  String get attribution => 'Sim';

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    await gate.future;
    throw http.ClientException('offline');
  }
}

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

  Future<SharedPreferences> prefs() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p;
  }

  test('moved while offline: every message is cancelled, the widget '
      'cleared, and the day says "no forecast"', () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {'2028-05-09'});
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        await sc.step(DateTime(2028, 5, 8, 17, 45));
        expect(sc.phone.pending, isNotEmpty,
            reason: 'online, a sunny day plans messages');
        expect((await prefs()).containsKey('zn_today_until'), isTrue);
        final cache = await ForecastCache.load();
        expect(cache, isNotNull);

        // Offline, the user picks another town.
        final s = (await Settings.load())!;
        s.placeName = 'Groningen';
        s.lat = 53.22;
        s.lon = 6.57;
        await s.save();

        await sc.step(DateTime(2028, 5, 9, 5, 15));
        expect(sc.phone.pending, isEmpty);
        final p = await prefs();
        expect(p.containsKey('zn_today_until'), isFalse);
        expect(p.containsKey('zn_tomorrow_until'), isFalse);
        expect(p.getString('zn_stale'), S.widgetOud);
        expect(p.getString(widgetActionsKey), '[]');
        final why = await MorningWhyLog.load();
        expect(why.values.map((r) => r.why), contains(MorningWhy.noForecast));
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });

  test('a cache too old: the widget days are cleared in the trial',
      () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {
      for (var d = 9; d <= 13; d++) '2028-05-${d.toString().padLeft(2, '0')}',
    });
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        expect((await prefs()).containsKey('zn_today_until'), isTrue);
        // Four days later, still offline: the cache is past its 72 hours.
        await sc.step(DateTime(2028, 5, 12, 9, 0));
        expect((await ForecastCache.load())!.isUsable, isFalse);
        expect(
            (await Access.load(settings: await Settings.load()))
                .unlocked(utcNow()),
            isTrue);
        final p = await prefs();
        expect(p.containsKey('zn_today_until'), isFalse);
        expect(p.containsKey('zn_tomorrow_until'), isFalse);
        expect(p.getString('zn_stale'), S.widgetOud);
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });

  test('a cache too old after the trial: the locked widget keeps its text',
      () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {'2028-06-10'});
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        // Long after the trial, the widget asks to open the app.
        sc.at(DateTime(2028, 6, 10, 9, 0));
        expect(
            (await Access.load(settings: await Settings.load()))
                .unlocked(utcNow()),
            isFalse);
        await lockWidget();
        await sc.step(DateTime(2028, 6, 10, 9, 5));
        expect((await prefs()).getString('zn_stale'), S.widgetProefVoorbij);
      });
      expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
    } finally {
      sc.tearDown();
    }
  });

  test('pipelineIdle waits for a running pipeline, at most its limit',
      () async {
    final sc = Scenario(nlSun, sunny, DateTime(2028, 5, 8, 9, 0));
    await sc.setUp();
    final gate = Completer<void>();
    try {
      await nlSun().save();
      usePlaceZone(nlSun().tzName);
      resetForecastFetch();
      debugForecastSource = (_) => _Blocking(gate);
      final running = runMorningPipeline();
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Hangs: pipelineIdle gives up after its limit.
      final t = Stopwatch()..start();
      await pipelineIdle(limit: const Duration(milliseconds: 300));
      // A timer can fire a fraction of a millisecond before the stopwatch
      // reads 300 ms (CI measured 299.921 ms); what matters is that it waited
      // the limit instead of returning at once.
      expect(t.elapsed, greaterThanOrEqualTo(const Duration(milliseconds: 290)));
      expect(gate.isCompleted, isFalse);

      // Waits as long as the run takes, then returns.
      var idle = false;
      final waiting = pipelineIdle(limit: const Duration(seconds: 20))
          .then((_) => idle = true);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(idle, isFalse);
      gate.complete();
      await running;
      await waiting;
      expect(idle, isTrue);
    } finally {
      if (!gate.isCompleted) gate.complete();
      sc.tearDown();
    }
  });
}
