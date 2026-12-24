// Group "advies" (internal notes §2): N7, what the app
// assumes about the panels as chips under the first advice
// (kAssumptionChips, ui/today/assumption_chips.dart), and N10, the quick
// answers behind the run's menu "Andere tijd" (kQuickAnswers,
// quickAnswersOnSun in core/also_good.dart).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/advies_n7_n10_test.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/assumption_chips.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'helpers_clock.dart';

const lat = 52.1, lon = 5.1;

/// A spring day in Utrecht, per hour (UTC 04–21), sunny where [sunny].
List<WeatherStep> springDay(bool Function(int h) sunny) => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: DateTime.utc(2027, 4, 10, h),
          duration: const Duration(hours: 1),
          ghi: sunny(h) ? 750.0 : 0.0,
          dni: sunny(h) ? 825.0 : 0.0,
          dhi: sunny(h) ? 190.0 : 0.0,
          temperatureC: 15,
          windMs: 3,
        ),
    ];

final roof = PvSystem(
  planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 6)],
);

DayPlan planFor(List<WeatherStep> steps, List<Appliance> appliances) =>
    buildDayPlan(
      steps: steps,
      acKw: acPowerSeries(roof, steps, lat, lon),
      appliances: appliances,
      someoneHome: true,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openToday(WidgetTester t, Settings s,
    {bool trialToday = false}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  // The trial started today: the first week of use.
  if (trialToday) {
    await t.runAsync(() => SharedPreferencesAsync()
        .setString('access_trial_start_utc', utcNow().toIso8601String()));
  }
  final now = roofToday(s.tzName);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'});

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
  });
  tearDown(() {
    usePlaceZone(null);
    assumptionChipsEnabled = kAssumptionChips;
    quickAnswersEnabled = kQuickAnswers;
  });

  group('N10: quickAnswersOnSun', () {
    test('a long sunny day, early: now, the latest good start, within 3 h',
        () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16),
          const [Appliance.washer]);
      final run = plan.runs.single;
      // 06:00 on the town's clock (04:00 UTC).
      final now = DateTime.utc(2027, 4, 10, 4);
      final q = quickAnswersOnSun(plan, run, nowUtc: now, notBeforeUtc: now)!;
      expect(q.plannedShare, greaterThanOrEqualTo(kAlsoGoodMinSunShare));
      // Now is possible (on the day, before the quiet hours), with less sun.
      expect(q.nowShare, isNotNull);
      expect(q.nowShare!, lessThan(q.plannedShare));
      // The latest start that is almost as good: a half hour, after the
      // planned start, within the V4 margins, on the same date.
      final latest = q.latestGoodUtc!;
      expect(placeFields(latest).minute % 30, 0);
      expect(latest.isBefore(run.startUtc), isFalse);
      expect(sameDate(placeFields(latest), placeFields(run.startUtc)), isTrue);
      // Within 3 hours: not after now + 3 h, on a half hour.
      if (run.startUtc.isAfter(now.add(kQuickWithin))) {
        final within = q.withinUtc!;
        expect(within.isAfter(now.add(kQuickWithin)), isFalse);
        expect(within.isBefore(now), isFalse);
        expect(q.withinShare, isNotNull);
        expect(q.withinShare!, lessThanOrEqualTo(q.plannedShare + 1e-9));
      } else {
        expect(q.withinUtc, isNull);
      }
    });

    test('the planned start within 3 hours: no third answer', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16),
          const [Appliance.washer]);
      final run = plan.runs.single;
      final now = run.startUtc.subtract(const Duration(hours: 1));
      final q = quickAnswersOnSun(plan, run, nowUtc: now, notBeforeUtc: now)!;
      expect(q.withinUtc, isNull);
      expect(q.withinShare, isNull);
    });

    test('late in the evening: no start now, no later good start', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16),
          const [Appliance.washer]);
      final run = plan.runs.single;
      // 23:00 on the town's clock: the run would end the next day.
      final now = DateTime.utc(2027, 4, 10, 21);
      final q = quickAnswersOnSun(plan, run, nowUtc: now, notBeforeUtc: now)!;
      expect(q.nowShare, isNull);
      expect(q.latestGoodUtc, isNull);
      expect(q.withinUtc, isNull);
    });

    test('nobody home yet: no start now', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16),
          const [Appliance.washer]);
      final run = plan.runs.single;
      final now = DateTime.utc(2027, 4, 10, 6);
      final q = quickAnswersOnSun(plan, run,
          nowUtc: now, notBeforeUtc: now.add(const Duration(hours: 4)))!;
      expect(q.nowShare, isNull);
    });

    test('the dryer never before the washing machine', () {
      final plan = planFor(springDay((h) => h >= 6 && h <= 17),
          const [Appliance.washer, Appliance.dryer]);
      final washer =
          plan.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
      final dryer =
          plan.runs.firstWhere((r) => r.appliance.id == Appliance.dryer.id);
      // Before the washer is done: the dryer cannot start now.
      final now = washer.startUtc;
      final q = quickAnswersOnSun(plan, dryer, nowUtc: now, notBeforeUtc: now)!;
      expect(q.nowShare, isNull);
      for (final t in [q.latestGoodUtc, q.withinUtc]) {
        if (t != null) expect(t.isBefore(washer.endUtc), isFalse);
      }
    });

    // fixer 97: the same number as "Dekt ± X% met zon" and "Waarom?",
    // also when a later run of the plan overlaps this one.
    test('the planned share is the row\'s own, with a later run', () {
      // A thin sun: not enough for both machines at once.
      final base = planFor([
        for (final w in springDay((h) => h >= 9 && h <= 15))
          WeatherStep(
              startUtc: w.startUtc,
              duration: w.duration,
              ghi: w.ghi * 0.3,
              dni: w.dni * 0.3,
              dhi: w.dhi * 0.3,
              temperatureC: 15,
              windMs: 3),
      ], const [Appliance.washer, Appliance.dishwasher]);
      final washer =
          base.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
      // The dishwasher starts an hour after the washer: their runs overlap.
      final later = PlannedRun(
          appliance: Appliance.dishwasher,
          startUtc: washer.startUtc.add(const Duration(hours: 1)));
      final plan = DayPlan(
          verdict: base.verdict,
          windowStartUtc: base.windowStartUtc,
          windowEndUtc: base.windowEndUtc,
          maxSurplusKw: base.maxSurplusKw,
          runs: [washer, later],
          gain: base.gain);
      final gain = plan.gain!;
      final now = DateTime.utc(2027, 4, 10, 4);
      final q =
          quickAnswersOnSun(plan, washer, nowUtc: now, notBeforeUtc: now)!;
      final row = countedSunShare(gain, Appliance.washer, washer.startUtc,
          earlierRuns(plan.runs, Appliance.washer.id, washer.startUtc));
      expect(q.plannedShare, closeTo(row, 1e-9));
      // The later run does take sun the washer could use: without the fix
      // the sheet gave a lower number than the row.
      expect(countedSunShare(gain, Appliance.washer, washer.startUtc, [later]),
          lessThan(row - 0.01));
    });

    test('a grey day: no answers', () {
      final plan = planFor(springDay((h) => false), const [Appliance.washer]);
      final run = PlannedRun(
          appliance: Appliance.washer, startUtc: DateTime.utc(2027, 4, 10, 11));
      final now = DateTime.utc(2027, 4, 10, 6);
      expect(
          quickAnswersOnSun(plan, run, nowUtc: now, notBeforeUtc: now), isNull);
    });
  });

  group('N10: the menu item', () {
    Future<void> pumpMenu(WidgetTester t, {VoidCallback? onQuick}) =>
        t.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: SkipMenu(
                  applianceId: 'wasmachine', onPick: (_) {}, onQuick: onQuick),
            ),
          ),
        ));

    testWidgets('offered with its explanation, and it answers', (t) async {
      var asked = 0;
      await pumpMenu(t, onQuick: () => asked++);
      await t.tap(find.text(S.andersMenu));
      await t.pumpAndSettle();
      expect(find.text(S.snelVragen), findsOneWidget);
      expect(find.text(S.snelVragenUitleg), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('snel_vragen_wasmachine')));
      await t.pumpAndSettle();
      expect(asked, 1);
    });

    testWidgets('not offered without a callback', (t) async {
      await pumpMenu(t);
      await t.tap(find.text(S.andersMenu));
      await t.pumpAndSettle();
      expect(find.text(S.snelVragen), findsNothing);
    });

    testWidgets('on Today: the sheet with the planned start', (t) =>
        atRoofTime(7, 0, () async {
          await _openToday(t, _utrecht());
          final menu = find.byKey(const ValueKey('keuzes_wasmachine'));
          if (menu.evaluate().isEmpty) {
            // A day of the year without a sun plan for the washer (the
            // fake weather follows the season): nothing to ask.
            return;
          }
          await t.tap(menu);
          await t.pumpAndSettle();
          await t.tap(find.byKey(const ValueKey('snel_vragen_wasmachine')));
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
          expect(find.byKey(const ValueKey('snel_gepland')), findsOneWidget);
          expect(t.takeException(), isNull);
        }));

    testWidgets('on Today: switched off, no item', (t) =>
        atRoofTime(7, 0, () async {
          quickAnswersEnabled = false;
          await _openToday(t, _utrecht());
          final menu = find.byKey(const ValueKey('keuzes_wasmachine'));
          if (menu.evaluate().isEmpty) return;
          await t.tap(menu);
          await t.pumpAndSettle();
          expect(find.byKey(const ValueKey('snel_vragen_wasmachine')),
              findsNothing);
        }));
  });

  group('N7: when the chips show', () {
    Settings fresh() => _utrecht()
      ..openAsks = {Settings.askAssumptions}
      ..azimuthDeg = 180
      ..tiltDeg = 35
      ..wpPerPanel = 430;

    test('the start\'s panels, open, first week: shown', () {
      final s = fresh();
      expect(panelDetailsAssumed(s), isTrue);
      expect(assumptionChipsDue(s, firstWeek: true), isTrue);
    });

    test('not after the first week, after "Klopt", or when switched off',
        () {
      expect(assumptionChipsDue(fresh(), firstWeek: false), isFalse);
      expect(
          assumptionChipsDue(fresh()..openAsks = {}, firstWeek: true), isFalse);
      assumptionChipsEnabled = false;
      expect(assumptionChipsDue(fresh(), firstWeek: true), isFalse);
    });

    test('not once the user set the panels', () {
      expect(assumptionChipsDue(fresh()..wpPerPanel = 400, firstWeek: true),
          isFalse);
      expect(assumptionChipsDue(fresh()..tiltDeg = 20, firstWeek: true),
          isFalse);
      expect(assumptionChipsDue(fresh()..azimuthDeg = 90, firstWeek: true),
          isFalse);
    });

    test('not while the timer question is open', () {
      final s = fresh()..timersConfirmed = false;
      expect(timerUnknown(s), isTrue);
      expect(assumptionChipsDue(s, firstWeek: true), isFalse);
    });

    test('kept in the backup with the other open asks', () {
      final s = fresh();
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.openAsks, contains(Settings.askAssumptions));
    });
  });

  group('N7: the chips', () {
    Future<void> pumpChips(WidgetTester t, Settings s,
            {VoidCallback? onChange, VoidCallback? onConfirm}) =>
        t.pumpWidget(MaterialApp(
          home: Scaffold(
            body: AssumptionChips(
                settings: s,
                onChange: onChange ?? () {},
                onConfirm: onConfirm ?? () {}),
          ),
        ));

    testWidgets('the side, the tilt, the power; a tap changes, "Klopt" hides',
        (t) async {
      final s = _utrecht()
        ..azimuthDeg = 180
        ..tiltDeg = 35
        ..wpPerPanel = 430;
      var changed = 0, confirmed = 0;
      await pumpChips(t, s,
          onChange: () => changed++, onConfirm: () => confirmed++);
      expect(find.text('De app neemt aan:'), findsOneWidget);
      expect(find.text('Zuid'), findsOneWidget);
      expect(find.text('35° schuin'), findsOneWidget);
      // Verbeteringen I: watt-peak, as Settings writes it.
      expect(find.text(S.aannameChipWatt(S.wp(430))), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('aanname_knopje_1')));
      expect(changed, 1);
      await t.tap(find.byKey(const ValueKey('aanname_klopt')));
      expect(confirmed, 1);
    });

    testWidgets('large letters and every language: no overflow', (t) async {
      t.view.physicalSize = const Size(320 * 3, 900 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        await t.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
                size: Size(320, 900), textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: AssumptionChips(
                  settings: _utrecht(), onChange: () {}, onConfirm: () {}),
            ),
          ),
        ));
        expect(t.takeException(), isNull, reason: l.name);
      }
    });

    // Fixer 99 (r254): a chip opens Settings with the fold "Meer
    // details" open, where the side, the roof and the watts are.
    testWidgets('Settings from the chips: the panel details open', (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      Widget app(Widget home) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: home);
      final watts = find.text(S.wattPerPaneelKort, skipOffstage: false);
      await t.pumpWidget(app(SettingsScreen(
          settings: _utrecht()..hasPanels = true, openBattery: true)));
      await t.pumpAndSettle();
      expect(watts, findsNothing);
      await t.pumpWidget(app(SettingsScreen(
          key: const ValueKey('again'),
          settings: _utrecht()..hasPanels = true,
          openBattery: true,
          openPanelDetails: true)));
      await t.pumpAndSettle();
      expect(watts, findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('on Today: not after the first week', (t) =>
        atRoofTime(7, 0, () async {
          final s = _utrecht()..openAsks = {Settings.askAssumptions};
          await _openToday(t, s);
          expect(find.byKey(const ValueKey('aanname_knopjes')), findsNothing);
        }));

    testWidgets('on Today: under the day\'s card, and gone after "Klopt"',
        (t) => atRoofTime(7, 0, () async {
              final s = _utrecht()..openAsks = {Settings.askAssumptions};
              await _openToday(t, s, trialToday: true);
              final chips = find.byKey(const ValueKey('aanname_knopjes'));
              if (find.byKey(const ValueKey('hero_title')).evaluate().isEmpty) {
                // No day's card (a grey season day of the fake weather):
                // nothing to check.
                return;
              }
              expect(chips, findsOneWidget);
              final hero = t.getRect(find.byKey(const ValueKey('hero_title')));
              expect(t.getRect(chips).top, greaterThan(hero.top));
              await t.tap(find.byKey(const ValueKey('aanname_klopt')));
              await _settle(t);
              expect(chips, findsNothing);
              expect(s.openAsks, isNot(contains(Settings.askAssumptions)));
            }));
  });

  group('the new texts', () {
    tearDown(() => useLanguage(AppLanguage.nl));

    test('every language: the numbers and times are in the text', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.aannameChipHoek(35), contains('35'), reason: l.name);
        expect(S.aannameChipWatt('430 W'), contains('430 W'), reason: l.name);
        expect(S.snelGepland('12:30', 80), contains('12:30'), reason: l.name);
        expect(S.snelGepland('12:30', 80), contains('80'), reason: l.name);
        expect(S.snelNu(40), contains('40'), reason: l.name);
        expect(S.snelUiterlijk('14:00'), contains('14:00'), reason: l.name);
        final binnen = S.snelBinnen(S.duurKort(180), '09:30', 55);
        expect(binnen, contains('09:30'), reason: l.name);
        expect(binnen, contains('55'), reason: l.name);
        for (final text in [
          S.aannameChipsKop,
          S.aannameChipsKlopt,
          S.aannameChipsHint,
          S.snelVragen,
          S.snelVragenUitleg,
        ]) {
          expect(text.trim(), isNotEmpty, reason: l.name);
        }
      }
    });
  });
}
