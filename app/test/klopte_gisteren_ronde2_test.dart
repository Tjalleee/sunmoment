// "Klopte gisteren?" and entering yesterday's yield, round 2 (December
// 2026): Wh with a thousands mark, the undo after the card is gone, off
// grid no question, no entry without panels, one dialog on a double tap,
// "Nog N dagen" only for a day that counts, an answer day in the future,
// a failed save, the error on six lines, and the background run: the old
// learned factor fades and a cache of an earlier day sets no figures.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/klopte_gisteren_ronde2_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/extras.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _settings() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10);

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

/// A phone whose storage is full: every write of the settings fails.
class _FullStore extends InMemorySharedPreferencesStore {
  _FullStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) =>
      throw Exception('full');
}

Future<T> _at<T>(Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))), body);

Widget _app(Widget home, {Locale locale = const Locale('nl', 'NL')}) =>
    MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [locale],
      locale: locale,
      home: Scaffold(body: home),
    );

/// A button that opens the yield dialog, as the overview does.
Widget _entry(Settings s) => Builder(
    builder: (context) => TextButton(
        onPressed: () => enterYesterdayYield(context, s),
        child: const Text('in')));

/// Enters [kwh] for yesterday and returns what the SnackBar said.
Future<String> _enter(WidgetTester t, Settings s, YieldLog log,
    String kwh) async {
  _prefs();
  await t.runAsync(() => log.save());
  await t.pumpWidget(_app(_entry(s)));
  await t.tap(find.text('in'));
  await _settle(t);
  await t.enterText(find.byType(TextField), kwh);
  await t.tap(find.text(S.opslaan));
  await t.pump();
  // Far from what was expected: asked once first.
  if (find.byKey(const ValueKey('opbrengst_klopt')).evaluate().isNotEmpty) {
    await t.tap(find.text(S.opslaan));
  }
  await _settle(t);
  final bar = t.widget<SnackBar>(find.byType(SnackBar));
  return (bar.content as Text).data!;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    debugAnnounced = null;
  });

  test('Wh with a thousands mark', () {
    expect(parseDayKwh('1.250 Wh'), 1.25);
    expect(parseDayKwh('1,250 Wh'), 1.25);
    expect(parseDayKwh('12.400 Wh'), 12.4);
    expect(parseDayKwh('850 Wh'), 0.85);
    expect(parseDayKwh('1,2 kWh'), 1.2);
  });

  test('an answer day in the future does not keep the answer', () {
    final s = _settings()
      ..calibration = 0.86
      ..calibrationAnsweredDay = '2099-01-01';
    expect(s.answerCalibration(today: DateTime(2027, 5, 20)), 1.0);
    final j = s.toJson()..['calibrationAnsweredDay'] = 'gisteren';
    expect(Settings.fromJson(j).calibrationAnsweredDay, isNull);
  });

  testWidgets('undo after the card is gone: Today is told, the card is back',
      (t) async {
    await _at(() async {
      _prefs();
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await t.runAsync(() => log.save());
      var changed = 0;
      // As Today: the card only while the question is still open.
      await t.pumpWidget(_app(StatefulBuilder(
          builder: (context, setState) => ListView(children: [
                if (s.calibrationAnsweredDay != '2027-05-20')
                  YesterdayCard(
                      settings: s,
                      onChanged: () => setState(() => changed++)),
              ]))));
      await _settle(t);
      await t.tap(find.text(S.teZonnig));
      await _settle(t);
      expect(s.calibration, closeTo(0.95, 1e-9));
      expect(find.byType(YesterdayCard), findsNothing);
      final before = changed;
      await t.tap(find.text(S.ongedaanMaken));
      await _settle(t);
      expect(s.calibration, 1.0);
      expect(changed, greaterThan(before));
      expect(find.text(S.kloptGisteren), findsOneWidget);
    });
  });

  testWidgets('a failed save: the answer is undone, with a word',
      (t) async {
    await _at(() async {
      _prefs();
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await t.runAsync(() => log.save());
      final old = SharedPreferencesStorePlatform.instance;
      SharedPreferencesStorePlatform.instance = _FullStore();
      SharedPreferences.resetStatic();
      addTearDown(() {
        SharedPreferencesStorePlatform.instance = old;
        SharedPreferences.resetStatic();
      });
      await t.pumpWidget(_app(ListView(children: [
        YesterdayCard(settings: s, onChanged: () {}),
      ])));
      await _settle(t);
      await t.tap(find.text(S.teZonnig));
      await _settle(t);
      expect(s.calibration, 1.0);
      expect(s.calibrationAnsweredDay, isNull);
      expect(find.text(S.nietBewaard), findsOneWidget);
      expect(find.text(S.kloptGisteren), findsOneWidget);
    });
  });

  test('off grid: the forecast stays', () async {
    await _at(() async {
      _prefs();
      final s = _settings()
        ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await log.save();
      expect(s.computedCalibration(), 1.0);
    });
  });

  testWidgets('off grid: the card shows no question', (t) async {
    await _at(() async {
      _prefs();
      final s = _settings()
        ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await t.runAsync(() => log.save());
      await t.pumpWidget(_app(ListView(children: [
        YesterdayCard(settings: s, onChanged: () {}),
      ])));
      await _settle(t);
      expect(find.text(S.kloptGisteren), findsNothing);
    });
  });

  testWidgets('without panels: no way to enter a yield', (t) async {
    _prefs();
    final s = _settings()..hasPanels = false;
    t.view.physicalSize = const Size(1080, 12000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 9, 11)), () async {
      await t.pumpWidget(_app(SavingsScreen(settings: s, log: SunLog([]))));
      await _settle(t, 8);
      expect(find.byKey(const ValueKey('overzicht_opbrengst')), findsNothing);
      await t.pumpWidget(_app(_entry(s)));
      await t.tap(find.text('in'));
      await _settle(t);
      expect(find.byType(TextField), findsNothing);
    });
  });

  testWidgets('a quick double tap opens one dialog', (t) async {
    await _at(() async {
      _prefs();
      final s = _settings();
      await t.pumpWidget(_app(_entry(s)));
      await t.tap(find.text('in'));
      await t.tap(find.text('in'));
      await _settle(t);
      expect(find.byType(TextField), findsOneWidget);
      // Closed again: the next dialog may open.
      Navigator.of(t.element(find.byType(TextField))).pop();
      await _settle(t);
      await t.tap(find.text('in'));
      await _settle(t);
      expect(find.byType(TextField), findsOneWidget);
      Navigator.of(t.element(find.byType(TextField))).pop();
      await _settle(t);
    });
  });

  group('"Nog N dagen" only for a day that counts', () {
    YieldLog log(Settings s, {double? expected}) {
      final l = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      if (expected != null) l.expected['2027-05-19'] = expected;
      return l;
    }

    testWidgets('a usual day', (t) async {
      await _at(() async {
        final s = _settings();
        expect(await _enter(t, s, log(s, expected: 20), '18'),
            S.opbrengstNogDagen(2));
      });
    });

    testWidgets('off grid', (t) async {
      await _at(() async {
        final s = _settings()
          ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
        expect(await _enter(t, s, log(s, expected: 20), '18'),
            S.opbrengstBedankt);
      });
    });

    testWidgets('no expectation', (t) async {
      await _at(() async {
        final s = _settings();
        expect(await _enter(t, s, log(s), '18'), S.opbrengstBedankt);
      });
    });

    testWidgets('a dark day', (t) async {
      await _at(() async {
        final s = _settings();
        expect(await _enter(t, s, log(s, expected: 0.4), '0,3'),
            S.opbrengstBedankt);
      });
    });

    testWidgets('an outlier', (t) async {
      await _at(() async {
        final s = _settings();
        expect(await _enter(t, s, log(s, expected: 20), '1'),
            S.opbrengstBedankt);
      });
    });
  });

  testWidgets('the error on too high a yield is not cut off', (t) async {
    useLanguage(AppLanguage.de);
    addTearDown(() => useLanguage(AppLanguage.nl));
    await _at(() async {
      _prefs();
      final s = _settings();
      await t.pumpWidget(MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: _app(_entry(s), locale: const Locale('de', 'DE'))));
      await t.tap(find.text('in'));
      await _settle(t);
      await t.enterText(find.byType(TextField), '850');
      await t.tap(find.text(S.opslaan));
      await _settle(t);
      expect(S.opbrengstTeHoog, contains('durch 1000'));
      final shown = find.text(S.opbrengstTeHoog);
      expect(shown, findsOneWidget);
      final p = t.renderObject<RenderParagraph>(find.descendant(
          of: shown, matching: find.byType(RichText)));
      expect(p.didExceedMaxLines, isFalse);
    });
  });

  group('the background run', () {
    test('an old learned factor fades without the app', () async {
      final start = DateTime(2028, 5, 8, 9, 0);
      final sc = Scenario(nlSun, sunny, start);
      await sc.setUp();
      try {
        await sc.run(() async {
          final s0 = nlSun();
          final log = YieldLog(
              baselineK: s0.yearlyFactor(),
              baselineFor: s0.baselineFingerprint);
          // Days of 90 days ago only: outside the window.
          for (var d = 1; d <= 5; d++) {
            final k = isoDay(DateTime(2028, 2, 8 + d));
            log.expected[k] = 10;
            log.actual[k] = 7;
          }
          await log.save();
          await sc.install(
              choose: (s) => s
                ..yieldFactor = 0.7
                ..yieldFactorDays = 5
                ..yieldFactorFor = s.baselineFingerprint);
          final s = (await Settings.load())!;
          expect(s.yieldFactor, isNull);
          expect(s.computedCalibration(), closeTo(s.yearlyFactor(), 1e-9));
        });
        expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
      } finally {
        sc.tearDown();
      }
    });

    test('a cache of yesterday sets no figures for today', () async {
      final start = DateTime(2028, 5, 8, 9, 0);
      final sc = Scenario(nlSun, sunny, start, offline: {'2028-05-09'});
      await sc.setUp();
      try {
        await sc.run(() async {
          await sc.install();
          await sc.step(DateTime(2028, 5, 8, 17, 45));
          expect((await YieldLog.load()).shown.containsKey('2028-05-08'),
              isTrue);
          await sc.step(DateTime(2028, 5, 9, 5, 15));
          final log = await YieldLog.load();
          expect(log.shown.containsKey('2028-05-09'), isFalse);
          expect(log.expected.containsKey('2028-05-09'), isFalse);
        });
      } finally {
        sc.tearDown();
      }
    });
  });
}
