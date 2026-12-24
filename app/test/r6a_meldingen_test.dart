// Review 6, R6-A: the notifications and the daily loop.
// §1.1 the morning run refreshes last night's morning message (with a
// fake store that really holds what waits, §21.2), §1.40 a broken date in
// storage, §1.19 "Timer gezet" in the confirmation, §5.1 the test message,
// §5.2 the evening message in whole sentences.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

late FakeNotificationStore phone;

Future<void> setUpPhone() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone = FakeNotificationStore()..install();
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

Settings settings() => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': 'every',
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<List<WeatherStep>> forecast(Settings s, DateTime day,
        {List<double>? clouds}) =>
    FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);

/// One run of the planner at [now] (the roof's clock), as the pipeline
/// does after its fetch.
Future<void> run(Settings s, DateTime now, {List<double>? clouds}) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await forecast(s, now, clouds: clouds));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
    });

String? bodyOf(int id) => phone.pending[id]?['body'] as String?;

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('§1.1 two days in the life of the planner', () {
    test('the morning run replaces the message of last night', () async {
      await setUpPhone();
      final s = settings();
      // Evening run: tomorrow's message, with last night's forecast.
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(phone.at(1), '2027-06-15T07:30:00');
      final lastNight = bodyOf(1);
      expect(phone.count('zonedSchedule', 1), 1);

      // Morning run at 05:20: the message still waits, and is planned
      // again (same id, so replaced), now with this morning's forecast.
      await run(s, DateTime(2027, 6, 15, 5, 20),
          clouds: [1.0, 0.75, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
      expect(phone.count('zonedSchedule', 1), 2);
      expect(phone.at(1), '2027-06-15T07:30:00');
      expect(bodyOf(1), isNotNull);
      expect(lastNight, isNotNull);

      // The app at 06:00: the time moved to 09:00.
      await run(s..notifyHour = 9..notifyMinute = 0,
          DateTime(2027, 6, 15, 6, 0));
      expect(phone.at(1), '2027-06-15T09:00:00');

      // "Vandaag niet" for every run but one: the message follows.
      // Kernflow B1: the act (with the appliance) is the title.
      final before = phone.pending[1]!['title'] as String;
      final first = before.split(':').first;
      final id = s
          .toAppliances()
          .firstWhere((a) => S.applianceName(a.id) == first)
          .id;
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 6, 5))),
          () => DaySkips.set(DateTime(2027, 6, 15), id, SkipKind.notToday));
      await run(s, DateTime(2027, 6, 15, 6, 10));
      expect(phone.pending[1]?['title'] as String?,
          isNot(startsWith('$first:')));

      // Delivered at 09:00. The run after it plans tomorrow's.
      phone.deliver(1);
      await run(s, DateTime(2027, 6, 15, 17, 50));
      expect(phone.at(1), '2027-06-16T09:00:00');
      // Today's delivered one is still shown (Android: until its timeout).
      expect(phone.active.containsKey(1), isTrue);
    });

    test('switched off before it comes: taken away', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(phone.pending.containsKey(1), isTrue);
      await run(s..morningNotification = false, DateTime(2027, 6, 15, 6, 0));
      expect(phone.pending.containsKey(1), isFalse);
    });

    // Round 3 (R3-A): the old rule left any message that waited later
    // today; with panels that was a stale one (see r6r3a_test.dart, which
    // also has the case without panels, where it may wait on purpose).
    test('with panels: a message that waits later today while the next '
        "one is tomorrow's is taken away", () async {
      await setUpPhone();
      final s = settings();
      await Notifications.scheduleMorning(
          title: 't', body: 'b', hour: 10, minute: 0,
          day: DateTime(2027, 6, 15));
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        expect(
            await Notifications.morningLaterToday(DateTime(2027, 6, 15, 8)),
            isTrue);
      });
      await run(s, DateTime(2027, 6, 15, 8, 0));
      expect(phone.at(1), '2027-06-16T07:30:00');
      expect(bodyOf(1), isNot('b'));
    });

    test('late and not shown yet: left alone, with a store that holds it',
        () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      final body = bodyOf(1);
      await run(s, DateTime(2027, 6, 15, 7, 40));
      expect(phone.at(1), '2027-06-15T07:30:00');
      expect(bodyOf(1), body);
      expect(phone.count('cancel', 1), 0);
    });
  });

  group('§1.40 a date in storage that cannot be read', () {
    for (final key in ['morning_at_v1', 'evening_at_v1']) {
      test('$key: wiped, the planner goes on', () async {
        await setUpPhone();
        await SharedPreferencesAsync().setString(key, 'geen datum');
        // Ronde 8 (AE9): with "Beide" an evening message that only says
        // "zet de timer morgen" stays away; with the timer not known it
        // has an act ("laat hem rond … starten") and comes.
        final s = settings()
          ..eveningNotification = true
          ..timersConfirmed = false;
        final now = DateTime(2027, 6, 14, 17, 50);
        expect(await Notifications.morningSentToday(now), isFalse);
        expect(await Notifications.eveningSentToday(now), isFalse);
        expect(await Notifications.morningWaiting(now), isFalse);
        expect(await Notifications.eveningWaiting(now), isFalse);
        await run(s, now);
        expect(phone.at(1), '2027-06-15T07:30:00');
        expect(phone.at(2), '2027-06-14T21:00:00');
        expect(
            DateTime.tryParse(
                (await SharedPreferencesAsync().getString(key))!),
            isNotNull);
        await Notifications.cancelMorning();
        await Notifications.cancelEvening();
      });
    }

    test('unreadable and nothing planned after it: the key is gone',
        () async {
      await setUpPhone();
      await SharedPreferencesAsync().setString('morning_at_v1', '???');
      await Notifications.cancelMorning();
      expect(await SharedPreferencesAsync().getString('morning_at_v1'), isNull);
    });
  });

  group('§1.19 the confirmation says what the button said', () {
    MessagePayload payload(List<String> timers) => MessagePayload(
        kind: MessagePayload.morning,
        day: '2027-06-15',
        runs: const [],
        timers: timers,
        title: 'Zonnig',
        body: 'tekst');

    test('"Timer gezet": never "aangezet"', () async {
      await setUpPhone();
      await Notifications.confirmMorningAction(
          payload(['wasmachine']), 'wasmachine');
      // Fixer 25 (r61): the done line is the title now.
      final body = phone.active[1]!['title'] as String;
      expect(body, 'Wasmachine: timer gezet. Genoteerd.');
      expect(body, isNot(contains('aangezet')));
    });

    test('"… aangezet": as before', () async {
      await setUpPhone();
      await Notifications.confirmMorningAction(payload([]), 'wasmachine');
      expect(phone.active[1]!['title'], 'Wasmachine aangezet. Genoteerd.');
    });

    // Fixer 24: the tap already keeps the messages coming, so the line
    // "Anders stopt de app vanzelf met meldingen." does not come back.
    test('after a tap the quiet line is gone, the rest stays', () async {
      await setUpPhone();
      final p = MessagePayload(
          kind: MessagePayload.morning,
          day: '2027-06-15',
          runs: const ['vaatwasser'],
          timers: const [],
          title: 'Zonnig',
          body: 'tekst\n${S.laatsteVoorStil}');
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 6)), () async {
        await Notifications.confirmMorningAction(p, 'wasmachine');
      });
      // Review 11.12.1: "Genoteerd" is the title, the plan's title leads.
      expect(phone.active[1]!['title'], 'Wasmachine aangezet. Genoteerd.');
      expect(phone.active[1]!['body'], 'Zonnig\ntekst');
    });

    test('every language: two different lines, both with the name', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final timer = S.meldingGenoteerd('Naam', timer: true);
        final on = S.meldingGenoteerd('Naam');
        expect(timer, isNot(on), reason: '$l');
        expect(timer, contains('Naam'), reason: '$l');
        expect(on, contains('Naam'), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('§5.1 the test message', () {
    test('no forecast: a sample, marked as an example', () async {
      await setUpPhone();
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 20))),
          () => Notifications.sendTest(settings()));
      final m = phone.active[5]!;
      expect(m['title'], startsWith('Voorbeeld: '));
      expect(m['body'], startsWith(S.testMeldingUitleg));
      expect(m['body'], contains('Wasmachine: zet de timer op 2\u00A0uur'));
      expect(m['body'], contains('11:40'));
      // Never in the place of a real message.
      expect(phone.active.keys, [5]);
      expect(phone.pending, isEmpty);
      // A tap on it opens no day.
      expect(
          tabForPayload(m['payload'] as String?, DateTime(2027, 6, 15, 20)),
          isNull);
      expect(
          (jsonDecode(m['payload'] as String) as Map)['u'], isA<int>());
    });

    test("with today's forecast: today's own morning message", () async {
      await setUpPhone();
      final s = settings();
      final now = DateTime(2027, 6, 15, 7, 30);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final steps = await forecast(s, now);
        await ForecastCache(
                fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
            .save();
        final plan = planDay(s, groupByLocalDay(steps),
                DateTime(now.year, now.month, now.day))
            .plan;
        final real = buildMorningMessage(plan, utcNow())!;
        await Notifications.sendTest(s);
        final m = phone.active[5]!;
        expect(m['title'], 'Voorbeeld: ${real.title}');
        expect(m['body'], '${S.testMeldingUitleg}\n${real.body}');
      });
    });

    test('every language has its own words', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.testMeldingKnop, isNotEmpty);
        expect(S.testMeldingTitel('X'), endsWith('X'));
        expect(S.testMeldingGestuurd, contains(S.hulpMelding));
        seen.add(S.testMeldingUitleg);
      }
      useLanguage(AppLanguage.nl);
      // pt and pt-BR share one line.
      expect(seen.length, greaterThanOrEqualTo(AppLanguage.values.length - 1));
    });
  });

  group('§5.2 the evening message in whole sentences', () {
    test('Dutch: as the morning message says it', () {
      useLanguage(AppLanguage.nl);
      expect(S.avondKlaarOver('Wasmachine', '15\u00A0uur', '11:40'),
          'Wasmachine: zet vanavond de timer op 15\u00A0uur. '
          'Dan is hij morgen rond 11:40 klaar.');
      expect(S.avondHoeftNiets('Wasmachine'),
          'Wasmachine: vanavond hoef je niets te doen. Zet de timer morgenochtend.');
    });

    test('every language: name first, the values in it, a full stop', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final t in [
          S.avondKlaarOver('Naam', S.uren(const Duration(hours: 15)), '11:40'),
          S.avondStartOver('Naam', S.uren(const Duration(hours: 15)), '11:40'),
          S.avondEindtijd('Naam', '11:40'),
          S.avondHoeftNiets('Naam'),
        ]) {
          expect(t, startsWith('Naam'), reason: '$l');
          expect(t, anyOf(endsWith('.'), endsWith('。')), reason: '$l: $t');
          expect(t, isNot(contains('(')), reason: '$l: $t');
          expect(t, isNot(contains('—')), reason: '$l: $t');
          expect(t, isNot(contains('–')), reason: '$l: $t');
        }
        expect(S.avondKlaarOver('Naam', 'UREN', '11:40'), contains('11:40'));
        expect(S.avondStartOver('Naam', 'UREN', '11:40'), contains('11:40'));
        expect(S.avondEindtijd('Naam', '11:40'), contains('11:40'));
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
