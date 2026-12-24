// Android 15 edge to edge (owner's list, item 9): an app that targets SDK
// 35 or higher is drawn behind the status bar and the navigation bar, and
// MainActivity turns this on for older Android too. These tests pump the
// screens with a status bar of 48 dp on top, a navigation bar of 48 dp
// below (three buttons), a keyboard, or the buttons at the side (phone held
// sideways), and check that no important control is under a bar.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/system_bars.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_clock.dart';

const _dpr = 2.0;
const _w = 400.0;
const _h = 800.0;
const _bar = 48.0;
const _keyboard = 300.0;

/// A phone of 400 x 800 dp with a status bar and a three-button
/// navigation bar of 48 dp each; with [keyboard] the keyboard is open
/// (it covers the navigation bar, as on Android).
void _phone(WidgetTester t, {bool keyboard = false}) {
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = const Size(_w, _h) * _dpr;
  t.view.viewPadding =
      const FakeViewPadding(top: _bar * _dpr, bottom: _bar * _dpr);
  t.view.padding = keyboard
      ? const FakeViewPadding(top: _bar * _dpr)
      : const FakeViewPadding(top: _bar * _dpr, bottom: _bar * _dpr);
  if (keyboard) {
    t.view.viewInsets = const FakeViewPadding(bottom: _keyboard * _dpr);
  }
  addTearDown(t.view.reset);
}

Widget _app(Widget home, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: buildTheme(brightness),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: (context, child) => SystemBars(child: child!),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// [f] stands between the status bar and the navigation bar (or the top
/// of the keyboard, [bottom]).
void _clear(WidgetTester t, Finder f, {double bottom = _h - _bar}) {
  final r = t.getRect(f);
  expect(r.top, greaterThanOrEqualTo(_bar),
      reason: '${f.describeMatch(Plurality.one)} starts at ${r.top}, '
          'under the status bar');
  expect(r.bottom, lessThanOrEqualTo(bottom),
      reason: '${f.describeMatch(Plurality.one)} ends at ${r.bottom}, '
          'under the bar or the keyboard (from $bottom)');
}

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });

  group('the bars themselves', () {
    test('icons in the app\'s light or dark, the colours left to the window',
        () {
      final light = systemBarsStyle(Brightness.light);
      expect(light.statusBarIconBrightness, Brightness.dark);
      expect(light.systemNavigationBarIconBrightness, Brightness.dark);
      // iOS: dark text on a light screen.
      expect(light.statusBarBrightness, Brightness.light);
      final dark = systemBarsStyle(Brightness.dark);
      expect(dark.statusBarIconBrightness, Brightness.light);
      expect(dark.systemNavigationBarIconBrightness, Brightness.light);
      expect(dark.statusBarBrightness, Brightness.dark);
      // MainActivity keeps the bars transparent (a veil before Android
      // 8, painted by SystemBars); Flutter does not colour the bars.
      for (final s in [light, dark]) {
        expect(s.statusBarColor, isNull);
        expect(s.systemNavigationBarColor, isNull);
        expect(s.systemNavigationBarContrastEnforced, isTrue);
        expect(s.systemStatusBarContrastEnforced, isFalse);
      }
    });

    test('the app bars carry the same style, also with more contrast', () {
      for (final b in Brightness.values) {
        expect(buildTheme(b).appBarTheme.systemOverlayStyle,
            systemBarsStyle(b));
        expect(buildTheme(b, highContrast: true).appBarTheme.systemOverlayStyle,
            systemBarsStyle(b));
      }
    });

    testWidgets('a screen without an app bar gets the style too', (t) async {
      for (final b in Brightness.values) {
        await t.pumpWidget(_app(const Scaffold(body: SizedBox()), brightness: b));
        // The theme fades from one to the other.
        await t.pumpAndSettle();
        final region = t.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first);
        expect(region.value, systemBarsStyle(b));
      }
    });

    test('Android: edge to edge from the window on, nothing that opts out',
        () {
      final activity = File(
              'android/app/src/main/kotlin/app/sunmoment/MainActivity.kt')
          .readAsStringSync();
      expect(activity, contains('WindowCompat.enableEdgeToEdge(window)'));
      // After super.onCreate, so FlutterActivity's own grey status bar
      // veil goes.
      expect(activity.indexOf('WindowCompat.enableEdgeToEdge(window)'),
          greaterThan(activity.indexOf('super.onCreate(savedInstanceState)')));
      final gradle =
          File('android/app/build.gradle.kts').readAsStringSync();
      // WindowCompat.enableEdgeToEdge arrived in androidx.core 1.17.
      final core = RegExp(r'androidx\.core:core:1\.(\d+)\.')
          .firstMatch(gradle);
      expect(core, isNotNull);
      expect(int.parse(core!.group(1)!), greaterThanOrEqualTo(17));
      final main = File('lib/main.dart').readAsStringSync();
      expect(main, contains('enableEdgeToEdge()'));
      expect(main, contains('SystemBars('));
    });
  });

  group('Play warning on 1.0.33: no deprecated bar calls of our own', () {
    test('MainActivity, the other Kotlin files and the themes', () {
      final bad = RegExp(
          r'setStatusBarColor|setNavigationBarColor|setNavigationBarDividerColor|'
          r'statusBarColor\s*=|navigationBarColor\s*=|'
          r'LAYOUT_IN_DISPLAY_CUTOUT_MODE|windowLayoutInDisplayCutoutMode|'
          r'android:statusBarColor|android:navigationBarColor|'
          r'setDecorFitsSystemWindows');
      final files = [
        ...Directory('android/app/src/main/kotlin')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.kt')),
        ...Directory('android/app/src/main/res')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.xml')),
        File('android/app/src/main/AndroidManifest.xml'),
      ];
      expect(files.length, greaterThan(5));
      for (final f in files) {
        final code = f
            .readAsLinesSync()
            .where((l) => !l.trimLeft().startsWith('//') &&
                !l.trimLeft().startsWith('*'))
            .join('\n');
        expect(bad.hasMatch(code), isFalse, reason: f.path);
      }
      // The Dart side sets no bar colours either.
      final bars = File('lib/ui/system_bars.dart').readAsStringSync();
      expect(bars, isNot(contains('statusBarColor:')));
      expect(bars, isNot(contains('systemNavigationBarColor:')));
      expect(bars, isNot(contains('systemNavigationBarDividerColor:')));
    });

    test('the veil only before Android 8', () {
      expect(needsNavigationScrim(0), isFalse);
      expect(needsNavigationScrim(24), isTrue);
      expect(needsNavigationScrim(25), isTrue);
      expect(needsNavigationScrim(26), isFalse);
      expect(needsNavigationScrim(35), isFalse);
    });

    testWidgets('Android 7: a dark veil over the navigation bar strip, taps '
        'go through', (t) async {
      _phone(t);
      addTearDown(() => navigationScrim.value = false);
      var taps = 0;
      await t.pumpWidget(_app(Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox(height: 80, width: 200),
          ),
        ),
      )));
      expect(find.byType(NavigationScrim), findsNothing);
      navigationScrim.value = true;
      await t.pump();
      final veil = find.byType(NavigationScrim);
      expect(veil, findsOneWidget);
      final painter = t
          .widget<CustomPaint>(find
              .descendant(of: veil, matching: find.byType(CustomPaint))
              .first)
          .foregroundPainter!;
      expect(
          (Canvas c) => painter.paint(c, const Size(_w, _h)),
          paints
            ..rect(
                rect: const Rect.fromLTWH(0, _h - _bar, _w, _bar),
                color: kNavigationScrim));
      expect(painter.hitTest(const Offset(_w / 2, _h - 10)), isFalse);
      await t.tapAt(const Offset(_w / 2, _h - 10));
      expect(taps, 1);
      navigationScrim.value = false;
      await t.pump();
      expect(veil, findsNothing);
    });
  });

  group('the screens keep their controls out from under the bars', () {
    testWidgets('onboarding: the title and the main button', (t) async {
      _phone(t);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      _clear(t, find.byType(LinearProgressIndicator));
      _clear(t, find.widgetWithText(FilledButton, S.verder));
      expect(t.takeException(), isNull);
    });

    testWidgets('onboarding: with the keyboard open, "Verder" stays above it',
        (t) async {
      _phone(t);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      // The place field: the keyboard comes up.
      _phone(t, keyboard: true);
      await t.pumpAndSettle();
      _clear(t, find.byType(FilledButton).last, bottom: _h - _keyboard);
      expect(t.takeException(), isNull);
    });

    testWidgets('settings: the title on top, the last group above the '
        'navigation bar', (t) async {
      _phone(t);
      await t.pumpWidget(_app(SettingsScreen(settings: _home())));
      await t.pumpAndSettle();
      _clear(t, find.text(S.instellingen).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -20000));
      await t.pumpAndSettle();
      final groups = [
        for (var i = 1; i <= 9; i++)
          if (find.byKey(ValueKey('hoofd$i')).evaluate().isNotEmpty)
            find.byKey(ValueKey('hoofd$i')),
      ];
      expect(groups, isNotEmpty);
      final last = t.getRect(groups.last);
      expect(last.bottom, lessThanOrEqualTo(_h - _bar));
      expect(t.takeException(), isNull);
    });

    testWidgets('today: the settings button on top, the last line above the '
        'navigation bar', (t) async {
      _phone(t);
      final now = roofToday();
      await t.pumpWidget(_app(TodayScreen(
        settings: _home(),
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day)),
      )));
      await _settle(t);
      _clear(t, find.byTooltip(S.instellingen));
      final list = find.byType(Scrollable).first;
      await t.drag(list, const Offset(0, -40000));
      await _settle(t);
      final lastText = find
          .descendant(of: find.byType(ListView).first, matching: find.byType(Text))
          .last;
      expect(t.getRect(lastText).bottom, lessThanOrEqualTo(_h - _bar));
      expect(t.takeException(), isNull);
    });

    testWidgets('own appliance: "Opslaan" above the navigation bar, and '
        'above the keyboard while typing', (t) async {
      _phone(t);
      await t.pumpWidget(_app(const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: 'Broodbakker'),
          isNew: false)));
      await t.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, S.opslaan);
      _clear(t, save);
      _phone(t, keyboard: true);
      await t.pumpAndSettle();
      _clear(t, save, bottom: _h - _keyboard);
      expect(t.takeException(), isNull);
    });

    testWidgets('a tall sheet stops below the status bar; its last line '
        'above the navigation bar', (t) async {
      _phone(t);
      final why = Why(title: 'Waarom', lines: [
        for (var i = 0; i < 40; i++) WhyLine('Regel $i van de uitleg.'),
      ]);
      await t.pumpWidget(_app(Builder(
          builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                      onPressed: () => showWhy(context, why),
                      child: const Text('open')),
                ),
              ))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(t.getRect(find.byType(BottomSheet)).top,
          greaterThanOrEqualTo(_bar));
      await t.drag(find.byType(Scrollable).last, const Offset(0, -20000));
      await t.pumpAndSettle();
      _clear(t, find.text('Regel 39 van de uitleg.'));
      expect(t.takeException(), isNull);
    });

    testWidgets('held sideways: the content keeps out from under the '
        'buttons at the side', (t) async {
      t.view.devicePixelRatio = _dpr;
      t.view.physicalSize = const Size(640, 360) * _dpr;
      t.view.viewPadding = const FakeViewPadding(
          top: 24 * _dpr, left: 32 * _dpr, right: _bar * _dpr);
      t.view.padding = t.view.viewPadding;
      addTearDown(t.view.reset);
      const key = ValueKey('inhoud');
      await t.pumpWidget(_app(const Scaffold(
          body: ContentWidth(child: SizedBox.expand(key: key)))));
      final r = t.getRect(find.byKey(key));
      expect(r.left, greaterThanOrEqualTo(32));
      expect(r.right, lessThanOrEqualTo(640 - _bar));
    });
  });
}
