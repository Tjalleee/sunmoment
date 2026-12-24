// a25fix1 (25-expert logic audit, 22 November 2026): the core planner,
// the week and "Waarom?". Each group is one audit item; it failed before
// the fix and passes after it. Run in TZ=Europe/Amsterdam and TZ=UTC.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show QuietHours;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show kMoneyFloor;
import 'package:sunmoment/ui/why_text.dart';

DateTime utc(int h, [int m = 0, int s = 0]) =>
    DateTime.utc(2027, 6, 15, h, m, s);

List<WeatherStep> steps() => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
            startUtc: utc(h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2),
    ];

const hourStep = Duration(hours: 1);

// 13 December 2026 is a Sunday.
DayOutlook o(int i, double kwh,
        {DayVerdict verdict = DayVerdict.weinigZon,
        bool windowed = true,
        bool away = false,
        double? wash}) =>
    DayOutlook(
      day: DateTime(2026, 12, 13 + i),
      index: i,
      hasForecast: true,
      verdict: verdict,
      blockKwh: kwh,
      fromUtc: DateTime.utc(2026, 12, 13 + i, 10),
      toUtc: DateTime.utc(2026, 12, 13 + i, 12),
      windowed: windowed,
      away: away,
      washKwh: wash,
    );

void main() {
  setUpAll(ensureTzLoaded);
  setUp(() {
    usePlaceZone('UTC');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('plan-1: the dryer never says "start now" once the unstarted washer '
      'is over', () {
    const washer = Appliance(
      id: 'wasmachine',
      peakKw: 2.0,
      programDuration: Duration(minutes: 180),
      peakDuration: Duration(minutes: 12),
      timerKind: TimerKind.readyIn,
    );
    final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: utc(8),
      windowEndUtc: utc(16, 30),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: washer, startUtc: utc(9)),
        PlannedRun(appliance: Appliance.dryer, startUtc: utc(12, 30)),
      ],
    );
    for (var now = utc(12);
        !now.isAfter(utc(14, 45));
        now = now.add(const Duration(minutes: 15))) {
      final d = staggeredRuns(plan, now)
          .firstWhere((r) => r.run.appliance.id == 'wasdroger');
      expect(d.over, isTrue, reason: '$now');
      expect(!d.over && runView(d, now).instr.startNow, isFalse);
    }
    // A washer marked started keeps the dryer as it was.
    final started = staggeredRuns(plan, utc(14, 15),
            started: {'wasmachine': utc(11, 30)})
        .firstWhere((r) => r.run.appliance.id == 'wasdroger');
    expect(started.over, isFalse);
  });

  group('plan-2: quiet hours ("Niet plannen als je slaapt")', () {
    const quiet = QuietHours(13, 21);
    DayPlan plan({List<PlannedRun>? runs}) => DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: utc(8),
          windowEndUtc: utc(13),
          maxSurplusKw: 3,
          runs: runs ??
              [PlannedRun(appliance: Appliance.dishwasher, startUtc: utc(10))],
          quiet: quiet,
        );

    test('a late start that would run into the quiet hours is over', () {
      expect(runViews(plan(), utc(10)).single.over, isFalse);
      expect(runViews(plan(), utc(10, 40)).single.over, isTrue);
      expect(runViews(plan(), utc(11)).single.over, isTrue);
      // Without quiet hours the same run still counts (end + margin).
      final open = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: utc(8),
          windowEndUtc: utc(13),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(appliance: Appliance.dishwasher, startUtc: utc(10))
          ]);
      expect(runViews(open, utc(10, 40)).single.over, isFalse);
    });

    test('a pushed start stays out of the quiet hours', () {
      final p = plan(runs: [
        PlannedRun(appliance: Appliance.washer, startUtc: utc(9)),
        PlannedRun(appliance: Appliance.dishwasher, startUtc: utc(10)),
      ]);
      // The washer was really started at 09:50: its heating pushes the
      // dishwasher to 10:30, whose run (with its timer step) would end in
      // the quiet hours.
      final dish = runViews(p, utc(9, 55), started: {'wasmachine': utc(9, 50)})
          .firstWhere((v) => v.applianceId == 'vaatwasser');
      expect(dish.over, isFalse);
      expect(
          quiet.touches(
              dish.run.startUtc,
              dish.run.endUtc.add(Appliance.dishwasher.timerStep)),
          isFalse);
    });

    test('the plan keeps its quiet hours through its copies', () {
      final p = plan();
      expect(p.withRuns(p.runs).quiet, quiet);
      expect(p.withBattery(null).quiet, quiet);
      expect(p.withoutRuns().quiet, quiet);
      expect(p.withoutAppliances({'vaatwasser'}).quiet, quiet);
    });
  });

  test('plan-4: "start in" in the last minute says "start now", never '
      '"0 uur"', () {
    const a = Appliance(
        id: 'vaatwasser',
        peakKw: 2,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.startIn);
    final i = timerInstruction(
        PlannedRun(appliance: a, startUtc: utc(10)), utc(9, 59, 20));
    expect(i.startNow, isTrue);
    // core batch (P054-0): a few minutes before the start is "start now"
    // too, never "wait a whole step".
    final later = timerInstruction(
        PlannedRun(appliance: a, startUtc: utc(10)), utc(9, 58, 50));
    expect(later.startNow, isTrue);
    expect(timerInstruction(
            PlannedRun(appliance: a, startUtc: utc(10)), utc(9, 45))
        .startNow, isTrue);
    final ahead = timerInstruction(
        PlannedRun(appliance: a, startUtc: utc(10)), utc(9, 40));
    expect(ahead.startNow, isFalse);
    expect(ahead.delay, const Duration(minutes: 30));
  });

  test('P054-0: "start in" takes the step below when that starts at most a '
      'quarter of an hour early', () {
    const a = Appliance(
        id: 'vaatwasser',
        peakKw: 2,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.startIn,
        timerStep: Duration(minutes: 60));
    Duration? delayAt(int h, int m) => timerInstruction(
            PlannedRun(appliance: a, startUtc: utc(12)), utc(h, m))
        .delay;
    // 61 min ahead: 1 hour (1 min early), not 2 hours (59 min late).
    expect(delayAt(10, 59), const Duration(hours: 1));
    // 75 min ahead: 1 hour is 15 min early, still fine.
    expect(delayAt(10, 45), const Duration(hours: 1));
    // 80 min ahead: 1 hour would be 20 min early: 2 hours, as before.
    expect(delayAt(10, 40), const Duration(hours: 2));
    // 30 min ahead with an hour step: 1 hour (30 min late), as before.
    expect(delayAt(11, 30), const Duration(hours: 1));
  });

  test('appliances-1: "ready in" with only the shortest setting left says '
      '"start now"', () {
    final now = DateTime.utc(2026, 6, 10, 8);
    const a = Appliance(
        id: 'wasmachine',
        peakKw: 2,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 24),
        timerStep: Duration(minutes: 60));
    for (final mins in [-20, 0, 5, 8, 10, 14, 15]) {
      final i = timerInstruction(
          PlannedRun(appliance: a, startUtc: now.add(Duration(minutes: mins))),
          now);
      expect(i.startNow, isTrue, reason: '$mins');
    }
    // Further ahead the timer is set as before.
    final ahead = timerInstruction(
        PlannedRun(
            appliance: a, startUtc: now.add(const Duration(minutes: 30))),
        now);
    expect(ahead.startNow, isFalse);
    expect(ahead.delay, const Duration(hours: 3));
    // core batch (P054-1): 20 min ahead the end is 132 min away: 2 hours
    // (the step below, 12 min early, not shorter than the program).
    final near = timerInstruction(
        PlannedRun(
            appliance: a, startUtc: now.add(const Duration(minutes: 20))),
        now);
    expect(near.startNow, isFalse);
    expect(near.delay, const Duration(hours: 2));
    // The 150-min dishwasher with a half-hour step, 1 min before the
    // start: "start now" (before, it rounded up to 3 hours).
    const dish = Appliance(
        id: 'vaatwasser',
        peakKw: 2,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 24),
        timerStep: Duration(minutes: 30));
    expect(
        timerInstruction(
                PlannedRun(
                    appliance: dish,
                    startUtc: now.add(const Duration(minutes: 1))),
                now)
            .startNow,
        isTrue);
  });

  test('texts-1: "Dekt ± X%" is the share "Waarom?" shows', () {
    // fixer 33 (r85): 10% more sun. The old series planned the dishwasher
    // after the window at a shown ± 30%, which the 60% rule now leaves
    // out; this one plans the dryer there at ± 60%.
    const ac = [0.00, 0.00, 0.00, 0.462, 0.77, 0.957, 1.122, 1.529, 1.067,
      1.188, 1.232, 0.847, 0.429, 0.00, 0.00, 0.00, 0.00, 0.00];
    final p = buildDayPlan(
        steps: steps(),
        acKw: ac,
        appliances: [
          Appliance.washer.copyWith(timerStep: hourStep),
          Appliance.dishwasher.copyWith(timerStep: hourStep),
          Appliance.dryer
        ],
        someoneHome: true,
        afterSun: true);
    final after = [
      for (final r in p.runs)
        if (p.afterSunPct(r.appliance.id) != null) r
    ];
    expect(after, isNotEmpty);
    for (final r in after) {
      expect(sunRunFacts(p, r.appliance.id)!.sunPct,
          closeTo(p.afterSunPct(r.appliance.id)!, 10));
    }
  });

  test('texts-2: the three kWh lines of "Waarom?" add up as written', () {
    const ac = [0.00, 0.00, 0.00, 0.66, 1.74, 2.06, 2.41, 2.80, 2.63, 3.34,
      2.58, 2.12, 0.73, 0.00, 0.00, 0.00, 0.00, 0.00];
    final p = buildDayPlan(
        steps: steps(),
        acKw: ac,
        appliances: [
          Appliance.washer.copyWith(timerStep: hourStep),
          Appliance.dishwasher.copyWith(timerStep: hourStep),
          Appliance.dryer
        ],
        someoneHome: true,
        afterSun: true);
    final f = sunRunFacts(p, 'wasmachine')!;
    double r2(double v) => (v * 100).round() / 100;
    expect(f.savedShownKwh, closeTo(r2(f.sunKwh) - r2(f.ordinaryKwh), 1e-9));
    final view =
        runViews(p, utc(6)).firstWhere((v) => v.applianceId == 'wasmachine');
    final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    final lines = [
      for (final l in sunRunWhy(
              plan: p, view: view, settings: s, nowUtc: utc(6), steps: const [])
          .lines)
        l.text
    ];
    expect(lines, contains(S.waaromTijdstip(whyKwh(f.savedShownKwh))));
    expect(whyKwh(f.savedShownKwh),
        whyKwh(r2(f.sunKwh) - r2(f.ordinaryKwh)));
  });

  test('P052-1: a run\'s money sum has its basis and source, and none '
      'below the floor', () {
    const ac = [0.00, 0.00, 0.00, 0.66, 1.74, 2.06, 2.41, 2.80, 2.63, 3.34,
      2.58, 2.12, 0.73, 0.00, 0.00, 0.00, 0.00, 0.00];
    var sums = 0, none = 0;
    for (final (scale, a) in [
      (1.0, Appliance.washer.copyWith(timerStep: hourStep)),
      (3.0, Appliance.washer.copyWith(timerStep: hourStep)),
      (3.0, Appliance.dryer.copyWith(peakKw: 6)),
    ]) {
      final p = buildDayPlan(
          steps: steps(),
          acKw: [for (final v in ac) v * scale],
          appliances: [a],
          someoneHome: true,
          afterSun: true);
      if (p.runs.isEmpty) continue;
      final view = runViews(p, utc(6)).first;
      final s = Settings(
          country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4);
      final why = sunRunWhy(
          plan: p, view: view, settings: s, nowUtc: utc(6), steps: const []);
      final f = sunRunFacts(p, view.applianceId)!;
      final g = s.savings.gap!;
      final amount = f.savedShownKwh * g.lowIn(placeNow().year)!;
      final text = why.lines.map((l) => l.text).join('\n');
      final sum = why.lines.any((l) => l.text.contains('×'));
      expect(sum, amount >= kMoneyFloor && f.savedShownKwh >= 0.005,
          reason: '$scale $amount');
      if (sum) {
        expect(text, contains(S.somSchatting(S.gapText(g),
            perKwhText(g.currency, g.low))));
        expect(why.sources, contains(S.bronSchatting));
        sums++;
      } else {
        expect(why.sources, [S.weerdata]);
        none++;
      }
    }
    // Both cases were seen.
    expect(sums, greaterThan(0));
    expect(none, greaterThan(0));
  });

  group('week-1/2: a heat-pump day without a window ranks as grey', () {
    test('week-1: the Sunday message never names a Monday without a window',
        () {
      final w = WeekOutlook(days: [
        o(0, 0.3),
        o(1, 3.0, verdict: DayVerdict.zonnig, windowed: false, wash: 0.02),
        o(2, 2.6, verdict: DayVerdict.zonnig, wash: 0.45),
        o(3, 1.2, verdict: DayVerdict.wisselend, wash: 0.2),
        o(4, 1.0, verdict: DayVerdict.wisselend, wash: 0.2),
        o(5, 1.1, verdict: DayVerdict.wisselend, wash: 0.2),
      ], floorKwh: 1.0);
      final best = w.weekBest();
      expect(best == null || best.index == 2, isTrue,
          reason: 'index ${best?.index}');
    });

    test('week-2: from a no-window day, wait for the day with a window', () {
      final w = WeekOutlook(days: [
        o(0, 3.0, verdict: DayVerdict.zonnig, windowed: false, wash: 0.02),
        o(1, 2.6, verdict: DayVerdict.zonnig, wash: 0.45),
        o(2, 0.3, wash: 0.0),
        o(3, 0.3, wash: 0.0),
      ], floorKwh: 1.0);
      final a = w.lowSunAdvice(0, DateTime.utc(2026, 12, 13, 8));
      expect(a.kind, LowSun.waitFor);
      expect(a.day?.index, 1);
    });

    test('the shown label stays the weather\'s', () {
      final d = o(1, 3.0, verdict: DayVerdict.zonnig, windowed: false);
      expect(d.verdict, DayVerdict.zonnig);
      expect(d.useVerdict, DayVerdict.weinigZon);
      expect(o(1, 3.0, verdict: DayVerdict.zonnig).useVerdict,
          DayVerdict.zonnig);
    });

    test('grabDay: no "pak vandaag" on a day without a window', () {
      final w = WeekOutlook(days: [
        o(0, 3.0, verdict: DayVerdict.zonnig, windowed: false, wash: 0.02),
        o(1, 0.3, wash: 0.0),
        o(2, 0.3, wash: 0.0),
      ], floorKwh: 1.0);
      expect(w.grabDay(0), isNull);
    });
  });

  test('home-5: the week proposal skips days away', () {
    final w = WeekOutlook(days: [
      o(0, 1.2, verdict: DayVerdict.wisselend),
      o(1, 1.3, verdict: DayVerdict.wisselend),
      o(2, 1.4, verdict: DayVerdict.wisselend),
      o(3, 4.0, verdict: DayVerdict.zonnig, away: true),
      o(4, 1.5, verdict: DayVerdict.wisselend),
    ], floorKwh: 1.0);
    // Monday 14 December 2026: index 1.
    final p = weekProposal(
        w, {'wasmachine': const Habit('wasmachine', 1, HabitSource.user)},
        done: const {},
        nowLocal: DateTime(2026, 12, 13, 8),
        nowUtc: DateTime.utc(2026, 12, 13, 7));
    final days = p.items.single.days;
    expect(days, isNotEmpty);
    expect(days.any((d) => d.away), isFalse);
  });

  group('time-1 / tariff-4: hour and minute from the town\'s own fields', () {
    String text(DateTime at, DateTime now) => timerFromText(at, now,
        nextMorning: () => 'next', from: (h, {required otherDay}) => h);

    test('phone in Amsterdam, roof in London, 29 March 2026', () {
      usePlaceZone('Europe/London');
      // 01:30 UTC is 02:30 in London; an Amsterdam phone skips 02:30.
      expect(text(DateTime.utc(2026, 3, 29, 1, 30),
              DateTime.utc(2026, 3, 29, 0, 10)),
          '02:30');
    });

    test('phone in London, roof in Amsterdam, 29 March 2026', () {
      usePlaceZone('Europe/Amsterdam');
      // 00:30 UTC is 01:30 in Amsterdam; a London phone skips 01:30.
      expect(text(DateTime.utc(2026, 3, 29, 0, 30),
              DateTime.utc(2026, 3, 28, 23, 10)),
          '01:30');
    });
  });
}
