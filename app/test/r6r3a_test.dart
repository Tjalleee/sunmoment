// Review 6, round 3 (R3-A): notifications, background, widget.
// - the widget's finish time agrees with the morning message;
// - §1.1 edge: a message time moved to a time that has passed;
// - §5.3 "Ongedaan maken" and §5.4 "Vandaag niet" in the message;
// - §5.6 the nudge at the start moment; §5.7 "De zon is terug";
// - §5.9 the message times; §5.10 the help per phone brand.
import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart'
    show frozenExpectedKwh, planFor;
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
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

Future<List<WeatherStep>> forecast(Settings s, DateTime day) =>
    FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);

Future<void> run(Settings s, DateTime now) =>
    withClock(Clock.fixed(placeToUtc(now)), () async {
      final byDay = groupByLocalDay(await forecast(s, now));
      final week =
          buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
    });

String? bodyOf(int id) => phone.pending[id]?['body'] as String?;

/// A washing machine with a "ready in" timer in whole hours.
const wholeHourWasher = Appliance(
  id: 'wasmachine',
  peakKw: 2.0,
  programDuration: Duration(hours: 2),
  peakDuration: Duration(minutes: 12),
  timerKind: TimerKind.readyIn,
  timerStep: Duration(hours: 1),
);

DayPlan planAt(DateTime start, {Appliance a = wholeHourWasher}) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(start.year, start.month, start.day, 8, 30)),
        windowEndUtc: placeToUtc(DateTime(start.year, start.month, start.day, 15)),
        maxSurplusKw: 3,
        runs: [PlannedRun(appliance: a, startUtc: placeToUtc(start))]);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the widget and the morning message say the same finish', () {
    final day = DateTime(2027, 6, 15);
    // Planned 08:50–10:50; a timer in whole hours set at 07:30 gives 11:30.
    // Built inside the tests: the roof's zone is set in setUp.
    late DayPlan plan;
    late DateTime notify;
    setUp(() {
      plan = planAt(DateTime(2027, 6, 15, 8, 50));
      notify = widgetAnchorUtc(day, 7, 30);
    });

    test('the case of the review: 11:30 on both, not 10:50', () {
      final msg = buildMorningMessage(plan, notify)!;
      expect(msg.body, contains('Klaar rond 11:30'));
      final w = widgetDay(plan, day,
          nowUtc: placeToUtc(DateTime(2027, 6, 15, 5, 15)),
          anchorUtc: notify)!;
      expect(w.runs.single.time, S.widgetKlaar('11:30'));
      expect(w.line, 'Wasmachine klaar 11:30');
    });

    test('it stays the same for hours: the evening before, at night, '
        'at the message, and until the planned start', () {
      for (final now in [
        DateTime(2027, 6, 14, 18),
        DateTime(2027, 6, 15, 0, 30),
        DateTime(2027, 6, 15, 7, 30),
        DateTime(2027, 6, 15, 8, 5),
        DateTime(2027, 6, 15, 8, 45),
      ]) {
        final w = widgetDay(plan, day,
            nowUtc: placeToUtc(now), anchorUtc: notify)!;
        expect(w.runs.single.time, S.widgetKlaar('11:30'), reason: '$now');
      }
    });

    test('every message time: the widget has the message\'s clock time', () {
      // core batch (P054-1): from 08:35 the run is "zet hem nu aan".
      for (var m = 5 * 60; m <= 8 * 60 + 30; m += 15) {
        final at = widgetAnchorUtc(day, m ~/ 60, m % 60);
        final body = buildMorningMessage(plan, at)!.body;
        final w = widgetDay(plan, day,
            nowUtc: placeToUtc(DateTime(2027, 6, 15, 4)), anchorUtc: at)!;
        final clock = w.runs.single.time.replaceFirst('klaar ', '');
        expect(body, contains('Klaar rond $clock'), reason: '$m');
      }
    });

    test('a message time after the planned start, or no anchor: the planned '
        'finish, as before', () {
      final now = placeToUtc(DateTime(2027, 6, 15, 6));
      expect(
          widgetDay(plan, day,
                  nowUtc: now, anchorUtc: widgetAnchorUtc(day, 9, 0))!
              .runs
              .single
              .time,
          S.widgetKlaar('10:50'));
      expect(widgetDay(plan, day, nowUtc: now)!.runs.single.time,
          S.widgetKlaar('10:50'));
    });

    test('a clock-time timer (end time) and no timer keep the planned '
        'finish', () {
      for (final kind in [TimerKind.endTime, TimerKind.none]) {
        final a = Appliance(
            id: 'wasmachine',
            peakKw: 2,
            programDuration: const Duration(hours: 2),
            peakDuration: const Duration(minutes: 12),
            timerKind: kind);
        final w = widgetDay(planAt(DateTime(2027, 6, 15, 8, 50), a: a), day,
            nowUtc: placeToUtc(DateTime(2027, 6, 15, 6)), anchorUtc: notify)!;
        // R5-B (user test, widget): without a timer the widget names
        // the planned start, as Today and the message do.
        expect(
            w.runs.single.time,
            kind == TimerKind.none
                ? S.widgetStart('08:50')
                // update 4 (u4plan, #13): an end time on the half hour.
                : S.widgetKlaar('11:00'),
            reason: '$kind');
      }
    });

    test('the timer does not reach yet at the message time: the planned '
        'finish', () {
      const a = Appliance(
          id: 'wasmachine',
          peakKw: 2,
          programDuration: Duration(hours: 2),
          peakDuration: Duration(minutes: 12),
          timerKind: TimerKind.readyIn,
          timerStep: Duration(hours: 1),
          maxTimerAhead: Duration(hours: 3));
      final w = widgetDay(planAt(DateTime(2027, 6, 15, 12, 50), a: a), day,
          nowUtc: placeToUtc(DateTime(2027, 6, 15, 6)), anchorUtc: notify)!;
      expect(w.runs.single.time, S.widgetKlaar('14:50'));
    });

    test('without panels: read at the moment the message really comes',
        () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      final d = DateTime(2026, 11, 16);
      final at = widgetAnchorUtc(d, 7, 30);
      final price = pricePlan(s, d, nowUtc: at, isToday: true)!;
      final asDay = pricePlanAsDay(price, s);
      final comes = priceMorningAt(asDay, at);
      final body = buildPriceMorningMessage(price, asDay, comes)!.body;
      final w = priceWidgetDay(price, s, d,
          isToday: true, nowUtc: at, anchorUtc: at)!;
      final clock = w.runs.first.time.replaceFirst('klaar ', '');
      expect(body, contains(clock));
    });
  });

  group('§1.1 edge: the message time moved to a time that has passed', () {
    test('07:30 → 05:30 at 06:00: the old message with last night\'s plan '
        'no longer comes', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(phone.at(1), '2027-06-15T07:30:00');
      await run(s..notifyHour = 5..notifyMinute = 30,
          DateTime(2027, 6, 15, 6, 0));
      // Nothing waits for today any more; the next one is tomorrow 05:30.
      expect(phone.at(1), '2027-06-16T05:30:00');
      expect(await Notifications.pendingMorningDay(), '2027-06-16');
      // And a later run today keeps it so.
      await run(s, DateTime(2027, 6, 15, 12, 0));
      expect(phone.at(1), '2027-06-16T05:30:00');
    });

    test('switched to a time still ahead: follows as before', () async {
      await setUpPhone();
      final s = settings();
      await run(s, DateTime(2027, 6, 14, 17, 50));
      await run(s..notifyHour = 6..notifyMinute = 30,
          DateTime(2027, 6, 15, 6, 0));
      expect(phone.at(1), '2027-06-15T06:30:00');
    });

    test('without panels: a message that waits for the timer stays, made '
        'again from the plan as it is now', () async {
      await setUpPhone();
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          applianceIds: {'wasmachine', 'vaatwasser'},
          timersConfirmed: true)
        ..morningNotification = true
        ..nudgeRhythm = NudgeRhythm.every
        ..notifyHour = 7
        ..notifyMinute = 30;
      // Monday 16 November 2026, 05:15: today's message waits until 13:00.
      await run(s, DateTime(2026, 11, 16, 5, 15));
      // (13:00 or a little later: when the first run's timer reaches.)
      final waits = phone.at(1)!;
      expect(waits, startsWith('2026-11-16T1'));
      expect(waits.compareTo('2026-11-16T12:00:00'), greaterThan(0));
      final before = bodyOf(1)!;
      final n = phone.count('zonedSchedule', 1);
      // 09:00: the next regular one is tomorrow's; today's stays, fresh.
      await run(s, DateTime(2026, 11, 16, 9, 0));
      expect(phone.at(1), waits);
      expect(bodyOf(1), before);
      expect(phone.count('zonedSchedule', 1), n + 1);
      // An appliance taken away at 10:00: the message follows.
      final first = before.split(':').first;
      final id = s
          .toAppliances()
          .firstWhere((a) => S.applianceName(a.id) == first)
          .id;
      await run(s..applianceIds = ({...s.applianceIds}..remove(id)),
          DateTime(2026, 11, 16, 10, 0));
      // Still today, when the other appliance's timer reaches.
      expect(phone.at(1), startsWith('2026-11-16T1'));
      expect(bodyOf(1), isNot(startsWith('$first:')));
    });
  });

  /// The Android buttons of a shown or waiting message.
  List<String> actionsOf(Map<Object?, Object?> args) => [
        for (final a
            in ((args['platformSpecifics'] as Map)['actions'] as List?) ??
                const [])
          (a as Map)['id'] as String
      ];

  Future<void> storeForecast(Settings s, DateTime today) async {
    final steps = await forecast(s, today);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
  }

  final day = DateTime(2027, 6, 15);
  MessagePayload shown(int id) =>
      MessagePayload.decode(phone.active[id]!['payload'] as String?)!;

  group('§5.3 and §5.4 the buttons of the morning message', () {
    test('two runs: their buttons and a last one "Vandaag niet"', () async {
      await setUpPhone();
      await run(settings(), DateTime(2027, 6, 14, 17, 50));
      final ids = actionsOf(phone.pending[1]!);
      expect(ids.length, 3);
      expect(ids.last, skipActionId);
      expect(ids.take(2).every((i) => applianceOfAction(i) != null), isTrue);
      final p = MessagePayload.decode(phone.pending[1]!['payload'] as String?)!;
      expect(p.skip, isTrue);
      expect(p.undo, isNull);
    });

    test('the payload keeps "Vandaag niet" and "Ongedaan maken"', () {
      const p = MessagePayload(
          kind: MessagePayload.morning,
          day: '2027-06-15',
          runs: ['vaatwasser'],
          skip: true,
          undo: 'wasmachine');
      final back = MessagePayload.decode(p.encode())!;
      expect(back.skip, isTrue);
      expect(back.undo, 'wasmachine');
      expect(back.withRuns(const []).undo, 'wasmachine');
      expect(back.withUndo(null).undo, isNull);
      // A message of an older version: neither.
      final old = MessagePayload.decode('{"k":"ochtend","d":"2027-06-15"}')!;
      expect(old.skip, isFalse);
      expect(old.undo, isNull);
    });

    test('iOS: the button set names both, in the user\'s words', () {
      final id = darwinCategoryId(['vaatwasser'], {'vaatwasser'},
          skip: true, undo: 'wasmachine');
      expect(id, 'sm|vaatwasser:t|!n|wasmachine:u');
      final c = darwinCategory(id)!;
      expect([for (final a in c.actions) a.identifier], [
        actionIdFor('vaatwasser'),
        skipActionId,
        widgetUndoActionId('wasmachine'),
      ]);
      expect(c.actions[1].title, S.vandaagNiet);
      expect(c.actions[2].title, S.ongedaanMaken);
      // The sets of before still read.
      expect(darwinCategory('sm|wasmachine:t|vaatwasser:a')!.actions.length, 2);
    });

    test('"Timer gezet", then "Ongedaan maken": the run is out of the log '
        'and the message is back with its buttons', () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        final p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: const ['wasmachine', 'vaatwasser'],
            timers: const ['wasmachine', 'vaatwasser'],
            title: 'Vandaag zonnig: 10:00–15:00',
            body: 'Wasmachine: Zet de timer op 4 uur.',
            untilMs: placeToUtc(DateTime(2027, 6, 15, 16)).millisecondsSinceEpoch,
            skip: true);
        expect(
            await handleRunAction(p, 'wasmachine', syncTimeout: Duration.zero),
            ActionOutcome.logged);
        expect((await SunLog.load()).isLogged(day, 'wasmachine'), isTrue);
        // One run left: its button, "Vandaag niet" and "Ongedaan maken".
        expect(actionsOf(phone.active[1]!), [
          actionIdFor('vaatwasser'),
          skipActionId,
          widgetUndoActionId('wasmachine'),
        ]);
        expect(phone.active[1]!['title'],
            startsWith(S.meldingGenoteerd('Wasmachine', timer: true)));
        final noted = shown(1);
        expect(noted.undo, 'wasmachine');
        expect(noted.runs, ['vaatwasser']);

        expect(
            await handleMessageUndo(noted, 'wasmachine',
                syncTimeout: Duration.zero),
            isTrue);
        final log = await SunLog.load();
        expect(log.isLogged(day, 'wasmachine'), isFalse);
        expect(log.lifetimeRuns ?? 0, 0);
        expect(
            (await SharedPreferences.getInstance()).getStringList('zn_done') ??
                const <String>[],
            isNot(contains('2027-06-15|wasmachine')));
        // The message as it was: both runs, its own text, no "Genoteerd".
        expect(actionsOf(phone.active[1]!), [
          actionIdFor('wasmachine'),
          actionIdFor('vaatwasser'),
          skipActionId,
        ]);
        expect(phone.active[1]!['body'], p.body);
        expect(shown(1).undo, isNull);
      });
    });

    test('"Ongedaan maken" while a housemate logged the same run: it stays '
        'done, no button back', () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine', 'vaatwasser'],
            timers: ['wasmachine', 'vaatwasser'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: Zet de timer op 4 uur.',
            skip: true);
        await handleRunAction(p, 'wasmachine', syncTimeout: Duration.zero);
        await SunLog.mergeHousemates({
          'abcd1234': ['2027-06-15|wasmachine']
        }, const {}, localToday: day);
        final noted = shown(1);
        expect(
            await handleMessageUndo(noted, 'wasmachine',
                syncTimeout: Duration.zero),
            isTrue);
        final log = await SunLog.load();
        expect(log.own, isNot(contains('2027-06-15|wasmachine')));
        expect(log.isLogged(day, 'wasmachine'), isTrue);
        // Only the run still open gets its button back.
        expect(actionsOf(phone.active[1]!),
            [actionIdFor('vaatwasser'), skipActionId]);
      });
    });

    test('the last run: "Genoteerd" alone has "Ongedaan maken" for a minute',
        () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine'],
            timers: ['wasmachine'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: Zet de timer op 4 uur.',
            skip: true);
        await handleRunAction(p, 'wasmachine', syncTimeout: Duration.zero);
        expect(actionsOf(phone.active[1]!), [widgetUndoActionId('wasmachine')]);
        expect(
            (phone.active[1]!['platformSpecifics'] as Map)['timeoutAfter'],
            60000);
        // A second tap notes nothing new: no way back for it.
        await handleRunAction(p, 'wasmachine', syncTimeout: Duration.zero);
        expect(actionsOf(phone.active[1]!), isEmpty);
        // "Genoteerd" alone stays 20 s since 4 Dec 2026 (was 8 s: too short
        // to read); the minute above is for the line with "Ongedaan maken".
        expect(
            (phone.active[1]!['platformSpecifics'] as Map)['timeoutAfter'],
            20000);
      });
    });

    test('"Vandaag niet": what is open is left alone, with a way back',
        () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine', 'vaatwasser'],
            timers: ['wasmachine', 'vaatwasser'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: Zet de timer op 4 uur.',
            skip: true);
        expect(await handleSkipAction(p), ['wasmachine', 'vaatwasser']);
        final skips = await DaySkips.load(day);
        expect(skips['wasmachine'], SkipKind.notToday);
        expect(skips['vaatwasser'], SkipKind.notToday);
        // Nothing counted.
        expect((await SunLog.load()).own, isEmpty);
        // One line, with "Ongedaan maken".
        // Fixer 24: it names both machines it left alone.
        expect(
            phone.active[1]!['body'],
            '${S.applianceName('wasmachine')}, '
            '${S.applianceName('vaatwasser')}: ${S.vandaagNiet}\n'
            '${S.vandaagNietUitleg}');
        expect(actionsOf(phone.active[1]!),
            [widgetUndoActionId(MessagePayload.undoSkip)]);
        // The next plan leaves them out of today's message.
        final left = shown(1);
        expect(left.undo, MessagePayload.undoSkip);

        expect(await handleMessageUndo(left, MessagePayload.undoSkip), isTrue);
        expect(await DaySkips.load(day), isEmpty);
        expect(actionsOf(phone.active[1]!), [
          actionIdFor('wasmachine'),
          actionIdFor('vaatwasser'),
          skipActionId,
        ]);
        expect(phone.active[1]!['body'], p.body);
      });
    });

    test('"Vandaag niet" after midnight: nothing left alone', () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 16, 0, 20))),
          () async {
        await setUpPhone();
        await settings().save();
        const p = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasmachine'],
            skip: true);
        expect(await handleSkipAction(p), isEmpty);
        expect(await DaySkips.load(DateTime(2027, 6, 16)), isEmpty);
        expect(await DaySkips.load(day), isEmpty);
      });
    });
  });

  group('§5.6 the message at the start moment (no timer)', () {
    const dryer = Appliance(
        id: 'wasdroger',
        peakKw: 2.5,
        programDuration: Duration(minutes: 90),
        peakDuration: Duration(minutes: 90),
        needsSomeoneHome: true);
    DayPlan plan() => DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: placeToUtc(DateTime(2027, 6, 15, 9)),
            windowEndUtc: placeToUtc(DateTime(2027, 6, 15, 16)),
            maxSurplusKw: 3,
            runs: [
              PlannedRun(
                  appliance: wholeHourWasher,
                  startUtc: placeToUtc(DateTime(2027, 6, 15, 9))),
              PlannedRun(
                  appliance: dryer,
                  startUtc: placeToUtc(DateTime(2027, 6, 15, 11, 10))),
            ]);
    Settings on() => settings()..startNudge = true;
    DateTime at(int h, int m) => placeToUtc(DateTime(2027, 6, 15, h, m));

    test('off until chosen; kept in the settings', () {
      final s = settings();
      expect(s.startNudge, isNull);
      expect(Settings.fromJson(s.toJson()).startNudge, isNull);
      expect(Settings.fromJson((s..startNudge = false).toJson()).startNudge,
          isFalse);
      expect(Settings.fromJson((s..startNudge = true).toJson()).startNudge,
          isTrue);
      expect(
          startNudgeFor(settings(), plan(), day,
              nowUtc: at(7, 30), lockAtUtc: null),
          isNull);
    });

    test('at the dryer\'s start: "Wasdroger: Zet hem nu aan", for an hour',
        () {
      final m = startNudgeFor(on(), plan(), day,
          nowUtc: at(7, 30), lockAtUtc: null)!;
      expect(m.run, 'wasdroger');
      expect(m.atUtc, at(11, 10));
      expect(m.untilUtc, at(12, 10));
      // Kernflow B1: the act is the title, then when it is done and why.
      expect(m.title, 'Wasdroger: zet hem nu aan');
      expect(m.body, startsWith('Klaar rond 12:'));
      expect(m.body, contains('Zon '));
    });

    test('not when: morning message off, no message that day, paused, '
        'away, nobody home, started, start passed, trial over', () {
      ({String title, String body, DateTime atUtc, DateTime untilUtc, String run})?
          f(Settings s,
                  {DateTime? now,
                  DateTime? lock,
                  Map<String, DateTime?> started = const {},
                  bool nudged = true}) =>
              startNudgeFor(s, plan(), day,
                  nowUtc: now ?? at(7, 30),
                  lockAtUtc: lock,
                  started: started,
                  nudgedDay: nudged);
      expect(f(on()), isNotNull);
      expect(f(on()..morningNotification = false), isNull);
      expect(f(on(), nudged: false), isNull);
      expect(f(on()..quietUntil = '2027-06-16'), isNull);
      expect(
          f(on()
            ..awayFrom = '2027-06-14'
            ..awayUntil = '2027-06-20'),
          isNull);
      expect(f(on()..someoneHome = false), isNull);
      expect(f(on(), started: {'wasdroger': at(8, 0)}), isNull);
      expect(f(on(), now: at(16, 30)), isNull);
      expect(f(on(), lock: at(10, 0)), isNull);
      // Without panels: the plan is on the price, no "nu is er zon".
      expect(f(on()..hasPanels = false), isNull);
    });

    test('planned with the day\'s messages, with its button; taken away '
        'when switched off', () async {
      await setUpPhone();
      final s = on()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..timersConfirmed = true;
      expect(s.hasNoTimerAppliance, isTrue);
      // The evening before: tomorrow's morning message, no start message
      // yet (it is today's only).
      await run(s, DateTime(2027, 6, 14, 17, 50));
      expect(phone.pending.containsKey(6), isFalse);
      // The morning run: today has its message, so the dryer's start too.
      await run(s, DateTime(2027, 6, 15, 5, 20));
      expect(phone.pending.containsKey(1), isTrue);
      expect(phone.pending.containsKey(6), isTrue);
      expect(await Notifications.pendingStartNudgeRun(), 'wasdroger');
      expect(phone.pending[6]!['title'], 'Wasdroger: zet hem nu aan');
      // kStartNudgeSkip is on at launch (17 Nov): "Vandaag niet" joins.
      expect(actionsOf(phone.pending[6]!), [
        actionIdFor('wasdroger'),
        if (startNudgeSkipEnabled) skipActionId,
      ]);
      final p =
          MessagePayload.decode(phone.pending[6]!['payload'] as String?)!;
      expect(p.kind, MessagePayload.startNudge);
      expect(p.day, '2027-06-15');
      // Its start is in the daytime, after the morning message.
      expect(phone.at(6)!.compareTo(phone.at(1)!), greaterThan(0));
      expect(phone.at(6), startsWith('2027-06-15T'));
      // Switched off in Settings: gone at the next plan.
      await run(s..startNudge = false, DateTime(2027, 6, 15, 6, 0));
      expect(phone.pending.containsKey(6), isFalse);
      expect(phone.pending.containsKey(1), isTrue);
    });

    test('at most one a day: once it came, a later plan sends no second',
        () async {
      await setUpPhone();
      final s = on()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..timersConfirmed = true;
      await run(s, DateTime(2027, 6, 15, 5, 20));
      final first = DateTime.parse(phone.at(6)!);
      phone.deliver(6);
      // Not started; the app plans again a quarter of an hour later.
      await run(s, first.add(const Duration(minutes: 15)));
      expect(phone.pending.containsKey(6), isFalse);
      // The one that came is still shown.
      expect(phone.active.containsKey(6), isTrue);
    });

    test('"Wasdroger aangezet" in the morning message: no start message '
        'for it any more; its own button answers in its own place',
        () async {
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 8))),
          () async {
        await setUpPhone();
        final s = on()..applianceIds = {'wasmachine', 'wasdroger'};
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        await Notifications.scheduleStartNudge(
            title: 't',
            body: 'Wasdroger: Zet hem nu aan.',
            atUtc: at(11, 10),
            run: 'wasdroger');
        expect(phone.pending.containsKey(6), isTrue);
        // Another run started: it stays.
        await Notifications.cancelStartNudge(forRun: 'wasmachine');
        expect(phone.pending.containsKey(6), isTrue);
        const morning = MessagePayload(
            kind: MessagePayload.morning,
            day: '2027-06-15',
            runs: ['wasdroger'],
            timers: [],
            title: 't',
            body: 'b');
        await handleRunAction(morning, 'wasdroger',
            syncTimeout: Duration.zero);
        expect(phone.pending.containsKey(6), isFalse);
      });
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 11, 15))),
          () async {
        await setUpPhone();
        final s = on()..applianceIds = {'wasmachine', 'wasdroger'};
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, day);
        const nudge = MessagePayload(
            kind: MessagePayload.startNudge,
            day: '2027-06-15',
            runs: ['wasdroger'],
            timers: [],
            title: 't',
            body: 'Wasdroger: Zet hem nu aan.');
        expect(
            await handleRunAction(nudge, 'wasdroger',
                syncTimeout: Duration.zero),
            ActionOutcome.logged);
        // "Wasdroger aangezet. Genoteerd." where the start message was,
        // never over the morning message.
        expect(phone.active.containsKey(6), isTrue);
        expect(phone.active.containsKey(1), isFalse);
        expect(phone.active[6]!['title'], contains('Genoteerd'));
        expect(actionsOf(phone.active[6]!), [widgetUndoActionId('wasdroger')]);
      });
    });
  });

  group('§5.7 "De zon is terug" as a message', () {
    // Monday 1 March 2027, after three grey weeks on record.
    final target = DateTime(2027, 3, 1);
    Future<YieldLog> greyLog(Settings s, Map<DateTime, List<WeatherStep>> byDay,
        {double share = 0.3, int days = 30}) async {
      final log = YieldLog();
      final kwh = frozenExpectedKwh(s, byDay, target, log)!;
      for (var i = 1; i <= days; i++) {
        log.expected[isoDay(DateTime(2027, 3, 1 - i))] = kwh * share;
      }
      return log;
    }

    test('a sunny day after 30 grey days on record: due; not within 30 '
        'days of the last one; not with a day as sunny 10 days ago', () async {
      final s = settings();
      final byDay = groupByLocalDay(await forecast(s, target));
      final plan = planFor(s, byDay, target)!;
      expect(plan.verdict, DayVerdict.zonnig);
      final log = await greyLog(s, byDay);
      expect(sunBackMessageDue(s, byDay, target, plan, log), isTrue);
      expect(
          sunBackMessageDue(s, byDay, target, plan, log,
              lastPlanned: DateTime(2027, 2, 20)),
          isFalse);
      // Planned again for the same day (a later run): still due.
      expect(
          sunBackMessageDue(s, byDay, target, plan, log, lastPlanned: target),
          isTrue);
      final kwh = frozenExpectedKwh(s, byDay, target, log)!;
      log.expected['2027-02-19'] = kwh * 0.9;
      expect(sunBackMessageDue(s, byDay, target, plan, log), isFalse);
      // Too few days on record (the app is new): no claim.
      expect(
          sunBackMessageDue(
              s, byDay, target, plan, await greyLog(s, byDay, days: 10)),
          isFalse);
    });

    test('it comes on a day the rhythm would skip, once, with its title',
        () async {
      await setUpPhone();
      // "2–3× per week", and the six days before all had a message: the
      // week's budget is used up.
      final s = settings()..nudgeRhythm = NudgeRhythm.some;
      final now = DateTime(2027, 2, 28, 17, 50);
      final byDay = groupByLocalDay(await forecast(s, now));
      await withClock(Clock.fixed(placeToUtc(now)), () async {
        for (var i = 1; i <= 6; i++) {
          await NudgeLog.mark(DateTime(2027, 3, 1 - i), nudged: true);
        }
      });
      // Without the grey stretch on record: the rhythm skips the day.
      await run(s, now);
      expect(phone.pending.containsKey(1), isFalse);
      // With it: "De zon is terug", with the usual text and buttons.
      final log = await greyLog(s, byDay);
      await YieldLog.change((l) => l.expected.addAll(log.expected));
      await run(s, now);
      expect(phone.at(1), '2027-03-01T07:30:00');
      expect(phone.pending[1]!['title'], S.zonTerugTitel);
      expect(bodyOf(1), contains(':'));
      expect(actionsOf(phone.pending[1]!), isNotEmpty);
      expect(await SharedPreferencesAsync().getString(sunBackMessageKey),
          '2027-03-01');
      expect(await NudgeLog.has(target), isTrue);
    });

    test('every language has its own title', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.zonTerugTitel.trim(), isNotEmpty, reason: l.name);
        seen.add(S.zonTerugTitel);
      }
      useLanguage(AppLanguage.nl);
      // Portuguese of Portugal and Brazil say the same.
      expect(seen.length, greaterThanOrEqualTo(AppLanguage.values.length - 1));
    });
  });
}
