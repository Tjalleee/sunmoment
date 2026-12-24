// Timer steps (half hours or whole hours) and the program length per
// appliance. Runs the same in any time zone of the test machine: all
// times are UTC instants and the roof's clock is UTC.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'helpers_icon.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

Settings settings() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

Appliance washerOf(Settings s) =>
    s.toAppliances().firstWhere((a) => a.id == Appliance.washer.id);

/// A day with full sun from [from] to [to] (UTC hours) and none otherwise.
({List<WeatherStep> steps, List<double> ac}) sunDay(int from, int to) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: utc(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 20,
        windMs: 2,
      ),
  ];
  return (
    steps: steps,
    ac: [for (var h = 4; h < 22; h++) h >= from && h < to ? 3.0 : 0.0],
  );
}

void main() {
  setUpAll(() => usePlaceZone('UTC'));
  setUp(() => useLanguage(AppLanguage.nl));
  tearDownAll(() => usePlaceZone(null));

  group('timer step', () {
    test('whole hours by default, also for old settings', () {
      final s = settings();
      expect(s.washerTimerStepMinutes, 60);
      expect(washerOf(s).timerStep, const Duration(hours: 1));
      final old = Settings.fromJson({
        'placeName': 'Utrecht',
        'lat': 52.09,
        'lon': 5.12,
        'washerTimerKind': 'readyIn',
      });
      expect(old.washerTimerStepMinutes, 60);
      expect(old.dryerTimerStepMinutes, 60);
      expect(old.dishwasherTimerStepMinutes, isNull);
    });

    test('rounding to whole hours gives whole-hour instructions', () {
      final s = settings()..washerTimerStepMinutes = 60;
      final washer = washerOf(s);
      final run = PlannedRun(appliance: washer, startUtc: utc(12));
      // At 08:30: the end is 5 h 22 min away.
      final i = timerInstruction(run, utc(8, 30));
      expect(i.delay, const Duration(hours: 6));
      expect(S.uren(i.delay!), '6\u00A0uur');
      // core batch (P054-1): at 08:50 (5 h 2 min) the step below starts
      // it 2 minutes early: 5 hours, not 6 (58 minutes late).
      expect(timerInstruction(run, utc(8, 50)).delay,
          const Duration(hours: 5));
      // Every minute of the morning: never a half hour.
      for (var m = 0; m < 4 * 60; m += 7) {
        final now = utc(8).add(Duration(minutes: m));
        final d = timerInstruction(run, now).delay!;
        expect(d.inMinutes % 60, 0, reason: '$now');
        expect(S.uren(d), isNot(contains(',5')));
      }
      // Half hours keep the old behaviour.
      s.washerTimerStepMinutes = 30;
      final half = timerInstruction(
          PlannedRun(appliance: washerOf(s), startUtc: utc(12)), utc(8, 30));
      expect(half.delay, const Duration(hours: 5, minutes: 30));
      expect(S.uren(half.delay!), '5,5\u00A0uur');
    });

    test('start in: whole hours too', () {
      final s = settings()
        ..washerTimerKind = TimerKind.startIn
        ..washerTimerStepMinutes = 60;
      final run = PlannedRun(appliance: washerOf(s), startUtc: utc(12));
      expect(timerInstruction(run, utc(8, 30)).delay,
          const Duration(hours: 4));
      // core batch (P054-0): 3 h 10 min ahead: 3 hours (10 min early).
      expect(timerInstruction(run, utc(8, 50)).delay,
          const Duration(hours: 3));
    });

    test('dishwasher and dryer follow the washer when they share its timer',
        () {
      final s = settings()
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
        ..washerTimerStepMinutes = 30
        ..dishwasherTimerStepMinutes = 60
        ..dryerTimerStepMinutes = 60
        ..dryerSameAsWasher = true;
      Duration stepOf(String id) =>
          s.toAppliances().firstWhere((a) => a.id == id).timerStep;
      // Dishwasher "same timer" (kind null): the washer's step.
      expect(stepOf('vaatwasser'), const Duration(minutes: 30));
      expect(stepOf('wasdroger'), const Duration(minutes: 30));
      s
        ..dishwasherTimerKind = TimerKind.startIn
        ..dryerSameAsWasher = false;
      expect(stepOf('vaatwasser'), const Duration(hours: 1));
      expect(stepOf('wasdroger'), const Duration(hours: 1));
    });

    test('own appliance keeps its step', () {
      const c = CustomAppliance(
          id: 'eigen_1',
          name: 'Boiler',
          timerKind: TimerKind.readyIn,
          timerStepMinutes: 30);
      final back = CustomAppliance.fromJson(c.toJson())!;
      expect(back.timerStepMinutes, 30);
      expect(back.toAppliance().timerStep, const Duration(minutes: 30));
      final old = CustomAppliance.fromJson(
          {'id': 'eigen_2', 'name': 'Oud', 'watt': 500, 'minutes': 60})!;
      expect(old.timerStepMinutes, 60);
    });
  });

  group('program length', () {
    test('defaults as before; the choices hold them', () {
      final s = settings()..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
      final a = {for (final x in s.toAppliances()) x.id: x};
      expect(a['wasmachine']!.programDuration, Appliance.washer.programDuration);
      expect(a['vaatwasser']!.programDuration,
          Appliance.dishwasher.programDuration);
      expect(a['wasdroger']!.programDuration, Appliance.dryer.programDuration);
      expect(a['wasdroger']!.peakDuration, Appliance.dryer.peakDuration);
      expect(Settings.washerProgramChoices, contains(s.washerProgramMinutes));
      expect(Settings.dishwasherProgramChoices,
          contains(s.dishwasherProgramMinutes));
      expect(Settings.dryerProgramChoices, contains(s.dryerProgramMinutes));
    });

    test('a long eco program: "ready in" is set later, so the machine still '
        'starts at the planned time', () {
      final s = settings()..washerTimerStepMinutes = 30;
      final short = PlannedRun(appliance: washerOf(s), startUtc: utc(12));
      s.washerProgramMinutes = 240;
      final eco = PlannedRun(appliance: washerOf(s), startUtc: utc(12));
      expect(eco.endUtc, utc(16));
      final now = utc(9);
      final iShort = timerInstruction(short, now);
      final iEco = timerInstruction(eco, now);
      expect(iShort.delay, const Duration(hours: 5)); // 13:52 -> 14:00
      expect(iEco.delay, const Duration(hours: 7)); // ready at 16:00
      // The machine starts at "ready" minus its own program.
      expect(readyAtUtc(eco, iEco, now).subtract(const Duration(hours: 4)),
          utc(12));
    });

    test('with the zonwekker a longer program starts earlier', () {
      final day = sunDay(8, 17);
      DateTime washerStart(int minutes) {
        final s = settings()
          ..applianceIds = {'wasmachine'}
          ..washerProgramMinutes = minutes;
        final plan = buildDayPlan(
          steps: day.steps,
          acKw: day.ac,
          appliances: s.toAppliances(),
          someoneHome: false,
          anchorEndUtc: utc(16),
        );
        return plan.runs.single.startUtc;
      }

      expect(washerStart(112), utc(14));
      expect(washerStart(240), utc(12));
    });

    test('JSON round trip, and odd values', () {
      final s = settings()
        ..washerProgramMinutes = 180
        ..dishwasherProgramMinutes = 270
        ..dryerProgramMinutes = 90
        ..washerTimerStepMinutes = 30
        ..dishwasherTimerStepMinutes = 60
        ..dryerTimerStepMinutes = 30;
      final back = Settings.fromJson(s.toJson());
      expect(back.washerProgramMinutes, 180);
      expect(back.dishwasherProgramMinutes, 270);
      expect(back.dryerProgramMinutes, 90);
      expect(back.washerTimerStepMinutes, 30);
      expect(back.dishwasherTimerStepMinutes, 60);
      expect(back.dryerTimerStepMinutes, 30);

      final odd = Settings.fromJson({
        ...s.toJson(),
        'washerTimerStepMinutes': 45,
        'washerProgramMinutes': 5000,
      });
      expect(odd.washerTimerStepMinutes, 60);
      expect(odd.washerProgramMinutes, CustomAppliance.maxMinutes);

      final old = Settings.fromJson(
          {'placeName': 'Utrecht', 'lat': 52.09, 'lon': 5.12});
      expect(old.washerProgramMinutes, 112);
      expect(old.dishwasherProgramMinutes, 150);
      expect(old.dryerProgramMinutes, 150);
    });
  });

  group('the plan stays in the sun', () {
    test('every real start of a whole-hour timer lies in the window', () {
      // Long enough for the dryer, which heats for its whole program
      // (until 13:30 here, at most half an hour after the window).
      final day = sunDay(8, 14);
      final s = settings()
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
        ..dryerSameAsWasher = true;
      final plan = buildDayPlan(
        steps: day.steps,
        acKw: day.ac,
        appliances: s.toAppliances(),
        someoneHome: true,
      );
      expect(plan.windowStartUtc, utc(8));
      expect(plan.windowEndUtc, utc(14));
      expect(plan.runs.map((r) => r.appliance.id),
          ['wasmachine', 'vaatwasser', 'wasdroger']);
      for (final run in plan.runs) {
        expect(run.appliance.timerStep, const Duration(hours: 1));
        // Set at any minute in the hours before the start.
        for (var m = 0; m <= 6 * 60; m += 1) {
          final now = run.startUtc.subtract(Duration(minutes: m));
          final ready = readyAtUtc(run, timerInstruction(run, now), now);
          final start = ready.subtract(run.appliance.programDuration);
          // a25fix1 (appliances-1): "zet hem nu aan" may start a run up to
          // a quarter of an hour early (kStartNowEarly).
          expect(
              start.isBefore(
                  plan.windowStartUtc!.subtract(kStartNowEarly)),
              isFalse,
              reason: '${run.appliance.id} set at $now');
          expect(start.isBefore(plan.windowEndUtc!), isTrue,
              reason: '${run.appliance.id} set at $now');
        }
      }
    });

    test('the next run waits a whole timer step', () {
      final day = sunDay(8, 16);
      final s = settings()..applianceIds = {'wasmachine', 'vaatwasser'};
      final plan = buildDayPlan(
        steps: day.steps,
        acKw: day.ac,
        appliances: s.toAppliances(),
        someoneHome: true,
      );
      final washer = plan.runs.first;
      final dish = plan.runs.last;
      // The washer may really start up to an hour late, then heats 12 min.
      expect(dish.startUtc.difference(washer.startUtc),
          const Duration(minutes: 90));
      // Nothing late: the late advice keeps the plan.
      final late = staggeredRuns(plan, utc(6));
      expect([for (final r in late) r.run.startUtc],
          [for (final r in plan.runs) r.startUtc]);
    });

    test('a run that a whole-hour timer could push out of the sun is not '
        'planned', () {
      final day = sunDay(8, 10);
      final s = settings()..applianceIds = {'wasmachine', 'vaatwasser'};
      final plan = buildDayPlan(
        steps: day.steps,
        acKw: day.ac,
        appliances: s.toAppliances(),
        someoneHome: true,
      );
      // Window 08:00-10:00; the dishwasher would start at 09:30, and a
      // whole-hour timer could start it at 10:29.
      expect(plan.runs.map((r) => r.appliance.id), ['wasmachine']);
      s.washerTimerStepMinutes = 30;
      final half = buildDayPlan(
        steps: day.steps,
        acKw: day.ac,
        appliances: s.toAppliances(),
        someoneHome: true,
      );
      // R3-C (review 6, §1.43): with a half-hour step the start fits the
      // window, but the dishwasher heats again long after 10:00: less
      // than 60% of the run on the sun, so it is still left out (before:
      // planned, 2 runs).
      expect(half.runs.map((r) => r.appliance.id), ['wasmachine']);
      expect(half.skipped['vaatwasser'], SkipReason.heatsAfterSun);
    });
  });

  group('TimerFields', () {
    Future<void> pump(WidgetTester t, Widget w) => t.pumpWidget(
        MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))));

    testWidgets('step only for ready-in and start-in; program length chips',
        (t) async {
      int? step, program;
      Widget fields(TimerKind kind) => TimerFields(
            question: S.timerVraag,
            kind: kind,
            maxAheadHours: 12,
            onKind: (_) {},
            onMaxAhead: (_) {},
            stepMinutes: 60,
            onStep: (v) => step = v,
            programMinutes: 112,
            programChoices: Settings.washerProgramChoices,
            onProgram: (v) => program = v,
          );
      await pump(t, fields(TimerKind.readyIn));
      expect(find.text(S.timerStapVraag), findsOneWidget);
      expect(find.text(S.programmaDuurVraag), findsOneWidget);
      for (final label in ['½\u00A0uur', '1\u00A0uur']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await t.tap(find.text('½\u00A0uur'));
      expect(step, 30);
      // The program length is free in quarters of an hour (review 4,
      // #12): − "2 uur" +, from the calibrated 112 minutes.
      final length = find.byKey(const ValueKey('programma_duur'));
      expect(find.descendant(of: length, matching: find.text('2\u00A0uur')),
          findsOneWidget);
      // Spacing standard (21 Nov 2026): the stepper sits lower now.
      await t.ensureVisible(length);
      await t.pumpAndSettle();
      await t.tap(find.descendant(
          of: length, matching: findIcon(Icons.add)));
      expect(program, 135);
      await t.tap(find.descendant(
          of: length, matching: findIcon(Icons.remove)));
      expect(program, 105);

      await pump(t, fields(TimerKind.endTime));
      expect(find.text(S.timerStapVraag), findsNothing);
      expect(find.text(S.programmaDuurVraag), findsOneWidget);
    });

    testWidgets('old call sites: no new questions', (t) async {
      await pump(
          t,
          TimerFields(
            question: S.timerVraag,
            kind: TimerKind.readyIn,
            maxAheadHours: 12,
            onKind: (_) {},
            onMaxAhead: (_) {},
          ));
      expect(find.text(S.timerStapVraag), findsNothing);
      expect(find.text(S.programmaDuurVraag), findsNothing);
    });

    // Fixer 14 (r37): a reach not longer than the programme gets one
    // line, exactly when the plans drop the timer (usableTimerKind).
    testWidgets('a reach not longer than the programme is said',
        (t) async {
      for (final kind in TimerKind.values) {
        for (final (program, step, reach) in [
          (180, 60, 3),
          (170, 60, 3),
          (150, 60, 3),
          (179, 30, 3),
          (480, 30, 6),
          (112, 60, 12),
        ]) {
          await pump(
              t,
              TimerFields(
                question: S.timerVraag,
                kind: kind,
                maxAheadHours: reach,
                onKind: (_) {},
                onMaxAhead: (_) {},
                stepMinutes: step,
                onStep: (_) {},
                programMinutes: program,
              ));
          final a = Appliance.washer.copyWith(
              programDuration: Duration(minutes: program),
              timerKind: kind,
              maxTimerAhead: Duration(hours: reach),
              timerStep: Duration(minutes: step));
          expect(find.text(S.timerReiktTeKort),
              a.usableTimerKind != kind ? findsOneWidget : findsNothing,
              reason: '$kind $program min, step $step, reach $reach h');
        }
      }
    });

    test('short lengths in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final m in [30, 60, 90, 112, 150, 270]) {
          expect(S.halveUren(m), isNotEmpty);
          expect(S.halveUren(m), isNot(contains('.5')));
        }
      }
      useLanguage(AppLanguage.nl);
      expect(S.halveUren(112), '2\u00A0uur');
      expect(S.halveUren(270), '4½\u00A0uur');
    });
  });
}
