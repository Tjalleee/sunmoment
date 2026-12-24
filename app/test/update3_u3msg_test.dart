// Update 3 (u3msg): the last quiet day of a pause or an away period gets
// the evening message about the day back; missed evening messages for
// "De avond ervoor"; the off-grid warning switch while messages are off;
// the clock-change hint at an end time (D83); rescued settings written
// back once (D78 rest); one pipeline run after Settings (settingsPlanKey).
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/settings_screen.dart' show settingsPlanKey;
import 'package:sunmoment/ui/top10_cards.dart';

import 'achtergrond_2710_test.dart'
    show setUpNotifications, scheduled, scheduledAt, settings, plan;

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('1. the evening message is about tomorrow', () {
    test('paused: none the evening before a quiet day', () async {
      await setUpNotifications();
      final s = settings()..quietUntil = '2027-06-16';
      await plan(s, DateTime(2027, 6, 15, 17, 50));
      expect(scheduled(2), isEmpty);
    });

    // Ronde 8 (AE9): with a timer that reaches from the evening, so the
    // evening message has something to say beside the morning one.
    test('paused: on the last quiet day it comes for the day back', () async {
      await setUpNotifications();
      final s = settings()
        ..quietUntil = '2027-06-16'
        ..timerMaxAheadHours = 24;
      await plan(s, DateTime(2027, 6, 16, 17, 50));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T21:00:00');
    });

    test('away: the same rule (none before, one on the last day)', () async {
      await setUpNotifications();
      final s = settings()
        ..awayFrom = '2027-06-14'
        ..awayUntil = '2027-06-16'
        ..timerMaxAheadHours = 24;
      await plan(s, DateTime(2027, 6, 15, 17, 50));
      expect(scheduled(2), isEmpty);
      await setUpNotifications();
      await plan(s, DateTime(2027, 6, 16, 17, 50));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T21:00:00');
    });
  });

  group('2. missed evening messages', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
    });

    Future<int?> due(Settings s) async {
      // Records on the 14th and the 17th; the 15th and 16th: no run.
      await MorningWhyLog.record(DateTime(2027, 6, 14), MorningWhy.off);
      await MorningWhyLog.record(DateTime(2027, 6, 17), MorningWhy.off);
      return withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 17, 12))),
          () => missedMorningsDue(s));
    }

    test('only the evening message on: the days without a run count',
        () async {
      final s = settings(morning: false, evening: true);
      expect(missedIsEvening(s), isTrue);
      expect(await due(s), 2);
    });

    test('no message on: no card', () async {
      expect(await due(settings(morning: false, evening: false)), isNull);
    });

    test('the card names the evening message', () {
      useLanguage(AppLanguage.nl);
      expect(S.meldingAvondGemist(2), contains('avondmelding'));
      useLanguage(AppLanguage.en);
      expect(S.meldingAvondGemist(1), contains('once'));
    });
  });

  group('3. the off-grid warning while every message is off', () {
    Future<void> pumpFields(WidgetTester t, {required bool off}) =>
        t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: OffGridFields(
                        value: const OffGrid(),
                        onChanged: (_) {},
                        showWarn: true,
                        withSwitch: false,
                        allDetails: true,
                        messagesOff: off)))));

    testWidgets('greyed out with a note', (t) async {
      useLanguage(AppLanguage.nl);
      await pumpFields(t, off: true);
      final tile = t.widget<ListTile>(find.descendant(
          of: find.byKey(const ValueKey('offgrid_waarschuw')),
          matching: find.byType(ListTile)));
      expect(tile.enabled, isFalse);
      expect(find.text(S.ogWaarschuwAlsMeldingenAan), findsOneWidget);
    });

    testWidgets('with messages on: as before', (t) async {
      useLanguage(AppLanguage.nl);
      await pumpFields(t, off: false);
      final tile = t.widget<ListTile>(find.descendant(
          of: find.byKey(const ValueKey('offgrid_waarschuw')),
          matching: find.byType(ListTile)));
      expect(tile.enabled, isTrue);
      expect(find.text(S.ogWaarschuwAlsMeldingenAan), findsNothing);
    });
  });

  group('4. D83: the end time across a clock change', () {
    test('the hint only when the clocks change before the end', () {
      useLanguage(AppLanguage.nl);
      final a = Appliance.washer
          .copyWith(timerKind: TimerKind.endTime, noTimerReach: true);
      // Sunday 28 March 2027, 02:00 -> 03:00.
      final run = PlannedRun(
          appliance: a, startUtc: placeToUtc(DateTime(2027, 3, 28, 5)));
      final evening =
          timerInstruction(run, placeToUtc(DateTime(2027, 3, 27, 21, 30)));
      final t = clockAt(evening.atUtc!);
      // update 4 (u4infra): with the time on a clock not changed yet.
      expect(endTimeClock(evening),
          '$t (klok van de machine nog niet verzet? Dan ${endTimeOldClock(evening)})');
      // P039-0 (30 Nov 2026): the morning after the change still has the
      // hint (a machine without Wi-Fi keeps the old time); a week later
      // not.
      final morning =
          timerInstruction(run, placeToUtc(DateTime(2027, 3, 28, 4)));
      expect(endTimeClock(morning), contains('klok van de machine nog niet verzet'));
      final later = timerInstruction(
          PlannedRun(
              appliance: a, startUtc: placeToUtc(DateTime(2027, 4, 6, 12))),
          placeToUtc(DateTime(2027, 4, 6, 4)));
      expect(endTimeClock(later), clockAt(later.atUtc!));
    });

    test('every language keeps the time itself', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.tijdNaKlokwissel('07:52', '06:52'), startsWith('07:52'), reason: '$l');
      }
    });
  });

  group('5. D78: rescued settings are written back once', () {
    test('one broken field: kept aside, then stored whole', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      const broken = '{"placeName":"Utrecht","lat":52.1,"lon":5.1,'
          '"eveningHour":"negen"}';
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({'settings_v1': broken});
      final s = await Settings.load();
      expect(s, isNotNull);
      expect(s!.placeName, 'Utrecht');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Settings.corruptBackupKey), broken);
      expect(prefs.getString(Settings.resetFieldKey), 'eveningHour');
      final stored = prefs.getString('settings_v1')!;
      expect(stored, isNot(broken));
      // Read whole now: no rescue (and no "settings.parse") next time.
      expect(
          () => Settings.fromJson(jsonDecode(stored) as Map<String, dynamic>),
          returnsNormally);
    });
  });

  test('6. the key Today and Settings compare', () {
    final s = settings();
    final before = settingsPlanKey(s);
    expect(settingsPlanKey(s), before);
    s.quietUntil = '2027-06-20';
    expect(settingsPlanKey(s), isNot(before));
  });
}
