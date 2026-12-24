// Area 26 (performance): Today's day-part transition is built on every
// build; it must not leave a listener on the switcher's animation each
// time.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/today.dart';

class _CountingAnimation extends AlwaysStoppedAnimation<double> {
  _CountingAnimation(super.value);
  int statusListeners = 0;

  @override
  void addStatusListener(AnimationStatusListener listener) {
    statusListeners++;
  }
}

void main() {
  test('building the transition again adds no status listeners', () {
    final a = _CountingAnimation(0.5);
    for (var i = 0; i < 50; i++) {
      dayPartTransition(const SizedBox(), a);
    }
    expect(a.statusListeners, 0);
  });

  test('the fade starts visible and eases out', () {
    final w = dayPartTransition(const SizedBox(), _CountingAnimation(0.5))
        as FadeTransition;
    final eased = Curves.easeOutCubic.transform(0.5);
    expect(w.opacity.value, closeTo(0.35 + 0.65 * eased, 1e-9));
  });
}
