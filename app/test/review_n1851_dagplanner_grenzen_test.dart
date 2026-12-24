// Review-N1857, Review-N1858 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('Review-N1859: stepOrder keeps the first of a repeated start, in time '
      'order', () {
    WeatherStep st(int h) => WeatherStep(
        startUtc: DateTime.utc(2027, 6, 10, h),
        duration: const Duration(hours: 1),
        ghi: 0, dni: 0, dhi: 0, temperatureC: 15, windMs: 2);
    expect(stepOrder([st(8), st(9), st(10)]), isNull);
    expect(stepOrder([st(10), st(8), st(9), st(8)]), [1, 2, 0]);
    expect(stepOrder([st(8), st(8), st(9)]), [0, 2]);
  });

  test('Review-N1857/N1858: a start-in delay equal to the reach is in range; '
      'one step more is not', () {
    const a = Appliance(
        id: 'vaatwasser',
        peakKw: 2,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 23),
        timerKind: TimerKind.startIn,
        timerStep: Duration(minutes: 60),
        maxTimerAhead: Duration(hours: 3));
    final run = PlannedRun(appliance: a, startUtc: DateTime.utc(2027, 4, 10, 12));
    final exact = timerInstruction(run, DateTime.utc(2027, 4, 10, 9));
    expect(exact.delay, const Duration(hours: 3));
    expect(exact.beyondTimerRange, isFalse);
    final over = timerInstruction(run, DateTime.utc(2027, 4, 10, 8, 44));
    expect(over.delay, const Duration(hours: 4));
    expect(over.beyondTimerRange, isTrue);
    expect(over.settableFromUtc, DateTime.utc(2027, 4, 10, 9));
  });

}
