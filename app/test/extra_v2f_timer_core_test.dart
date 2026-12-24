// Verbeteringen ronde 2, groep F (de timerkern): "Bij de machine",
// "Speciale uren vandaag", het voorbeeld van een dag en het eigen
// apparaat.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v2f_timer_core_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show ownAwakeHoursEnabled;
import 'package:sunmoment/core/day_inputs.dart' show sunQuiet;
import 'package:sunmoment/core/tariff.dart' show SpecialWindow;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/settings.dart' show CustomAppliance;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/example_day_screen.dart';
import 'package:sunmoment/ui/machine_screen.dart';
import 'package:sunmoment/ui/special_window_sheet.dart';

/// 27 October 2027 at [h]:[m] on Amsterdam's clock, as a UTC instant.
DateTime at(int h, [int m = 0]) => placeDateUtc(2027, 10, 27, h, m);

LateRun late(DateTime startUtc, {Appliance a = Appliance.washer}) =>
    LateRun(PlannedRun(appliance: a, startUtc: startUtc), over: false);

const startIn = Appliance(
  id: 'vaatwasser',
  peakKw: 2.0,
  programDuration: Duration(minutes: 150),
  peakDuration: Duration(minutes: 23),
  timerKind: TimerKind.startIn,
);

List<bool> keepAwake() {
  final calls = <bool>[];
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
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => usePlaceZone('Europe/Amsterdam'));
  tearDownAll(() => usePlaceZone(null));
  setUp(() => useLanguage(AppLanguage.nl));

  group('F2: Bij de machine names the start of a relative timer', () {
    test('ready in: the ready time and the start, as the row', () {
      final v = runView(late(at(12)), at(8));
      final l = machineLines(v);
      expect(l.ready, S.klaarRondZin(clockAt(v.readyUtc)));
      expect(l.start, S.startZelfRond(clockAt(v.shownStartUtc)));
    });

    test('start in: the start too', () {
      final v = runView(late(at(12), a: startIn), at(8));
      expect(v.instr.kind, TimerKind.startIn);
      expect(machineLines(v).start, S.startZelfRond(clockAt(v.shownStartUtc)));
    });

    test('no start line for "start now", a clock time or an end time', () {
      expect(machineLines(runView(late(at(8)), at(8, 30))).start, isNull);
      const none = Appliance(
          id: 'wasdroger',
          peakKw: 0.8,
          programDuration: Duration(minutes: 150),
          peakDuration: Duration(minutes: 150));
      expect(machineLines(runView(late(at(12), a: none), at(8))).start,
          isNull);
      final end = Appliance.washer.copyWith(timerKind: TimerKind.endTime);
      expect(machineLines(runView(late(at(12), a: end), at(8))).start,
          isNull);
    });
  });

  group('F1: Bij de machine notices a run that became over', () {
    test('by the window end, as Today', () {
      final run = late(at(12));
      // Before the start: never over.
      expect(machineRunOver(run, at(11), windowEndUtc: at(15)), isFalse);
      // Late but still in time: start now.
      expect(machineRunOver(run, at(13), windowEndUtc: at(15)), isFalse);
      // Hours later the program no longer ends near the window.
      expect(machineRunOver(run, at(18), windowEndUtc: at(15)), isTrue);
      // Without a window: as it was at the opening.
      expect(machineRunOver(run, at(18)), isFalse);
      expect(
          machineRunOver(LateRun(run.run, over: true), at(11),
              windowEndUtc: at(15)),
          isTrue);
    });

    test('by the quiet hours', () {
      final run = late(at(12));
      // Started now (13:30) it would still run at 15:00.
      expect(
          machineRunOver(run, at(13, 30),
              windowEndUtc: at(16), quiet: const QuietHours(15, 16)),
          isTrue);
    });

    testWidgets('left open: the row\'s words, no setting and no button',
        (t) async {
      final keep = keepAwake();
      var now = at(8);
      await withClock(Clock(() => now), () async {
        await t.pumpWidget(MaterialApp(
          home: MachineScreen(
            late: late(at(12)),
            plan: DayPlan(
                verdict: DayVerdict.zonnig,
                windowStartUtc: at(10),
                windowEndUtc: at(15),
                maxSurplusKw: 3,
                runs: const []),
            button: (v, close) => FilledButton(
                key: const ValueKey('knop'),
                onPressed: close,
                child: Text(S.timerGezet)),
          ),
        ));
        expect(find.byKey(const ValueKey('knop')), findsOneWidget);
        expect(find.byKey(const ValueKey('machine_start')), findsOneWidget);
        // The evening: the run of the morning can no longer be followed.
        now = at(19);
        await t.pump(machineTick);
        expect(find.text(S.momentVoorbij), findsOneWidget);
        expect(find.byKey(const ValueKey('knop')), findsNothing);
        expect(find.byKey(const ValueKey('machine_klaar')), findsNothing);
        expect(find.byKey(const ValueKey('machine_start')), findsNothing);
        // Back from the background after the keep-awake ran out: the
        // screen is not kept on again for a run that is over.
        await t.pump(machineKeepAwake);
        expect(keep, [true, false]);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump();
        expect(keep, [true, false]);
        await t.pumpWidget(const SizedBox());
      });
    });
  });

  group('F1: a late start that still pays, as on Today', () {
    // Sun from 09:00 to 17:00 (Amsterdam), the washing machine at 10:00.
    DayPlan sunPlan() {
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: at(h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 15,
              windMs: 2),
      ];
      return buildDayPlan(
          steps: steps,
          acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 3.5 : 0.0],
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: 4);
    }

    test('one rule: the row and the machine screen agree', () {
      final plan = sunPlan();
      final run = plan.runs.single;
      final now = at(15, 45);
      final late = staggeredRuns(plan, now).single;
      expect(late.over, isTrue);
      final pct = lateNowPctOf(plan, run.appliance, now);
      expect(pct, isNotNull);
      final rows = PlanRows.of(
          plan: plan,
          runs: [runView(late, now)],
          nowUtc: now,
          today: true);
      expect(rows.rows.single.lateNowPct, pct);
      expect(rows.rows.single.button, isTrue);
    });

    testWidgets('the machine screen keeps its button for it', (t) async {
      keepAwake();
      final plan = sunPlan();
      final run = plan.runs.single;
      var now = at(15, 0);
      await withClock(Clock(() => now), () async {
        await t.pumpWidget(MaterialApp(
          home: MachineScreen(
            late: LateRun(run, over: false),
            plan: plan,
            button: (v, close) => FilledButton(
                key: const ValueKey('knop'),
                onPressed: close,
                child: Text(S.timerGezet)),
          ),
        ));
        now = at(15, 45);
        await t.pump(machineTick);
        final pct = lateNowPctOf(plan, run.appliance, now)!;
        expect(find.text(S.nuNogZon(pct)), findsOneWidget);
        expect(find.byKey(const ValueKey('knop')), findsOneWidget);
        // Later still, too little sun left: over.
        now = at(17, 30);
        await t.pump(machineTick);
        expect(lateNowPctOf(plan, run.appliance, now), isNull);
        expect(find.text(S.momentVoorbij), findsOneWidget);
        expect(find.byKey(const ValueKey('knop')), findsNothing);
        await t.pumpWidget(const SizedBox());
      });
    });
  });

  group('F9: "Liever geen stroom" keeps the sun plan out too', () {
    final day = DateTime(2027, 10, 27);
    SpecialWindow w(int from, int to, {bool avoid = true, DateTime? on}) =>
        SpecialWindow(day: on ?? day, fromMin: from, toMin: to, avoid: avoid);

    test('the window as quiet hours of that day, widened to quarters', () {
      expect(sunQuiet(null, null, day), isNull);
      const night = QuietHours(22, 7);
      expect(sunQuiet(night, null, day), night);
      // Cheap hours change nothing on the sun; another day neither.
      expect(sunQuiet(night, w(600, 720, avoid: false), day), night);
      expect(sunQuiet(night, w(600, 720), DateTime(2027, 10, 28)), night);
      final q = sunQuiet(night, w(10 * 60 + 10, 11 * 60 + 50), day)!;
      expect(q.containsWall(DateTime(2027, 10, 27, 10, 0)), isTrue);
      expect(q.containsWall(DateTime(2027, 10, 27, 11, 59)), isTrue);
      expect(q.containsWall(DateTime(2027, 10, 27, 12, 0)), isFalse);
      expect(q.containsWall(DateTime(2027, 10, 27, 9, 59)), isFalse);
      // The night stays.
      expect(q.containsWall(DateTime(2027, 10, 27, 23, 0)), isTrue);
      // To midnight.
      final late = sunQuiet(null, w(22 * 60, 23 * 60 + 59), day)!;
      expect(late.containsWall(DateTime(2027, 10, 27, 23, 59)), isTrue);
      expect(late.containsWall(DateTime(2027, 10, 27, 12, 0)), isFalse);
    });

    test('no sun run in the window; the text "plant dan niets" holds', () {
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: at(h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 15,
              windMs: 2),
      ];
      final ac = [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 3.5 : 0.0];
      DayPlan plan(QuietHours? q) => buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer, Appliance.dishwasher],
          someoneHome: true,
          capacityKw: 4,
          quiet: q);
      final free = plan(null);
      expect(free.runs.first.startUtc.isBefore(at(12)), isTrue);
      final q = sunQuiet(null, w(9 * 60, 12 * 60), day);
      final kept = plan(q);
      for (final r in kept.runs) {
        expect(r.startUtc.isBefore(at(12)), isFalse, reason: r.appliance.id);
        expect(q!.touches(r.startUtc, r.endUtc), isFalse);
      }
      expect(kept.runs, isNotEmpty);
    });
  });

  group('F4/F5: Speciale uren vandaag', () {
    test('the proposed start is never in the past', () {
      expect(specialStartProposal(DateTime(2027, 10, 27, 14, 20)),
          const TimeOfDay(hour: 15, minute: 0));
      // 23:xx proposed 23:00 before.
      expect(specialStartProposal(DateTime(2027, 10, 27, 23, 40)),
          const TimeOfDay(hour: 23, minute: 40));
    });

    test('an end before the start or already passed is asked again', () {
      // 08:00 to 10:00, typed at 15:00: gone already.
      expect(specialEndProblem(8 * 60, 10 * 60, 15 * 60), S.fSpecialAlVoorbij);
      expect(specialEndProblem(16 * 60, 15 * 60, 14 * 60), S.specialFout);
      expect(specialEndProblem(16 * 60, 16 * 60, 14 * 60), S.specialFout);
      // Started in the past, but not over yet: fine.
      expect(specialEndProblem(13 * 60, 17 * 60, 15 * 60), isNull);
    });

    test('the new sentence exists in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.fSpecialAlVoorbij.trim(), isNotEmpty, reason: l.name);
        if (l != AppLanguage.nl) {
          expect(S.fSpecialAlVoorbij,
              isNot(StringsNlCheck.text), reason: l.name);
        }
      }
    });
  });

  group('F8: "Stel hem in vanaf" follows the own awake hours', () {
    tearDown(() => setAwakeHours(7, 22));

    test('07:00 by default; the own start of the day when set', () {
      ownAwakeHoursEnabled = true;
      // Settable at 03:00 for a run at 13:00.
      expect(wakeSettableFrom(at(3), at(13)), at(7));
      expect(setAwakeHours(11, 24), isTrue);
      expect(wakeSettableFrom(at(3), at(13)), at(11));
      // Already in the awake hours: as it is.
      expect(wakeSettableFrom(at(11, 30), at(13)), at(11, 30));
      // The run itself starts before waking: the true moment.
      expect(wakeSettableFrom(at(3), at(9)), at(3));
    });

    test('"tomorrow morning" before the own start of the day', () {
      ownAwakeHoursEnabled = true;
      String said(DateTime from) => timerFromText(from, at(20),
          nextMorning: () => 'morgenochtend',
          from: (t, {required otherDay}) => otherDay ? 'morgen $t' : t);
      final tomorrow9 = placeDateUtc(2027, 10, 28, 9);
      expect(said(tomorrow9), 'morgen 09:00');
      setAwakeHours(10, 24);
      expect(said(tomorrow9), 'morgenochtend');
    });
  });

  group('F6: own appliance', () {
    for (final l in [AppLanguage.nl, AppLanguage.ar]) {
      testWidgets('the watt steps in the language ($l)', (t) async {
        useLanguage(l);
        await t.pumpWidget(const MaterialApp(
            home: CustomApplianceScreen(
                appliance: CustomAppliance(id: 'eigen_1', name: 'Pomp'),
                isNew: false)));
        expect(find.byTooltip(stepTip('−${S.watt(50)}')), findsOneWidget);
        expect(find.byTooltip(stepTip('+${S.watt(50)}')), findsOneWidget);
        if (l == AppLanguage.ar) {
          expect(find.byTooltip(stepTip('−50 W')), findsNothing);
        }
      });
    }
  });

  group('F3: Zo ziet een dag eruit', () {
    testWidgets('the last line stays above the gesture bar', (t) async {
      t.view.physicalSize = const Size(400, 700);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(bottom: 48);
      t.view.viewPadding = const FakeViewPadding(bottom: 48);
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: ExampleDayScreen()));
      final list = t.widget<ListView>(find.byType(ListView));
      expect((list.padding as EdgeInsets).bottom, 16 + 48);
    });
  });
}

/// The Dutch sentence, to see that no language kept it untranslated.
abstract final class StringsNlCheck {
  static const text =
      'Die eindtijd is vandaag al voorbij. Kies een latere tijd.';
}
