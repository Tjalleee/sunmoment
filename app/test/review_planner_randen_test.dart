// Boundary tests for the solar planner and the place clock.
// These cases protect calendar correctness and ensure invalid production
// input cannot create a fictitious sunny start.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show readyByEnabled;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(ensureTzLoaded);
  tearDown(() => usePlaceZone(null));

  group('daylight-saving clock boundaries', () {
    test('Europe spring gap is moved forward by the clock jump', () {
      // Amsterdam skips 02:00-02:59; 02:30 therefore means 03:30 CEST.
      usePlaceZone('Europe/Amsterdam');
      expect(placeDateUtc(2026, 3, 29, 2, 30),
          DateTime.utc(2026, 3, 29, 1, 30));
    });

    test('Europe autumn overlap chooses the first occurrence', () {
      // The first 02:30 is still CEST; choosing it avoids a one-hour delay.
      usePlaceZone('Europe/Amsterdam');
      expect(placeDateUtc(2026, 10, 25, 2, 30),
          DateTime.utc(2026, 10, 25, 0, 30));
    });

    test('US transitions use their own March and November dates', () {
      // New York changes on different Sundays from Europe; local wall times
      // must be resolved with the selected place, not European rules.
      usePlaceZone('America/New_York');
      expect(placeDateUtc(2026, 3, 8, 2, 30),
          DateTime.utc(2026, 3, 8, 7, 30));
      expect(placeDateUtc(2026, 11, 1, 1, 30),
          DateTime.utc(2026, 11, 1, 5, 30));
    });

    test('Australia transitions use southern-hemisphere seasons', () {
      // Sydney starts daylight saving in October and ends it in April.
      usePlaceZone('Australia/Sydney');
      expect(placeDateUtc(2026, 10, 4, 2, 30),
          DateTime.utc(2026, 10, 3, 16, 30));
      expect(placeDateUtc(2026, 4, 5, 2, 30),
          DateTime.utc(2026, 4, 4, 15, 30));
    });

    test('Lord Howe half-hour overlap chooses its first occurrence', () {
      // Lord Howe's autumn rollback is 30 minutes, not the usual hour.
      usePlaceZone('Australia/Lord_Howe');
      expect(placeDateUtc(2026, 4, 5, 1, 45),
          DateTime.utc(2026, 4, 4, 14, 45));
    });
  });

  group('calendar date boundaries', () {
    test('UTC+13 local midnight belongs to the previous UTC date', () {
      // A +13 place starts its new calendar day while UTC is still yesterday.
      usePlaceZone('Pacific/Tongatapu');
      expect(placeDateUtc(2027, 1, 1), DateTime.utc(2026, 12, 31, 11));
    });

    test('UTC-10 local midnight belongs to a later UTC time', () {
      // A -10 place reaches midnight ten hours after the UTC date begins.
      usePlaceZone('Pacific/Honolulu');
      expect(placeDateUtc(2027, 1, 1), DateTime.utc(2027, 1, 1, 10));
    });

    test('the selected zone is used for wall dates, not the phone zone', () {
      // The same instant has a different date in Kiritimati and Honolulu.
      final instant = DateTime.utc(2027, 1, 1, 5);
      usePlaceZone('Pacific/Kiritimati');
      expect(placeTime(instant).day, 1);
      usePlaceZone('Pacific/Honolulu');
      expect(placeTime(instant).day, 31);
      expect(placeTime(instant).month, 12);
    });
  });

  group('sun at unusual latitudes', () {
    test('December is the higher noon sun in the southern hemisphere', () {
      // Seasons reverse south of the equator; December noon must beat June.
      final december =
          solarPosition(DateTime.utc(2026, 12, 21, 12), -45, 0);
      final june = solarPosition(DateTime.utc(2026, 6, 21, 12), -45, 0);
      expect(december.isUp, isTrue);
      expect(june.isUp, isTrue);
      expect(december.elevationDeg, greaterThan(june.elevationDeg));
    });

    test('equatorial noon and midnight have opposite horizon states', () {
      // Near the equator there is no long polar day or night.
      expect(solarPosition(DateTime.utc(2026, 3, 20, 12), 0, 0).isUp,
          isTrue);
      expect(solarPosition(DateTime.utc(2026, 3, 20, 0), 0, 0).isUp,
          isFalse);
    });

    test('sunDownAfter is null during polar day and polar night', () {
      // At 78°N the solstice sun stays above the horizon in June and below
      // it at local solar noon in December; neither has a sunset to return.
      expect(
          sunDownAfter(DateTime.utc(2026, 6, 21, 12), 78, 0), isNull);
      expect(
          sunDownAfter(DateTime.utc(2026, 12, 21, 12), 78, 0), isNull);
    });

    test('polar day and night states are stable on adjacent dates', () {
      // A one-day boundary must not turn a polar season into a normal day.
      expect(solarPosition(DateTime.utc(2026, 6, 20, 12), 78, 0).isUp,
          isTrue);
      expect(solarPosition(DateTime.utc(2026, 6, 22, 12), 78, 0).isUp,
          isTrue);
      expect(solarPosition(DateTime.utc(2026, 12, 20, 12), 78, 0).isUp,
          isFalse);
      expect(solarPosition(DateTime.utc(2026, 12, 22, 12), 78, 0).isUp,
          isFalse);
    });
  });

  group('planner input boundaries', () {
    test('non-finite forecast power is treated as no sun', () {
      // The planner sanitizes NaN and infinities before deriving its window.
      usePlaceZone('Europe/Amsterdam');
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
            startUtc: DateTime.utc(2027, 6, 21, h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2,
          ),
      ];
      final plan = buildDayPlan(
        steps: steps,
        acKw: List<double>.filled(24, double.nan),
        appliances: const [Appliance.washer],
        someoneHome: true,
      );
      expect(plan.windowStartUtc, isNull);
      expect(plan.windowEndUtc, isNull);
      expect(plan.runs, isEmpty);
      expect(plan.maxSurplusKw.isFinite, isTrue);
    });

    test('a system with zero panels produces no AC power', () {
      // An empty panel list has no generating surface and must not invent
      // output, even in a bright midday weather step.
      const system = PvSystem(planes: []);
      final steps = [
        WeatherStep(
          startUtc: DateTime.utc(2027, 6, 21, 12),
          duration: const Duration(hours: 1),
          ghi: 900,
          dni: 800,
          dhi: 100,
          temperatureC: 20,
          windMs: 2,
        ),
      ];
      expect(system.ratedAcKw, 0);
      expect(acPowerSeries(system, steps, 52.1, 5.1), [0]);
    });

    test('negative panel capacity cannot create positive AC output', () {
      // A physically invalid negative panel rating must never become
      // positive generation after the inverter and efficiency calculations.
      const system = PvSystem(
        planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: -2)],
      );
      final steps = [
        WeatherStep(
          startUtc: DateTime.utc(2027, 6, 21, 12),
          duration: const Duration(hours: 1),
          ghi: 900,
          dni: 800,
          dhi: 100,
          temperatureC: 20,
          windMs: 2,
        ),
      ];
      expect(acPowerSeries(system, steps, 52.1, 5.1).single, 0);
    });

    test('a heating phase longer than the sunny window is not scheduled', () {
      // The appliance needs six continuous sunny hours, but the forecast
      // offers only four; starting it in the window is not enough.
      usePlaceZone('Europe/Amsterdam');
      final steps = [
        for (var i = 0; i < 48; i++)
          WeatherStep(
            startUtc: DateTime.utc(2027, 6, 21).add(Duration(minutes: 30 * i)),
            duration: const Duration(minutes: 30),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2,
          ),
      ];
      final power = [
        for (var i = 0; i < 48; i++) i >= 18 && i < 26 ? 4.0 : 0.0,
      ];
      const longRun = Appliance(
        id: 'eigen_lang_programma',
        peakKw: 2,
        programDuration: Duration(hours: 6),
        peakDuration: Duration(hours: 6),
      );
      final plan = buildDayPlan(
        steps: steps,
        acKw: power,
        appliances: const [longRun],
        someoneHome: true,
      );
      expect(plan.runs, isEmpty);
      expect(plan.skipped[longRun.id], SkipReason.heatsAfterSun);
    });

    test('a ready-by deadline already passed rejects the proposed start', () {
      // A run ending after today's local deadline must not be presented as
      // ready in time; this rule is feature-gated in this repository.
      const appliance = Appliance(
        id: 'eigen_deadline',
        peakKw: 1,
        programDuration: Duration(hours: 2),
        peakDuration: Duration(minutes: 10),
        readyBy: Duration(hours: 10),
      );
      // Group U: on Amsterdam's clock (12:00, so the run ends at 14:00),
      // not the machine's: in Los Angeles 10:00 UTC was 03:00.
      usePlaceZone('Europe/Amsterdam');
      expect(
        pastReadyBy(appliance, DateTime.utc(2027, 6, 21, 10)),
        isTrue,
      );
    }, skip: readyByEnabled ? null : 'ready-by planning is disabled by configuration');

    test('time-zone database resolves the requested DST offsets', () {
      // Check the bundled IANA rules themselves, independently of wall-time
      // conversion, so a stale database is distinguishable from planner logic.
      final europe = tz.getLocation('Europe/Amsterdam');
      final australia = tz.getLocation('Australia/Sydney');
      expect(
          tz.TZDateTime.from(DateTime.utc(2026, 7, 1), europe).timeZoneOffset,
          const Duration(hours: 2));
      expect(
          tz.TZDateTime.from(DateTime.utc(2026, 12, 1), australia)
              .timeZoneOffset,
          const Duration(hours: 11));
    });
  });
}
