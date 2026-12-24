// Off-grid mode, the battery's reckoning (lib/core/off_grid.dart): carry
// the battery from day to day, keep it between empty and full, flag tight
// days and days with sun over, and plan runs only when they fit.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

const zone = 'Europe/Oslo';

/// Day [i] after 10 June 2026 (local midnight).
DateTime day(int i) => DateTime(2026, 6, 10 + i);

/// A day whose panels give [kwh] spread over 10:00-16:00 (6 hours).
BudgetInput sunDay(int i, double kwh) {
  final d = day(i);
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kwh / 6 : 0);
  }
  return BudgetInput(d, steps, ac);
}

/// 1 June 2026 00:05 on the cabin's clock: before any sun of day 0.
DateTime at(int i, int hour, [int minute = 0]) =>
    placeToUtc(DateTime(2026, 6, 10 + i, hour, minute));

double kwhOf(Appliance a) => switch (a.id) {
      'wasmachine' => 0.65,
      'vaatwasser' => 0.9,
      'wasdroger' => 2.0,
      _ => a.peakKw * a.programDuration.inMinutes / 60,
    };

PlannedRun run(Appliance a, int i, int hour) =>
    PlannedRun(appliance: a, startUtc: at(i, hour));

DayPlan planOf(List<PlannedRun> runs) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: runs.isEmpty ? null : runs.first.startUtc,
      windowEndUtc: runs.isEmpty
          ? null
          : runs.first.startUtc.add(const Duration(hours: 5)),
      maxSurplusKw: 2,
      runs: runs,
    );

void main() {
  setUp(() => usePlaceZone(zone));

  group('setup', () {
    test('usable share and battery percent', () {
      const og = OffGrid(batteryKwh: 10);
      expect(og.usablePct, 80);
      expect(og.usableKwh, 8);
      expect(og.pctOf(8), 100);
      expect(og.pctOf(0), 20);
      expect(og.usableAt(60), closeTo(4, 1e-9));
      expect(og.usableAt(10), 0);
      const lead = OffGrid(batteryKwh: 10, chem: BatteryChem.leadAcid);
      expect(lead.usablePct, 50);
      expect(lead.usableKwh, 5);
    });

    test('JSON round trip, clamps and old or broken values', () {
      final og = OffGrid(
          batteryKwh: 7.5,
          chem: BatteryChem.leadAcid,
          usablePct: 45,
          baseKwhPerDay: 1.8,
          inverterW: 1600,
          warnEvening: false)
          .withLevel(64, DateTime.utc(2026, 6, 10, 18));
      final back = OffGrid.fromJson(og.toJson())!;
      expect(back.batteryKwh, 7.5);
      expect(back.chem, BatteryChem.leadAcid);
      expect(back.usablePct, 45);
      expect(back.baseKwhPerDay, 1.8);
      expect(back.inverterW, 1600);
      expect(back.warnEvening, isFalse);
      expect(back.levelPct, 64);
      expect(back.levelAtUtc, DateTime.utc(2026, 6, 10, 18));

      expect(OffGrid.fromJson(null), isNull);
      expect(OffGrid.fromJson('x'), isNull);
      final odd = OffGrid.fromJson({
        'batteryKwh': -3,
        'chem': 'nickel',
        'usablePct': 150,
        'baseKwhPerDay': 'a',
        'levelPct': 50, // no time: no level
        'inverterW': 5,
      })!;
      expect(odd.batteryKwh, OffGrid.minBatteryKwh);
      expect(odd.chem, BatteryChem.lithium);
      expect(odd.usablePct, 100);
      expect(odd.baseKwhPerDay, OffGrid.defaultBaseKwh);
      expect(odd.levelPct, isNull);
      expect(odd.inverterW, OffGrid.minInverterW);
      // An empty map: all defaults.
      final empty = OffGrid.fromJson({})!;
      expect(empty.batteryKwh, OffGrid.defaultBatteryKwh);
      expect(empty.usablePct, 80);
      expect(empty.warnEvening, isTrue);
    });
  });

  group('the reckoning', () {
    test('carries the battery over from day to day', () {
      // 10 kWh, 8 usable; read at 50% (3 kWh usable) at midnight.
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2)
          .withLevel(50, at(0, 0));
      final o = offGridOutlook(og, [sunDay(0, 4), sunDay(1, 3)],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(o.estimated, isFalse);
      expect(o.days[0].startKwh, closeTo(3, 1e-9));
      // +4 sun −2 use. R6-B (review 6, §1.13): the 18 hours without sun
      // (1.5 kWh) come out of the battery with the round trip; the 6 sunny
      // hours' use (0.5 kWh) comes straight from the sun.
      const rt = 0.89;
      expect(o.days[0].endKwh, closeTo(3 + 3.5 - 1.5 / rt, 1e-6));
      expect(o.days[1].startKwh, closeTo(o.days[0].endKwh, 1e-9));
      expect(o.days[1].endKwh,
          closeTo(o.days[0].endKwh + 2.5 - 1.5 / rt, 1e-6));
      expect(o.days[0].netKwh, closeTo(2, 1e-6));
    });

    test('never above full: the rest of the sun is lost', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 1)
          .withLevel(90, at(0, 0)); // 7 of 8 usable
      final o = offGridOutlook(og, [sunDay(0, 9)],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(o.days[0].endKwh, lessThanOrEqualTo(8));
      expect(o.days[0].spillKwh, greaterThan(5));
      expect(o.days[0].tight, isFalse);
      expect(o.days[0].surplus, isTrue);
      // What is lost anyway may be used.
      expect(o.days[0].spareKwh, greaterThanOrEqualTo(5));
    });

    test('never below empty: what is missing is a shortage', () {
      final og = const OffGrid(batteryKwh: 5, baseKwhPerDay: 3)
          .withLevel(40, at(0, 0)); // 1 kWh usable
      final o = offGridOutlook(og, [sunDay(0, 0.5), sunDay(1, 0.5)],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(o.days[0].endKwh, 0);
      expect(o.days[0].empty, isTrue);
      expect(o.days[0].tight, isTrue);
      expect(o.days[1].shortKwh, greaterThan(2));
      expect(o.days[0].spareKwh, 0);
    });

    test('a grey stretch ahead: the first tight day, nothing over today',
        () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2.5)
          .withLevel(70, at(0, 0)); // 5 usable; ends 5, 3, 1 (< 1.6)
      final o = offGridOutlook(
          og,
          [sunDay(0, 2.5), sunDay(1, 0.5), sunDay(2, 0.5), sunDay(3, 6)],
          nowUtc: at(0, 0, 5),
          kwhOf: kwhOf);
      expect(o.days[0].tight, isFalse);
      expect(o.firstTightAhead, 2);
      // Every kWh used today makes day 2 tighter still.
      expect(o.days[0].spareKwh, 0);
      expect(o.days[0].surplus, isFalse);
    });

    test('no (recent) level: half the usable part from midnight, estimated',
        () {
      final og = const OffGrid(batteryKwh: 10)
          .withLevel(90, at(-2, 12)); // 60 hours old
      final o = offGridOutlook(og, [sunDay(0, 0)],
          nowUtc: at(0, 12), kwhOf: kwhOf);
      expect(o.estimated, isTrue);
      expect(o.days[0].startKwh, closeTo(4, 1e-9));
    });

    test('a level from last night counts its hours without sun', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2.4)
          .withLevel(80, at(-1, 22)); // 6 usable, 2 h before midnight
      final o = offGridOutlook(og, [sunDay(0, 0)],
          nowUtc: at(0, 1), kwhOf: kwhOf);
      expect(o.estimated, isFalse);
      // R6-B (§1.13): out of the battery, with the round trip.
      expect(o.days[0].startKwh, closeTo(6 - 0.2 / 0.89, 1e-6));
    });

    test('a level read today: from that moment, and the level now', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2.4)
          .withLevel(60, at(0, 12)); // 4 usable at noon
      final o = offGridOutlook(og, [sunDay(0, 6)],
          nowUtc: at(0, 14), kwhOf: kwhOf);
      // Noon to 14:00: +2 sun, −0.2 use.
      expect(o.nowKwh, closeTo(4 + 2 - 0.2, 1e-6));
      // Noon to midnight: +4 sun (12-16), −1.2 use; R6-B (§1.13): the 8
      // hours after the sun (0.8 kWh) with the round trip.
      expect(o.days[0].endKwh, closeTo(4 + 4 - 0.4 - 0.8 / 0.89, 1e-6));
    });
  });

  group('planning', () {
    final washer = Appliance.washer;
    final dryer = Appliance.dryer;
    const kettle = Appliance(
        id: 'eigen_1',
        peakKw: 2.5,
        programDuration: Duration(minutes: 30),
        peakDuration: Duration(minutes: 30));

    test('a sunny day with a full battery keeps all runs', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 1)
          .withLevel(95, at(0, 0));
      final r = planOffGrid(
          og,
          [sunDay(0, 10), sunDay(1, 10)],
          [planOf([run(washer, 0, 10), run(dryer, 0, 11)]), planOf([])],
          nowUtc: at(0, 0, 5),
          kwhOf: kwhOf);
      expect(r.plans[0].runs.map((x) => x.appliance.id),
          ['wasmachine', 'wasdroger']);
      expect(r.plans[0].skipped, isEmpty);
      expect(r.outlook.days[0].loadKwh, closeTo(2.65, 1e-6));
    });

    test('a tight battery keeps only what fits', () {
      // 10 kWh, 8 usable, 4 now; 3 kWh of sun, 2 use; a grey day after.
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2)
          .withLevel(60, at(0, 0));
      final r = planOffGrid(
          og,
          [sunDay(0, 3), sunDay(1, 0)],
          [planOf([run(washer, 0, 10), run(dryer, 0, 11)]), planOf([])],
          nowUtc: at(0, 0, 5),
          kwhOf: kwhOf);
      final plan = r.plans[0];
      // End without runs: 5; the reserve 1.6; tomorrow ends at 3. The
      // washer (0.65) fits, the dryer (2.0) would take tomorrow to 0.35.
      expect(plan.runs.map((x) => x.appliance.id), ['wasmachine']);
      expect(plan.skipped['wasdroger'], SkipReason.battery);
      expect(plan.overBattery, ['wasdroger']);
      expect(plan.noRoomInSun, isEmpty);
      expect(r.outlook.days[1].endKwh,
          greaterThanOrEqualTo(og.reserveKwh - 1e-6));
    });

    test('nothing that takes a tight day lower', () {
      final og = const OffGrid(batteryKwh: 5, baseKwhPerDay: 3)
          .withLevel(40, at(0, 0));
      final r = planOffGrid(og, [sunDay(0, 1)],
          [planOf([run(washer, 0, 10)])],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(r.plans[0].runs, isEmpty);
      expect(r.plans[0].skipped['wasmachine'], SkipReason.battery);
    });

    test('the inverter limit: too heavy alone, or together', () {
      final og = const OffGrid(batteryKwh: 20, baseKwhPerDay: 1.2,
              inverterW: 2200)
          .withLevel(100, at(0, 0));
      // The kettle (2.5 kW) never fits a 2.2 kW inverter.
      final r = planOffGrid(og, [sunDay(0, 12)],
          [planOf([run(washer, 0, 10), run(kettle, 0, 12)])],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(r.plans[0].runs.map((x) => x.appliance.id), ['wasmachine']);
      expect(r.plans[0].skipped['eigen_1'], SkipReason.inverter);
      expect(r.plans[0].tooHeavy, ['eigen_1']);

      // Washer (2 kW) and dryer (0.8 kW) heating at once: 2.85 kW > 2.2.
      final both = planOffGrid(og, [sunDay(0, 12)],
          [planOf([run(washer, 0, 10), run(dryer, 0, 10)])],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(both.plans[0].runs.map((x) => x.appliance.id), ['wasmachine']);
      expect(both.plans[0].skipped['wasdroger'], SkipReason.inverter);
      // An hour apart they both fit.
      final apart = planOffGrid(og, [sunDay(0, 12)],
          [planOf([run(washer, 0, 10), run(dryer, 0, 11)])],
          nowUtc: at(0, 0, 5), kwhOf: kwhOf);
      expect(apart.plans[0].runs, hasLength(2));
    });

    test('a later day sees the runs of the days before', () {
      final og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2)
          .withLevel(60, at(0, 0));
      final r = planOffGrid(
          og,
          [sunDay(0, 3), sunDay(1, 3)],
          [planOf([run(washer, 0, 10)]), planOf([run(washer, 1, 10)])],
          nowUtc: at(0, 0, 5),
          kwhOf: kwhOf);
      expect(r.outlook.days[1].startKwh,
          closeTo(r.outlook.days[0].endKwh, 1e-9));
      expect(r.outlook.days[0].loadKwh, closeTo(0.65, 1e-9));
    });
  });

  // Review-N1726 (review repo, 18 Dec 2026).
  test('N1726: a level read exactly 36 h ago still counts; one second more is an estimate', () {
    final now = at(0, 12);
    const base = OffGrid(batteryKwh: 10);
    final on = offGridOutlook(
        base.withLevel(90, now.subtract(const Duration(hours: 36))),
        [sunDay(0, 0)], nowUtc: now, kwhOf: kwhOf);
    final past = offGridOutlook(
        base.withLevel(90, now.subtract(const Duration(hours: 36, seconds: 1))),
        [sunDay(0, 0)], nowUtc: now, kwhOf: kwhOf);
    expect(on.estimated, isFalse);
    expect(past.estimated, isTrue);
    expect(past.days[0].startKwh, closeTo(4, 1e-9)); // half the usable 8 kWh
  });

  // Review-N1927, Review-N1916, Review-N1917, Review-N1918, Review-N1914, Review-N1915 (review repo, 18 Dec 2026).
// Append to test/off_grid_model_test.dart (uses its helpers at(), sunDay(),
// run(), planOf(), kwhOf and the Europe/Oslo setUp).
  test('Review-N1927: a reading counts up to exactly 36 h old and up to 5 min '
      'ahead', () {
    final now = at(0, 12);
    OffGridOutlook o(DateTime when) => offGridOutlook(
        const OffGrid(batteryKwh: 10).withLevel(90, when), [sunDay(0, 0)],
        nowUtc: now, kwhOf: kwhOf);
    expect(o(now.subtract(OffGrid.levelValidFor)).estimated, isFalse);
    expect(
        o(now.subtract(OffGrid.levelValidFor + const Duration(minutes: 1)))
            .estimated,
        isTrue);
    expect(o(now.add(OffGrid.levelClockSlack)).estimated, isFalse);
    expect(
        o(now.add(OffGrid.levelClockSlack + const Duration(minutes: 1)))
            .estimated,
        isTrue);
  });

  test('Review-N1916..N1918: the inverter limit is inclusive', () {
    List<String> kept(int w) => planOffGrid(
            OffGrid(batteryKwh: 20, baseKwhPerDay: 0, inverterW: w)
                .withLevel(100, at(0, 0)),
            [sunDay(0, 12)],
            [planOf([run(Appliance.washer, 0, 10)])],
            nowUtc: at(0, 0, 5),
            kwhOf: kwhOf)
        .plans[0]
        .runs
        .map((x) => x.appliance.id)
        .toList();
    expect(kept(2000), ['wasmachine']); // 2.0 kW peak on 2000 W: fits
    expect(kept(1999), isEmpty);
  });

  test('Review-N1914/N1915: broken panel figures count as no sun', () {
    final d = sunDay(0, 6); // 1 kWh per hour 10:00-16:00
    final ac = [...d.acKw];
    ac[11] = double.nan;
    ac[12] = double.infinity;
    ac[13] = -3;
    final o = offGridOutlook(
        const OffGrid(batteryKwh: 10).withLevel(50, at(0, 0)),
        [BudgetInput(d.day, d.steps, ac)],
        nowUtc: at(0, 0, 5),
        kwhOf: kwhOf);
    final day = o.days.single;
    expect(day.pvKwh, closeTo(3, 1e-9));
    for (final v in [day.startKwh, day.endKwh, day.minKwh, day.spareKwh]) {
      expect(v.isFinite, isTrue);
    }
    expect(day.endKwh, inInclusiveRange(0.0, 8.0));
  });
}
