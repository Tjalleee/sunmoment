// Job 5 (own checks, 20 December 2026): IANA tz 2026f, Cuba stays on -04
// from 1 November 2026 to 7 November 2027 (data.iana.org/time-zones/tzdb/NEWS).
// The bundled database is 2026e; lib/core/place_clock.dart applyTzFixes
// drops the two old transitions in between.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(ensureTzLoaded);

  Duration off(DateTime utc) => tz.TZDateTime.from(
          utc, tz.getLocation('America/Havana'))
      .timeZoneOffset;

  test('Havana: -04 in December 2026 and February 2027', () {
    expect(off(DateTime.utc(2026, 12, 20, 12)), const Duration(hours: -4));
    expect(off(DateTime.utc(2027, 2, 15, 12)), const Duration(hours: -4));
  });
  test('Havana: summer 2027 still -04, back to -05 after 7 November 2027',
      () {
    expect(off(DateTime.utc(2027, 7, 1, 12)), const Duration(hours: -4));
    expect(off(DateTime.utc(2027, 12, 1, 12)), const Duration(hours: -5));
  });
  test('Havana before the change: -05 in January 2026', () {
    expect(off(DateTime.utc(2026, 1, 15, 12)), const Duration(hours: -5));
  });
  test('a second call changes nothing more', () {
    final before = tz.getLocation('America/Havana').transitionAt.length;
    applyTzFixes();
    expect(tz.getLocation('America/Havana').transitionAt.length, before);
  });
  test('other zones untouched: New York still falls back in November', () {
    final ny = tz.getLocation('America/New_York');
    expect(tz.TZDateTime.from(DateTime.utc(2026, 12, 1, 12), ny).timeZoneOffset,
        const Duration(hours: -5));
  });
}
