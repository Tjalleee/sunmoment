// Finding P028-1 (honderd perspectieven, 2026-11): with "Meld toch, op de
// tijd thuis" the messages keep the home clock. A message that would come
// between 22:00 and 07:00 on the phone's own clock is left out: no 03:00
// evening message for a phone in Amsterdam with the roof in New York.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/meld_toch_nacht_test.dart

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';

void main() {
  // A phone abroad: the machine's own clock decides (flutter_test_config
  // puts the phone in the town's zone).
  setUp(() => debugPhoneInPlaceZone = null);
  tearDown(() => debugPhoneInPlaceZone = true);
  // Group U: the phone on Amsterdam's clock, whatever the machine's TZ
  // (the release check runs in UTC; Auckland and Los Angeles failed).
  setUp(() => debugPhoneZone = 'Europe/Amsterdam');
  tearDown(() => debugPhoneZone = null);
  // The phone's clock is Europe/Amsterdam (TZ in the test command); the
  // roof is in New York, six hours behind in November.
  final calls = <MethodCall>[];
  setUp(() async {
    debugNightAbroadOff = false;
    addTearDown(() => debugNightAbroadOff = true);
    SharedPreferences.setMockInitialValues({});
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
      if (call.method == 'pendingNotificationRequests') return [];
      if (call.method == 'getActiveNotifications') return [];
      return call.method == 'initialize' ? true : null;
    });
    await Notifications.useTimeZone('America/New_York');
  });
  tearDown(() => usePlaceZone(null));

  bool scheduled() => calls.any((c) => c.method == 'zonedSchedule');

  // 26 November 2026, 12:00 in New York (18:00 on the phone).
  final noonNy = DateTime.utc(2026, 11, 26, 17);

  test('the phone is in another zone', () {
    withClock(Clock.fixed(noonNy), () {
      expect(phoneInPlaceZone(), isFalse);
      // 07:30 in New York is 13:30 on the phone: day.
      expect(phoneNightAbroad(DateTime.utc(2026, 11, 27, 12, 30)), isFalse);
      // 21:00 in New York is 03:00 on the phone: night.
      expect(phoneNightAbroad(DateTime.utc(2026, 11, 27, 2)), isTrue);
    });
  });

  test('the evening message at 21:00 home time is left out', () async {
    await withClock(Clock.fixed(noonNy), () async {
      await Notifications.scheduleEvening(
          title: 't', body: 'b', hour: 21, minute: 0);
      expect(scheduled(), isFalse);
    });
  });

  test('the morning message at 07:30 home time still comes', () async {
    await withClock(Clock.fixed(noonNy), () async {
      final ok = await Notifications.scheduleMorning(
          title: 't',
          body: 'b',
          hour: 7,
          minute: 30,
          day: DateTime(2026, 11, 27));
      expect(ok, isTrue);
      expect(scheduled(), isTrue);
    });
  });

  // Fixer 23: a message set ahead that is left out for the phone's night
  // is not in the set kept as came ([AheadLog]), and leaves its id free.
  test('a message set ahead in the phone\'s night is not recorded',
      () async {
    await withClock(Clock.fixed(noonNy), () async {
      final set = await scheduleAheadMessages([
        // 21:00 in New York on the 27th: 03:00 on the phone.
        AheadMessage(
            day: DateTime(2026, 11, 28),
            title: 'avond',
            body: 'b',
            atUtc: DateTime.utc(2026, 11, 28, 2),
            evening: true),
        // 07:30 in New York on the 28th: 13:30 on the phone.
        AheadMessage(day: DateTime(2026, 11, 28), title: 'ochtend', body: 'b'),
      ], hour: 7, minute: 30);
      expect([for (final m in set) m.title], ['ochtend']);
      final ids = [
        for (final c in calls)
          if (c.method == 'zonedSchedule') (c.arguments as Map)['id']
      ];
      expect(ids, [aheadFirstId]);
    });
  });

  test('in the town\'s own zone nothing changes', () {
    // The suite may run in UTC: say outright the phone is in the town.
    debugPhoneInPlaceZone = true;
    usePlaceZone('Europe/Amsterdam');
    withClock(Clock.fixed(noonNy), () {
      expect(phoneNightAbroad(DateTime.utc(2026, 11, 27, 2)), isFalse);
    });
  });
}
