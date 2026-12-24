// Light, dark or as the phone is set, and colours that stay readable
// (17 October 2026).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_settings.dart';
import 'helpers_clock.dart';
import 'helpers_start.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void setUpPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    useTheme(AppTheme.system);
  });

  group('the setting', () {
    test('follows the phone by default, also for older settings', () {
      expect(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).appTheme,
          AppTheme.system);
      final old = Settings.fromJson(
          {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
      expect(old.appTheme, AppTheme.system);
    });

    test('is saved', () {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, appTheme: AppTheme.dark);
      expect(Settings.fromJson(s.toJson()).appTheme, AppTheme.dark);
    });

    test('maps to Flutter', () {
      expect(themeModeOf(AppTheme.system), ThemeMode.system);
      expect(themeModeOf(AppTheme.light), ThemeMode.light);
      expect(themeModeOf(AppTheme.dark), ThemeMode.dark);
    });
  });

  testWidgets('choosing "Donker" in the settings turns the app dark',
      (t) async {
    setUpPrefs();
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(ListenableBuilder(
      listenable: appTheme,
      builder: (context, _) => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: themeModeOf(appTheme.value),
        home: SettingsScreen(settings: s),
      ),
    ));
    await openSettingsGroups(t);
    BuildContext ctx() => t.element(find.byType(SettingsScreen));
    expect(Theme.of(ctx()).brightness, Brightness.light);
    // Appearance sits in the first group, with the language.
    final chip = find.widgetWithText(ChoiceChip, S.themaDonker);
    await t.ensureVisible(chip);
    await t.pumpAndSettle();
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(s.appTheme, AppTheme.dark);
    expect(appTheme.value, AppTheme.dark);
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    final system = find.widgetWithText(ChoiceChip, S.themaSysteem);
    await t.ensureVisible(system);
    await t.pumpAndSettle();
    await t.tap(system);
    await t.pumpAndSettle();
    expect(s.appTheme, AppTheme.system);
  });

  testWidgets('the app itself follows the setting', (t) async {
    setUpPrefs();
    t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pumpWidget(const SunMomentApp());
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    BuildContext ctx() => t.element(find.byType(OnboardingScreen));
    expect(Theme.of(ctx()).brightness, Brightness.light);
    useTheme(AppTheme.dark);
    await t.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    // "As the phone": a dark phone gives a dark app.
    useTheme(AppTheme.system);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await t.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.dark);
  });

  group('readable colours', () {
    for (final b in Brightness.values) {
      for (final p in [ZonPalette.sky, ZonPalette.warm, ZonPalette.green]) {
        test('${p.name}, $b', () {
          final theme = buildTheme(b, palette: p);
          final scheme = theme.colorScheme;
          final sun = theme.extension<SunColors>()!;
          for (final bg in [scheme.surface, scheme.surfaceContainerLow]) {
            // Text in a colour: at least 4.5:1 (WCAG AA).
            expect(contrast(sun.sunText, bg), greaterThanOrEqualTo(4.5));
            // Icons and graphics: at least 3:1.
            for (final c in [
              sun.good,
              sun.warn,
              sun.bad,
              sun.cloud,
              sun.mixed,
            ]) {
              expect(contrast(c, bg), greaterThanOrEqualTo(3),
                  reason: '$c on $bg');
            }
          }
          expect(contrast(scheme.onPrimary, scheme.primary),
              greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.onSurface, scheme.surface),
              greaterThanOrEqualTo(7));
        });
      }
    }
  });

  for (final lang in [AppLanguage.nl, AppLanguage.de, AppLanguage.en]) {
    testWidgets('onboarding buttons fit with the largest font ($lang)',
        (t) async {
      setUpPrefs();
      // Real Roboto metrics, as on a phone.
      await t.runAsync(() async {
        final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
        final loader = FontLoader('Roboto');
        for (final w in ['Regular', 'Medium', 'Bold']) {
          final bytes = File('$root/bin/cache/artifacts/material_fonts/'
                  'Roboto-$w.ttf')
              .readAsBytesSync();
          loader.addFont(Future.value(ByteData.view(bytes.buffer)));
        }
        await loader.load();
      });
      useLanguage(lang);
      t.view.physicalSize = const Size(320 * 2.75, 640 * 2.75);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light, fontFamily: 'Roboto'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
        locale: Locale(lang.languageCode, lang.countryCode),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        ),
        home: OnboardingScreen(onFinished: (_) {}),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'step 1');
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.text(S.terug), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'step 2');
    });
  }

  testWidgets('the "beste" mark is not dimmed on an uncertain day', (t) async {
    setUpPrefs();
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final now = roofToday();
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
        // Grey days, then a sunny day two days ahead (kernflow B6: no
        // waiting further).
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: const [0.1, 0.2, 1.0, 0.6, 0.3, 0.3, 0.3]),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    final beste = find.text(S.besteLabel);
    expect(beste, findsOneWidget);
    final dimmed = find.ancestor(
        of: beste,
        matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity < 1));
    expect(dimmed, findsNothing);
  });
}
