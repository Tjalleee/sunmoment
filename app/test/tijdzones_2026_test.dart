// The clock changes of 2026 that the bundled time zone data must know
// (IANA tz database, NEWS, releases 2026b to 2026e, opened 13 November
// 2026: https://data.iana.org/time-zones/tzdb/NEWS):
// - 2026b: "British Columbia moved to permanent -07 on 2026-03-09."
// - 2026c: "Alberta moved to permanent -06 on 2026-06-18." and
//   "Morocco moves to permanent +00 on 2026-09-20."
// - 2026d: "Canada's Northwest Territories moved to permanent -06 on
//   2026-08-21."
// - 2026e: "Manitoba moves to permanent -05 on 2026-10-31."
// The package `timezone` 0.11.1 carried 2025c, where these places still
// changed their clocks: the roof's clock was an hour off there. 0.11.2
// carries 2026e. Cuba (2026f) is in no release of the package yet.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(ensureTzLoaded);

  // Hours from UTC, the same in winter and in summer.
  const fixed = <String, int>{
    'America/Vancouver': -7,
    'America/Edmonton': -6,
    'America/Yellowknife': -6,
    'America/Winnipeg': -5,
    'Africa/Casablanca': 0,
  };

  for (final e in fixed.entries) {
    test('${e.key} no longer changes its clock', () {
      final loc = tz.getLocation(e.key);
      for (final day in [DateTime.utc(2026, 12, 1, 12), DateTime.utc(2027, 7, 1, 12)]) {
        expect(tz.TZDateTime.from(day, loc).timeZoneOffset,
            Duration(hours: e.value),
            reason: '${e.key} on $day');
      }
    });
  }

  test('a zone that still changes its clock is untouched', () {
    final loc = tz.getLocation('America/Toronto');
    expect(tz.TZDateTime.from(DateTime.utc(2026, 12, 1, 12), loc).timeZoneOffset,
        const Duration(hours: -5));
    expect(tz.TZDateTime.from(DateTime.utc(2027, 7, 1, 12), loc).timeZoneOffset,
        const Duration(hours: -4));
  });
}
