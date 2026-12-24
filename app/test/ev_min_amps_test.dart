// Review (car): the car's own lowest current ([kOwnEvMinAmps]) and the
// sun window of at least an hour after rounding (4 December 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';

List<WeatherStep> _steps(DateTime from, int n) => [
      for (var i = 0; i < n; i++)
        WeatherStep(
            startUtc: from.add(Duration(minutes: 15 * i)),
            duration: const Duration(minutes: 15),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 1)
    ];

void main() {
  setUp(() => usePlaceZone('UTC'));
  tearDown(() {
    usePlaceZone(null);
    ownEvMinAmpsEnabled = kOwnEvMinAmps;
  });

  test('off by default', () {
    expect(kOwnEvMinAmps, isTrue); // on since 5 December 2026
    ownEvMinAmpsEnabled = false;
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..evPhases = 1
      ..evMinAmps = 10;
    expect(s.evMinAmpsUsed, kEvMinAmps);
  });

  test('the setting is kept and used only when on', () {
    ownEvMinAmpsEnabled = true;
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..evPhases = 1
      ..evMaxAmps = 16
      ..evMinAmps = 10;
    final back = Settings.fromJson(s.toJson());
    expect(back.evMinAmps, 10);
    expect(back.evMinAmpsUsed, 10);
    // Never above the charger's limit.
    back.evMaxAmps = 8;
    expect(back.evMinAmpsUsed, 8);
    // Not stored at the default.
    expect(Settings(placeName: 'x', lat: 0, lon: 0).toJson()
        .containsKey('evMinAmps'), isFalse);
  });

  test('a car that starts at 10 A needs more sun', () {
    final steps = _steps(DateTime.utc(2027, 6, 15, 10), 12);
    // 1.8 kW: above 6 A (1.38 kW) on one phase, below 10 A (2.3 kW).
    final residual = [for (final _ in steps) 1.8];
    FlexAdvice? ev(int min) => evAdvice(
        steps: steps,
        residual: residual,
        verdict: DayVerdict.zonnig,
        phases: 1,
        maxAmps: 16,
        minAmps: min);
    expect(ev(kEvMinAmps)?.amps, 7);
    expect(ev(10), isNull);
  });

  test('no window shorter than an hour after rounding', () {
    // 10:15-11:15: an hour of sun, but whole half hours leave 10:30-11:00.
    final steps = _steps(DateTime.utc(2027, 6, 15, 10, 0), 6);
    final residual = [0.0, 3.0, 3.0, 3.0, 3.0, 0.0];
    expect(
        evAdvice(
            steps: steps,
            residual: residual,
            verdict: DayVerdict.zonnig,
            phases: 1,
            maxAmps: 16),
        isNull);
  });
}
