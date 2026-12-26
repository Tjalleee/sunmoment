// Verbeteringen ronde 2, group F: the timer's reminders. F10: one
// reminder per appliance, each under its own id; F11: "Herinner me" for
// tomorrow's moment too; F13: "morgen" in the evening message when the
// timer can only be set tomorrow.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart' show runViews;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

import 'nep_meldingen.dart';

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

void main() {
  late FakeNotificationStore phone;
  DateTime at(int d, int h, [int m = 0]) =>
      placeToUtc(DateTime(2027, 5, d, h, m));

  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() => usePlaceZone(null));

  Future<void> setUpPhone() async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
  }

  Future<bool> remind(String run, DateTime when) =>
      Notifications.scheduleTimerReminder(
          title: run, body: run, atUtc: when, run: run);

  group('F10: one reminder per appliance', () {
    test('ids: free of every other message', () {
      final ids = Notifications.reminderIds;
      expect(ids.first, 7);
      expect(ids.toSet().length, ids.length);
      for (final id in ids.skip(1)) {
        expect(id, greaterThanOrEqualTo(ongoingIdEnd));
        expect(aheadIds, isNot(contains(id)));
      }
      // Never one an appliance's ongoing line can have.
      for (final a in ['wasmachine', 'vaatwasser', 'droger', 'eigen_1']) {
        expect(ids, isNot(contains(ongoingIdOf(a))));
      }
    });

    test('two appliances: two messages; a new moment replaces only its own; '
        'done or cancelled takes only its own', () async {
      await withClock(Clock.fixed(at(10, 9)), () async {
        await setUpPhone();
        expect(await remind('wasmachine', at(10, 13)), isTrue);
        expect(await remind('vaatwasser', at(10, 14)), isTrue);
        final second = Notifications.reminderMoreIds.first;
        expect(phone.pending.keys.toSet(), {7, second});
        // Each payload carries its own place ("Genoteerd" lands there).
        expect(MessagePayload.decode(phone.pending[7]!['payload'] as String?)!
            .id, 7);
        final p2 =
            MessagePayload.decode(phone.pending[second]!['payload'] as String?)!;
        expect(p2.id, second);
        expect(p2.runs, ['vaatwasser']);
        // Both read back, each for its own appliance.
        expect((await Notifications.timerReminder(run: 'wasmachine'))?.atUtc,
            at(10, 13));
        expect((await Notifications.timerReminder(run: 'vaatwasser'))?.atUtc,
            at(10, 14));
        expect(await Notifications.timerReminders(), hasLength(2));
        // A new moment for the washer: its own id, the dishwasher stays.
        await remind('wasmachine', at(10, 13, 30));
        expect(phone.pending.keys.toSet(), {7, second});
        expect(phone.at(7), startsWith('2027-05-10T13:30'));
        expect((await Notifications.timerReminder(run: 'vaatwasser'))?.atUtc,
            at(10, 14));
        // "Annuleren" on the washer: only the washer's goes.
        await Notifications.cancelTimerReminder(forRun: 'wasmachine');
        expect(phone.pending.keys.toSet(), {second});
        expect(await Notifications.timerReminder(run: 'wasmachine'), isNull);
        // A third appliance takes the free first id again.
        await remind('droger', at(10, 15));
        expect(phone.pending.keys.toSet(), {7, second});
        // The dishwasher done: only its own goes.
        await markWidgetRunDone(DateTime(2027, 5, 10), 'vaatwasser');
        expect(phone.pending.keys.toSet(), {7});
        expect((await Notifications.timerReminder(run: 'droger'))?.atUtc,
            at(10, 15));
        // "Alles wissen": all of them.
        await Notifications.cancelTimerReminder();
        expect(phone.pending, isEmpty);
        expect(await Notifications.timerReminders(), isEmpty);
      });
    });

    test('the one reminder of before (no id stored) keeps id 7', () async {
      _freshPrefs({
        Notifications.reminderKey: 'wasmachine|${at(10, 13).toIso8601String()}'
      });
      await withClock(Clock.fixed(at(10, 9)), () async {
        await setUpPhone();
        expect((await Notifications.timerReminder())?.run, 'wasmachine');
        await remind('vaatwasser', at(10, 14));
        expect(phone.pending.keys, [Notifications.reminderMoreIds.first]);
        await Notifications.cancelTimerReminder(forRun: 'wasmachine');
        expect(phone.count('cancel', 7), 1);
        expect((await Notifications.timerReminder())?.run, 'vaatwasser');
      });
    });
  });

  group('F11: "Herinner me" for tomorrow too', () {
    final run = PlannedRun(
        appliance: Appliance.washer.copyWith(
            maxTimerAhead: const Duration(hours: 3)),
        startUtc: at(11, 16));

    test('offered today and tomorrow, not later, not within 5 minutes', () {
      final now = at(10, 21);
      expect(TimerReminderButton.offers(at(10, 21, 4), now), isFalse);
      expect(TimerReminderButton.offers(at(10, 22), now), isTrue);
      expect(TimerReminderButton.offers(at(11, 13), now), isTrue);
      expect(TimerReminderButton.offers(at(12, 13), now), isFalse);
    });

    testWidgets('the evening before: "Herinner me morgen om 13:00", set for '
        'tomorrow', (t) async {
      await withClock(Clock.fixed(at(10, 21)), () async {
        await t.runAsync(setUpPhone);
        final from = at(11, 13);
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: TimerReminderButton(run: run, settableFromUtc: from))));
        for (var i = 0; i < 5; i++) {
          await t.runAsync(() => Future<void>.delayed(Duration.zero));
          await t.pump();
        }
        expect(find.text(S.fHerinnerMeMorgen('13:00')), findsOneWidget);
        debugAnnounced = [];
        addTearDown(() => debugAnnounced = null);
        await t.tap(find.byKey(const ValueKey('herinner_me_wasmachine')));
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump();
        }
        expect(find.text(S.fHerinneringMorgen('13:00')), findsOneWidget);
        // The button makes way for that line: a screen reader hears it.
        expect(debugAnnounced, [S.fHerinneringMorgen('13:00')]);
        expect(phone.at(7), startsWith('2027-05-11T13:00'));
        final p =
            MessagePayload.decode(phone.pending[7]!['payload'] as String?)!;
        // The button in it logs for tomorrow.
        expect(p.day, Notifications.dayKey(DateTime(2027, 5, 11)));
      });
    });

    test('the new strings in every language, not the Dutch text', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.fHerinnerMeMorgen('13:00'), contains('13:00'));
        expect(S.fHerinneringMorgen('13:00'), contains('13:00'));
        expect(S.fAvondVanafMorgen('X', '13:00'), allOf(contains('X'),
            contains('13:00')));
        if (l.languageCode != 'nl') {
          expect(S.fHerinnerMeMorgen('13:00'), isNot('Herinner me morgen om 13:00'));
        }
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('F13: the evening message says "morgen"', () {
    test('a timer that can only be set tomorrow afternoon', () {
      final washer =
          Appliance.washer.copyWith(maxTimerAhead: const Duration(hours: 3));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at(11, 12),
          windowEndUtc: at(11, 17),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: washer, startUtc: at(11, 16))]);
      final evening = at(10, 20);
      final m = buildEveningMessage(plan, evening)!;
      final name = S.applianceName('wasmachine');
      final v = runViews(plan, evening).single;
      final from = hhmm(placeFields(v.settableFromUtc!));
      expect(m.body, contains(S.fAvondVanafMorgen(name, from)));
      expect(m.body, contains('morgen'));
    });
  });
}
