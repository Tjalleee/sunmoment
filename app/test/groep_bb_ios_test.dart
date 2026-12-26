// iPhone: messages refused at first and allowed later in the phone's
// settings, a restore from a backup to another iPhone, and a tap in a
// message while "Nu goedkoop" still names that run. iOS only: the plugin is
// initialised once per test file.
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

/// An iPhone: while messages are not allowed it holds none
/// (UNError.notificationsNotAllowed).
class _IPhone extends FakeNotificationStore {
  bool allowed = true;

  @override
  Future<Object?> handle(MethodCall call) async {
    if (call.method == 'checkPermissions') {
      return {
        'isEnabled': allowed,
        'isAlertEnabled': allowed,
        'isSoundEnabled': allowed,
        'isBadgeEnabled': false,
        'isProvisionalEnabled': false,
        'isCriticalEnabled': false,
      };
    }
    if (call.method == 'zonedSchedule' && !allowed) {
      throw PlatformException(code: 'Error 1', message: 'not allowed');
    }
    return super.handle(call);
  }
}

void main() {
  late _IPhone phone;
  final start = DateTime(2027, 6, 14, 18);

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    IOSFlutterLocalNotificationsPlugin.registerWith();
    phone = _IPhone()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    resetForecastFetch();
    debugForecastSource = (_) => FakeWeatherSource(
        firstDayUtc: DateTime.utc(2027, 6, 13),
        cloudFactorPerDay: List.filled(10, 1.0));
  });
  tearDown(() {
    debugForecastSource = null;
    resetForecastFetch();
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<T> at<T>(DateTime wall, Future<T> Function() body) =>
      withClock(Clock.fixed(placeToUtc(wall)), body);

  Future<Settings> home() async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..notifyHour = 7
      ..notifyMinute = 30;
    await s.save();
    // On iOS the trial starts in the store.
    await Access.setAppleTrialStart(utcNow());
    return s;
  }

  test('refused, then allowed in the phone\'s settings a minute later: '
      'planned at once', () async {
    phone.allowed = false;
    final s = await at(start, () async {
      final s = await home();
      await replanFromApp(s);
      return s;
    });
    expect(phone.pending, isEmpty);
    // Still refused: not again within ten minutes.
    await at(start.add(const Duration(seconds: 30)), () async {
      final before = phone.count('zonedSchedule', 1);
      await replanFromApp(s);
      expect(phone.count('zonedSchedule', 1), before);
    });
    phone.allowed = true;
    await at(start.add(const Duration(minutes: 1)), () => replanFromApp(s));
    expect(phone.at(1), startsWith('2027-06-15T07:30'));
    // Once only: then the hour holds again.
    final n = phone.count('zonedSchedule', 1);
    await at(start.add(const Duration(minutes: 2)), () => replanFromApp(s));
    expect(phone.count('zonedSchedule', 1), n);
  });

  test('restored from a backup to another iPhone: it holds no messages, the '
      'first start plans them, and those of the old phone do not make it '
      'quiet', () async {
    final s = await at(start, () async {
      final s = await home();
      await replanFromApp(s);
      return s;
    });
    expect(phone.pending, isNotEmpty);
    // The app's own storage comes along, the waiting messages do not.
    phone.pending.clear();
    await at(DateTime(2027, 6, 14, 18, 40), () => replanFromApp(s));
    expect(phone.at(1), startsWith('2027-06-15T07:30'));
    // Restored only nine days later.
    phone.pending.clear();
    resetForecastFetch();
    debugForecastSource = (_) => FakeWeatherSource(
        firstDayUtc: DateTime.utc(2027, 6, 22),
        cloudFactorPerDay: List.filled(10, 1.0));
    await at(DateTime(2027, 6, 23, 18), () => replanFromApp(s));
    expect(phone.pending, isNotEmpty);
  });

  test('"aangezet" in the morning message takes away "Nu goedkoop" that '
      'names that run, and leaves one about another run', () async {
    for (final (names, left) in [
      (['wasmachine'], false),
      (['droger'], true),
      (['wasmachine', 'droger'], true),
    ]) {
      phone.pending.clear();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await at(DateTime(2027, 6, 15, 8), () async {
        final s = await home();
        await s.save();
        await Notifications.scheduleCheapNow(
            title: S.nuGoedkoopTitel,
            body: S.nuGoedkoopTekst(
                S.joinNames([for (final n in names) S.applianceName(n)]),
                '16:00'),
            atUtc: placeToUtc(DateTime(2027, 6, 15, 13)));
        expect(phone.pending.keys, [4]);
        await handleRunAction(
            const MessagePayload(
                kind: MessagePayload.morning,
                day: '2027-06-15',
                runs: ['wasmachine']),
            'wasmachine');
        expect(phone.pending.containsKey(4), left, reason: '$names');
      });
    }
  });
}
