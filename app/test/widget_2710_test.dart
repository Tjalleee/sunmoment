import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final day = DateTime(2027, 4, 10);
  DayPlan plan(DayVerdict verdict, {bool withRuns = true}) => DayPlan(
        verdict: verdict,
        windowStartUtc: DateTime.utc(2027, 4, 10, 8),
        windowEndUtc: DateTime.utc(2027, 4, 10, 15),
        maxSurplusKw: 3,
        runs: withRuns
            ? [
                PlannedRun(
                    appliance: Appliance.washer,
                    startUtc: DateTime.utc(2027, 4, 10, 9)),
                PlannedRun(
                    appliance: Appliance.dishwasher,
                    startUtc: DateTime.utc(2027, 4, 10, 11)),
              ]
            : const [],
      );

  group('widget icon follows the verdict', () {
    for (final (verdict, icon) in [
      (DayVerdict.zonnig, 'sun'),
      (DayVerdict.wisselend, 'mixed'),
      (DayVerdict.weinigZon, 'cloud'),
    ]) {
      test('$verdict -> $icon', () async {
        SharedPreferences.setMockInitialValues({});
        final w = widgetDay(plan(verdict), day)!;
        expect(w.verdict, verdict);
        await saveWidgetDays(
            today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('zn_today_icon'), icon);
      });
    }

    // The widget names the weather as Today's card does: a mixed day on
    // which a small set gives no window is "wisselend" there too, with the
    // line of a day without a window under it.
    test('a mixed day without a window keeps its weather', () async {
      final dark = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: const []);
      final w = widgetDay(dark, day)!;
      expect(w.verdict, DayVerdict.wisselend);
      expect(w.titleOnDay, 'Vandaag wisselend zonnig');
      expect(w.titleBefore, 'Morgen wisselend zonnig');
      expect(w.line, S.bewaarDeWas);
      expect(w.window, isNull);
      SharedPreferences.setMockInitialValues({});
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_icon'), 'mixed');
      expect(prefs.getString('zn_today_head_on_day'), w.titleOnDay);
    });

    test('a hand-made day without a verdict shows the sun', () async {
      SharedPreferences.setMockInitialValues({});
      await saveWidgetDays(
          today: WidgetDay(
              titleBefore: 'a',
              titleOnDay: 'b',
              line: 'c',
              dayStartUtc: DateTime(2027, 4, 9).toUtc(),
              untilUtc: DateTime(2027, 4, 10).toUtc()),
          tomorrow: null,
          nowLocal: DateTime(2027, 4, 9, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_icon'), 'sun');
      expect(prefs.getString('zn_today_line'), 'c');
    });
  });

  group('"Aangezet" leaves the widget at once', () {
    test('the run disappears, and comes back after undo', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_line'), w.line);
      expect(prefs.getString('zn_today_line'), contains('Wasmachine'));

      await markWidgetRunDone(day, 'wasmachine');
      final line = prefs.getString('zn_today_line')!;
      expect(line, isNot(contains('Wasmachine')));
      expect(line, contains('Vaatwasser'));

      await markWidgetRunDone(day, 'wasmachine', done: false);
      expect(prefs.getString('zn_today_line'), w.line);
    });

    test('stays off at the next save; all done shows ticks', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      await markWidgetRunDone(day, 'wasmachine');
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 7));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_line'), isNot(contains('Wasmachine')));

      await markWidgetRunDone(day, 'vaatwasser');
      expect(prefs.getString('zn_today_line'), 'Wasmachine ✓ · Vaatwasser ✓');
    });

    test('tomorrow\'s slot is found by its date', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      // The evening before: the plan is in the "tomorrow" slot.
      await saveWidgetDays(
          today: null, tomorrow: w, nowLocal: DateTime(2027, 4, 9, 20));
      await markWidgetRunDone(day, 'vaatwasser');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_tomorrow_line'), isNot(contains('Vaatwasser')));
      // Another day's mark changes nothing.
      await markWidgetRunDone(DateTime(2027, 4, 11), 'wasmachine');
      expect(prefs.getString('zn_tomorrow_line'), contains('Wasmachine'));
    });

    test('doneToday from the log replaces the marks of today', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      await markWidgetRunDone(day, 'wasmachine');
      await saveWidgetDays(
          today: w,
          tomorrow: null,
          nowLocal: DateTime(2027, 4, 10, 7),
          doneToday: const ['vaatwasser']);
      final prefs = await SharedPreferences.getInstance();
      final line = prefs.getString('zn_today_line')!;
      expect(line, contains('Wasmachine'));
      expect(line, isNot(contains('Vaatwasser')));
    });

    test('old marks are dropped', () async {
      SharedPreferences.setMockInitialValues({});
      await markWidgetRunDone(DateTime(2027, 4, 1), 'wasmachine');
      await markWidgetRunDone(DateTime(2027, 4, 9), 'wasmachine');
      await saveWidgetDays(
          today: null, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('zn_done'), ['2027-04-09|wasmachine']);
    });

    test('a low-sun day has no run list to change', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.weinigZon), day)!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      await markWidgetRunDone(day, 'wasmachine');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_line'), w.line);
    });
  });


  group('short lines for the widget (label, window, one row per run)', () {
    List<Object?> items(SharedPreferences prefs, String slot) =>
        jsonDecode(prefs.getString('zn_${slot}_items')!) as List<Object?>;

    test('a window day: label and window apart, runs as rows', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      expect(w.labelOnDay, 'Vandaag zonnig');
      expect(w.labelBefore, 'Morgen zonnig');
      expect(w.window, isNotNull);
      expect(w.titleOnDay, endsWith(w.window!));
      // r5-b (review 5, §3.7): "klaar 12:50".
      expect(w.runs.first.time, matches(RegExp(r'^klaar \d\d:\d\d$')));
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_label_on_day'), 'Vandaag zonnig');
      expect(prefs.getString('zn_today_label'), 'Morgen zonnig');
      expect(prefs.getString('zn_today_head'), w.window);
      expect(prefs.getString('zn_today_head_on_day'), w.window);
      expect(prefs.getString('zn_today_note'), '');
      expect(items(prefs, 'today'), [
        {'name': 'Wasmachine', 'time': w.runs[0].time, 'id': 'wasmachine'},
        {'name': 'Vaatwasser', 'time': w.runs[1].time, 'id': 'vaatwasser'},
      ]);
      // The old keys stay for a widget drawn before the app wrote these.
      expect(prefs.getString('zn_today_title_on_day'), w.titleOnDay);
    });

    test('done runs leave the rows; all done shows ticks', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      await markWidgetRunDone(day, 'wasmachine');
      final prefs = await SharedPreferences.getInstance();
      expect(items(prefs, 'today'), [
        {'name': 'Vaatwasser', 'time': w.runs[1].time, 'id': 'vaatwasser'},
      ]);
      await markWidgetRunDone(day, 'vaatwasser');
      expect(items(prefs, 'today'), [
        {'name': 'Wasmachine', 'time': '✓', 'id': 'wasmachine'},
        {'name': 'Vaatwasser', 'time': '✓', 'id': 'vaatwasser'},
      ]);
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 7));
      expect(items(prefs, 'today'), hasLength(2));
      expect((items(prefs, 'today').first as Map)['time'], '✓');
      // A screen reader hears words for "✓" and "–", not the signs.
      expect(prefs.getString('zn_mark_done'), S.gedaan);
      expect(prefs.getString('zn_mark_skipped'), S.vandaagNiet);
      expect(prefs.getString('zn_more_runs'), S.widgetMeerApparaten);
    });

    test('a low-sun day: the title big, the advice as a note', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.weinigZon), day)!;
      expect(w.window, isNull);
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_label_on_day'), '');
      expect(prefs.getString('zn_today_head_on_day'), 'Vandaag weinig zon');
      expect(prefs.getString('zn_today_head'), 'Morgen weinig zon');
      expect(prefs.getString('zn_today_note'), w.line);
      expect(items(prefs, 'today'), isEmpty);
    });

    test('a good day without runs keeps its note', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig, withRuns: false), day,
          emptyLine: 'Geen apparaten')!;
      await saveWidgetDays(
          today: w, tomorrow: null, nowLocal: DateTime(2027, 4, 10, 6));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_head_on_day'), w.window);
      expect(prefs.getString('zn_today_note'), 'Geen apparaten');
    });

    test('the trial lock keeps the split lines', () async {
      SharedPreferences.setMockInitialValues({});
      final w = widgetDay(plan(DayVerdict.zonnig), day)!;
      await saveWidgetDays(
          today: w,
          tomorrow: null,
          nowLocal: DateTime(2027, 4, 10, 6),
          lockAtUtc: DateTime.utc(2027, 4, 10, 10));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_today_label_on_day'), 'Vandaag zonnig');
      expect(prefs.getString('zn_today_head_on_day'), w.window);
    });

    test('every language: the label is the title without the window', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        final w = widgetDay(plan(DayVerdict.wisselend), day)!;
        for (final (label, title) in [
          (w.labelOnDay, w.titleOnDay),
          (w.labelBefore, w.titleBefore),
        ]) {
          expect(label, isNotEmpty, reason: '$lang');
          expect(label, isNot(contains(w.window!)), reason: '$lang');
          expect(label, isNot(matches(RegExp(r'[:：]\s*$'))), reason: '$lang');
          expect(title, contains(label), reason: '$lang');
        }
      }
    });
  });
}
