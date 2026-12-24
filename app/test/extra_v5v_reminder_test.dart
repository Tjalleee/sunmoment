// Ronde 5, groep V (V7): a reminder asked for an earlier moment, cancelled
// because a new forecast moved the run, does not go without a word.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

void main() {
  final now = DateTime.utc(2026, 11, 27, 9);
  final run = PlannedRun(
      appliance: Appliance.washer, startUtc: DateTime.utc(2026, 11, 27, 16));
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => useLanguage(AppLanguage.nl));

  Future<void> pump(WidgetTester t, DateTime at) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: TimerReminderButton(run: run, settableFromUtc: at))));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
    }
  }

  void prefs(Map<String, Object> data) {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
  }

  testWidgets('moved moment: the old time is named above the button',
      (t) async {
    prefs({
      Notifications.reminderKey:
          'wasmachine|${DateTime.utc(2026, 11, 27, 12).toIso8601String()}'
    });
    await withClock(Clock.fixed(now), () async {
      await pump(t, DateTime.utc(2026, 11, 27, 13));
      final note =
          find.byKey(const ValueKey('herinnering_vervallen_wasmachine'));
      expect(note, findsOneWidget);
      expect(t.widget<Text>(note).data, S.vMeldingVervallen('13:00'));
      expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
          findsOneWidget);
    });
  });

  testWidgets('no reminder before: no such line', (t) async {
    prefs({});
    await withClock(Clock.fixed(now), () async {
      await pump(t, DateTime.utc(2026, 11, 27, 13));
      expect(find.byKey(const ValueKey('herinnering_vervallen_wasmachine')),
          findsNothing);
      expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
          findsOneWidget);
    });
  });

  test('every language names the old time', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.vMeldingVervallen('13:00'), contains('13:00'), reason: '$l');
    }
  });
}
