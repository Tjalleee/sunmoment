// MASTERPLAN (internal notes) batches 5, 6 and 8:
// "Regels in jouw land" (R3), the trial's count in the extension (P12,
// P13; removed on 28 November 2026 with the extension) and the own sun a linked meter measured (P3). All three are off in
// 1.0 (config.dart); here they are switched on.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measured_sun.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/measured_log.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/rules_screen.dart';

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: child,
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() {
    rulesScreenEnabled = kRulesScreen;
    measuredSavingsEnabled = kMeasuredSavings;
  });

  group('batch 5: Regels in jouw land', () {
    final nov = DateTime(2026, 11, 15, 12);

    test('Austria: the monthly peak from 2027 with its source and date', () {
      final r = rulesFor(['AT'], const TariffPlace(Country.at), now: nov);
      final peak = r.firstWhere((e) => e.meta.id == 'capacity-at');
      expect(peak.kind, RuleKind.capacity);
      expect(peak.future, isTrue);
      expect(peak.meta.sourceUrl, startsWith('https://www.e-control.at/'));
      expect(r.any((e) => e.meta.id == 'plug-at'), isTrue);
      // Every rule shown names a source and a check date.
      for (final e in r) {
        expect(e.meta.sourceName, isNotEmpty);
        expect(DateTime.tryParse(e.meta.checked), isNotNull);
      }
    });

    test('Flanders: its own rules and the country\'s, no Walloon ones', () {
      final r = rulesFor(['BE-VLG', 'BE'],
          const TariffPlace(Country.be, region: Region.flanders),
          now: nov);
      final ids = {for (final e in r) e.meta.id};
      expect(ids, contains('capacity-be-vlg'));
      expect(ids, contains('plug-be'));
      expect(ids.any((i) => i.contains('wal')), isFalse);
      // One savings rule: the region's.
      expect(r.where((e) => e.kind == RuleKind.savings).length, 1);
    });

    test('a place without rules: an empty list', () {
      expect(rulesFor(const [], const TariffPlace(Country.world), now: nov),
          isEmpty);
    });

    testWidgets('the screen lists them; "Klopt dit niet?" opens feedback',
        (t) async {
      final s = Settings(
          placeName: 'Wien', lat: 48.2, lon: 16.4, country: Country.at);
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 15, 11)), () async {
        await t.pumpWidget(_app(RulesScreen(settings: s)));
        await t.pumpAndSettle();
        expect(find.text(S.regelsUitleg), findsOneWidget);
        // Below Austria's facts: scroll to it.
        await t.scrollUntilVisible(
            find.byKey(const ValueKey('regel_capacity-at')), 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.byKey(const ValueKey('regel_capacity-at')), findsOneWidget);
        // a25fix7 (rules-3): for everyone from 1 July 2028 (E-Control).
        // Fixer 63: "at the latest", some grid areas start earlier.
        expect(find.textContaining(S.regelUiterlijkVanaf('1 jul. 2028')),
            findsOneWidget);
        expect(find.textContaining(S.regelVanaf('1 jul. 2028')),
            findsNothing);
        final button =
            find.byKey(const ValueKey('regel_klopt_niet_capacity-at'));
        await t.scrollUntilVisible(button, 200,
            scrollable: find.byType(Scrollable).first);
        // V6: the tiles are taller (what each rule says); bring the
        // button fully into view before the tap.
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await t.tap(button);
        await t.pumpAndSettle();
        expect(find.byType(FeedbackScreen), findsOneWidget);
        expect(find.textContaining('capacity-at'), findsWidgets);
        // The diagnostics block has a time limit (diagnosticsTimeout):
        // let it run out so no timer is left at the end.
        await t.pump(diagnosticsTimeout);
      });
    });

    testWidgets('Privacy & bronnen: the row only with the switch on',
        (t) async {
      // V6: on in the release; here first switched off.
      rulesScreenEnabled = false;
      await t.pumpWidget(_app(
          const PrivacyScreen(languageCode: 'nl', country: Country.nl)));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('regels_nagekeken')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const ValueKey('regels_in_land')), findsNothing);
      rulesScreenEnabled = true;
      await t.pumpWidget(_app(
          const PrivacyScreen(
              key: ValueKey(2), languageCode: 'nl', country: Country.nl)));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('regels_in_land')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const ValueKey('regels_in_land')), findsOneWidget);
    });

    test('every language has the texts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.regelsTitel, isNotEmpty, reason: l.name);
        expect(S.regelFeedback('plug-at'), contains('plug-at'), reason: l.name);
        expect(S.regelNagekeken('QQ'), contains('QQ'), reason: l.name);
        expect(S.regelVanaf('QQ'), contains('QQ'), reason: l.name);
        expect(S.regelTarief('2.0TD'), contains('2.0TD'), reason: l.name);
      }
    });
  });

  // Batch 6 (the trial's count in the extension, P12/P13, with
  // ui/counter.dart) is gone: the owner made the trial 21 calendar days on
  // Android too (28 November 2026, internal notes), so there is no
  // extension to count (test/proef_grijs_test.dart pins that).

  group('batch 8: own sun measured by a meter', () {
    final t0 = DateTime.utc(2026, 6, 1, 11);
    LiveReading at(int sec, {double? pv, double? grid, double? bat}) =>
        LiveReading(
            at: t0.add(Duration(seconds: sec)),
            source: 'HomeWizard',
            pvW: pv,
            gridW: grid,
            batteryW: bat);

    test('own sun: the panels minus export and battery charging', () {
      expect(ownSunW(at(0, pv: 3000, grid: -1000)), 2000);
      expect(ownSunW(at(0, pv: 3000, grid: 500)), 3000);
      expect(ownSunW(at(0, pv: 3000, grid: -1000, bat: -1500)), 500);
      expect(ownSunW(at(0, pv: 1000, grid: -2000)), 0);
      // Grid-paid charging is not sun; a battery feeding in is not lost sun.
      expect(ownSunW(at(0, pv: 2000, grid: 3000, bat: -3000)), 2000);
      expect(ownSunW(at(0, pv: 2000, grid: -1500, bat: 1000)), 1500);
      // A meter alone cannot tell.
      expect(ownSunW(at(0, grid: -1000)), isNull);
    });

    test('Wh between readings, inside the window only, never over a gap', () {
      final end = t0.add(const Duration(hours: 1));
      final a = at(0, pv: 3600, grid: 0), b = at(60, pv: 3600, grid: 0);
      expect(ownSunWh(a, b, t0, end), closeTo(60, 1e-9));
      // Half of it before the window.
      expect(ownSunWh(a, b, t0.add(const Duration(seconds: 30)), end),
          closeTo(30, 1e-9));
      // Too far apart: not measured in between.
      expect(ownSunWh(a, at(600, pv: 3600, grid: 0), t0, end), 0);
      // Outside the window.
      expect(ownSunWh(a, b, end, end.add(const Duration(hours: 1))), 0);
      // Trapezium: a rise from 0 to 3600 W over a minute is 30 Wh.
      expect(ownSunWh(at(0, pv: 0, grid: 0), b, t0, end), closeTo(30, 1e-9));
    });

    test('the log adds per day and sums', () async {
      await MeasuredLog.add('2026-06-01', 0.5);
      await MeasuredLog.add('2026-06-01', 0.25);
      await MeasuredLog.add('2026-06-02', 1);
      await MeasuredLog.add('2026-06-02', double.nan);
      final log = await MeasuredLog.load();
      expect(log.kwh['2026-06-01'], 0.75);
      expect(log.since(), (kwh: 1.75, days: 2));
      expect(log.since('2026-06-02'), (kwh: 1.0, days: 1));
    });

    test('every language has the lines', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.gemetenEigenZon('QQ kWh'), contains('QQ kWh'), reason: l.name);
        expect(S.gemetenAlleenOpen, isNotEmpty, reason: l.name);
      }
    });
  });
}
