import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';

void main() {
  test('quiet hours with minutes', () {
    const q = QuietHours(22, 7, fromMinute: 30);
    expect(q.containsWall(DateTime(2026, 1, 1, 22, 15)), isFalse);
    expect(q.containsWall(DateTime(2026, 1, 1, 22, 30)), isTrue);
    expect(q.containsWall(DateTime(2026, 1, 1, 6, 59)), isTrue);
    expect(const QuietHours(22, 7), isNot(q));
  });

  test('unknown zone is reported', () {
    usePlaceZone('Nowhere/Atlantis');
    expect(unknownPlaceZone, 'Nowhere/Atlantis');
    usePlaceZone('Europe/Amsterdam');
    expect(unknownPlaceZone, isNull);
    usePlaceZone(null);
  });

  test('holiday set status', () {
    expect(holidaySetStatus(HolidaySet.nl, DateTime(2026, 12, 4)),
        isNot(HolidaySetStatus.missing));
    expect(holidaySetStatus(HolidaySet.nl, DateTime(2100, 1, 1)),
        HolidaySetStatus.pastReview);
    expect(holidaySetStatus(HolidaySet.byName('nl')!, DateTime(2026)),
        isNot(HolidaySetStatus.withdrawn));
  });
}
