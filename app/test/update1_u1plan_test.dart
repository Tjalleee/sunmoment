// u1plan (first-update repair round, 20 Nov 2026): the sun planner, the
// away period, the appliances. Items C11, C12, C13, C14 (= S3), C18, C38,
// C51 of internal notes, the away choices'
// inclusive last day and the own-appliance examples. All times are UTC
// instants and the roof's clock is UTC, so it runs the same in any time
// zone of the test machine.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

/// Hourly steps 04-22 with [kw] of production from [from] to [to].
({List<WeatherStep> steps, List<double> ac}) sunDay(int from, int to,
    {double kw = 4.0}) {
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
    ac: [for (var h = 4; h < 22; h++) h >= from && h < to ? kw : 0.0],
  );
}

const hourStep = Duration(hours: 1);
final washer = Appliance.washer.copyWith(timerStep: hourStep);
final dishwasher = Appliance.dishwasher.copyWith(timerStep: hourStep);
const own = Appliance(
  id: 'eigen_1',
  peakKw: 1.0,
  programDuration: Duration(minutes: 120),
  peakDuration: Duration(minutes: 120),
  timerKind: TimerKind.startIn,
  timerStep: Duration(hours: 1),
);

Set<String> planned(DayPlan p) => {for (final r in p.runs) r.appliance.id};

void main() {
  setUpAll(() => usePlaceZone('UTC'));
  setUp(() => useLanguage(AppLanguage.nl));
  tearDownAll(() => usePlaceZone(null));

  group('C11 zonwekker: what does not fit before the homecoming', () {
    DayPlan plan(List<Appliance> apps) {
      final d = sunDay(10, 18);
      return buildDayPlan(
        steps: d.steps,
        acKw: d.ac,
        appliances: apps,
        someoneHome: false,
        anchorEndUtc: utc(13),
        afterSun: true,
      );
    }

    test('the dishwasher no longer makes way for an own appliance', () {
      final p = plan([dishwasher, own]);
      // Before: only eigen_1 11:00-13:00, the dishwasher noRoom.
      expect(planned(p), contains(dishwasher.id));
      expect(p.skipped.containsKey(dishwasher.id), isFalse);
    });

    test('dropped appliances are placed from the homecoming', () {
      final p = plan([washer, dishwasher, own]);
      // Before: only the washer; dishwasher and eigen_1 noRoom with five
      // sunny hours left after 13:00.
      expect(planned(p), {washer.id, dishwasher.id, own.id});
      for (final r in p.runs) {
        expect(r.startUtc.isBefore(utc(18)), isTrue, reason: r.appliance.id);
      }
      // Never two heating at once: sorted, each after the one before.
      for (var i = 1; i < p.runs.length; i++) {
        expect(p.runs[i].startUtc.isAfter(p.runs[i - 1].startUtc), isTrue);
      }
    });
  });

  test('C12 a heavy dryer goes after the dishwasher, not before it', () {
    final d = sunDay(10, 14);
    final dryer = Appliance.dryer.copyWith(
        peakKw: 3.5 * 60 / 90,
        programDuration: const Duration(minutes: 90),
        peakDuration: const Duration(minutes: 90));
    final p = buildDayPlan(
      steps: d.steps,
      acKw: d.ac,
      appliances: [washer, dishwasher, dryer],
      someoneHome: true,
    );
    // Before: washer 10:00, dryer 13:00, dishwasher noRoom.
    expect(planned(p), containsAll([washer.id, dishwasher.id]));
    final wash = p.runs.firstWhere((r) => r.appliance.id == washer.id);
    final dry = p.runs.where((r) => r.appliance.id == dryer.id);
    if (dry.isNotEmpty) {
      expect(dry.first.startUtc.isBefore(wash.startUtc), isFalse);
    }
  });

  test('C13 with a heat pump: no sun runs without a surplus', () {
    final d = sunDay(10, 15, kw: 2.6);
    final p = buildDayPlan(
      steps: d.steps,
      acKw: d.ac,
      appliances: [washer, dishwasher],
      someoneHome: true,
      capacityKw: 4.0,
      heatingKw: 2.2,
    );
    // Before: window 10-15 with washer and dishwasher, maxSurplus 0.
    expect(p.runs, isEmpty);
    expect(p.windowStartUtc, isNull);
    // A heat pump that leaves room still gets its window.
    final big = sunDay(10, 15, kw: 4.0);
    final q = buildDayPlan(
      steps: big.steps,
      acKw: big.ac,
      appliances: [washer],
      someoneHome: true,
      capacityKw: 4.0,
      heatingKw: 1.0,
    );
    expect(planned(q), contains(washer.id));
  });

  test('C14 (= S3) the copy without the timer reach keeps the own kWh', () {
    final a = Appliance.washer
        .copyWith(runKwh: 1.6, maxTimerAhead: const Duration(hours: 6));
    final c = a.copyWith(noTimerReach: true);
    expect(c.runKwh, 1.6);
    expect(c.maxTimerAhead, isNull);
    expect(c.timerKind, a.timerKind);
    expect(c.timerStep, a.timerStep);
    expect(c.id, a.id);
  });

  group('C18 the away period', () {
    test('no runs into a next day that is away', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
      final fri = DateTime(2026, 11, 20);
      expect(s.planIntoNextDay(fri), isTrue);
      s
        ..awayFrom = '2026-11-21'
        ..awayUntil = '2026-11-29';
      expect(s.planIntoNextDay(fri), isFalse);
      expect(s.planIntoNextDay(DateTime(2026, 11, 29)), isTrue);
    });

    test('off-grid: an away day counts no runs', () {
      final day = DateTime(2026, 6, 10);
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
            startUtc: placeToUtc(DateTime(2026, 6, 10, h)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2,
          ),
      ];
      final ac = [for (var h = 0; h < 24; h++) h >= 10 && h < 16 ? 1.0 : 0.0];
      final p = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 6, 10, 10)),
        windowEndUtc: placeToUtc(DateTime(2026, 6, 10, 16)),
        maxSurplusKw: 1,
        runs: [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: placeToUtc(DateTime(2026, 6, 10, 10))),
        ],
      );
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2.4)
          .withLevel(80, placeToUtc(DateTime(2026, 6, 10, 0, 1)));
      ({List<DayPlan> plans, OffGridOutlook outlook}) run(bool away) =>
          planOffGrid(og, [BudgetInput(day, steps, ac, away: away)], [p],
              nowUtc: placeToUtc(DateTime(2026, 6, 10, 0, 5)),
              kwhOf: (_) => 0.65);
      expect(run(false).plans.first.runs, hasLength(1));
      expect(run(false).outlook.days.first.loadKwh, greaterThan(0));
      final away = run(true);
      expect(away.plans.first.runs, isEmpty);
      expect(away.outlook.days.first.loadKwh, 0);
      // The weather stays.
      expect(away.plans.first.verdict, DayVerdict.zonnig);
      expect(away.plans.first.windowStartUtc, p.windowStartUtc);
    });
  });

  group('C38 the dryer label kWh on a short programme', () {
    late bool was;
    setUp(() => was = dryerLabelKwhEnabled);
    tearDown(() => dryerLabelKwhEnabled = was);

    test('never more than a real element', () {
      dryerLabelKwhEnabled = true;
      // Before: 3.0 kWh in 30 minutes = 6 kW.
      expect(condenserDryerKwh(30), closeTo(1.25, 1e-9));
      expect(condenserDryerKwh(150), kCondenserDryerLabelKwh);
      for (final m in [30, 45, 60, 75, 90, 150]) {
        final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
          ..applianceIds = {'wasdroger'}
          ..dryerProgramMinutes = m;
        final dryer =
            s.toAppliances().firstWhere((a) => a.id == Appliance.dryer.id);
        expect(dryer.peakKw, lessThanOrEqualTo(kDryerMaxElementKw + 1e-9),
            reason: '$m');
      }
    });
  });

  group('C51 timers', () {
    test('a "ready in" reach shorter than the programme: no timer', () {
      const a = Appliance(
        id: 'vaatwasser',
        peakKw: 2.0,
        programDuration: Duration(minutes: 210),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 3),
        timerStep: Duration(hours: 1),
      );
      final run = PlannedRun(appliance: a, startUtc: utc(12, 30));
      final i = timerInstruction(run, utc(8));
      // Before: readyIn, beyondTimerRange at every moment ("vanaf 12:30").
      expect(i.kind, TimerKind.none);
      expect(i.beyondTimerRange, isFalse);
      expect(i.atUtc, utc(12, 30));
      // A reach that fits stays a timer.
      final ok = PlannedRun(
          appliance: a.copyWith(maxTimerAhead: const Duration(hours: 12)),
          startUtc: utc(12, 30));
      expect(timerInstruction(ok, utc(8)).kind, TimerKind.readyIn);
    });

    test('the dishwasher step chip counts without a washer', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..applianceIds = {'vaatwasser'}
        ..dishwasherTimerStepMinutes = 30;
      expect(s.dishwasherTimerKind, isNull);
      // Before: 60 (the absent washer's step).
      expect(s.dishwasherTimerStep, 30);
      final dw =
          s.toAppliances().firstWhere((a) => a.id == Appliance.dishwasher.id);
      expect(dw.timerStep, const Duration(minutes: 30));
      // With a washer, "the same" still follows the washer.
      s.applianceIds = {'wasmachine', 'vaatwasser'};
      expect(s.dishwasherTimerStep, s.washerTimerStepMinutes);
    });
  });

  group('away choices: the last day counts', () {
    test('3 days, a week, two weeks are 3, 7 and 14 days', () {
      final fri = DateTime(2026, 11, 20);
      // Before: today + 3/7/14 (4, 8 and 15 days, the end inclusive).
      expect(Settings.pauseLastDay(fri, 3), DateTime(2026, 11, 22));
      expect(Settings.pauseLastDay(fri, 7), DateTime(2026, 11, 26));
      expect(Settings.pauseLastDay(fri, 14), DateTime(2026, 12, 3));
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..awayFrom = isoDay(fri)
        ..awayUntil = isoDay(Settings.pauseLastDay(fri, 7));
      var n = 0;
      for (var i = 0; i < 20; i++) {
        if (s.awayOn(DateTime(2026, 11, 20 + i))) n++;
      }
      expect(n, 7);
    });

    test('English and German name the last day as included', () {
      // update 4 (u4texts, a50 #39): British "inclusive", not "through".
      expect(Strings.of(AppLanguage.en).wegVanTot('Fri 20 Nov', 'Thu 26 Nov'),
          contains('inclusive'));
      expect(Strings.of(AppLanguage.en).wegKort('26 Nov'),
          isNot(contains('until')));
      expect(Strings.of(AppLanguage.en).pauzeTot('26 Nov'),
          isNot(contains('until')));
      expect(Strings.of(AppLanguage.de).wegVanTot('Fr 20. Nov', 'Do 26. Nov'),
          contains('einschließlich'));
      expect(Strings.of(AppLanguage.de).pauzeKort('26. Nov'),
          contains('einschließlich'));
    });
  });

  test('own-appliance examples inherit nothing from the one before', () {
    final ex = customApplianceExamples('eigen_3');
    expect(ex.every((e) => e.$2.id == 'eigen_3'), isTrue);
    final pool = ex.firstWhere((e) => e.$1 == S.voorbeeldZwembadpomp).$2;
    expect(pool.timerKind, TimerKind.startIn);
    // The dehumidifier after the pool pump: no timer of its own. (Fixer
    // 15: the bread maker, used here before, is no example any more.)
    final damp = ex.firstWhere((e) => e.$1 == S.voorbeeldOntvochtiger).$2;
    expect(damp.timerKind, TimerKind.none);
    expect(damp.maxAheadHours, const CustomAppliance(id: 'x', name: 'x')
        .maxAheadHours);
    // Their texts are gone from Strings too (review 14 #15: no unused
    // text), so the check is on the Dutch names.
    expect(ex.any((e) => e.$1 == 'Broodmachine'), isFalse);
    expect(ex.any((e) => e.$1 == 'Airco'), isFalse);
  });
}
