// Review-N1956, Review-N1957 (review repo, 18 Dec 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/message_policy.dart';

void main() {
  test('first-week hint: from exactly 48 h, until (not at) 96 h', () {
    final start = DateTime.utc(2027, 6, 13, 5, 30);
    expect(firstWeekHintDue(start, start.add(const Duration(hours: 48))),
        isTrue);
    expect(
        firstWeekHintDue(start,
            start.add(const Duration(hours: 48) - const Duration(minutes: 1))),
        isFalse);
    expect(firstWeekHintDue(start, start.add(const Duration(hours: 96))),
        isFalse);
  });

  test('weekly slot: 18:59 still plans 19:00, 19:00 itself does not', () {
    // Sunday 18 Oct 2026.
    expect(weeklySlotFor(DateTime(2026, 10, 18, 18, 59), allYear: true),
        DateTime(2026, 10, 18, 19));
    expect(weeklySlotFor(DateTime(2026, 10, 18, 19), allYear: true), isNull);
  });
}