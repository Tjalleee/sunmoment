// Cycle 3, group K (angles 101–110: senses and body), 17 November 2026:
// internal notes.
//
// 101 glare: the main button and the words of Today reach 7:1 in the
//     light theme (WCAG 1.4.6, AAA).
// 102 gloves, cold hands: no value only by a slider (a − and + of 48 dp
//     next to each slider), and room between the buttons of a run.
// 103 no reading glasses: the act is the largest text on Today; the text
//     of "Wat is nieuw" names the word on the button, not a "⋯".
// 104 hearing: no sound of the app's own, nothing only by vibration.
// 106 in the dark: the splash in the page colour of both themes; with
//     [splashThemeEnabled] the app's own choice reaches the splash.
// 108/109 voice assistant, watch: the button in a message starts with the
//     appliance (a watch or a narrow row cuts the end off); no emoji or
//     arrows in a message.
// 110 car: no message asks for more attention than an ordinary one.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_k_test.dart
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';
import 'package:sunmoment/ui/today/run_button.dart';

import 'helpers_clock.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void _fresh() {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      theme: buildTheme(Brightness.light),
      home: home,
    );

Future<void> _openToday(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  _fresh();
  final now = roofToday(nlZone);
  await t.pumpWidget(_app(TodayScreen(
    settings: Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        applianceIds: {'wasmachine', 'vaatwasser'}),
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(now.year, now.month, now.day),
        cloudFactorPerDay: const [1.0, 1.0]),
  )));
  await _settle(t);
}

/// A clear June day: 4 kW from 10:00 to 16:00, 1 kW around it.
DayPlan _sunny(List<Appliance> apps) {
  final d = DateTime(2026, 6, 16);
  final steps = [
    for (var h = 0; h < 24; h++)
      WeatherStep(
          startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
          duration: const Duration(hours: 1),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 15,
          windMs: 2),
  ];
  final ac = [
    for (var h = 0; h < 24; h++)
      h >= 10 && h < 16
          ? 4.0
          : h >= 8 && h < 18
              ? 1.0
              : 0.0
  ];
  return buildDayPlan(
      steps: steps, acKw: ac, appliances: apps, someoneHome: true);
}

/// A button that opens [open] and keeps what it returns.
class _Opener<T> extends StatefulWidget {
  final Future<T?> Function(BuildContext) open;
  final void Function(T?) done;
  const _Opener(this.open, this.done);
  @override
  State<_Opener<T>> createState() => _OpenerState<T>();
}

class _OpenerState<T> extends State<_Opener<T>> {
  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: TextButton(
              onPressed: () async => widget.done(await widget.open(context)),
              child: const Text('open'))));
}

Future<void> _tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('101 glare: 7:1 for what matters on Today (light theme)', () {
    final light = buildTheme(Brightness.light);
    final s = light.colorScheme;

    test('the filled button ("Timer gezet") and the blue words', () {
      expect(_contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(7.0),
          reason: 'white on the button');
      for (final (name, bg) in [
        ('page', s.surface),
        ('card', s.surfaceContainerLow),
      ]) {
        expect(_contrast(s.primary, bg), greaterThanOrEqualTo(7.0),
            reason: 'primary on the $name');
      }
    });

    test('the act, the title and the times on every sky of the day card',
        () {
      for (final mood in SkyMood.values) {
        final sky = SkyTones.of(mood, Brightness.light);
        for (final bg in [sky.top, sky.bottom]) {
          for (final (name, fg) in [
            ('act', s.onSurface),
            ('title and labels', s.onSurfaceVariant),
          ]) {
            expect(_contrast(fg, bg), greaterThanOrEqualTo(7.0),
                reason: '$name on ${mood.name}');
          }
        }
      }
    });

    test('the dark theme keeps 7:1 too (night, low brightness)', () {
      final d = buildTheme(Brightness.dark).colorScheme;
      expect(_contrast(d.onSurface, d.surface), greaterThanOrEqualTo(7.0));
      expect(_contrast(d.onSurfaceVariant, d.surface),
          greaterThanOrEqualTo(7.0));
      expect(_contrast(Colors.white, kDarkButton), greaterThanOrEqualTo(4.5));
    });
  });

  group('102 gloves and cold hands', () {
    testWidgets('8 dp or more between "Timer gezet" and "Andere tijd"',
        (t) => atRoofTime(8, 0, () async {
              await _openToday(t);
              final button = find.descendant(
                  of: find.byType(AangezetButton).first,
                  matching: find.byType(FilledButton));
              final menu = find.byKey(const ValueKey('keuzes_wasmachine'));
              expect(button, findsOneWidget);
              final a = t.getRect(button), b = t.getRect(menu);
              // Side by side, or the menu on the next line.
              final gap = (b.top - a.bottom).abs() < 1 || b.top >= a.bottom
                  ? max(b.left - a.right, b.top - a.bottom)
                  : b.left - a.right;
              expect(gap, greaterThanOrEqualTo(8.0));
            }));

    testWidgets('the panels over two sides: a step without the slider',
        (t) async {
      int? side2;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: SecondSideFields(
                  azimuthDeg: 180,
                  panels: 10,
                  side2AzimuthDeg: 0,
                  side2Panels: 5,
                  onAzimuth2: (_) {},
                  onPanels2: (v) => side2 = v)))));
      await _tapKey(t, 'verdeling_plus');
      expect(side2, 4, reason: 'one more on the first side');
      await _tapKey(t, 'verdeling_min');
      expect(side2, 6);
      for (final k in ['verdeling_plus', 'verdeling_min']) {
        expect(t.getSize(find.byKey(ValueKey(k))).height,
            greaterThanOrEqualTo(48));
      }
    });

    testWidgets('the battery level: steps of 5 % and of 0,05 V', (t) async {
      ({int pct, int? systemVolt})? got;
      await t.pumpWidget(_app(_Opener<({int pct, int? systemVolt})>(
          (c) => askBatteryLevel(c, 60), (v) => got = v)));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await _tapKey(t, 'offgrid_stand_slider_min');
      await t.tap(find.text(S.opslaan));
      await t.pumpAndSettle();
      expect(got?.pct, 55);

      await t.pumpWidget(_app(_Opener<({int pct, int? systemVolt})>(
          (c) => askBatteryLevel(c, 50, leadAcid: true, systemVolt: 12),
          (v) => got = v)));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final before = leadAcidPct(
          (leadAcidVolt(50, 12) * 20).round() / 20, 12);
      for (var i = 0; i < 4; i++) {
        await _tapKey(t, 'offgrid_stand_volt_plus');
      }
      await t.tap(find.text(S.opslaan));
      await t.pumpAndSettle();
      expect(got!.pct, greaterThan(before), reason: '0,2 V higher');
    });

    testWidgets('the generator: steps of half an hour and of 0,1 kW',
        (t) async {
      GeneratorRun? got;
      await t.pumpWidget(_app(_Opener<GeneratorRun>(
          (c) => askGenerator(c), (v) => got = v)));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await _tapKey(t, 'offgrid_generator_uren_plus');
      await _tapKey(t, 'offgrid_generator_kw_min');
      await t.tap(find.byKey(const ValueKey('offgrid_generator_opslaan')));
      await t.pumpAndSettle();
      expect(got?.hours, 2.5);
      // impl3-12: 0,1 kW steps (a charger while driving gives less).
      expect(got?.kw, 1.4);
    });

    testWidgets('the usable share of an off-grid battery: steps of 5 %',
        (t) async {
      OffGrid? got;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: OffGridFields(
                  value: const OffGrid(),
                  allDetails: true,
                  onChanged: (v) => got = v)))));
      await t.pumpAndSettle();
      await _tapKey(t, 'offgrid_bruikbaar_plus');
      expect(got?.usablePct, 85);
    });

    test('no slider in the app without a − and + next to it', () {
      final missing = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final src = f.readAsStringSync();
        for (final m in RegExp(r'\bSlider\(').allMatches(src)) {
          final before = src.substring(max(0, m.start - 900), m.start);
          // A slider inside SteppedSlider, or under a ValueStepper.
          if (before.contains('SteppedSlider(') ||
              before.contains('ValueStepper(')) {
            continue;
          }
          if (f.path.endsWith('stepped_slider.dart')) continue;
          missing.add('${f.path}:${src.substring(0, m.start).split('\n').length}');
        }
      }
      expect(missing, isEmpty, reason: missing.join('\n'));
    });
  });

  group('103 no reading glasses', () {
    testWidgets('the act is the largest text on Today',
        (t) => atRoofTime(8, 0, () async {
              await _openToday(t);
              double sizeOf(RenderParagraph p) {
                var size = 0.0;
                p.text.visitChildren((span) {
                  if (span is TextSpan) {
                    size = max(size, span.style?.fontSize ?? 0);
                  }
                  return true;
                });
                return max(size, p.text.style?.fontSize ?? 0);
              }

              final act = find.byKey(const ValueKey('hero_act'));
              expect(act, findsOneWidget);
              final actSize = sizeOf(t.renderObject<RenderParagraph>(
                  find.descendant(of: act, matching: find.byType(RichText))
                      .first));
              final larger = [
                for (final p in t.allRenderObjects.whereType<RenderParagraph>())
                  if (p.attached && sizeOf(p) > actSize) p.text.toPlainText()
              ];
              expect(larger, isEmpty);
            }));

    test('"Wat is nieuw" never names a symbol such as "⋯"', () {
      // 1.0.19: the news no longer points at the "Anders" menu; no line
      // may name a button by a symbol (1.0.33: "Meer" by its word).
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final text in [
          S.nieuwKoppelenZon,
          S.nieuwKoppelenAccu,
          S.nieuwKoppelenMeter,
          S.nieuwGrafieken,
          S.nieuwGrafiekenPrijzen,
          S.nieuwHuisgenoten,
          S.nieuwSleutels,
          S.nieuwJapan,
          S.nieuwTekst,
        ]) {
          expect(text, isNot(contains('⋯')), reason: l.name);
        }
      }
    });
  });

  group('104 hearing: nothing only in sound or vibration', () {
    test('no sound of the app\'s own; each vibration has a visible change',
        () {
      final hits = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final src = f.readAsStringSync();
        for (final bad in [
          'SystemSound.',
          'AudioPlayer',
          'RawResourceAndroidNotificationSound',
          'vibrationPattern',
        ]) {
          if (src.contains(bad)) hits.add('${f.path}: $bad');
        }
      }
      expect(hits, isEmpty, reason: hits.join('\n'));
    });
  });

  group('106 in the dark', () {
    final light = buildTheme(Brightness.light).colorScheme.surface;
    final dark = buildTheme(Brightness.dark).colorScheme.surface;
    String hex(Color c) =>
        c.toARGB32().toRadixString(16).substring(2).toUpperCase();

    test('the Android splash is the page colour, light and dark', () {
      String colour(String dir) => RegExp(r'#([0-9A-Fa-f]{6})')
          .firstMatch(File('android/app/src/main/res/$dir/colors.xml')
              .readAsStringSync())!
          .group(1)!
          .toUpperCase();
      expect(colour('values'), hex(light));
      expect(colour('values-night'), hex(dark));
    });

    test('the iOS launch screen is the page colour, light and dark', () {
      final json = File(
              'ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json')
          .readAsStringSync();
      final parts = [
        for (final m in RegExp(r'"(red|green|blue)": "0x([0-9A-F]{2})"')
            .allMatches(json))
          m.group(2)
      ].join();
      expect(parts, '${hex(light)}${hex(dark)}');
    });

    for (final on in [true, false]) {
      test('the app\'s own theme for the splash: flag ${on ? 'on' : 'off'}',
          () async {
        _fresh();
        final was = splashThemeEnabled;
        splashThemeEnabled = on;
        addTearDown(() => splashThemeEnabled = was);
        await saveSplashTheme(AppTheme.dark);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(splashThemeKey), on ? 'dark' : isNull);
        await saveSplashTheme(AppTheme.system);
        expect(prefs.getString(splashThemeKey), on ? 'system' : isNull);
      });
    }

    test('the native side reads the same key', () {
      final kt = File(
              'android/app/src/main/kotlin/app/sunmoment/AppNightMode.kt')
          .readAsStringSync();
      expect(kt, contains('"flutter.$splashThemeKey"'));
      expect(kt, contains('setApplicationNightMode'));
    });
  });

  group('108/109 voice assistant and watch', () {
    final apps = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];

    test('every button in a message starts with the appliance', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final a in apps) {
          final name = S.applianceName(a.id);
          for (final label in [
            runActionLabel(a.id, timer: true),
            runActionLabel(a.id, timer: false),
            S.actieGeregeld(name),
          ]) {
            expect(label, startsWith(name), reason: '${l.name}: $label');
          }
        }
      }
    });

    test('no emoji, arrows or "×" in the morning and evening messages', () {
      final plan = _sunny(apps);
      final morning = placeToUtc(DateTime(2026, 6, 16, 7));
      final evening = placeToUtc(DateTime(2026, 6, 15, 20));
      final symbol = RegExp(
          '[←-⇿∀-⋿☀-➿×·]'
          '|[\u{1F300}-\u{1FAFF}]',
          unicode: true);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final m = buildMorningMessage(plan, morning)!;
        final e = buildEveningMessage(plan, evening)!;
        for (final text in [
          m.title,
          morningBodyWithPlan(m.body, plan, morning),
          e.title,
          e.body,
          for (final a in apps) S.meldingGenoteerd(S.applianceName(a.id)),
          S.mijlpaal(10),
        ]) {
          expect(symbol.hasMatch(text), isFalse, reason: '${l.name}: $text');
        }
      }
    });
  });

  group('110 car', () {
    test('no message breaks through Focus or Do Not Disturb', () {
      final hits = <String>[];
      for (final f in Directory('lib/background').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final src = f.readAsStringSync();
        for (final bad in [
          'InterruptionLevel.timeSensitive',
          'InterruptionLevel.critical',
          'fullScreenIntent: true',
          'AndroidNotificationCategory.alarm',
          'AndroidNotificationCategory.reminder',
          'AndroidNotificationCategory.call',
          'Importance.max',
          'Importance.high',
        ]) {
          if (src.contains(bad)) hits.add('${f.path}: $bad');
        }
      }
      expect(hits, isEmpty, reason: hits.join('\n'));
    });
  });
}
