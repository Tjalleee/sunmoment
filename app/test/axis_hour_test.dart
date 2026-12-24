import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';

void main() {
  tearDown(() => useClockStyle(const ClockStyle.h24()));

  test('axis hours follow the clock style', () {
    useClockStyle(const ClockStyle.h24());
    expect(axisHour(18), '18');
    expect(axisHour(0), '0');
    useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
    expect(axisHour(18), '6 PM');
    expect(axisHour(0), '12 AM');
    expect(axisHour(12), '12 PM');
    useClockStyle(const ClockStyle.h12(am: '午前', pm: '午後', markFirst: true));
    expect(axisHour(6), '午前 6');
  });
}
