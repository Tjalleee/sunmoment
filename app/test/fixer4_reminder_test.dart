// Fixer 4 (review r1): a reminder asked for an earlier moment of the same
// appliance (a new forecast moved the run) is not shown as set for the
// new moment: it goes, and the button asks again.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

void main() {
  final now = DateTime.utc(2026, 11, 27, 9);
  final run = PlannedRun(
      appliance: Appliance.washer, startUtc: DateTime.utc(2026, 11, 27, 16));

  Future<void> pump(WidgetTester t, DateTime at) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TimerReminderButton(run: run, settableFromUtc: at))));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
    }
  }

  void prefs(String stored) {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(
            {Notifications.reminderKey: stored});
  }

  testWidgets('same moment: shown as set', (t) async {
    final at = DateTime.utc(2026, 11, 27, 13);
    prefs('wasmachine|${at.toIso8601String()}');
    await withClock(Clock.fixed(now), () async {
      await pump(t, at);
      expect(find.byKey(const ValueKey('herinnering_gezet_wasmachine')),
          findsOneWidget);
    });
  });

  testWidgets('moved moment: the old reminder goes, the button is back',
      (t) async {
    prefs('wasmachine|${DateTime.utc(2026, 11, 27, 12).toIso8601String()}');
    await withClock(Clock.fixed(now), () async {
      await pump(t, DateTime.utc(2026, 11, 27, 13));
      expect(find.byKey(const ValueKey('herinnering_gezet_wasmachine')),
          findsNothing);
      expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
          findsOneWidget);
      final left = await t.runAsync(() =>
          SharedPreferencesAsync().getString(Notifications.reminderKey));
      expect(left, isNull);
    });
  });
}
