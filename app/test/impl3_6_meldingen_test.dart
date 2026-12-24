// impl3-6: a message put back quietly makes no sound on Android, and a
// message set ahead keeps its house name in its payload (shown again
// after a tap or a reshow).
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('a quiet message (put back) is silent on Android', () {
    expect(Notifications.morningDetailsForTest('x', quiet: true).silent, true);
    expect(Notifications.morningDetailsForTest('x').silent, false);
  });

  test('a message set ahead keeps the house name in its payload', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
    IOSFlutterLocalNotificationsPlugin.registerWith();
    final phone = FakeNotificationStore()..install();
    await Notifications.useTimeZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    await Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine'}).save();
    await Houses.addHouse(currentName: 'Thuis', newName: 'Hut');
    await withClock(
        Clock.fixed(placeToUtc(DateTime(2027, 6, 15, 18))),
        () => scheduleAheadMessages([
              AheadMessage(day: DateTime(2027, 6, 17), title: 'a', body: 'b'),
            ], hour: 7, minute: 30));
    final p = phone.pending[aheadFirstId]!;
    final title = (jsonDecode(p['payload'] as String) as Map)['t'];
    expect(title, S.titelMetHuis('a', 'Hut'));
    expect(p['title'], title);
  });

  test('evening: an own name with a full stop stays whole in the title', () {
    useLanguage(AppLanguage.nl);
    customApplianceNames['eigen_7'] = 'Wasm. zolder';
    addTearDown(() => customApplianceNames.remove('eigen_7'));
    DateTime u(int d, int h) => DateTime.utc(2027, 3, d, h);
    final a = Appliance(
        id: 'eigen_7',
        peakKw: 2,
        programDuration: const Duration(hours: 2),
        peakDuration: const Duration(minutes: 30),
        timerKind: TimerKind.startIn,
        timerStep: const Duration(hours: 1),
        maxTimerAhead: const Duration(hours: 24));
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: u(11, 10),
        windowEndUtc: u(11, 15),
        maxSurplusKw: 3,
        runs: [PlannedRun(appliance: a, startUtc: u(11, 11))]);
    final ev = buildEveningMessage(plan, u(10, 20))!;
    expect(ev.title, startsWith('Wasm. zolder'));
    expect(ev.title.length, greaterThan('Wasm. zolder'.length));
  });
}
