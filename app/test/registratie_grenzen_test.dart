// Review-N1995 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/registration.dart';

void main() {
  test('delayUntil: the past is zero, the future exact', () {
    final now = DateTime.utc(2026, 12, 18, 6);
    expect(delayUntil(now.subtract(const Duration(minutes: 5)), nowUtc: now),
        Duration.zero);
    expect(delayUntil(now, nowUtc: now), Duration.zero);
    expect(delayUntil(now.add(const Duration(minutes: 90)), nowUtc: now),
        const Duration(minutes: 90));
  });
}