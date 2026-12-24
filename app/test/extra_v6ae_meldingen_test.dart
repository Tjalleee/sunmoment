// Ronde 6, groep AE: notifications, found with a year of simulated
// messages per home (five homes, every delivered message logged and
// checked for night, duplicates, wrong day and wording).
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'jaar_simulatie_test.dart' show SimWeather, priceFile;
import 'r6a_meldingen_test.dart' as r6a show settings, forecast;
import 'vlaggen_1_1_test.dart' as v11 show berlin, hoursOf;
import 'nep_meldingen.dart';

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Settings _koeln(NotifyWhen when) => Settings(
      language: AppLanguage.de,
      country: Country.de,
      placeName: 'Köln',
      lat: 50.94,
      lon: 6.96,
      dynamicContract: true,
      cheapNowNotification: true,
    )
      ..notifyWhen = when
      ..notifyHour = 6
      ..notifyMinute = 30;

void main() {
  late FakeNotificationStore phone;

  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.de);
    _freshPrefs();
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  Future<void> setUpAndroid(String zone) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), (_) async => null);
    await Notifications.useTimeZone(zone);
  }

  group('AE1: "Op het moment zelf" on a grey day with a cheap moment', () {
    // The year simulation's home in Köln: panels, hourly prices, "Nu
    // goedkoop" on. Saturday 16 January 2027 is grey, with cheap hours
    // from 11:00 (the simulation's made-up sky and prices).
    Future<void> runOn(Settings s, DateTime wall) async {
      resetForecastFetch();
      debugForecastSource = (_) => SimWeather();
      final oldUrl = priceFilesUrl;
      final oldClient = priceHttpClient;
      priceFilesUrl = 'https://prices.invalid';
      priceHttpClient = () => MockClient((r) async => priceFile(r.url));
      try {
        await withClock(
            Clock.fixed(placeDateUtc(
                wall.year, wall.month, wall.day, wall.hour, wall.minute)),
            () async {
          await s.save();
          await Access.setPurchased(true);
          await NudgeLog.opened(placeNow());
          await runMorningPipeline();
        });
      } finally {
        debugForecastSource = null;
        priceFilesUrl = oldUrl;
        priceHttpClient = oldClient;
        resetForecastFetch();
      }
    }

    test('the morning moment sends the price message at the morning time',
        () async {
      await setUpAndroid('Europe/Berlin');
      await runOn(_koeln(NotifyWhen.morning), DateTime(2027, 1, 16, 5, 10));
      expect(phone.at(1), startsWith('2027-01-16T06:30'));
      expect(phone.pending[1]!['title'], startsWith('Heute günstig'));
    });

    test('"Op het moment zelf": no message at the hidden morning time; '
        '"Nu goedkoop" at the cheap moment is the day\'s one', () async {
      await setUpAndroid('Europe/Berlin');
      await runOn(_koeln(NotifyWhen.moment), DateTime(2027, 1, 16, 5, 10));
      expect(phone.pending.keys, isNot(contains(1)));
      expect(phone.pending[4]!['title'], S.nuGoedkoopTitel);
      expect(phone.at(4), startsWith('2027-01-16T1'));
    });
  });

  group('AE2: an app start after a forced stop plans the day messages again',
      () {
    test('a start message on record that the phone no longer holds', () async {
      await setUpAndroid('Europe/Berlin');
      final now = placeDateUtc(2027, 6, 15, 9);
      await withClock(Clock.fixed(now), () async {
        final prefs = SharedPreferencesAsync();
        // Planned for 11:00 today; Android took every alarm away.
        await prefs.setString(startNudgeAtKey,
            '2027-06-15|${placeDateUtc(2027, 6, 15, 11).toIso8601String()}');
        expect(await Notifications.plannedButGone(), isFalse,
            reason: 'without the day records: as before (M9)');
        expect(
            await Notifications.plannedButGone(dayRecords: dayMessageRecords),
            isTrue);
        // The phone still holds it: nothing gone.
        phone.pending[Notifications.startNudgeId] = {'id': 6};
        expect(
            await Notifications.plannedButGone(dayRecords: dayMessageRecords),
            isFalse);
        phone.pending.clear();
        // One whose moment has passed came (or was due): not gone.
        await prefs.setString(cheapNowAtKey,
            '2027-06-15|${placeDateUtc(2027, 6, 15, 8).toIso8601String()}');
        await prefs.remove(startNudgeAtKey);
        expect(
            await Notifications.plannedButGone(dayRecords: dayMessageRecords),
            isFalse);
        // "Nu goedkoop" and the low-price message count too.
        await prefs.setString(priceAlertKey,
            '2027-06-15|${placeDateUtc(2027, 6, 15, 13).toIso8601String()}');
        expect(
            await Notifications.plannedButGone(dayRecords: dayMessageRecords),
            isTrue);
      });
    });
  });

  group('AE4/AE5: the test message', () {
    Future<Settings> withForecast(DateTime now) async {
      final s = r6a.settings();
      final steps = await r6a.forecast(s, now);
      await ForecastCache(
              fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
          .save();
      await s.save();
      return s;
    }

    test('AE4: a run left alone today is not in it, as in the real message',
        () async {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      await setUpAndroid('Europe/Amsterdam');
      final now = DateTime(2027, 6, 15, 7, 30);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final s = await withForecast(now);
        final today = DateTime(2027, 6, 15);
        final plan = planDay(s, groupByLocalDay(await r6a.forecast(s, now)),
                today)
            .plan;
        final first = plan.runs.first.appliance.id;
        await Notifications.sendTest(s);
        expect(phone.active[5]!['title'] as String,
            contains(S.applianceName(first)));
        await DaySkips.set(today, first, SkipKind.notToday);
        await Notifications.sendTest(s);
        final real = buildMorningMessage(
            plan.withoutAppliances({first}), utcNow());
        expect(phone.active[5]!['title'], S.testMeldingTitel(real!.title));
        expect(phone.active[5]!['title'] as String,
            isNot(contains(S.applianceName(first))));
      });
    });

    test('AE5: with several houses the title names the house', () async {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
      await setUpAndroid('Europe/Amsterdam');
      final now = DateTime(2027, 6, 15, 20);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final s = r6a.settings();
        await s.save();
        await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
        await Notifications.sendTest(s);
        expect(phone.active[5]!['title'] as String, endsWith('Hut'));
      });
    });
  });

  test('AE6: a low price from exactly 22:00 is said, as "Nu goedkoop" has it',
      () {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    final before = priceFilesUrl;
    priceFilesUrl = 'https://cdn.example';
    addTearDown(() => priceFilesUrl = before);
    final day = DateTime(2027, 5, 16);
    final m = priceAlertFor(v11.berlin(), day,
        nowUtc: placeToUtc(DateTime(2027, 5, 16, 8)),
        lockAtUtc: null,
        hours: v11.hoursOf(day, (h) => h >= 22 ? -5 : 90))!;
    expect(m.atUtc, placeToUtc(DateTime(2027, 5, 16, 22)));
    // 23:00 stays night.
    expect(
        priceAlertFor(v11.berlin(), day,
            nowUtc: placeToUtc(DateTime(2027, 5, 16, 8)),
            lockAtUtc: null,
            hours: v11.hoursOf(day, (h) => h >= 23 ? -5 : 90)),
        isNull);
  });
}
