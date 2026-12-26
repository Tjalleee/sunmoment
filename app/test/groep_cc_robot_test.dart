// Group CC (26 December 2026): a robot user (robot.dart) starts the real
// app for random homes and taps, scrolls, types, goes back, waits and
// restarts, with a fixed seed; after every step the screen is looked at.
// Below it one test per fault the robot found.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_cc_robot_test.dart
//
// More homes, for a search by hand:
//   ROBOT_FROM=100 ROBOT_HOMES=20 ROBOT_STEPS=90 flutter test …
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings/epsilon_fields.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/household_ask.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

import 'robot.dart';

int _env(String name, int otherwise) =>
    int.parse(Platform.environment[name] ?? '$otherwise');

Future<void> _openSettings(Robot b) async {
  b.t.view.physicalSize = Size(b.t.view.physicalSize.width, 48000);
  await b.settle(2);
  await b.t.tap(find.byTooltip(S.instellingen).first);
  await b.settle(8);
}

void main() {
  usePlaceZone('Europe/Amsterdam');
  setUpAll(loadRobotFonts);
  setUp(() {
    // As in the app itself.
    debugSteadySunOff = false;
    debugHouseholdAskOff = false;
    SettingsAccordion.debugAllOpen = true;
  });
  tearDown(() {
    debugSteadySunOff = true;
    debugHouseholdAskOff = true;
    useLanguage(AppLanguage.nl);
  });

  group('the robot', () {
    // A few fixed homes, or as many as the search by hand asks.
    final from = _env('ROBOT_FROM', -1);
    final homes = from < 0
        ? const [4, 8, 11]
        : [for (var i = 0; i < _env('ROBOT_HOMES', 8); i++) from + i];
    final steps = _env('ROBOT_STEPS', 16);
    for (final i in homes) {
      testWidgets('home $i', (t) async {
        final b = await robotSession(t, i, steps: steps);
        expect(b.finds, isEmpty, reason: b.trail.join('\n'));
      });
    }
  });

  testWidgets('another language reaches every line of Settings', (t) async {
    await robotSession(t, 3, steps: 0, installed: true,
        language: AppLanguage.nl, script: (b) async {
      await _openSettings(b);
      b.look();
      expect(b.finds, isEmpty);
      t.widget<LanguagePicker>(find.byType(LanguagePicker).first)
          .onChanged(AppLanguage.de);
      await b.settle();
      b.look();
      // No Dutch sentence is left on the screen.
      expect(b.finds, isEmpty);
    });
  });

  testWidgets('letters typed in the country field, nothing chosen: the '
      'field says the country again', (t) async {
    await robotSession(t, 3, steps: 0, installed: true,
        language: AppLanguage.nl, script: (b) async {
      await _openSettings(b);
      final field = find.descendant(
          of: find.byType(CountryPicker), matching: find.byType(TextField));
      String shown() => t.widget<TextField>(field).controller!.text;
      final was = shown();
      expect(was, isNotEmpty);
      await t.enterText(field, 'Belg');
      await b.settle(2);
      expect(shown(), 'Belg');
      // A tap next to the open list closes it.
      await t.tapAt(const Offset(4, 4));
      await b.settle(3);
      expect(shown(), was);
    });
  });

  testWidgets('a reminder comes back when the run does', (t) async {
    await robotSession(t, 3, steps: 0, installed: true,
        language: AppLanguage.nl, script: (b) async {
      usePlaceZone('Europe/Amsterdam');
      b.now = DateTime.utc(2027, 6, 15, 6);
      PlannedRun run(int hour) => PlannedRun(
          appliance: Appliance.dryer,
          startUtc: DateTime.utc(2027, 6, 15, hour));
      Future<void> show(int hour) async {
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: TimerReminderButton(
                    run: run(hour),
                    settableFromUtc: DateTime.utc(2027, 6, 15, hour)))));
        await b.settle(4);
      }

      await show(12);
      await t.tap(find.text(S.herinnerMeOm('14:00')));
      await b.settle(4);
      Future<DateTime?> kept() async =>
          (await t.runAsync(Notifications.timerReminder))?.atUtc;
      expect(await kept(), DateTime.utc(2027, 6, 15, 12));
      await show(14);
      expect(await kept(), isNull);
      await show(12);
      expect(await kept(), DateTime.utc(2027, 6, 15, 12));
      expect(find.text(S.herinneringGezet('14:00')), findsOneWidget);
    });
  });

  testWidgets('a line of text asked and cancelled: the field lives until '
      'the question has faded out', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () =>
                    askTextLine(context, title: 'Notitie', maxLength: 40),
                child: const Text('vraag')))));
    await t.tap(find.text('vraag'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('tekst_regel')), 'achter');
    await t.tap(find.text(S.annuleren));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    // The keyboard goes: the closing question is laid out again.
    t.view.viewInsets = const FakeViewPadding(bottom: 200);
    addTearDown(t.view.reset);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('Settings gone at once after a change: Today plans again right '
      'after that frame', (t) async {
    await robotSession(t, 3, steps: 0, installed: true, script: (b) async {
      await _openSettings(b);
      final e = find.byType(SettingsScreen).evaluate().single;
      (e.widget as SettingsScreen).settings.panels++;
      Navigator.of(e).removeRoute(ModalRoute.of(e)!);
      await b.settle();
      expect(b.finds, isEmpty);
    });
  });

  test('a sentence that ends in "2 Std." keeps one full stop', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final minutes in [45, 120, 150]) {
        final time = S.duurKort(minutes);
        for (final x in [
          S.aannameProgramma('X', time),
          S.aannameBoiler('2', time),
          S.frAchtUren(time),
        ]) {
          expect(x, contains(time), reason: l.name);
          expect(x, isNot(contains('..')), reason: l.name);
        }
      }
    }
  });
}
