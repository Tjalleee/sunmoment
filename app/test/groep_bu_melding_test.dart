// The morning message on a day nobody is home with nothing on a timer: it
// says what to switch on before leaving.
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

void main() {
  tearDown(() => usePlaceZone(null));

  for (final (name, ids, answer, comes) in [
    ('the dishwasher', {'wasmachine', 'vaatwasser'}, true, true),
    ('nothing without an answer', {'wasmachine', 'vaatwasser'}, null, false),
    ('nothing after a no', {'wasmachine', 'vaatwasser'}, false, false),
    ('nothing for the laundry alone', {'wasmachine'}, null, false),
  ]) {
    test('morning message: $name', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      ensureTzLoaded();
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore()..install();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/widget'), (_) async => null);
      await Notifications.useTimeZone('Europe/Amsterdam');
      resetForecastFetch();
      debugForecastSource = (_) => FakeWeatherSource(
          firstDayUtc: DateTime.utc(2027, 7, 4),
          cloudFactorPerDay: List.filled(9, 1.0));
      addTearDown(() {
        debugForecastSource = null;
        resetForecastFetch();
      });
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          panels: 10,
          someoneHome: false,
          homecomingHour: 20,
          timersConfirmed: true,
          washerTimerKind: TimerKind.none,
          applianceIds: ids)
        ..setAwayAnswer('vaatwasser', answer)
        ..morningNotification = true
        ..notifyWhen = NotifyWhen.morning
        ..notifyHour = 7
        ..notifyMinute = 30;
      await withClock(Clock.fixed(placeDateUtc(2027, 7, 5, 5, 10)), () async {
        await s.save();
        await Access.setPurchased(true);
        await NudgeLog.opened(placeNow());
        await runMorningPipeline();
      });
      if (!comes) {
        expect(phone.pending.keys, isNot(contains(1)));
        return;
      }
      expect(phone.at(1), startsWith('2027-07-05T07:30'));
      expect(phone.pending[1]!['body'],
          startsWith('Vaatwasser: zet aan vlak voor je weggaat.'));
    });
  }
}
