// Review 6, R6-A, §1.5 (iOS): delivered messages whose time is over are
// taken out of the notification centre (iOS has no timeoutAfter), the
// messages set ahead and the evening message carry their end, and coming
// back to the app clears them also when nothing is planned again (§1.4).
// iOS only in this file: the plugin is initialised once per test file.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

late FakeNotificationStore phone;

Future<void> setUpPhone() async {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  IOSFlutterLocalNotificationsPlugin.registerWith();
  phone = FakeNotificationStore()..install();
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

Future<T> at<T>(DateTime wall, Future<T> Function() body) =>
    withClock(Clock.fixed(placeToUtc(wall)), body);

Map<String, dynamic> payloadOf(Map<Object?, Object?> m) =>
    jsonDecode(m['payload'] as String) as Map<String, dynamic>;

int ms(DateTime wall) => placeToUtc(wall).millisecondsSinceEpoch;

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the morning message: gone once its sunny window is over', () async {
    await setUpPhone();
    await at(DateTime(2027, 6, 15, 6), () => Notifications.scheduleMorning(
        title: 'Zonnig', body: 'Wasmachine: Zet de timer op 2 uur.',
        hour: 7, minute: 30, day: DateTime(2027, 6, 15),
        expiresUtc: placeToUtc(DateTime(2027, 6, 15, 15))));
    expect(payloadOf(phone.pending[1]!)['u'], ms(DateTime(2027, 6, 15, 15)));
    phone.deliver(1);
    // Still right at noon.
    expect(await at(DateTime(2027, 6, 15, 12), Notifications.clearExpired), 0);
    expect(phone.active.containsKey(1), isTrue);
    // In the evening it would still say "zet de timer": taken away.
    expect(await at(DateTime(2027, 6, 15, 19), Notifications.clearExpired), 1);
    expect(phone.active, isEmpty);
  });

  test('without an end of its own: over at the town\'s midnight', () async {
    await setUpPhone();
    await at(DateTime(2027, 6, 15, 6), () => Notifications.scheduleMorning(
        title: 't', body: 'b', hour: 7, minute: 30,
        day: DateTime(2027, 6, 15)));
    expect(payloadOf(phone.pending[1]!)['u'], ms(DateTime(2027, 6, 16)));
  });

  test('the evening message: over at midnight', () async {
    await setUpPhone();
    await at(DateTime(2027, 6, 15, 18), () => Notifications.scheduleEvening(
        title: 't', body: 'b', hour: 21, day: DateTime(2027, 6, 15)));
    expect(payloadOf(phone.pending[2]!)['u'], ms(DateTime(2027, 6, 16)));
    phone.deliver(2);
    expect(await at(DateTime(2027, 6, 15, 23), Notifications.clearExpired), 0);
    expect(await at(DateTime(2027, 6, 16, 6), Notifications.clearExpired), 1);
  });

  test('the messages set ahead carry their end', () async {
    await setUpPhone();
    await at(DateTime(2027, 6, 15, 18), () => scheduleAheadMessages([
          AheadMessage(
              day: DateTime(2027, 6, 17), title: 'a', body: 'b',
              expiresUtc: placeToUtc(DateTime(2027, 6, 17, 14, 30))),
          // No times in it: over at midnight.
          AheadMessage(day: DateTime(2027, 6, 18), title: 'c', body: 'd'),
        ], hour: 7, minute: 30));
    expect(payloadOf(phone.pending[aheadFirstId]!)['u'],
        ms(DateTime(2027, 6, 17, 14, 30)));
    expect(payloadOf(phone.pending[aheadFirstId + 1]!)['u'],
        ms(DateTime(2027, 6, 19)));
    phone.deliver(aheadFirstId);
    expect(await at(DateTime(2027, 6, 17, 20), Notifications.clearExpired), 1);
    expect(phone.pending.keys, [aheadFirstId + 1]);
  });

  test('a message of an older version (no end): gone the day after',
      () async {
    await setUpPhone();
    phone.active[1] = {
      'id': 1,
      'payload': const MessagePayload(
              kind: MessagePayload.morning, day: '2027-06-15')
          .encode(),
    };
    expect(await at(DateTime(2027, 6, 15, 22), Notifications.clearExpired), 0);
    expect(await at(DateTime(2027, 6, 16, 6), Notifications.clearExpired), 1);
  });

  test('one that waits under the same id is never lost', () async {
    await setUpPhone();
    Future<void> morning(DateTime day) => Notifications.scheduleMorning(
        title: 't', body: 'b', hour: 7, minute: 30, day: day,
        expiresUtc: placeToUtc(DateTime(day.year, day.month, day.day, 15)));
    await at(DateTime(2027, 6, 15, 6), () => morning(DateTime(2027, 6, 15)));
    phone.deliver(1);
    // The evening run planned tomorrow's under the same id.
    await at(DateTime(2027, 6, 15, 18), () => morning(DateTime(2027, 6, 16)));
    // Back in the app, nothing planned again: both stay.
    expect(await at(DateTime(2027, 6, 15, 19), Notifications.clearExpired), 0);
    expect(phone.pending.containsKey(1), isTrue);
    // A run that plans right after may take it (and sets it again).
    expect(
        await at(DateTime(2027, 6, 15, 19),
            () => Notifications.clearExpired(replanFollows: true)),
        1);
    expect(phone.active, isEmpty);

    // But never one that still comes today (yesterday's is still shown).
    await setUpPhone();
    await at(DateTime(2027, 6, 14, 6), () => morning(DateTime(2027, 6, 14)));
    phone.deliver(1);
    await at(DateTime(2027, 6, 14, 18), () => morning(DateTime(2027, 6, 15)));
    expect(
        await at(DateTime(2027, 6, 15, 6),
            () => Notifications.clearExpired(replanFollows: true)),
        0);
    expect(phone.pending.containsKey(1), isTrue);
  });

  test('back in the app: cleared, also when nothing is planned again',
      () async {
    await setUpPhone();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await at(DateTime(2027, 6, 15, 6), () => Notifications.scheduleMorning(
        title: 't', body: 'b', hour: 7, minute: 30,
        day: DateTime(2027, 6, 15),
        expiresUtc: placeToUtc(DateTime(2027, 6, 15, 15))));
    phone.deliver(1);
    await at(DateTime(2027, 6, 15, 19), () async {
      await markPipelineRan(s);
      expect(await pipelineRanRecently(s), isTrue);
      final before = phone.count('zonedSchedule', 1);
      await replanFromApp(s);
      expect(phone.active, isEmpty);
      expect(phone.count('zonedSchedule', 1), before);
    });
    // No setup yet: nothing, and no error.
    await replanFromApp(null);
  });

  test('a run from the app that did not get through holds back the next '
      'one for ten minutes', () async {
    await setUpPhone();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await at(DateTime(2027, 6, 15, 19), () async {
      expect(await pipelineTriedRecently(s), isFalse);
      await markPipelineTried(s);
      expect(await pipelineTriedRecently(s), isTrue);
      expect(await pipelineRanRecently(s), isFalse);
      // Other settings: a new run.
      expect(
          await pipelineTriedRecently(
              Settings(placeName: 'Delft', lat: 52.0, lon: 4.4)),
          isFalse);
    });
    await at(DateTime(2027, 6, 15, 19, 11), () async {
      expect(await pipelineTriedRecently(s), isFalse);
    });
  });

  test('the test message is cleared after ten minutes', () async {
    await setUpPhone();
    await at(DateTime(2027, 6, 15, 19),
        () => Notifications.showTest(title: 'Voorbeeld: x', body: 'y'));
    expect(phone.active.containsKey(5), isTrue);
    expect(await at(DateTime(2027, 6, 15, 19, 5), Notifications.clearExpired), 0);
    expect(await at(DateTime(2027, 6, 15, 19, 11), Notifications.clearExpired), 1);
  });

  // Fixer 25 (r63): the Sunday and the month message carry their end too.
  test('the week and month messages: gone at their end', () async {
    await setUpPhone();
    // 2027-10-17 is a Sunday.
    await at(DateTime(2027, 10, 17, 12), () => Notifications.scheduleWeekly(
        title: 'Week', body: 'Beste wasdag: donderdag.',
        atLocal: DateTime(2027, 10, 17, 19),
        expiresUtc: placeToUtc(DateTime(2027, 10, 22))));
    expect(payloadOf(phone.pending[3]!)['u'], ms(DateTime(2027, 10, 22)));
    phone.deliver(3);
    expect(await at(DateTime(2027, 10, 21, 20), Notifications.clearExpired), 0);
    expect(await at(DateTime(2027, 10, 22, 7), Notifications.clearExpired), 1);
    await at(DateTime(2027, 11, 1, 12), () => Notifications.scheduleMonth(
        title: 'Maand', body: 'b', atLocal: DateTime(2027, 11, 1, 19),
        expiresUtc: placeToUtc(DateTime(2027, 11, 8))));
    expect(payloadOf(phone.pending[9]!)['u'], ms(DateTime(2027, 11, 8)));
    // A tap on either only opens the app.
    expect(tabForPayload(phone.pending[9]!['payload'] as String,
        DateTime(2027, 11, 1, 19)), isNull);
  });
}
