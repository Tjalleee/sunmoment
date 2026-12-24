// Review area "seasons, holidays, time zones, summer time" (4 December
// 2026): moved holidays, clock texts with 24:00, and Troll's two-hour
// step back.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(ensureTzLoaded);

  test('Ontario: Christmas and Boxing Day in the weekend move on', () {
    // 25 December 2021 a Saturday, 26 December a Sunday.
    final h = holidaysIn(HolidaySet.ontario, 2021);
    expect(h, contains(DateTime(2021, 12, 27)));
    expect(h, contains(DateTime(2021, 12, 28)));
    expect(h, isNot(contains(DateTime(2021, 12, 25))));
    // 1 January 2022 a Saturday: Monday 3 January.
    expect(isHoliday(HolidaySet.ontario, DateTime(2022, 1, 3)), isTrue);
  });

  test('clockTexts: 24:00 is midnight, 24:30 stays as written', () {
    useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
    addTearDown(() => useClockStyle(const ClockStyle.h24()));
    expect(clockTexts('00:00–24:00'), '12:00 AM–12:00 AM');
    expect(clockTexts('24:30'), '24:30');
  });

  test('Troll: a doubled clock time is its first time', () {
    final loc = tz.getLocation('Antarctica/Troll');
    // On 25 October 2026 the clock goes from 03:00 (+02) back to 01:00
    // (+00): 02:30 comes twice; its first time is 00:30 UTC.
    final t = placeMoment(loc, 2026, 10, 25, 2, 30);
    expect(t.toUtc(), DateTime.utc(2026, 10, 25, 0, 30));
  });
}
