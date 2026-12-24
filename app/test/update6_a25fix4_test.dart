// a25fix4 (25-expert logic audit, 22 November 2026): messages and widget.
// Each test failed before its fix.
import 'dart:convert';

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
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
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

Settings utrecht({String rhythm = 'some'}) => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': rhythm,
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<void> run(Settings s, DateTime now, {List<double>? clouds}) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true, fetchedUtc: placeToUtc(now));
    });

String dayOf(Map<Object?, Object?> v) =>
    MessagePayload.decode(v['payload'] as String?)!.day;

Set<String> pendingDays() => {for (final v in phone.pending.values) dayOf(v)};

void deliverUpTo(String day) {
  for (final id in phone.pending.keys.toList()) {
    if (dayOf(phone.pending[id]!).compareTo(day) <= 0) phone.deliver(id);
  }
}

DateTime u(int d, int h, [int m = 0]) => DateTime.utc(2027, 3, d, h, m);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('background', () {
    test('background-1: ahead mornings that came count for the rhythm',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await setUpPhone();
      final s = utrecht();
      await run(s, DateTime(2027, 6, 14, 9));
      deliverUpTo('2027-06-16');
      await run(s, DateTime(2027, 6, 16, 9));
      final days = {
        for (final v in phone.active.values) dayOf(v),
        ...pendingDays(),
      }.where((d) =>
          d.compareTo('2027-06-15') >= 0 && d.compareTo('2027-06-21') <= 0);
      expect(days.length, lessThanOrEqualTo(3), reason: '$days');
      // The ahead message for Wednesday that came is a nudged day.
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 6, 16, 9))),
          () async =>
              expect(await NudgeLog.has(DateTime(2027, 6, 16)), isTrue));
    });

    test('background-3: no second morning message after the time moved',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await setUpPhone();
      final s = utrecht(rhythm: 'every');
      await run(s, DateTime(2027, 6, 14, 9));
      expect(pendingDays(), contains('2027-06-16'));
      deliverUpTo('2027-06-16');
      s
        ..notifyHour = 9
        ..notifyMinute = 0;
      await run(s, DateTime(2027, 6, 16, 8));
      final id1 = phone.pending[1];
      expect(id1 == null ? null : dayOf(id1), isNot('2027-06-16'));
    });

    test('background-2: no ahead days inside the steady-sun streak',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      debugSteadySunOff = false;
      addTearDown(() => debugSteadySunOff = true);
      await setUpPhone();
      final s = utrecht();
      await run(s, DateTime(2027, 6, 14, 9));
      expect(await NudgeLog.steadyStreak(), '2027-06-15|600|1080');
      final inside = pendingDays().where((d) =>
          d.compareTo('2027-06-16') >= 0 && d.compareTo('2027-06-19') <= 0);
      expect(inside, isEmpty);
    });

    test('background-4: the moved price morning message keeps out of the '
        'quiet hours', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          hasPanels: false,
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          applianceIds: {'wasmachine'},
          timersConfirmed: true)
        ..quietHours = true
        ..quietFromHour = 11
        ..quietToHour = 19;
      final d = DateTime(2026, 11, 16);
      final at = widgetAnchorUtc(d, 7, 30);
      final price = pricePlan(s, d, nowUtc: at, isToday: true)!;
      final asDay = pricePlanAsDay(price, s);
      // Without the quiet hours it waits until the timer reaches (18:00).
      expect(placeTime(priceMorningAt(asDay, at)).hour, 18);
      final comes =
          placeTime(priceMorningAt(asDay, at, quiet: s.quietRange));
      expect(s.quietRange!.containsWall(comes), isFalse, reason: '$comes');
      expect(comes.hour, 19);
    });

    test('background-5: no Sunday message inside the quiet hours', () async {
      weekMessageEnabled = true;
      addTearDown(() => weekMessageEnabled = kWeekMessage);
      await setUpPhone();
      final now = DateTime(2027, 10, 3, 16, 50);
      final clouds = [0.4, 0.4, 0.4, 1.0, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4];
      final s = Settings.fromJson({
        'placeName': 'Utrecht',
        'lat': 52.1,
        'lon': 5.1,
        'morningNotification': true,
        'eveningNotification': true,
        'nudgeRhythm': 'every',
        'weekMessage': true,
      })
        ..notifyHour = 7
        ..notifyMinute = 30
        ..eveningHour = 17
        ..eveningMinute = 0;
      await run(s, now, clouds: clouds);
      expect(phone.pending.containsKey(3), isTrue,
          reason: 'without quiet hours the Sunday message comes');
      await setUpPhone();
      s
        ..quietHours = true
        ..quietFromHour = 12
        ..quietToHour = 20;
      await run(s, now, clouds: clouds);
      expect(phone.pending.containsKey(3), isFalse);
    });
  });

  group('widget', () {
    List<PriceHour> hours(int day) => [
          for (var h = 0; h < 24; h++)
            PriceHour(
                startUtc: placeToUtc(DateTime(2026, 11, day, h)),
                endUtc: placeToUtc(DateTime(2026, 11, day, h + 1)),
                mean: h >= 11 && h < 15 ? 40.0 : 180.0,
                rank: h >= 11 && h < 15
                    ? PriceRank.cheap
                    : (h >= 17 && h < 21
                        ? PriceRank.expensive
                        : PriceRank.normal))
        ];

    test('widget-1: hourly prices, cheap tomorrow midday: tomorrow has a '
        'slot', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          hasPanels: false,
          dynamicContract: true,
          applianceIds: {'wasmachine', 'vaatwasser'},
          timersConfirmed: true);
      final wall = DateTime(2026, 11, 18, 20);
      await withClock(Clock.fixed(placeToUtc(wall)), () async {
        await Access.startTrialIfNeeded();
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(2026, 11, 17),
                cloudFactorPerDay: List.filled(5, 0.05))
            .forecast(latitude: s.lat, longitude: s.lon, days: 5);
        await ForecastCache(
                fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
            .save();
        await syncWidgetForTest(s, groupByLocalDay(steps), wall,
            prices: [hours(18), hours(19)]);
        final p = await SharedPreferences.getInstance();
        expect(p.getString('zn_tomorrow_until'), isNotNull,
            reason: 'no tomorrow slot');
        final raw = p.getKeys().where((k) => k.contains('tomorrow')).map(
            (k) => '$k=${p.get(k)}');
        final all = raw.join('\n');
        expect(all, contains(S.prijsGoedkoopTitel('11:00–15:00', isToday: true)));
        expect(all, contains(S.prijsGoedkoopTitel('11:00–15:00', isToday: false)));
        final items =
            jsonDecode(p.getString('zn_tomorrow_items')!) as List;
        expect(items, isNotEmpty);
        for (final e in items) {
          expect('${(e as Map)['time']}', isNot(startsWith(S.morgenTijd('').trim())),
              reason: 'no "morgen" before the time on tomorrow\'s own slot');
        }
      });
    });

    test('widget-2: "Vandaag niet" keeps another run\'s start message, and '
        'undo brings back its own', () async {
      DateTime at(int h, [int m = 0]) =>
          placeToUtc(DateTime(2027, 6, 15, h, m));
      await withClock(Clock.fixed(at(7, 35)), () async {
        await setUpPhone();
        final s = Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'morningNotification': true,
        })
          ..applianceIds = {'wasmachine', 'wasdroger'};
        await s.save();
        await Access.startTrialIfNeeded();
        await Notifications.scheduleStartNudge(
            title: 'Wasdroger: zet hem nu aan',
            body: 'b',
            atUtc: at(14),
            run: 'wasdroger');
        expect(phone.pending.containsKey(6), isTrue);
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine'],
            timers: ['wasmachine'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: zet de timer op 4 uur.',
            skip: true);
        expect(await handleSkipAction(p), ['wasmachine']);
        expect(phone.pending.containsKey(6), isTrue,
            reason: 'the dryer is still planned');
        // The dryer itself left alone: its start message goes, and an
        // undo brings it back.
        const q = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasdroger'],
            title: 'Vandaag zonnig',
            body: 'Wasdroger: start om 14:00.',
            skip: true);
        expect(await handleSkipAction(q), ['wasdroger']);
        expect(phone.pending.containsKey(6), isFalse);
        expect(
            await handleMessageUndo(
                q.withUndo(MessagePayload.undoSkip), MessagePayload.undoSkip,
                syncTimeout: Duration.zero),
            isTrue);
        expect((await DaySkips.load(DateTime(2027, 6, 15))).containsKey('wasdroger'),
            isFalse);
        expect(phone.pending.containsKey(6), isTrue,
            reason: 'the start message is back');
        expect(dayOf(phone.pending[6]!), '2027-06-15');
      });
    });

    test('widget-3: a third run gets the widget button; shortcuts keep two',
        () {
      const washer = Appliance(
          id: 'wasmachine',
          peakKw: 2,
          programDuration: Duration(minutes: 112),
          peakDuration: Duration(minutes: 12),
          timerKind: TimerKind.readyIn);
      const dish = Appliance(
          id: 'vaatwasser',
          peakKw: 2,
          programDuration: Duration(minutes: 150),
          peakDuration: Duration(minutes: 20),
          timerKind: TimerKind.startIn);
      const dryer = Appliance(
          id: 'wasdroger',
          peakKw: 2.5,
          programDuration: Duration(minutes: 120),
          peakDuration: Duration(minutes: 60),
          timerKind: TimerKind.none);
      DateTime at(int h, [int m = 0]) =>
          placeToUtc(DateTime(2026, 6, 10, h, m));
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: at(10),
        windowEndUtc: at(17),
        maxSurplusKw: 4,
        runs: [
          PlannedRun(appliance: washer, startUtc: at(10)),
          PlannedRun(appliance: dish, startUtc: at(12)),
          PlannedRun(appliance: dryer, startUtc: at(14)),
        ],
      );
      final acts = runActionsFor(
          today: plan, localToday: DateTime(2026, 6, 10), nowUtc: at(7));
      expect(acts.map((a) => a.applianceId), contains('wasdroger'));
      final cuts = shortcutsFor(
          today: plan,
          localToday: DateTime(2026, 6, 10),
          nowUtc: at(7),
          unlocked: true);
      expect({for (final c in cuts) c.id}.where((id) => id.startsWith('aan_')),
          hasLength(2));
    });
  });

  group('texts', () {
    setUp(() => usePlaceZone('UTC'));

    test('texts-3: the price evening message leads with the timer to set',
        () {
      final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);
      final dish = Appliance.dishwasher
          .copyWith(maxTimerAhead: const Duration(hours: 24));
      final price = PricePlan(runs: [
        CheapRun(['wasmachine'], u(10, 23), u(11, 1)),
        CheapRun(['vaatwasser'], u(11, 1), u(11, 3, 30), overnight: true),
      ], cheapWindow: (fromUtc: u(10, 23), toUtc: u(11, 7)));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: u(10, 23),
          windowEndUtc: u(11, 7),
          maxSurplusKw: 0,
          runs: [
            PlannedRun(appliance: washer, startUtc: u(10, 23)),
            PlannedRun(appliance: dish, startUtc: u(11, 1)),
          ]);
      final ev = buildPriceEveningMessage(price, plan, u(10, 21))!;
      expect(ev.body, startsWith(S.applianceName('vaatwasser')));
      expect(ev.body, contains(S.zetTimerOp('').split(' ').first.toLowerCase()));
    });

    test('texts-4: the price line has the sun line\'s finish; the evening '
        'no-timer line too', () {
      final dish = Appliance.dishwasher.copyWith(
          timerKind: TimerKind.startIn,
          timerStep: const Duration(hours: 1),
          maxTimerAhead: const Duration(hours: 24));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: u(10, 10),
          windowEndUtc: u(10, 15),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: dish, startUtc: u(10, 11))]);
      final v = runViews(plan, u(10, 7, 30)).first;
      final sentence = runSentence(v);
      expect(sentence.after, contains('Klaar rond'));
      final sun = buildMorningMessage(plan, u(10, 7, 30))!;
      expect(sun.body, startsWith(sentence.after));
      final price = PricePlan(
          runs: [CheapRun(['vaatwasser'], u(10, 11), u(10, 13, 30))],
          cheapWindow: (fromUtc: u(10, 11), toUtc: u(10, 15)));
      final pm = buildPriceMorningMessage(price, plan, u(10, 7, 30))!;
      expect(pm.body, contains(sentence.after));
      // The evening sun message for a run without a timer.
      final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);
      final tomorrow = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: u(11, 10),
          windowEndUtc: u(11, 15),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: washer, startUtc: u(11, 11))]);
      final ev = buildEveningMessage(tomorrow, u(10, 20))!;
      final ready = round5(u(11, 11).add(washer.programDuration));
      expect(ev.body, contains(S.klaarRondZin(clockAt(ready))));
    });

    test('texts-5: timer not known and late: the same finish for every kind',
        () {
      final afters = <String>{};
      final bodies = <String>{};
      for (final k in [TimerKind.startIn, TimerKind.readyIn, TimerKind.none]) {
        final a = Appliance.washer
            .copyWith(timerKind: k, timerStep: const Duration(hours: 1));
        final plan = DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: u(10, 10),
            windowEndUtc: u(10, 15),
            maxSurplusKw: 3,
            runs: [PlannedRun(appliance: a, startUtc: u(10, 10))]);
        final v = runViews(plan, u(10, 10, 20)).first;
        afters.add(runSentence(v, unknownTimer: true).after);
        final price = PricePlan(
            runs: [CheapRun(['wasmachine'], u(10, 10), u(10, 12))],
            cheapWindow: (fromUtc: u(10, 10), toUtc: u(10, 15)));
        bodies.add(
            buildPriceMorningMessage(price, plan, u(10, 10, 20), unknownAll: true)!
                .body);
      }
      expect(afters, hasLength(1));
      expect(afters.single, isNotEmpty);
      expect(bodies, hasLength(1), reason: '$bodies');
      expect(bodies.single, contains(afters.single));
    });

    test('texts-7: the cheapest line joins in the language\'s own way', () {
      useLanguage(AppLanguage.ja);
      addTearDown(() => useLanguage(AppLanguage.nl));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: u(10, 10),
          windowEndUtc: u(10, 15),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: Appliance.washer, startUtc: u(10, 11))]);
      final m = buildMorningMessage(plan, u(10, 7, 30), cheapLine: 'X')!;
      expect(m.body, endsWith('X。'));
      expect(m.body, isNot(contains(' X')));
    });
  });
}
