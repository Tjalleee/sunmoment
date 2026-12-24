// Accessibility review (2026-12): text spacing behind kWideTextSpacing,
// the sun icon's contrast in the light theme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/theme.dart';

void main() {
  test('kWideTextSpacing is off by default', () {
    expect(kWideTextSpacing, isFalse);
    expect(wideTextSpacingEnabled, isFalse);
  });

  test('wide spacing gives WCAG 1.4.12 letter and line spacing', () {
    final plain = buildTheme(Brightness.light).textTheme;
    final theme = buildTheme(Brightness.light, wideSpacing: true);
    final wide = theme.textTheme;
    final sizes = theme.typography.englishLike;
    for (final (r, w) in [
      (sizes.bodySmall!, wide.bodySmall!),
      (sizes.bodyLarge!, wide.bodyLarge!),
      (sizes.titleMedium!, wide.titleMedium!),
    ]) {
      final size = w.fontSize ?? r.fontSize!;
      expect(w.letterSpacing, closeTo(0.12 * size, 1e-9));
      expect(w.height, greaterThanOrEqualTo(1.5));
    }
    expect(plain.bodySmall!.letterSpacing, 0.25);
  });

  test('the light sun icon colour reaches 3:1 on white', () {
    final edge = SunColors.light.sunEdge!;
    expect(1.05 / (edge.computeLuminance() + 0.05),
        greaterThanOrEqualTo(3.0));
  });
}
