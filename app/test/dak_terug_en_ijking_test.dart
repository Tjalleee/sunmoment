// Two fixes in the settings (27 October 2026):
// - plug-in panels added to a two-sided roof and taken away again give
//   back the same roof and the same yardstick;
// - the learned factor stacks on the clamped yearly factor, the one it was
//   measured against.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';

Settings base() =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12);

void main() {
  test('two-sided roof: plug-in panels on and off restores it', () {
    final s = base()
      ..yearlyKwh = 4000
      ..twoSided = true;
    final before = s.baselineFingerprint;
    final parts = s.currentRoofParts().map((p) => '$p').toList();
    expect(parts, ['180/35/6', '0/35/6']);
    s.addPlugInPart();
    expect(s.roofParts!.map((p) => '$p'), [...parts, '180/90/2/P']);
    expect(s.baselineFingerprint, isNot(before));
    s.removePlugInParts();
    expect(s.hasRoofParts, isFalse);
    expect(s.twoSided, isTrue);
    expect(s.baselineFingerprint, before);
  });

  test('one-sided roof: the round trip still restores it', () {
    final s = base()..yearlyKwh = 4000;
    final before = s.baselineFingerprint;
    s
      ..addPlugInPart()
      ..removePlugInParts();
    expect(s.hasRoofParts, isFalse);
    expect(s.baselineFingerprint, before);
  });

  test('learned factor on top of the clamped yearly factor', () {
    final s = base();
    s.yearlyKwh = s.expectedYearlyKwh() * 1.4;
    expect(s.yearlyFactor(), 1.2);
    s
      ..yieldFactor = 0.8
      ..yieldFactorFor = s.baselineFingerprint;
    expect(s.activeYieldFactor, 0.8);
    expect(s.computedCalibration(), closeTo(0.96, 1e-9));
    // Low side too: ratio 0.5 → 0.6, learned 1.5 → 0.9.
    final low = base();
    low.yearlyKwh = low.expectedYearlyKwh() * 0.5;
    low
      ..yieldFactor = 1.5
      ..yieldFactorFor = low.baselineFingerprint;
    expect(low.computedCalibration(), closeTo(0.9, 1e-9));
    // Within the range nothing changes.
    final mid = base();
    mid.yearlyKwh = mid.expectedYearlyKwh() * 1.1;
    mid
      ..yieldFactor = 0.95
      ..yieldFactorFor = mid.baselineFingerprint;
    expect(mid.computedCalibration(), closeTo(1.1 * 0.95, 1e-9));
  });
}
