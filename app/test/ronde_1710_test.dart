// Round of 17 October 2026 (evening): roof parts with their own tilt, the
// dryer's timer, a scale above the chart, a clearer watchdog and yield
// question, and the widget following the chosen look.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_settings.dart';
import 'helpers_clock.dart';
import 'helpers_icon.dart';

Settings base() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// The fingerprint as builds before roof parts wrote it.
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
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> pumpToday(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  final now = roofToday(s.tzName);
  await t.pumpWidget(wrap(TodayScreen(
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(now.year, now.month, now.day),
        cloudFactorPerDay: const [1.0, 1.0]),
  )));
  await settle(t);
}

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  // Kernflow A4: one card a day in the one box; here it is this card's
  // turn.
  setUp(() {
    yesterdayOnTodayEnabled = true;
    debugBoxTurn = BoxCard.yesterday;
  });
  tearDown(() {
    yesterdayOnTodayEnabled = false;
    debugBoxTurn = null;
  });
  setUp(() => useLanguage(AppLanguage.nl));

  group('roof parts', () {
    test('nothing changes for the simple setup', () {
      final s = base()..twoSided = true;
      expect(s.hasRoofParts, isFalse);
      expect(s.totalPanels, s.panels);
      expect(s.baselineFingerprint, oldFingerprint(s));
    });

    test('a flat and a pitched roof, each with its own panels', () {
      final s = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 180, tiltDeg: 12, panels: 6),
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 4),
          RoofPart(azimuthDeg: 90, tiltDeg: 45, panels: 2),
        ];
      expect(s.totalPanels, 12);
      expect(s.totalKwp, closeTo(12 * 0.43, 1e-9));
      final planes = s.toPvSystem().planes;
      expect(planes.map((p) => p.tiltDeg), [12, 35, 45]);
      expect(planes.map((p) => p.azimuthDeg), [180, 180, 90]);
      expect(planes.map((p) => p.kwp),
          [6 * 0.43, 4 * 0.43, closeTo(2 * 0.43, 1e-9)]);
      expect(s.baselineFingerprint, isNot(oldFingerprint(s)));
    });

    test('the yearly yardstick weighs each part by its panels', () {
      // The roof first, then its yield: a yield counts for the panels it
      // was entered for (GROUP-N, angle 134).
      final s = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 9),
          RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 3),
        ]
        ..yearlyKwh = 3500;
      double year(double azimuth, double kwp) => typicalYearKwh(
          PvSystem(planes: [
            RoofPlane(azimuthDeg: azimuth, tiltDeg: 35, kwp: kwp),
          ]),
          s.lat,
          s.lon);
      final kwp = s.totalKwp / 12;
      final expected = year(180, 9 * kwp) + year(0, 3 * kwp);
      expect(s.expectedYearlyKwh(), closeTo(expected, 1e-6));
      expect(s.computedCalibration(),
          closeTo((3500 / expected).clamp(0.6, 1.2), 1e-9));
    });

    test('are saved, and nonsense is dropped', () {
      final s = base()
        ..roofParts = const [
          RoofPart(azimuthDeg: 270, tiltDeg: 12, panels: 5),
        ];
      final back = Settings.fromJson(s.toJson());
      expect(back.roofParts!.single.toString(), '270/12/5');
      final odd = Settings.fromJson({
        ...base().toJson(),
        'roofParts': [
          {'azimuthDeg': 90, 'tiltDeg': 35, 'panels': 0},
          'x',
          for (var i = 0; i < 6; i++)
            {'azimuthDeg': 450, 'tiltDeg': 120, 'panels': 999},
        ],
      });
      expect(odd.roofParts!.length, lessThanOrEqualTo(Settings.maxRoofParts));
      for (final p in odd.roofParts!) {
        expect(p.azimuthDeg, 90);
        expect(p.tiltDeg, 90);
        expect(p.panels, Settings.maxPanels);
      }
      final none = Settings.fromJson({...base().toJson(), 'roofParts': []});
      expect(none.hasRoofParts, isFalse);
    });

    test('switching to the extended setup alone keeps the yardstick', () {
      for (final two in [false, true]) {
        final s = base()
          ..panels = 12
          ..twoSided = two;
        final before = s.baselineFingerprint;
        s.roofParts = s.currentRoofParts();
        expect(s.baselineFingerprint, before, reason: 'two sides: $two');
        s.roofParts = [
          ...s.roofParts!,
          const RoofPart(azimuthDeg: 180, tiltDeg: 12, panels: 2),
        ];
        expect(s.baselineFingerprint, isNot(before));
      }
    });

    test('start from the simple setup', () {
      final s = base()
        ..panels = 12
        ..azimuthDeg = 90
        ..twoSided = true
        ..panelsSide2 = 4;
      expect(s.currentRoofParts().map((p) => p.toString()),
          ['90/35/8', '270/35/4']);
    });

    testWidgets('settings: add a flat part, then remove it', (t) async {
      setUpPrefs();
      t.view.physicalSize = const Size(1080, 14000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = base()..panels = 10;
      await t.pumpWidget(wrap(SettingsScreen(settings: s)));
      await openSettingsGroups(t);
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      // A south roof starts as east and west (P003-2).
      expect(s.roofParts!.map((p) => p.toString()), ['90/35/5', '270/35/5']);
      expect(find.text(S.dakvlak(2)), findsOneWidget);
      await t.tap(find.text(S.dakvlakToevoegen));
      await t.pumpAndSettle();
      expect(find.text(S.dakvlak(3)), findsOneWidget);
      // Roof part 3: flat.
      final part2 = find.ancestor(
          of: find.text(S.dakvlak(3)), matching: find.byType(Card));
      await t.tap(
          find.descendant(of: part2, matching: find.text(S.dakPlat)));
      await t.pumpAndSettle();
      expect(s.roofParts![2].tiltDeg, 12);
      // R3-E (review 6, §15.2): the total without "kWp".
      expect(find.text(S.panelenAantal(14)), findsWidgets);
      // Saved straight away.
      final saved = await t.runAsync(Settings.load);
      expect(saved!.roofParts!.map((p) => p.toString()),
          ['90/35/5', '270/35/5', '180/12/4']);
      await t.tap(find.descendant(
          of: part2, matching: findIcon(Icons.delete_outline)));
      await t.pumpAndSettle();
      expect(s.roofParts!.length, 2);
      // Back to the simple setup.
      await t.tap(find.text(S.meerDakvlakken));
      await t.pumpAndSettle();
      expect(s.hasRoofParts, isFalse);
      expect(find.text(S.richting), findsOneWidget);
    });
  });

  group("the dryer's timer", () {
    Appliance dryer(Settings s) =>
        s.toAppliances().firstWhere((a) => a.id == 'wasdroger');

    test('"Klaar in" by default; none for settings from before', () {
      final s = base()..applianceIds = {'wasmachine', 'wasdroger'};
      expect(dryer(s).timerKind, TimerKind.readyIn);
      expect(dryer(s).needsSomeoneHome, isTrue);
      final old = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'applianceIds': ['wasdroger'],
      });
      expect(dryer(old).timerKind, TimerKind.none);
    });

    test("the washing machine's, or its own", () {
      final s = base()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..washerTimerKind = TimerKind.endTime
        ..timerMaxAheadHours = 24
        ..dryerSameAsWasher = true;
      expect(dryer(s).timerKind, TimerKind.endTime);
      expect(dryer(s).maxTimerAhead, const Duration(hours: 24));
      // Without a washing machine "the same" means nothing.
      s.applianceIds = {'wasdroger'};
      s.dryerTimerKind = TimerKind.readyIn;
      s.dryerMaxAheadHours = 9;
      expect(dryer(s).timerKind, TimerKind.readyIn);
      final back = Settings.fromJson(s.toJson());
      expect(dryer(back).timerKind, TimerKind.readyIn);
      expect(dryer(back).maxTimerAhead, const Duration(hours: 9));
      expect(back.dryerSameAsWasher, isTrue);
    });
  });

  group('Today screen', () {
    setUp(setUpPrefs);

    testWidgets('a scale above the chart', (t) async {
      await pumpToday(t, base());
      // The day's total from the roof; the peak hour is no longer shown
      // (jargon, 27 October 2026). Review 7, fix 1: under "Meer details".
      expect(find.textContaining('verwacht: ongeveer'), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('meer_details')));
      await t.tap(find.byKey(const ValueKey('meer_details')));
      await t.pumpAndSettle();
      expect(find.textContaining('verwacht: ongeveer'), findsOneWidget);
      expect(find.textContaining('van je dak'), findsOneWidget);
      expect(find.textContaining('Hoogste uur: ongeveer'), findsNothing);
    });

    testWidgets('the watchdog explains itself', (t) async {
      await pumpToday(t, base());
      // Before any yield is entered it is only a quiet button.
      expect(find.byTooltip(S.waakhondUitlegTitel), findsNothing);
      // Below the plan cards: scroll to it first.
      await t.scrollUntilVisible(find.text(S.opbrengstLink), 300);
      await t.tap(find.text(S.opbrengstLink));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, '12');
      await t.tap(find.text(S.opslaan));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.tap(find.byTooltip(S.waakhondUitlegTitel));
      await t.pumpAndSettle();
      // Review 14 #13: the first paragraph, the rest behind one tap.
      final first = S.waakhondUitleg.split('\n\n').first;
      expect(find.text(first), findsOneWidget);
      expect(find.text(S.zoRekenenWe), findsOneWidget);
      await t.tap(find.text(S.begrepen));
      await t.pumpAndSettle();
      expect(find.text(first), findsNothing);
    });

    testWidgets('the yield question is readable in full', (t) async {
      await pumpToday(t, base());
      // Below the plan cards: scroll to it first.
      await t.scrollUntilVisible(find.text(S.opbrengstLink), 300);
      await t.tap(find.text(S.opbrengstLink));
      await t.pumpAndSettle();
      // The question is its own text, not a one-line field label.
      final q = find.text(S.opbrengstVraag);
      expect(q, findsOneWidget);
      expect(
          find.ancestor(of: q, matching: find.byType(InputDecorator)),
          findsNothing);
      expect(find.text(S.opbrengstVeld), findsOneWidget);
    });
  });

  test('the widget is told the chosen look', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    useTheme(AppTheme.dark);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_theme'), 'dark');
    useTheme(AppTheme.system);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(prefs.getString('zn_theme'), 'system');
  });
}
