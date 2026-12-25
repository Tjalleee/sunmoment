// The car on the sun: a shorter window at a higher current when that
// gives clearly more own sun, the longest one otherwise, and no jumping.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/pv_system.dart';

final _day = DateTime.utc(2027, 5, 10);

FlexAdvice? _car(List<double> left,
        {({DateTime fromUtc, DateTime toUtc})? keep}) =>
    evAdvice(
        steps: [
          for (var h = 0; h < left.length; h++)
            WeatherStep(
                startUtc: _day.add(Duration(hours: 8 + h)),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 15,
                windMs: 3)
        ],
        residual: left,
        verdict: DayVerdict.zonnig,
        phases: 1,
        maxAmps: 16,
        keep: keep);

void main() {
  const peak = [1.5, 1.6, 1.7, 3.7, 3.8, 3.8, 3.7, 1.7, 1.6, 1.5];

  test('a strong middle between weak ends: shorter, at a higher current', () {
    final a = _car(peak)!;
    // At most one weaker hour beside the four strong ones.
    expect(a.fromUtc.hour, inInclusiveRange(10, 11));
    expect(a.toUtc.hour, inInclusiveRange(15, 16));
    expect(a.toUtc.difference(a.fromUtc), lessThan(const Duration(hours: 6)));
    expect(a.amps, 16);
    // All ten hours at 6 or 7 A gave the car less.
    expect(a.kwh, greaterThan(14));
  });

  test('an even day keeps the whole stretch', () {
    final a = _car(const [2.0, 2.3, 2.5, 2.6, 2.5, 2.3, 2.0])!;
    expect(a.toUtc.difference(a.fromUtc), const Duration(hours: 7));
  });

  test('a little noise in the forecast does not move the window', () {
    final a = _car(peak)!;
    final keep = (fromUtc: a.fromUtc, toUtc: a.toUtc);
    for (final f in const [
      [1.0, 1.0, 1.1, 0.95, 1.0, 1.0, 0.95, 1.1, 1.1, 1.0],
      [1.0, 1.1, 1.2, 1.0, 0.93, 0.95, 1.0, 1.2, 1.0, 1.0],
    ]) {
      final b = _car([for (var i = 0; i < peak.length; i++) peak[i] * f[i]],
          keep: keep)!;
      expect((b.fromUtc, b.toUtc), (a.fromUtc, a.toUtc));
    }
  });
}
