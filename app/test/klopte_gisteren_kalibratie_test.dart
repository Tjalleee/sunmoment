// "Klopte gisteren?" and entering yesterday's yield (December 2026): the
// expected kWh under the question, VoiceOver hears the answer and errors,
// snow and old entries, the floor by the roof, Wh and too high numbers.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/klopte_gisteren_kalibratie_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/savings_screen.dart' show kwhText;
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/extras.dart';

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

Future<T> _at<T>(Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(2027, 5, 20, 10))), body);

Future<void> _card(WidgetTester t, Settings s, YieldLog log,
    {bool compare = true}) async {
  _prefs();
  await t.runAsync(() => log.save());
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl', 'NL')],
    locale: const Locale('nl', 'NL'),
    home: Scaffold(
        body: ListView(children: [
      YesterdayCard(settings: s, onChanged: () {}, compare: compare),
    ])),
  ));
  await _settle(t);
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

  test('parseDayKwh knows Wh', () {
    expect(parseDayKwh('850 Wh'), 0.85);
    expect(parseDayKwh('850wh'), 0.85);
    expect(parseDayKwh('1,2 kWh'), 1.2);
    expect(parseDayKwh('1234'), isNull);
    expect(parseDayKwh('1234', max: double.infinity), 1234);
  });

  test('the floor scales with the roof', () {
    final s = _settings();
    expect(yesterdayMinKwh(null), kYesterdayMinKwh);
    expect(yesterdayMinKwh(s), minComparableDayKwh(s.toPvSystem().ratedAcKw));
    // A 0.4 kWp balcony set: asked about 0.7 kWh, not about 0.3.
    expect(minComparableDayKwh(0.4), lessThan(0.7));
    expect(minComparableDayKwh(0.4), greaterThan(0.3));
  });

  test('only an entry within the watchdog window counts as recent', () {
    final log = YieldLog();
    expect(recentYieldEntered(log, '2027-05-20'), isFalse);
    log.actual['2026-01-01'] = 5;
    expect(recentYieldEntered(log, '2027-05-20'), isFalse);
    log.actual['2027-05-01'] = 5;
    expect(recentYieldEntered(log, '2027-05-20'), isTrue);
  });

  test('due(): not after a day under snow', () async {
    await _at(() async {
      _prefs();
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await log.save();
      expect(await YesterdayCard.due(firstWeek: false, settings: s), isTrue);
      s.snowDays = {'2027-05-19'};
      expect(await YesterdayCard.due(firstWeek: false, settings: s), isFalse);
    });
  });

  test('due(): an old entry brings the question back', () async {
    await _at(() async {
      _prefs();
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      log.actual['2026-01-01'] = 5;
      await log.save();
      expect(await YesterdayCard.due(firstWeek: false, settings: s), isTrue);
    });
  });

  testWidgets('the question shows what the app expected yesterday', (t) async {
    await _at(() async {
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      log.shown['2027-05-19'] = 4.2;
      await _card(t, s, log);
      expect(find.text(S.kloptGisteren), findsOneWidget);
      expect(find.text(S.gisterenVerwachtte(S.approxKwh(kwhText(4.2)))),
          findsOneWidget);
    });
  });

  testWidgets('without the expected figure no line', (t) async {
    await _at(() async {
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await _card(t, s, log);
      expect(find.text(S.kloptGisteren), findsOneWidget);
      expect(find.byKey(const ValueKey('gisteren_verwachtte')), findsNothing);
    });
  });

  testWidgets('an answer is said, with the undo', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    debugAnnounced = [];
    await _at(() async {
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await _card(t, s, log);
      await t.tap(find.text(S.klopte));
      await _settle(t);
      expect(debugAnnounced!.single, contains(S.ongedaanMaken));
    });
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('too high a yield gets its own error, heard too', (t) async {
    debugAnnounced = [];
    await _at(() async {
      final s = _settings();
      final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
      log.actual['2027-05-19'] = 12.5;
      await _card(t, s, log);
      await t.tap(find.text(S.voerOpbrengstIn));
      await _settle(t);
      // What was kept for yesterday is in the field.
      expect(find.widgetWithText(TextField, '12,5'), findsOneWidget);
      await t.enterText(find.byType(TextField), '850');
      await t.tap(find.text(S.opslaan));
      await _settle(t);
      expect(find.text(S.opbrengstTeHoog), findsOneWidget);
      expect(debugAnnounced, [S.opbrengstTeHoog]);
      await t.enterText(find.byType(TextField), 'abc');
      await t.tap(find.text(S.opslaan));
      await _settle(t);
      expect(find.text(S.opbrengstFout), findsOneWidget);
    });
  });
}
