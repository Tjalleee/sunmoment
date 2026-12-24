// Core fixes of 26 October 2026: the dryer after a late washer, the
// evening background run, old world packs, messages after the trial, the
// evening message once a night and the nudge budget. Runs the same in any
// time zone of the test machine (the roof's clock is set explicitly).
import 'package:clock/clock.dart';
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show weekMessageEnabled;
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

DayPlan laundry({DateTime? washerAt, DateTime? dryerAt}) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: utc(8),
      windowEndUtc: utc(16),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: Appliance.washer, startUtc: washerAt ?? utc(8)),
        PlannedRun(
            appliance: Appliance.dryer, startUtc: dryerAt ?? utc(10, 30)),
      ],
    );

LateRun dryerOf(List<LateRun> runs) =>
    runs.firstWhere((r) => r.run.appliance.id == Appliance.dryer.id);

/// Every call the notification plugin gets, as Android would see it.
final calls = <MethodCall>[];

List<MethodCall> scheduled(int id) => [
      for (final c in calls)
        if (c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == id) c
    ];

String scheduledAt(MethodCall c) =>
    (c.arguments as Map)['scheduledDateTime'] as String;

Future<void> setUpNotifications() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    calls.add(call);
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone('Europe/Amsterdam');
}

Settings settings({bool morning = true, bool evening = true}) =>
    Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': morning,
      'eveningNotification': evening,
      'nudgeRhythm': 'every',
      // FLAGS agent (backlog M1): the Sunday message is a choice now.
      'weekMessage': true,
    })
      ..notifyHour = 7
      ..notifyMinute = 30
      ..eveningHour = 21
      ..eveningMinute = 0;

/// Plans the messages at [now] (the roof's clock) with a week of sun from
/// yesterday on ([clouds]: 1.0 clear, per day).
Future<void> plan(Settings s, DateTime now,
    {DateTime? lockAtUtc,
    bool inRoofZone = true,
    List<double>? clouds}) async {
  final first = DateTime.utc(now.year, now.month, now.day - 1);
  final steps = await FakeWeatherSource(
          firstDayUtc: first,
          cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 10);
  final byDay = groupByLocalDay(steps);
  final week = buildWeekOutlook(
      s, byDay, DateTime(now.year, now.month, now.day));
  await planMessages(s, byDay, now, week,
      lockAtUtc: lockAtUtc, inRoofZone: inRoofZone);
}

void main() {
  // Kernflow B5: the Sunday message is off for 1.0; these tests keep it.
  setUpAll(() => weekMessageEnabled = true);
  tearDownAll(() => weekMessageEnabled = false);

  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('1. the dryer waits for a late washer', () {
    test('nothing late: every run keeps its planned start', () {
      final runs = staggeredRuns(laundry(), utc(7));
      expect(dryerOf(runs).run.startUtc, utc(10, 30));
    });

    test('washer not started at 09:30: dryer after it is really done', () {
      final runs = staggeredRuns(laundry(), utc(9, 30));
      final washer = runs.first.run;
      final ready =
          readyAtUtc(washer, timerInstruction(washer, utc(9, 30)), utc(9, 30));
      // a25fix1 (appliances-1): "zet hem nu aan", 09:30 + 1 h 52.
      expect(ready, utc(11, 22));
      final dryer = dryerOf(runs);
      expect(dryer.over, isFalse);
      // Ready at 11:22, plus the timer's half hour, rounded up, as the
      // planner does.
      expect(dryer.run.startUtc, utc(12));
    });

    test('a started washer: its saved start counts', () {
      final runs = staggeredRuns(laundry(), utc(10),
          started: {Appliance.washer.id: utc(10)});
      // 10:00 + 1 h 52 = 11:52, rounded up. The saved start is the real
      // one, so no timer step on top (28 October: it was counted twice).
      expect(dryerOf(runs).run.startUtc, utc(12));
    });

    test('the start today.dart records for a late run moves the dryer', () {
      final now = utc(9, 30);
      final washer = laundry().runs.first;
      final instr = timerInstruction(washer, now);
      final shown = readyAtUtc(washer, instr, now)
          .subtract(washer.appliance.programDuration);
      final runs = staggeredRuns(laundry(), now,
          started: {Appliance.washer.id: shown});
      // Set: really ready at 11:30, no timer step to wait for any more
      // (not started it is 12:00, see above).
      expect(dryerOf(runs).run.startUtc, utc(11, 30));
    });

    test('the dryer never leaves the sun to wait', () {
      // Washer ready at 14:00; the dryer's last start that still ends in
      // time (16:30) is 14:00 (the rule of [staggeredRuns]).
      final runs = staggeredRuns(laundry(), utc(12));
      expect(dryerOf(runs).over, isFalse);
      expect(dryerOf(runs).run.startUtc, utc(14));
    });

    test('a washer started at its planned time changes nothing', () {
      final runs = staggeredRuns(laundry(), utc(9),
          started: {Appliance.washer.id: utc(8)});
      expect(dryerOf(runs).run.startUtc, utc(10, 30));
    });

    test('the morning message never names the dryer before the washer',
        () {
      // From the planner itself, with a washer that is now late.
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
            startUtc: utc(h),
            duration: const Duration(hours: 1),
            ghi: h >= 7 && h < 17 ? 800 : 0,
            dni: h >= 7 && h < 17 ? 700 : 0,
            dhi: 100,
            temperatureC: 20,
            windMs: 2,
          ),
      ];
      final p = buildDayPlan(
        steps: steps,
        acKw: [for (final s in steps) s.ghi > 0 ? 3.0 : 0.0],
        appliances: [Appliance.washer, Appliance.dryer],
        someoneHome: true,
      );
      final washer = p.runs.first;
      final now = washer.startUtc.add(const Duration(minutes: 90));
      final runs = staggeredRuns(p, now);
      final ready = readyAtUtc(runs.first.run,
          timerInstruction(runs.first.run, now), now);
      expect(dryerOf(runs).run.startUtc.isAfter(ready), isTrue);
    });
  });

  group('2. an evening run plans the next morning', () {
    test('slots for a 07:30 message', () {
      final early = nextRunTimes(DateTime(2027, 6, 15, 3), 7, 30,
          morningJitter: 10, eveningJitter: 5);
      expect(early.morning, DateTime(2027, 6, 15, 5, 25));
      expect(early.evening, DateTime(2027, 6, 15, 17, 50));
      final midday = nextRunTimes(DateTime(2027, 6, 15, 12), 7, 30);
      expect(midday.morning, DateTime(2027, 6, 16, 5, 15));
      expect(midday.evening, DateTime(2027, 6, 15, 17, 45));
      final night = nextRunTimes(DateTime(2027, 6, 15, 20), 7, 30);
      expect(night.morning, DateTime(2027, 6, 16, 5, 15));
      expect(night.evening, DateTime(2027, 6, 16, 17, 45));
    });

    test('a late message time moves the evening run after it', () {
      expect(nextRunTimes(DateTime(2027, 6, 15, 3), 19, 0).evening,
          DateTime(2027, 6, 15, 19, 30));
      expect(nextRunTimes(DateTime(2027, 6, 15, 3), 23, 45).evening,
          DateTime(2027, 6, 15, 23, 30));
      // An early message: the morning run an hour before it.
      expect(nextRunTimes(DateTime(2027, 6, 15, 3), 5, 0).morning,
          DateTime(2027, 6, 15, 4));
    });

    test('a jitter roll never gives a second run the same day', () {
      final r = nextRunTimes(DateTime(2027, 6, 15, 17, 50), 7, 30,
          eveningJitter: 20);
      expect(r.evening, DateTime(2027, 6, 16, 18, 5));
    });

    test('the evening run schedules tomorrow morning', () async {
      await setUpNotifications();
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50));
      final morning = scheduled(1);
      expect(morning, hasLength(1));
      expect(scheduledAt(morning.single), '2027-06-16T07:30:00');
    });

    test('the morning run refreshes it the same morning', () async {
      await setUpNotifications();
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50));
      await plan(settings(evening: false), DateTime(2027, 6, 16, 5, 20));
      final morning = scheduled(1);
      expect(morning, hasLength(2));
      expect(scheduledAt(morning.last), '2027-06-16T07:30:00');
    });
  });

  group('4. an old world pack', () {
    if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export'));
      return;
    }
    final pack =
        File('test/fixtures/wereldweer_p_50_0.json').readAsStringSync();
    final run = DateTime.utc(2026, 10, 23);
    WorldTileSource world(DateTime now) => WorldTileSource(
        baseUrl: 'https://tiles.example',
        now: () => now,
        client: MockClient((_) async => http.Response(pack, 200)));

    test('the pack gives its model run', () {
      expect(parseWorldPackRun(pack, 52.1, 5.1, nowUtc: run).runUtc, run);
    });

    test('a pack of a normal age: stamped now, not stale', () async {
      // Uploads come hours after their cron time: 22 h is still normal.
      final now = run.add(const Duration(hours: 22));
      final source = world(now);
      await source.forecast(latitude: 52.1, longitude: 5.1);
      final stamp = forecastStamp(source, nowUtc: now);
      expect(stamp.fetchedUtc, now);
      expect(stamp.staleSinceUtc, isNull);
    });

    test('a pack older than 30 hours: its own time, and stale', () async {
      final now = run.add(const Duration(hours: 34));
      final source = FallbackWeatherSource(world(now), _Failing());
      await source.forecast(latitude: 52.1, longitude: 5.1);
      expect(source.runUtc, run);
      final stamp = forecastStamp(source, nowUtc: now);
      expect(stamp.fetchedUtc, run);
      expect(stamp.staleSinceUtc, run);
    });

    test('the stations are current', () async {
      final now = run.add(const Duration(hours: 30));
      final source = FallbackWeatherSource(_Steps(), world(now));
      await source.forecast(latitude: 52.1, longitude: 5.1);
      expect(source.runUtc, isNull);
      expect(forecastStamp(source, nowUtc: now).staleSinceUtc, isNull);
    });
  });

  group('5. no messages after the trial', () {
    test('a morning message after the end of the trial is not planned',
        () async {
      await setUpNotifications();
      final lock = placeToUtc(DateTime(2027, 6, 16, 7));
      await plan(settings(), DateTime(2027, 6, 15, 17, 50), lockAtUtc: lock);
      expect(scheduled(1), isEmpty);
      // The evening message tonight still comes before the end.
      expect(scheduled(2), hasLength(1));
      // And the day does not count as nudged by the morning message.
      expect(await NudgeLog.firstPlannedAt(DateTime(2027, 6, 16)),
          DateTime(2027, 6, 15, 21));
    });

    test('an evening message after the end is not planned either',
        () async {
      await setUpNotifications();
      final lock = placeToUtc(DateTime(2027, 6, 15, 21));
      await plan(settings(), DateTime(2027, 6, 15, 17, 50), lockAtUtc: lock);
      expect(scheduled(1), isEmpty);
      expect(scheduled(2), isEmpty);
      expect(await NudgeLog.has(DateTime(2027, 6, 16)), isFalse);
    });

    test('before the end: everything as usual', () async {
      await setUpNotifications();
      final lock = placeToUtc(DateTime(2027, 6, 17));
      // Ronde 8 (AE9): a timer that reaches from the evening, so the
      // evening message has something to say beside the morning one.
      await plan(settings()..timerMaxAheadHours = 24,
          DateTime(2027, 6, 15, 17, 50),
          lockAtUtc: lock);
      expect(scheduled(1), hasLength(1));
      expect(scheduled(2), hasLength(1));
    });

    test('the winter Sunday message after the end is not planned',
        () async {
      // Sunday 3 October 2027, before 19:00; the evening message is off so
      // the weekly one may go.
      final now = DateTime(2027, 10, 3, 12);
      await setUpNotifications();
      // Tuesday stands out (the wash gets 0.25 kWh more, over
      // kWaitMinKwh).
      // Logic cycle 2, round 1: within kWaitMaxDays of Monday, as
      // bestAfter(1); Thursday is now too far for the Sunday message.
      final clouds = [0.4, 0.4, 0.4, 1.0, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4];
      await plan(settings(evening: false), now, clouds: clouds);
      final weekly = scheduled(3).length;
      await setUpNotifications();
      await plan(settings(evening: false), now,
          clouds: clouds,
          lockAtUtc: placeToUtc(DateTime(2027, 10, 3, 18)));
      expect(scheduled(3), isEmpty);
      // Without the lock it would have gone.
      expect(weekly, 1);
    });
  });

  group('6. one evening message a night', () {
    test('a later evening time after it went out waits for tomorrow',
        () async {
      await setUpNotifications();
      // Tonight's message went out at 19:00; the time is now 21:00.
      await SharedPreferencesAsync().setString('evening_at_v1',
          placeToUtc(DateTime(2027, 6, 15, 19)).toIso8601String());
      expect(await Notifications.eveningSentToday(DateTime(2027, 6, 15, 19, 30)),
          isTrue);
      // Kernflow B4: a timer that reaches tomorrow's sun from tonight.
      await plan(settings(morning: false)..timerMaxAheadHours = 24,
          DateTime(2027, 6, 15, 19, 30));
      final evening = scheduled(2);
      expect(evening, hasLength(1));
      expect(scheduledAt(evening.single), '2027-06-16T21:00:00');
    });

    test('without one sent: tonight', () async {
      await setUpNotifications();
      // Kernflow B4: a timer that reaches tomorrow's sun from tonight.
      await plan(settings(morning: false)..timerMaxAheadHours = 24,
          DateTime(2027, 6, 15, 19, 30));
      expect(scheduledAt(scheduled(2).single), '2027-06-15T21:00:00');
      expect(
          await Notifications.eveningSentToday(DateTime(2027, 6, 15, 19, 30)),
          isFalse);
      expect(
          await Notifications.eveningSentToday(DateTime(2027, 6, 15, 21, 30)),
          isTrue);
    });

    test('cancelling keeps the record of one that went out', () async {
      await setUpNotifications();
      final past = clock.now().toUtc().subtract(const Duration(hours: 1));
      await SharedPreferencesAsync()
          .setString('evening_at_v1', past.toIso8601String());
      await Notifications.cancelEvening();
      expect(await SharedPreferencesAsync().getString('evening_at_v1'),
          past.toIso8601String());
    });
  });

  group('7. cancelled messages give the day back', () {
    Future<void> planned(DateTime day, DateTime at) async {
      await NudgeLog.mark(day, nudged: true);
      await NudgeLog.plannedAt(day, at);
    }

    test('morning switched off', () async {
      await setUpNotifications();
      final day = DateTime(2027, 6, 16);
      await planned(day, DateTime(2027, 6, 16, 7, 30));
      await plan(settings(morning: false, evening: false),
          DateTime(2027, 6, 15, 17, 50));
      expect(await NudgeLog.has(day), isFalse);
    });

    test('evening switched off', () async {
      await setUpNotifications();
      // Run at 05:20: the morning is about today, the evening about
      // tomorrow.
      final tomorrow = DateTime(2027, 6, 16);
      await planned(tomorrow, DateTime(2027, 6, 15, 21));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 5, 20));
      expect(await NudgeLog.has(tomorrow), isFalse);
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isTrue);
    });

    test('phone outside the roof zone', () async {
      await setUpNotifications();
      final today = DateTime(2027, 6, 15), tomorrow = DateTime(2027, 6, 16);
      await planned(today, DateTime(2027, 6, 15, 7, 30));
      await planned(tomorrow, DateTime(2027, 6, 15, 21));
      await plan(settings(), DateTime(2027, 6, 15, 5, 20), inRoofZone: false);
      expect(scheduled(1), isEmpty);
      expect(await NudgeLog.has(today), isFalse);
      expect(await NudgeLog.has(tomorrow), isFalse);
    });

    test('a message that already reached the phone keeps its day', () async {
      await setUpNotifications();
      final tomorrow = DateTime(2027, 6, 16);
      // Tonight's message about tomorrow went out at 21:00; both switches
      // are turned off afterwards.
      await planned(tomorrow, DateTime(2027, 6, 15, 21));
      await plan(settings(morning: false, evening: false),
          DateTime(2027, 6, 15, 22));
      expect(await NudgeLog.has(tomorrow), isTrue);
    });
  });
}

class _Failing implements WeatherSource {
  @override
  String get attribution => 'none';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude, required double longitude, int days = 2}) =>
      throw WeatherUnavailable('none');
}

class _Steps implements WeatherSource {
  @override
  String get attribution => 'stations';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      [
        for (var h = 0; h < 24; h++)
          WeatherStep(
            startUtc: DateTime.utc(2026, 10, 23, h),
            duration: const Duration(hours: 1),
            ghi: h >= 8 && h <= 15 ? 300 : 0,
            dni: 0,
            dhi: 100,
            temperatureC: 12,
            windMs: 2,
          ),
      ];
}
