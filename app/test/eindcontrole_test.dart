// Regression tests for the findings of the end-to-end review of October 2026
// (internal notes). Each test failed on the code before the fix.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'helpers_settings.dart';
import 'helpers_clock.dart';

List<WeatherStep> sunnyDay(DateTime date) => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: date.add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: h >= 6 && h <= 17 ? 700.0 : 0.0,
          dni: h >= 6 && h <= 17 ? 770.0 : 0.0,
          dhi: h >= 6 && h <= 17 ? 175.0 : 0.0,
          temperatureC: 15,
          windMs: 2,
        ),
    ];

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  group('sunrise and sunset hours', () {
    test('a few W/m² with the sun at the horizon is no direct beam', () {
      final s = erbsSplit(4, 89.9);
      expect(s.dni, 0);
      expect(s.dhi, 4);
    });

    test('an overcast January day never gets a sunny window at sunset', () {
      // Utrecht, 1 Jan 2027, overcast: 5–55 W/m² all day, 4 W/m² in the
      // last hour before sunset (16:37 local).
      const solar = {
        8: 0.005, 9: 0.015, 10: 0.03, 11: 0.045, 12: 0.055,
        13: 0.05, 14: 0.035, 15: 0.02, 16: 0.004,
      };
      final records = [
        for (var h = 0; h < 24; h++)
          {
            'timestamp': DateTime.utc(2027, 1, 1, h).toIso8601String(),
            'solar': solar[h] ?? 0.0,
            'temperature': 4.0,
            'wind_speed': 10.0,
          }
      ];
      final steps =
          parseBrightSky(jsonEncode({'weather': records}), 52.1, 5.1);
      for (final azimuth in [90.0, 180.0, 270.0]) {
        final system = PvSystem(planes: [
          RoofPlane(azimuthDeg: azimuth, tiltDeg: 35, kwp: 4.3),
        ]);
        final ac = acPowerSeries(system, steps, 52.1, 5.1);
        expect(ac.reduce((a, b) => a > b ? a : b), lessThan(0.5),
            reason: 'azimuth $azimuth');
        final plan = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: system.ratedAcKw,
        );
        expect(plan.verdict, DayVerdict.weinigZon, reason: 'azimuth $azimuth');
      }
    });
  });

  group('zonwekker', () {
    final steps = sunnyDay(DateTime.utc(2027, 4, 10));
    final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)],
    );
    DayPlan plan(List<Appliance> appliances, {required bool someoneHome}) =>
        buildDayPlan(
          steps: steps,
          acKw: acPowerSeries(system, steps, 52.1, 5.1),
          appliances: appliances,
          someoneHome: someoneHome,
          anchorEndUtc: DateTime.utc(2027, 4, 10, 15), // home at 17:00 CEST
          capacityKw: system.ratedAcKw,
        );

    test('the laundry, not the dishes, is ready when you come home', () {
      final p = plan(const [Appliance.washer, Appliance.dishwasher],
          someoneHome: false);
      expect(p.anchoredRun!.appliance.id, 'wasmachine');
      final washer =
          p.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      final dishes =
          p.runs.firstWhere((r) => r.appliance.id == 'vaatwasser');
      expect(washer.endUtc.isAfter(DateTime.utc(2027, 4, 10, 15)), isFalse);
      expect(DateTime.utc(2027, 4, 10, 15).difference(washer.endUtc),
          lessThan(const Duration(hours: 1)));
      expect(dishes.startUtc.isBefore(washer.startUtc), isTrue);
    });

    test('the dryer never runs before you are home', () {
      final p = plan(
          const [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
          someoneHome: true);
      final dryer = p.runs.where((r) => r.appliance.id == 'wasdroger');
      for (final r in dryer) {
        expect(r.startUtc.isBefore(DateTime.utc(2027, 4, 10, 15)), isFalse);
      }
      expect(p.anchoredRun!.appliance.id, 'wasmachine');
    });
  });

  group('calibration', () {
    test('answers count on top of last year\'s yield', () {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, yearlyKwh: 3500);
      final before = s.toPvSystem().calibration;
      s.calibration = s.calibration * 0.95;
      expect(s.toPvSystem().calibration, closeTo(before * 0.95, 1e-9));
    });

    test('the answered day survives a restart', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..calibrationAnsweredDay = '2027-04-10';
      expect(Settings.fromJson(s.toJson()).calibrationAnsweredDay,
          '2027-04-10');
    });
  });

  group('timer reach', () {
    final now = DateTime.utc(2027, 4, 10, 5, 30); // 07:30 CEST
    PlannedRun run(TimerKind kind) => PlannedRun(
          appliance: Appliance(
            id: 'wasmachine',
            peakKw: 2,
            programDuration: const Duration(hours: 2),
            peakDuration: const Duration(minutes: 12),
            timerKind: kind,
            maxTimerAhead: const Duration(hours: 3),
          ),
          startUtc: DateTime.utc(2027, 4, 10, 11, 30), // 13:30 CEST
        );

    test('says from when the timer reaches, instead of "tomorrow morning"',
        () {
      final ready = timerInstruction(run(TimerKind.readyIn), now);
      expect(ready.beyondTimerRange, isTrue);
      // Ready at 15:30 CEST, 3 h reach: settable from 12:30 CEST.
      expect(ready.settableFromUtc, DateTime.utc(2027, 4, 10, 10, 30));
      final start = timerInstruction(run(TimerKind.startIn), now);
      expect(start.settableFromUtc, DateTime.utc(2027, 4, 10, 8, 30));
      expect(S.timerVanaf('12:30', morgen: false), contains('vanaf 12:30'));
      expect(S.timerVanaf('12:30', morgen: false), isNot(contains('ochtend')));
    });

    test('an end-time timer has a reach too', () {
      final end = timerInstruction(run(TimerKind.endTime), now);
      expect(end.beyondTimerRange, isTrue);
      final inReach = timerInstruction(
          run(TimerKind.endTime), DateTime.utc(2027, 4, 10, 11));
      expect(inReach.beyondTimerRange, isFalse);
    });
  });

  test('a clear sky on a "little sun" day is not "top conditions"', () {
    expect(explanationFor(ExplanationKind.clearCool, lowSun: true),
        ExplanationKind.clearLowSun);
    expect(explanationFor(ExplanationKind.clearCool, lowSun: false),
        ExplanationKind.clearCool);
    for (final l in AppLanguage.values) {
      expect(Strings.of(l).uitleg(ExplanationKind.clearLowSun, 0, isToday: true),
          isNot(contains('top')));
    }
  });

  // GROUP-R (angle 175): this test had lost its body when its two texts
  // went away (it passed without checking anything). The count of panels
  // is the singular form that is still on screen.
  test('one panel is written in the singular, two in the plural', () {
    expect(Strings.of(AppLanguage.nl).panelenAantal(1), '1 paneel');
    expect(Strings.of(AppLanguage.nl).panelenAantal(2), '2 panelen');
    expect(Strings.of(AppLanguage.de).panelenAantal(1), '1 Modul');
    expect(Strings.of(AppLanguage.de).panelenAantal(2), '2 Module');
    expect(Strings.of(AppLanguage.en).panelenAantal(1), '1 panel');
    expect(Strings.of(AppLanguage.en).panelenAantal(2), '2 panels');
  });

  // Pinned in the morning on the roof's clock: there is a run to log.
  // On a fixed ordinary day. Today's one box gives the day to a single
  // card (card_budget.dart); on a dated day another card has it before
  // the run is marked (the winter card in winter, the end of net metering
  // in its last month, "Salderen is gestopt" after it), and the week card
  // then rightly waits until tomorrow. On the real date this failed from
  // December 2026 on. This test is about the week line itself.
  testWidgets('"Gedaan" updates the Zonweek line at once', (tester) => atRoofTime(8, 0, date: DateTime(2027, 5, 20), () async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final now = roofToday();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: Settings(
            placeName: 'Utrecht', lat: 52.1, lon: 5.1,
            applianceIds: {'wasmachine'}),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: const [1.0, 1.0]),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    // Nothing done this week: the line stays away until there is.
    expect(find.text(S.zonweek(0)), findsNothing);
    // The washer's timer is set now: "Timer gezet".
    await tester.tap(find.byWidgetPredicate((w) =>
        w is Text && (w.data == S.gedaan || w.data == S.timerGezet)).first);
    await settle();
    expect(find.text(S.zonweek(0)), findsNothing);
    expect(find.text(S.zonweek(1)), findsOneWidget);
  }));

  group('dishwasher timer', () {
    test('defaults to the washing machine\'s timer, also after an upgrade', () {
      final old = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'washerTimerKind': 'startIn', 'timerMaxAheadHours': 9,
      });
      final dish =
          old.toAppliances().firstWhere((a) => a.id == 'vaatwasser');
      expect(dish.timerKind, TimerKind.startIn);
      expect(dish.maxTimerAhead, const Duration(hours: 9));
    });

    test('can differ from the washing machine', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..washerTimerKind = TimerKind.readyIn
        ..dishwasherTimerKind = TimerKind.startIn
        ..dishwasherMaxAheadHours = 24;
      final again = Settings.fromJson(s.toJson());
      final apps = {for (final a in again.toAppliances()) a.id: a};
      expect(apps['wasmachine']!.timerKind, TimerKind.readyIn);
      expect(apps['vaatwasser']!.timerKind, TimerKind.startIn);
      expect(apps['vaatwasser']!.maxTimerAhead, const Duration(hours: 24));
    });

    testWidgets('settings can change appliances and their timers', (t) async {
      t.view.physicalSize = const Size(1080, 14000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s),
      ));
      await openSettingsGroups(t);
      await t.ensureVisible(find.text(S.wasdroger));
      await t.pump();
      await t.tap(find.text(S.wasdroger));
      await t.pump();
      expect(s.applianceIds, contains('wasdroger'));
      // The dishwasher follows the washer until told otherwise.
      await t.ensureVisible(find.text(S.zelfdeTimerVaatwasser));
      await t.pump();
      await t.tap(find.text(S.zelfdeTimerVaatwasser));
      // Its question opens in 300 ms.
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text(S.timerVraagVaatwasser), findsOneWidget);
      // The dishwasher's own chips (the dryer has a timer row too now).
      final startOver = find.descendant(
          of: find.ancestor(
              of: find.text(S.timerVraagVaatwasser),
              matching: find.byType(TimerFields)),
          matching: find.text(S.timerStartOver));
      await t.ensureVisible(startOver);
      await t.pump();
      await t.tap(startOver);
      await t.pump();
      expect(s.dishwasherTimerKind, TimerKind.startIn);
      expect(s.washerTimerKind, TimerKind.readyIn);
      // The dryer: "Klaar in" by default, or the washing machine's.
      expect(s.dryerTimerKind, TimerKind.readyIn);
      await t.ensureVisible(find.text(S.zelfdeTimerDroger));
      await t.pump();
      await t.tap(find.text(S.zelfdeTimerDroger));
      await t.pump();
      expect(s.dryerSameAsWasher, isTrue);
      expect(find.text(S.timerVraagDroger), findsNothing);
      await t.enterText(
          find.descendant(
              of: find.widgetWithText(LabelAbove, S.jaarOpbrengstKort),
              matching: find.byType(TextField)), '3800');
      expect(s.yearlyKwh, 3800);
      await t.scrollUntilVisible(find.text(S.privacyBronnen), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(S.privacyBronnen), findsOneWidget);
    });
  });

  testWidgets('the chart survives the largest system font', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final now = roofToday();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2.0)),
        child: child!,
      ),
      home: TodayScreen(
        settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day)),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
  });

  test('the widget can say the forecast is from yesterday', () async {
    SharedPreferences.setMockInitialValues({});
    await saveWidgetDays(
        today: null, tomorrow: null, nowLocal: DateTime(2026, 12, 15, 5, 23));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_updated'), 'bijgewerkt 05:23');
    expect(prefs.getString('zn_updated_yday'), 'bijgewerkt gisteren 05:23');
    expect(prefs.getString('zn_updated_day_end'),
        '${placeToUtc(DateTime(2026, 12, 16)).millisecondsSinceEpoch}');
  });

  test('the widget closes when the trial ends, not at the next run',
      () async {
    SharedPreferences.setMockInitialValues({});
    final day = WidgetDay(
        titleBefore: 'Morgen zonnig',
        titleOnDay: 'Vandaag zonnig',
        line: 'Wasmachine 10:00',
        dayStartUtc: DateTime.utc(2026, 12, 14, 23),
        untilUtc: DateTime.utc(2026, 12, 15, 15));
    final lock = DateTime.utc(2026, 12, 15, 13);
    await saveWidgetDays(
        today: day,
        tomorrow: null,
        nowLocal: DateTime(2026, 12, 15, 5, 23),
        lockAtUtc: lock);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_today_until'), '${lock.millisecondsSinceEpoch}');
    expect(prefs.getString('zn_stale'), S.widgetProefVoorbij);
    // Bought (no lock): the day runs to its own end.
    await saveWidgetDays(
        today: day, tomorrow: null, nowLocal: DateTime(2026, 12, 15, 5, 23));
    expect(prefs.getString('zn_today_until'),
        '${day.untilUtc.millisecondsSinceEpoch}');
    expect(prefs.getString('zn_stale'), S.widgetOud);
  });

  group('second review', () {
    final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)],
    );
    // Sun only from 14:00 to 19:00 UTC (16:00–21:00 CEST).
    final late = [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: DateTime.utc(2027, 4, 10, h),
          duration: const Duration(hours: 1),
          ghi: h >= 14 && h <= 18 ? 700.0 : 0.0,
          dni: h >= 14 && h <= 18 ? 770.0 : 0.0,
          dhi: h >= 14 && h <= 18 ? 175.0 : 0.0,
          temperatureC: 15,
          windMs: 2,
        ),
    ];
    DayPlan plan(List<WeatherStep> steps, List<Appliance> apps,
            {required bool home, DateTime? anchor}) =>
        buildDayPlan(
          steps: steps,
          acKw: acPowerSeries(system, steps, 52.1, 5.1),
          appliances: apps,
          someoneHome: home,
          anchorEndUtc: anchor,
          capacityKw: system.ratedAcKw,
        );

    test('the dryer never starts before or with the washing machine', () {
      final p = plan(late,
          const [Appliance.washer, Appliance.dishwasher, Appliance.dryer],
          home: true, anchor: DateTime.utc(2027, 4, 10, 14));
      final starts = {for (final r in p.runs) r.appliance.id: r.startUtc};
      if (starts.containsKey('wasdroger')) {
        expect(starts['wasdroger']!.isAfter(starts['wasmachine']!), isTrue);
        expect(starts['wasdroger'], isNot(starts['vaatwasser']));
      }
      expect(p.anchoredRun!.appliance.id, 'wasmachine');
    });

    test('a short window keeps the laundry, not the dishes', () {
      final short = [
        for (var h = 4; h < 22; h++)
          WeatherStep(
            startUtc: DateTime.utc(2027, 4, 10, h),
            duration: const Duration(hours: 1),
            ghi: h == 12 ? 800.0 : (h == 11 || h == 13 ? 250.0 : 0.0),
            dni: h == 12 ? 880.0 : (h == 11 || h == 13 ? 200.0 : 0.0),
            dhi: h == 12 ? 200.0 : (h == 11 || h == 13 ? 120.0 : 0.0),
            temperatureC: 15,
            windMs: 2,
          ),
      ];
      final p = plan(short, const [Appliance.washer, Appliance.dishwasher],
          home: false, anchor: DateTime.utc(2027, 4, 10, 15));
      expect(p.runs.map((r) => r.appliance.id), contains('wasmachine'));
      expect(p.anchoredRun?.appliance.id, 'wasmachine');
    });

    test('nobody home but a zonwekker: the dryer runs once you are home', () {
      final sunny = sunnyDay(DateTime.utc(2027, 4, 10));
      final p = plan(sunny, const [Appliance.washer, Appliance.dryer],
          home: false, anchor: DateTime.utc(2027, 4, 10, 13));
      final dryer = p.runs.where((r) => r.appliance.id == 'wasdroger');
      expect(dryer, hasLength(1));
      expect(dryer.single.startUtc.isBefore(DateTime.utc(2027, 4, 10, 13)),
          isFalse);
    });

    test('"3.500" is three and a half thousand kWh', () {
      expect(parseYearlyKwh('3.500'), 3500);
      expect(parseYearlyKwh('3,500'), 3500);
      expect(parseYearlyKwh(' 3500 '), 3500);
      // P024-4: the Swiss way, with a straight or curly apostrophe.
      expect(parseYearlyKwh("3'500"), 3500);
      expect(parseYearlyKwh('3\u2019500'), 3500);
      expect(parseYearlyKwh("3'500 kWh"), 3500);
      expect(parseYearlyKwh("35'00"), isNull);
      expect(parseYearlyKwh('12.345'), 12345);
      expect(parseYearlyKwh('4200,5'), 4200.5);
      expect(parseYearlyKwh('3,5'), isNull);
      expect(parseYearlyKwh(''), isNull);
    });

    test('an old, drifted calibration does not stack on the yearly yield', () {
      final old = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'yearlyKwh': 3655, 'calibration': 0.6,
      });
      expect(old.calibration, 1.0);
      final fresh = Settings.fromJson(
          (Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, yearlyKwh: 3655)
                ..calibration = 0.9)
              .toJson());
      expect(fresh.calibration, 0.9);
    });

    testWidgets('switching plug-in solar off again restores the panels',
        (t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 10);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s),
      ));
      await openSettingsGroups(t);
      await t.tap(find.text(S.alleenStekker));
      await t.pump();
      expect(s.panels, 2);
      await t.tap(find.text(S.panelenOpDak));
      await t.pump();
      expect(s.panels, 10);
    });
  });
}
