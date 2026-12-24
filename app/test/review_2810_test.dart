// Review of 28 October 2026: two roof sides keep their yardstick on a tap
// that changes nothing, chips keep their tap action for TalkBack, "Meer
// dakvlakken" never drops panels silently, "Alleen stekker" and back keeps
// two sides, old plug-in parts are tidied, yesterday's quiet link stays.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';
import 'helpers_settings.dart';
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/contract_fields.dart' show BigChoice;

Settings _twoSides() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    azimuthDeg: 90,
    twoSided: true,
    yearlyKwh: 4000);

void _setUpPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _wrap(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _openSettings(WidgetTester t, Settings s) async {
  _setUpPrefs();
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(_wrap(SettingsScreen(settings: s)));
  await openSettingsGroups(t);
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openToday(WidgetTester t, Settings s, {YieldLog? log}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  _setUpPrefs();
  await t.runAsync(() async => log?.save());
  final now = roofToday();
  await t.pumpWidget(_wrap(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(now.year, now.month, now.day),
        cloudFactorPerDay: const [1.0, 1.0]),
  )));
  await _settle(t);
}

Settings _utrecht({bool confirmed = true}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: confirmed);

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

  group('two sides and the yardstick', () {
    test('two sides written out as parts keep the fingerprint', () {
      for (final s in [
        _twoSides(),
        _twoSides()
          ..azimuth2Deg = 180
          ..panelsSide2 = 4,
      ]) {
        s
          ..yieldFactor = 0.9
          ..yieldFactorFor = s.baselineFingerprint;
        final before = s.baselineFingerprint;
        // What the parts editor does on its first change.
        s
          ..roofParts = s.currentRoofParts()
          ..twoSided = false;
        expect(s.baselineFingerprint, before);
        expect(s.activeYieldFactor, 0.9);
        // A real change still counts.
        s.roofParts = [
          s.roofParts!.first.copyWith(panels: 3),
          s.roofParts!.last,
        ];
        expect(s.baselineFingerprint, isNot(before));
      }
    });

    test('with plug-in panels next to the two sides too', () {
      final s = _twoSides()..addPlugInPart();
      final before = s.baselineFingerprint;
      s.twoSided = false;
      expect(s.baselineFingerprint, before);
    });

    test('a roof that never had two sides reads as before', () {
      final s = _twoSides()..twoSided = false;
      final single = s.baselineFingerprint;
      s.roofParts = s.currentRoofParts();
      expect(s.baselineFingerprint, single);
    });

    testWidgets('a tap on the chosen direction changes nothing',
        (t) async {
      final s = _twoSides();
      final before = s.baselineFingerprint;
      await _openSettings(t, s);
      final chip = find
          .descendant(
              of: find.byType(RoofPartsEditor),
              matching: find.widgetWithText(
                  ChoiceChip, S.compass[Strings.compassIndex(90)]))
          .first;
      await _tap(t, chip);
      expect(s.twoSided, isTrue);
      expect(s.roofParts, isNull);
      expect(s.baselineFingerprint, before);
      // Another direction is a change: then parts.
      final other = find
          .descendant(
              of: find.byType(RoofPartsEditor),
              matching: find.widgetWithText(
                  ChoiceChip, S.compass[Strings.compassIndex(135)]))
          .first;
      await _tap(t, other);
      expect(s.roofParts, isNotNull);
      expect(s.baselineFingerprint, isNot(before));
    });
  });

  group('chips keep their tap action', () {
    testWidgets('timer kind chips and the compass', (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(_wrap(Scaffold(
        body: ListView(children: [
          TimerFields(
            question: 'Timer?',
            kind: TimerKind.readyIn,
            maxAheadHours: 9,
            onKind: (_) {},
            onMaxAhead: (_) {},
          ),
          CompassPicker(selected: 4, onSelected: (_) {}),
        ]),
      )));
      // R3-E (review 6, §1.46, §16.6): the timer kinds are tiles under
      // each other, not chips that shrink.
      final timer = find
          .descendant(
              of: find.widgetWithText(BigChoice, S.timerKlaarOver),
              matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.button == true))
          .first;
      final td = t.getSemantics(timer).getSemanticsData();
      expect(td.label, spokenLabel(S.timerKlaarOver));
      expect(td.hasAction(SemanticsAction.tap), isTrue);
      expect(td.flagsCollection.isButton, isTrue);
      final compass = find.widgetWithText(ChoiceChip, S.compass[4]);
      final data = t.getSemantics(compass).getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.label, S.compassLong[4]);
      handle.dispose();
    });

    testWidgets('the timer question on Today', (t) async {
      await atRoofTime(9, 40, () async {
        final handle = t.ensureSemantics();
        await _openToday(t, _utrecht(confirmed: false));
        // Review 6, §4.2 (R6-D1): the first machine's choices stand
        // under each other, each with its line of explanation.
        final chip = find.byKey(const ValueKey('timer_wasmachine_startIn'));
        expect(chip, findsOneWidget);
        final data = t.getSemantics(chip).getSemanticsData();
        expect(data.hasAction(SemanticsAction.tap), isTrue);
        expect(data.label,
            '${spokenLabel(S.timerStartOver)}. ${S.timerStartOverUitleg}');
        handle.dispose();
      });
    });
  });

  group('settings: roof', () {
    testWidgets('more panels than one direction takes: the switch stays',
        (t) async {
      final s = _twoSides()
        ..twoSided = false
        ..roofParts = const [
          RoofPart(azimuthDeg: 90, tiltDeg: 35, panels: 100),
          RoofPart(azimuthDeg: 270, tiltDeg: 35, panels: 100),
        ];
      await _openSettings(t, s);
      await _tap(t, find.widgetWithText(SunSwitchTile, S.meerDakvlakken));
      expect(s.roofParts, hasLength(2));
      expect(s.totalPanels, 200);
      expect(find.text(S.teVeelVoorEenRichting(Settings.maxPanels)),
          findsOneWidget);
      // Within the limit it goes back to one direction.
      s.roofParts = const [
        RoofPart(azimuthDeg: 90, tiltDeg: 35, panels: 10),
        RoofPart(azimuthDeg: 270, tiltDeg: 35, panels: 10),
      ];
      await t.pumpWidget(_wrap(SettingsScreen(settings: s)));
      await t.pump();
      await _tap(t, find.widgetWithText(SunSwitchTile, S.meerDakvlakken));
      expect(s.roofParts, isNull);
      expect(s.panels, 20);
      // Fixer 14 (r30): the merge offers "Ongedaan maken"; let its bar
      // come in before the test ends.
      await t.pumpAndSettle();
    });

    testWidgets('only plug-in and back keeps the two sides', (t) async {
      final s = _twoSides();
      final before = s.baselineFingerprint;
      await _openSettings(t, s);
      await _tap(t, find.widgetWithText(ChoiceChip, S.alleenStekker));
      expect(s.plugInSolar, isTrue);
      expect(s.twoSided, isFalse);
      expect(s.panels, 2);
      await _tap(t, find.widgetWithText(ChoiceChip, S.panelenOpDak));
      expect(s.plugInSolar, isFalse);
      expect(s.twoSided, isTrue);
      expect(s.panels, 12);
      expect(s.baselineFingerprint, before);
    });
  });

  group('old plug-in parts (0.12, 0.13)', () {
    Map<String, dynamic> json(List<RoofPart> parts) =>
        (_twoSides()..twoSided = false).toJson()
          ..['roofParts'] = [for (final p in parts) p.toJson()];

    test('several plug-in parts become one set', () {
      final s = Settings.fromJson(json(const [
        RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 10),
        RoofPart(azimuthDeg: 180, tiltDeg: 90, panels: 2, plugIn: true),
        RoofPart(azimuthDeg: 90, tiltDeg: 90, panels: 3, plugIn: true),
      ]));
      expect(s.roofParts!.map((p) => '$p'), ['180/35/10', '180/90/5/P']);
      expect(s.plugInSolar, isFalse);
    });

    test('only plug-in parts become "only plug-in"', () {
      final s = Settings.fromJson(json(const [
        RoofPart(azimuthDeg: 180, tiltDeg: 90, panels: 2, plugIn: true),
        RoofPart(azimuthDeg: 90, tiltDeg: 90, panels: 2, plugIn: true),
      ]));
      expect(s.roofParts, isNull);
      expect(s.plugInSolar, isTrue);
      expect(s.panels, 4);
      expect(s.azimuthDeg, 180);
      expect(s.tiltDeg, 90);
      expect(s.twoSided, isFalse);
    });

    test('one plug-in part alone: the learned factor stays', () {
      final old = Settings.fromJson(json(const []))
        ..roofParts = const [
          RoofPart(azimuthDeg: 180, tiltDeg: 90, panels: 2, plugIn: true),
        ];
      old
        ..yieldFactor = 0.9
        ..yieldFactorFor = old.baselineFingerprint;
      final s = Settings.fromJson(old.toJson());
      expect(s.plugInSolar, isTrue);
      expect(s.roofParts, isNull);
      expect(s.activeYieldFactor, 0.9);
    });

    test('a roof with one plug-in part stays as it is', () {
      final s = _twoSides()..addPlugInPart();
      final back = Settings.fromJson(s.toJson());
      expect(back.roofParts!.map((p) => '$p'),
          s.roofParts!.map((p) => '$p'));
      expect(back.baselineFingerprint, s.baselineFingerprint);
    });
  });

  group('Today', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    testWidgets('yesterday answered: the quiet link stays', (t) async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final now = roofToday();
        final log =
            YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
        log.expected[isoDay(DateTime(now.year, now.month, now.day - 1))] =
            20;
        await _openToday(t, s, log: log);
        expect(find.text(S.opbrengstLink), findsNothing);
        await t.tap(find.text(S.klopte));
        await _settle(t);
        expect(find.text(S.kloptGisteren), findsNothing);
        expect(find.text(S.opbrengstLink), findsOneWidget);
      });
    });

    testWidgets('"Kies eerst timer" only on the Vandaag tab', (t) async {
      await atRoofTime(9, 40, () async {
        await _openToday(t, _utrecht(confirmed: false));
        // R8 #5: the head gives a clock time ("laat hem rond … starten"),
        // so the day's card does not say "Kies eerst je timer" beside it.
        // u2today (D15): a planned start that has passed is "now".
        expect(
            find.textContaining('laat hem rond').evaluate().isNotEmpty ||
                find.textContaining('zet hem nu aan').evaluate().isNotEmpty,
            isTrue);
        expect(find.text(S.kiesEerstTimer), findsNothing);
        await t.tap(find.text(S.morgen).first);
        await _settle(t);
        expect(find.text(S.kiesEerstTimer), findsNothing);
      });
    });
  });
}
