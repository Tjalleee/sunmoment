// The buttons of a message on a phone that cannot store anything: the
// message says so instead of "Genoteerd" or going away.
import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

base class _Phone extends InMemorySharedPreferencesAsync {
  _Phone() : super.empty();
  bool full = false;
  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) {
    if (full) throw StateError('no space left on device');
    return super.setString(key, value, options);
  }

  @override
  Future<bool> setStringList(
      String key, List<String> value, SharedPreferencesOptions options) {
    if (full) throw StateError('no space left on device');
    return super.setStringList(key, value, options);
  }
}

void main() {
  for (final skip in [true, false]) {
    test(skip ? '"Vandaag niet"' : '"Wasmachine aangezet"', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final store = _Phone();
      SharedPreferencesAsyncPlatform.instance = store;
      SharedPreferences.setMockInitialValues({});
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      final day = DateTime(2027, 6, 15);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 7, 35))), () async {
        final s = Settings.fromJson(
            {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})
          ..applianceIds = {'wasmachine'};
        await s.save();
        await Access.startTrialIfNeeded();
        store.full = true;
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: zet de timer op 4 uur.',
            skip: true);
        if (skip) {
          expect(await handleSkipAction(p), isEmpty);
        } else {
          await expectLater(
              handleRunAction(p, 'wasmachine'), throwsA(isA<StateError>()));
        }
        expect([for (final m in phone.active.values) m['title']],
            [S.nietBewaard]);
        expect(await DaySkips.load(day), isEmpty);
        expect((await SunLog.load()).isLogged(day, 'wasmachine'), isFalse);
      });
    });
  }
}
