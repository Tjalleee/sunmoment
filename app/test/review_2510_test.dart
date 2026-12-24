// Fixes from the critical review of 25 October 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

/// A day with full sun from 10:00 to 15:00 UTC (4 kW), none outside it.
({List<WeatherStep> steps, List<double> ac}) sunnyMidday() {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
      startUtc: DateTime.utc(2027, 6, 15, h),
      duration: const Duration(hours: 1),
      ghi: 0,
      dni: 0,
      dhi: 0,
      temperatureC: 20,
      windMs: 2,
    ));
    ac.add(h >= 10 && h < 15 ? 4.0 : 0.0);
  }
  return (steps: steps, ac: ac);
}

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  group('zonwekker with an own appliance that may run alone', () {
    for (final minutes in [120, 180]) {
      test('$minutes min: the washing machine still runs, inside the sun',
          () {
        final d = sunnyMidday();
        final own = CustomAppliance(
                id: 'eigen_1',
                name: 'Pomp',
                watt: 500,
                minutes: minutes,
                timerKind: TimerKind.startIn,
                mayRunAway: true)
            .toAppliance();
        final plan = buildDayPlan(
          steps: d.steps,
          acKw: d.ac,
          appliances: [Appliance.washer, own],
          someoneHome: false,
          anchorEndUtc: DateTime.utc(2027, 6, 15, 17),
        );
        final washer =
            plan.runs.where((r) => r.appliance.id == Appliance.washer.id);
        expect(washer, hasLength(1), reason: 'the laundry wins');
        // It starts in the sun, and ends at most half an hour after it.
        expect(washer.single.startUtc.isBefore(plan.windowEndUtc!), isTrue);
        expect(
            washer.single.endUtc.isAfter(
                plan.windowEndUtc!.add(const Duration(minutes: 30))),
            isFalse,
            reason: 'washer ends ${washer.single.endUtc}, window '
                '${plan.windowEndUtc}');
        // No two runs at the same time.
        final starts = plan.runs.map((r) => r.startUtc).toSet();
        expect(starts.length, plan.runs.length);
      });
    }
  });

  group('half hours on the town\'s clock', () {
    tearDown(() => usePlaceZone(null));

    test('Kathmandu (UTC+5:45) gets :00 and :30, not :15 and :45', () {
      usePlaceZone('Asia/Kathmandu');
      // 03:05 UTC is 08:50 there.
      final up = roundToHalfHour(DateTime.utc(2027, 6, 15, 3, 5), up: true);
      expect(placeTime(up).minute, 0);
      expect(placeTime(up).hour, 9);
      final down =
          roundToHalfHour(DateTime.utc(2027, 6, 15, 3, 5), up: false);
      expect(placeTime(down).minute, 30);
      expect(placeTime(down).hour, 8);
    });

    test('whole-hour zones keep the old result', () {
      usePlaceZone('Europe/Amsterdam');
      expect(roundToHalfHour(DateTime.utc(2027, 1, 1, 10, 29, 30), up: false),
          DateTime.utc(2027, 1, 1, 10));
      expect(roundToHalfHour(DateTime.utc(2027, 1, 1, 10, 30, 0, 1), up: true),
          DateTime.utc(2027, 1, 1, 11));
    });
  });

  test('a cancelled nudge stops counting unless it already came', () {
    // Planned for Monday 21:00 (the evening before Tuesday).
    final at = DateTime(2027, 6, 14, 21);
    expect(nudgeMayHaveReached(at, DateTime(2027, 6, 14, 12)), isFalse);
    expect(nudgeMayHaveReached(at, DateTime(2027, 6, 14, 21, 30)), isTrue);
    // Nothing planned: nothing came.
    expect(nudgeMayHaveReached(null, DateTime(2027, 6, 15, 8)), isFalse);
  });

  test('zonwekker on a short winter day keeps the dishwasher', () {
    // Sun only 11:00–13:30 UTC; home at 17:00.
    final steps = <WeatherStep>[];
    final ac = <double>[];
    for (var q = 0; q < 96; q++) {
      final t = DateTime.utc(2027, 12, 15).add(Duration(minutes: 15 * q));
      steps.add(WeatherStep(
          startUtc: t,
          duration: const Duration(minutes: 15),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 5,
          windMs: 2));
      final h = t.hour + t.minute / 60;
      ac.add(h >= 11 && h < 13.5 ? 4.0 : 0.0);
    }
    final plan = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: [Appliance.washer, Appliance.dishwasher],
      someoneHome: false,
      anchorEndUtc: DateTime.utc(2027, 12, 15, 17),
    );
    expect(plan.runs.map((r) => r.appliance.id).toSet(),
        {Appliance.washer.id, Appliance.dishwasher.id});
  });

  test('coming home before the sun is gone: all done by then', () {
    final d = sunnyMidday();
    final plan = buildDayPlan(
      steps: d.steps,
      acKw: d.ac,
      appliances: [Appliance.washer, Appliance.dishwasher],
      someoneHome: false,
      anchorEndUtc: DateTime.utc(2027, 6, 15, 13, 30),
    );
    final washer =
        plan.runs.singleWhere((r) => r.appliance.id == Appliance.washer.id);
    expect(washer.endUtc.isAfter(DateTime.utc(2027, 6, 15, 13, 30)), isFalse);
  });

  test('the evening opens on tomorrow once today\'s sun is over', () {
    final end = DateTime.utc(2027, 6, 15, 15);
    bool first(DateTime now, {int hour = 12, bool tomorrow = true,
            DateTime? windowEnd}) =>
        TodayScreen.tomorrowFirst(
            windowEndUtc: windowEnd,
            nowUtc: now,
            wallHour: hour,
            tomorrowHasForecast: tomorrow);
    expect(first(DateTime.utc(2027, 6, 15, 12), windowEnd: end), isFalse);
    expect(first(DateTime.utc(2027, 6, 15, 16), windowEnd: end), isTrue);
    // No forecast for tomorrow: stay on today.
    expect(first(DateTime.utc(2027, 6, 15, 16), windowEnd: end,
            tomorrow: false),
        isFalse);
    // A grey day (no window): from 17:00 on the town's clock.
    expect(first(DateTime.utc(2027, 6, 15, 14), hour: 16), isFalse);
    expect(first(DateTime.utc(2027, 6, 15, 15), hour: 17), isTrue);
  });

  test('the earliest planned message time of a day is kept', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final tue = DateTime(2027, 6, 15);
    expect(await NudgeLog.firstPlannedAt(tue), isNull);
    await NudgeLog.plannedAt(tue, DateTime(2027, 6, 15, 7, 30));
    await NudgeLog.plannedAt(tue, DateTime(2027, 6, 14, 21));
    await NudgeLog.plannedAt(tue, DateTime(2027, 6, 15, 8));
    expect(await NudgeLog.firstPlannedAt(tue), DateTime(2027, 6, 14, 21));
  });
}
