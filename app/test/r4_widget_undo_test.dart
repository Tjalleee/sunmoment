// Review 4 (8 November 2026), build round r4-w: "Ongedaan maken" on the
// widget after its button (item 31), and the runs left alone today
// ("Vandaag niet" / "Al gedaan (niet op zon)", data/day_skips.dart) in
// the background: the morning message, the widget's planning and the
// buttons in messages and on the widget.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r4_widget_undo_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'acties_2710_test.dart' as acties;
import 'widget_knop_test.dart' as knop;

const _widgetTap = MessagePayload(
    kind: MessagePayload.widget, day: '2027-10-27', runs: ['wasmachine']);

Future<SharedPreferences> _prefs() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return p;
}

void main() {
  tearDown(() => usePlaceZone(null));

  group('"Ongedaan maken" on the widget (#31)', () {
    test('after the button logged a run: offered, with the words', () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        final out = await handleRunAction(_widgetTap, 'wasmachine',
            syncTimeout: Duration.zero);
        expect(out, ActionOutcome.logged);
        final p = await _prefs();
        final undo =
            jsonDecode(p.getString(widgetUndoKey)!) as Map<String, dynamic>;
        expect(undo['day'], '2027-10-27');
        expect(undo['id'], 'wasmachine');
        expect(undo['at'], utcNow().millisecondsSinceEpoch);
        expect(undo['label'], 'Ongedaan maken');
        expect(undo['spoken'], 'Wasmachine: Ongedaan maken');
        expect(p.getString(widgetPendingKey), isNull);
        // A second tap logs nothing new: no new way back either.
        await p.remove(widgetUndoKey);
        expect(
            await handleRunAction(_widgetTap, 'wasmachine',
                syncTimeout: Duration.zero),
            ActionOutcome.alreadyLogged);
        expect((await _prefs()).getString(widgetUndoKey), isNull);
      });
    });

    test('a tap on it takes the run back, as on Today', () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        await handleRunAction(_widgetTap, 'wasmachine',
            syncTimeout: Duration.zero);
        expect(
            (await SunLog.load()).isLogged(acties.today, 'wasmachine'), isTrue);
        final before = (await SunLog.load()).lifetimeRuns ?? 0;
        // WidgetActionReceiver.kt marks the tap and sends "ongedaan:<id>".
        await (await _prefs()).setString(
            widgetPendingKey, '2027-10-27|wasmachine|1|undo');
        expect(applianceOfUndo(widgetUndoActionId('wasmachine')), 'wasmachine');
        expect(applianceOfAction(widgetUndoActionId('wasmachine')), isNull);
        expect(applianceOfUndo(actionIdFor('wasmachine')), isNull);
        expect(
            await handleWidgetUndo(_widgetTap, 'wasmachine',
                syncTimeout: Duration.zero),
            isTrue);
        final log = await SunLog.load();
        expect(log.isLogged(acties.today, 'wasmachine'), isFalse);
        expect(log.lifetimeRuns ?? 0, before - 1);
        final p = await _prefs();
        expect(p.getStringList('zn_done') ?? const <String>[],
            isNot(contains('2027-10-27|wasmachine')));
        expect(p.getString(widgetUndoKey), isNull);
        expect(p.getString(widgetPendingKey), isNull);
        // Nothing left to take back: no harm.
        expect(
            await handleWidgetUndo(_widgetTap, 'wasmachine',
                syncTimeout: Duration.zero),
            isFalse);
      });
    });

    test('another day: nothing taken back', () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        await handleRunAction(_widgetTap, 'wasmachine',
            syncTimeout: Duration.zero);
      });
      await withClock(Clock.fixed(acties.at(0, 30, day: 28)), () async {
        expect(await handleWidgetUndo(_widgetTap, 'wasmachine'), isFalse);
        expect(
            (await SunLog.load()).isLogged(acties.today, 'wasmachine'), isTrue);
      });
    });

    test('without panels: out of the cheap-hour log', () async {
      usePlaceZone('Europe/Amsterdam');
      await withClock(Clock.fixed(placeToUtc(knop.wall(10))), () async {
        await acties.setUpPhone();
        final s = knop.noPanels(knop.nightTariff);
        await s.save();
        await Access.startTrialIfNeeded();
        final id = pricePlan(s, knop.today, nowUtc: utcNow(), isToday: true)!
            .applianceIds
            .first;
        final tap = MessagePayload(
            kind: MessagePayload.widget, day: '2027-11-03', runs: [id]);
        expect(await handleRunAction(tap, id), ActionOutcome.logged);
        expect((await _prefs()).getString(widgetUndoKey), contains(id));
        expect(await handleWidgetUndo(tap, id), isTrue);
        expect((await ShiftLog.load()).has('2027-11-03', id), isFalse);
      });
    });
  });

  group('runs left alone today (r4-a1 skips) in the background', () {
    test('the widget\'s button: nothing logged, no way back offered',
        () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        await DaySkips.set(acties.today, 'wasmachine', SkipKind.doneOffSun);
        await (await _prefs())
            .setString(widgetPendingKey, '2027-10-27|wasmachine|1');
        expect(
            await handleRunAction(_widgetTap, 'wasmachine',
                syncTimeout: Duration.zero),
            ActionOutcome.skipped);
        final log = await SunLog.load();
        expect(log.isLogged(acties.today, 'wasmachine'), isFalse);
        expect(log.lifetimeRuns ?? 0, 0);
        final p = await _prefs();
        expect(p.getString(widgetUndoKey), isNull);
        expect(p.getString(widgetPendingKey), isNull);
      });
    });

    test('the message\'s button: "Genoteerd", nothing saved', () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        await DaySkips.set(acties.today, 'wasmachine', SkipKind.notToday);
        final out = await handleRunAction(
            acties.morningPayload(['wasmachine', 'vaatwasser']), 'wasmachine',
            syncTimeout: Duration.zero);
        expect(out, ActionOutcome.skipped);
        expect(
            (await SunLog.load()).isLogged(acties.today, 'wasmachine'), isFalse);
        final shown = acties.callsOf('show', 1).single;
        expect(shown['title'] as String,
            contains(S.meldingGenoteerd(S.applianceName('wasmachine'),
                timer: true)));
      });
    });

    test('without panels: not in the cheap-hour log', () async {
      usePlaceZone('Europe/Amsterdam');
      await withClock(Clock.fixed(placeToUtc(knop.wall(10))), () async {
        await acties.setUpPhone();
        final s = knop.noPanels(knop.nightTariff);
        await s.save();
        await Access.startTrialIfNeeded();
        final id = pricePlan(s, knop.today, nowUtc: utcNow(), isToday: true)!
            .applianceIds
            .first;
        await DaySkips.set(knop.today, id, SkipKind.notToday);
        expect(
            await handleRunAction(
                MessagePayload(
                    kind: MessagePayload.widget, day: '2027-11-03', runs: [id]),
                id),
            ActionOutcome.skipped);
        expect((await ShiftLog.load()).entries, isEmpty);
      });
    });

    test('the widget\'s planning: no button and no shortcut for it',
        () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await acties.storeForecast(s, acties.today);
        final wall = DateTime(2027, 10, 27, 8);
        await syncWidgetForTest(s, byDay, wall);
        // Today's buttons (ronde 7, AN7: tomorrow's follow from its
        // midnight on).
        Future<List<String>> buttons() async => [
              for (final a in jsonDecode(
                      (await _prefs()).getString(widgetActionsKey) ?? '[]')
                  as List)
                if ((a as Map)['day'] == '2027-10-27') a['id'] as String,
            ];
        expect(await buttons(), contains('wasmachine'));
        await DaySkips.set(acties.today, 'wasmachine', SkipKind.notToday);
        await syncWidgetForTest(s, byDay, wall);
        expect(await buttons(), isNot(contains('wasmachine')));
        final p = await _prefs();
        expect(p.getString(shortcutsKey),
            isNot(contains('aan|2027-10-27|wasmachine')));
        expect(p.getStringList('zn_done'), contains('2027-10-27|wasmachine'));
        // Nothing logged.
        expect(
            (await SunLog.load()).isLogged(acties.today, 'wasmachine'), isFalse);
      });
    });

    test('planWithoutSkipped: the run leaves the plan, the rest stays', () {
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2027, 10, 27, 9),
        windowEndUtc: DateTime.utc(2027, 10, 27, 14),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: DateTime.utc(2027, 10, 27, 9)),
          PlannedRun(
              appliance: Appliance.dishwasher,
              startUtc: DateTime.utc(2027, 10, 27, 11)),
        ],
      );
      expect(identical(planWithoutSkipped(plan, const {}), plan), isTrue);
      final left = planWithoutSkipped(plan, {'wasmachine'});
      expect([for (final r in left.runs) r.appliance.id], ['vaatwasser']);
      expect(left.windowStartUtc, plan.windowStartUtc);
      expect(planWithoutSkipped(plan, {'wasmachine', 'vaatwasser'}).runs,
          isEmpty);
    });

    test('today\'s morning message: no button for a run left alone',
        () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await s.save();
      final now = DateTime(2027, 10, 4, 5, 15);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 10, 3),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      final week = buildWeekOutlook(s, byDay, DateTime(2027, 10, 4));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
      final before =
          acties.actionIds(acties.callsOf('zonedSchedule', 1).single);
      expect(before, contains(actionIdFor('wasmachine')));
      acties.calls.clear();
      await DaySkips.set(DateTime(2027, 10, 4), 'wasmachine', SkipKind.notToday);
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
      final morning = acties.callsOf('zonedSchedule', 1);
      final after = morning.isEmpty ? const <String>[] : acties.actionIds(morning.single);
      expect(after, isNot(contains(actionIdFor('wasmachine'))));
      if (morning.isNotEmpty) {
        final p = MessagePayload.decode(morning.single['payload'] as String)!;
        expect(p.runs, isNot(contains('wasmachine')));
        expect(morning.single['body'] as String,
            isNot(startsWith(S.applianceName('wasmachine'))));
      }
    });
  });
}
