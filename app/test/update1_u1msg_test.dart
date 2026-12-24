// Update 1, agent u1msg: the message policy (logica-audit-30, C3, C4, C8,
// C9, C10, C26, C52 and the lows of dimensions 10-12).
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

late FakeNotificationStore phone;

Future<void> setUpPhone() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone = FakeNotificationStore()..install();
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

Settings settings() => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': 'every',
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<List<WeatherStep>> forecast(Settings s, DateTime day,
        {List<double>? clouds}) =>
    FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);

Future<void> run(Settings s, DateTime now, {List<double>? clouds}) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await forecast(s, now, clouds: clouds));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
    });

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('C3 a shown message stays', () {
    test('the morning message in the shade survives a later run', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(phone.pending.containsKey(1), isTrue);
      phone.deliver(1);
      // 09:00, the message switched off (nothing for tomorrow): before,
      // cancel(1) took today's shown message away too.
      await run(s..morningNotification = false, DateTime(2027, 6, 15, 9, 0));
      expect(phone.active.containsKey(1), isTrue);
      expect(phone.pending.containsKey(1), isFalse);
    });

    test('withdraw takes only what waits; cancel takes all', () async {
      await setUpPhone();
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 12)), () async {
        await Notifications.scheduleEvening(
            title: 't', body: 'b', hour: 21, minute: 0,
            day: DateTime(2027, 6, 14));
        phone.deliver(2);
        await Notifications.withdrawEvening();
        expect(phone.active.containsKey(2), isTrue);
        await Notifications.scheduleCheapNow(
            title: 't', body: 'b', atUtc: DateTime.utc(2027, 6, 14, 13));
        phone.deliver(4);
        expect(await Notifications.withdrawCheapNow(), isFalse);
        expect(phone.active.containsKey(4), isTrue);
        await Notifications.cancelEvening();
        expect(phone.active.containsKey(2), isFalse);
      });
    });
  });

  group('C4 "Liever geen meldingen" stops the hidden ones', () {
    Settings noPanels() => Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'noPanels': true,
          'morningNotification': true,
          'cheapNow': true,
        });

    test('without panels "Nu goedkoop" rides on the messages', () {
      final s = noPanels()..cheapNowNotification = true;
      expect(s.hasPanels, isFalse);
      expect(cheapNowOn(s), isTrue);
      s.messagesOff();
      expect(s.cheapNowNotification, isTrue);
      expect(cheapNowOn(s), isFalse);
      expect(messagesOn(s), isFalse);
    });

    test('with panels it has its own switch', () {
      final s = settings()..cheapNowNotification = true;
      s.messagesOff();
      expect(cheapNowOn(s), isTrue);
      expect(messagesOn(s), isTrue);
    });
  });

  group('C8 "Nu goedkoop" once a day', () {
    test('came today: a later run leaves it (also a late one waiting)',
        () async {
      await setUpPhone();
      final s = settings()..cheapNowNotification = true;
      final now = DateTime(2027, 6, 15, 12, 5);
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 9, 0)), () async {
        await Notifications.scheduleCheapNow(
            title: 't', body: 'b', atUtc: DateTime.utc(2027, 6, 15, 10, 0));
      });
      await SharedPreferencesAsync().setString(
          cheapNowAtKey, '2027-06-15|2027-06-15T10:00:00.000Z');
      expect(await withClock(Clock.fixed(placeToUtc(now)),
          () => cameOn(cheapNowAtKey, DateTime(2027, 6, 15))), isTrue);
      await run(s, now);
      expect(phone.pending.containsKey(4), isTrue);
      expect(await SharedPreferencesAsync().getString(cheapNowAtKey),
          '2027-06-15|2027-06-15T10:00:00.000Z');
    });

    test('a waiting one taken away takes its record with it', () async {
      await setUpPhone();
      final s = settings()..cheapNowNotification = false;
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7, 0)), () async {
        await Notifications.scheduleCheapNow(
            title: 't', body: 'b', atUtc: DateTime.utc(2027, 6, 15, 11, 0));
      });
      await SharedPreferencesAsync().setString(
          cheapNowAtKey, '2027-06-15|2027-06-15T11:00:00.000Z');
      await run(s, DateTime(2027, 6, 15, 9, 0));
      expect(phone.pending.containsKey(4), isFalse);
      expect(await SharedPreferencesAsync().getString(cheapNowAtKey), isNull);
    });
  });

  group('C9 "Op het moment zelf"', () {
    Settings moment(int hour) => settings()
      ..startNudge = true
      ..notifyWhen = NotifyWhen.moment
      ..notifyHour = hour
      ..notifyMinute = 0;

    test('never the start message and the morning message on one day',
        () async {
      for (final hour in [7, 10, 12, 14]) {
        await setUpPhone();
        await run(moment(hour), DateTime(2027, 6, 15, 5, 15));
        expect(phone.pending.containsKey(1) && phone.pending.containsKey(6),
            isFalse,
            reason: 'morning time $hour:00');
      }
    });

    test('after the start message came, no morning message that day',
        () async {
      await setUpPhone();
      final s = moment(12);
      await SharedPreferencesAsync().setString(
          startNudgeAtKey, '2027-06-15|2027-06-15T07:30:00.000Z');
      await NudgeLog.mark(DateTime(2027, 6, 15), nudged: true);
      await run(s, DateTime(2027, 6, 15, 10, 0));
      expect(phone.pending.containsKey(1), isFalse);
      expect(phone.pending.containsKey(6), isFalse);
    });

    test('set ahead: start messages, also for the next day', () async {
      final s = moment(7);
      final now = DateTime(2027, 6, 14, 20, 0);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final byDay = groupByLocalDay(await forecast(s, now));
        final week =
            buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
        final out = aheadMessages(s, byDay, week,
            now: now,
            firstDay: DateTime(2027, 6, 15),
            fetchedUtc: placeToUtc(now),
            lockAtUtc: null,
            nudgedBefore: const {},
            nudgedDays: {'2027-06-15'});
        expect(out.first.day, DateTime(2027, 6, 15));
        expect(out.first.atUtc, isNotNull);
        expect(out.first.runs.single.timer, isFalse);
        expect(out.where((m) => m.atUtc != null), isNotEmpty);
      });
    });

    test('a start set ahead that came counts for the day', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final msg = AheadMessage(
          day: DateTime(2027, 6, 15),
          title: 't',
          body: 'b',
          atUtc: DateTime.utc(2027, 6, 15, 8));
      await keepStartsAhead([msg],
          today: DateTime(2027, 6, 14), firstDay: DateTime(2027, 6, 15));
      final stored = jsonDecode(
          (await SharedPreferencesAsync().getString(startAheadKey))!) as Map;
      expect(stored.keys, ['2027-06-15']);
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 9)), () async {
        expect(await cameAheadOn(DateTime(2027, 6, 15)), isTrue);
      });
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
        expect(await cameAheadOn(DateTime(2027, 6, 15)), isFalse);
      });
    });
  });

  group('C10 the evening run comes before the evening message', () {
    test('evening at 18:00: every jitter roll lands before it', () {
      for (var j = 0; j <= 29; j++) {
        final r = nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30,
            eveningJitter: j, eveningHour: 18, eveningMinute: 0);
        expect(r.evening.isBefore(DateTime(2027, 6, 15, 17, 46)), isTrue,
            reason: 'jitter $j: ${r.evening}');
        expect(r.evening.isBefore(DateTime(2027, 6, 15, 15)), isFalse);
      }
    });

    test('evening at 16:00: not before 15:00 (tomorrow\'s prices)', () {
      for (final j in [0, 15, 29]) {
        final r = nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30,
            eveningJitter: j, eveningHour: 16, eveningMinute: 0);
        expect(r.evening.isBefore(DateTime(2027, 6, 15, 15)), isFalse);
        expect(r.evening.isBefore(DateTime(2027, 6, 15, 15, 46)), isTrue);
      }
    });

    test('evening at 21:00 or none: as before', () {
      expect(
          nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30,
                  eveningJitter: 10, eveningHour: 21)
              .evening,
          DateTime(2027, 6, 15, 17, 55));
      expect(
          nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30, eveningJitter: 10)
              .evening,
          DateTime(2027, 6, 15, 17, 55));
    });
  });

  group('C26 the reminder from the app takes the roof\'s day', () {
    test('Sydney roof, notifications still on Amsterdam', () async {
      await setUpPhone();
      usePlaceZone('Australia/Sydney');
      // 08:00 Sydney on 21 Nov is 22:00 in Amsterdam on 20 Nov.
      final at = DateTime.utc(2026, 11, 20, 21, 0);
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 20, 19, 0)),
          () async {
        expect(
            await Notifications.scheduleTimerReminder(
                title: 't', body: 'b', atUtc: at, run: 'wasmachine'),
            isTrue);
      });
      final p = MessagePayload.decode(phone.pending[7]!['payload'] as String?);
      expect(p!.day, '2026-11-21');
      await Notifications.useTimeZone('Europe/Amsterdam');
    });
  });

  group('C52 the price evening and the morning about the same night', () {
    test('a morning moved past the evening time covers the night', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      FakeNotificationStore().install();
      final day = DateTime(2027, 6, 15);
      expect(await priceMorningCovers(day, 18, 0), isFalse);
      expect(await priceMorningCovers(day, 18, 0, morningDay: day), isTrue);
      // Only the evening's own record: not a morning.
      await NudgeLog.plannedAt(day, DateTime(2027, 6, 15, 18, 0));
      expect(await priceMorningCovers(day, 18, 0), isFalse);
      // Update 2 (u2msg, D6): a record alone (the evening's own at an
      // earlier evening time) is never a morning; a pending morning is
      // (update2_u2msg_test.dart).
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await NudgeLog.plannedAt(day, DateTime(2027, 6, 15, 19, 0));
      expect(await priceMorningCovers(day, 18, 0), isFalse);
    });
  });

  group('one list for every message', () {
    test('cancelAllMessages also takes ids 4, 6 and 7', () async {
      await setUpPhone();
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 6)), () async {
        await Notifications.scheduleCheapNow(
            title: 't', body: 'b', atUtc: DateTime.utc(2027, 6, 15, 11));
        await Notifications.scheduleStartNudge(
            title: 't',
            body: 'b',
            atUtc: DateTime.utc(2027, 6, 15, 12),
            run: 'wasmachine');
        await Notifications.scheduleTimerReminder(
            title: 't',
            body: 'b',
            atUtc: DateTime.utc(2027, 6, 15, 13),
            run: 'wasmachine');
        phone.deliver(6);
        await Notifications.cancelAllMessages();
      });
      expect(phone.pending.keys.where((id) => id < 10), isEmpty);
      expect(phone.active, isEmpty);
    });
  });
}
