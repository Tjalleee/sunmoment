// Review 6, §19.2 (r6-f): a world pack up to 72 hours old is still shown,
// as an old forecast with its own time; only after that it is refused.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/world_weather.dart';

void main() {
  final run = DateTime.utc(2026, 11, 9, 0);
  Map<String, dynamic> cell() => {
        'run': run.toIso8601String(),
        'first': run.toIso8601String(),
        // 120 hours ahead, as weer/icon_tiles.py makes them.
        'b': List<num>.filled(120, 100),
        'd': List<num>.filled(120, 50),
        't': List<num>.filled(120, 8),
      };

  test('the limit is 72 hours, stale from 30 hours', () {
    expect(maxPackAge, const Duration(hours: 72));
    expect(packStaleAfter, const Duration(hours: 30));
  });

  test('60 hours old: used (it was refused after 48)', () {
    final now = run.add(const Duration(hours: 60));
    final r = cellStepsRun(cell(), 52.1, 5.1, nowUtc: now);
    expect(r.runUtc, run);
    expect(r.steps, isNotEmpty);
    // Still something ahead: the rest of today and tomorrow.
    final ahead = r.steps.where((s) => s.startUtc.isAfter(now)).length;
    expect(ahead, greaterThanOrEqualTo(24));
  });

  test('exactly 72 hours: used; one minute more: refused', () {
    expect(
        cellStepsRun(cell(), 52.1, 5.1,
                nowUtc: run.add(const Duration(hours: 72)))
            .steps,
        isNotEmpty);
    expect(
        () => cellStepsRun(cell(), 52.1, 5.1,
            nowUtc: run.add(const Duration(hours: 72, minutes: 1))),
        throwsA(isA<WeatherUnavailable>()));
  });
}
