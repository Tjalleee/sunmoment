// Update 2, agent u2msg: the messages after the 100-researcher audit
// (internal notes: D2-D7, D10, D28, D57,
// D62, D70, D78, D85 and lows).
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/error_log.dart' show recentErrors;
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/messages_off_line.dart';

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

Settings settings({String rhythm = 'every'}) => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': rhythm,
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<List<WeatherStep>> forecast(Settings s, DateTime day,
        {List<double>? clouds}) =>
    FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);

Future<void> run(Settings s, DateTime now, {List<double>? clouds}) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await forecast(s, now, clouds: clouds));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
    });

String? payloadDay(Map<Object?, Object?>? args) =>
    MessagePayload.decode(args?['payload'] as String?)?.day;

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('D2 a skipped appliance leaves every plan field in place', () {
    final d = DateTime(2026, 6, 10);
    DayPlan plan() {
      final steps = <WeatherStep>[];
      final ac = <double>[];
      for (var h = 0; h < 24; h++) {
        steps.add(WeatherStep(
            startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 2));
        ac.add(h >= 10 && h < 16 ? 3.0 : 0);
      }
      final p = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 10)),
        windowEndUtc: placeToUtc(DateTime(d.year, d.month, d.day, 16)),
        maxSurplusKw: 2.6,
        runs: [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day, 11))),
        ],
        skipped: const {'wasdroger': SkipReason.noRoom},
        heatingKw: 0.4,
        houseDeltaKw: 0.1,
      );
      final b = simulateBatteryDay(
          const Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5),
          (day: d, steps: steps, acKw: ac, plan: p, someoneHome: true, homeEvening: true),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      return p.withBattery(b);
    }

    test('skipping the dryer (a battery run) drops its evening line', () {
      final p = plan();
      expect(p.battery!.runs.single.appliance.id, 'wasdroger');
      final start = p.battery!.runs.single.startUtc;
      expect(eveningBatteryLine(p, start), isNotNull);
      final left = planWithoutSkipped(p, {'wasdroger'});
      expect(left.battery, isNotNull);
      expect(left.battery!.runs, isEmpty);
      expect(eveningBatteryLine(left, start), isNull);
      // The sun run stays.
      expect(left.runs.single.appliance.id, 'wasmachine');
    });

    test('skipping the washer keeps the battery, the heat pump, the house',
        () {
      final p = plan();
      final start = p.battery!.runs.single.startUtc;
      final left = planWithoutSkipped(p, {'wasmachine'});
      expect(left.runs, isEmpty);
      expect(left.battery, same(p.battery));
      expect(left.heatingKw, 0.4);
      expect(left.houseDeltaKw, 0.1);
      expect(eveningBatteryLine(left, start), isNotNull);
    });
  });

  group('D3 how old a forecast may be for times', () {
    test('a normal world pack keeps the next morning and evening', () {
      // Tokyo: the 12Z run of yesterday, fetched 20.75 h later; tomorrow
      // 07:30 JST is 34.5 h after the run, 13.75 h after the fetch.
      final run = DateTime.utc(2026, 11, 20, 12);
      final fetched = DateTime.utc(2026, 11, 21, 8, 45);
      expect(
          forecastTooOldAt(DateTime.utc(2026, 11, 21, 22, 30),
              fetchedUtc: fetched, runUtc: run),
          isFalse);
      // C41 stays: a pack already 29 h old at the fetch loses its times
      // from 48 h after its run, not 30 h after the fetch.
      final oldRun = fetched.subtract(const Duration(hours: 29));
      expect(
          forecastTooOldAt(oldRun.add(const Duration(hours: 49)),
              fetchedUtc: fetched, runUtc: oldRun),
          isTrue);
      // And 30 h after the fetch is too old, run or not.
      expect(
          forecastTooOldAt(fetched.add(const Duration(hours: 31)),
              fetchedUtc: fetched),
          isTrue);
      expect(forecastTooOldAt(fetched, fetchedUtc: null), isFalse);
    });

    test('a morning set ahead from a fresh pack has its times', () async {
      await setUpPhone();
      final s = settings();
      final now = DateTime(2027, 6, 14, 9, 0);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final byDay = groupByLocalDay(await forecast(s, now));
        final week =
            buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
        final fetched = placeToUtc(now);
        final out = aheadMessages(s, byDay, week,
            now: now,
            firstDay: DateTime(2027, 6, 15),
            fetchedUtc: fetched,
            runUtc: fetched.subtract(const Duration(hours: 20)),
            lockAtUtc: null,
            nudgedBefore: const {});
        final first = out.firstWhere((m) => m.day == DateTime(2027, 6, 15));
        expect(first.title, isNot(S.vooruitTitel));
      });
    });
  });

  group('D4 a shown message stays', () {
    test('tomorrow withdrawn while today shows on the same id', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      phone.deliver(1);
      // 08:00: tomorrow's message now waits on id 1 too.
      await run(s, DateTime(2027, 6, 15, 8, 0));
      expect(payloadDay(phone.pending[1]), '2027-06-16');
      expect(phone.active.containsKey(1), isTrue);
      // 12:00: nothing for tomorrow (switched off): the waiting one goes,
      // today's shown one comes back.
      await run(s..morningNotification = false, DateTime(2027, 6, 15, 12, 0));
      expect(phone.pending.containsKey(1), isFalse);
      expect(payloadDay(phone.active[1]), '2027-06-15');
    });

    test('a message set ahead that shows keeps its id', () async {
      await setUpPhone();
      AheadMessage msg(int day) => AheadMessage(
          day: DateTime(2027, 6, day), title: 'Zon $day', body: 'b');
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 13, 18)), () async {
        await scheduleAheadMessages([msg(15), msg(16)], hour: 7, minute: 30);
      });
      final tuesday = phone.pending.entries
          .firstWhere((e) => payloadDay(e.value) == '2027-06-15')
          .key;
      phone.deliver(tuesday);
      for (final h in [9, 12]) {
        await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, h)), () async {
          await scheduleAheadMessages([msg(16), msg(17)],
              hour: 7, minute: 30);
        });
        expect(phone.active.containsKey(tuesday), isTrue, reason: '$h:00');
        expect(phone.pending.containsKey(tuesday), isFalse, reason: '$h:00');
      }
      // A tap on its button answers in its own place.
      final p = MessagePayload.decode(
          phone.active[tuesday]!['payload'] as String?)!;
      expect(p.id, tuesday);
    });

    test('an away period from tomorrow keeps today\'s late message',
        () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(payloadDay(phone.pending[1]), '2027-06-15');
      // 07:45: not shown yet (the phone sleeps); away from tomorrow.
      s
        ..awayFrom = '2027-06-16'
        ..awayUntil = '2027-06-20';
      await run(s, DateTime(2027, 6, 15, 7, 45));
      expect(payloadDay(phone.pending[1]), '2027-06-15');
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isTrue);
    });

    test('quiet by themselves: the days are given back', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isTrue);
      final prefs = SharedPreferencesAsync();
      // Opened long ago, five messages since: quiet by themselves.
      await prefs.setString(
          NudgeLog.openedKey, DateTime(2027, 6, 1).toIso8601String());
      for (var d = 2; d <= 6; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 7, 30));
      }
      await run(s, DateTime(2027, 6, 14, 18, 0));
      expect(phone.pending.containsKey(1), isFalse);
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isFalse);
    });
  });

  group('D5 start messages set ahead', () {
    test('a record whose message was taken away does not "come"', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final msg = AheadMessage(
          day: DateTime(2027, 6, 15),
          title: 't',
          body: 'b',
          atUtc: DateTime.utc(2027, 6, 15, 8));
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 18)), () async {
        await keepStartsAhead([msg],
            today: DateTime(2027, 6, 14), firstDay: DateTime(2027, 6, 15));
      });
      expect(await startAheadSetFor(DateTime(2027, 6, 15)), isTrue);
      // The day's own run at 05:30 takes it away (firstDay tomorrow).
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 3, 30)),
          () async {
        await keepStartsAhead(const [],
            today: DateTime(2027, 6, 15), firstDay: DateTime(2027, 6, 16));
      });
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 9)), () async {
        expect(await cameAheadOn(DateTime(2027, 6, 15)), isFalse);
      });
    });

    test('one that came stays; future ones go with a withdraw', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await SharedPreferencesAsync().setString(
          startAheadKey,
          jsonEncode({
            '2027-06-15': '2027-06-15T08:00:00.000Z',
            '2027-06-16': '2027-06-16T08:00:00.000Z',
          }));
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 9)), () async {
        await dropFutureStartsAhead();
        expect(await cameAheadOn(DateTime(2027, 6, 15)), isTrue);
        expect(await startAheadSetFor(DateTime(2027, 6, 16)), isFalse);
      });
    });
  });

  group('D6 the price evening and the evening\'s own record', () {
    test('moving the evening time earlier keeps tonight\'s message',
        () async {
      await setUpPhone();
      final day = DateTime(2027, 6, 15);
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 19))),
          () async {
        // Tonight's price evening planned at 21:00; moved to 20:00.
        await NudgeLog.plannedAt(day, DateTime(2027, 6, 15, 21, 0));
        expect(await priceMorningCovers(day, 20, 0), isFalse);
        // A morning message the phone holds for that day does cover it.
        await Notifications.scheduleMorning(
            title: 't', body: 'b', hour: 19, minute: 30, day: day);
        expect(await priceMorningCovers(day, 20, 0), isTrue);
      });
    });
  });

  group('D7 "Liever geen meldingen" means none', () {
    test('with panels "Nu goedkoop" and the low-price message go off too',
        () {
      final s = settings()
        ..cheapNowNotification = true
        ..priceAlert = true;
      expect(messagesOn(s), isTrue);
      allMessagesOff(s);
      expect(s.morningNotification, isFalse);
      expect(s.cheapNowNotification, isFalse);
      expect(s.priceAlert, isFalse);
      expect(messagesOn(s), isFalse);
    });
  });

  group('D10 the messages set ahead', () {
    test('one shown late goes when its time is over (Android)', () async {
      await setUpPhone();
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 13, 18)), () async {
        await scheduleAheadMessages([
          AheadMessage(
              day: DateTime(2027, 6, 14),
              title: 'Zon',
              body: 'b',
              expiresUtc: DateTime.utc(2027, 6, 14, 13)),
        ], hour: 7, minute: 30);
      });
      final id = phone.pending.keys.single;
      // The phone was off: shown on Monday at 09:00.
      phone.deliver(id);
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
        expect(await Notifications.clearExpired(), 1);
      });
      expect(phone.active.containsKey(id), isFalse);
    });

    // Fixer 23: "Zet nu aan" and "Nu goedkoop" shown late go too.
    test('a start or cheap-now message shown late goes when over', () async {
      await setUpPhone();
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 6)), () async {
        await Notifications.scheduleStartNudge(
            title: 'Zet nu aan',
            body: 'b',
            atUtc: DateTime.utc(2027, 6, 14, 9),
            run: 'washer',
            expiresUtc: DateTime.utc(2027, 6, 14, 11));
        await Notifications.scheduleCheapNow(
            title: 'Nu goedkoop',
            body: 'b',
            atUtc: DateTime.utc(2027, 6, 14, 10),
            expiresUtc: DateTime.utc(2027, 6, 14, 12));
      });
      final ids = phone.pending.keys.toList();
      expect(ids, hasLength(2));
      // The phone was off: both shown at its restart, after their end.
      for (final id in ids) {
        phone.deliver(id);
      }
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 11, 30)),
          () async {
        // The start message is over; "Nu goedkoop" not yet.
        expect(await Notifications.clearExpired(), 1);
      });
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 12, 30)),
          () async {
        expect(await Notifications.clearExpired(), 1);
      });
      for (final id in ids) {
        expect(phone.active.containsKey(id), isFalse);
      }
    });

    test('"De avond ervoor": evening messages are set ahead too', () async {
      await setUpPhone();
      final s = settings()
        ..morningNotification = false
        ..eveningNotification = true
        ..eveningHour = 20
        ..eveningMinute = 0
        // Timers that reach the next day's sun from the evening.
        ..timerMaxAheadHours = 24;
      expect(s.notifyWhen, NotifyWhen.evening);
      // 18:00: tonight's 20:00 message is the regular one; tomorrow
      // evening's (about the 16th) is within the forecast's 30 h.
      final now = DateTime(2027, 6, 14, 18, 0);
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        final byDay = groupByLocalDay(await forecast(s, now));
        final week =
            buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
        final decided = <DateTime, MorningWhy>{};
        final out = aheadMessages(s, byDay, week,
            now: now,
            firstDay: DateTime(2027, 6, 15),
            fetchedUtc: placeToUtc(now),
            lockAtUtc: null,
            nudgedBefore: const {},
            decided: decided,
            eveningFrom: DateTime(2027, 6, 15));
        final evenings = out.where((m) => m.evening).toList();
        expect(evenings, isNotEmpty);
        for (final m in evenings) {
          final at = placeTime(m.atUtc!);
          expect(at.hour, 20);
          expect(sameDate(at, DateTime(m.day.year, m.day.month, m.day.day - 1)),
              isTrue);
          expect(decided[m.day], MorningWhy.planned);
        }
        // Not tonight's: that one is the regular evening message.
        expect(evenings.any((m) => m.day == DateTime(2027, 6, 15)), isFalse);
        // Without [eveningFrom] nothing in the evening, as before.
        expect(
            aheadMessages(s, byDay, week,
                    now: now,
                    firstDay: DateTime(2027, 6, 15),
                    fetchedUtc: placeToUtc(now),
                    lockAtUtc: null,
                    nudgedBefore: const {})
                .where((m) => m.evening),
            isEmpty);
      });
    });
  });

  group('D28 the evening run for tomorrow\'s hourly prices', () {
    test('as late as the lead allows', () {
      for (final j in [0, 15, 29]) {
        final r = nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30,
            eveningJitter: j,
            eveningHour: 21,
            eveningMinute: 0,
            latePrices: true);
        expect(r.evening.isAfter(DateTime(2027, 6, 15, 20, 15)), isTrue);
        expect(r.evening.isAfter(DateTime(2027, 6, 15, 20, 45)), isFalse);
      }
      // Without hourly prices: the usual 17:45.
      expect(
          nextRunTimes(DateTime(2027, 6, 15, 6), 7, 30,
                  eveningHour: 21, eveningMinute: 0)
              .evening,
          DateTime(2027, 6, 15, 17, 45));
    });
  });

  group('D57 a day away never wins the budget', () {
    test('the last day home gets the slot, not the sunnier day away',
        () async {
      final s = settings(rhythm: 'some');
      final now = DateTime(2027, 6, 18, 5, 0); // a Friday
      final byDay = groupByLocalDay(
          await forecast(s, now, clouds: [1.0, 0.75, 1.0, 1.0, 1.0, 1.0]));
      final home =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      expect(home.days[1].blockKwh, lessThan(home.days[2].blockKwh));
      expect(
          worthNudge(home, 0,
              perWeek: s.nudgeRhythm.perWeek, nudgedLastSixDays: 2),
          isFalse);
      s
        ..awayFrom = '2027-06-19'
        ..awayUntil = '2027-06-25';
      final away =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      expect(
          worthNudge(away, 0,
              perWeek: s.nudgeRhythm.perWeek, nudgedLastSixDays: 2),
          isTrue);
    });
  });

  group('D70 "Elke zonnige dag" and the steady sun', () {
    // The test weather is the same every day: a steady streak.
    setUp(() => debugSteadySunOff = false);
    tearDown(() => debugSteadySunOff = true);

    test('every sunny day: no steady quiet', () async {
      await setUpPhone();
      final s = settings();
      for (var d = 14; d <= 18; d++) {
        await run(s, DateTime(2027, 6, d, 17, 50));
        expect(payloadDay(phone.pending[1]), '2027-06-${d + 1}',
            reason: 'evening of $d June');
        phone.deliver(1);
      }
    });

    test('other rhythms: the quiet day says why', () async {
      await setUpPhone();
      final s = settings(rhythm: 'some');
      final whys = <MorningWhy>{};
      for (var d = 14; d <= 18; d++) {
        await run(s, DateTime(2027, 6, d, 17, 50));
        final r = (await MorningWhyLog.load())[isoDay(DateTime(2027, 6, d + 1))];
        if (r != null) whys.add(r.why);
        if (phone.pending.containsKey(1)) phone.deliver(1);
      }
      expect(whys, contains(MorningWhy.steady));
    });

    test('the steady quiet has its own reason and text', () {
      final day = DateTime(2027, 6, 15);
      final lines = dayLines({isoDay(day): (why: MorningWhy.steady, at: null)},
          DateTime(2027, 6, 16, 9));
      expect(lines.single.note, DayNote.steady);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.meldingDag(DayNote.steady, ''),
            isNot(S.meldingDag(DayNote.rhythm, '')),
            reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('D78 a change in Settings moves the background runs', () {
    test('registered again only when what they depend on changed', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = settings();
      final prefs = SharedPreferencesAsync();
      // Nothing registered on record: nothing done here.
      await reRegisterIfChanged(s);
      expect(await prefs.getString('registered_for_v1'), isNull);
      // Registered for another time: registered again (and noted).
      await prefs.setString('registered_for_v1', 'een andere tijd');
      await reRegisterIfChanged(s);
      expect(await prefs.getString('registered_for_v1'),
          isNot('een andere tijd'));
      expect((await recentErrors()).where((e) => e.contains('fg.schedule')),
          isEmpty);
    });
  });

  group('D85 only "Nu goedkoop" on', () {
    Diagnostics diag(Settings s, {bool allowed = true}) => Diagnostics(
          app: const SystemInfo(
              versionName: '1.0.5',
              versionCode: 60,
              android: '15',
              sdk: 35,
              device: 'x'),
          settings: s,
          notificationsAllowed: allowed,
          batteryUnrestricted: true,
          morningScheduled: false,
          lastForecastUtc: null,
          lastBackgroundRunUtc: null,
        );

    Settings onlyCheapNow() => settings()
      ..morningNotification = false
      ..eveningNotification = false
      ..cheapNowNotification = true;

    test('the help names the permission, not "off"', () {
      final p = notificationProblem(diag(onlyCheapNow(), allowed: false),
          nowUtc: utcNow())!;
      expect(p.text, S.checkToestemming(false));
    });

    test('Today says the phone blocks it', () {
      phoneBlocksMessages.value = true;
      expect(messagesOffLineDue(onlyCheapNow()), isTrue);
      phoneBlocksMessages.value = false;
    });
  });
}
