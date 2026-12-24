// Timing fixes of 28 October 2026 (review with repros): "Timer gezet" no
// longer counts the timer rounding twice for the dryer, a late run marked
// started still makes the next run wait, the widget shows a start that
// does not drift with the clock, and the morning message's buttons say
// what its text says. Each case failed before the fix.
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime at(int h, [int m = 0, int day = 15]) =>
    DateTime.utc(2027, 6, day, h, m);

/// The default washing machine with a timer in whole hours.
Appliance hourWasher({TimerKind kind = TimerKind.readyIn, Duration? max}) =>
    Appliance(
      id: Appliance.washer.id,
      peakKw: Appliance.washer.peakKw,
      programDuration: Appliance.washer.programDuration,
      peakDuration: Appliance.washer.peakDuration,
      timerKind: kind,
      maxTimerAhead: max,
      timerStep: const Duration(hours: 1),
    );

DayPlan plan(List<(Appliance, DateTime)> runs, DateTime from, DateTime to) =>
    DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: from,
      windowEndUtc: to,
      maxSurplusKw: 3,
      runs: [for (final (a, s) in runs) PlannedRun(appliance: a, startUtc: s)],
    );

RunView viewOf(List<RunView> vs, String id) =>
    vs.firstWhere((v) => v.applianceId == id);

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  setUp(() => useLanguage(AppLanguage.nl));

  group('"Timer gezet" and the dryer', () {
    // Washer "klaar over" in whole hours at 11:00, dryer at 13:30, window
    // 09–17 UTC.
    final p = plan([
      (hourWasher(), at(11)),
      (Appliance.dryer, at(13, 30)),
    ], at(9), at(17));

    test('the timer rounding is counted once', () {
      // Tapped at 09:10: "klaar over 4 uur" really starts it at 11:18.
      final saved =
          viewOf(runViews(p, at(9, 10)), Appliance.washer.id).shownStartUtc;
      expect(saved, at(11, 20));
      final now = at(9, 30);
      final tapped = viewOf(
          runViews(p, now, started: {Appliance.washer.id: saved}),
          Appliance.dryer.id);
      final untapped = viewOf(runViews(p, now), Appliance.dryer.id);
      // Done 13:12, so the dryer can keep 13:30 (it said 15:00 before).
      expect(tapped.run.startUtc, at(13, 30));
      expect(tapped.shownStartUtc, untapped.shownStartUtc);
      expect(tapped.readyUtc, untapped.readyUtc);
      // And never before the laundry is washed.
      expect(
          tapped.run.startUtc.isBefore(
              saved.add(Appliance.washer.programDuration)),
          isFalse);
    });

    test('a saved start later than the plan still moves the dryer', () {
      // Marked at 12:10 (late), done at 14:02: the dryer waits for it.
      final l = staggeredRuns(p, at(12, 10),
          started: {Appliance.washer.id: at(12, 10)});
      expect(l[1].run.startUtc, at(14, 30));
    });
  });

  group('a late run marked started keeps the stagger', () {
    // Default appliances (half-hour "klaar over"), window 09–17 UTC.
    final p = plan([
      (Appliance.washer, at(9)),
      (Appliance.dishwasher, at(10)),
    ], at(9), at(17));

    test('the dishwasher keeps waiting after "Timer gezet" on the washer',
        () {
      final now = at(10, 20);
      final before = runViews(p, now);
      final washer = viewOf(before, Appliance.washer.id);
      final dish = viewOf(before, Appliance.dishwasher.id);
      // a25fix1 (appliances-1): "zet hem nu aan", not the shortest timer.
      expect(washer.shownStartUtc, at(10, 20));
      // Review 14 #1: the washer, long past its heating, counts as started
      // on time, so the dishwasher does not wait before it is marked.
      expect(dish.run.startUtc, at(10));
      final after = runViews(p, now,
          started: {Appliance.washer.id: washer.shownStartUtc});
      final dishAfter = viewOf(after, Appliance.dishwasher.id);
      // Marked at 10:20: not "now", it would heat together with the
      // washer. core batch (P054-1): the half-hour step below starts it
      // at most a quarter of an hour early (10:50, not 11:20).
      expect(dishAfter.shownStartUtc, at(10, 50));
      expect(dishAfter.instr.startNow, isFalse);
      // Its heating starts after the washer's.
      expect(
          dishAfter.shownStartUtc.isBefore(washer.shownStartUtc
              .add(Appliance.washer.peakDuration)),
          isFalse);
    });

    test('a start that is not known pushes nothing (as before)', () {
      final l = staggeredRuns(p, at(10, 20),
          started: {Appliance.washer.id: null});
      expect(l[1].run.startUtc, at(10));
    });
  });

  group('the widget shows a start that does not drift', () {
    // Washer "klaar over" in whole hours at 11:00 (done 12:52).
    final p = plan([(hourWasher(), at(11))], at(9), at(17));
    String label(DateTime now) =>
        widgetDay(p, DateTime(2027, 6, 15), nowUtc: now)!.runs.single.label;

    test('the same time all morning, and the evening before', () {
      // r5-b (review 5, §3.7): the widget says when it is ready.
      final planned = 'Wasmachine ${S.widgetKlaar(clockAt(round5(at(11).add(hourWasher().programDuration))))}';
      expect(label(at(7, 20)), planned);
      expect(label(at(9)), planned);
      expect(label(at(10, 40)), planned);
      // Built the evening before, for the "tomorrow" slot.
      expect(label(at(21, 0, 14)), planned);
    });

    test('the card is the same or at most one timer step later', () {
      for (var m = 0; m < 4 * 60; m += 7) {
        final now = at(7).add(Duration(minutes: m));
        final v = runViews(p, now).single;
        expect(v.steadyStartUtc, at(11));
        final d = v.shownStartUtc.difference(v.steadyStartUtc);
        // core batch (P054): at most a quarter of an hour early.
        expect(d < -kStartNowEarly, isFalse, reason: '$now');
        expect(d <= const Duration(hours: 1), isTrue, reason: '$now');
      }
      // The reviewer's moment: the card at 09:00 says 11:10.
      expect(runViews(p, at(9)).single.shownStartUtc, at(11, 10));
    });

    test('the morning message says what the card says at its time', () {
      for (final notify in [at(5, 30), at(7, 20), at(9, 10)]) {
        final v = runViews(p, notify).single;
        expect(buildMorningMessage(p, notify)!.body,
            contains('Klaar rond ${clockAt(v.readyUtc)}.'),
            reason: '$notify');
      }
    });

    test('a late run shows its start as of the sync', () {
      final now = at(11, 40);
      final v = runViews(p, now).single;
      expect(v.steadyStartUtc, v.shownStartUtc);
      expect(label(now),
          'Wasmachine ${S.widgetKlaar(clockAt(round5(v.shownStartUtc.add(v.run.appliance.programDuration))))}');
    });
  });

  group('the morning buttons say what the text says', () {
    test('a timer within reach: "Timer gezet"', () {
      final p = plan([(hourWasher(), at(11))], at(9), at(17));
      expect(morningActionRuns(p, at(7, 30)),
          [(id: Appliance.washer.id, timer: true, clock: false)]);
    });

    test('after the planned start the text says "nu aanzetten"', () {
      // "Start over": once its start has passed, switch it on now.
      final p = plan([
        (hourWasher(kind: TimerKind.startIn), at(7)),
        (Appliance.dishwasher, at(9)),
      ], at(7), at(17));
      final now = at(7, 30);
      expect('${buildMorningMessage(p, now)!.title}.',
          startsWith(S.ochtendRegel(S.applianceName(Appliance.washer.id),
              smallAfterColon(S.zetNuAan), '')));
      expect(morningActionRuns(p, now), [
        (id: Appliance.washer.id, timer: false, clock: false),
        (id: Appliance.dishwasher.id, timer: true, clock: false),
      ]);
    });

    test('beyond the timer\'s reach: no button', () {
      // The timer reaches 4 hours; done at 15:52 is too far at 07:30.
      final p = plan([
        (hourWasher(max: const Duration(hours: 4)), at(14)),
        (Appliance.dryer, at(16)),
      ], at(9), at(17));
      final now = at(7, 30);
      final runs = runViews(p, now);
      expect(runs.first.settableFromUtc, isNotNull);
      // R8 #1: the dryer (no timer, at 16:00) gets its button only at
      // its start.
      expect(morningActionRuns(p, now), isEmpty);
    });

    group('on the phone', () {
      final calls = <MethodCall>[];
      setUp(() async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        SharedPreferences.setMockInitialValues({});
        TestWidgetsFlutterBinding.ensureInitialized();
        AndroidFlutterLocalNotificationsPlugin.registerWith();
        calls.clear();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                const MethodChannel(
                    'dexterous.com/flutter/local_notifications'),
                (call) async {
          calls.add(call);
          if (call.method == 'pendingNotificationRequests') return [];
          return call.method == 'initialize' ? true : null;
        });
        await Notifications.useTimeZone('Europe/Amsterdam');
      });

      List<String> labels(Map args) => [
            for (final a in ((args['platformSpecifics'] as Map)['actions']
                    as List?) ??
                const [])
              (a as Map)['title'] as String
          ];

      test('the labels are carried in the message, also after a tap',
          () async {
        final now = clock.now();
        await Notifications.scheduleMorning(
          title: 't',
          body: 'b',
          hour: 7,
          minute: 30,
          day: DateTime(now.year, now.month, now.day + 1),
          runs: [
            (id: Appliance.washer.id, timer: false, clock: false),
            (id: Appliance.dishwasher.id, timer: true, clock: false),
          ],
        );
        final sent = calls.lastWhere((c) => c.method == 'zonedSchedule')
            .arguments as Map;
        expect(labels(sent), [
          runActionLabel(Appliance.washer.id, timer: false),
          runActionLabel(Appliance.dishwasher.id, timer: true),
          // Review 6, §5.4: the last button. With two runs it skips both,
          // so it says so (deliberate change: "Alle: vandaag niet").
          S.vandaagNietAlle,
        ]);
        final payload = MessagePayload.decode(sent['payload'] as String)!;
        expect(payload.timers, [Appliance.dishwasher.id]);
        // A tap on the washer: shown again with the dishwasher's button,
        // still "Timer gezet" (no settings stored: the old fallback would
        // say "aangezet").
        await Notifications.confirmMorningAction(
            payload.withRuns([Appliance.dishwasher.id]),
            Appliance.washer.id);
        final again =
            calls.lastWhere((c) => c.method == 'show').arguments as Map;
        expect(labels(again), [
          runActionLabel(Appliance.dishwasher.id, timer: true),
          S.vandaagNiet,
        ]);
      });

      test('a message of an older version keeps its buttons', () {
        const old = '{"k":"ochtend","d":"2027-06-15","r":["wasmachine"]}';
        final p = MessagePayload.decode(old)!;
        expect(p.runs, ['wasmachine']);
        expect(p.timers, isNull);
        expect(MessagePayload.decode(p.encode())!.timers, isNull);
        expect(
            MessagePayload.decode(
                    p.withRuns(const []).encode())!
                .timers,
            isNull);
      });
    });
  });
}
