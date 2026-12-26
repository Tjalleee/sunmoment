// Review 5, repair round (r5-e): crash lines survive the error log
// (§2.16), the nudge and morning-why logs on JsonStore (§2.17), the
// pre-planned iOS mornings on record (§2.13), the Danish all-in price
// (§2.18), the "Wat is er nieuw" texts in every language (§4.1; the
// card itself: whats_new_1019_test.dart), the hints (§4.3) and
// "Oplossen" on the missed-morning card (§4.4).
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/hints.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  // Kernflow round A (§7.1): off for 1.0 behind a switch; these tests
  // render it through the switch's test variant.
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('§2.16 crash lines survive the error log', () {
    test('routine errors go first; the last three crashes stay', () async {
      await logErrorLine('2026-11-01T05:00Z uncaught.flutter StateError: x');
      // More than the log keeps (30 since review 6, §21.8).
      for (var i = 0; i < errorLogSize + 5; i++) {
        await logErrorLine('2026-11-02T05:00Z bg.prices SocketException');
      }
      final log = await recentErrors();
      expect(log, hasLength(errorLogSize));
      expect(log.first, contains('uncaught.flutter'));
      for (var i = 0; i < 5; i++) {
        await logErrorLine('2026-11-03T05:0${i}Z android.crash X$i');
      }
      final again = await recentErrors();
      expect(again, hasLength(errorLogSize));
      expect(again.where(isCrashLine), hasLength(errorLogCrashLines));
      expect(again.where(isCrashLine).last, contains('X4'));
    });

    test('isCrashLine', () {
      expect(isCrashLine('2026-11-01T05:00Z uncaught.platform E'), isTrue);
      expect(isCrashLine('2026-11-01T05:00Z android.crash E'), isTrue);
      expect(isCrashLine('2026-11-01T05:00Z bg.pipeline E'), isFalse);
    });
  });

  group('§2.17 logs on JsonStore, same stored format', () {
    test('nudge days and planned times stay string lists', () async {
      final day = DateTime(2026, 11, 12);
      await NudgeLog.mark(day, nudged: true);
      await NudgeLog.plannedAt(day, DateTime(2026, 11, 12, 7, 30));
      await NudgeLog.plannedAt(day, DateTime(2026, 11, 12, 8));
      final prefs = SharedPreferencesAsync();
      expect(await prefs.getStringList('nudge_days_v1'), ['2026-11-12']);
      expect(await NudgeLog.firstPlannedAt(day), DateTime(2026, 11, 12, 7, 30));
      expect(await NudgeLog.has(day), isTrue);
      await NudgeLog.clearPlanned(day);
      expect(await NudgeLog.firstPlannedAt(day), isNull);
    });

    test('morning why: recorded as before, a week kept', () async {
      await MorningWhyLog.record(DateTime(2026, 11, 1), MorningWhy.rhythm);
      await MorningWhyLog.record(DateTime(2026, 11, 12), MorningWhy.planned,
          at: DateTime(2026, 11, 12, 7, 30));
      final raw =
          await SharedPreferencesAsync().getStringList('morning_why_v1');
      expect(raw, ['2026-11-12|planned|2026-11-12T07:30:00.000']);
    });
  });

  group('§2.13 iOS: the mornings set ahead are on record', () {
    test('recordAhead keeps planned days with their time, the rest why',
        () async {
      final s = Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})
        ..notifyHour = 7
        ..notifyMinute = 30;
      await MorningWhyLog.record(DateTime(2026, 11, 10), MorningWhy.planned,
          at: DateTime(2026, 11, 10, 7, 30));
      await recordAhead(s, {
        DateTime(2026, 11, 13): MorningWhy.noGoodMoment,
        DateTime(2026, 11, 14): MorningWhy.planned,
        DateTime(2026, 11, 15): MorningWhy.rhythm,
        DateTime(2026, 11, 16): MorningWhy.rhythm,
      });
      final m = await MorningWhyLog.load();
      expect(m['2026-11-10']?.why, MorningWhy.planned, reason: 'kept');
      expect(m['2026-11-14']?.at, DateTime(2026, 11, 14, 7, 30));
      expect(m['2026-11-15']?.why, MorningWhy.rhythm);
      // Days later, the pre-planned morning reads as sent, not missed.
      final lines = dayLines(m, DateTime(2026, 11, 16, 12));
      expect(
          lines.firstWhere((l) => l.day == DateTime(2026, 11, 14)).note,
          DayNote.sent);
      expect(missedMorningDays(m, DateTime(2026, 11, 16, 12)), 0);
    });
  });

  group('§2.18 Denmark: the own formula in DKK with the grid tariff', () {
    const f = AllInFormula(
        taxPerKwh: 0.8, markupPerKwh: 0.1, vatPercent: 25, currency: 'DKK');
    final grid = GridTariff('x', 'Net', [
      GridPeriod('2026-01-01', '2027-01-01',
          [for (var h = 0; h < 24; h++) h >= 17 && h < 21 ? 0.6 : 0.2]),
    ]);
    Settings dk({bool withGrid = true}) => Settings(
        country: Country.dk,
        placeName: 'København',
        lat: 55.68,
        lon: 12.57,
        hasPanels: false,
        contract: const Contract(kind: ContractKind.dynamic),
        dkGridId: withGrid ? 'x' : null,
        dkGridTariff: withGrid ? grid : null,
        allInFormula: f);

    test('(exchange × peg + grid(hour) + taxes + markup) × (1 + VAT)', () {
      final s = dk();
      // The town's clock, as the app sets it, whatever the phone's zone.
      usePlaceZone(s.tzName);
      addTearDown(() => usePlaceZone(null));
      expect(s.currency, 'DKK');
      final here = s.allInHere!;
      // 100 EUR/MWh at 12:00 Copenhagen (11:00 UTC in winter).
      final noon = DateTime.utc(2026, 11, 12, 11);
      expect(here.perKwhAt(100, noon),
          closeTo((0.1 * kDkkPerEur + 0.2 + 0.8 + 0.1) * 1.25, 1e-9));
      final evening = DateTime.utc(2026, 11, 12, 17); // 18:00
      expect(here.perKwhAt(100, evening),
          closeTo((0.1 * kDkkPerEur + 0.6 + 0.8 + 0.1) * 1.25, 1e-9));
    });

    test('without a grid company: no Danish amounts', () {
      expect(dk(withGrid: false).allInHere, isNull);
    });

    test('EUR stays as it was', () {
      const e = AllInFormula(
          taxPerKwh: 0.1, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');
      expect(e.perKwhAt(100, DateTime.utc(2026)), closeTo(0.22 * 1.21, 1e-9));
      expect(e.perKwh(100), closeTo(0.22 * 1.21, 1e-9));
    });
  });

  group('§4.3 hints, once', () {
    test('closed or first shown on another day: gone', () {
      expect(hintOpen(const [], HintId.night, '2026-11-12'), isTrue);
      expect(hintOpen(const ['nacht'], HintId.night, '2026-11-12'), isFalse);
      expect(
          hintOpen(const ['balkon@2026-11-12'], HintId.balcony, '2026-11-12',
              oneDay: true),
          isTrue);
      expect(
          hintOpen(const ['balkon@2026-11-11'], HintId.balcony, '2026-11-12',
              oneDay: true),
          isFalse);
    });

    testWidgets('"Begrepen" closes it for good', (t) async {
      await t.pumpWidget(_app(Scaffold(body: NightHint(settings: Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})))));
      await t.pumpAndSettle();
      expect(find.text(S.hintNacht), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('hint_nacht_dicht')));
      await t.pumpAndSettle();
      expect(find.text(S.hintNacht), findsNothing);
      await t.pumpWidget(_app(const Scaffold(body: SizedBox())));
      await t.pumpWidget(_app(Scaffold(body: NightHint(settings: Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})))));
      await t.pumpAndSettle();
      expect(find.text(S.hintNacht), findsNothing);
    });

  });

  group('§4.4 "Oplossen" on the missed-morning card', () {
    Future<void> pump(WidgetTester t, bool? unrestricted) async {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('app.sunmoment/system'), (call) async {
        if (call.method == 'batteryUnrestricted') return unrestricted;
        return true;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null));
      final s = Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
      await t.pumpWidget(_app(Scaffold(
          body: MissedMorningCard(settings: s, missed: 2, onClose: () {}))));
      await t.pumpAndSettle();
    }

    testWidgets('battery optimisation on: a button that opens it',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pump(t, false);
      expect(find.byKey(const ValueKey('melding_gemist_oplossen')),
          findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('already free, or unknown: no button', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pump(t, true);
      expect(find.byKey(const ValueKey('melding_gemist_oplossen')),
          findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  test('every language has the r5-e texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.allInNettarief,
        S.meldingOplossen,
        S.proefLaterStarten(zon: true),
        S.proefNietsGemeten(21),
        S.thuisWisselt,
        S.hintNacht,
        S.nieuwTekst,
      ]) {
        expect(t.trim(), isNotEmpty, reason: l.name);
      }
      expect(S.proefNietsGemeten(21), contains('21'), reason: l.name);
    }
    useLanguage(AppLanguage.nl);
  });
}
