// Opened late with an own power limit: one machine starts now, the others
// get the next start that fits. Without a limit nothing changes.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/settings.dart';

final _day = DateTime(2027, 5, 11);
DateTime _at(int h, [int m = 0]) =>
    placeDateUtc(_day.year, _day.month, _day.day, h, m);

DayPlan _plan(double? limit,
    {List<PlannedRun>? runs, double sun = 0, bool hard = true}) {
  final p = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(9),
      windowEndUtc: _at(17),
      maxSurplusKw: 3,
      runs: runs ??
          [
            PlannedRun(appliance: Appliance.washer, startUtc: _at(10)),
            PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(11)),
          ]);
  return limit == null
      ? p
      : p.withPowerRoom(
          PowerRoom((from, to) => limit - 0.4 + sun, hard: hard));
}

Map<String, RunView> _views(DayPlan p, DateTime now,
        {Map<String, DateTime?> started = const {}}) =>
    {for (final v in runViews(p, now, started: started)) v.applianceId: v};

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  final w = Appliance.washer.id, d = Appliance.dishwasher.id;

  test('without a limit: both now', () {
    final v = _views(_plan(null), _at(12, 10));
    expect(v[w]!.instr.startNow && v[d]!.instr.startNow, isTrue);
  });

  // The line under the plan says "one after another", so the plan does too,
  // also when the sun or a wide limit would carry both.
  test('room for both: one by one, together only when it must', () {
    for (final p in [
      _plan(9),
      _plan(3, sun: 3),
      _plan(3, sun: 3, hard: false)
    ]) {
      final v = _views(p, _at(12, 10));
      expect(v[w]!.instr.startNow, isTrue);
      expect(v[d]!.instr.startNow, isFalse);
      expect(v[d]!.over, isFalse);
      var both = 0;
      for (var m = 0; m < 7 * 60; m += 10) {
        final now = _at(10).add(Duration(minutes: m));
        final v = _views(p, now), plain = _views(_plan(null), now);
        expect(v.values.where((x) => x.over).length,
            plain.values.where((x) => x.over).length,
            reason: '$now');
        if (v.values.where((x) => !x.over && x.instr.startNow).length > 1) {
          both++;
        }
      }
      expect(both, greaterThan(0), reason: 'nothing alone left, room for two');
    }
  });

  test('with a limit one machine now, the other when its heating is over', () {
    final now = _at(12, 10);
    final v = _views(_plan(3), now);
    expect(v[w]!.instr.startNow, isTrue);
    expect(v[d]!.instr.startNow, isFalse);
    expect(v[d]!.over, isFalse);
    final from = v[d]!.run.startUtc;
    expect(from.isBefore(now.add(Appliance.washer.peakDuration)), isFalse);
    expect(from.isAfter(now.add(const Duration(hours: 2))), isFalse);
  });

  // A start within a quarter of an hour is shown as "start now" too.
  test('never two at once, whatever the minute the app is opened', () {
    for (final hard in [true, false]) {
      for (var m = 0; m <= 3 * 60; m += 5) {
        final now = _at(11).add(Duration(minutes: m));
        final v = _views(_plan(2.4, hard: hard), now);
        final a = v[w]!, b = v[d]!;
        expect(a.instr.startNow && b.instr.startNow, isFalse,
            reason: '$now');
        final first = a.shownStartUtc.isBefore(b.shownStartUtc) ? a : b;
        final last = identical(first, a) ? b : a;
        expect(
            last.shownStartUtc.isBefore(first.shownStartUtc
                .add(first.run.appliance.peakDuration)),
            isFalse,
            reason: '$now');
      }
    }
  });

  test('a coming run also waits for the late one', () {
    final v = _views(_plan(3), _at(10, 55));
    expect(v[w]!.instr.startNow, isTrue);
    expect(v[d]!.run.startUtc.isAfter(_at(11)), isTrue);
  });

  test('marked started: the next one is now again', () {
    final v = _views(_plan(3), _at(12, 10), started: {w: _at(10)});
    expect(v[d]!.instr.startNow, isTrue);
  });

  test('the one that cannot wait goes first', () {
    // The long run must start by about 14:00, the short one can wait.
    final long = Appliance.dishwasher
        .copyWith(programDuration: const Duration(minutes: 200));
    final v = _views(
        _plan(3, runs: [
          PlannedRun(appliance: Appliance.washer, startUtc: _at(10)),
          PlannedRun(appliance: long, startUtc: _at(11)),
        ]),
        _at(13, 50));
    expect(v[d]!.instr.startNow, isTrue);
    expect(v[w]!.instr.startNow, isFalse);
    expect(v[w]!.over, isFalse);
  });

  test('without a limit two late ones wait only when that saves real sun', () {
    DayPlan plan(double kw, double sunKw) {
      final a = Appliance(
          id: 'eigen_1',
          programDuration: const Duration(minutes: 90),
          peakDuration: const Duration(minutes: 90),
          peakKw: kw);
      final b = Appliance(
          id: 'eigen_2',
          programDuration: const Duration(minutes: 90),
          peakDuration: const Duration(minutes: 90),
          peakKw: kw);
      final steps = [
        for (var h = 9; h < 17; h++)
          WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: 500,
              dni: 0,
              dhi: 0,
              temperatureC: 15,
              windMs: 2)
      ];
      return DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _at(9),
          windowEndUtc: _at(17),
          maxSurplusKw: 3,
          gain: SunGain(SunPower(steps, [for (final _ in steps) sunKw], 0),
              _day, [a, b]),
          runs: [
            PlannedRun(appliance: a, startUtc: _at(10)),
            PlannedRun(appliance: b, startUtc: _at(12)),
          ]);
    }

    int now(DayPlan p, DateTime t) =>
        _views(p, t).values.where((v) => v.instr.startNow).length;
    expect(now(plan(2, 5), _at(12, 40)), 2, reason: 'sun for both');
    expect(now(plan(2, 2.2), _at(12, 40)), 1);
    expect(now(plan(2, 2.2), _at(12, 10)), 2, reason: 'only just late');
  });

  test('no room for both any more: one now, never two', () {
    for (var m = 0; m < 7 * 60; m += 10) {
      final now = _at(10).add(Duration(minutes: m));
      final v = _views(_plan(3), now);
      expect(v.values.where((x) => !x.over && x.instr.startNow).length,
          lessThanOrEqualTo(1),
          reason: '$now');
    }
  });

  test('a capacity tariff: one by one, but no run is lost for it', () {
    var both = 0;
    for (var m = 0; m < 7 * 60; m += 10) {
      final now = _at(10).add(Duration(minutes: m));
      final v = _views(_plan(2.4, hard: false), now);
      final plain = _views(_plan(null), now);
      expect(v.values.where((x) => x.over).length,
          plain.values.where((x) => x.over).length,
          reason: '$now');
      if (v.values.where((x) => !x.over && x.instr.startNow).length > 1) both++;
    }
    expect(both, lessThan(20), reason: 'only when nothing later fits');
    final v = _views(_plan(2.4, hard: false), _at(12, 10));
    expect(v[w]!.instr.startNow, isTrue);
    expect(v[d]!.instr.startNow, isFalse);
  });

  test('the dryer still follows the wash', () {
    final runs = [
      PlannedRun(appliance: Appliance.washer, startUtc: _at(9)),
      PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(10)),
      PlannedRun(appliance: Appliance.dryer, startUtc: _at(11, 30)),
    ];
    for (var m = 0; m < 8 * 60; m += 10) {
      final now = _at(9).add(Duration(minutes: m));
      final v = _views(_plan(3, runs: runs), now);
      final wash = v[w]!, dry = v[Appliance.dryer.id]!;
      if (wash.over || dry.over) continue;
      expect(dry.shownStartUtc.isBefore(wash.readyUtc), isFalse,
          reason: '$now ${dry.shownStartUtc} ${wash.readyUtc}');
    }
  });

  test('from the settings: the plan knows the limit, the text says it', () {
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        panels: 6,
        wpPerPanel: 420,
        applianceIds: {w, d},
        someoneHome: true);
    final byDay = {
      _day: [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: h > 5 && h < 21 ? 850.0 - (h - 13).abs() * 100 : 0,
              dni: h > 6 && h < 20 ? 700 : 0,
              dhi: h > 5 && h < 21 ? 80 : 0,
              temperatureC: 15,
              windMs: 2)
      ]
    };
    withClock(Clock.fixed(_at(7)), () {
      final free = planDay(s, byDay, _day).plan;
      expect(free.powerRoom, isNull);
      s.powerLimitKw = 2.5;
      final p = planDay(s, byDay, _day).plan;
      expect(p.powerRoom, isNotNull);
      expect(p.runs.length, 2);
      expect(p.powerRoom!.hard, isTrue);
      // Little sun beside a small limit: two heaters never fit in the dark.
      expect(p.powerRoom!.kwAt(_at(3), _at(4)), closeTo(2.1, 1e-9));
      s
        ..powerLimitKw = null
        ..country = Country.be
        ..placeRegion = Region.flanders;
      expect(planDay(s, byDay, _day).plan.powerRoom?.hard, isFalse);
    });
  });
}
