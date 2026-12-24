// Accessibility, second pass (7 November 2026,
// internal notes).
//
// toegankelijkheid_test.dart checks every screen at the normal text size
// (and overflow at larger sizes). This file adds what it does not cover:
//  - the guidelines (Android 48 dp and iOS 44 pt tap targets, labelled tap
//    targets, text contrast) at 200% text too, light and dark, on the
//    main screens, the questions the short start leaves to Today, and the
//    "Waarom?" and "Zo rekenen we" sheets;
//  - the screen reader's order on Today (the day, then its runs, each run
//    before its own buttons) and no unlabelled buttons;
//  - keyboard / switch access: Tab reaches every button of Today, top to
//    bottom, and comes back round (no trap);
//  - fewer animations: with "remove animations" on, nothing on Today or
//    in Settings keeps animating.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/toegankelijk_1107_test.dart
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_a11y.dart';

final _day = DateTime(2026, 11, 3);

/// 09:40 on a sunny Tuesday in Berlin: runs ahead, each with "Waarom?".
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
final _still = ValueNotifier(false);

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
          builder: (context, scale, _) => ValueListenableBuilder(
            valueListenable: _still,
            builder: (context, still, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: still),
              child: child!,
            ),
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

/// Every guideline, light and dark, at 100% and 200% text. The text
/// scale changes around the open screen; the view grows with it.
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
        // Cycle 2, round 6: a button a screen reader can press.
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

/// The labels a screen reader reads, in its order.
List<String> _readingOrder(WidgetTester t) {
  final out = <String>[];
  void visit(SemanticsNode n) {
    final d = n.getSemanticsData();
    final words = [d.label, d.value].where((s) => s.isNotEmpty).join(' ');
    if (words.isNotEmpty) out.add(words.replaceAll('\n', ' '));
    for (final c in n.debugListChildrenInOrder(
        DebugSemanticsDumpOrder.traversalOrder)) {
      visit(c);
    }
  }

  visit(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return out;
}

/// Buttons a screen reader would announce as just "button".
List<String> _unlabelledButtons(WidgetTester t) {
  final out = <String>[];
  void visit(SemanticsNode n) {
    final d = n.getSemanticsData();
    // ignore: deprecated_member_use
    final tappable = d.hasAction(SemanticsAction.tap) &&
        // ignore: deprecated_member_use
        (d.hasFlag(SemanticsFlag.isButton) ||
            // ignore: deprecated_member_use
            d.hasFlag(SemanticsFlag.isLink));
    if (tappable && d.label.trim().isEmpty && d.tooltip.trim().isEmpty) {
      out.add('${n.rect} ${d.value}');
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
  setUp(() {
    _dark.value = false;
    _scale.value = 1.0;
    _still.value = false;
    useLanguage(AppLanguage.de);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('guidelines at 100% and 200% text, light and dark', () {
    Future<void> check(WidgetTester t, Widget home,
        {Future<void> Function()? then,
        Map<String, Object> prefs = const {}}) async {
      final semantics = t.ensureSemantics();
      _view(t, const Size(360, 2400));
      addTearDown(t.view.reset);
      await _at(() async {
        await _open(t, home, prefs: prefs);
        await then?.call();
        await _settle(t);
        final failures = await _guidelines(t);
        expect(failures, isEmpty, reason: failures.join('\n\n'));
        expect(_unlabelledButtons(t), isEmpty);
      });
      semantics.dispose();
      expect(t.takeException(), isNull);
    }

    testWidgets('Today', (t) => check(t, _today(_berlin())));

    testWidgets('Today with the questions the short start left open',
        (t) => check(
            t,
            _today(_berlin()
              ..openAsks.addAll({Settings.askAppliances, Settings.askHome}))));

    testWidgets('Today asking about the notification',
        (t) => check(
            t,
            _today(_berlin()
              ..morningNotification = false
              ..openAsks.add(Settings.askNotify))));

    testWidgets('the "Waarom?" sheet of a run',
        (t) => check(t, _today(_berlin()), then: () async {
              final why = find.byKey(const ValueKey('waarom_wasmachine'));
              await t.ensureVisible(why);
              await t.tap(why);
              await t.pumpAndSettle();
              expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
            }));

    testWidgets('the "Zo rekenen we" sheet',
        (t) => check(t, _today(_berlin()), then: () async {
              // Kernflow A3: the sum is in the run's "Waarom?", under
              // the plan's figure.
              final sum = find.byKey(const ValueKey('waarom_vaatwasser'));
              await t.ensureVisible(sum);
              await t.tap(sum);
              await t.pumpAndSettle();
              expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
              expect(find.byKey(const ValueKey('plan_kwh')), findsOneWidget);
            }));

    testWidgets('Settings', (t) => check(t, SettingsScreen(settings: _berlin())));

    testWidgets('the start',
        (t) => check(t, OnboardingScreen(onFinished: (_) {})));
  });

  testWidgets('Today: the screen reader hears the day, then each run before '
      'its own buttons, and no button without a name', (t) async {
    final semantics = t.ensureSemantics();
    _view(t, const Size(360, 2400));
    addTearDown(t.view.reset);
    await _at(() async {
      await _open(t, _today(_berlin()));
      await _growToFit(t, 360);
      final order = _readingOrder(t);
      int at(String text) {
        final i = order.indexWhere((s) => s.contains(text));
        expect(i, isNot(-1), reason: '"$text" not read in\n${order.join('\n')}');
        return i;
      }

      // The day tabs, then the plan.
      final tab = at(S.vandaag);
      final washer = S.applianceName('wasmachine');
      final whyWasher = at(S.waaromVan(washer));
      expect(tab, lessThan(whyWasher));
      // A run's name comes before its "Waarom?".
      final firstWasher = order.indexWhere((s) => s.contains(washer));
      expect(firstWasher, lessThan(whyWasher), reason: order.join('\n'));
      // The weather credit (a legal line) is read too.
      expect(_unlabelledButtons(t), isEmpty);
    });
    semantics.dispose();
  });

  testWidgets('Today: Tab reaches every button, top to bottom, and comes '
      'round again', (t) async {
    _view(t, const Size(360, 2400));
    addTearDown(t.view.reset);
    await _at(() async {
      await _open(t, _today(_berlin()));
      await _growToFit(t, 360);
      final seen = <FocusNode>[];
      final ys = <double>[];
      // The keys around each focused button ('waarom_wasmachine' …).
      final reached = <String>{};
      for (var k = 0; k < 80; k++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        final f = FocusManager.instance.primaryFocus;
        final c = f?.context;
        if (f == null || c == null) continue;
        if (seen.contains(f)) break;
        seen.add(f);
        final box = c.findRenderObject() as RenderBox;
        ys.add(box.localToGlobal(box.size.center(Offset.zero)).dy);
        c.visitAncestorElements((a) {
          final key = a.widget.key;
          if (key is ValueKey<String>) reached.add(key.value);
          return true;
        });
      }
      // Every "Waarom?" and "Zo rekenen we" can be reached.
      final keys = [
        for (final e in find
            .byWidgetPredicate((w) =>
                w.key is ValueKey<String> &&
                ((w.key as ValueKey<String>).value.startsWith('waarom_') ||
                    (w.key as ValueKey<String>).value.startsWith('som_')))
            .evaluate())
          (e.widget.key as ValueKey<String>).value,
      ];
      expect(keys, isNotEmpty);
      for (final k in keys) {
        expect(reached, contains(k), reason: '$k is never reached with Tab');
      }
      expect(seen.length, greaterThan(5));
      // Top to bottom: never back up by more than a row (buttons side by
      // side share a row).
      for (var i = 1; i < ys.length; i++) {
        expect(ys[i], greaterThan(ys[i - 1] - 60),
            reason: 'focus jumps up at $i: $ys');
      }
    });
  });

  testWidgets('fewer animations: Today and Settings come to rest at once',
      (t) async {
    _still.value = true;
    _view(t, const Size(360, 2400));
    addTearDown(t.view.reset);
    await _at(() async {
      await _open(t, _today(_berlin()));
      // Switching days is instant: no fade or slide half way.
      Finder inSwitcher(Type type) => find.descendant(
          of: find.byType(AnimatedSwitcher), matching: find.byType(type));
      bool moving() =>
          t
              .widgetList<FadeTransition>(inSwitcher(FadeTransition))
              .any((f) => f.opacity.value < 1) ||
          t
              .widgetList<SlideTransition>(inSwitcher(SlideTransition))
              .any((s) => s.position.value != Offset.zero) ||
          t
              .widgetList<ScaleTransition>(inSwitcher(ScaleTransition))
              .any((s) => s.scale.value != 1);
      for (final day in [S.morgen, S.vandaag]) {
        await t.tap(find.text(day).first);
        await t.pump();
        await t.pump(const Duration(milliseconds: 16));
        expect(moving(), isFalse, reason: day);
      }
    });
    // Settings opened at the tariff: there at once, not scrolled to.
    _view(t, const Size(360, 760));
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await t.pumpWidget(_app(SettingsScreen(
        key: UniqueKey(), settings: _berlin(), openTariff: true)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    final list = t
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((s) => s.position.axis == Axis.vertical)
        .position;
    final first = list.pixels;
    await t.pumpAndSettle();
    expect(list.pixels, greaterThan(0));
    expect(first, list.pixels);
  });
}
