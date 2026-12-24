// Time and days worldwide (internal notes): the
// roof's clock in odd zones (UTC+14, +5:45, +12:45, half-hour summer time
// on Lord Howe, summer time that starts at midnight, Ramadan in Morocco),
// every clock change of 2026–2028, and a phone in another zone than the
// roof. The suite runs in Amsterdam, UTC and Auckland, so a phone zone
// with its own clock changes is part of every run.
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:timezone/timezone.dart' as tz;

const zones = [
  'Pacific/Kiritimati',
  'Pacific/Apia',
  'Pacific/Chatham',
  'Asia/Kathmandu',
  'Australia/Adelaide',
  'Australia/Lord_Howe',
  'Asia/Kolkata',
  'America/St_Johns',
  'America/Santiago',
  'America/Sao_Paulo',
  'Africa/Casablanca',
  'Asia/Tehran',
  'Europe/Dublin',
  'America/Phoenix',
  'Pacific/Honolulu',
  'America/Anchorage',
  'Europe/Amsterdam',
  'UTC',
  'Asia/Tokyo',
  'Pacific/Auckland',
  'America/Havana',
  'Asia/Beirut',
];

bool sameFields(DateTime a, DateTime b) =>
    a.year == b.year &&
    a.month == b.month &&
    a.day == b.day &&
    a.hour == b.hour &&
    a.minute == b.minute;

void main() {
  setUpAll(ensureTzLoaded);
  tearDown(() => usePlaceZone(null));

  test('every day 2026–2028 starts at its midnight (or just after a skipped '
      'one) and lasts 23–25 hours, Lord Howe 23.5–24.5', () {
    for (final z in zones) {
      usePlaceZone(z);
      for (var d = 0; d < 3 * 366; d++) {
        final date = DateTime.utc(2026, 1, 1 + d);
        // update7 (tz): placeDateUtc, not placeToUtc(DateTime(...)): on a
        // phone that skips midnight (TZ=Atlantic/Azores) that DateTime is
        // 01:00.
        final start = placeDateUtc(date.year, date.month, date.day);
        final next = placeDateUtc(date.year, date.month, date.day + 1);
        final back = placeFields(start);
        expect(isoDay(back), isoDay(date), reason: '$z $date');
        // Santiago, Havana and Beirut skip midnight itself: 01:00.
        expect(back.hour, lessThanOrEqualTo(1), reason: '$z $date');
        final h = next.difference(start).inMinutes / 60;
        expect(h, inInclusiveRange(23, 25), reason: '$z $date');
        if (z == 'Australia/Lord_Howe' && h != 24) {
          expect(h == 23.5 || h == 24.5, isTrue, reason: '$z $date $h');
        }
        // Noon is always noon.
        final noon = placeToUtc(DateTime(date.year, date.month, date.day, 12));
        expect(clockAt(noon), '12:00', reason: '$z $date');
      }
    }
  });

  test('a clock time is the roof\'s, whatever the phone\'s own clock skips',
      () {
    // A wall time from placeTime is a phone-local DateTime: on the night the
    // phone's summer time starts, 02:30 does not exist there and would read
    // 03:30. The shown times read the roof's fields directly.
    for (final z in zones) {
      usePlaceZone(z);
      final loc = tz.getLocation(z);
      for (var u = DateTime.utc(2026, 1, 1);
          u.isBefore(DateTime.utc(2028, 1, 1));
          u = u.add(const Duration(minutes: 30))) {
        final t = tz.TZDateTime.from(u, loc);
        expect(clockAt(u), hhmm(t), reason: '$z $u');
        expect(sameFields(placeFields(u), t), isTrue, reason: '$z $u');
      }
    }
  });

  test('half hours are half hours on the roof\'s clock, also at UTC+5:45 and '
      '+12:45 and on clock-change days', () {
    for (final z in [
      'Asia/Kathmandu',
      'Pacific/Chatham',
      'Australia/Lord_Howe',
      'America/St_Johns',
      'Australia/Adelaide',
    ]) {
      usePlaceZone(z);
      for (var u = DateTime.utc(2026, 3, 1);
          u.isBefore(DateTime.utc(2026, 11, 15));
          u = u.add(const Duration(minutes: 7))) {
        for (final up in [true, false]) {
          final r = roundToHalfHour(u, up: up);
          expect(placeFields(r).minute % 30, 0, reason: '$z $u');
          expect(up ? !r.isBefore(u) : !r.isAfter(u), isTrue,
              reason: '$z $u');
          expect(r.difference(u).abs(), lessThan(const Duration(minutes: 31)),
              reason: '$z $u');
        }
      }
    }
  });

  group('an hour that comes twice is its first time, as Android and iOS '
      'read a planned message', () {
    // ZonedDateTime.of (Android) takes the earlier offset; the timezone
    // package alone took the second time east of UTC.
    for (final (z, wall, firstUtc) in [
      ('Europe/Amsterdam', DateTime(2026, 10, 25, 2, 30),
          DateTime.utc(2026, 10, 25, 0, 30)),
      ('Europe/Dublin', DateTime(2026, 10, 25, 1, 30),
          DateTime.utc(2026, 10, 25, 0, 30)),
      ('Australia/Lord_Howe', DateTime(2026, 4, 5, 1, 45),
          DateTime.utc(2026, 4, 4, 14, 45)),
      ('Pacific/Chatham', DateTime(2026, 4, 5, 3, 0),
          DateTime.utc(2026, 4, 4, 13, 15)),
      ('Africa/Casablanca', DateTime(2026, 2, 15, 2, 30),
          DateTime.utc(2026, 2, 15, 1, 30)),
      ('Asia/Beirut', DateTime(2026, 10, 24, 23, 15),
          DateTime.utc(2026, 10, 24, 20, 15)),
      ('America/Santiago', DateTime(2026, 4, 4, 23, 15),
          DateTime.utc(2026, 4, 5, 2, 15)),
      ('America/St_Johns', DateTime(2026, 11, 1, 1, 15),
          DateTime.utc(2026, 11, 1, 3, 45)),
      ('America/Havana', DateTime(2026, 11, 1, 0, 0),
          DateTime.utc(2026, 11, 1, 4, 0)),
    ]) {
      test(z, () {
        usePlaceZone(z);
        expect(placeToUtc(wall), firstUtc);
        final loc = tz.getLocation(z);
        expect(
            placeMoment(loc, wall.year, wall.month, wall.day, wall.hour,
                    wall.minute)
                .toUtc(),
            firstUtc);
        expect(clockAt(firstUtc), hhmm(wall));
      });
    }
  });

  test('a skipped clock time is read as just after the jump', () {
    usePlaceZone('Europe/Amsterdam');
    expect(placeDateUtc(2026, 3, 29, 2, 30),
        DateTime.utc(2026, 3, 29, 1, 30)); // 03:30 summer time
    usePlaceZone('Australia/Lord_Howe');
    expect(clockAt(placeDateUtc(2026, 10, 4, 2, 15)), '02:45');
  });

  test('day + 1 at the end of a month, and leap day 2028', () {
    final loc = tz.getLocation('Pacific/Kiritimati');
    expect(placeMoment(loc, 2026, 1, 32, 7, 30).toUtc(),
        DateTime.utc(2026, 1, 31, 17, 30)); // 1 February 07:30 at UTC+14
    expect(placeMoment(loc, 2028, 2, 30).day, 1);
    expect(placeMoment(loc, 2028, 2, 29).day, 29);
    expect(placeMoment(loc, 2026, 12, 32).year, 2027);
  });

  test('days between dates count calendar days, also across the phone\'s '
      'summer time start', () {
    // As local DateTimes, 1 March → 1 April is 31 days minus an hour in
    // Amsterdam (inDays 30); in Auckland that happens in September.
    expect(daysBetween(DateTime(2026, 3, 1), DateTime(2026, 4, 1)), 31);
    expect(daysBetween(DateTime(2026, 9, 1), DateTime(2026, 10, 1)), 30);
    expect(daysBetween(DateTime(2026, 12, 31, 23), DateTime(2027, 1, 1)), 1);
    expect(daysBetween(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2);
  });

  test('the App Store trial: exactly 21 × 24 hours from Apple\'s date, '
      'across a clock change', () {
    final start = DateTime.utc(2026, 3, 20, 10);
    final a = Access(
        trialStartUtc: start, purchased: false, appleTrial: true);
    for (final z in ['Europe/Amsterdam', 'Australia/Lord_Howe', 'UTC']) {
      usePlaceZone(z);
      expect(a.trialEndUtc, DateTime.utc(2026, 4, 10, 10));
      expect(a.trialDaysLeft(start), 21);
      expect(a.trialDaysLeft(DateTime.utc(2026, 4, 10, 9, 59)), 1);
      expect(a.trialDaysLeft(DateTime.utc(2026, 4, 10, 10)), 0);
      expect(a.unlocked(DateTime.utc(2026, 4, 10, 10)), isFalse);
    }
  });

  test('the Android trial ends 21 × 24 hours after its start, on the far '
      'side of the date line too', () {
    // Before 28 November 2026 this pinned the usable-day extension (a
    // grey trial waited for 14 usable days, to the roof's midnight). The
    // trial is 21 calendar days now (internal notes).
    // Started 23:30 UTC = 13:30 the next day at UTC+14.
    final start = DateTime.utc(2026, 11, 1, 23, 30);
    usePlaceZone('Pacific/Kiritimati');
    final grey = Access(
        trialStartUtc: start, purchased: false, usableSince: '2026-11-02');
    expect(grey.trialEndUtc, start.add(const Duration(days: 21)));
    expect(grey.trialDaysLeft(start), 21);
    expect(grey.unlocked(DateTime.utc(2026, 11, 22, 23, 29)), isTrue);
    expect(grey.unlocked(DateTime.utc(2026, 11, 22, 23, 30)), isFalse);
  });

  group('a message on a clock-change night: the moment Android is given is '
      'the moment the app records', () {
    final calls = <MethodCall>[];
    setUp(() async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      TestWidgetsFlutterBinding.ensureInitialized();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async {
        calls.add(call);
        if (call.method == 'pendingNotificationRequests') return [];
        return call.method == 'initialize' ? true : null;
      });
    });

    Map sent() =>
        calls.lastWhere((c) => c.method == 'zonedSchedule').arguments as Map;

    test('an evening message at 23:15 in Santiago, the night 23:00–24:00 '
        'comes twice', () async {
      await Notifications.useTimeZone('America/Santiago');
      // The phone is in Santiago too (P028-1 leaves out a message in the
      // night of a phone abroad; the test machine runs on Amsterdam).
      debugPhoneInPlaceZone = true;
      addTearDown(() => debugPhoneInPlaceZone = null);
      await withClock(Clock.fixed(DateTime.utc(2026, 4, 4, 15)), () async {
        await Notifications.scheduleEvening(
            title: 't', body: 'b', hour: 23, minute: 15);
      });
      final args = sent();
      // Android reads these fields with ZonedDateTime.of: the first 23:15.
      expect(args['scheduledDateTime'], '2026-04-04T23:15:00');
      expect(args['timeZoneName'], 'America/Santiago');
      expect(await SharedPreferencesAsync().getString('evening_at_v1'),
          DateTime.utc(2026, 4, 5, 2, 15).toIso8601String());
    });

    test('a morning message at 02:30 in Amsterdam on 25 October', () async {
      await Notifications.useTimeZone('Europe/Amsterdam');
      await withClock(Clock.fixed(DateTime.utc(2026, 10, 24, 12)), () async {
        await Notifications.scheduleMorning(
            title: 't', body: 'b', hour: 2, minute: 30);
      });
      expect(sent()['scheduledDateTime'], '2026-10-25T02:30:00');
      expect(await SharedPreferencesAsync().getString('morning_at_v1'),
          DateTime.utc(2026, 10, 25, 0, 30).toIso8601String());
    });

    test('the morning after the last day of the month, at UTC+14', () async {
      await Notifications.useTimeZone('Pacific/Kiritimati');
      // 31 January 20:00 there.
      await withClock(Clock.fixed(DateTime.utc(2026, 1, 31, 6)), () async {
        await Notifications.scheduleMorning(
            title: 't', body: 'b', hour: 7, minute: 30);
      });
      expect(sent()['scheduledDateTime'], '2026-02-01T07:30:00');
    });
  });

  group('a grey day leaves the widget at sunset, not at a fixed 17:00', () {
    String end(String zone, DateTime day, double lat, double lon) {
      usePlaceZone(zone);
      return clockAt(greyDayEndUtc(day, lat, lon));
    }

    test('Amsterdam in December: about 16:30', () {
      final t = end('Europe/Amsterdam', DateTime(2026, 12, 21), 52.37, 4.9);
      expect(t.compareTo('16:00') > 0 && t.compareTo('16:45') < 0, isTrue,
          reason: t);
    });

    test('a long summer evening: at the latest 21:00 (Oslo, Madrid)', () {
      expect(end('Europe/Oslo', DateTime(2027, 6, 21), 59.91, 10.75),
          '21:00');
      expect(end('Europe/Madrid', DateTime(2027, 6, 21), 40.42, -3.7),
          '21:00');
    });

    test('polar night (Tromsø): 17:00 as before', () {
      expect(end('Europe/Oslo', DateTime(2026, 12, 21), 69.65, 18.96),
          '17:00');
    });

    test('a clock far ahead of the sun (Kashgar on Beijing time)', () {
      final t = end('Asia/Shanghai', DateTime(2026, 11, 7), 39.47, 75.99);
      expect(t.compareTo('19:00') > 0 && t.compareTo('20:30') < 0, isTrue,
          reason: t);
    });
  });
}
