// A calmer Today screen (usability review of 28 October 2026): one card
// about yesterday, "pak vandaag" as the strip says it, the proposal as
// icons under the days, plain timer lines, one note for tomorrow's timers.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Settings _utrecht({bool confirmed = true}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: confirmed);

DayOutlook _day(int i, double kwh, DayVerdict v) {
  final day = DateTime(2026, 10, 27 + i);
  return DayOutlook(
    day: day,
    index: i,
    hasForecast: true,
    verdict: v,
    blockKwh: kwh,
    fromUtc: DateTime.utc(2026, 10, 27 + i, 9),
    toUtc: DateTime.utc(2026, 10, 27 + i, 15),
  );
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, Settings s, List<double> clouds,
    {YieldLog? log}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await t.runAsync(() async => log?.save());
  final now = roofToday();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: clouds),
    ),
  ));
  await _settle(t);
}

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  // Kernflow A4: one card a day in the one box; here it is this card's
  // turn.
  setUp(() {
    yesterdayOnTodayEnabled = true;
    weekProposalOnTodayEnabled = true;
    debugBoxTurn = BoxCard.yesterday;
  });
  tearDown(() {
    yesterdayOnTodayEnabled = false;
    weekProposalOnTodayEnabled = false;
    debugBoxTurn = null;
  });
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  group('pak vandaag as the strip says it', () {
    test('only days the strip calls "bewolkt" count as grey', () {
      const mixed = DayVerdict.wisselend, grey = DayVerdict.weinigZon;
      final low = WeekOutlook(days: [
        _day(0, 8, DayVerdict.zonnig),
        _day(1, 2, mixed),
        _day(2, 2, mixed),
      ], floorKwh: 1);
      expect(low.grabDay(0), isNull);
      final dark = WeekOutlook(days: [
        _day(0, 8, DayVerdict.zonnig),
        _day(1, 2, grey),
        _day(2, 2, grey),
      ], floorKwh: 1);
      expect(dark.grabDay(0), 2);
    });

    test('the proposal never picks a day pak vandaag calls grey', () {
      final week = WeekOutlook(days: [
        _day(0, 8, DayVerdict.zonnig),
        _day(1, 6, DayVerdict.weinigZon),
        _day(2, 6, DayVerdict.weinigZon),
        _day(3, 5, DayVerdict.wisselend),
      ], floorKwh: 1);
      final p = weekProposal(
          week, {'wasmachine': const Habit('wasmachine', 4, HabitSource.user)},
          done: const {},
          nowLocal: DateTime(2026, 10, 27, 8),
          nowUtc: DateTime.utc(2026, 10, 27, 7),
          grabToday: week.grabDay(0) != null);
      for (final d in p.items.single.days) {
        expect(d.verdict, isNot(DayVerdict.weinigZon));
      }
    });
  });

  group('words', () {
    test('the trial banner counts the days', () {
      expect(S.proefBijnaOm(2), 'Nog 2 dagen proef');
      expect(S.proefBijnaOm(1), 'Nog 1 dag proef');
      expect(S.proefBijnaOm(0), 'Je proef is bijna voorbij');
    });

    test('the watchdog says "ongeveer", without the grid-voltage line', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final text in [
          s.waakhondHealthy(92),
          s.waakhondSlightlyLow(80),
          s.waakhondCheck(60),
          s.leerFactor(8, 12, lager: true),
        ]) {
          expect(text, isNot(contains('~')), reason: '${l.name}: $text');
        }
        expect(s.waakhondCheck(60).toLowerCase(),
            isNot(anyOf(contains('netspanning'), contains('voltage'),
                contains('netzspannung'), contains('tension'),
                contains('spænding'))));
      }
      expect(S.leerFactor(8, 12, lager: true),
          'De app verwacht nu 8% minder. Dat leerde hij van 12 dagen die je invulde.');
      expect(S.waakhondHealthy(92), contains('ongeveer 92% van wat de app verwacht'));
    });

    test('the timer line and what it means', () {
      expect(S.zetTimerOp('2 uur'), 'Zet de timer op 2 uur');
      useLanguage(AppLanguage.en);
      expect(S.zetTimerOp('2 hours'), 'Set the timer to 2 hours');
      expect('${S.klaarRondZin('11:40')} ${S.startZelfRond('09:50')}',
          'Done around 11:40. It starts by itself around 09:50.');
    });
  });

  group('screen', () {
    testWidgets('a timer row: the number bold, no "nu" chip, no snackbar',
        (t) async {
      await atRoofTime(8, 0, () async {
        await _open(t, _utrecht(), const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
        expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
        expect(find.textContaining(RegExp(r'^Zet de timer op \d')),
            findsWidgets);
        expect(find.textContaining('Hij start zelf rond'), findsWidgets);
        expect(find.text(S.statusTimerNu), findsNothing);
        expect(find.text(S.statusAanNu), findsNothing);
        await t.tap(find.text(S.timerGezet).first);
        await _settle(t);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.text(S.ongedaanMaken), findsOneWidget);
      });
    });

    testWidgets('tomorrow: one line about the timers, then the starts',
        (t) async {
      await atRoofTime(9, 40, () async {
        // A timer that reaches 6 hours: both are set tomorrow morning.
        await _open(t, _utrecht()..timerMaxAheadHours = 6,
            const [1.0, 1.0, 1.0]);
        await t.tap(find.text(S.morgen).first);
        await _settle(t);
        expect(find.text(S.planVoor(isToday: false)), findsOneWidget);
        expect(find.textContaining('Zet de timers morgen'), findsOneWidget);
        expect(find.text(S.timerMorgenochtend), findsNothing);
        expect(find.textContaining(RegExp(r'^Start rond \d\d:\d\d$')),
            findsNWidgets(2));
      });
    });

    testWidgets('the proposal: icons under the days, read aloud',
        (t) async {
      await atRoofTime(9, 40, () async {
        final handle = t.ensureSemantics();
        await _open(t, _utrecht(), const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]);
        expect(find.textContaining('Voorstel voor'), findsNothing);
        // "Per week" with each appliance's icon and count: the key to the
        // icons (28 October 2026, leuker en handiger); read as one line.
        expect(find.text(S.perWeekKop), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('^Per week: ')), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('voorstel: ')), findsWidgets);
        handle.dispose();
      });
    });

    testWidgets('yesterday: one question, with the precise way', (t) async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final now = roofToday();
        final log = YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
        log.expected[isoDay(DateTime(now.year, now.month, now.day - 1))] = 20;
        await _open(t, s, const [1.0, 1.0], log: log);
        expect(find.text(S.kloptGisteren), findsOneWidget);
        expect(find.text(S.weetJePrecies), findsOneWidget);
        expect(find.text(S.opbrengstLink), findsNothing);
        expect(find.text(S.waakhond), findsNothing);
        await t.tap(find.text(S.klopte));
        await _settle(t);
        expect(find.text(S.kloptGisteren), findsNothing);
      });
    });

    testWidgets('yesterday with entered yields: only the watchdog',
        (t) async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final now = roofToday();
        final log = YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
        for (var a = 1; a <= 3; a++) {
          final k = isoDay(DateTime(now.year, now.month, now.day - a));
          log.expected[k] = 20;
          log.actual[k] = 19;
        }
        await _open(t, s, const [1.0, 1.0], log: log);
        expect(find.text(S.waakhond), findsOneWidget);
        expect(find.text(S.kloptGisteren), findsNothing);
      });
    });

    testWidgets('the timer question on Today: only the kind', (t) async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht(confirmed: false);
        await _open(t, s, const [1.0, 1.0]);
        // R8 #5: not beside a clock-time head.
        expect(find.text(S.kiesEerstTimer), findsNothing);
        expect(find.text(S.timerVraag), findsOneWidget);
        expect(find.text(S.timerStapVraag), findsNothing);
        expect(find.text(S.programmaDuurVraag), findsNothing);
        expect(find.text(S.timerBereik), findsNothing);
        // Review 6, §4.2 (R6-D1): nothing chosen beforehand.
        await t.tap(find.byKey(const ValueKey('timer_wasmachine_readyIn')));
        await _settle(t);
        // Core batch (P055-0): the dishwasher has its own question.
        final dish = find.byKey(const ValueKey('timer_vaatwasser_readyIn'));
        if (dish.evaluate().isNotEmpty) {
          await t.ensureVisible(dish);
          await t.tap(dish);
          await _settle(t);
        }
        await t.ensureVisible(find.widgetWithText(FilledButton, S.opslaan));
        await t.tap(find.widgetWithText(FilledButton, S.opslaan));
        await _settle(t);
        expect(s.timersConfirmed, isTrue);
        expect(find.text(S.kiesEerstTimer), findsNothing);
      });
    });

    // Kernflow round A, A3: months away there is no line about net
    // metering on Today at all; in the last thirty days it is one message
    // in the one box (test/kernflow_a_test.dart).
    testWidgets('net metering months away: nothing on Today', (t) async {
      await atRoofTime(9, 40, () async {
        await _open(t, _utrecht(), const [1.0, 1.0]);
        final end = _utrecht().country.nettingEnds;
        if (end == null || daysBetween(roofToday(), end) <= 30) return;
        expect(find.text(S.salderingStraks(end)), findsNothing);
        expect(find.byKey(const ValueKey('saldering_link')), findsNothing);
      });
    });
  });
}
