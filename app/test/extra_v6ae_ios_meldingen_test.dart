// Ronde 6, groep AE: notifications on iOS (the plugin is initialised once
// per test file, so iOS has a file of its own).
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/profiles.dart';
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

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('AE3: "Genoteerd" on iOS names the house, as on Android', () async {
    await setUpPhone();
    await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
    await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
    final p = MessagePayload(
        kind: MessagePayload.morning,
        day: '2027-06-15',
        runs: const ['vaatwasser'],
        timers: const [],
        title: 'Zonnig · Hut',
        body: 'tekst');
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 6)), () async {
      await Notifications.confirmMorningAction(p, 'wasmachine');
    });
    expect(phone.active[1]!['title'],
        S.titelMetHuis('Wasmachine aangezet. Genoteerd.', 'Hut'));
  });
}
