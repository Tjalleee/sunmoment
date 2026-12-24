// Fixer 11 (reviews r28, r33): a move within the same place forgets what
// the entered yields taught, and "Ongedaan maken" puts the yearly yield
// back with the panels and place it was entered for.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/fixer11_verhuis_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/ui/settings/place_group.dart';

Settings _learned() {
  final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
    ..panels = 10;
  s
    ..yieldFactor = 1.2
    ..yieldFactorDays = 9
    ..yieldFactorFor = s.baselineFingerprint;
  return s;
}

void main() {
  group('r33: the learned factor goes with the roof', () {
    test('"Ja, ander dak" in the same place', () {
      final s = _learned();
      expect(s.activeYieldFactor, 1.2);
      startRoofOver(s);
      expect(s.yieldFactor, isNull);
      expect(s.yieldFactorFor, isNull);
      expect(s.yieldFactorDays, 0);
      expect(s.activeYieldFactor, isNull);
    });

    test('"Nee, zelfde panelen" in the same place', () {
      final s = _learned();
      samePanelsNewPlace(s);
      expect(s.activeYieldFactor, isNull);
      expect(s.panels, 10);
    });

    test('the log teaches nothing more until a new yardstick; undo', () {
      final s = _learned();
      final log = YieldLog(
          baselineK: 1.0,
          baselineFor: s.baselineFingerprint,
          expected: {'2026-11-20': 5.0},
          actual: {'2026-11-20': 6.0});
      final before = forgetLearnedYield(log);
      expect(log.baselineK, isNull);
      expect(log.baselineFor, isNull);
      expect(log.expected, isEmpty);
      expect(log.actual, {'2026-11-20': 6.0});
      startRoofOver(s);
      expect(updateYieldFactor(s, log, DateTime(2026, 11, 27)), isFalse);
      expect(s.yieldFactor, isNull);
      restoreLearnedYield(log, before);
      expect(log.baselineK, 1.0);
      expect(log.baselineFor, s.baselineFingerprint);
      expect(log.expected, {'2026-11-20': 5.0});
    });

    test('no undo of the log once a new yardstick was set', () {
      final log = YieldLog(
          baselineK: 1.0, baselineFor: 'old', expected: {'2026-11-20': 5.0});
      final before = forgetLearnedYield(log);
      log
        ..baselineK = 0.9
        ..baselineFor = 'new';
      restoreLearnedYield(log, before);
      expect(log.baselineFor, 'new');
      expect(log.expected, isEmpty);
    });
  });

  group('r28: undo keeps what the yearly yield was entered for', () {
    test('a yield for other panels stays aside', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..panels = 10
        ..yearlyKwh = 3000;
      final kwp = s.yearlyKwhKwp, at = s.yearlyKwhAt;
      s.panels = 16;
      expect(s.yearlyKwhForThesePanels, isFalse);
      s.restoreYearlyKwh(3000, kwp, at);
      expect(s.yearlyKwh, 3000);
      expect(s.yearlyKwhForThesePanels, isFalse);
      // The setter notes the panels of now (what undo did before).
      s.yearlyKwh = 3000;
      expect(s.yearlyKwhForThesePanels, isTrue);
      s.restoreYearlyKwh(null, kwp, at);
      expect(s.yearlyKwhKwp, isNull);
      expect(s.yearlyKwhAt, isNull);
    });
  });
}
