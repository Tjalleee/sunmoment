// Ronde 6, groep AG (prestaties): één achtergrondronde plant elke dag één
// keer ([withPlanMemo]); met een thuisbatterij plande elke losse dag
// alle acht dagen opnieuw.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart' show kOutlookDays;
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

Settings _battery() => nlSun()
  ..eveningNotification = true
  ..battery = BatteryKind.home
  ..homeBatteryKwh = 10;

Future<int> _plannedDaysPerRun(Settings Function() make) async {
  final sc = Scenario(make, sunny, DateTime(2027, 6, 10, 6, 0));
  await sc.setUp();
  try {
    return await sc.run(() async {
      await sc.install();
      debugPlanDayCount = 0;
      await runMorningPipeline();
      return debugPlanDayCount;
    });
  } finally {
    sc.tearDown();
  }
}

void main() {
  test('AG1: a run with a home battery plans each day once (was 107)',
      () async {
    final n = await _plannedDaysPerRun(_battery);
    // Today and the coming days, each once, plus the day before (the
    // battery's start) and one asked on its own: 9 on a test run.
    expect(n, lessThanOrEqualTo(10));
  });

  test('AG1: a run without a battery plans each day once (was 20)',
      () async {
    final n = await _plannedDaysPerRun(nlSun);
    expect(n, lessThanOrEqualTo(10));
  });

  test('AG1: the kept plans are the plans made without the memo', () async {
    usePlaceZone('Europe/Amsterdam');
    final s = _battery();
    final today = DateTime(2027, 6, 10);
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(2027, 6, 9),
            cloudFactorPerDay: const [1, 0.4, 0.8, 1, 0.2, 1, 1, 1, 1])
        .forecast(latitude: s.lat, longitude: s.lon, days: 9);
    final byDay = groupByLocalDay(steps);
    await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 10, 8))), () async {
      debugPlanDayCount = 0;
      planDays(s, byDay, today);
      final once = debugPlanDayCount;
      final plain = [
        for (var i = 0; i < 3; i++)
          planDay(s, byDay, DateTime(2027, 6, 10 + i)),
      ];
      final kept = withPlanMemo(() {
        debugPlanDayCount = 0;
        final out = [
          for (var i = 0; i < 3; i++)
            planDay(s, byDay, DateTime(2027, 6, 10 + i)),
          for (var i = 0; i < 3; i++)
            planDay(s, byDay, DateTime(2027, 6, 10 + i)),
        ];
        // The whole outlook once, for all six asks.
        expect(debugPlanDayCount, once);
        expect(planDays(s, byDay, today).length, kOutlookDays + 1);
        expect(debugPlanDayCount, once);
        return out;
      });
      for (var i = 0; i < 3; i++) {
        final a = plain[i].plan, b = kept[i].plan;
        expect(b.windowStartUtc, a.windowStartUtc);
        expect(b.windowEndUtc, a.windowEndUtc);
        expect([for (final r in b.runs) r.startUtc],
            [for (final r in a.runs) r.startUtc]);
        expect(b.battery?.fullAtUtc, a.battery?.fullAtUtc);
        expect(identical(kept[i], kept[i + 3]), isTrue);
      }
    });
    usePlaceZone(null);
  });

  test('AG1: outside a run nothing is kept (Today, Settings)', () {
    usePlaceZone('Europe/Amsterdam');
    final s = nlSun();
    final day = DateTime(2027, 6, 10);
    final byDay = <DateTime, List<WeatherStep>>{};
    debugPlanDayCount = 0;
    planDay(s, byDay, day);
    planDay(s, byDay, day);
    expect(debugPlanDayCount, 2);
    usePlaceZone(null);
  });
}
