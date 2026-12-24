// Group "machine" (internal notes §2;
// internal notes §2a):
// N1 "Bij de machine" (kMachineScreen) and N6 the countdown to the start
// in the ongoing notification (kStartCountdown).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/machine_group_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/machine_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'acties_2710_test.dart' as acties;
import 'helpers_clock.dart';

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openToday(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final now = roofToday();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: _utrecht(),
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

/// The calls of the native "app.sunmoment/system" channel, for the
/// screen's keep-awake.
List<bool> _keepAwake() {
  final calls = <bool>[];
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('app.sunmoment/system'),
          (call) async {
    if (call.method == 'keepScreenOn') {
      calls.add((call.arguments as Map)['on'] as bool);
      return true;
    }
    return null;
  });
  addTearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('app.sunmoment/system'), null));
  return calls;
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('flags', () {
    test('N1 is on (besluiten 29 November 2026); N6 is on', () {
      expect(kMachineScreen, isTrue);
      expect(kStartCountdown, isTrue);
    });
  });

  group('the strings exist in all 23 languages', () {
    test('bijDeMachine and lopendAanRond', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.bijDeMachine, isNotEmpty, reason: l.name);
        final t = S.lopendAanRond(S.wasmachine, '12:00', '14:00');
        expect(t, contains('12:00'), reason: l.name);
        expect(t, contains('14:00'), reason: l.name);
        expect(t, contains(S.wasmachine), reason: l.name);
      }
    });
  });

  group('N6: counting down to the start', () {
    test('how long the countdown stays', () {
      // The roof's clock, also when the suite runs in UTC.
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      final start = acties.at(12, 0);
      final ready = acties.at(14, 0);
      expect(startCountdownTimeout(start, ready, acties.at(11, 0)),
          const Duration(hours: 1));
      // fixer 97: further than an hour: only "klaar rond", as before N6
      // (the planned line could come late).
      expect(startCountdownTimeout(start, ready, acties.at(10, 59)), isNull);
      expect(startCountdownTimeout(start, ready, acties.at(8, 0)), isNull);
      // Close to the start, or past it: only "klaar rond".
      expect(startCountdownTimeout(start, ready, acties.at(11, 56)), isNull);
      expect(startCountdownTimeout(start, ready, acties.at(12, 30)), isNull);
      // Ready more than a day away: no ongoing line at all (M7).
      expect(
          startCountdownTimeout(start.add(const Duration(hours: 24)),
              ready.add(const Duration(hours: 24)), acties.at(8, 0)),
          isNull);
      expect(runStartingText('wasmachine', start, ready),
          'Wasmachine start rond 12:00, klaar rond 14:00');
    });

    test('Android: the start line now, the ready line planned at the start',
        () async {
      await acties.setUpPhone();
      startCountdownEnabled = true;
      addTearDown(() => startCountdownEnabled = kStartCountdown);
      final now = acties.at(11, 20);
      final start = acties.at(12, 0);
      final ready = acties.at(14, 0);
      await Notifications.showRunOngoing('wasmachine', ready,
          nowUtc: now, startUtc: start);
      final show = acties.calls.where((c) => c.method == 'show').single;
      final args = Map<String, Object?>.from(show.arguments as Map);
      expect(args['id'], ongoingIdOf('wasmachine'));
      expect(args['title'],
          'Wasmachine start rond 12:00, klaar rond 14:00');
      final a = Map<String, Object?>.from(args['platformSpecifics'] as Map);
      expect(a['channelId'], 'lopend');
      expect(a['ongoing'], isTrue);
      expect(a['silent'], isTrue);
      expect(a['chronometerCountDown'], isTrue);
      expect(a['when'], start.millisecondsSinceEpoch);
      // Fixer 96 (review 253): until a minute after ready, not the start:
      // the planned "klaar rond" line can come late.
      expect(a['timeoutAfter'],
          const Duration(hours: 2, minutes: 41).inMilliseconds);

      final planned =
          acties.calls.where((c) => c.method == 'zonedSchedule').single;
      final p = Map<String, Object?>.from(planned.arguments as Map);
      expect(p['id'], ongoingIdOf('wasmachine'));
      expect(p['title'], 'Wasmachine klaar rond 14:00');
      final pa = Map<String, Object?>.from(p['platformSpecifics'] as Map);
      expect(pa['when'], ready.millisecondsSinceEpoch);
      expect(pa['ongoing'], isTrue);
      expect(pa['timeoutAfter'],
          const Duration(hours: 2, minutes: 1).inMilliseconds);

      // "Ongedaan maken" takes both away: one cancel of the id (the
      // plugin cancels a planned one too).
      acties.calls.clear();
      await Notifications.cancelRunOngoing('wasmachine');
      final cancel = acties.calls.where((c) => c.method == 'cancel').single;
      expect((cancel.arguments as Map)['id'], ongoingIdOf('wasmachine'));
    });

    test('off, or a start that is now: only "klaar rond", as before',
        () async {
      await acties.setUpPhone();
      addTearDown(() => startCountdownEnabled = kStartCountdown);
      final now = acties.at(8, 0);
      for (final (on, start) in [
        (false, acties.at(12, 0)),
        (true, acties.at(8, 0)),
        // fixer 97: a start four hours away.
        (true, acties.at(12, 0)),
      ]) {
        startCountdownEnabled = on;
        acties.calls.clear();
        await Notifications.showRunOngoing('wasmachine', acties.at(14, 0),
            nowUtc: now, startUtc: start);
        // P046-6 (30 Nov 2026): a start more than an hour away puts the
        // "klaar rond" line in the status bar at the start, not now.
        final later = start.difference(now) > startCountdownMax;
        final shown = acties.calls.where(
            (c) => c.method == (later ? 'zonedSchedule' : 'show'));
        expect((shown.single.arguments as Map)['title'],
            'Wasmachine klaar rond 14:00');
        expect(
            acties.calls.where(
                (c) => c.method == (later ? 'show' : 'zonedSchedule')),
            isEmpty);
      }
    });
  });

  group('N1: Bij de machine', () {
    LateRun late(DateTime startUtc) => LateRun(
        PlannedRun(appliance: Appliance.washer, startUtc: startUtc),
        over: false);

    test('the lines are the row\'s own', () {
      final v = runView(late(acties.at(12, 0)), acties.at(8, 0));
      final l = machineLines(v);
      expect(l.act, S.zetTimerOp(S.uren(v.instr.delay!)));
      expect(l.ready, S.klaarRondZin(clockAt(v.readyUtc)));
      // Past the start: switch it on now.
      final lateView = runView(late(acties.at(8, 0)), acties.at(8, 30));
      expect(machineLines(lateView).act, S.zetNuAan);
    });

    testWidgets('large setting that follows the clock; awake two minutes',
        (t) async {
      final keep = _keepAwake();
      var now = acties.at(8, 0);
      await withClock(Clock(() => now), () async {
        var closed = 0;
        await t.pumpWidget(MaterialApp(
          home: MachineScreen(
            late: late(acties.at(12, 0)),
            button: (v, close) => FilledButton(
                onPressed: () {
                  closed++;
                  close();
                },
                child: Text(S.timerGezet)),
          ),
        ));
        expect(find.text(S.bijDeMachine), findsOneWidget);
        expect(find.text(S.wasmachine), findsOneWidget);
        final first = runView(late(acties.at(12, 0)), now);
        expect(find.text(S.zetTimerOp(S.uren(first.instr.delay!))),
            findsOneWidget);
        expect(find.byKey(const ValueKey('machine_klaar')), findsOneWidget);
        expect(find.byKey(const ValueKey('machine_hulp')), findsOneWidget);
        expect(keep, [true]);

        // An hour later the relative timer is an hour shorter.
        now = acties.at(9, 0);
        await t.pump(machineTick);
        final later = runView(late(acties.at(12, 0)), now);
        expect(later.instr.delay, isNot(first.instr.delay));
        expect(find.text(S.zetTimerOp(S.uren(later.instr.delay!))),
            findsOneWidget);

        // After about two minutes the screen may sleep again.
        await t.pump(machineKeepAwake);
        expect(keep, [true, false]);

        await t.tap(find.text(S.timerGezet));
        expect(closed, 1);
        await t.pumpWidget(const SizedBox());
        // Already let go: nothing more.
        expect(keep, [true, false]);
      });
    });

    testWidgets('closed before two minutes: the screen may sleep at once',
        (t) async {
      final keep = _keepAwake();
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await t.pumpWidget(MaterialApp(
          home: MachineScreen(
              late: late(acties.at(12, 0)),
              button: (v, close) => const SizedBox()),
        ));
        await t.pump(const Duration(seconds: 20));
        await t.pumpWidget(const SizedBox());
        expect(keep, [true, false]);
      });
    });

    testWidgets('Today: off no button; on it opens and logs "Timer gezet"',
        (t) async {
      _keepAwake();
      addTearDown(() => machineScreenEnabled = kMachineScreen);
      await atRoofTime(8, 0, () async {
        machineScreenEnabled = false;
        await _openToday(t);
        expect(find.byTooltip(S.bijDeMachine), findsNothing);

        machineScreenEnabled = true;
        await _openToday(t);
        // An icon with the name as tooltip (29 Nov 2026).
        final open = find.byTooltip(S.bijDeMachine);
        expect(open, findsWidgets);
        await t.tap(open.first);
        await _settle(t);
        expect(find.byType(MachineScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('machine_actie')), findsOneWidget);
        await t.tap(find.descendant(
            of: find.byType(MachineScreen),
            matching: find.text(S.timerGezet)));
        await _settle(t);
        await t.pump(const Duration(milliseconds: 400));
        await _settle(t);
        expect(find.byType(MachineScreen), findsNothing);
        // Today as after a tap on the row: the way back.
        expect(find.text(S.ongedaanMaken), findsOneWidget);
      });
    });
  });
}
