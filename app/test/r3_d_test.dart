// Review 6, round 3, R3-D: Today and the first minute. §25.4/§4.6 (row 1
// of the plan), §3.17 ("Anders…"), §3.4 (a plan on the price in the
// plan's own card), §3.11 (the words under the days), §3.15 (yesterday's
// yield once a month), §3.21 (a question gets an answer), §3.30 (the
// weeks in the overview), §4.7 (laundry not wet all night), §2.8/§2.13
// (welcome and no internet), and the new texts in every language.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/extras.dart'
    show kYieldLinkDays, yieldLinkDue;
import 'package:sunmoment/ui/today/hints.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/week_strip.dart' show sunBarFraction;
import 'helpers_icon.dart';

const _zone = 'Europe/Amsterdam';
final _day = DateTime(2027, 6, 15); // a Tuesday

DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m));

Appliance _a(Appliance base, TimerKind k) => Appliance(
    id: base.id,
    peakKw: base.peakKw,
    programDuration: base.programDuration,
    peakDuration: base.peakDuration,
    timerKind: k,
    maxTimerAhead: const Duration(hours: 24),
    needsSomeoneHome: false,
    timerStep: const Duration(minutes: 30));

DayPlan _plan(TimerKind washerKind) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(17),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(
            appliance: _a(Appliance.washer, washerKind), startUtc: _at(11)),
        PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(13)),
      ],
    );

PlanRows _rows(DayPlan plan, {String? heroId}) {
  final now = _at(8);
  return PlanRows.of(
      plan: plan,
      runs: runViews(plan, now),
      nowUtc: now,
      today: true,
      heroId: heroId);
}

Widget _app(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  setUp(() {
    usePlaceZone(_zone);
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  group('§25.4 row 1 of the plan says its act small', () {
    test('"klaar over": the hours and when it is done',
        () {
      final rows = _rows(_plan(TimerKind.readyIn), heroId: 'wasmachine');
      final washer = rows.rows.first;
      expect(washer.action, PlanRowAction.hero);
      final v = washer.view;
      expect(washer.heroLine,
          S.timerOpKlaar(S.uren(v.instr.delay!), clockAt(v.readyUtc)));
      expect(washer.heroLine, startsWith('Timer op '));
      expect(washer.heroLine, contains('klaar rond'));
      // In the place of the start line: the row is no taller than it was.
      expect(washer.startLine, isNull);
      // The other row keeps its bold instruction, no small act.
      expect(rows.rows.last.action, PlanRowAction.instruction);
      expect(rows.rows.last.heroLine, isNull);
    });

    test('"start over": the hours and the start', () {
      final rows = _rows(_plan(TimerKind.startIn), heroId: 'wasmachine');
      final washer = rows.rows.first;
      final v = washer.view;
      expect(washer.heroLine,
          S.timerOpStart(S.uren(v.instr.delay!), hhmm(washer.startLocal)));
      expect(washer.startLine, isNull);
    });

    test('without the day card saying it, nothing changes', () {
      final rows = _rows(_plan(TimerKind.readyIn));
      expect(rows.rows.first.heroLine, isNull);
      expect(rows.rows.first.action, PlanRowAction.instruction);
    });

    test('an end time has no number of hours: no small act', () {
      final rows = _rows(_plan(TimerKind.endTime), heroId: 'wasmachine');
      expect(rows.rows.first.action, PlanRowAction.hero);
      expect(rows.rows.first.heroLine, isNull);
    });
  });

  group('§4.6 the row that is due', () {
    testWidgets('has a soft field; a later row has none', (t) async {
      Widget row(RunStatus status, bool loud) => PlanRow(
          status: status,
          chip: true,
          loud: loud,
          time: null,
          icon: Icons.local_laundry_service,
          name: 'Wasmachine',
          body: const Text('x'),
          isLast: false);
      await t.pumpWidget(_app(PlanTimeline(rows: [
        row(RunStatus.now, true),
        row(RunStatus.later, false),
      ])));
      expect(find.byKey(const ValueKey('rij_nu_vlak')), findsOneWidget);
    });
  });

  group('§3.17 the menu of a run', () {
    testWidgets('is the word "Anders…", with an icon per line', (t) async {
      SkipKind? picked;
      var calendar = 0;
      await t.pumpWidget(_app(SkipMenu(
          applianceId: 'wasmachine',
          onPick: (k) => picked = k,
          onCalendar: () => calendar++)));
      expect(find.text(S.andersMenu), findsOneWidget);
      expect(findIcon(Icons.more_horiz), findsNothing);
      // The touch area is 48 high.
      expect(t.getSize(find.byType(SkipMenu)).height,
          greaterThanOrEqualTo(48));
      await t.tap(find.text(S.andersMenu));
      await t.pumpAndSettle();
      expect(findIcon(Icons.event_busy), findsOneWidget);
      expect(findIcon(Icons.done_all), findsOneWidget);
      expect(findIcon(Icons.event_outlined), findsOneWidget);
      expect(find.byType(PopupMenuDivider), findsOneWidget);
      expect(find.text(S.vandaagNietUitleg), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vandaag_niet_wasmachine')));
      await t.pumpAndSettle();
      expect(picked, SkipKind.notToday);
      expect(calendar, 0);
    });
  });

  group('§3.11 the words under the days', () {
    // Review 9 #6/#15 (R9B): Flutter draws no hyphen at a soft hyphen
    // ("wechsel haft"): a short word per language instead, never a soft
    // hyphen.
    test('a short word under the days, never a soft hyphen', () {
      useLanguage(AppLanguage.de);
      // Fixer 68 (review 178): de says "teils sonnig" everywhere, like
      // the notifications; two words take two lines under the day.
      expect(S.dagKortTegel(DayVerdict.wisselend), 'teils sonnig');
      expect(S.dagKort(DayVerdict.wisselend), 'teils sonnig');
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final v in DayVerdict.values) {
          expect(S.dagKortTegel(v).contains('\u00AD'), isFalse,
              reason: '$l $v');
          expect(S.dagKortTegel(v), isNotEmpty);
        }
      }
    });

    test('the bar still follows the word (§3.8 stays)', () {
      expect(sunBarFraction(DayVerdict.weinigZon, 5, 5), lessThan(0.31));
      expect(sunBarFraction(DayVerdict.zonnig, 5, 5), 1.0);
    });
  });

  group('§3.15 yesterday\'s yield on Today', () {
    test('at most once in a month', () {
      expect(yieldLinkDue(lastShown: null, today: '2026-11-13'), isTrue);
      // The day it shows it stays.
      expect(yieldLinkDue(lastShown: '2026-11-13', today: '2026-11-13'),
          isTrue);
      expect(yieldLinkDue(lastShown: '2026-11-12', today: '2026-11-13'),
          isFalse);
      expect(yieldLinkDue(lastShown: '2026-10-20', today: '2026-11-13'),
          isFalse);
      expect(kYieldLinkDays, 30);
      expect(yieldLinkDue(lastShown: '2026-10-14', today: '2026-11-13'),
          isTrue);
    });

    test('Dutch follows the word list: what the panels gave', () {
      expect(S.opbrengstLink, contains('wat je panelen gisteren leverden'));
      expect(S.opbrengstLink, isNot(contains('opbrengst')));
    });
  });

  group('§3.21 a hint that asks a question', () {
    testWidgets('the balcony hint: "Reken het uit" filled, "Nee, dank je"',
        (t) async {
      await t.pumpWidget(_app(OnceHint(
          id: HintId.balcony,
          icon: Icons.solar_power_outlined,
          text: 'Een vraag?',
          question: true,
          closeLabel: 'Nee',
          actionLabel: 'Reken het uit',
          onAction: () {})));
      await t.pumpAndSettle();
      expect(find.text(S.begrepen), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Reken het uit'),
          findsOneWidget);
      await t.tap(find.text('Nee'));
      await t.pumpAndSettle();
      expect(find.text('Een vraag?'), findsNothing);
    });

    testWidgets('a hint that only tells keeps "Begrepen"', (t) async {
      await t.pumpWidget(_app(const OnceHint(
          id: 'proef', icon: Icons.info_outline, text: 'Een mededeling')));
      await t.pumpAndSettle();
      expect(find.text(S.begrepen), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });
  });

  group('§4.7 a night at one price', () {
    // Cheap from 23:00 to 07:00 (a common day/night tariff).
    const t = TariffSchedule(blocks: [HourBlock(23 * 60, 24 * 60), HourBlock(0, 7 * 60)]);

    test('the washing machine is done just before getting up', () {
      final washer = _a(Appliance.washer, TimerKind.readyIn);
      final td = planTariffDay(t, _day,
          nowUtc: _at(20), appliances: [washer], someoneHome: true);
      final r = td.runs.single;
      final end = placeTime(r.startUtc.add(washer.programDuration));
      // In the night after this day, and not hours before the morning.
      expect(end.hour * 60 + end.minute, lessThanOrEqualTo(kAwakeFromHour * 60));
      expect(end.hour, greaterThanOrEqualTo(5),
          reason: 'was done at about 01:00 and lay wet until the morning');
      expect(t.bandAt(placeTime(r.startUtc)).cheap, isTrue);
    });

    test('the dishwasher may stay early', () {
      final dish = _a(Appliance.dishwasher, TimerKind.readyIn);
      final td = planTariffDay(t, _day,
          nowUtc: _at(20), appliances: [dish], someoneHome: true);
      expect(placeTime(td.runs.single.startUtc).hour, 23);
    });
  });

  group('§2.13 no internet at the first start', () {
    testWidgets('says that the settings are kept', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: ErrorView(onRetry: () {}))));
      expect(find.text(S.instellingenBewaard), findsOneWidget);
      expect(S.instellingenBewaard, contains('bewaard'));
    });
  });

  group('the texts', () {
    test('every language has every new text, in its own words', () {
      useLanguage(AppLanguage.nl);
      List<String> all() => [
            S.timerOpKlaar('2 uur', '11:40'),
            S.timerOpStart('2 uur', '09:40'),
            S.geenMeldingKlopt(null),
            S.geenMeldingKlopt('zondag'),
            S.exportWeetJe,
            S.welkomKlein,
            S.instellingenBewaard,
            S.waaromEenvoudig(bijnaAlles: true),
            S.waaromEenvoudig(bijnaAlles: false),
            S.welkomUitleg,
            S.ogVraag,
            S.overzichtTitel,
            S.prijsNietWakker('X', '07:00', '22:00'),
          ];
      final nl = all();
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final own = all();
        for (var i = 0; i < own.length; i++) {
          expect(own[i].trim(), isNotEmpty, reason: '$l #$i');
          if (l != AppLanguage.nl) {
            expect(own[i], isNot(nl[i]), reason: '$l #$i is still Dutch');
          }
        }
        for (final s in [S.andersMenu, S.invullen]) {
          expect(s.trim(), isNotEmpty, reason: '$l');
        }
        // Both numbers are in the line of row 1, and the day in the grey
        // day's line.
        expect(own[0], contains('11:40'), reason: '$l');
        expect(own[1], contains('09:40'), reason: '$l');
        expect(own[3], contains('zondag'), reason: '$l');
        expect(own[2], isNot(contains('null')), reason: '$l');
        // "Almost all" and "a large part" differ.
        expect(own[7], isNot(own[8]), reason: '$l');
        // prijsNietWakker (eigenAlleenThuis, gone from Strings, was before it).
        expect(own[12], contains('X'), reason: '$l');
      }
    });

    test('Dutch: the welcome is three short sentences; "ongeveer", not "±"', () {
      // D2 (15 Nov 2026): a third sentence names the cheap hours.
      expect('.'.allMatches(S.welkomUitleg).length, 3);
      expect(S.welkomUitleg, contains('timer'));
      expect(S.welkomKlein, contains('Geen account'));
      expect(S.approx('1,6 kWh'), 'ongeveer\u00A01,6 kWh');
      expect(S.overzichtTitel, 'Je besparing');
    });
  });
}
