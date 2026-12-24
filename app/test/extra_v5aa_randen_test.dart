// Group AA (round 5, 22 December 2026): the edges of the world and of
// time. Users at the poles (Tromsø, Svalbard), at the equator (Quito,
// Singapore), in the southern winter, at the date line (Chatham +12:45,
// Kiritimati +14), in half-hour zones, across the year boundary and on
// leap day 2028-02-29.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5aa_randen_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart' show greyDayEndUtc;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/season_normal.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/sky_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';

WeatherStep _step(DateTime t, double ghi, {double temp = 25}) => WeatherStep(
    startUtc: t,
    duration: const Duration(hours: 1),
    ghi: ghi,
    dni: 0,
    dhi: ghi,
    temperatureC: temp,
    windMs: 2);

const _sunny = DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 3,
    runs: []);

void main() {
  setUpAll(ensureTzLoaded);
  tearDown(() => usePlaceZone(null));

  group('AA1 washing outside between the tropics', () {
    // A sunny, warm day with light from 00 to 12 UTC (Singapore 08–20).
    DayData day(DateTime dayUtc) => DayData(
        DateTime(dayUtc.year, dayUtc.month, dayUtc.day),
        [
          for (var h = 0; h < 24; h++)
            _step(dayUtc.add(Duration(hours: h)), h < 12 ? 600 : 0)
        ],
        const [],
        _sunny,
        null);

    test('Singapore and Quito get the line in December and July', () {
      for (final d in [DateTime.utc(2026, 12, 15), DateTime.utc(2027, 7, 15)]) {
        for (final lat in [1.35, -0.18]) {
          expect(washingWeather(day(d), latitude: lat, nowUtc: d), isTrue,
              reason: '$lat $d');
        }
      }
    });

    test('outside the tropics the dark months stay without it', () {
      final dec = DateTime.utc(2026, 12, 15);
      final jul = DateTime.utc(2027, 7, 15);
      expect(washingWeather(day(dec), latitude: 52, nowUtc: dec), isFalse);
      expect(washingWeather(day(jul), latitude: -42.9, nowUtc: jul), isFalse);
      expect(washingWeather(day(jul), latitude: 52, nowUtc: jul), isTrue);
      expect(washingWeather(day(dec), latitude: -42.9, nowUtc: dec), isTrue);
    });
  });

  group('AA2 an ordinary day in a leap-year February', () {
    test('29 February 2028 is as ordinary as 28 February 2027', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final pv = s.toPvSystem();
      final a = typicalDayKwh(pv, 52.1, 5.1, 2027, 2)!;
      final b = typicalDayKwh(pv, 52.1, 5.1, 2028, 2)!;
      expect(b, closeTo(a, 1e-9));
      // The typical February has 28 days.
      expect(a * 28, closeTo(typicalMonthKwh(pv, 52.1, 5.1)[1], 1e-6));
      // Day by day: the leap year's February days are no smaller.
      final y27 = typicalDayKwhOn(pv, 52.1, 5.1, DateTime(2027, 2, 14))!;
      final y28 = typicalDayKwhOn(pv, 52.1, 5.1, DateTime(2028, 2, 14))!;
      expect(y28, closeTo(y27, y27 * 0.02));
      expect(typicalDayKwhOn(pv, 52.1, 5.1, DateTime(2028, 2, 29)),
          isNotNull);
    });
  });

  group('AA3 polar night as sunrise is counted', () {
    test('Tromsø: the sun rises again from mid-January', () {
      bool polar(int y, int m, int d) => isPolarNight(DateTime(y, m, d), 69.65);
      expect(polar(2026, 12, 21), isTrue);
      expect(polar(2027, 1, 10), isTrue);
      // Geometrically the centre stays under the horizon until about the
      // 21st; with refraction and the upper edge the sun is up.
      expect(polar(2027, 1, 18), isFalse);
      expect(polar(2027, 1, 20), isFalse);
      expect(polar(2026, 11, 24), isFalse);
      // Then the days grow longer: the winter card may say so.
      expect(daysGrowLonger(DateTime(2027, 1, 18), 69.65), isTrue);
      expect(daysGrowLonger(DateTime(2027, 1, 5), 69.65), isFalse);
    });

    test('Svalbard and the south pole side', () {
      expect(isPolarNight(DateTime(2027, 2, 10), 78.22), isTrue);
      expect(isPolarNight(DateTime(2027, 3, 1), 78.22), isFalse);
      expect(isPolarNight(DateTime(2027, 6, 21), -78.0), isTrue);
      expect(isPolarNight(DateTime(2027, 6, 21), -53.16), isFalse);
    });
  });

  // AA5: in the polar night the widget's grey day ended at 17:00 even
  // with the evening message at 16:00-16:59 ("tomorrow" talk starts then).
  group('AA5: polar night grey day ends by the evening message', () {
    setUpAll(ensureTzLoaded);
    tearDown(() => usePlaceZone(null));

    test('Tromsø, 21 December, evening message at 16:15: 16:15', () {
      usePlaceZone('Europe/Oslo');
      final end = greyDayEndUtc(DateTime(2026, 12, 21), 69.65, 18.96,
          hour: 16, minute: 15);
      expect(clockAt(end), '16:15');
    });

    test('Tromsø, 21 December, message at 21:00: 17:00 as before', () {
      usePlaceZone('Europe/Oslo');
      expect(clockAt(greyDayEndUtc(DateTime(2026, 12, 21), 69.65, 18.96)),
          '17:00');
    });

    test('Utrecht in December, message at 16:15: before sunset', () {
      usePlaceZone('Europe/Amsterdam');
      final t = clockAt(greyDayEndUtc(DateTime(2026, 12, 21), 52.09, 5.12,
          hour: 16, minute: 15));
      expect(t.compareTo('16:15') <= 0, isTrue, reason: t);
    });
  });
}
