// Cycle 3, group O (angles 141–150): playful and delightful within the
// mission, calm and honest (internal notes).
//
// Failed before the fixes: 142 (a cloudless December day at 52° N gave no
// line and at 60° N "wisselend bewolkt: de zon komt en gaat"), 145 (the
// cheap-hours card's "Timer gezet" gave no tap feel, the sunny card did),
// 144/150 (exclamation marks in four sentences, among them the thanks
// after the purchase), 143 (an empty week said nothing about how a run
// gets there; compile error before: the string did not exist).
import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A cloudless day: the Haurwitz clear sky every hour (as a forecast
/// under a blue sky gives it, roughly).
List<WeatherStep> _clearDay(DateTime dayUtc, double lat, double lon) => [
      for (var h = 0; h < 24; h++)
        () {
          final mid = dayUtc.add(Duration(hours: h, minutes: 30));
          final sun = solarPosition(mid, lat, lon);
          final cosZ = cos(sun.zenithDeg * pi / 180);
          final ghi = !sun.isUp || cosZ <= 0.01
              ? 0.0
              : 1098 * cosZ * exp(-0.059 / cosZ);
          final split = erbsSplit(ghi, sun.zenithDeg);
          return WeatherStep(
              startUtc: mid.subtract(const Duration(minutes: 30)),
              duration: const Duration(hours: 1),
              ghi: ghi,
              dni: split.dni,
              dhi: split.dhi,
              temperatureC: 3,
              windMs: 3);
        }(),
    ];

double _lum(int rgb) {
  double lin(int c) {
    final v = c / 255;
    return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * lin((rgb >> 16) & 0xFF) +
      0.7152 * lin((rgb >> 8) & 0xFF) +
      0.0722 * lin(rgb & 0xFF);
}

double _contrast(int a, int b) {
  final x = _lum(a), y = _lum(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() => usePlaceZone(null));

  group('141 the shortest day: one calm fact, behind kSolsticeLine', () {
    test('the days grow longer from the solstice (north), the other in the south',
        () {
      // Solstice 21 December 2026, 20:50 UTC: the 22nd is longer already.
      expect(daysGrowLonger(DateTime(2026, 12, 21), 52.1), isFalse);
      expect(daysGrowLonger(DateTime(2026, 12, 22), 52.1), isTrue);
      expect(daysGrowLonger(DateTime(2026, 12, 23), 52.1), isTrue);
      expect(daysGrowLonger(DateTime(2027, 2, 10), 52.1), isTrue);
      expect(daysGrowLonger(DateTime(2027, 6, 20), 52.1), isTrue);
      expect(daysGrowLonger(DateTime(2027, 6, 22), 52.1), isFalse);
      // June 2024: the solstice on the 20th (20:51 UTC).
      expect(daysGrowLonger(DateTime(2024, 6, 21), 52.1), isFalse);
      expect(daysGrowLonger(DateTime(2024, 6, 21), -33.9), isTrue);
      // Not between the tropics, nor in the polar night.
      expect(daysGrowLonger(DateTime(2027, 2, 10), 0.0), isFalse);
      expect(daysGrowLonger(DateTime(2027, 2, 10), 10.0), isFalse);
      expect(daysGrowLonger(DateTime(2026, 12, 28), 78.2), isFalse);
      expect(daysGrowLonger(DateTime(2027, 4, 1), 78.2), isTrue);
      expect(daysGrowLonger(DateTime(2026, 11, 17), 52.1), isFalse);
      // Sydney: the other way round.
      expect(daysGrowLonger(DateTime(2027, 7, 10), -33.9), isTrue);
      expect(daysGrowLonger(DateTime(2027, 1, 10), -33.9), isFalse);
      expect(daysGrowLonger(DateTime(2027, 6, 20), -33.9), isFalse);
    });

    test('on at the launch (decision H2)', () {
      expect(kSolsticeLine, isTrue);
    });

    for (final on in [false, true]) {
      testWidgets('in the winter card after 23 December: flag '
          '${on ? 'on' : 'off'}', (t) async {
        final was = solsticeLineEnabled;
        solsticeLineEnabled = on;
        addTearDown(() => solsticeLineEnabled = was);
        final s = Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'});
        usePlaceZone(s.tzName);
        for (final (day, grows) in [
          (DateTime(2026, 12, 28, 10), true),
          (DateTime(2026, 12, 10, 10), false),
        ]) {
          _freshPrefs();
          await withClock(Clock.fixed(placeToUtc(day)), () async {
            await t.pumpWidget(_app(Scaffold(
                body: WinterCard(key: UniqueKey(), settings: s))));
            await t.pumpAndSettle();
            expect(find.byKey(const ValueKey('winterkaart')), findsOneWidget);
            expect(find.text(S.dagenWeerLanger),
                on && grows ? findsOneWidget : findsNothing,
                reason: '$day');
          });
        }
      });
    }

    test('the line in every language: short, no exclamation, no number', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = S.dagenWeerLanger;
        expect(line, isNotEmpty, reason: l.name);
        expect(line, isNot(matches(RegExp(r'[!！¡0-9]'))), reason: l.name);
        expect(line.length, lessThan(60), reason: l.name);
      }
    });
  });

  group('142 the words match the sky', () {
    for (final (lat, lon, town) in [
      (52.09, 5.12, 'Utrecht'),
      (59.91, 10.75, 'Oslo'),
      (60.17, 24.94, 'Helsinki'),
    ]) {
      for (final month in [12, 1]) {
        test('$town, a cloudless day in month $month is clear, not '
            '"wisselend bewolkt"', () {
          final why = dayExplanation(
              steps: _clearDay(DateTime.utc(2026, month, 21), lat, lon),
              latitude: lat,
              longitude: lon);
          expect(why?.kind, ExplanationKind.clearCool);
        });
      }
    }

    test('a cloudless summer day is still clear; a dark day still heavy '
        'clouds', () {
      final summer = _clearDay(DateTime.utc(2027, 6, 21), 52.09, 5.12);
      expect(
          dayExplanation(steps: summer, latitude: 52.09, longitude: 5.12)
              ?.kind,
          ExplanationKind.clearCool);
      final grey = [
        for (final w in summer)
          WeatherStep(
              startUtc: w.startUtc,
              duration: w.duration,
              ghi: w.ghi * 0.2,
              dni: 0,
              dhi: w.ghi * 0.2,
              temperatureC: 12,
              windMs: 3)
      ];
      expect(
          dayExplanation(steps: grey, latitude: 52.09, longitude: 5.12)
              ?.kind,
          ExplanationKind.heavyClouds);
    });

    test('an east roof in December under a blue sky: "Weinig zon", and the '
        'line says the sky is clear but the sun too low', () {
      const lat = 52.09, lon = 5.12;
      const system = PvSystem(
          planes: [RoofPlane(azimuthDeg: 90, tiltDeg: 35, kwp: 4)]);
      final steps = _clearDay(DateTime.utc(2026, 12, 21), lat, lon);
      final plan = buildDayPlan(
          steps: steps,
          acKw: acPowerSeries(system, steps, lat, lon),
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: system.ratedAcKw);
      expect(plan.verdict, DayVerdict.weinigZon);
      final why =
          dayExplanation(steps: steps, latitude: lat, longitude: lon)!;
      expect(
          explanationForPlan(why.kind, plan,
              noonElevationDeg: why.noonElevationDeg),
          ExplanationKind.clearLowSun);
      expect(S.uitleg(ExplanationKind.clearLowSun, 0, isToday: true),
          startsWith('Vandaag: helder'));
    });

    test('review: a warm grey day is heavy clouds, not heat; a warm clear '
        'day is not "cool"; a high sun is never "too low"', () {
      const lat = 52.09, lon = 5.12;
      final summer = _clearDay(DateTime.utc(2027, 7, 1), lat, lon);
      final warmGrey = [
        for (final w in summer)
          WeatherStep(
              startUtc: w.startUtc,
              duration: w.duration,
              ghi: w.ghi * 0.25,
              dni: 0,
              dhi: w.ghi * 0.25,
              temperatureC: 33,
              windMs: 0)
      ];
      expect(dayExplanation(steps: warmGrey, latitude: lat, longitude: lon)
          ?.kind, ExplanationKind.heavyClouds);
      final warmClear = [
        for (final w in summer)
          WeatherStep(
              startUtc: w.startUtc,
              duration: w.duration,
              ghi: w.ghi,
              dni: w.dni,
              dhi: w.dhi,
              temperatureC: 26,
              windMs: 30)
      ];
      expect(dayExplanation(steps: warmClear, latitude: lat, longitude: lon)
          ?.kind, isNot(ExplanationKind.clearCool));
      final why = dayExplanation(steps: summer, latitude: lat, longitude: lon)!;
      expect(why.noonElevationDeg, greaterThan(kLowSunMaxElevationDeg));
      final none = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.5,
          runs: const []);
      expect(
          explanationForPlan(ExplanationKind.clearCool, none,
              noonElevationDeg: why.noonElevationDeg),
          ExplanationKind.clearCool);
    });

    test('"Wisselend" without a window says it too; with a window, no "too '
        'low"', () {
      final none = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.5,
          runs: const []);
      expect(explanationForPlan(ExplanationKind.clearCool, none),
          ExplanationKind.clearLowSun);
      final window = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: DateTime.utc(2027, 2, 10, 10),
          windowEndUtc: DateTime.utc(2027, 2, 10, 13),
          maxSurplusKw: 1.2,
          runs: const []);
      expect(explanationForPlan(ExplanationKind.clearCool, window),
          ExplanationKind.clearCool);
      final sunny = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 3,
          runs: const []);
      expect(explanationForPlan(ExplanationKind.clearCool, sunny),
          ExplanationKind.clearCool);
    });
  });

  group('143 an empty week teaches how a run gets there', () {
    Settings home() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: true,
        applianceIds: {'wasmachine'});

    testWidgets('nothing counted yet: the line with the buttons\' words',
        (t) async {
      usePlaceZone('Europe/Amsterdam');
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 17, 11)), () async {
        await t.pumpWidget(
            _app(SavingsScreen(settings: home(), log: SunLog(const []))));
        await _settle(t);
        final line = S.zonweekLeegUitleg(S.timerGezet, S.gedaan);
        expect(find.text(line), findsOneWidget);
        expect(line, contains(S.timerGezet));
        expect(line, contains(S.gedaan));
      });
    });

    testWidgets('once something counted (last week): not again', (t) async {
      usePlaceZone('Europe/Amsterdam');
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 17, 11)), () async {
        await t.pumpWidget(_app(SavingsScreen(
            settings: home(), log: SunLog(const ['2026-11-05|wasmachine']))));
        await _settle(t);
        expect(find.text(S.zonweek(0)), findsOneWidget);
        expect(find.text(S.zonweekLeegUitleg(S.timerGezet, S.gedaan)),
            findsNothing);
      });
    });

    test('in every language with both buttons\' words', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = S.zonweekLeegUitleg(S.timerGezet, S.gedaan);
        expect(line, contains(S.timerGezet), reason: l.name);
        expect(line, contains(S.gedaan), reason: l.name);
        expect(line, isNot(contains('!')), reason: l.name);
      }
    });
  });

  group('144 and 150 calm words: no exclamation marks', () {
    test('no "!", "！" or "¡" in any sentence of any language', () {
      final pat = RegExp(r"(\w|\\u00A0|\))!(?=['" r'"' r" \\]|$)|！|¡");
      final hits = <String>[];
      for (final f in Directory('lib/l10n').listSync()) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].trimLeft().startsWith('//')) continue;
          if (pat.hasMatch(lines[i])) hits.add('${f.path}:${i + 1}');
        }
      }
      expect(hits, isEmpty, reason: hits.join('\n'));
    });

    test('the thanks after a purchase: brief, sincere, in every language',
        () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final s in [
          S.gekocht,
          S.fooiDank,
          S.bedanktKalibratie,
          S.koppelVerslagVraag
        ]) {
          expect(s, isNot(matches(RegExp(r'[!！¡]'))), reason: '${l.name}: $s');
        }
        // Brief: at most two short sentences.
        expect(S.gekocht.length, lessThan(70), reason: l.name);
      }
      useLanguage(AppLanguage.nl);
      expect(S.gekocht, 'Gekocht. Bedankt voor je steun.');
    });
  });

  group('145 one feel for "I did it"', () {
    testWidgets('"Timer gezet" in the cheap hours gives the same light tap '
        'as on the sunny card', (t) async {
      final was = newLookEnabled;
      newLookEnabled = true;
      addTearDown(() => newLookEnabled = was);
      final feel = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          feel.add('${call.arguments}');
        }
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      usePlaceZone('Europe/Amsterdam');
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      final nov3 = DateTime(2026, 11, 3);
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 3, 9, 40))),
          () async {
        await t.pumpWidget(_app(TodayScreen(
          settings: Settings(
              country: Country.nl,
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: false,
              contract: const Contract(
                  kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
              timerMaxAheadHours: 24,
              timersConfirmed: true),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(nov3.year, nov3.month, nov3.day)),
        )));
        await _settle(t);
        final row = find.byKey(const ValueKey('goedkoop_wasmachine'));
        expect(row, findsOneWidget);
        final button = find.descendant(
            of: row, matching: find.byType(FilledButton));
        expect(button, findsOneWidget);
        await t.ensureVisible(button);
        await t.tap(button);
        await _settle(t);
        expect(feel, contains('HapticFeedbackType.lightImpact'));
      });
    });
  });

  group('146 silent by design', () {
    test('no sound package and no sound file', () {
      final pub = File('pubspec.yaml').readAsStringSync();
      for (final p in [
        'audioplayers',
        'just_audio',
        'flutter_sound',
        'soundpool',
        'assets_audio_player',
        'vibration:',
        'flutter_ringtone_player',
      ]) {
        expect(pub, isNot(contains(p)), reason: p);
      }
      final sounds = <String>[];
      for (final dir in ['assets', 'android/app/src/main/res', 'ios/Runner']) {
        final d = Directory(dir);
        if (!d.existsSync()) continue;
        for (final f in d.listSync(recursive: true)) {
          if (RegExp(r'\.(mp3|wav|ogg|m4a|aac|caf|aiff?)$', caseSensitive: false)
              .hasMatch(f.path)) {
            sounds.add(f.path);
          }
        }
      }
      expect(sounds, isEmpty, reason: sounds.join('\n'));
    });
  });

  group('147 the widget is legible on every sky, light and dark', () {
    test('text at least 7:1, secondary text at least 4.5:1', () {
      final xml = File('android/app/src/main/res/values/sunmoment_widget.xml')
          .readAsStringSync();
      int colour(String name) => int.parse(
          RegExp('<color name="$name">#([0-9A-Fa-f]{6})</color>')
              .firstMatch(xml)!
              .group(1)!,
          radix: 16);
      for (final mode in ['light', 'dark']) {
        final text = colour('sunmoment_widget_text_$mode');
        final secondary = colour('sunmoment_widget_text_secondary_$mode');
        for (final sky in ['sunny', 'mixed', 'grey']) {
          for (final end in ['top', 'bottom']) {
            final bg = colour('sunmoment_sky_${sky}_${end}_$mode');
            expect(_contrast(text, bg), greaterThanOrEqualTo(7),
                reason: '$mode $sky $end');
            expect(_contrast(secondary, bg), greaterThanOrEqualTo(4.5),
                reason: '$mode $sky $end secondary');
          }
        }
      }
    });
  });

  group('148 the app icon under every launcher mask', () {
    test('the themed (monochrome) icon stays inside the 66 dp safe zone', () {
      final xml = File('android/app/src/main/res/drawable/'
              'ic_launcher_monochrome.xml')
          .readAsStringSync();
      var far = 0.0;
      for (final path in RegExp(r'android:pathData="([^"]+)"').allMatches(xml)) {
        for (final m in RegExp(r'(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)')
            .allMatches(path.group(1)!)) {
          final x = double.parse(m.group(1)!), y = double.parse(m.group(2)!);
          far = max(far, sqrt(pow(x - 54, 2) + pow(y - 54, 2)));
        }
      }
      expect(far, greaterThan(20));
      // 33 dp radius, with a hair for rounding of the generated path.
      expect(far, lessThanOrEqualTo(33.1));
    });

    test('the adaptive icon has a background, a foreground and the themed '
        'layer', () {
      final xml = File('android/app/src/main/res/mipmap-anydpi-v26/'
              'ic_launcher.xml')
          .readAsStringSync();
      expect(xml, contains('<background'));
      expect(xml, contains('<foreground'));
      expect(xml, contains('<monochrome'));
    });
  });
}
