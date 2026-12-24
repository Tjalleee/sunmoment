// Advice quality, review of 27 October 2026: the yearly yardstick is the
// model's own typical year (checked against PVGIS 5.3), the dryer must heat
// in the sun, a second machine may start a little later with a whole-hour
// timer, chosen machines that do not fit are named, honest savings ranges,
// the dryer's kWh follow its program, and the incidence-angle loss.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/clear_share_towns.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 1, 15, h, m);

/// Hourly steps from 04:00 to 22:00 UTC with [kw] of AC power per hour.
({List<WeatherStep> steps, List<double> ac}) dayOf(double Function(int h) kw) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: utc(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 5,
        windMs: 2,
      ),
  ];
  return (steps: steps, ac: [for (var h = 4; h < 22; h++) kw(h)]);
}

DayPlan planOf(({List<WeatherStep> steps, List<double> ac}) day,
        List<Appliance> appliances) =>
    buildDayPlan(
      steps: day.steps,
      acKw: day.ac,
      appliances: appliances,
      someoneHome: true,
    );

Settings utrecht() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

void main() {
  setUpAll(() => usePlaceZone('UTC'));
  setUp(() => useLanguage(AppLanguage.nl));
  tearDownAll(() => usePlaceZone(null));

  group('the yearly yardstick', () {
    // With the clear-sky mix per town, as the app reads it at the start.
    setUpAll(() => useClearShareTowns(ClearShareTowns.parse(
        File('assets/clear_share.bin').readAsBytesSync())));
    tearDownAll(() => useClearShareTowns(null));
    // PVGIS 5.3 (SARAH3, 14% loss), kWh per kWp a year, fetched 26 October
    // 2026: south (north in Sydney) at 35°, and east + west at 35°.
    const pvgis = {
      'Utrecht': (52.09, 5.12, 1023.76, (817.27 + 808.06) / 2),
      'München': (48.14, 11.58, 1138.56, (892.72 + 890.23) / 2),
      // At the town's own place in the list (fetched 7 November 2026; at
      // 55.68, 12.57, on the coast, PVGIS gives 6.6% more).
      'København': (55.7, 12.6, 984.04, (766.45 + 764.81) / 2),
      'Lyon': (45.76, 4.84, 1288.68, (1011.95 + 1006.64) / 2),
      'Sydney': (-33.87, 151.21, 1559.3, (1252.14 + 1198.78) / 2),
    };
    for (final e in pvgis.entries) {
      final (lat, lon, best, eastWest) = e.value;
      test('entering what PVGIS expects gives about 1 in ${e.key}', () {
        final s = Settings(
            placeName: e.key,
            lat: lat,
            lon: lon,
            azimuthDeg: lat < 0 ? 0 : 180);
        s.yearlyKwh = best * s.totalKwp;
        // Before: 0.96 (Sydney) to 1.2, the clamp (forecasts 6-20% high).
        expect(s.computedCalibration(), closeTo(1.0, 0.07));
        final ew = Settings(
            placeName: e.key,
            lat: lat,
            lon: lon,
            azimuthDeg: 90,
            twoSided: true);
        ew.yearlyKwh = eastWest * ew.totalKwp;
        // The model reads east-west roofs a little high; Sydney's typical
        // year has sunnier mornings than afternoons.
        expect(ew.computedCalibration(), closeTo(0.97, 0.08));
      });
    }

    test('no floor: Copenhagen expects more than the old 750 kWh/kWp', () {
      final s = Settings(placeName: 'København', lat: 55.68, lon: 12.57);
      expect(s.expectedYearlyKwh() / s.totalKwp, greaterThan(950));
    });

    test('tilt and direction count, as in the forecast', () {
      Settings roof({double tilt = 35, double azimuth = 180}) => Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          tiltDeg: tilt,
          azimuthDeg: azimuth);
      final south = roof().expectedYearlyKwh();
      final flat = roof(tilt: 12).expectedYearlyKwh();
      final east = roof(azimuth: 90).expectedYearlyKwh();
      // PVGIS: 12° is 0.92 of 35°, east 0.80.
      expect(flat / south, closeTo(0.92, 0.04));
      expect(east / south, closeTo(0.80, 0.04));
    });

    test('a plug-in limit counts too', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          panels: 4,
          wpPerPanel: 450,
          plugInSolar: true);
      final free = Settings(
          placeName: 'Utrecht', lat: 52.09, lon: 5.12, panels: 4,
          wpPerPanel: 450);
      expect(s.expectedYearlyKwh(), lessThan(free.expectedYearlyKwh()));
    });

    test('the daily answers still count on top', () {
      final s = utrecht()..yearlyKwh = 3500;
      final before = s.computedCalibration();
      s.calibration = 0.95;
      expect(s.computedCalibration(), closeTo(before * 0.95, 1e-9));
    });

    test('a yearly yield sets the watchdog yardstick again, once', () {
      final s = utrecht();
      expect(s.baselineFingerprint, isNot(contains('k2')));
      s.yearlyKwh = 3500;
      expect(s.baselineFingerprint, endsWith('|k2'));
    });

    test('the clear share comes from the PVGIS grid', () {
      // Sunnier towards the Mediterranean, and some value anywhere.
      expect(clearShareAt(43.3, 5.4), greaterThan(clearShareAt(52.1, 5.1)));
      for (final (lat, lon) in [(0.0, -160.0), (-60.0, 0.0), (80.0, 0.0)]) {
        final v = clearShareAt(lat, lon);
        expect(v, inInclusiveRange(0.0, 1.2));
      }
    });
  });

  group('the dryer heats in the sun', () {
    test('only planned when it is done at most half an hour after the '
        'window', () {
      // Window 10:00-12:00: 150 minutes end at 12:30, fine.
      final fits = planOf(
          dayOf((h) => h >= 10 && h < 12 ? 3.0 : 0.0), [Appliance.dryer]);
      expect(fits.runs.single.startUtc, utc(10));
      // Window 10:00-11:00: it would heat until 12:30.
      final short = planOf(
          dayOf((h) => h >= 10 && h < 11 ? 3.0 : 0.0), [Appliance.dryer]);
      expect(short.runs, isEmpty);
      expect(short.skipped, {'wasdroger': SkipReason.heatsAfterSun});
      expect(short.noRoomInSun, ['wasdroger']);
    });

    test('after the washer: left out when the sun is gone by then', () {
      final s = utrecht()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..dryerSameAsWasher = true;
      // Before: the dryer at 11:00 in a window until 12:00, heating till
      // 13:30.
      final plan = planOf(
          dayOf((h) => h >= 8 && h < 12 ? 3.0 : 0.0), s.toAppliances());
      expect(plan.runs.map((r) => r.appliance.id), ['wasmachine']);
      expect(plan.skipped['wasdroger'], SkipReason.heatsAfterSun);
    });

    test('a short washer still only needs to start in the sun', () {
      final plan = planOf(dayOf((h) => h >= 10 && h < 11 ? 3.0 : 0.0),
          [Appliance.washer]);
      expect(plan.runs, hasLength(1));
    });

    test('a late washer does not push the dryer out of the window', () {
      final s = utrecht()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..dryerTimerStepMinutes = 30
        ..washerTimerStepMinutes = 30;
      final plan = planOf(
          dayOf((h) => h >= 8 && h < 14 ? 3.0 : 0.0), s.toAppliances());
      expect(plan.runs, hasLength(2));
      final windowEnd = plan.windowEndUtc!;
      // The washer starts an hour late: the dryer waits, but within limits.
      final late = staggeredRuns(plan, utc(9),
          started: {'wasmachine': utc(9)});
      final dryer =
          late.firstWhere((r) => r.run.appliance.id == 'wasdroger').run;
      expect(
          dryer.endUtc
              .isAfter(windowEnd.add(const Duration(minutes: 30))),
          isFalse);
    });
  });

  group('a short window with whole-hour timers', () {
    // Window 10:00-12:00 (3 kW); after it, 1.7 kW: 1.3 kW above the base
    // load, so 65% of a 2 kW heating phase still comes from the sun.
    final day = dayOf((h) => h >= 10 && h < 12
        ? 3.0
        : h == 12
            ? 1.7
            : 0.0);

    test('the dishwasher late in a short window: left out (review 6, §1.43)',
        () {
      // R3-C (review 6, §1.43, E-34): before, the dishwasher was planned
      // here because its first heating still got 65% sun. But it heats
      // again for the rinse and drying (over 60% of its kWh in the second
      // half), long after this window: now it needs 60% of the whole run
      // on the sun, as a run after the window does.
      final s = utrecht()..applianceIds = {'wasmachine', 'vaatwasser'};
      // Group L (round 3): the rule in the fixed order (washer first).
      debugPlanOrderOnly = true;
      final plan = planOf(day, s.toAppliances());
      debugPlanOrderOnly = false;
      expect(plan.windowEndUtc, utc(12));
      expect(plan.runs.map((r) => r.appliance.id), ['wasmachine']);
      expect(plan.skipped, {'vaatwasser': SkipReason.heatsAfterSun});
      // The other order fits both: the dishwasher at 10:00, not late.
      final both = planOf(day, s.toAppliances());
      expect(both.runs.map((r) => r.appliance.id),
          ['vaatwasser', 'wasmachine']);
      expect(both.runs.first.startUtc, utc(10));
    });

    test('not when most of its heating would be after the sun', () {
      final s = utrecht()..applianceIds = {'wasmachine', 'vaatwasser'};
      final dark = dayOf((h) => h >= 10 && h < 12 ? 3.0 : 0.0);
      final plan = planOf(dark, s.toAppliances());
      expect(plan.runs.map((r) => r.appliance.id), ['wasmachine']);
      expect(plan.skipped, {'vaatwasser': SkipReason.noRoom});
      expect(plan.noRoomInSun, ['vaatwasser']);
    });

    test('nobody home: the dryer is left out for that, not for the sun', () {
      final s = utrecht()..applianceIds = {'wasmachine', 'wasdroger'};
      final plan = buildDayPlan(
        steps: day.steps,
        acKw: day.ac,
        appliances: s.toAppliances(),
        someoneHome: false,
      );
      expect(plan.skipped, {'wasdroger': SkipReason.notHome});
      expect(plan.noRoomInSun, isEmpty);
    });
  });

  group('the line under the plan', () {
    test('in every language, today and tomorrow', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        // The screen joins the names with the language's own mark.
        final names = S.joinNames(['X', 'Y']);
        final today = S.pastNietInZon(names, isToday: true);
        final tomorrow = S.pastNietInZon(names, isToday: false);
        expect(today, contains(names));
        expect(today, isNot(tomorrow));
      }
      useLanguage(AppLanguage.nl);
      expect(S.pastNietInZon(S.applianceName('vaatwasser'), isToday: true),
          'Vandaag geen zonnig moment over voor: Vaatwasser.');
    });

    testWidgets('names the machines that do not fit', (t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await atRoofTime(7, 0, () async {
        final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
          timersConfirmed: true,
        );
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(settings: s, weather: _OneSunnyHour()),
        ));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        // R3-C (review 6, §1.44): one sunny hour is no weather for the
        // washing outside (five hours of daylight to come, and never in
        // the dark months): no tip to hang the laundry outside.
        expect(find.byKey(const ValueKey('tip_buiten_drogen')), findsNothing);
        // r5-g (review 5, §5.1): one line under the plan; this one is
        // behind "Meer details".
        expect(
            find.text('Vandaag geen zonnig moment over voor: Vaatwasser, Wasdroger.'),
            findsNothing);
        await t.tap(find.byKey(const ValueKey('meer_details')));
        await t.pumpAndSettle();
        // R3-C (§1.44): without the line-dry tip the dryer is named too.
        expect(
            find.text(
                'Vandaag geen zonnig moment over voor: Vaatwasser, Wasdroger.'),
            findsOneWidget);
      });
    });
  });

  group('savings ranges are honest', () {
    test('the low end rounds down, the high end to the nearest', () {
      int low(double v) => Strings.roundNicely(v, down: true);
      int high(double v) => Strings.roundNicely(v);
      // 50 kWh x the low gap: FI/EE 2.5, LU/LT 3.0, ES 3.5, CH/GR/NZ 7.5.
      expect([low(2.5), low(3.0), low(3.5), low(7.5)], [2, 3, 3, 7]);
      // NL/DE stay €10-70; BE (Wallonia) 13.5 no longer rounds up to 15.
      expect([low(11), low(10), low(13.5), low(27.5), low(175)],
          [10, 10, 10, 25, 170]);
      expect([high(66), high(61.6), high(165), high(17.6), high(1100)],
          [70, 60, 160, 20, 1100]);
    });

    test('in the text', () {
      expect(S.besparingFeit(Country.ch), contains('7⁠–⁠45'));
      expect(S.besparingFeit(Country.de), contains('10⁠–⁠70'));
    });
  });

  group('the sun log', () {
    test('the dryer\'s kWh follow its program', () {
      // Without the label's kWh (kDryerLabelKwh, on at the launch:
      // decision H1); with it 3.0 whatever the program
      // (invalshoeken_groep_l_test.dart).
      dryerLabelKwhEnabled = false;
      addTearDown(() => dryerLabelKwhEnabled = kDryerLabelKwh);
      expect(PlanContext.none.runKwh('wasdroger', const {}, 150), closeTo(2.0, 1e-9));
      expect(PlanContext.none.runKwh('wasdroger', const {}, 210), closeTo(2.8, 1e-9));
      expect((utrecht()..dryerProgramMinutes = 90).planContext().runKwh('wasdroger'),
          closeTo(1.2, 1e-9));
      expect(utrecht().planContext().runKwh('wasdroger'), closeTo(2.0, 1e-9));
      // An eco program heats less: washer and dishwasher stay the same.
      expect(PlanContext.none.runKwh('wasmachine'), 0.65);
      expect(PlanContext.none.runKwh('vaatwasser'), 0.9);
    });
  });

  group('incidence angle', () {
    test('glass reflects more light that comes in at a flat angle', () {
      expect(incidenceAngleModifier(1), 1.0);
      expect(incidenceAngleModifier(0.5), closeTo(0.95, 1e-9));
      expect(incidenceAngleModifier(0.02), 0);
      expect(incidenceAngleModifier(-0.3), 0);
    });

    test('the diffuse light by its own modifiers (Martin & Ruiz)', () {
      const sun = SolarPosition(zenithDeg: 60, azimuthDeg: 180);
      final poa = planeOfArrayIrradiance(
          ghi: 300,
          dni: 0,
          dhi: 300,
          sun: sun,
          tiltDeg: 35,
          planeAzimuthDeg: 90);
      final glass = diffuseAngleModifiers(35);
      expect(poa, closeTo(300 * (1 + cos(35 * pi / 180)) / 2 * glass.sky +
          300 * 0.2 * (1 - cos(35 * pi / 180)) / 2 * glass.ground, 1e-9));
    });
  });
}

/// One sunny hour today at noon on the roof's clock (Amsterdam), else dark:
/// room for one machine only.
class _OneSunnyHour implements WeatherSource {
  @override
  String get attribution => 'Testdata';

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    final d = roofToday();
    final noon = placeToUtc(DateTime(d.year, d.month, d.day, 12));
    final first = placeToUtc(DateTime(d.year, d.month, d.day));
    return [
      for (var h = 0; h < 24 * days; h++)
        () {
          final start = first.add(Duration(hours: h));
          final ghi = start == noon ? 800.0 : 0.0;
          return WeatherStep(
            startUtc: start,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: 0,
            dhi: ghi,
            temperatureC: 12,
            windMs: 3,
          );
        }(),
    ];
  }
}
