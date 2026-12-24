// Batch 2 (cooling): a heat pump that cools on hot days, behind
// [coolingLoadEnabled] (off by default).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';

void main() {
  test('on since 5 December 2026', () => expect(kCoolingLoad, isTrue));

  test('cooling share follows the Eurostat cooling degree days', () {
    expect(coolingTempShare(23.9), 0);
    expect(coolingTempShare(24), closeTo(3 / 14, 1e-9));
    expect(coolingTempShare(28), closeTo(0.5, 1e-9));
    expect(coolingTempShare(40), 1);
    // Never heats and cools at once.
    for (var t = -5.0; t <= 40; t += 0.5) {
      expect(heatingTempShare(t) > 0 && coolingTempShare(t) > 0, isFalse);
    }
  });
}
