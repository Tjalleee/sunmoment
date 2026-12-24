// V7 simple1 (config.dart, kSimpleView): "Eenvoudige weergave".
//
//  - the advice of the simple view from the plan's rows (pure);
//  - Today in the simple view: one card with the act, "Klaar rond …" and
//    one button; no coming days, no other cards; "Alles laten zien";
//  - at 200% text: no overflow, and the accessibility guidelines (48 dp,
//    labels, contrast, a pressable button) in light and dark;
//  - the switch in Settings, only with the feature on, stored on the phone.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/eenvoudig_v7_test.dart
import 'dart:math';
import 'dart:ui' show CheckedState, Tristate;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/high_contrast.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/simple_view.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/language_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/run_button.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/simple_view.dart';

import 'helpers_a11y.dart';
import 'helpers_box.dart';

// ---------------------------------------------------------------- pure

DateTime _june(int h, [int m = 0]) =>
    placeToUtc(DateTime(2027, 6, 15, h, m));

/// A sunny day: washer (ready-in timer) at 11:00, dishwasher at 12:00,
/// dryer (no timer) at 13:00 (as test/plan_row_model_test.dart).
DayPlan _plan() => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _june(10),
      windowEndUtc: _june(17),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: Appliance.washer, startUtc: _june(11)),
        PlannedRun(appliance: Appliance.dishwasher, startUtc: _june(12)),
        PlannedRun(appliance: Appliance.dryer, startUtc: _june(13)),
      ],
    );

PlanRows _rows(DateTime nowUtc,
        {Map<String, DateTime?> started = const {},
        bool timerUnknown = false,
        String? heroId}) =>
    PlanRows.of(
        plan: _plan(),
        runs: runViews(_plan(), nowUtc, started: started),
        nowUtc: nowUtc,
        today: true,
        started: started,
        timerUnknown: timerUnknown,
        heroId: heroId);

// ---------------------------------------------------------------- widgets

final _day = DateTime(2026, 11, 3);

/// 09:40 on a sunny Tuesday in Berlin: runs ahead.
Future<T> _at<T>(Future<T> Function() body) {
  usePlaceZone('Europe/Berlin');
  return withClock(
      Clock.fixed(
          placeToUtc(DateTime(_day.year, _day.month, _day.day, 9, 40))),
      body);
}

Settings _berlin() => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.52,
    lon: 13.40,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    homecomingHour: 18,
    timersConfirmed: true);

TodayScreen _today(Settings s) => TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
          cloudFactorPerDay: const [1.0, 0.6]),
    );

final _dark = ValueNotifier(false);
final _scale = ValueNotifier(1.0);

Widget _app(Widget home) => ValueListenableBuilder(
      valueListenable: _dark,
      builder: (_, dark, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values)
            Locale(l.languageCode, l.countryCode)
        ],
        locale: Locale(
            appLanguage.value.languageCode, appLanguage.value.countryCode),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: _scale,
          builder: (context, scale, _) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: home,
      ),
    );

void _view(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = size * 2.0;
}

Future<void> _settle(WidgetTester t) async {
  for (var k = 0; k < 8; k++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester t, Widget home,
    {Map<String, Object> prefs = const {}}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(prefs);
  String? shifts;
  ShiftLog.read = () async => shifts;
  ShiftLog.write = (v) async => shifts = v;
  await t.pumpWidget(_app(home));
  await _settle(t);
}

/// The view grows until no vertical list scrolls: the guidelines only see
/// what is on screen.
Future<void> _growToFit(WidgetTester t, double width) async {
  for (var k = 0; k < 5; k++) {
    final rest = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((s) => s.position)
        .where((p) => p.axis == Axis.vertical && p.hasContentDimensions)
        .fold(0.0, (m, p) => max(m, p.maxScrollExtent));
    if (rest <= 0) return;
    _view(t, Size(width, t.view.physicalSize.height / 2 + rest));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<List<String>> _guidelines(WidgetTester t) async {
  final failures = <String>[];
  for (final scale in [1.0, 2.0]) {
    _scale.value = scale;
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await _growToFit(t, 360);
    for (final dark in [false, true]) {
      _dark.value = dark;
      for (var k = 0; k < 3; k++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      for (final g in [
        androidTapTargetGuideline,
        iOSTapTargetGuideline,
        labeledTapTargetGuideline,
        textContrastGuideline,
        buttonsCanBePressed,
      ]) {
        final r = await g.evaluate(t);
        if (!r.passed) {
          failures.add('x$scale ${dark ? 'dark' : 'light'} '
              '${g.description}:\n${r.reason}');
        }
      }
    }
  }
  return failures;
}

/// Nodes a screen reader can tap that do not say what they are (no button,
/// link, switch, toggle, text field or slider): TalkBack then reads only
/// the words, and the user cannot hear that a tap does something.
List<String> _tapsWithoutRole(WidgetTester t) {
  final out = <String>[];
  void visit(SemanticsNode n) {
    final d = n.getSemanticsData();
    final f = d.flagsCollection;
    if (!n.isMergedIntoParent &&
        !n.isInvisible &&
        d.hasAction(SemanticsAction.tap) &&
        !f.isButton &&
        !f.isLink &&
        !f.isTextField &&
        !f.isSlider &&
        f.isChecked == CheckedState.none &&
        f.isToggled == Tristate.none &&
        f.isSelected == Tristate.none) {
      out.add('"${d.label.replaceAll('\n', ' ')}" at ${n.rect}');
    }
    n.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return out;
}

void main() {
  group('the advice (pure)', () {
    setUp(() {
      usePlaceZone('Europe/Amsterdam');
      useLanguage(AppLanguage.nl);
    });
    tearDown(() => usePlaceZone(null));

    test('the morning: the washer, its timer setting and when it is done',
        () {
      final rows = _rows(_june(8));
      final a = simpleAdviceOf(rows)!;
      final washer = rows.rows.first;
      expect(a.applianceId, 'wasmachine');
      expect(a.act, washer.line);
      expect(a.act, S.zetTimerOp(S.uren(washer.view.instr.delay!)));
      expect(a.ready, S.klaarRondZin(clockAt(washer.view.readyUtc)));
      expect(a.row.button, isTrue);
    });

    test('the run the day card names goes first', () {
      final a = simpleAdviceOf(_rows(_june(8), heroId: 'vaatwasser'),
          heroId: 'vaatwasser')!;
      expect(a.applianceId, 'vaatwasser');
    });

    test('a run marked done gives way to the next; all done: none', () {
      final one = simpleAdviceOf(
          _rows(_june(8), started: {'wasmachine': _june(11)}))!;
      expect(one.applianceId, 'vaatwasser');
      expect(
          simpleAdviceOf(_rows(_june(8), started: {
            'wasmachine': _june(11),
            'vaatwasser': _june(12),
            'wasdroger': _june(13),
          })),
          isNull);
    });

    test('the timer not chosen yet: the start and the end in clock times',
        () {
      final a = simpleAdviceOf(_rows(_june(8), timerUnknown: true))!;
      expect(a.applianceId, 'wasmachine');
      expect(a.act, S.startRond('11:00'));
      final end = round5(
          _june(11).add(Appliance.washer.programDuration));
      expect(a.ready, S.klaarRondZin(clockAt(end)));
    });

    test('every run over: none (the day card speaks)', () {
      expect(simpleAdviceOf(_rows(_june(18))), isNull);
    });
  });

  group('Today in the simple view', () {
    setUp(() {
      _dark.value = false;
      _scale.value = 1.0;
      simpleViewEnabled = true;
      simpleViewChosen.value = true;
      useLanguage(AppLanguage.de);
    });
    tearDown(() {
      simpleViewEnabled = kSimpleView;
      simpleViewChosen.value = false;
      useLanguage(AppLanguage.nl);
    });

    testWidgets('one card, one button, no coming days; "show all" undoes it',
        (t) async {
      _view(t, const Size(360, 2400));
      addTearDown(t.view.reset);
      await _at(() async {
        await _open(t, _today(_berlin()));
        expect(find.byKey(const ValueKey('eenvoudig_kaart')), findsOneWidget);
        expect(find.byKey(const ValueKey('eenvoudig_actie')), findsOneWidget);
        expect(find.byKey(const ValueKey('eenvoudig_klaar')), findsOneWidget);
        expect(find.byType(AangezetButton), findsOneWidget);
        // The coming days and the day card's chart are not there.
        expect(find.byKey(const ValueKey('dag_tik_2')), findsNothing);
        expect(find.byKey(const ValueKey('hero_act')), findsNothing);
        await t.tap(find.byKey(const ValueKey('eenvoudig_alles')));
        await _settle(t);
        expect(find.byKey(const ValueKey('eenvoudig_kaart')), findsNothing);
        expect(find.byType(AangezetButton), findsWidgets);
      });
    });

    testWidgets('the button marks the run and the next one takes its place',
        (t) async {
      _view(t, const Size(360, 2400));
      addTearDown(t.view.reset);
      await _at(() async {
        await _open(t, _today(_berlin()));
        final first =
            t.widget<Text>(find.byKey(const ValueKey('eenvoudig_naam'))).data;
        await t.tap(find.descendant(
            of: find.byType(AangezetButton),
            matching: find.byType(FilledButton)));
        await _settle(t);
        final next =
            t.widget<Text>(find.byKey(const ValueKey('eenvoudig_naam'))).data;
        expect(next, isNot(first));
      });
    });

    testWidgets('with the feature off, the full Today', (t) async {
      simpleViewEnabled = false;
      _view(t, const Size(360, 2400));
      addTearDown(t.view.reset);
      await _at(() async {
        await _open(t, _today(_berlin()));
        expect(find.byKey(const ValueKey('eenvoudig_kaart')), findsNothing);
        expect(find.byKey(const ValueKey('hero_act')), findsOneWidget);
      });
    });

    for (final lang in [AppLanguage.de, AppLanguage.nl, AppLanguage.ar]) {
      testWidgets('200% text, light and dark: guidelines, no overflow '
          '(${lang.name})', (t) async {
        useLanguage(lang);
        final semantics = t.ensureSemantics();
        _view(t, const Size(360, 2400));
        addTearDown(t.view.reset);
        await _at(() async {
          await _open(t, _today(_berlin()));
          expect(
              find.byKey(const ValueKey('eenvoudig_kaart')), findsOneWidget);
          final failures = await _guidelines(t);
          expect(failures, isEmpty, reason: failures.join('\n\n'));
        });
        semantics.dispose();
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('a narrow phone at 200%: no overflow', (t) async {
      _view(t, const Size(320, 2400));
      addTearDown(t.view.reset);
      _scale.value = 2.0;
      await _at(() async {
        await _open(t, _today(_berlin()));
        await _growToFit(t, 320);
        expect(find.byKey(const ValueKey('eenvoudig_kaart')), findsOneWidget);
      });
      expect(t.takeException(), isNull);
    });
  });

  group('accessibility pass: Today and Settings', () {
    setUp(() {
      _dark.value = false;
      _scale.value = 1.0;
      useLanguage(AppLanguage.de);
    });
    tearDown(() {
      simpleViewEnabled = kSimpleView;
      simpleViewChosen.value = false;
      useLanguage(AppLanguage.nl);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('Today at ${scale * 100}%: every tap says what it is',
          (t) async {
        final semantics = t.ensureSemantics();
        _view(t, const Size(360, 2400));
        addTearDown(t.view.reset);
        _scale.value = scale;
        await _at(() async {
          await _open(t, _today(_berlin()));
          await _growToFit(t, 360);
          expect(_tapsWithoutRole(t), isEmpty);
        });
        semantics.dispose();
        expect(t.takeException(), isNull);
      });
    }

    // The week card and the month card are cards one taps as a whole:
    // they say "button" (they read as plain text before).
    for (final (name, key, prefs) in [
      (
        'the week card',
        'zonweek_kaart',
        <String, Object>{
          'month_card_closed_v1': '2026-10',
          boxKey: boxTurnJson(BoxCard.week),
        }
      ),
      ('the month card', null, <String, Object>{}),
    ]) {
      testWidgets('Today with $name: every tap says what it is', (t) async {
        final semantics = t.ensureSemantics();
        _view(t, const Size(360, 2400));
        addTearDown(t.view.reset);
        await _at(() async {
          // ignore: invalid_use_of_visible_for_testing_member
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.withData(prefs);
          await t.runAsync(SunLog([
            for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
            '2026-11-02|wasmachine',
          ], null, 20.0)
              .save);
          await t.pumpWidget(_app(_today(_berlin())));
          await _settle(t);
          await _growToFit(t, 360);
          expect(
              key != null
                  ? find.byKey(ValueKey(key))
                  : find.text(S.maandTitel(10)),
              findsOneWidget);
          expect(_tapsWithoutRole(t), isEmpty);
        });
        semantics.dispose();
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('Settings with the switch: guidelines at 100% and 200%, '
        'every tap says what it is', (t) async {
      simpleViewEnabled = true;
      final semantics = t.ensureSemantics();
      _view(t, const Size(360, 2400));
      addTearDown(t.view.reset);
      await _at(() async {
        await _open(t, SettingsScreen(settings: _berlin()));
        expect(find.byKey(const ValueKey('eenvoudig_schakelaar')),
            findsOneWidget);
        final failures = await _guidelines(t);
        expect(failures, isEmpty, reason: failures.join('\n\n'));
        expect(_tapsWithoutRole(t), isEmpty);
      });
      semantics.dispose();
      expect(t.takeException(), isNull);
    });
  });

  group('the switch in Settings', () {
    Widget group(Settings s) => _app(Scaffold(
        body: SingleChildScrollView(
            child: LanguageGroup(s: s, edit: (f) => f()))));

    tearDown(() {
      simpleViewEnabled = kSimpleView;
      simpleViewChosen.value = false;
    });

    testWidgets('only with the feature on; stored on this phone', (t) async {
      final s = _berlin();
      simpleViewEnabled = false;
      await _open(t, group(s));
      expect(find.byKey(const ValueKey('eenvoudig_schakelaar')), findsNothing);

      simpleViewEnabled = true;
      await _open(t, group(s));
      final sw = find.byKey(const ValueKey('eenvoudig_schakelaar'));
      await t.ensureVisible(sw);
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
      expect(t.getSize(sw).height, greaterThanOrEqualTo(48));
      await t.tap(sw);
      await _settle(t);
      expect(simpleViewChosen.value, isTrue);
      expect(simpleViewShown, isTrue);
      expect(await SharedPreferencesAsync().getBool(simpleViewKey), isTrue);
      // Read back at the next start.
      simpleViewChosen.value = false;
      await t.runAsync(loadSimpleView);
      expect(simpleViewChosen.value, isTrue);
      await t.tap(sw);
      await _settle(t);
      expect(await SharedPreferencesAsync().getBool(simpleViewKey), isNull);
    });
  });

  // contrast1 (config.dart, kOwnHighContrast): the own "Meer contrast".
  group('the contrast switch in Settings', () {
    Widget group(Settings s) => _app(Scaffold(
        body: SingleChildScrollView(
            child: LanguageGroup(s: s, edit: (f) => f()))));

    tearDown(() {
      ownHighContrastEnabled = kOwnHighContrast;
      highContrastChosen.value = false;
    });

    testWidgets('only with the feature on; stored on this phone', (t) async {
      expect(kOwnHighContrast, isTrue); // on since 5 December 2026
      final s = _berlin();
      ownHighContrastEnabled = false;
      await _open(t, group(s));
      expect(find.byKey(const ValueKey('contrast_schakelaar')), findsNothing);
      highContrastChosen.value = true;
      expect(highContrastShown, isFalse);
      highContrastChosen.value = false;

      ownHighContrastEnabled = true;
      await _open(t, group(s));
      final sw = find.byKey(const ValueKey('contrast_schakelaar'));
      await t.ensureVisible(sw);
      expect(t.widget<SwitchListTile>(sw).value, isFalse);
      expect(t.getSize(sw).height, greaterThanOrEqualTo(48));
      await t.tap(sw);
      await _settle(t);
      expect(highContrastShown, isTrue);
      expect(await SharedPreferencesAsync().getBool(highContrastKey), isTrue);
      highContrastChosen.value = false;
      await t.runAsync(loadHighContrast);
      expect(highContrastChosen.value, isTrue);
      await t.tap(sw);
      await _settle(t);
      expect(await SharedPreferencesAsync().getBool(highContrastKey), isNull);
    });
  });
}
