// Background and household fixes of 27 October 2026: no weekly message on
// top of a sent evening message, the order of the background tasks, a
// cancelled plan gives its day back, a late message is left alone, one
// quiet message in a grey first week, old phones of the household, and
// the housemate's real start. Runs the same in any time zone of the test
// machine (the roof's clock is set explicitly).
import 'package:clock/clock.dart';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show weekMessageEnabled;
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';

final calls = <MethodCall>[];

/// What Android reports as still waiting (pendingNotificationRequests).
var pendingIds = <int>[];

List<MethodCall> scheduled(int id) => [
      for (final c in calls)
        if (c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == id) c
    ];

List<MethodCall> cancelled(int id) => [
      for (final c in calls)
        if (c.method == 'cancel' && (c.arguments as Map)['id'] == id) c
    ];

String scheduledAt(MethodCall c) =>
    (c.arguments as Map)['scheduledDateTime'] as String;

Future<void> setUpNotifications() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  calls.clear();
  pendingIds = [];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    calls.add(call);
    if (call.method == 'pendingNotificationRequests') {
      return [
        for (final id in pendingIds)
          {'id': id, 'title': 't', 'body': 'b', 'payload': null}
      ];
    }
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

Future<void> plan(Settings s, DateTime now,
    {DateTime? lockAtUtc, List<double>? clouds}) async {
  final first = DateTime.utc(now.year, now.month, now.day - 1);
  final steps = await FakeWeatherSource(
          firstDayUtc: first,
          cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 10);
  final byDay = groupByLocalDay(steps);
  final week =
      buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
  await planMessages(s, byDay, now, week,
      lockAtUtc: lockAtUtc, inRoofZone: true);
}

Future<void> setRecord(String key, DateTime wall) => SharedPreferencesAsync()
    .setString(key, placeToUtc(wall).toIso8601String());

void main() {
  // Kernflow B5: the Sunday message is off for 1.0; these tests keep it.
  setUpAll(() => weekMessageEnabled = true);
  tearDownAll(() => weekMessageEnabled = false);

  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('6. no weekly message after a sent evening message', () {
    // Sunday 3 October 2027; Tuesday stands out (the wash gets 0.25 kWh
    // more own sun, over kWaitMinKwh).
    // Logic cycle 2, round 1: within kWaitMaxDays of Monday, as
    // bestAfter(1); Thursday is now too far for the Sunday message.
    final clouds = [0.4, 0.4, 0.4, 1.0, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4];
    final s = settings()
      ..eveningHour = 17
      ..eveningMinute = 0;
    final now = DateTime(2027, 10, 3, 17, 50);

    test('evening message went out at 17:00: no weekly one at 19:00',
        () async {
      await setUpNotifications();
      await setRecord('evening_at_v1', DateTime(2027, 10, 3, 17));
      await plan(s, now, clouds: clouds);
      expect(scheduled(3), isEmpty);
    });

    test('without one: the weekly message comes', () async {
      await setUpNotifications();
      await plan(s, now, clouds: clouds);
      expect(scheduled(3), hasLength(1));
    });
  });

  group('7. the running task is registered last', () {
    final runs = (
      morning: DateTime(2027, 6, 16, 5, 15),
      evening: DateTime(2027, 6, 15, 17, 45)
    );
    test('the morning task', () {
      final order = taskOrder('app.sunmoment.fetch', runs);
      expect(order.map((t) => t.$1),
          ['app.sunmoment.fetch_evening', 'app.sunmoment.fetch']);
      expect(order.last.$2, runs.morning);
    });
    test('the evening task', () {
      expect(taskOrder('app.sunmoment.fetch_evening', runs).map((t) => t.$1),
          ['app.sunmoment.fetch', 'app.sunmoment.fetch_evening']);
    });
    test('from the app: both', () {
      expect(taskOrder(null, runs), hasLength(2));
    });
    test('P034-0: after the trial without a purchase, the evening one only',
        () {
      for (final running in [null, 'app.sunmoment.fetch',
          'app.sunmoment.fetch_evening']) {
        expect(taskOrder(running, runs, locked: true).map((t) => t.$1),
            ['app.sunmoment.fetch_evening'],
            reason: '$running');
      }
    });
    test('a week after the trial without a purchase: none', () {
      for (final running in [null, 'app.sunmoment.fetch',
          'app.sunmoment.fetch_evening']) {
        expect(taskOrder(running, runs, locked: true, dormant: true),
            isEmpty,
            reason: '$running');
      }
    });
    test('dormant from seven days after the lock', () {
      final lock = DateTime.utc(2027, 6, 1, 9);
      expect(lockedDormant(null, lock), isFalse);
      expect(lockedDormant(lock, lock.add(const Duration(days: 6, hours: 23))),
          isFalse);
      expect(lockedDormant(lock, lock.add(const Duration(days: 7))), isTrue);
    });
  });

  group('8. a cancelled plan forgets its time', () {
    test('a cancelled evening time does not hold the day later', () async {
      await setUpNotifications();
      final day = DateTime(2027, 6, 16);
      // Tonight 21:00 was planned about tomorrow, and cancelled at 17:50.
      await NudgeLog.mark(day, nudged: true);
      await NudgeLog.plannedAt(day, DateTime(2027, 6, 15, 21));
      await plan(settings(morning: false, evening: false),
          DateTime(2027, 6, 15, 17, 50));
      expect(await NudgeLog.has(day), isFalse);
      expect(await NudgeLog.firstPlannedAt(day), isNull);
      // Then the morning message about it is planned at 07:30 ...
      await plan(settings(evening: false), DateTime(2027, 6, 15, 18));
      expect(await NudgeLog.has(day), isTrue);
      expect(await NudgeLog.firstPlannedAt(day), DateTime(2027, 6, 16, 7, 30));
      // ... and switched off at 05:20, before it came: the day is free.
      await plan(settings(morning: false, evening: false),
          DateTime(2027, 6, 16, 5, 20));
      expect(await NudgeLog.has(day), isFalse);
    });
  });

  group('9. a late message is left alone', () {
    test('morning: due at 07:30, not shown at 07:40', () async {
      await setUpNotifications();
      await setRecord('morning_at_v1', DateTime(2027, 6, 15, 7, 30));
      pendingIds = [1];
      expect(await Notifications.morningWaiting(DateTime(2027, 6, 15, 7, 40)),
          isTrue);
      await plan(settings(evening: false), DateTime(2027, 6, 15, 7, 40));
      expect(scheduled(1), isEmpty);
      expect(cancelled(1), isEmpty);
    });

    test('morning: shown already, so tomorrow is planned', () async {
      await setUpNotifications();
      await setRecord('morning_at_v1', DateTime(2027, 6, 15, 7, 30));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 7, 40));
      expect(scheduledAt(scheduled(1).single), '2027-06-16T07:30:00');
    });

    test('morning: hours late, it is replaced', () async {
      await setUpNotifications();
      await setRecord('morning_at_v1', DateTime(2027, 6, 15, 7, 30));
      pendingIds = [1];
      expect(await Notifications.morningWaiting(DateTime(2027, 6, 15, 17, 50)),
          isFalse);
    });

    test('evening: due at 18:00, not shown at 18:10', () async {
      await setUpNotifications();
      // Kernflow B4: a timer that reaches tomorrow's sun from 18:00 (a
      // shorter one gets the morning message instead).
      final s = settings(morning: false)
        ..timerMaxAheadHours = 24
        ..eveningHour = 18
        ..eveningMinute = 0;
      await setRecord('evening_at_v1', DateTime(2027, 6, 15, 18));
      pendingIds = [2];
      await plan(s, DateTime(2027, 6, 15, 18, 10));
      expect(scheduled(2), isEmpty);
      expect(cancelled(2), isEmpty);
      // Shown: tomorrow's is planned.
      calls.clear();
      pendingIds = [];
      await plan(s, DateTime(2027, 6, 15, 18, 10));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T18:00:00');
    });
  });

  group('J2. one quiet message in a grey first week', () {
    final grey = List.filled(10, 0.05);
    Future<void> trial(DateTime wall) => SharedPreferencesAsync()
        .setString('access_trial_start_utc', placeToUtc(wall).toIso8601String());

    test('due 48 to 96 hours after the setup', () {
      final start = DateTime.utc(2027, 6, 13, 18);
      expect(firstWeekHintDue(start, DateTime.utc(2027, 6, 15, 5, 30)), isFalse);
      expect(firstWeekHintDue(start, DateTime.utc(2027, 6, 16, 5, 30)), isTrue);
      expect(firstWeekHintDue(start, DateTime.utc(2027, 6, 18, 5, 30)), isFalse);
      expect(firstWeekHintDue(null, DateTime.utc(2027, 6, 16, 5, 30)), isFalse);
    });

    test('nothing sent yet: the third morning gets the advice', () async {
      await setUpNotifications();
      await trial(DateTime(2027, 6, 13, 20));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50),
          clouds: grey);
      final m = scheduled(1).single;
      expect(scheduledAt(m), '2027-06-16T07:30:00');
      expect((m.arguments as Map)['title'], S.geenGoedMoment(isToday: true));
      // Not counted for the budget.
      expect(await NudgeLog.has(DateTime(2027, 6, 16)), isFalse);
    });

    test('a morning message went out before: nothing', () async {
      await setUpNotifications();
      await trial(DateTime(2027, 6, 13, 20));
      await setRecord('morning_sent_v1', DateTime(2027, 6, 14, 7, 30));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50),
          clouds: grey);
      expect(scheduled(1), isEmpty);
    });

    test('too early, switched off, or after the trial: nothing', () async {
      await setUpNotifications();
      await trial(DateTime(2027, 6, 15, 12));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50),
          clouds: grey);
      expect(scheduled(1), isEmpty);

      await setUpNotifications();
      await trial(DateTime(2027, 6, 13, 20));
      await plan(settings(morning: false, evening: false),
          DateTime(2027, 6, 15, 17, 50),
          clouds: grey);
      expect(scheduled(1), isEmpty);

      await setUpNotifications();
      await trial(DateTime(2027, 6, 13, 20));
      await plan(settings(evening: false), DateTime(2027, 6, 15, 17, 50),
          clouds: grey, lockAtUtc: placeToUtc(DateTime(2027, 6, 16, 7)));
      expect(scheduled(1), isEmpty);
    });
  });

  group('J9 and J15. housemates', () {
    const url = 'https://sync.example.dev';
    setUp(resetSyncThrottle);

    test('a block is active for 30 days; older apps always', () {
      final now = DateTime.utc(2027, 6, 15);
      expect(activeBlock(null, now), isTrue);
      expect(
          activeBlock(
              now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
              now),
          isTrue);
      expect(
          activeBlock(
              now.subtract(const Duration(days: 40)).millisecondsSinceEpoch,
              now),
          isFalse);
      // A clock that runs ahead: a block stamped 40 days in the future is
      // not "in use" for ever.
      expect(
          activeBlock(
              now.add(const Duration(days: 40)).millisecondsSinceEpoch, now),
          isFalse);
    });

    test('the payload carries its time and the shown starts', () {
      final t = DateTime.utc(2027, 6, 15, 10, 30);
      final log = SunLog(['2027-06-15|wasmachine', '2027-06-15|eigen_1'], {
        '2027-06-15|wasmachine': t.toIso8601String(),
        '2027-06-15|eigen_1': t.toIso8601String(),
        '2027-06-10|wasmachine': t.toIso8601String(),
      })
        ..own.add('2027-06-10|wasmachine');
      final p = buildPayload(log, PlanContext.none, '1a2b3c4d', DateTime(2027, 6, 15),
          nowUtc: DateTime.utc(2027, 6, 15, 12));
      expect(p['at'], DateTime.utc(2027, 6, 15, 12).millisecondsSinceEpoch);
      expect(p['starts'], {
        '2027-06-15|wasmachine': t.millisecondsSinceEpoch,
        '2027-06-15|eigen_1@1a2b3c4d': t.millisecondsSinceEpoch,
      }, reason: 'only today and yesterday');
    });

    test('an old phone is no housemate, but its runs count; '
        'the real start comes along', () async {
      final server = _Server();
      final now = placeNow();
      final today = DateTime(now.year, now.month, now.day);
      final key = SunLog.dayKey(today);
      final started = DateTime.utc(today.year, today.month, today.day, 11);

      final b = _Phone(), a = _Phone();
      b.use();
      final hb = Household.create();
      await hb.save();
      await SunLog([]).logDone(today, 'wasmachine', shownStartUtc: started);
      expect((await syncHousehold(client: server.client, url: url))!.ok,
          isTrue);

      // A ghost: an old install of this household, last written 40 days ago.
      final ghost = 'f' * 32;
      final old = clock.now().toUtc().subtract(const Duration(days: 40));
      server.store[hb.id]![ghost] = await seal(
          hb,
          ghost,
          buildPayload(SunLog(['$key|vaatwasser']), PlanContext.none, '0a0b0c0d',
              today,
              nowUtc: old));

      a.use();
      await Household.join(hb.pairingCode)!.save();
      resetSyncThrottle();
      final r = (await syncHousehold(client: server.client, url: url))!;
      expect(r.others, 1, reason: 'B only; the ghost is not a phone');
      final log = await SunLog.load();
      expect(log.isLogged(today, 'vaatwasser'), isTrue,
          reason: "the ghost's runs still count");
      expect(log.isLogged(today, 'wasmachine'), isTrue);
      expect(log.shownStart(today, 'wasmachine'), started);

      // Stored and read back.
      final again = await SunLog.load();
      expect(again.shownStart(today, 'wasmachine'), started);
    });

    test('a start goes when its run goes', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final today = DateTime(2027, 6, 15);
      final t = DateTime.utc(2027, 6, 15, 11);
      await SunLog.mergeHousemates({
        'd1': ['2027-06-15|wasmachine']
      }, const {}, localToday: today, startsByDevice: {
        'd1': {'2027-06-15|wasmachine': t, '2027-06-15|vaatwasser': t}
      });
      var log = await SunLog.load();
      expect(log.shownStart(today, 'wasmachine'), t);
      expect(log.mateStarts['d1'], hasLength(1), reason: 'only its own runs');
      await SunLog.mergeHousemates({'d1': []}, const {}, localToday: today);
      log = await SunLog.load();
      expect(log.shownStart(today, 'wasmachine'), isNull);
      expect(log.mateStarts, isEmpty);
    });
  });
}

class _Server {
  final store = <String, Map<String, String>>{};
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    return http.Response('', 404);
  });
}

class _Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final legacy = <String, Object>{
    'settings_v1': jsonEncode(
        Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
  };
  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
  }
}
