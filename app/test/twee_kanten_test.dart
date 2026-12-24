// Two roof sides with their own direction and panel split, and the
// plug-in battery's own note (17 October 2026).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_settings.dart';
import 'helpers_clock.dart';
import 'helpers_start.dart';

Settings roof({
  int panels = 12,
  double azimuth = 90,
  bool twoSided = true,
  double? azimuth2,
  int? panels2,
}) =>
    Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      panels: panels,
      azimuthDeg: azimuth,
      twoSided: twoSided,
      azimuth2Deg: azimuth2,
      panelsSide2: panels2,
      yearlyKwh: 3500,
    );

/// The fingerprint as builds before this change wrote it.
String oldFingerprint(Settings s) =>
    '${s.yearlyKwh}|${s.panels}|${s.wpPerPanel}|${s.azimuthDeg}|'
    '${s.twoSided}|${s.tiltDeg}|${s.plugInSolar}|${s.lat}|${s.lon}'
    // Since the yardstick became the model's own typical year (27 October
    // 2026), a roof with a yearly yield gets it set again once.
    '${s.yearlyKwh == null ? '' : '|k2'}';

void setUpPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget wrap(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('existing users see no change', () {
    test('an even split: same roof, same yardstick', () {
      final s = roof(); // east + west, as saved before: no new fields
      final planes = s.toPvSystem().planes;
      expect(planes.map((p) => p.azimuthDeg), [90, 270]);
      expect(planes.map((p) => p.kwp), [s.totalKwp / 2, s.totalKwp / 2]);
      expect(s.baselineFingerprint, oldFingerprint(s));
      // The yardstick is the model's own typical year for both sides.
      final expected = typicalYearKwh(
          PvSystem(planes: s.toPvSystem().planes), s.lat, s.lon);
      expect(s.expectedYearlyKwh(), closeTo(expected, 1e-6));
      expect(s.computedCalibration(),
          closeTo((3500 / expected).clamp(0.6, 1.2), 1e-9));
    });

    test('one side: nothing about a second side counts', () {
      final s = roof(twoSided: false, azimuth2: 270, panels2: 3);
      expect(s.toPvSystem().planes.single.kwp, s.totalKwp);
      expect(s.baselineFingerprint, oldFingerprint(s));
    });

    test('an odd split gets whole panels, and the yardstick is set again',
        () {
      final s = roof(panels: 11);
      expect(s.side2Panels, 5);
      expect(s.baselineFingerprint, isNot(oldFingerprint(s)));
    });

    test('saved settings keep the second side', () {
      final s = roof(azimuth: 180, azimuth2: 270, panels2: 4);
      final back = Settings.fromJson(s.toJson());
      expect(back.side2AzimuthDeg, 270);
      expect(back.side2Panels, 4);
      final old = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1, 'twoSided': true,
      });
      expect(old.azimuth2Deg, isNull);
      expect(old.panelsSide2, isNull);
    });
  });

  group('the second side', () {
    test('has its own direction and panels', () {
      final s = roof(azimuth: 180, azimuth2: 270, panels2: 4);
      final planes = s.toPvSystem().planes;
      expect(planes.map((p) => p.azimuthDeg), [180, 270]);
      expect(planes.map((p) => p.kwp),
          [8 * s.wpPerPanel / 1000, 4 * s.wpPerPanel / 1000]);
      expect(s.baselineFingerprint, isNot(oldFingerprint(s)));
    });

    test('follows the first side until another direction is chosen', () {
      final s = roof(azimuth: 135);
      expect(s.side2AzimuthDeg, 315);
      // Never the same way as the first side.
      expect(roof(azimuth: 90, azimuth2: 90).side2AzimuthDeg, 270);
    });

    test('always keeps at least one panel on each side', () {
      expect(roof(panels: 12, panels2: 20).side2Panels, 11);
      expect(roof(panels: 12, panels2: 0).side2Panels, 1);
      final one = roof(panels: 1);
      expect(one.side2Panels, 0);
      expect(one.toPvSystem().planes, hasLength(1));
    });

    test('the yearly yardstick weighs each side by its panels', () {
      final s = roof(azimuth: 180, azimuth2: 0, panels2: 3);
      double year(double azimuth, double kwp) => typicalYearKwh(
          PvSystem(planes: [
            RoofPlane(azimuthDeg: azimuth, tiltDeg: s.tiltDeg, kwp: kwp),
          ]),
          s.lat,
          s.lon);
      final kwp = s.totalKwp / 12;
      final expected = year(180, 9 * kwp) + year(0, 3 * kwp);
      expect(s.expectedYearlyKwh(), closeTo(expected, 1e-6));
      expect(s.computedCalibration(),
          closeTo((3500 / expected).clamp(0.6, 1.2), 1e-9));
    });

    test('moves the advice: more panels east, an earlier start', () async {
      final day = DateTime.utc(2027, 6, 15);
      final steps = await FakeWeatherSource(
              firstDayUtc: day, cloudFactorPerDay: const [1.0])
          .forecast(latitude: 52.1, longitude: 5.1, days: 1);
      DateTime? start(Settings s) {
        final sys = s.toPvSystem();
        return buildDayPlan(
          steps: steps,
          acKw: acPowerSeries(sys, steps, s.lat, s.lon),
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: sys.ratedAcKw,
        ).runs.first.startUtc;
      }

      final even = start(roof());
      final moreEast = start(roof(panels2: 3));
      final moreWest = start(roof(panels2: 9));
      expect(moreEast!.isBefore(even!), isTrue);
      expect(moreWest!.isAfter(even), isTrue);
    });

    test('feedback says how the roof is split', () {
      final text = diagnosticsText(Diagnostics(
        app: SystemInfo.unknown,
        settings: roof(azimuth: 180, azimuth2: 270, panels2: 4),
        notificationsAllowed: null,
        batteryUnrestricted: null,
        morningScheduled: false,
        lastForecastUtc: null,
        lastBackgroundRunUtc: null,
      ));
      expect(text, contains('two-sided yes (4 on 270)'));
    });
  });

  group('screens', () {
    setUp(setUpPrefs);

    // P003-2: a south roof (where every setup starts) becomes east and
    // west, as the switch's subtitle says; the east gets the odd panel.
    testWidgets('settings: several directions turn a south roof into east '
        'and west', (t) async {
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = roof(azimuth: 180, twoSided: false, panels: 11);
      final tilt = s.tiltDeg;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts, hasLength(2));
      expect(s.roofParts![0].azimuthDeg, 90);
      expect(s.roofParts![1].azimuthDeg, 270);
      expect(s.roofParts![0].panels, 6);
      expect(s.roofParts![1].panels, 5);
      expect(s.roofParts![0].tiltDeg, tilt);
      expect(s.roofParts![1].tiltDeg, tilt);
      // Off again: the south roof as it was.
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts, isNull);
      expect(s.azimuthDeg, 180);
      expect(s.panels, 11);
    });

    // Fixer 14 (r30): taking a part away, or merging the parts into one
    // direction, offers "Ongedaan maken" with the parts of before.
    testWidgets('settings: a part taken away or merged can be undone',
        (t) async {
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = roof(azimuth: 90, twoSided: false, panels: 10)
        ..roofParts = [
          const RoofPart(azimuthDeg: 90, tiltDeg: 35, panels: 4),
          const RoofPart(azimuthDeg: 270, tiltDeg: 35, panels: 3),
          const RoofPart(azimuthDeg: 180, tiltDeg: 10, panels: 3),
        ];
      final parts = [...s.roofParts!];
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.tap(find.byWidgetPredicate((w) => w is IconButton && (w.tooltip ?? '').startsWith(S.dakvlakWeghalen)).last);
      await t.pumpAndSettle();
      expect(s.roofParts, hasLength(2));
      expect(find.text(S.gewijzigd(S.dakvlakWeghalen)), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.roofParts, parts);
      // Merged into one direction: undo brings the parts back.
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts, isNull);
      expect(s.panels, 10);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.roofParts, parts);
    });

    testWidgets('settings: several directions give another roof its '
        'opposite', (t) async {
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = roof(azimuth: 270, twoSided: false, panels: 10);
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts, hasLength(2));
      expect(s.roofParts![0].azimuthDeg, 270);
      expect(s.roofParts![1].azimuthDeg, 90);
      expect(s.roofParts![0].panels + s.roofParts![1].panels, 10);
    });

    testWidgets('settings: two sides from the setup show as roof parts',
        (t) async {
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = roof(azimuth: 90, twoSided: true, panels: 10);
      final before = s.toPvSystem().ratedAcKw;
      final fingerprint = s.baselineFingerprint;
      final json = jsonEncode(s.toJson());
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.pumpAndSettle();
      // Shown as two parts, but opening changes nothing: the watchdog's
      // yardstick stays.
      expect(find.text(S.dakvlak(1)), findsOneWidget);
      expect(find.text(S.dakvlak(2)), findsOneWidget);
      expect(s.hasRoofParts, isFalse);
      expect(s.twoSided, isTrue);
      expect(s.baselineFingerprint, fingerprint);
      expect(jsonEncode(s.toJson()), json);
      expect(await t.runAsync(Settings.load), isNull, reason: 'nothing saved');
      // The first change there makes them parts, with the same roof.
      final card = find.ancestor(
          of: find.text(S.dakvlak(1)), matching: find.byType(Card));
      await t.tap(find.descendant(of: card, matching: find.text('ZO')));
      await t.pumpAndSettle();
      expect(s.hasRoofParts, isTrue);
      expect(s.twoSided, isFalse);
      expect(s.roofParts!.map((p) => p.azimuthDeg), [135, 270]);
      expect(s.roofParts!.map((p) => p.panels), [5, 5]);
      await t.tap(find.descendant(of: card, matching: find.text('O')));
      await t.pumpAndSettle();
      expect(s.toPvSystem().ratedAcKw, closeTo(before, 0.001));
    });

    testWidgets('onboarding: no roof details (Settings has them)', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrap(OnboardingScreen(onFinished: (_) {})));
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text('Verder'));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      // Review 7, fix 7: the start asks no roof details any more; the
      // two sides are in Settings (the test above).
      expect(find.byKey(const ValueKey('dak_details')), findsNothing);
      expect(find.text(S.meerDakvlakken), findsNothing);
    });

    for (final b in BatteryKind.values) {
      testWidgets('Today: the note for $b', (t) async {
        t.view.physicalSize = const Size(1080, 6000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        final now = roofToday();
        await t.pumpWidget(wrap(TodayScreen(
          settings: Settings(
              placeName: 'Utrecht', lat: 52.1, lon: 5.1, battery: b),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        )));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        // The note is small print behind "Meer details".
        if (b != BatteryKind.none) {
          await t.tap(find.byKey(const ValueKey('meer_details')));
          await t.pumpAndSettle();
        }
        expect(find.text(S.batterijNotitie),
            b.hasHome ? findsOneWidget : findsNothing);
        expect(find.text(S.stekkerbatterijNotitie),
            b == BatteryKind.plug ? findsOneWidget : findsNothing);
      });
    }
  });
}
