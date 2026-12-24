import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/solar_position.dart';

void main() {
  test('polar night: no time after sunset', () {
    expect(sunDownAfter(DateTime.utc(2026, 12, 15, 11), 69.6, 18.9), isNull);
  });
  test('Amsterdam in June: a time in the evening', () {
    final t = sunDownAfter(DateTime.utc(2026, 6, 21, 12), 52.37, 4.9)!;
    expect(t.isAfter(DateTime.utc(2026, 6, 21, 19)), isTrue);
    expect(t.isBefore(DateTime.utc(2026, 6, 21, 21)), isTrue);
  });
}
