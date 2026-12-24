// Finding P038-0 (honderd perspectieven, 2026-11): in a sunny spell the
// app goes quiet after one message while the window stays the same
// (kernflow §4, "Vaste zon"). That one message now says so (under its
// first line):
// "Zonnige dagen: elke dag tussen 10:00 en 18:00. Je hoort het als dat
// verandert."
//
//   cd app && TZ=Europe/Amsterdam flutter test test/vaste_zon_opener_test.dart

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
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

late FakeNotificationStore phone;

Future<void> _phone() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone = FakeNotificationStore()..install();
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

Settings _utrecht(String rhythm) => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': rhythm,
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<void> _run(Settings s, DateTime now) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true, fetchedUtc: placeToUtc(now));
    });

/// The bodies of the messages waiting for [day] ('yyyy-mm-dd').
List<String> _bodies(String day) => [
      for (final v in phone.pending.values)
        if (MessagePayload.decode(v['payload'] as String?)?.day == day)
          '${v['body']}',
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    debugSteadySunOff = false;
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
    debugSteadySunOff = true;
  });

  test('the message that starts the streak says the next days are quiet',
      () async {
    await _phone();
    await _run(_utrecht('some'), DateTime(2027, 6, 14, 9));
    expect(await NudgeLog.steadyStreak(), '2027-06-15|600|1080');
    final first = _bodies('2027-06-15');
    expect(first, isNotEmpty);
    // Fixer 26: under the first line; the act stays first.
    final lines = first.first.split('\n');
    expect(lines.length, greaterThan(1));
    expect(lines.first, isNot(contains('Zonnige dagen:')));
    expect(lines[1], S.vasteZonOpener('10:00', '18:00'));
    // The days inside the streak stay quiet.
    expect(_bodies('2027-06-16'), isEmpty);
  });

  test('"Elke zonnige dag": no streak quiet, so no such sentence', () async {
    await _phone();
    await _run(_utrecht('every'), DateTime(2027, 6, 14, 9));
    for (final v in phone.pending.values) {
      expect('${v['body']}', isNot(contains('Zonnige dagen:')));
    }
  });

  test('every language has the sentence with both times', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final t = S.vasteZonOpener('10:00', '18:00');
      expect(t, contains('10:00'), reason: l.name);
      expect(t, contains('18:00'), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });
}
