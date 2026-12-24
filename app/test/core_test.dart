import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';

// Utrecht-ish, rounded as the app would (0.1°).
const lat = 52.1, lon = 5.1;

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  group('solarPosition', () {
    test('winter solstice noon: low sun in the south', () {
      // Solar noon in Utrecht ~11:40 UTC around 21 Dec.
      final p = solarPosition(DateTime.utc(2026, 12, 21, 11, 40), lat, lon);
      expect(p.elevationDeg, closeTo(90 - lat - 23.44, 1.0));
      expect(p.azimuthDeg, closeTo(180, 3));
    });

    test('summer solstice noon: high sun', () {
      final p = solarPosition(DateTime.utc(2027, 6, 21, 11, 40), lat, lon);
      expect(p.elevationDeg, closeTo(90 - lat + 23.44, 1.0));
    });

    test('morning sun stands in the east', () {
      final p = solarPosition(DateTime.utc(2027, 6, 21, 5, 0), lat, lon);
      expect(p.isUp, isTrue);
      expect(p.azimuthDeg, inInclusiveRange(60, 110));
    });

    test('night: sun is down', () {
      final p = solarPosition(DateTime.utc(2026, 12, 21, 23, 0), lat, lon);
      expect(p.isUp, isFalse);
    });
  });

  group('erbsSplit', () {
    test('clear sky is mostly direct, overcast is all diffuse', () {
      final clear = erbsSplit(700, 40);
      expect(clear.dni, greaterThan(500));
      final overcast = erbsSplit(80, 40);
      expect(overcast.dhi, closeTo(80, 8));
    });
    test('zero at night', () {
      final night = erbsSplit(0, 95);
      expect(night.dni, 0);
      expect(night.dhi, 0);
    });
  });

  group('acPowerKw / east-west', () {
    WeatherStep stepAt(int hourUtc, {double ghi = 500, double dni = 600}) =>
        WeatherStep(
          startUtc: DateTime.utc(2027, 6, 21, hourUtc),
          duration: const Duration(hours: 1),
          ghi: ghi,
          dni: dni,
          dhi: 120,
          temperatureC: 20,
          windMs: 3,
        );

    test('south roof peaks around solar noon', () {
      final south = PvSystem(
        planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)],
      );
      final morning = acPowerKw(
          south, stepAt(6), solarPosition(stepAt(6).midUtc, lat, lon));
      final noon = acPowerKw(
          south, stepAt(11), solarPosition(stepAt(11).midUtc, lat, lon));
      expect(noon, greaterThan(morning));
      expect(noon, greaterThan(1.0));
      expect(noon, lessThan(4.0)); // never above kWp * efficiency
    });

    test('east+west planes are summed, not averaged: morning > flat south dip',
        () {
      final eastWest = PvSystem(planes: const [
        RoofPlane(azimuthDeg: 90, tiltDeg: 35, kwp: 2),
        RoofPlane(azimuthDeg: 270, tiltDeg: 35, kwp: 2),
      ]);
      final south = PvSystem(
        planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)],
      );
      final w = stepAt(6); // 06:00-07:00 UTC = morning sun in the east
      final sun = solarPosition(w.midUtc, lat, lon);
      expect(acPowerKw(eastWest, w, sun), greaterThan(acPowerKw(south, w, sun)));
    });

    test('inverter limit caps output', () {
      final sys = PvSystem(
        planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 8)],
        inverterLimitKw: 2.0,
      );
      final w = stepAt(11, ghi: 900, dni: 800);
      final p = acPowerKw(sys, w, solarPosition(w.midUtc, lat, lon));
      expect(p, 2.0);
    });
  });

  group('buildDayPlan', () {
    List<WeatherStep> day(double Function(int h) ghiAt) => [
          for (var h = 4; h < 22; h++)
            WeatherStep(
              startUtc: DateTime.utc(2027, 4, 10, h),
              duration: const Duration(hours: 1),
              ghi: ghiAt(h),
              dni: ghiAt(h) * 1.1,
              dhi: ghiAt(h) * 0.25,
              temperatureC: 15,
              windMs: 3,
            ),
        ];

    final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)],
    );

    test('sunny day: verdict zonnig, washer before dishwasher, 1h apart', () {
      final steps = day((h) => h >= 7 && h <= 17 ? 650.0 : 0.0);
      final ac = acPowerSeries(system, steps, lat, lon);
      final plan = buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: const [Appliance.dishwasher, Appliance.washer],
        someoneHome: false,
      );
      expect(plan.verdict, DayVerdict.zonnig);
      expect(plan.windowStartUtc, isNotNull);
      expect(plan.runs, hasLength(2));
      expect(plan.runs[1].startUtc.difference(plan.runs[0].startUtc),
          const Duration(hours: 1));
      // Window edges on half hours.
      expect(plan.windowStartUtc!.minute % 30, 0);
      expect(plan.windowEndUtc!.minute % 30, 0);
    });

    test('dark day: verdict weinigZon and no runs', () {
      final steps = day((h) => 60.0);
      final ac = acPowerSeries(system, steps, lat, lon);
      final plan = buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: const [Appliance.washer],
        someoneHome: true,
      );
      expect(plan.verdict, DayVerdict.weinigZon);
      expect(plan.runs, isEmpty);
    });

    test('dryer is skipped when nobody is home', () {
      final steps = day((h) => h >= 8 && h <= 16 ? 700.0 : 0.0);
      final ac = acPowerSeries(system, steps, lat, lon);
      final plan = buildDayPlan(
        steps: steps,
        acKw: ac,
        appliances: const [Appliance.dryer, Appliance.washer],
        someoneHome: false,
      );
      expect(plan.runs.map((r) => r.appliance.id), isNot(contains('wasdroger')));
    });
  });

  group('timerInstruction across DST', () {
    test('readyIn uses real hours in the night the clocks jump forward', () {
      // 27 Mar 2027 21:30 CET = 20:30 UTC. Dishwasher must be ready at
      // 12:00 local on 28 Mar, which is CEST (UTC+2) = 10:00 UTC.
      final nowUtc = DateTime.utc(2027, 3, 27, 20, 30);
      final endUtc = DateTime.utc(2027, 3, 28, 10, 0);
      final run = PlannedRun(
        appliance: Appliance.dishwasher,
        startUtc: endUtc.subtract(Appliance.dishwasher.programDuration),
      );
      final instr = timerInstruction(run, nowUtc);
      // Clock arithmetic would say 14.5 h; real elapsed time is 13.5 h.
      expect(instr.delay, const Duration(hours: 13, minutes: 30));
    });

    test('delays are rounded up to half hours and never negative', () {
      final now = DateTime.utc(2027, 4, 10, 7, 55);
      final run = PlannedRun(
        appliance: Appliance.washer,
        startUtc: DateTime.utc(2027, 4, 10, 12, 0),
      );
      final instr = timerInstruction(run, now);
      expect(instr.kind, TimerKind.readyIn);
      expect(instr.delay!.inMinutes % 30, 0);
      expect(instr.delay!, greaterThanOrEqualTo(Duration.zero));
    });
  });
}
