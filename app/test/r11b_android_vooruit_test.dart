// R11B (review 11, #3): Android sets the mornings after the next one
// ahead too, as a safety net. A forced stop or a strict maker's battery
// saver wipes the chain of background tasks until the app is opened; the
// messages already set survive that (and a restart).
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/day_inputs.dart' show buildWeekOutlook;
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'helpers_clock.dart';
import 'nep_meldingen.dart';

void main() {
  late FakeNotificationStore phone;
  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Settings settings() => Settings.fromJson({
        'placeName': 'Utrecht',
        'lat': 52.1,
        'lon': 5.1,
        'morningNotification': true,
        'nudgeRhythm': 'every',
      })
        ..notifyHour = 7
        ..notifyMinute = 30;

  Future<void> plan(Settings s) async {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
            cloudFactorPerDay: List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);
    final byDay = groupByLocalDay(steps);
    await planAhead(s, byDay, now, buildWeekOutlook(s, byDay, today),
        firstDay: DateTime(today.year, today.month, today.day + 2),
        fetchedUtc: utcNow(),
        lockAtUtc: null);
  }

  test('Android plans the mornings after the next one ahead', () =>
      atRoofTime(18, 0, () async {
        await plan(settings());
        final ids = phone.pending.keys.toList()..sort();
        expect(ids, isNotEmpty);
        expect(ids.every((id) => id >= aheadFirstId &&
            id < aheadFirstId + aheadMaxDays), isTrue);
        // On the Android channel of the morning messages.
        final first = phone.pending[ids.first]!;
        final android = first['platformSpecifics'] as Map;
        expect(android['channelId'], 'ochtend');
      }));

  test('every run replaces them: never twice', () =>
      atRoofTime(18, 0, () async {
        await plan(settings());
        final before = phone.pending.length;
        await plan(settings());
        expect(phone.pending.length, before);
      }));

  test('messages off: none set ahead, and earlier ones go', () =>
      atRoofTime(18, 0, () async {
        await plan(settings());
        expect(phone.pending, isNotEmpty);
        await plan(settings()..morningNotification = false);
        expect(phone.pending, isEmpty);
      }));
}
