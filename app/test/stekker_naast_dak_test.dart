// Plug-in (balcony) panels next to roof panels: the plug-in limit counts
// for the plug-in panels alone, the roof is not capped (26 October 2026).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'helpers_settings.dart';
import 'package:sunmoment/ui/icon_scale.dart';

/// A clear June day in Utrecht, every hour (a rough clear sky: enough
/// for a bright noon).
final steps = [
  for (var h = 3; h < 20; h++) clearStep(DateTime.utc(2026, 6, 21, h)),
];

WeatherStep clearStep(DateTime startUtc) {
  final x = (startUtc.hour + 0.5 + 5.1 / 15 - 12) / 8.5;
  final ghi = x.abs() >= 1 ? 0.0 : 940 * (1 - x * x);
  return WeatherStep(
    startUtc: startUtc,
    duration: const Duration(hours: 1),
    ghi: ghi,
    dni: ghi * 0.85,
    dhi: ghi * 0.15,
    temperatureC: 20,
    windMs: 2,
  );
}

List<double> ac(PvSystem s) => acPowerSeries(s, steps, 52.1, 5.1);
double peak(List<double> xs) => xs.reduce((a, b) => a > b ? a : b);

const roof = RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 5.16);
const balcony =
    RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 1.72, plugIn: true);

Settings base() => Settings(
    placeName: 'Utrecht', lat: 52.1, lon: 5.1, panels: 12, yearlyKwh: 4000);

void setUpPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget wrap(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('model', () {
    test('roof uncapped, plug-in panels capped, together more', () {
      final roofOnly = ac(const PvSystem(planes: [roof]));
      final plugOnly =
          ac(const PvSystem(planes: [balcony], plugInLimitKw: 0.8));
      final plugFree = ac(const PvSystem(planes: [balcony]));
      final both =
          ac(const PvSystem(planes: [roof, balcony], plugInLimitKw: 0.8));
      expect(peak(roofOnly), greaterThan(0.8));
      expect(peak(plugFree), greaterThan(0.8), reason: 'test needs a cap');
      expect(peak(plugOnly), closeTo(0.8, 1e-9));
      expect(peak(both), greaterThan(peak(roofOnly)));
      for (var i = 0; i < steps.length; i++) {
        expect(both[i], closeTo(roofOnly[i] + plugOnly[i], 1e-9));
        expect(both[i], greaterThanOrEqualTo(roofOnly[i]));
        expect(both[i], greaterThanOrEqualTo(plugOnly[i]));
      }
    });

    test('several plug-in parts share one limit', () {
      const east =
          RoofPlane(azimuthDeg: 90, tiltDeg: 90, kwp: 0.86, plugIn: true);
      const west =
          RoofPlane(azimuthDeg: 270, tiltDeg: 90, kwp: 0.86, plugIn: true);
      const south =
          RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 0.86, plugIn: true);
      final two = ac(const PvSystem(
          planes: [roof, east, west, south], plugInLimitKw: 0.8));
      final roofOnly = ac(const PvSystem(planes: [roof]));
      for (var i = 0; i < steps.length; i++) {
        expect(two[i] - roofOnly[i], lessThanOrEqualTo(0.8 + 1e-9));
      }
    });

    test('rated output: roof plus the capped plug-in panels', () {
      const sys = PvSystem(planes: [roof, balcony], plugInLimitKw: 0.8);
      expect(sys.ratedAcKw, closeTo(5.16 * 0.86 + 0.8, 1e-9));
      // Without plug-in planes: as before.
      expect(const PvSystem(planes: [roof]).ratedAcKw,
          closeTo(5.16 * 0.86, 1e-12));
      expect(const PvSystem(planes: [roof], inverterLimitKw: 0.8).ratedAcKw,
          0.8);
    });
  });

  group('settings', () {
    test('old roof parts JSON reads and computes as before', () {
      final s = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 90, tiltDeg: 35, panels: 6),
          RoofPart(azimuthDeg: 270, tiltDeg: 35, panels: 6),
        ];
      final json = s.toJson();
      expect((json['roofParts'] as List).first, isNot(contains('plugIn')));
      final back = Settings.fromJson(json);
      expect(back.hasPlugInParts, isFalse);
      expect(back.toPvSystem().plugInLimitKw, isNull);
      expect(back.toPvSystem().planes.every((p) => !p.plugIn), isTrue);
      expect(back.baselineFingerprint, s.baselineFingerprint);
      expect(back.roofParts!.map((p) => '$p'), ['90/35/6', '270/35/6']);
      expect(ac(back.toPvSystem()), ac(PvSystem(
          planes: const [
            RoofPlane(azimuthDeg: 90, tiltDeg: 35, kwp: 6 * 0.43),
            RoofPlane(azimuthDeg: 270, tiltDeg: 35, kwp: 6 * 0.43),
          ],
          calibration: s.computedCalibration())));
    });

    test('a plug-in part is saved and read back', () {
      final s = base()..addPlugInPart();
      expect(s.roofParts!.map((p) => '$p'), ['180/35/12', '180/90/2/P']);
      final back = Settings.fromJson(s.toJson());
      expect(back.roofParts!.last.plugIn, isTrue);
      expect(back.baselineFingerprint, s.baselineFingerprint);
    });

    test('roof plus plug-in panels: limit on the plug-in part only', () {
      final roofOnly = base();
      final both = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 12),
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 4, plugIn: true),
        ];
      final sys = both.toPvSystem();
      expect(sys.inverterLimitKw, isNull);
      expect(sys.plugInLimitKw, 0.8);
      expect(sys.planes.map((p) => p.plugIn), [false, true]);
      // The model's typical year counts the balcony, but capped.
      final free = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 12),
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 4),
        ];
      double year(Settings s) =>
          typicalYearKwh(s.toPvSystem().withCalibration(1.0), s.lat, s.lon);
      expect(year(both), greaterThan(year(roofOnly)));
      expect(year(both), lessThan(year(free)));
      // Update 2 (u2money, D22): the yearly yield the user enters comes
      // from the roof's inverter app: its yardstick is the roof alone.
      expect(both.expectedYearlyKwh(),
          closeTo(roofOnly.expectedYearlyKwh(), 1e-6));
      // Only plug-in panels still caps everything.
      final onlyPlug = base()..plugInSolar = true;
      expect(onlyPlug.toPvSystem().inverterLimitKw, 0.8);
      expect(onlyPlug.toPvSystem().plugInLimitKw, isNull);
    });

    test("the country's limit counts", () {
      final ch = base()
        ..country = Country.ch
        ..addPlugInPart();
      expect(ch.toPvSystem().plugInLimitKw, 0.6);
    });

    test('the yardstick is set again when plug-in panels change', () {
      final s = base();
      final before = s.baselineFingerprint;
      s.addPlugInPart();
      final withPlug = s.baselineFingerprint;
      expect(withPlug, isNot(before));
      s.roofParts = [
        s.roofParts!.first,
        s.roofParts!.last.copyWith(plugIn: false),
      ];
      expect(s.baselineFingerprint, isNot(withPlug));
      s.roofParts = [
        s.roofParts!.first,
        s.roofParts!.last.copyWith(plugIn: true),
      ];
      expect(s.baselineFingerprint, withPlug);
      s.country = Country.ch;
      expect(s.baselineFingerprint, isNot(withPlug));
      s.country = Country.nl;
      // Taken away again: the simple roof and its yardstick return.
      s.removePlugInParts();
      expect(s.hasRoofParts, isFalse);
      expect(s.baselineFingerprint, before);
    });
  });

  group('settings screen', () {
    testWidgets('roof + plug-in panels: one choice, a part of their own',
        (t) async {
      setUpPrefs();
      t.view.physicalSize = const Size(1080, 16000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = base()..panels = 10;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      expect(find.text(S.waarPanelen), findsOneWidget);
      expect(find.text(S.stekkerDeel), findsNothing);
      await t.tap(find.text(S.panelenDakStekker));
      await t.pumpAndSettle();
      expect(s.roofParts!.map((p) => '$p'), ['180/35/10', '180/90/2/P']);
      // A card of its own, upright by default.
      final card = find.ancestor(
          of: find.text(S.stekkerDeel), matching: find.byType(Card));
      expect(card, findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(S.stekkerStand)),
          findsOneWidget);
      expect(find.descendant(of: card, matching: find.text(S.dakRechtop)),
          findsOneWidget);
      // One roof part: just "Dak", without a remove button; one direction.
      expect(find.text(S.dakEnkel), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is IconButton && (w.tooltip ?? '').startsWith(S.dakvlakWeghalen)), findsNothing);
      expect(find.text(S.dakvlakToevoegen), findsNothing);
      expect(
          t.widget<SunSwitchTile>(find.ancestor(
              of: find.text(S.meerDakvlakken),
              matching: find.byType(SunSwitchTile))).value,
          isFalse);
      // One ⓘ, and the inverter question.
      expect(find.byTooltip(S.infoStekkerTitel), findsOneWidget);
      expect(find.text(S.omvormerVraag), findsOneWidget);
      // + and − on each part.
      await t.tap(find.descendant(
          of: card, matching: find.byTooltip(S.paneelMeer)));
      await t.pumpAndSettle();
      expect(s.roofParts!.last.panels, 3);
      // Saved straight away.
      final saved = await t.runAsync(Settings.load);
      expect(saved!.roofParts!.last.plugIn, isTrue);
      expect(saved.roofParts!.last.panels, 3);
      // Two directions: the roof splits, the plug-in panels stay last.
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts!.map((p) => '$p'),
          ['90/35/5', '270/35/5', '180/90/3/P']);
      expect(find.text(S.dakvlak(2)), findsOneWidget);
      await t.tap(find.text(S.dakvlakToevoegen));
      await t.pumpAndSettle();
      expect(s.roofParts!.last.plugIn, isTrue);
      expect(s.roofParts!.length, 4);
      // Back to one direction: all roof panels in the first part's
      // direction (east since P003-2, with a third part added), the
      // plug-in panels kept.
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.roofParts!.map((p) => '$p'), ['90/35/14', '180/90/3/P']);
      // Back to the roof alone.
      await t.tap(find.text(S.panelenOpDak));
      await t.pumpAndSettle();
      expect(s.hasRoofParts, isFalse);
      expect(find.text(S.richting), findsOneWidget);
      expect(find.text(S.omvormerVraag), findsNothing);
    });

    testWidgets('only plug-in panels: parts without a plug-in mark',
        (t) async {
      setUpPrefs();
      t.view.physicalSize = const Size(1080, 16000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = base()
        ..panels = 2
        ..plugInSolar = true;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.hasRoofParts, isTrue);
      expect(s.hasPlugInParts, isFalse);
      expect(find.text(S.deel(2)), findsOneWidget);
      expect(find.text(S.stekkerDeel), findsNothing);
      // To roof + plug-in panels: the panels are the roof now.
      await t.tap(find.text(S.panelenDakStekker));
      await t.pumpAndSettle();
      expect(s.plugInSolar, isFalse);
      expect(s.hasPlugInParts, isTrue);
    });
  });
}
