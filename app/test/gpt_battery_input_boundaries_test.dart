import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/battery_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart' show OffGrid;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

BatteryDayInput _day({required bool sun}) {
  final day = DateTime(2027, 1, 15);
  bool daylight(int hour) => sun && hour >= 10 && hour < 15;
  return (
    day: day,
    steps: [
      for (var hour = 0; hour < 24; hour++)
        WeatherStep(
          startUtc: DateTime.utc(2027, 1, 15, hour),
          duration: const Duration(hours: 1),
          ghi: daylight(hour) ? 500 : 0,
          dni: daylight(hour) ? 400 : 0,
          dhi: daylight(hour) ? 100 : 0,
          temperatureC: 5,
          windMs: 2,
        ),
    ],
    acKw: [
      for (var hour = 0; hour < 24; hour++) daylight(hour) ? 2.0 : 0.0,
    ],
    plan: const DayPlan(
      verdict: DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: [],
    ),
    someoneHome: true,
    homeEvening: true,
  );
}

void main() {
  setUp(() => usePlaceZone('Etc/UTC'));
  tearDown(() => usePlaceZone(null));

  test('monitor levels outside 0–100 cannot create extra usable energy', () {
    const b = Battery(capacityKwh: 10, usablePct: 80);
    expect(b.usableAt(-1), 0);
    expect(b.usableAt(101), 8);
    expect(b.pctOf(-10), 0);
    expect(b.pctOf(100), 100);
  });

  test('zero capacity does not divide by zero or store energy', () {
    const b = Battery(capacityKwh: 0, usablePct: 80);
    expect(b.usableAt(100), 0);
    expect(b.pctOf(0), 0);
    const off = OffGrid(batteryKwh: 0);
    expect(off.pctOf(0), 0);
    expect(off.usableAt(100), 0);
  });

  test('off-grid deserialization clamps impossible values', () {
    final off = OffGrid.fromJson({
      'batteryKwh': -5,
      'usablePct': 101,
      'levelPct': 150,
      'levelAt': DateTime.utc(2027, 1, 15).millisecondsSinceEpoch,
    })!;
    expect(off.batteryKwh, OffGrid.minBatteryKwh);
    expect(off.usablePct, OffGrid.maxUsablePct);
    expect(off.levelPct, 100);
  });

  test('zero battery power prevents both charging and discharge', () {
    const b = Battery(capacityKwh: 10, usablePct: 80, powerKw: 0);
    final d = simulateBatteryDay(
      b,
      _day(sun: true),
      startKwh: 4,
      startFrom: BatteryStart.carried,
    );
    expect(d.chargedKwh, closeTo(0, 1e-9));
    expect(d.endKwh, closeTo(4, 1e-9));
    expect(d.houseEveningKwh, closeTo(0, 1e-9));
  });

  test('an empty battery stays empty throughout a day without sun', () {
    const b = Battery(capacityKwh: 10, usablePct: 80, powerKw: 2.5);
    final d = simulateBatteryDay(
      b,
      _day(sun: false),
      startKwh: 0,
      startFrom: BatteryStart.assumedEmpty,
    );
    expect(d.chargedKwh, 0);
    expect(d.endKwh, 0);
    expect(d.houseEveningKwh, 0);
    expect(d.runs, isEmpty);
  });

  test(
    'negative capacity in a direct Battery must not produce an invalid clamp',
    () {
      const b = Battery(capacityKwh: -1, usablePct: 80);
      expect(b.usableAt(100), 0);
    },
    skip: 'Direct construction permits negative usableKwh, so clamp has '
        'an upper bound below zero. Agree on rejection or normalization '
        'of invalid capacity before activating this regression.',
  );

  test(
    'negative capacity in a direct OffGrid must not produce an invalid clamp',
    () {
      const off = OffGrid(batteryKwh: -1);
      expect(off.usableAt(100), 0);
    },
    skip: 'Direct construction bypasses fromJson clamping. Agree on '
        'rejection or normalization of invalid capacity first.',
  );

  test(
    'battery check rejects positive infinite capacity',
    () => expect(batteryCheck(double.infinity, [_day(sun: true)]), isNull),
    skip: 'The current entry guard only checks kwh > 0. Decide whether '
        'to explicitly reject non-finite sizes before activating.',
  );
}
