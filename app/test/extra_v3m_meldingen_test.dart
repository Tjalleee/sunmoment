// Verbeteringen ronde 3, group M: notifications and background work,
// looked at from the phone's side: a phone that was off (the plugin's
// boot receiver posts a missed message at once, with its full timeout),
// a clock that goes back, notifications the phone does not allow, an
// appliance that is removed after a reminder was asked for.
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
import 'package:sunmoment/core/price_advice.dart' show PriceHour, PriceRank;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart' show priceFilesUrl;
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:timezone/timezone.dart' as tz;

import 'nep_meldingen.dart';

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

void main() {
  late FakeNotificationStore phone;

  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> setUpAndroid() async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
  }

  Map<Object?, Object?> android(Map<Object?, Object?> call) =>
      call['platformSpecifics'] as Map<Object?, Object?>;

  group('M1: the Sunday and the month message shown late go when over', () {
    test('Sunday message: a phone that was off shows it on Wednesday; it '
        'goes once the day it names (Tuesday) is over', () async {
      await setUpAndroid();
      // Sunday 1 November 2026, 10:00; the best day is Tuesday the 3rd.
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 1, 10)), () async {
        await Notifications.scheduleWeekly(
            title: 'Beste wasdag deze week: dinsdag',
            body: 'b',
            atLocal: DateTime(2026, 11, 1, 19),
            expiresUtc: placeDateUtc(2026, 11, 4));
      });
      expect(phone.pending.keys, contains(3));
      // The phone was off from Sunday afternoon: shown at its restart.
      phone.deliver(3);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 3, 20)), () async {
        expect(await Notifications.clearExpired(), 0,
            reason: 'Tuesday itself: still true');
      });
      expect(phone.active.keys, contains(3));
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 4, 8)), () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active.keys, isNot(contains(3)));
    });

    test('month message: shown late after its end, it goes', () async {
      await setUpAndroid();
      await withClock(Clock.fixed(placeDateUtc(2026, 12, 1, 9)), () async {
        await Notifications.scheduleMonth(
            title: 'November', body: 'b',
            atLocal: DateTime(2026, 12, 1, 19),
            expiresUtc: placeDateUtc(2026, 12, 8));
      });
      expect(phone.pending.keys, contains(9));
      phone.deliver(9);
      await withClock(Clock.fixed(placeDateUtc(2026, 12, 9, 8)), () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active, isEmpty);
    });
  });

  group('M2: the planned "klaar rond" line, shown late, goes', () {
    test('timer set in the evening for a run at night: the phone restarts '
        'after the run was ready; the ongoing line goes at the next run',
        () async {
      await setUpAndroid();
      final start = placeDateUtc(2026, 11, 12, 3);
      final ready = placeDateUtc(2026, 11, 12, 5);
      final id = ongoingIdOf('wasmachine');
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 11, 21)), () async {
        await Notifications.showRunOngoing('wasmachine', ready,
            startUtc: start);
      });
      expect(phone.pending.keys, contains(id),
          reason: 'planned for the start (P046-6)');
      // Off during the night; at the restart the plugin posts it at once.
      phone.deliver(id);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 5)), () async {
        expect(await Notifications.clearExpired(), 0,
            reason: 'still running: the line stays');
      });
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 8)), () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active.keys, isNot(contains(id)));
      // The next day: "Aangezet" at 10:00 shows the line at once; the
      // old planned line on record must not take it away.
      final ready2 = placeDateUtc(2026, 11, 13, 12);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 13, 10)), () async {
        await Notifications.showRunOngoing('wasmachine', ready2);
      });
      expect(phone.active.keys, contains(id));
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 13, 10, 5)),
          () async {
        expect(await Notifications.clearExpired(), 0);
      });
      expect(phone.active.keys, contains(id));
      // A timer that starts in 30 minutes: the countdown shows now.
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 14, 9)), () async {
        await Notifications.showRunOngoing('wasmachine',
            placeDateUtc(2026, 11, 14, 11),
            startUtc: placeDateUtc(2026, 11, 14, 9, 30));
      });
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 14, 9, 10)),
          () async {
        expect(await Notifications.clearExpired(), 0);
      });
      expect(phone.active.keys, contains(id));
    });
  });

  group('M3: iOS without a Live Activity', () {
    late bool before;
    setUp(() => before = iosRunOngoingFallbackEnabled);
    tearDown(() => iosRunOngoingFallbackEnabled = before);

    test('the quiet "klaar rond" line carries its end; clearExpired takes it '
        'away once the run is ready', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      iosRunOngoingFallbackEnabled = true;
      IOSFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
      final ready = placeDateUtc(2026, 11, 12, 14, 30);
      final id = ongoingIdOf('wasmachine');
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 12, 30)),
          () async {
        await Notifications.showRunOngoing('wasmachine', ready);
      });
      expect(phone.active.keys, contains(id));
      final p = MessagePayload.decode(phone.active[id]!['payload'] as String?);
      expect(p, isNotNull);
      expect(p!.kind, MessagePayload.test, reason: 'a tap opens the app');
      expect(p.untilMs,
          ready.add(const Duration(minutes: 1)).millisecondsSinceEpoch);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 14)), () async {
        expect(await Notifications.clearExpired(), 0);
      });
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 15)), () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active, isEmpty);
    });
  });

  group('M4: reminders of appliances that are gone', () {
    test('only the removed appliance\'s reminder goes', () async {
      await setUpAndroid();
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 9)), () async {
        await Notifications.scheduleTimerReminder(
            title: 'w', body: 'w',
            atUtc: placeDateUtc(2026, 11, 12, 13), run: 'wasmachine');
        await Notifications.scheduleTimerReminder(
            title: 'v', body: 'v',
            atUtc: placeDateUtc(2026, 11, 12, 14), run: 'vaatwasser');
        expect(phone.pending, hasLength(2));
        // All still known: the plugin is not touched.
        final calls = phone.calls.length;
        await Notifications.dropRemindersExcept(
            ['wasmachine', 'vaatwasser', 'wasdroger']);
        expect(phone.calls.length, calls);
        // The dishwasher removed in Settings.
        await Notifications.dropRemindersExcept(['wasmachine', 'wasdroger']);
        expect(phone.pending.keys.toSet(), {7});
        expect(await Notifications.timerReminder(run: 'vaatwasser'), isNull);
        expect((await Notifications.timerReminder(run: 'wasmachine'))?.atUtc,
            placeDateUtc(2026, 11, 12, 13));
      });
    });
  });

  group('M5: the widget\'s update moment on the night the clock goes back',
      () {
    test('a fetch in the second 02:30 is kept as that moment', () async {
      // 25 October 2026: 02:00–03:00 comes twice in Amsterdam. 01:30 UTC
      // is the second 02:30 (CET).
      final fetched = DateTime.utc(2026, 10, 25, 1, 30);
      final wall = placeTime(fetched);
      expect(wall.hour, 2);
      expect(placeToUtc(wall), isNot(fetched),
          reason: 'read back from the wall it is the first 02:30');
      await withClock(Clock.fixed(fetched), () async {
        await saveWidgetDays(
            today: null,
            tomorrow: null,
            nowLocal: wall,
            todayLocal: wall,
            updatedUtc: fetched);
      });
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_updated_ms'),
          '${fetched.millisecondsSinceEpoch}');
      expect(prefs.getString('zn_updated_old_at'),
          '${fetched.add(kWidgetOldAfter).millisecondsSinceEpoch}');
    });
  });

  group('M7: messages the phone does not show are not "ignored"', () {
    test('five planned messages behind a "no" do not make the app quiet',
        () async {
      final opened = DateTime(2026, 11, 1, 12);
      await NudgeLog.opened(opened);
      for (var d = 2; d <= 7; d++) {
        await NudgeLog.plannedAt(DateTime(2026, 11, d), DateTime(2026, 11, d, 7, 30));
      }
      final now = DateTime(2026, 11, 7, 18);
      // Shown: five untapped, quiet (as before).
      expect(await NudgeLog.autoQuiet(now), isTrue);
      await NudgeLog.clearQuiet();
      // Not shown: none of them came, nothing was ignored.
      expect(await NudgeLog.autoQuiet(now, shown: false), isFalse);
      expect(await NudgeLog.wasQuiet(), isFalse);
      // Allowed later: they count from then on, not from before.
      expect(await NudgeLog.autoQuiet(DateTime(2026, 11, 8, 9)), isFalse);
    });
  });

  group('M8: "Herinner me" for a run without a timer', () {
    test('the reminder at the start itself stays an hour, not until '
        'midnight (no timeout before)', () async {
      await setUpAndroid();
      final at = placeDateUtc(2026, 11, 12, 15);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 9)), () async {
        expect(
            await Notifications.scheduleTimerReminder(
                title: 'Wasdroger',
                body: 'Zet hem nu aan',
                atUtc: at,
                run: 'wasdroger',
                expiresUtc: at,
                timer: false),
            isTrue);
      });
      final call = phone.pending[7]!;
      expect(android(call)['timeoutAfter'],
          Notifications.reminderMinStay.inMilliseconds);
      expect(MessagePayload.decode(call['payload'] as String?)!.untilMs,
          at.add(Notifications.reminderMinStay).millisecondsSinceEpoch);
      // Shown late (a phone that was off): gone after the hour.
      phone.deliver(7);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 16, 30)),
          () async {
        expect(await Notifications.clearExpired(), 1);
      });
    });

    test('a timer reminder keeps the run\'s start as its end', () async {
      await setUpAndroid();
      final at = placeDateUtc(2026, 11, 12, 13);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 9)), () async {
        await Notifications.scheduleTimerReminder(
            title: 'w', body: 'w', atUtc: at, run: 'wasmachine',
            expiresUtc: at.add(const Duration(hours: 3)));
      });
      expect(android(phone.pending[7]!)['timeoutAfter'],
          const Duration(hours: 3).inMilliseconds);
    });
  });

  group('M9: the app was stopped by force', () {
    test('a morning message on record that the phone no longer holds: an '
        'app start plans again, also within the hour', () async {
      await setUpAndroid();
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 12, 21)), () async {
        await Notifications.scheduleMorning(
            title: 't', body: 'b', hour: 7, minute: 30,
            day: DateTime(2026, 11, 13));
        await markPipelineRan(s);
        expect(await Notifications.plannedButGone(), isFalse);
        await replanFromApp(s);
        expect(await pipelineTriedRecently(s), isFalse,
            reason: 'all there: nothing to do within the hour');
        // A forced stop: Android takes every alarm away.
        phone.pending.clear();
        expect(await Notifications.plannedButGone(), isTrue);
        await replanFromApp(s);
        expect(await pipelineTriedRecently(s), isTrue,
            reason: 'planned again at once');
      });
      // The morning came: nothing is missing any more.
      await withClock(Clock.fixed(placeDateUtc(2026, 11, 13, 8)), () async {
        expect(await Notifications.plannedButGone(), isFalse);
      });
    });
  });

  group('M10: a message left out in the phone\'s night abroad leaves no '
      'record', () {
    // "Meld toch, op de tijd thuis": the roof in New York, the phone on
    // the test machine's clock (Europe/Amsterdam, six hours ahead).
    setUp(() {
      debugPhoneInPlaceZone = null;
      debugNightAbroadOff = false;
      // Group U: the phone on Amsterdam's clock, whatever the machine's TZ.
      debugPhoneZone = 'Europe/Amsterdam';
    });
    tearDown(() {
      debugPhoneZone = null;
      debugPhoneInPlaceZone = true;
      debugNightAbroadOff = true;
    });
    // 26 November 2026, 12:00 in New York.
    final noonNy = DateTime.utc(2026, 11, 26, 17);
    // 21:00 in New York: 03:00 on the phone.
    final nightOnPhone = DateTime.utc(2026, 11, 27, 2);

    test('"Nu goedkoop", the low-price and the start message say so',
        () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('America/New_York');
      await withClock(Clock.fixed(noonNy), () async {
        expect(phoneInPlaceZone(), isFalse);
        expect(
            await Notifications.scheduleCheapNow(
                title: 't', body: 'b', atUtc: nightOnPhone,
                expiresUtc: nightOnPhone.add(const Duration(hours: 1))),
            isFalse);
        expect(
            await Notifications.schedulePriceAlert(
                title: 't', body: 'b', atUtc: nightOnPhone,
                expiresUtc: nightOnPhone.add(const Duration(hours: 1))),
            isFalse);
        expect(
            await Notifications.scheduleStartNudge(
                title: 't', body: 'b', atUtc: nightOnPhone, run: 'wasdroger',
                expiresUtc: nightOnPhone.add(const Duration(hours: 1))),
            isFalse);
        // Sunday 19:00 and the 1st at 19:00 in New York: 01:00 on the phone.
        expect(
            await Notifications.scheduleWeekly(
                title: 't', body: 'b', atLocal: DateTime(2026, 11, 29, 19),
                expiresUtc: DateTime.utc(2026, 12, 2)),
            isFalse);
        expect(await Notifications.weeklyScheduledFor(), isNull);
        expect(
            await Notifications.scheduleMonth(
                title: 't', body: 'b', atLocal: DateTime(2026, 12, 1, 19),
                expiresUtc: DateTime.utc(2026, 12, 8)),
            isFalse);
        expect(phone.pending, isEmpty);
        // In the phone's day: planned.
        expect(
            await Notifications.scheduleCheapNow(
                title: 't', body: 'b',
                atUtc: DateTime.utc(2026, 11, 26, 19),
                expiresUtc: DateTime.utc(2026, 11, 26, 20)),
            isTrue);
      });
    });

    test('the low-price message: no "came today" for one that never comes',
        () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('America/New_York');
      final before = (priceFilesUrl, priceAlertEnabled);
      priceFilesUrl = 'https://cdn.example';
      priceAlertEnabled = true;
      addTearDown(() {
        priceFilesUrl = before.$1;
        priceAlertEnabled = before.$2;
      });
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          hasPanels: false,
          dynamicContract: true,
          priceAlert: true)
        ..morningNotification = true;
      // The exchange under 0 from 21:00 to 22:00 home time only.
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: placeDateUtc(2026, 11, 26, h),
              endUtc: placeDateUtc(2026, 11, 26, h + 1),
              mean: h == 21 ? -5 : 90,
              rank: PriceRank.normal),
      ];
      await withClock(Clock.fixed(noonNy), () async {
        await schedulePriceAlert(s, placeTime(noonNy), null, [hours, []]);
      });
      expect(phone.pending, isEmpty);
      expect(await SharedPreferencesAsync().getString(priceAlertKey), isNull);
    });
  });

  group('DST days in many zones: the morning and evening message', () {
    // The days the clock changes in 2026, found from the zone data itself:
    // Europe (02:00/03:00), Sydney (south), Lord Howe (half an hour),
    // Santiago and Havana (at midnight), New York.
    const zones = [
      'Europe/Amsterdam',
      'Australia/Sydney',
      'Australia/Lord_Howe',
      'America/Santiago',
      'America/Havana',
      'America/New_York',
    ];
    List<DateTime> changeDays(String zone) {
      final loc = tz.getLocation(zone);
      final out = <DateTime>[];
      var prev = tz.TZDateTime(loc, 2026, 1, 1).timeZoneOffset;
      for (var d = 1; d <= 366; d++) {
        final t = tz.TZDateTime(loc, 2026, 1, d, 23, 59);
        if (t.timeZoneOffset != prev) {
          out.add(DateTime(t.year, t.month, t.day));
          prev = t.timeZoneOffset;
        }
      }
      return out;
    }

    for (final zone in zones) {
      test(zone, () async {
        await setUpAndroid();
        await Notifications.useTimeZone(zone);
        final days = changeDays(zone);
        // Cuba stays on summer time from 1 November 2026 (tz 2026f,
        // applyTzFixes; test/eigen_tz_cuba_2026f_test.dart): one there.
        expect(days, isNotEmpty, reason: 'a clock change in 2026');
        for (final day in days) {
          final before = DateTime(day.year, day.month, day.day - 1);
          // Planned the afternoon before.
          await withClock(
              Clock.fixed(placeDateUtc(before.year, before.month, before.day,
                  15)), () async {
            phone.pending.clear();
            expect(
                await Notifications.scheduleMorning(
                    title: 't', body: 'b', hour: 7, minute: 30, day: day),
                isTrue);
            expect(
                await Notifications.scheduleEvening(
                    title: 't', body: 'b', hour: 21, minute: 0,
                    day: before),
                isTrue);
          });
          String iso(DateTime d) => isoDay(d);
          expect(phone.at(1), '${iso(day)}T07:30:00',
              reason: '$zone ${iso(day)}: at 07:30 on the roof\'s clock');
          expect(phone.at(2), '${iso(before)}T21:00:00');
          // The evening message goes at the roof's midnight, whatever the
          // length of that night.
          final evening = MessagePayload.decode(
              phone.pending[2]!['payload'] as String?)!;
          final midnight = placeDateUtc(day.year, day.month, day.day);
          expect(evening.untilMs, midnight.millisecondsSinceEpoch,
              reason: '$zone: gone at midnight');
          expect(android(phone.pending[2]!)['timeoutAfter'],
              midnight
                  .difference(placeDateUtc(
                      before.year, before.month, before.day, 21))
                  .inMilliseconds);
          final morning = MessagePayload.decode(
              phone.pending[1]!['payload'] as String?)!;
          expect(morning.day, iso(day));
          expect(
              morning.untilMs,
              placeDateUtc(day.year, day.month, day.day + 1)
                  .millisecondsSinceEpoch,
              reason: '$zone: the morning message without an end of its '
                  'own goes at the next midnight');
        }
      });
    }
  });
}
