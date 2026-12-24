// Reviews 64, 65 and 67 (critical reviewers, November 2026) on the
// messages the scheduler plans:
//
//  * 67: the month message stays away where the time of day does not
//    matter for the bill ([dailyMessagesSilent]), as the morning, evening
//    and Sunday message;
//  * 64: an evening message left out in the phone's night abroad says so
//    (Notifications.scheduleEvening returns false), so it does not use up
//    a day of the rhythm;
//  * 64: a run marked tonight for tomorrow's daytime counts as started for
//    tomorrow's plan.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/review_64_67_meldingen_test.dart

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';

final _calls = <MethodCall>[];

Future<void> _setUpNotifications(String zone) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  _calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    _calls.add(call);
    if (call.method == 'pendingNotificationRequests') return [];
    if (call.method == 'getActiveNotifications') return [];
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone(zone);
}

bool _scheduled() => _calls.any((c) => c.method == 'zonedSchedule');

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..morningNotification = true;

void main() {
  group('67: the month message and a time that does not matter', () {
    setUp(() {
      usePlaceZone('Europe/Amsterdam');
      monthMessageEnabled = true;
    });
    tearDown(() {
      usePlaceZone(null);
      monthMessageEnabled = kMonthMessage;
    });

    Future<bool> month(Settings s) async {
      await _setUpNotifications('Europe/Amsterdam');
      final now = DateTime(2027, 6, 1, 10);
      return withClock(Clock.fixed(placeToUtc(now)), () async {
        await SunLog.replaceWith(SunLog(const [
          '2027-05-03|wasmachine',
          '2027-05-10|wasmachine',
          '2027-05-17|vaatwasser',
        ]));
        return scheduleMonthMessage(s, now, null, eveningTonight: false);
      });
    }

    test('the 1st: planned, but not with the timing quiet', () async {
      final s = _utrecht();
      expect(dailyMessagesSilent(s), isFalse);
      expect(await month(s), isTrue);
      expect(_scheduled(), isTrue);

      // An own tariff where exporting pays as much as buying.
      final quiet = _utrecht()
        ..ownTariff =
            const OwnTariff(price: 0.25, export: 0.25, currency: 'EUR');
      expect(quiet.timingQuiet, isTrue);
      expect(await month(quiet), isFalse);
      expect(_scheduled(), isFalse);
    });
  });

  group('64: an evening message in the phone\'s night abroad', () {
    // The phone's own clock decides (flutter_test_config puts the phone
    // in the town's zone); the roof is in New York.
    setUp(() {
      debugPhoneInPlaceZone = false;
      debugNightAbroadOff = false;
      // Group U: the phone on Amsterdam's clock, whatever the machine's TZ.
      debugPhoneZone = 'Europe/Amsterdam';
    });
    tearDown(() {
      debugPhoneZone = null;
      debugPhoneInPlaceZone = true;
      debugNightAbroadOff = true;
      usePlaceZone(null);
    });

    // 26 November 2026, 12:00 in New York.
    final noonNy = DateTime.utc(2026, 11, 26, 17);

    test('left out: false; in the phone\'s day: true', () async {
      await _setUpNotifications('America/New_York');
      await withClock(Clock.fixed(noonNy), () async {
        // 21:00 in New York: 02:00 UTC, 03:00 in Amsterdam: night either way.
        expect(phoneNightAbroad(DateTime.utc(2026, 11, 27, 2)), isTrue);
        expect(
            await Notifications.scheduleEvening(
                title: 't',
                body: 'b',
                hour: 21,
                minute: 0,
                day: DateTime(2026, 11, 26)),
            isFalse);
        expect(_scheduled(), isFalse);
        // 08:00 in New York: 13:00 UTC, 14:00 in Amsterdam: day.
        expect(
            await Notifications.scheduleEvening(
                title: 't',
                body: 'b',
                hour: 8,
                minute: 0,
                day: DateTime(2026, 11, 27)),
            isTrue);
        expect(_scheduled(), isTrue);
        // A time that has passed on [day]: nothing, and false.
        _calls.clear();
        expect(
            await Notifications.scheduleEvening(
                title: 't',
                body: 'b',
                hour: 8,
                minute: 0,
                day: DateTime(2026, 11, 26)),
            isFalse);
        expect(_scheduled(), isFalse);
      });
    });
  });

  group('64: a run marked tonight for tomorrow\'s daytime', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('counts as started for tomorrow\'s plan', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          applianceIds: {'wasmachine', 'vaatwasser'})
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60), HourBlock(11 * 60, 15 * 60)],
            currency: 'EUR')
        ..hasPanels = false;
      final tomorrow = DateTime(2026, 11, 19);
      // Marked at 20:00 on the 18th: "Start morgen rond 11:00".
      await ShiftLog([
        ShiftEntry('2026-11-18', 'wasmachine', 1.0,
            startUtc: placeToUtc(DateTime(2026, 11, 19, 11))),
      ]).save();
      final started = await shiftStarted(s, tomorrow);
      expect(started.keys, contains('wasmachine'));
      final notify = placeToUtc(DateTime(2026, 11, 19, 7, 30));
      final without =
          pricePlan(s, tomorrow, nowUtc: notify, isToday: true);
      final withStarted = pricePlan(s, tomorrow,
          nowUtc: notify, isToday: true, started: started);
      expect(without!.applianceIds, contains('wasmachine'));
      expect(withStarted?.applianceIds ?? const <String>[],
          isNot(contains('wasmachine')));
    });
  });
}
