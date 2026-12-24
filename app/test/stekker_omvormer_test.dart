// A plug-in set below the country's limit (e.g. a 600 W micro-inverter):
// the set's own inverter caps it, never above the country's limit
// (27 October 2026).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'helpers_settings.dart';

Settings base() => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12, yearlyKwh: 4000);

Widget wrap(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('cap', () {
    test("min(the set's inverter, the country's limit)", () {
      final s = base()
        ..panels = 2
        ..plugInSolar = true;
      expect(s.plugInCapWatts, 800);
      expect(s.toPvSystem().inverterLimitKw, 0.8);
      s.plugInWatts = 600;
      expect(s.plugInCapWatts, 600);
      expect(s.toPvSystem().inverterLimitKw, 0.6);
      // Never above the country's limit.
      s.country = Country.ch;
      expect(s.plugInCapWatts, 600);
      s.plugInWatts = 800;
      expect(s.plugInCapWatts, 600);
      expect(s.toPvSystem().inverterLimitKw, 0.6);
      s.plugInWatts = 300;
      expect(s.toPvSystem().inverterLimitKw, 0.3);
    });

    test('plug-in panels next to the roof: one value for all', () {
      final s = base()
        ..addPlugInPart()
        ..plugInWatts = 400;
      final sys = s.toPvSystem();
      expect(sys.inverterLimitKw, isNull);
      expect(sys.plugInLimitKw, 0.4);
      // 2×430 Wp on a 600 W inverter: lower peaks than on an 800 W one.
      List<RoofPart> parts() => const [
            RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 12),
            RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 2, plugIn: true),
          ];
      final at800 = base()..roofParts = parts();
      final at600 = base()
        ..roofParts = parts()
        ..plugInWatts = 600;
      expect(at600.toPvSystem().ratedAcKw,
          closeTo(at800.toPvSystem().ratedAcKw - (2 * 0.43 * 0.86 - 0.6),
              1e-9));
      // Update 2 (u2money, D22): the model's typical year (the yardstick
      // of the entered yields is the roof alone).
      double year(Settings s) => typicalYearKwh(
          s.toPvSystem().withCalibration(1.0), s.lat, s.lon);
      expect(year(at600), lessThan(year(at800)));
    });

    test('a roof without plug-in panels ignores the value', () {
      final s = base()..plugInWatts = 300;
      expect(s.toPvSystem().inverterLimitKw, isNull);
      expect(s.toPvSystem().plugInLimitKw, isNull);
    });

    test('choices: usual steps below the limit, and the limit', () {
      expect(Settings.plugInWattChoices(800), [300, 350, 400, 600, 700, 800]);
      expect(Settings.plugInWattChoices(600), [300, 350, 400, 600]);
      // The world has no known limit of its own: as now, 800 W at most.
      expect(Settings.plugInWattChoices(Country.world.plugInMaxWatts),
          [300, 350, 400, 600, 700, 800]);
    });
  });

  group('JSON', () {
    test('old JSON without the value: the country limit, as before', () {
      final s = base()
        ..panels = 2
        ..plugInSolar = true;
      final json = s.toJson();
      expect(json, isNot(contains('plugInWatts')));
      final back = Settings.fromJson(json);
      expect(back.plugInWatts, isNull);
      expect(back.plugInCapWatts, 800);
      expect(back.toPvSystem().inverterLimitKw, 0.8);
      expect(back.baselineFingerprint, s.baselineFingerprint);
    });

    test('the value is saved and read back; nonsense is ignored', () {
      final s = base()
        ..addPlugInPart()
        ..plugInWatts = 600;
      final back = Settings.fromJson(s.toJson());
      expect(back.plugInWatts, 600);
      expect(back.toPvSystem().plugInLimitKw, 0.6);
      expect(back.baselineFingerprint, s.baselineFingerprint);
      final bad = s.toJson()..['plugInWatts'] = -5;
      expect(Settings.fromJson(bad).plugInWatts, isNull);
      final text = s.toJson()..['plugInWatts'] = 'x';
      expect(Settings.fromJson(text).plugInWatts, isNull);
    });
  });

  group('fingerprint', () {
    test('only plug-in panels: a smaller set changes it', () {
      final s = base()
        ..panels = 2
        ..plugInSolar = true;
      final before = s.baselineFingerprint;
      s.plugInWatts = 800; // the limit itself: as before
      expect(s.baselineFingerprint, before);
      s.plugInWatts = 600;
      expect(s.baselineFingerprint, isNot(before));
      s.plugInWatts = null;
      expect(s.baselineFingerprint, before);
    });

    test('plug-in panels next to the roof: a smaller set changes it', () {
      final s = base()..addPlugInPart();
      final before = s.baselineFingerprint;
      s.plugInWatts = 400;
      expect(s.baselineFingerprint, isNot(before));
      s.plugInWatts = 800;
      expect(s.baselineFingerprint, before);
    });

    test('a roof without plug-in panels: no change', () {
      final s = base();
      final before = s.baselineFingerprint;
      s.plugInWatts = 400;
      expect(s.baselineFingerprint, before);
    });
  });

  group('settings screen', () {
    void setUpPrefs() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    }

    testWidgets('chips only with plug-in panels', (t) async {
      setUpPrefs();
      t.view.physicalSize = const Size(1080, 16000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = base()..panels = 10;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      expect(find.text(S.omvormerVraag), findsNothing);
      // Plug-in panels next to the roof: the question appears.
      await t.tap(find.text(S.panelenDakStekker));
      await t.pumpAndSettle();
      expect(find.text(S.omvormerVraag), findsOneWidget);
      for (final w in [300, 400, 600, 800]) {
        expect(find.widgetWithText(ChoiceChip, '$w W'), findsOneWidget);
      }
      final chip800 = find.widgetWithText(ChoiceChip, '800 W');
      expect(t.widget<ChoiceChip>(chip800).selected, isTrue);
      await t.tap(find.widgetWithText(ChoiceChip, '600 W'));
      await t.pumpAndSettle();
      expect(s.plugInWatts, 600);
      expect(s.toPvSystem().plugInLimitKw, 0.6);
      final saved = await t.runAsync(Settings.load);
      expect(saved!.plugInWatts, 600);
      // Taken away again: the question goes too.
      await t.tap(find.text(S.panelenOpDak));
      await t.pumpAndSettle();
      expect(find.text(S.omvormerVraag), findsNothing);
      // Only plug-in panels: it is back.
      await t.tap(find.text(S.alleenStekker));
      await t.pumpAndSettle();
      expect(find.text(S.omvormerVraag), findsOneWidget);
      expect(s.toPvSystem().inverterLimitKw, 0.6);
    });

    testWidgets('Switzerland: no choice above 600 W', (t) async {
      setUpPrefs();
      t.view.physicalSize = const Size(1080, 16000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = base()
        ..country = Country.ch
        ..panels = 2
        ..plugInSolar = true;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      expect(find.widgetWithText(ChoiceChip, '800 W'), findsNothing);
      expect(
          t
              .widget<ChoiceChip>(
                  find.widgetWithText(ChoiceChip, '600 W'))
              .selected,
          isTrue);
    });
  });
}
