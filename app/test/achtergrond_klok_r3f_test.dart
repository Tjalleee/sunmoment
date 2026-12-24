// Review 6, §20.3 (round 3): one clock for a whole background run, so a
// network on which every request hangs cannot take more than iOS gives.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';

class _Watch implements Stopwatch {
  Duration at = Duration.zero;
  @override
  Duration get elapsed => at;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

void main() {
  test('the budget is under the 30 s iOS gives', () {
    expect(kBackgroundBudget, lessThanOrEqualTo(const Duration(seconds: 20)));
  });

  test('each step gets at most what is left', () {
    final w = _Watch();
    final c = RunClock(const Duration(seconds: 20), watch: w);
    const ten = Duration(seconds: 10);
    expect(c.left(ten), ten);
    // The forecast leaves five seconds for the prices.
    expect(c.left(const Duration(seconds: 15), keep: const Duration(seconds: 5)),
        const Duration(seconds: 15));
    w.at = const Duration(seconds: 15);
    expect(c.left(ten), const Duration(seconds: 5));
    w.at = const Duration(seconds: 40);
    // Never zero or negative: an answer that is already there gets through.
    expect(c.left(ten), const Duration(milliseconds: 200));
  });

  testWidgets(
      'every request hangs: weather and prices together end within budget',
      (tester) async {
    // The test's own clock: timers and this stopwatch move with pump().
    final c = RunClock(kBackgroundBudget, watch: clock.stopwatch());
    var done = false;
    unawaited(() async {
      // As the pipeline does it: the forecast, then the prices.
      try {
        await Completer<void>().future.timeout(c.left(
            const Duration(seconds: 15),
            keep: const Duration(seconds: 5)));
      } on TimeoutException {
        // The run goes on with the cache.
      }
      try {
        await Completer<void>()
            .future
            .timeout(c.left(const Duration(seconds: 10)));
      } on TimeoutException {
        // No prices this run.
      }
      done = true;
    }());
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 4999));
    expect(done, isFalse);
    await tester.pump(const Duration(milliseconds: 2));
    expect(done, isTrue);
  });
}
