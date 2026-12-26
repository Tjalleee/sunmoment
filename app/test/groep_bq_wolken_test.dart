// The sun's share of a run counts passing clouds (SunPower.clouds): an hour
// of sun and clouds in turn does not cover a machine the way its mean does.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';

const lat = 52.1, lon = 5.2;
const hour = Duration(hours: 1);
final day = DateTime(2026, 5, 20);

/// The day in hours with [part] of a clear sky's direct light.
List<WeatherStep> sky(double part) => [
      for (var h = 0; h < 24; h++)
        () {
          final s = placeDateUtc(2026, 5, 20, h);
          final cz = cos(solarPosition(s.add(hour ~/ 2), lat, lon).zenithDeg *
              pi /
              180);
          final up = cz > 0.02;
          final dni = up ? part * clearBeamNormal(cz) : 0.0;
          final dhi = up ? 100 + 150 * (1 - part) * cz : 0.0;
          return WeatherStep(
              startUtc: s,
              duration: hour,
              ghi: up ? dni * cz + dhi : 0,
              dni: dni,
              dhi: dhi,
              temperatureC: 15,
              windMs: 3);
        }()
    ];

Settings home() => Settings(
    placeName: 'X', lat: lat, lon: lon, placeTz: 'Europe/Amsterdam')
  ..panels = 8
  ..wpPerPanel = 430
  ..applianceIds = {Appliance.washer.id, Appliance.dishwasher.id};

/// The sun's share of the washing at [at] (null: its planned start), as
/// the app shows it, and that start.
(double, DateTime) shown(Settings s, double part, [DateTime? at]) {
  final p = planDay(s, {day: sky(part)}, day).plan;
  final r = p.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
  final t = at ?? r.startUtc;
  return (countedSunShare(p.gain!, r.appliance, t, const []), t);
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => debugNoClouds = false);

  test('the spread keeps the kWh of the hour', () {
    for (var c = 0.0; c <= 1.0; c += 0.05) {
      final s = skySpread(c);
      expect(s.reduce((a, b) => a + b) / s.length, closeTo(1, 0.01));
    }
  });

  test('clearness: 0 grey, 1 clear, between when broken', () {
    WeatherStep noon(double part) => sky(part)[13];
    expect(skyClearness(noon(0)), 0);
    expect(skyClearness(noon(0.5)), closeTo(0.5, 0.05));
    expect(skyClearness(noon(1)), closeTo(1, 0.05));
    expect(skyClearness(sky(1)[0]), 0);
  });

  test('sun and clouds in turn: the share is nearer to what the run gets', () {
    final hours = [
      WeatherStep(
          startUtc: DateTime.utc(2026, 5, 20, 11),
          duration: const Duration(hours: 4),
          ghi: 0.45 * clearBeamNormal(0.8) * 0.8 + 150,
          dni: 0.45 * clearBeamNormal(0.8),
          dhi: 150,
          temperatureC: 15,
          windMs: 3)
    ];
    // 45% of the time 4 kW, else 0.6 kW, in turns of five minutes.
    const mean = 0.45 * 4 + 0.55 * 0.6;
    final start = DateTime.utc(2026, 5, 20, 12);
    final turns = [
      for (var i = 0; i < 48; i++)
        WeatherStep(
            startUtc: hours.first.startUtc.add(Duration(minutes: 5 * i)),
            duration: const Duration(minutes: 5),
            ghi: 1, dni: 0, dhi: 1, temperatureC: 15, windMs: 3)
    ];
    final truth = SunPower(turns,
        [for (var i = 0; i < 48; i++) (i * 9) % 20 < 9 ? 4.0 : 0.6], 0.25);
    double share(SunPower s) => sunShareAt(Appliance.washer, start, s);
    final real = share(truth);
    final even = share(SunPower(hours, const [mean], 0.25));
    final counted = share(SunPower(hours, const [mean], 0.25, clouds: true));
    expect(even - real, greaterThan(0.1));
    expect((counted - real).abs(), lessThan(even - real));
    expect(counted, lessThan(even));
  });

  test('two runs at once never get more than the sun gives', () {
    final p = SunPower(sky(0.5), List.filled(24, 1.0), 0.25, clouds: true);
    final t = placeDateUtc(2026, 5, 20, 13);
    expect(p.give(0.4, t) + p.give(0.4, t, 0.4), closeTo(p.give(0.8, t), 1e-9));
  });

  test('the app shows less under a broken sky, about the same when clear', () {
    final (broken, t1) = shown(home(), 0.4);
    final (clear, t2) = shown(home(), 1);
    debugNoClouds = true;
    final (brokenEven, _) = shown(home(), 0.4, t1);
    final (clearEven, _) = shown(home(), 1, t2);
    expect(brokenEven - broken, greaterThan(0.04));
    expect(clearEven - clear, inInclusiveRange(0, 0.07));
    expect(clearEven - clear, lessThan(brokenEven - broken));
  });

  test('the starts stay the same, only what the app says of them changes', () {
    for (final part in [0.2, 0.4, 0.7, 1.0]) {
      List<DateTime> starts() => [
            for (final r in planDay(home(), {day: sky(part)}, day).plan.runs)
              r.startUtc
          ];
      debugNoClouds = false;
      final now = starts();
      debugNoClouds = true;
      expect(now, starts(), reason: '$part');
    }
  });

  test('a run after the window and one on a grey day: the same share', () {
    // Two hours of strong sun, a weaker afternoon.
    final steps = sky(0.4);
    DayPlan plan(List<double> ac, bool clouds) => buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: const [Appliance.washer, Appliance.dryer],
        someoneHome: true,
        afterSun: true,
        clouds: clouds);
    void same(Map<String, double> even, Map<String, double> shares,
        List<PlannedRun> runs, SunGain gain) {
      expect(even, isNotEmpty);
      expect(shares.keys, even.keys);
      for (final r in runs) {
        final s = shares[r.appliance.id];
        if (s == null) continue;
        expect(
            s,
            closeTo(
                countedSunShare(gain, r.appliance, r.startUtc,
                    earlierRuns(runs, r.appliance.id, r.startUtc)),
                1e-9));
        expect(s, lessThan(even[r.appliance.id]!));
      }
    }

    final narrow = [
      for (var h = 0; h < 24; h++)
        h < 11 || h >= 18 ? 0.0 : (h < 13 ? 3.0 : 1.1)
    ];
    final p = plan(narrow, true);
    same(plan(narrow, false).afterSun, p.afterSun, p.runs, p.gain!);
    final grey = [
      for (var h = 0; h < 24; h++) h < 10 || h >= 16 ? 0.0 : 0.75
    ];
    final g = plan(grey, true);
    expect(g.runs, isEmpty);
    same(plan(grey, false).greyShares, g.greyShares, g.greyRuns,
        SunGain(SunPower(steps, grey, baseLoadKw(someoneHome: true), clouds: true),
            day, const [Appliance.washer, Appliance.dryer]));
  });

  test('never more than an even hour gives', () {
    for (final part in [0.0, 0.3, 0.6, 1.0]) {
      for (final ac in [0.2, 0.4, 1.0, 3.0]) {
        final steps = sky(part), all = List.filled(24, ac);
        final t = placeDateUtc(2026, 5, 20, 13);
        final even = SunPower(steps, all, 0.25);
        final clouds = SunPower(steps, all, 0.25, clouds: true);
        for (final kw in [0.1, 0.5, 2.0]) {
          expect(clouds.give(kw, t), lessThanOrEqualTo(even.give(kw, t) + 1e-9));
        }
      }
    }
  });

  test('a balcony set and a home with a battery count as before', () {
    expect(countsClouds(home()..plugInSolar = true), isFalse);
    expect(countsClouds(home()), isTrue);
    final s = home()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 5;
    expect(s.estimateBattery, isNotNull);
    expect(countsClouds(s), isFalse);
    expect(countsClouds(home()..battery = BatteryKind.home), isFalse);
  });
}
