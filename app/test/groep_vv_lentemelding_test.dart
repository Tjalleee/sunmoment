// The one message while the messages are quiet by themselves: "De zon is
// terug", on the first really sunny day in spring, never a second one in
// the same silence; and the last message before the silence that says so.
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
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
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

Settings home({double lat = 52.1, double lon = 5.1}) => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': lat,
      'lon': lon,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': 'every',
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

/// One background run at [now] (the roof's clock); [cloud]: the share of
/// the clear sky's sun on every day of the forecast.
Future<void> plan(Settings s, DateTime now,
        {double cloud = 1.0,
        List<double>? clouds,
        DateTime? lockAtUtc,
        bool inRoofZone = true,
        DateTime? fetchedUtc}) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: clouds ?? List.filled(10, cloud))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: lockAtUtc,
          inRoofZone: inRoofZone,
          fetchedUtc: fetchedUtc ?? placeToUtc(now));
    });

/// The app was last opened on [opened]; five messages came after it.
Future<void> silentSince(DateTime opened) async {
  await SharedPreferencesAsync()
      .setString(NudgeLog.openedKey, opened.toIso8601String());
  for (var i = 1; i <= kAutoQuietAfter; i++) {
    final d = DateTime(opened.year, opened.month, opened.day + i);
    await NudgeLog.plannedAt(d, DateTime(d.year, d.month, d.day, 7, 30));
  }
}

void main() {
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  final november = DateTime(2026, 11, 2, 9);
  final eve = DateTime(2027, 3, 4, 17, 50);

  for (final ios in [false, true]) {
    test('silent since November: one message on the first sunny spring day, '
        'then silence again (${ios ? 'iOS' : 'Android'})', () async {
      await setUpPhone(ios: ios);
      final s = home();
      await silentSince(november);
      // Winter, and a sunny day at the end of February: still silent.
      await plan(s, DateTime(2026, 12, 20, 17, 50));
      expect(phone.pending, isEmpty);
      await plan(s, DateTime(2027, 2, 20, 17, 50));
      expect(phone.pending, isEmpty);
      // March, grey: nothing.
      await plan(s, DateTime(2027, 3, 1, 17, 50), cloud: 0.1);
      expect(phone.pending, isEmpty);

      await plan(s, eve);
      expect(phone.pending.keys, [1]);
      expect(phone.at(1), '2027-03-05T07:30:00');
      expect(phone.pending[1]!['title'], S.zonTerugTitel);
      expect(phone.pending[1]!['body'], contains(':'));
      expect(phone.pending[1]!['body'], isNot(contains(S.laatsteVoorStil)));
      // The next run before it plans the same one again.
      await plan(s, DateTime(2027, 3, 5, 4));
      expect(phone.pending.keys, [1]);
      expect(phone.at(1), '2027-03-05T07:30:00');

      phone.deliver(1);
      // Never a second one: not that day, nor weeks or a year later.
      for (final now in [
        DateTime(2027, 3, 5, 12),
        DateTime(2027, 3, 5, 17, 50),
        DateTime(2027, 4, 10, 17, 50),
        DateTime(2027, 5, 30, 17, 50),
        DateTime(2028, 3, 4, 17, 50),
      ]) {
        await plan(s, now);
        expect(phone.pending, isEmpty, reason: '$now');
        expect(await NudgeLog.autoQuiet(now), isTrue, reason: '$now');
      }
    });
  }

  test('a grey day first: the first sunny day within reach', () async {
    await setUpPhone();
    await silentSince(november);
    // Yesterday, today and tomorrow grey; then sun.
    await plan(home(), DateTime(2027, 3, 4, 5),
        clouds: [0.1, 0.1, 1, 1, 1, 1, 1, 1, 1, 1]);
    expect(phone.at(1), '2027-03-05T07:30:00');
    // The new forecast says otherwise: taken away, and still owed.
    await plan(home(), eve, clouds: [0.1, 0.1, 0.1, 1, 1, 1, 1, 1, 1, 1]);
    expect(phone.pending, isEmpty);
    await plan(home(), DateTime(2027, 3, 5, 17, 50));
    expect(phone.at(1), '2027-03-06T07:30:00');
  });

  test('a tap or opening the app ends the silence, and a new silence can '
      'have its own', () async {
    await setUpPhone();
    await silentSince(november);
    await plan(home(), eve);
    phone.deliver(1);
    await withClock(
        Clock.fixed(placeToUtc(DateTime(2027, 3, 5, 8))),
        () => NudgeLog.opened(placeNow()));
    expect(await NudgeLog.autoQuiet(DateTime(2027, 3, 5, 9)), isFalse);
    await silentSince(DateTime(2027, 11, 2, 9));
    await plan(home(), DateTime(2028, 3, 4, 17, 50));
    expect(phone.pending[1]?['title'], S.zonTerugTitel);
  });

  test('silent since sunny April: the sun was never away, no message',
      () async {
    await setUpPhone();
    await silentSince(DateTime(2027, 4, 1, 9));
    for (final d in [8, 20, 30]) {
      await plan(home(), DateTime(2027, 4, d, 17, 50));
      expect(phone.pending, isEmpty, reason: '$d');
    }
    await plan(home(), DateTime(2027, 5, 25, 17, 50));
    expect(phone.pending, isEmpty);
  });

  test('silent since late February: not again within three weeks', () async {
    await setUpPhone();
    await silentSince(DateTime(2027, 2, 18, 9));
    await plan(home(), eve);
    expect(phone.pending, isEmpty);
    await plan(home(), DateTime(2027, 3, 20, 17, 50));
    expect(phone.pending[1]?['title'], S.zonTerugTitel);
  });

  group('what keeps it away', () {
    Future<void> none(String why, void Function(Settings s) change,
        {double lat = 52.1, DateTime? lock, bool inRoofZone = true}) async {
      await setUpPhone();
      await silentSince(november);
      final s = home(lat: lat);
      change(s);
      await plan(s, eve, lockAtUtc: lock, inRoofZone: inRoofZone);
      expect(phone.pending, isEmpty, reason: why);
    }

    test('the switches, a pause, away, no panels, off-grid', () async {
      await none('messages off', (s) => s.morningNotification = false);
      await none('paused', (s) => s.quietUntil = '2027-04-30');
      await none('no panels', (s) => s.hasPanels = false);
      await none('netting: the time saves nothing', (s) {
        s
          ..country = Country.world
          ..placeCc = 'US'
          ..placeAdm = 'US-FL'
          ..nettingSaid = true;
        expect(s.timingQuiet, isTrue);
      });
      await none('the trial is over by then', (s) {},
          lock: DateTime.utc(2027, 3, 4, 20));
      await none('the phone is abroad', (s) {}, inRoofZone: false);
    });

    test('the evening only: at the morning time, not in the quiet hours',
        () async {
      void evening(Settings s) => s
        ..morningNotification = false
        ..eveningNotification = true
        ..notifyWhen = NotifyWhen.evening;
      await none('quiet hours', (s) {
        evening(s);
        s
          ..quietHours = true
          ..quietFromHour = 22
          ..quietToHour = 8;
      });
      await setUpPhone();
      await silentSince(november);
      final s = home();
      evening(s);
      await plan(s, eve);
      expect(phone.pending.keys, [1]);
    });

    test('messages the phone does not show, then allowed again: they are '
        'not quiet at all', () async {
      await setUpPhone();
      await silentSince(november);
      expect(await NudgeLog.autoQuiet(eve, shown: false), isFalse);
      expect(await NudgeLog.springAt(), isNull);
    });

    test('a forecast too old for times', () async {
      await setUpPhone();
      await silentSince(november);
      await plan(home(), eve,
          fetchedUtc: placeToUtc(eve).subtract(const Duration(days: 2)));
      expect(phone.pending, isEmpty);
    });
  });

  test('taken away abroad before its time: it did not come, so it is still '
      'owed', () async {
    await setUpPhone();
    await silentSince(november);
    await plan(home(), eve);
    expect(phone.pending.keys, [1]);
    await plan(home(), DateTime(2027, 3, 4, 20), inRoofZone: false);
    expect(phone.pending, isEmpty);
    await plan(home(), DateTime(2027, 3, 9, 17, 50));
    expect(phone.pending.keys, [1]);
  });

  test('the phone was off when it was due: still owed', () async {
    await setUpPhone();
    await silentSince(november);
    await plan(home(), eve);
    phone.pending.clear();
    SharedPreferences.setMockInitialValues({
      AheadLog.missedKey:
          '${placeToUtc(DateTime(2027, 3, 5, 7, 30)).millisecondsSinceEpoch}'
    });
    await plan(home(), DateTime(2027, 3, 9, 17, 50));
    expect(phone.at(1), '2027-03-10T07:30:00');
  });

  test('spring by hemisphere', () {
    expect(springStart(DateTime(2027, 3, 1), 52), DateTime(2027, 3));
    expect(springStart(DateTime(2027, 5, 31), 52), DateTime(2027, 3));
    expect(springStart(DateTime(2027, 2, 28), 52), isNull);
    expect(springStart(DateTime(2027, 6, 1), 52), isNull);
    expect(springStart(DateTime(2027, 9, 10), -34), DateTime(2027, 9));
    expect(springStart(DateTime(2027, 3, 10), -34), isNull);
    expect(springStart(DateTime(2027, 3, 10), 10), isNull);
  });

  test('in the south in September, not in March', () async {
    await setUpPhone();
    usePlaceZone('Australia/Sydney');
    await Notifications.useTimeZone('Australia/Sydney');
    final s = home(lat: -33.9, lon: 151.2)..azimuthDeg = 0;
    await silentSince(DateTime(2026, 11, 2, 9));
    await plan(s, eve);
    expect(phone.pending, isEmpty);
    await plan(s, DateTime(2027, 9, 3, 17, 50));
    expect(phone.pending[1]?['title'], S.zonTerugTitel);
    expect(phone.at(1), '2027-09-04T07:30:00');
  });

  group('the last message before the silence keeps its word', () {
    Future<String> last(Settings s, {DateTime? lock}) async {
      await setUpPhone();
      await SharedPreferencesAsync().setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1).toIso8601String());
      for (var d = 2; d <= kAutoQuietAfter; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 7, 30));
      }
      await plan(s, DateTime(2027, 6, 10, 5, 20), lockAtUtc: lock);
      return phone.pending[1]!['body'] as String;
    }

    test('with a spring message to come it says so', () async {
      expect(await last(home()),
          endsWith('${S.laatsteVoorStil} ${S.laatsteVoorStilLente}'));
    });

    test('without one (a trial that ends) only that they stop', () async {
      final body = await last(home(), lock: DateTime.utc(2027, 6, 20));
      expect(body, endsWith(S.laatsteVoorStil));
    });

    test('after a tap both sentences go', () async {
      await setUpPhone();
      final p = MessagePayload(
          kind: MessagePayload.morning,
          day: '2027-06-15',
          runs: const ['vaatwasser'],
          timers: const [],
          title: 'Zonnig',
          body: 'tekst\n${lastBeforeQuietLine(spring: true)}');
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 6)),
          () => Notifications.confirmMorningAction(p, 'wasmachine'));
      expect(phone.active[1]!['body'], 'Zonnig\ntekst');
    });

    test('every language: one sentence of its own', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.laatsteVoorStilLente, matches(RegExp(r'[.。]$')),
            reason: l.name);
        expect(seen.add(S.laatsteVoorStilLente), isTrue, reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  test('the days on record alone can also say the sun was away', () async {
    // Silent since 5 March, weeks of rain, then sun.
    await setUpPhone();
    await silentSince(DateTime(2027, 3, 1, 9));
    await YieldLog.change((l) {
      for (var i = 1; i <= 30; i++) {
        l.expected[isoDay(DateTime(2027, 4, 11 - i))] = 0.5;
      }
    });
    await plan(home(), DateTime(2027, 4, 10, 17, 50));
    expect(phone.pending[1]?['title'], S.zonTerugTitel);
  });
}
