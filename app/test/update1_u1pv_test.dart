// Update 1, agent u1pv (20 November 2026): the PV model and the weather
// packs (internal notes, dimensions 1 and 8).
//
// C1 (= S1)  the watchdog's frozen yardstick counts the roof's shade;
// C2         the roof's inverter caps the roof only, not the balcony set;
// C39        the balcony trial faces the equator on the southern half;
// C41        a world pack's age counts from its model run;
// S7         greyCheapWindows reads the day from fromUtc;
// dim 1 low  a low sun's direct light counts as diffuse (world packs).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart'
    show frozenExpectedKwh, frozenYardstick;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/ui/balcony_trial.dart';

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  group('C1 the frozen yardstick counts the shade', () {
    test('shade until 12:00: the yardstick is the forecast, at the same k',
        () async {
      final day = DateTime(2026, 6, 15);
      Settings roof({bool shade = false}) => Settings.fromJson({
            'placeName': 'Utrecht',
            'lat': 52.1,
            'lon': 5.1,
            'hasPanels': true,
            'panels': 12,
            if (shade) 'shade': {'until': 720},
          });
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2026, 6, 14),
              cloudFactorPerDay: List.filled(3, 1.0))
          .forecast(latitude: 52.1, longitude: 5.1, days: 3);
      final byDay = groupByLocalDay(steps);
      final shaded = roof(shade: true);
      final frozen = frozenExpectedKwh(shaded, byDay, day, YieldLog())!;
      final open = frozenExpectedKwh(roof(), byDay, day, YieldLog())!;
      // The forecast's own system at the yardstick's k.
      final k = shaded.yearlyFactor();
      final forecast = dayKwh(
          byDay[day]!,
          acPowerSeries(shaded.toPvSystem().withCalibration(k), byDay[day]!,
              shaded.lat, shaded.lon));
      expect(frozen, closeTo(forecast, 1e-9));
      // Before: the shade was dropped and the yardstick read as the open
      // roof (about twice the forecast).
      expect(frozen, lessThan(open * 0.8));
      expect(frozenYardstick(shaded, k).shade?.untilMin, 720);
    });

    test('withCalibration copies every field', () {
      const s = PvSystem(
          planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4)],
          calibration: 0.9,
          inverterLimitKw: 3,
          plugInLimitKw: 0.8,
          systemEfficiency: 0.8,
          shade: RoofShade(untilMin: 600, fromMin: 1000));
      final c = s.withCalibration(1.1);
      expect(c.calibration, 1.1);
      expect(c.planes, same(s.planes));
      expect(c.inverterLimitKw, 3);
      expect(c.plugInLimitKw, 0.8);
      expect(c.systemEfficiency, 0.8);
      expect(c.shade.toString(), s.shade.toString());
    });
  });

  group('C2 the roof inverter does not clip the balcony set', () {
    const roofOnly = PvSystem(
        planes: [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.8)],
        inverterLimitKw: 3.6);
    const both = PvSystem(planes: [
      RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.8),
      RoofPlane(azimuthDeg: 180, tiltDeg: 90, kwp: 0.86, plugIn: true),
    ], inverterLimitKw: 3.6, plugInLimitKw: 0.8);

    test('ratedAcKw: the roof capped, the set added', () {
      expect(roofOnly.ratedAcKw, closeTo(3.6, 1e-9));
      // 3.6 + 0.86 * 0.86 (below its own 0.8 cap). Before: 3.6.
      expect(both.ratedAcKw, closeTo(3.6 + 0.86 * 0.86, 1e-9));
    });

    test('acPowerKw on a clear June noon: above the roof inverter', () {
      final at = DateTime.utc(2026, 6, 21, 11);
      final sun = solarPosition(at.add(const Duration(minutes: 30)), 52.1, 5.1);
      final w = WeatherStep(
          startUtc: at,
          duration: const Duration(hours: 1),
          ghi: 900,
          dni: 850,
          dhi: 120,
          temperatureC: 15,
          windMs: 3);
      expect(acPowerKw(roofOnly, w, sun), closeTo(3.6, 1e-9));
      expect(acPowerKw(both, w, sun), greaterThan(3.8));
    });

    test('a plug-in set alone keeps its own cap', () {
      // 2 x 430 Wp after losses (0.74 kW) under a 600 W inverter: 0.6.
      final trial = balconySystem(watts: 600, azimuthDeg: 180, tiltDeg: 30);
      expect(trial.ratedAcKw, closeTo(0.6, 1e-9));
    });
  });

  group('C39 balcony directions by hemisphere', () {
    test('north: S first; south: N first, mirrored', () {
      expect(balconyDirectionsFor(52.1), [4, 3, 5, 2, 6, 1, 7, 0]);
      expect(balconyDirectionsFor(-33.9), [0, 1, 7, 2, 6, 3, 5, 4]);
      expect(balconyDirectionsFor(-33.9).first, 0);
    });

    test('in Sydney the default faces the sun: more than the pole side', () {
      double year(int i) => typicalYearKwh(
          balconySystem(
              watts: 800,
              azimuthDeg: i * 45.0,
              tiltDeg: balconyUprightTilt),
          -33.9,
          151.2);
      expect(year(balconyDirectionsFor(-33.9).first), greaterThan(year(4)));
    });
  });

  group('C41 a pack\'s age counts from its run', () {
    test('forecastStamp keeps the run next to the fetch', () {
      final src = WorldTileSource(baseUrl: '')
        ..lastRunUtc = DateTime.utc(2026, 11, 16, 6);
      final young =
          forecastStamp(src, nowUtc: DateTime.utc(2026, 11, 17, 11)); // 29 h
      expect(young.fetchedUtc, DateTime.utc(2026, 11, 17, 11));
      expect(young.staleSinceUtc, isNull);
      expect(young.runUtc, DateTime.utc(2026, 11, 16, 6));
      expect(forecastAgeFrom(young.fetchedUtc, young.runUtc),
          DateTime.utc(2026, 11, 16, 6));
    });

    test('the cache keeps the run and is usable 72 h after the run', () {
      final cache = ForecastCache(
          fetchedUtc: DateTime.utc(2026, 11, 17, 11),
          runUtc: DateTime.utc(2026, 11, 16, 6),
          lat: 52.1,
          lon: 5.1,
          steps: const []);
      final back = ForecastCache.fromJson(cache.toJson());
      expect(back.runUtc, DateTime.utc(2026, 11, 16, 6));
      expect(back.ageFromUtc, DateTime.utc(2026, 11, 16, 6));
      // 73 h after the run, 52 h after the fetch: no longer usable
      // (before: usable until 72 h after the fetch).
      withClock(Clock.fixed(DateTime.utc(2026, 11, 19, 7)), () {
        expect(back.isUsable, isFalse);
      });
      withClock(Clock.fixed(DateTime.utc(2026, 11, 19, 5)), () {
        expect(back.isUsable, isTrue);
      });
      // An old cache without a run: from the fetch, as before.
      final old = ForecastCache(
          fetchedUtc: DateTime.utc(2026, 11, 17, 11),
          lat: 52.1,
          lon: 5.1,
          steps: const []);
      expect(ForecastCache.fromJson(old.toJson()).runUtc, isNull);
      expect(old.ageFromUtc, DateTime.utc(2026, 11, 17, 11));
    });
  });

  group('S7 greyCheapWindows reads the day from fromUtc', () {
    const dayNight =
        Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
    Settings utrecht() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: true,
        panels: 10)
      ..contract = dayNight;

    test('read on Wednesday for Thursday 01:00: as read at that moment', () {
      final at = placeToUtc(DateTime(2026, 11, 19, 1));
      final atThatMoment = withClock(
          Clock.fixed(at), () => greyCheapWindows(utrecht(), 0));
      final ahead = withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 9))),
          () => greyCheapWindows(utrecht(), 0, fromUtc: at));
      expect(atThatMoment, isNotNull);
      expect(ahead, atThatMoment);
    });
  });

  group('dimension 1 low: a low sun is not lost on the world packs', () {
    test('direct light below 5 degrees of sun stays in the forecast', () {
      // 60 N, 21 June: the sun sets about 20:00 UTC at 10 E. Find an hour
      // with the mid-hour sun between 85 and 90 degrees of zenith.
      final day = DateTime.utc(2026, 6, 21);
      var k = 0;
      for (; k < 24; k++) {
        final z = solarPosition(
                day.add(Duration(hours: k, minutes: 30)), 60, 10)
            .zenithDeg;
        if (z > 85 && z < 90) break;
      }
      expect(k, lessThan(24));
      final cell = {
        'run': day.toIso8601String(),
        'first': day.toIso8601String(),
        'b': [for (var i = 0; i < 48; i++) i == k ? 30 : 0],
        'd': [for (var i = 0; i < 48; i++) i == k ? 20 : 0],
        't': [for (var i = 0; i < 48; i++) 150],
      };
      final steps =
          cellStepsRun(cell, 60, 10, nowUtc: day.add(const Duration(hours: 1)))
              .steps;
      expect(steps[k].ghi, 50);
      // First the 30 W/m² of direct light vanished, then (until 25 December
      // 2026) it counted as diffuse; now it shines on a panel that faces
      // it. Together it is always the 50 of the file.
      expect(steps[k].dni, greaterThan(100));
      final cosZ = meanCosZenith(
          steps[k].startUtc, const Duration(hours: 1), 60, 10);
      expect(steps[k].dni * cosZ + steps[k].dhi, closeTo(50, 1e-6));
    });
  });
}
