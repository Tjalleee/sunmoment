// The messages while the app is closed: records of messages that never
// came, two messages about one moment, and messages without an end.
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

late FakeNotificationStore phone;

Future<void> setUpPhone({bool ios = false}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  if (ios) {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
  } else {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
  }
  phone = FakeNotificationStore()..install();
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

Settings momentHome() => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': 'every',
    })
      ..notifyWhen = NotifyWhen.moment
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<void> plan(Settings s, DateTime now) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
    });

MessagePayload of(Map<Object?, Object?>? args) =>
    MessagePayload.decode(args?['payload'] as String?)!;

void main() {
  // Also for the times below that are made before setUp runs.
  usePlaceZone('Europe/Amsterdam');
  const start = Notifications.startNudgeId;
  final day = DateTime(2027, 6, 15);
  Future<T> at<T>(int h, int m, Future<T> Function() f) => withClock(
      Clock.fixed(placeDateUtc(2027, 6, 15, h, m)), f);

  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('a message taken away before its time did not come', () {
    Future<void> record(String key, int h) =>
        SharedPreferencesAsync().setString(key,
            '2027-06-15|${placeDateUtc(2027, 6, 15, h).toIso8601String()}');

    test('the start message, after "Aangezet" for that appliance', () async {
      await setUpPhone();
      await at(9, 0, () async {
        await Notifications.scheduleStartNudge(
            title: 't',
            body: 'b',
            atUtc: placeDateUtc(2027, 6, 15, 11),
            run: 'wasdroger');
        await record(startNudgeAtKey, 11);
        await Notifications.cancelStartNudge(forRun: 'wasmachine');
        expect(await SharedPreferencesAsync().getString(startNudgeAtKey),
            isNotNull,
            reason: 'another appliance: it still waits');
        await Notifications.cancelStartNudge(forRun: 'wasdroger');
      });
      expect(phone.pending, isEmpty);
      await at(12, 0, () async {
        expect(await cameOn(startNudgeAtKey, day), isFalse);
      });
    });

    test('"Ongedaan maken" plans it again, and its record too', () async {
      await setUpPhone();
      await at(9, 0, () async {
        await Notifications.scheduleStartNudge(
            title: 't',
            body: 'b',
            atUtc: placeDateUtc(2027, 6, 15, 11),
            run: 'wasdroger');
        await record(startNudgeAtKey, 11);
        await Notifications.cancelStartNudge(forRun: 'wasdroger');
        expect(await Notifications.restoreStartNudge(['wasdroger']), isTrue);
      });
      expect(phone.pending.keys, contains(start));
      await at(12, 0, () async {
        expect(await cameOn(startNudgeAtKey, day), isTrue);
      });
    });

    test('"Nu goedkoop" and the low-price message; one that came keeps its '
        'record', () async {
      await setUpPhone();
      await at(9, 0, () async {
        await record(cheapNowAtKey, 13);
        await Notifications.cancelCheapNow();
        await record(priceAlertKey, 14);
        await Notifications.cancelPriceAlert();
      });
      await at(15, 0, () async {
        expect(await cameOn(cheapNowAtKey, day), isFalse);
        expect(await cameOn(priceAlertKey, day), isFalse);
        await record(cheapNowAtKey, 13);
        await Notifications.cancelCheapNow();
        expect(await cameOn(cheapNowAtKey, day), isTrue);
      });
    });
  });

  test('messages go quiet: a shown Sunday, month or low-price message stays, '
      'a waiting one goes with its record', () async {
    await setUpPhone();
    final s = momentHome();
    final prefs = SharedPreferencesAsync();
    Future<void> quietRun(DateTime now) async {
      await prefs.setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1).toIso8601String());
      for (var d = 2; d <= 6; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 7, 30));
      }
      await plan(s, now);
    }

    Future<void> week() => withClock(
        Clock.fixed(placeDateUtc(2027, 6, 13, 10)),
        () => Notifications.scheduleWeekly(
            title: 'week',
            body: 'b',
            atLocal: DateTime(2027, 6, 13, 19),
            expiresUtc: placeDateUtc(2027, 6, 17)));

    await week();
    await quietRun(DateTime(2027, 6, 13, 12));
    expect(phone.pending.containsKey(3), isFalse);
    expect(await Notifications.weeklyScheduledFor(), isNull);

    await week();
    phone.deliver(3);
    phone.active[8] = {'id': 8};
    phone.active[9] = {'id': 9};
    await quietRun(DateTime(2027, 6, 13, 20));
    expect(phone.active.keys, containsAll([3, 8, 9]));
    expect(await Notifications.weeklyScheduledFor(), '2027-06-13');
  });

  group('messages without an end of their own', () {
    test('"Nu goedkoop" and the low-price message: over at midnight',
        () async {
      await setUpPhone();
      final from = placeDateUtc(2027, 6, 15, 13);
      await at(9, 0, () async {
        await Notifications.scheduleCheapNow(
            title: 't', body: 'b', atUtc: from);
        await Notifications.schedulePriceAlert(
            title: 't', body: 'b', atUtc: from);
      });
      for (final id in [Notifications.cheapNowId, Notifications.priceAlertId]) {
        expect(of(phone.pending[id]).untilMs,
            placeDateUtc(2027, 6, 16).millisecondsSinceEpoch);
        expect(
            (phone.pending[id]!['platformSpecifics'] as Map)['timeoutAfter'],
            const Duration(hours: 11).inMilliseconds);
      }
    });

    final shown = MessagePayload(
        kind: MessagePayload.morning,
        day: '2027-06-15',
        runs: const ['wasmachine'],
        untilMs: placeDateUtc(2027, 6, 15, 17).millisecondsSinceEpoch);

    test('the line after the trial (Android) goes with its message',
        () async {
      await setUpPhone();
      await at(9, 0, () => Notifications.showLockedNotice(shown));
      expect((phone.active[1]!['platformSpecifics'] as Map)['timeoutAfter'],
          const Duration(hours: 8).inMilliseconds);
    });

    test('and on iOS at the next look', () async {
      await setUpPhone(ios: true);
      await at(9, 0, () => Notifications.showLockedNotice(shown));
      await at(16, 0, () async {
        expect(await Notifications.clearExpired(), 0);
      });
      await at(18, 0, () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active, isEmpty);
    });
  });

  group('"Op het moment zelf"', () {
    test('the start message says it is the last before the quiet', () async {
      await setUpPhone();
      await SharedPreferencesAsync().setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1).toIso8601String());
      for (var d = 2; d <= 5; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 11));
      }
      await plan(momentHome(), DateTime(2027, 6, 15, 5, 30));
      expect(phone.pending[start]!['body'], 
          endsWith(lastBeforeQuietLine(spring: true)));
    });

    test('"Herinner me" at the same moment: one message, not two', () async {
      await setUpPhone();
      final s = momentHome();
      await plan(s, DateTime(2027, 6, 15, 5, 30));
      final p = of(phone.pending[start]);
      final from = (await SharedPreferencesAsync().getString(startNudgeAtKey))!
          .split('|')
          .last;
      await at(5, 35, () async {
        await Notifications.scheduleTimerReminder(
            title: 't',
            body: 'b',
            atUtc: DateTime.parse(from),
            run: p.runs.single,
            timer: false);
      });
      await plan(s, DateTime(2027, 6, 15, 5, 40));
      expect(phone.pending.containsKey(start), isFalse);
      expect(phone.pending.values.where((m) => of(m).day == '2027-06-15'),
          hasLength(1));
    });

    test('the first start has passed: the next run still gets its message',
        () {
      final s = momentHome()..startNudge = true;
      final p = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: placeDateUtc(2027, 6, 15, 9),
          windowEndUtc: placeDateUtc(2027, 6, 15, 16),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(
                appliance: Appliance.washer,
                startUtc: placeDateUtc(2027, 6, 15, 10)),
            PlannedRun(
                appliance: Appliance.dryer,
                startUtc: placeDateUtc(2027, 6, 15, 13)),
          ]);
      final m = startNudgeFor(s, p, day,
          nowUtc: placeDateUtc(2027, 6, 15, 10, 30), lockAtUtc: null);
      expect(m?.run, 'wasdroger');
      expect(
          startNudgeFor(s, p, day,
              nowUtc: placeDateUtc(2027, 6, 15, 14), lockAtUtc: null),
          isNull);
    });
  });

  test('a tap on "Vannacht goedkoop" opens today, one about tomorrow '
      'opens tomorrow', () async {
    await setUpPhone();
    final now = DateTime(2027, 6, 15, 21, 5);
    for (final (tonight, tab) in [(true, 0), (false, 1)]) {
      await at(9, 0, () => Notifications.scheduleEvening(
          title: 't', body: 'b', day: day, aboutTonight: tonight));
      expect(
          tabForPayload(phone.pending[2]!['payload'] as String?, now), tab);
    }
  });

  group('opening the app', () {
    Future<Settings> planned({required int untapped}) async {
      await setUpPhone();
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await SharedPreferencesAsync().setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1).toIso8601String());
      for (var d = 2; d < 2 + untapped; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 7, 30));
      }
      await at(9, 0, () => markPipelineRan(s));
      return s;
    }

    test('ends the quiet before anything is planned, and Today still says '
        'why it was quiet', () async {
      final s = await planned(untapped: 5);
      await at(9, 10, () async {
        await replanFromApp(s);
        expect(await NudgeLog.autoQuiet(placeNow()), isFalse);
        expect(await NudgeLog.wasQuiet(), isTrue);
        expect(await pipelineTriedRecently(s), isTrue);
      });
    });

    test('the next message was to be the last: planned again without that '
        'line, also within the hour', () async {
      final s = await planned(untapped: 4);
      await at(9, 10, () async {
        await replanFromApp(s);
        expect(await NudgeLog.lastBeforeQuiet(placeNow()), isFalse);
        expect(await NudgeLog.wasQuiet(), isFalse);
        expect(await pipelineTriedRecently(s), isTrue);
      });
    });

    test('else not again within the hour', () async {
      final s = await planned(untapped: 2);
      await at(9, 10, () async {
        await replanFromApp(s);
        expect(await pipelineTriedRecently(s), isFalse);
      });
    });
  });
}
