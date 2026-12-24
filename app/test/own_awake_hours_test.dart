import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/quiet_hours.dart';

void main() {
  tearDown(() {
    setAwakeHours(7, 22);
    ownAwakeHoursEnabled = kOwnAwakeHours;
  });

  test('off by default: 07:00 to 22:00 whatever is set', () {
    expect(kOwnAwakeHours, isTrue); // on since 5 December 2026
    ownAwakeHoursEnabled = false;
    ownAwakeHoursEnabled = false;
    setAwakeHours(12, 24);
    expect(kAwakeFromHour, 7);
    expect(kAwakeUntilHour, 22);
  });

  test('on: own hours for a shift worker', () {
    ownAwakeHoursEnabled = true;
    expect(setAwakeHours(12, 24), isTrue);
    expect(kAwakeFromHour, 12);
    expect(kAwakeUntilHour, 24);
  });

  test('on: too short or reversed keeps 07:00 to 22:00', () {
    ownAwakeHoursEnabled = true;
    expect(setAwakeHours(20, 6), isFalse);
    expect(kAwakeFromHour, 7);
    expect(setAwakeHours(9, 14), isFalse);
    expect(kAwakeUntilHour, 22);
  });
}
