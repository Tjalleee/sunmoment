import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'dart:math' as math;
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';

const lat = 52.1, lon = 5.1;

List<WeatherStep> day(double Function(int h) ghiAt,
        {double temp = 15, DateTime? date}) =>
    [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: (date ?? DateTime.utc(2027, 4, 10)).add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: ghiAt(h),
          dni: ghiAt(h) * 1.1,
          dhi: ghiAt(h) * 0.25,
          temperatureC: temp,
          windMs: 2,
        ),
    ];

final system = PvSystem(
  planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)],
);

DayPlan planFor(List<WeatherStep> steps,
        {DateTime? anchorEndUtc, bool someoneHome = false}) =>
    buildDayPlan(
      steps: steps,
      acKw: acPowerSeries(system, steps, lat, lon),
      appliances: const [Appliance.washer, Appliance.dishwasher],
      someoneHome: someoneHome,
      anchorEndUtc: anchorEndUtc,
    );

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  group('zonwekker (anchorEndUtc)', () {
    final steps = day((h) => h >= 6 && h <= 17 ? 700.0 : 0.0);

    test('without anchor the plan starts at the window opening', () {
      final plan = planFor(steps);
      expect(plan.runs.first.startUtc, plan.windowStartUtc);
    });

    test('with anchor the last run ends near the anchor, inside the window',
        () {
      final anchor = DateTime.utc(2027, 4, 10, 15); // 17:00 CEST
      final plan = planFor(steps, anchorEndUtc: anchor);
      final last = plan.runs.last;
      expect(last.endUtc.isAfter(anchor), isFalse);
      expect(anchor.difference(last.endUtc), lessThan(const Duration(hours: 1)));
      // Still inside the solar window.
      expect(
          plan.runs.first.startUtc.isBefore(plan.windowStartUtc!), isFalse);
    });

    test('anchor before the window falls back to the window start', () {
      final plan = planFor(steps,
          anchorEndUtc: DateTime.utc(2027, 4, 10, 5));
      expect(plan.runs.first.startUtc, plan.windowStartUtc);
    });
  });

  group('dayExplanation', () {
    test('hot day mentions heat loss', () {
      final why = dayExplanation(
          steps: day((h) => h >= 6 && h <= 17 ? 800.0 : 0.0, temp: 32),
          latitude: lat,
          longitude: lon)!;
      expect(why.kind, ExplanationKind.heat);
      expect(why.pct, greaterThanOrEqualTo(4));
      expect(S.uitleg(why.kind, why.pct, isToday: true), contains('warmte'));
    });

    test('dark day mentions heavy clouds', () {
      final why = dayExplanation(
          steps: day((h) => 60.0), latitude: lat, longitude: lon)!;
      expect(why.kind, ExplanationKind.heavyClouds);
      expect(S.uitleg(why.kind, 0, isToday: false), contains('bewolkt morgen'));
    });

    test('clear cool day praises conditions', () {
      final why = dayExplanation(
          steps: day((h) {
            // Near-clear-sky bell curve.
            final x = (h - 12).abs();
            return x > 7 ? 0.0 : 820.0 * (1 - x / 8);
          }, temp: 12),
          latitude: lat,
          longitude: lon);
      expect(why, isNotNull);
    });

    // The clear sky explanation.dart compares with, at the hour's middle.
    double clearAt(int h) {
      final sun = solarPosition(
          DateTime.utc(2027, 4, 10, h, 30), lat, lon);
      final c = math.cos(sun.zenithDeg * math.pi / 180);
      return c <= 0.01 ? 0.0 : 1098 * c * math.exp(-0.059 / c);
    }

    test('sun that comes and goes is called mixed clouds', () {
      final why = dayExplanation(
          steps: day((h) => clearAt(h) * (h.isEven ? 0.95 : 0.2)),
          latitude: lat,
          longitude: lon);
      expect(why?.kind, ExplanationKind.mixedClouds);
    });

    test('an even thin grey (haze, fog) is "evenly grey", not "comes and goes"',
        () {
      final why = dayExplanation(
          steps: day((h) => clearAt(h) * 0.55),
          latitude: lat,
          longitude: lon);
      expect(why?.kind, ExplanationKind.evenGrey);
    });
  });

  group('deliveryDayFor', () {
    test('before the notify time → today', () {
      final d = deliveryDayFor(DateTime(2027, 4, 10, 5, 20), 7, 30);
      expect(d, DateTime(2027, 4, 10));
    });
    test('after the notify time → tomorrow (23:50 case)', () {
      final d = deliveryDayFor(DateTime(2027, 4, 10, 23, 50), 7, 30);
      expect(d, DateTime(2027, 4, 11));
    });
    test('early notify time already passed at fetch → tomorrow', () {
      final d = deliveryDayFor(DateTime(2027, 4, 10, 5, 20), 5, 0);
      expect(d, DateTime(2027, 4, 11));
    });
    test('month rollover via field arithmetic', () {
      final d = deliveryDayFor(DateTime(2027, 4, 30, 22, 0), 7, 30);
      expect(d, DateTime(2027, 5, 1));
    });
  });

  group('buildMorningMessage', () {
    test('sunny day produces title with window and a timer line', () {
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0);
      final plan = planFor(steps);
      final msg =
          buildMorningMessage(plan, DateTime.utc(2027, 4, 10, 5, 30))!;
      // Kernflow B1: the act is the title, the window the reason.
      expect(msg.body, contains('Zon '));
      expect(msg.body, contains('–'));
      // Today's words (review of 6 November 2026, point 6).
      expect(msg.title, contains('zet de timer op'));
      expect(msg.body, contains('Klaar rond'));
    });

    test('dark day produces no message', () {
      final plan = planFor(day((h) => 50.0));
      expect(buildMorningMessage(plan, DateTime.utc(2027, 4, 10, 5)), isNull);
    });
  });

  group('buildEveningMessage', () {
    test('sunny tomorrow with reachable timer gives a vanavond line', () {
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0,
          date: DateTime.utc(2027, 4, 11));
      final plan = planFor(steps);
      // Delivery 21:00 CEST the evening before = 19:00 UTC on the 10th.
      final msg =
          buildEveningMessage(plan, DateTime.utc(2027, 4, 10, 19))!;
      // Kernflow B1: the act is the title, tomorrow's sun the reason.
      expect(msg.title, startsWith('Wasmachine: zet vanavond de timer op '));
      expect(msg.body, startsWith('Dan is hij morgen rond '));
      expect(msg.body, contains('Morgen zonnig'));
    });
    test('no timer: the evening says when to start, not "too far"', () {
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
      );
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0,
          date: DateTime.utc(2027, 4, 11));
      final p = buildDayPlan(
        steps: steps,
        acKw: acPowerSeries(system, steps, lat, lon),
        appliances: const [washer],
        // Nobody home: no start by hand at all (review of 6 November 2026).
        someoneHome: true,
      );
      final msg = buildEveningMessage(p, DateTime.utc(2027, 4, 10, 19))!;
      expect(msg.title, startsWith('Wasmachine: zet hem morgen om '));
      expect(msg.title, isNot(endsWith('.')));
    });
    test('dark tomorrow -> null', () {
      final plan = planFor(day((h) => 40.0, date: DateTime.utc(2027, 4, 11)));
      expect(buildEveningMessage(plan, DateTime.utc(2027, 4, 10, 19)), isNull);
    });
  });

  group('watchdogStatus', () {
    YieldLog logWith(double ratio, int days) {
      final log = YieldLog(baselineK: 1.0);
      for (var i = 0; i < days; i++) {
        final key = YieldLog.dayKey(DateTime(2027, 5, 1 + i));
        log.expected[key] = 10.0;
        log.actual[key] = 10.0 * ratio;
      }
      return log;
    }

    test('too few samples -> unknown', () {
      expect(watchdogStatus(logWith(0.5, 3)).state, WatchdogState.unknown);
    });
    test('healthy around 100%', () {
      final st = watchdogStatus(logWith(0.97, 10));
      expect(st.state, WatchdogState.healthy);
      expect(st.ratioPct, 97);
    });
    test('structurally low -> check', () {
      expect(watchdogStatus(logWith(0.6, 10)).state, WatchdogState.check);
    });
    test('dark days (low expected) do not count', () {
      final log = YieldLog(baselineK: 1.0);
      for (var i = 0; i < 10; i++) {
        final key = YieldLog.dayKey(DateTime(2027, 1, 1 + i));
        log.expected[key] = 0.4; // winter noise, below threshold
        log.actual[key] = 0.1;
      }
      expect(watchdogStatus(log).state, WatchdogState.unknown);
    });
  });

  group('widgetDay', () {
    test('sunny day: clock times only, valid until the window closes', () {
      final plan = planFor(day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0));
      final w = widgetDay(plan, DateTime(2027, 4, 10))!;
      expect(w.titleOnDay, startsWith('Vandaag zonnig: '));
      expect(w.titleBefore, startsWith('Morgen zonnig: '));
      expect(w.line, contains('Wasmachine '));
      expect(w.line, contains(' · '));
      expect(w.line, isNot(contains('klaar over')));
      expect(w.untilUtc, plan.windowEndUtc);
      expect(w.dayStartUtc, placeDateUtc(2027, 4, 10));
    });
    test('after midnight tomorrow\'s entry is about today', () {
      // The widget switches from titleBefore to titleOnDay at dayStartUtc:
      // that is local midnight, not 24 h after anything (DST night 28-03).
      final plan = planFor(day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0,
          date: DateTime.utc(2027, 3, 28)));
      final w = widgetDay(plan, DateTime(2027, 3, 28))!;
      expect(w.dayStartUtc, placeDateUtc(2027, 3, 28));
      expect(w.titleOnDay, startsWith('Vandaag'));
    });
    test('dark day says so on both sides of midnight', () {
      final plan = planFor(day((h) => 40.0, date: DateTime.utc(2027, 4, 11)));
      final w = widgetDay(plan, DateTime(2027, 4, 11))!;
      expect(w.titleBefore, 'Morgen weinig zon');
      expect(w.titleOnDay, 'Vandaag weinig zon');
      expect(w.untilUtc, placeDateUtc(2027, 4, 11, 17));
    });
    test('sunny day without plannable appliances is still sunny', () {
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0);
      final plan = buildDayPlan(
        steps: steps,
        acKw: acPowerSeries(system, steps, lat, lon),
        appliances: const [Appliance.dryer],
        someoneHome: false,
      );
      expect(plan.runs, isEmpty);
      final w = widgetDay(plan, DateTime(2027, 4, 10))!;
      expect(w.titleOnDay, startsWith('Vandaag zonnig: '));
      expect(w.line, isEmpty);
    });
    test('no forecast for the day -> nothing', () {
      expect(widgetDay(null, DateTime(2027, 4, 12)), isNull);
    });
  });

  group('runs that are over', () {
    final plan = planFor(day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0));
    test('a late notification: start now, never "klaar over 0 uur"', () {
      // Just after the first run's planned end; it still fits in the sun.
      final now = plan.runs.first.endUtc.add(const Duration(minutes: 1));
      final msg = buildMorningMessage(plan, now)!;
      // a25fix1 (appliances-1): only the shortest setting is left, so
      // "zet hem nu aan" (a machine may not take that setting).
      expect(msg.title, startsWith('Wasmachine: zet hem nu aan'));
      expect(msg.title, isNot(contains('over 0 uur')));
    });
    test('a late notification: a passed start-in run says "nu aanzetten"',
        () {
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.startIn,
      );
      const dish = Appliance(
        id: 'vaatwasser',
        peakKw: 1.9,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.startIn,
      );
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0);
      final p = buildDayPlan(
        steps: steps,
        acKw: acPowerSeries(system, steps, lat, lon),
        appliances: const [washer, dish],
        someoneHome: false,
      );
      final now = p.runs.first.startUtc.add(const Duration(minutes: 10));
      final msg = buildMorningMessage(p, now)!;
      // With hours of sun left, a passed start is "switch on now", never
      // "voorbij" and never "start over 0 uur".
      expect(msg.title, 'Wasmachine: zet hem nu aan');
      expect(msg.body, contains('Tik voor je hele plan'));
      expect(msg.body, isNot(contains('over 0')));
    });
    test('no run fits the sun any more: no notification at all', () {
      final now = plan.windowEndUtc!.subtract(const Duration(minutes: 60));
      expect(buildMorningMessage(plan, now), isNull);
    });
    test('ready-in never shorter than the program itself', () {
      final run = plan.runs.first;
      // Half an hour after the planned start: the shortest valid setting
      // means "start now".
      final now = run.startUtc.add(const Duration(minutes: 30));
      final instr = timerInstruction(run, now);
      // a25fix1 (appliances-1): the shortest setting means start now.
      expect(instr.startNow, isTrue);
      expect(isRunOver(run, now, windowEndUtc: plan.windowEndUtc), isFalse);
      // Without a window to fit in, a started run is over.
      expect(isRunOver(run, now), isTrue);
    });
    test('a late start that would end well after the window is over', () {
      final run = plan.runs.first;
      final now =
          plan.windowEndUtc!.subtract(run.appliance.programDuration ~/ 2);
      expect(isRunOver(run, now, windowEndUtc: plan.windowEndUtc), isTrue);
    });
    test('short window: a run is never over at its own planned start', () {
      // Sun only 08:00-12:00 UTC: the staggered dishwasher ends close to
      // the window's end (after it when its timer starts it a step late),
      // but at its planned start it must still be followable. R3-C
      // (review 6, §1.43): an hour more sun than before; with three hours
      // the dishwasher's second heating came after the sun and it is no
      // longer planned.
      final short = planFor(day((h) => h >= 8 && h <= 11 ? 700.0 : 0.0));
      expect(short.runs.length, greaterThanOrEqualTo(2));
      for (final r in short.runs) {
        expect(r.startUtc.isBefore(short.windowEndUtc!), isTrue);
        expect(isRunOver(r, r.startUtc, windowEndUtc: short.windowEndUtc),
            isFalse);
        expect(
            isRunOver(r, r.startUtc.add(const Duration(minutes: 20)),
                windowEndUtc: short.windowEndUtc),
            isFalse);
      }
    });
    test('end-time timer: never an end time the program cannot make', () {
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.endTime,
      );
      final run = PlannedRun(
          appliance: washer, startUtc: DateTime.utc(2027, 4, 10, 7));
      final now = DateTime.utc(2027, 4, 10, 8); // planned end 08:52
      final at = timerInstruction(run, now).atUtc!;
      expect(at.isBefore(now.add(washer.programDuration)), isFalse);
      expect(at, DateTime.utc(2027, 4, 10, 10)); // 09:52 -> 10:00
      // Before the planned start the planned end stands, on the nearest
      // half hour (update 4, u4plan #13: 08:52 -> 09:00).
      expect(timerInstruction(run, DateTime.utc(2027, 4, 10, 6)).atUtc,
          DateTime.utc(2027, 4, 10, 9));
    });
    test('morning message: beyond the timer says from when, as Today', () {
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 3),
      );
      final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0);
      final p = buildDayPlan(
        steps: steps,
        acKw: acPowerSeries(system, steps, lat, lon),
        appliances: const [washer],
        someoneHome: false,
      );
      // Two hours before sunrise-ish: the run is > 3 h away.
      final now = p.runs.first.startUtc.subtract(const Duration(hours: 4));
      final msg = buildMorningMessage(p, now)!;
      // Since 27 October 2026 the same rule as the card on Today
      // (core/run_view.dart), no longer a clock time to switch it on.
      expect(msg.body,
          startsWith('Wasmachine: nog te ver weg voor je timer. Stel hem in vanaf ')); // update 4 (u4texts)
      expect(msg.body, isNot(contains('klaar over')));
    });
  });

  test('equally long sunny stretches: the strongest one wins', () {
    // Two separate one-hour peaks; the later one is clearly stronger.
    final steps = day((h) => switch (h) { 9 => 700.0, 12 => 850.0, _ => 60.0 });
    final ac = acPowerSeries(system, steps, lat, lon);
    final plan = buildDayPlan(
      steps: steps,
      acKw: ac,
      appliances: const [Appliance.washer],
      someoneHome: true,
      capacityKw: system.ratedAcKw,
    );
    expect(plan.verdict, isNot(DayVerdict.weinigZon));
    expect(plan.windowStartUtc, DateTime.utc(2027, 4, 10, 12));
  });
}
