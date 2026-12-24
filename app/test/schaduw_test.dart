// Group "schaduw" (internal notes §2 and §6): MG
// seasonal shade (core/pv_system.dart ShadeSky, flag kSeasonalShade) and
// E14 with MG proposal 2, the battery's charging sentence with a feed-in
// limit (core/export_limit_charge.dart, flag kExportLimitBattery).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/schaduw_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/export_limit_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/battery_line.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

const _lat = 52.09, _lon = 5.12;

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: _lat, lon: _lon);

/// The share of the hour from [h]:00 on [day] (roof's clock) in the shade.
double _hour(RoofShade s, DateTime day, int h) => s.fractionOf(
    placeToUtc(DateTime(day.year, day.month, day.day, h)),
    const Duration(hours: 1));

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    seasonalShadeEnabled = kSeasonalShade;
    exportLimitBatteryEnabled = kExportLimitBattery;
  });
  tearDown(() {
    seasonalShadeEnabled = kSeasonalShade;
    exportLimitBatteryEnabled = kExportLimitBattery;
  });

  group('MG: shade that moves with the season', () {
    final dec = DateTime(2026, 12, 1), june = DateTime(2027, 6, 21);
    RoofShade shade({int? until, int? from}) => RoofShade(
        untilMin: until,
        fromMin: from,
        sky: ShadeSky.of(
            lat: _lat,
            lon: _lon,
            untilMin: until,
            untilOn: until == null ? null : '2026-12-01',
            fromMin: from,
            fromOn: from == null ? null : '2026-12-01'));

    test('on the day it was filled in, the clock time holds', () {
      final s = shade(until: 11 * 60, from: 15 * 60);
      expect(s.sky, isNotNull);
      final clock = RoofShade(untilMin: 11 * 60, fromMin: 15 * 60);
      for (var h = 9; h <= 16; h++) {
        expect(_hour(s, dec, h), closeTo(_hour(clock, dec, h), 1 / 12 + 1e-9),
            reason: 'hour $h');
      }
      expect(_hour(s, dec, 10), 1.0);
      expect(_hour(s, dec, 12), 0.0);
      expect(_hour(s, dec, 15), 1.0);
    });

    test('a winter morning time ends earlier in June', () {
      final s = shade(until: 11 * 60);
      // The December sun at 11:00 stands about 12 degrees high: in June
      // the sun is that high long before 10:00.
      expect(_hour(s, june, 10), 0.0);
      expect(_hour(s, june, 9), 0.0);
      // Very early, low in the east, still behind the obstacle.
      final early = placeToUtc(DateTime(june.year, june.month, june.day, 6));
      final sun = solarPosition(early, _lat, _lon);
      expect(sun.isUp, isTrue);
      expect(
          s.fractionOf(early, const Duration(minutes: 15)), greaterThan(0.5));
      // The clock rule would shade all of it until 11:00.
      expect(_hour(const RoofShade(untilMin: 660), june, 10), 1.0);
    });

    test('a winter evening time starts later in June', () {
      final s = shade(from: 16 * 60);
      expect(_hour(s, june, 16), 0.0);
      expect(_hour(s, june, 18), 0.0);
      // Only once the June sun is as low as the December sun at 16:00.
      final late =
          placeToUtc(DateTime(june.year, june.month, june.day, 21, 45));
      expect(solarPosition(late, _lat, _lon).elevationDeg,
          lessThan(s.sky!.fromElev!));
      expect(s.fractionOf(late, const Duration(minutes: 10)), 1.0);
    });

    test('a time past noon keeps only the direction', () {
      final s = shade(until: 14 * 60);
      expect(s.sky!.untilElev, isNull);
      expect(_hour(s, dec, 13), 1.0);
      expect(_hour(s, dec, 14), 0.0);
    });

    test('no conversion without a day, near the equator or the poles', () {
      expect(
          ShadeSky.of(lat: _lat, lon: _lon, untilMin: 600, untilOn: null),
          isNull);
      expect(
          ShadeSky.of(
              lat: 10, lon: _lon, untilMin: 600, untilOn: '2026-12-01'),
          isNull);
      expect(
          ShadeSky.of(
              lat: 70, lon: _lon, untilMin: 600, untilOn: '2026-12-01'),
          isNull);
      // The sun below the horizon at that time: the clock stays.
      expect(
          ShadeSky.of(lat: _lat, lon: _lon, fromMin: 21 * 60, fromOn: '2026-12-01'),
          isNull);
    });

    test('the southern hemisphere counts the morning from the north', () {
      const lat = -33.9, lon = 151.2; // Sydney
      usePlaceZone('Australia/Sydney');
      final sky = ShadeSky.of(
          lat: lat, lon: lon, untilMin: 9 * 60, untilOn: '2027-06-21');
      expect(sky, isNotNull);
      expect(sky!.untilAlong, lessThan(0));
      expect(ShadeSky.alongOf(90, lat), -90);
      expect(ShadeSky.alongOf(270, lat), 90);
      expect(ShadeSky.alongOf(90, _lat), -90);
    });

    test('settings keep the day per time, also with the switch off', () {
      seasonalShadeEnabled = false;
      final s = _utrecht();
      s.setShade(11 * 60, null, dec);
      expect(s.shadeUntilOn, '2026-12-01');
      expect(s.shadeFromOn, isNull);
      expect(s.roofShade!.sky, isNull);
      // Only the time that changed gets the new day.
      s.setShade(11 * 60, 16 * 60, DateTime(2027, 3, 1));
      expect(s.shadeUntilOn, '2026-12-01');
      expect(s.shadeFromOn, '2027-03-01');
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.shadeUntilOn, '2026-12-01');
      expect(back.shadeFromOn, '2027-03-01');
      final j = s.toJson()
        ..['shade'] = {'until': 600, 'untilOn': 'gisteren'};
      expect(Settings.fromJson(j).shadeUntilOn, isNull);
      // Cleared: no day left.
      s.setShade(null, null, dec);
      expect(s.shadeUntilOn, isNull);
      expect(s.shadeFromOn, isNull);
    });

    test('the switch changes the forecast, not the learned yardstick', () {
      final s = _utrecht()..setShade(11 * 60, null, dec);
      seasonalShadeEnabled = false;
      final off = s.baselineFingerprint;
      final offYear = s.expectedYearlyKwh();
      seasonalShadeEnabled = true;
      expect(s.roofShade!.sky, isNotNull);
      expect(s.baselineFingerprint, off);
      // Less shade in the summer months: the year gives more.
      expect(s.expectedYearlyKwh(), greaterThan(offYear));
    });

    test('a move forgets the days with the times', () {
      final s = _utrecht()
        ..setShade(600, 960, dec)
        ..exportLimitW = 4000;
      samePanelsNewPlace(s);
      expect(s.shadeUntilOn, isNull);
      expect(s.shadeFromOn, isNull);
      expect(s.exportLimitW, isNull);
    });

    testWidgets('the explanation says it when on', (t) async {
      Future<void> pump(bool seasonal) => t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ShadeFields(
                  untilMin: 600,
                  fromMin: null,
                  seasonal: seasonal,
                  onChanged: (_, _) {}))));
      await pump(false);
      expect(find.text(S.schaduwUitleg), findsOneWidget);
      await pump(true);
      expect(find.text(S.schaduwUitlegSeizoen), findsOneWidget);
      expect(find.text(S.schaduwUitleg), findsNothing);
    });
  });

  group('E14: charging later with a feed-in limit', () {
    final day = DateTime(2026, 6, 10);
    DateTime at(int h, [int m = 0]) =>
        placeToUtc(DateTime(day.year, day.month, day.day, h, m));

    BatteryDay hand(List<BatterySpare> spare, Battery b) => BatteryDay(
        day: day,
        battery: b,
        startKwh: 0,
        startFrom: BatteryStart.assumedEmpty,
        chargedKwh: 0,
        sunEndUtc: null,
        sunsetKwh: 0,
        runs: const [],
        runBatteryKwh: const {},
        runSavedKwh: const {},
        houseEveningKwh: 0,
        emptyAtUtc: null,
        eveningHours: 0,
        untilMorning: false,
        carFromBatteryKwh: 0,
        endKwh: 0,
        spare: spare);

    test('the sum by hand', () {
      // 2 kWh usable, no power limit; limit 2 kW. Charging at once fills
      // it at 11:30, and 12:00–12:30 loses 0.5 kWh above the limit;
      // from 11:00 it keeps all of it.
      const b = Battery(capacityKwh: 2, usablePct: 100, powerKw: 10);
      final spare = <BatterySpare>[
        (atUtc: at(10), kw: 1, socKwh: 0),
        (atUtc: at(10, 30), kw: 1, socKwh: 0.5),
        (atUtc: at(11), kw: 3, socKwh: 1),
        (atUtc: at(11, 30), kw: 3, socKwh: 2),
        (atUtc: at(12), kw: 1, socKwh: 2),
        (atUtc: at(12, 30), kw: 1, socKwh: 2),
      ];
      final a = limitChargeStart(hand(spare, b), 2)!;
      expect(a.startUtc, at(11));
      expect(a.keptKwh, closeTo(0.5, 1e-9));
      // Never above the limit, no limit, or nothing to gain: no sentence.
      expect(limitChargeStart(hand(spare, b), 3), isNull);
      expect(limitChargeStart(hand(spare, b), 0), isNull);
      expect(limitChargeStart(hand(const [], b), 2), isNull);
      // A big battery takes it all anyway.
      const big = Battery(capacityKwh: 20, usablePct: 100, powerKw: 10);
      expect(limitChargeStart(hand(spare, big), 2), isNull);
    });

    // Review (Dec 2026): a start after the first half hour above the
    // limit is tried too, when the bigger peak comes later.
    test('a start after the first half hour above the limit', () {
      const b = Battery(capacityKwh: 1, usablePct: 100, powerKw: 10);
      final spare = <BatterySpare>[
        (atUtc: at(10), kw: 2.2, socKwh: 0),
        (atUtc: at(10, 30), kw: 2.2, socKwh: 1),
        (atUtc: at(11), kw: 4, socKwh: 1),
        (atUtc: at(11, 30), kw: 4, socKwh: 1),
        (atUtc: at(12), kw: 1, socKwh: 1),
      ];
      final a = limitChargeStart(hand(spare, b), 2)!;
      expect(a.startUtc, at(11));
      expect(a.keptKwh, closeTo(0.9, 1e-9));
    });

    test('a real estimate: a sunny June day and a 4.5 kWh battery', () {
      // A roof that gives up to 6 kW, hour by hour.
      const kw = [0, 0, 0, 0, 0, 0, 0, 0.3, 1.0, 2.0, 3.5, 5.0, 6.0, 6.0, 5.0,
        3.5, 2.0, 1.0, 0.3, 0, 0, 0, 0, 0];
      final steps = [
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: at(h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 15,
              windMs: 2)
      ];
      final ac = [for (final v in kw) v.toDouble()];
      final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
      final d = (
        day: day,
        steps: steps,
        acKw: ac,
        plan: DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at(10),
          windowEndUtc: at(16),
          maxSurplusKw: 6,
          runs: const [],
          gain: SunGain(sun, day, const []),
        ),
        someoneHome: true,
        homeEvening: true,
      );
      const b = Battery(capacityKwh: 5, usablePct: 90, powerKw: 3);
      final est = simulateBatteryDay(b, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(est.spare, isNotEmpty);
      final a = limitChargeStart(est, 3)!;
      expect(a.startUtc.isAfter(est.spare.first.atUtc), isTrue);
      expect(a.startUtc.isAfter(at(12)), isFalse);
      expect(a.keptKwh, greaterThanOrEqualTo(kLimitChargeMinKwh));
      // The day's other copies keep it.
      expect(est.asMoved().spare, est.spare);
      expect(est.withoutRuns({'x'}).spare, est.spare);

      final plan = d.plan.withBattery(est);
      final time = clockAt(a.startUtc);
      final winst = S.accuLaadPasWinst(S.decimalShort(a.keptKwh), '3000');
      // Tomorrow: always; today only while the time is still ahead.
      expect(BatteryPlanLine.timingText(plan, isToday: false, limitKw: 3),
          [S.accuLaadPasMorgen(time), winst].join(S.zinTussen));
      withClock(Clock.fixed(at(6)), () {
        expect(BatteryPlanLine.timingText(plan, limitKw: 3),
            [S.accuLaadPas(time), winst].join(S.zinTussen));
      });
      withClock(Clock.fixed(at(15)), () {
        expect(BatteryPlanLine.timingText(plan, limitKw: 3),
            isNot(startsWith(S.accuLaadPas(time))));
      });
      // Without a limit, or for the plug-in battery: as before.
      expect(BatteryPlanLine.timingText(plan, isToday: false),
          isNot(S.accuLaadPasMorgen(time)));
      expect(
          BatteryPlanLine.timingText(plan,
              isToday: false, limitKw: 3, plug: true),
          isNot(S.accuLaadPasMorgen(time)));
    });

    test('stored, in the registry, and bad values ignored', () {
      final s = _utrecht()..exportLimitW = 4200;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.exportLimitW, 4200);
      expect(settingsKeyInfo['exportLimitW'], isNotNull);
      final j = s.toJson()..['exportLimitW'] = 5;
      expect(Settings.fromJson(j).exportLimitW, isNull);
      expect(_utrecht().toJson().containsKey('exportLimitW'), isFalse);
    });

    test('every language has the texts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.schaduwUitlegSeizoen, isNotEmpty);
        expect(S.terugleverGrens, isNotEmpty);
        expect(S.terugleverGrensUitleg, isNotEmpty);
        expect(S.accuLaadPas('11:00'), contains('11:00'));
        expect(S.accuLaadPasMorgen('11:00'), contains('11:00'));
        expect(S.accuLaadPas('11:00'), isNot(S.accuLaadPasMorgen('11:00')));
      }
      useLanguage(AppLanguage.nl);
    });

    testWidgets('the field only with the switch on', (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      Future<void> open(Settings s) async {
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('nl')],
            locale: const Locale('nl'),
            home: SettingsScreen(settings: s)));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        await openPart(t, 'groep2');
        await t.pumpAndSettle();
        await t.ensureVisible(find.byKey(const ValueKey('panelen_details')));
        await t.tap(find.byKey(const ValueKey('panelen_details')));
        await t.pumpAndSettle();
        final more = find.byKey(const ValueKey('thuisbatterij_details'));
        await t.ensureVisible(more);
        await t.pumpAndSettle();
        await t.tap(more);
        await t.pumpAndSettle();
      }

      Settings home() => _utrecht()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      // Tester gamma (30 Nov 2026): with kExportLimitPlan on the field is
      // under the panels instead (gamma_settings_test); here the battery's
      // own place.
      exportLimitPlanEnabled = false;
      addTearDown(() => exportLimitPlanEnabled = kExportLimitPlan);
      exportLimitBatteryEnabled = false;
      await open(home());
      expect(find.byKey(const ValueKey('detail_avond')), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_teruglevergrens')),
          findsNothing);
      exportLimitBatteryEnabled = true;
      await t.pumpWidget(const SizedBox());
      await open(home());
      expect(find.byKey(const ValueKey('detail_teruglevergrens')),
          findsOneWidget);
      expect(find.text(S.terugleverGrens), findsOneWidget);
    });
  });
}
