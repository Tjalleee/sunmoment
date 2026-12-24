// Update 1, build agent u1today (logica-audit-30-2026-11-20.md, dims 14,
// 15 and 25; backlog-2026-11-16.md §12 E6): Today's box, tabs, week strip
// and the "Waarom?" sheets.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update1_u1today_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/today/today_controller.dart';
import 'package:sunmoment/ui/today/week_strip.dart';
import 'package:sunmoment/ui/why_text.dart';

Settings _utrecht({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    panels: panels ? 10 : 0,
    applianceIds: {'wasmachine', 'vaatwasser'},
    contract: contract);

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<T> _at<T>(DateTime day, int hour, Future<T> Function() body) =>
    withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, hour))),
        body);

Future<String> _today(WidgetTester t, Settings s, DateTime day, int hour,
    List<double> clouds,
    {bool autoTomorrow = false, bool trial = true}) async {
  return _at(day, hour, () async {
    if (trial) await Access.startTrialIfNeeded();
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: s,
        autoTomorrow: autoTomorrow,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day),
            cloudFactorPerDay: clouds))));
    await _settle(t);
    return t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
        .join('\n');
  });
}

DayOutlook _d(int i, DayVerdict v, double kwh, double wash) => DayOutlook(
    day: DateTime(2026, 11, 18 + i),
    index: i,
    hasForecast: true,
    fromUtc: DateTime.utc(2026, 11, 18 + i, 10),
    toUtc: DateTime.utc(2026, 11, 18 + i, 12),
    verdict: v,
    blockKwh: kwh,
    washKwh: wash);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    firstUseDay = null;
  });

  group('C29 the box: a card that comes back is new again', () {
    test('(fix) the second winter is not kept away by an open question', () {
      // Last season's winter card and an open question that wins the
      // fallback every day.
      var state = const BoxState(seen: {
        'winter': '2025-12-01',
        'greyRun': '2026-01-10',
        'ask:notify': '2026-10-01',
      });
      // November: winter not due (between seasons).
      var r = pickBox({BoxCard.ask}, state,
          today: '2026-11-20', askVariant: 'notify');
      expect(r.state.seen.containsKey('winter'), isFalse);
      expect(r.state.seen.containsKey('greyRun'), isFalse);
      state = r.state;
      // December: winter is due again and shows, though the question is
      // still open.
      r = pickBox({BoxCard.ask, BoxCard.winter}, state,
          today: '2026-12-01', askVariant: 'notify');
      expect(r.shown, BoxCard.winter);
    });

    test('guard: a card still due keeps its day; group 6 keeps its days',
        () {
      const state = BoxState(seen: {
        'winter': '2026-12-01',
        'week': '2026-11-28',
      });
      final r = pickBox({BoxCard.winter, BoxCard.ask}, state,
          today: '2026-12-02', askVariant: 'home');
      expect(r.shown, BoxCard.ask);
      expect(r.state.seen['winter'], '2026-12-01');
      expect(r.state.seen['week'], '2026-11-28');
    });
  });

  group('C30 the price invitation\'s one day', () {
    test('(fix) written only when shown, and only once', () async {
      _prefs();
      await markInviteShown('2026-11-20');
      await markInviteShown('2026-11-21');
      expect(await SharedPreferencesAsync().getString(inviteDayKey),
          '2026-11-20');
    });
  });

  group('C48 the explanation passes the reason', () {
    final grey = DayPlan(
        verdict: DayVerdict.weinigZon,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: const []);
    test('(fix) no "zon te laag" on a snow day', () {
      expect(explanationForPlan(ExplanationKind.clearCool, grey),
          ExplanationKind.clearLowSun);
      expect(explanationForPlan(ExplanationKind.clearCool, grey, snow: true),
          isNull);
    });
    test('(fix) not when the heat pump took the sun', () {
      final heating = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.5,
          heatingKw: 1.0,
          runs: const []);
      expect(heating.heatingTookTheSun, isTrue);
      expect(explanationForPlan(ExplanationKind.clearCool, heating),
          ExplanationKind.clearCool);
    });
  });

  group('C44 the day of use without a trial', () {
    // A Dutch roof's clock, as the app sets it, whatever the phone's zone.
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));
    final now = DateTime.utc(2026, 11, 20, 14);
    const free =
        Access(trialStartUtc: null, purchased: false, nothingToLock: true);
    test('(fix) counted from the first day of use', () {
      expect(dayOfUse(free, now), 365, reason: 'unknown: far on, as before');
      firstUseDay = '2026-11-20';
      expect(dayOfUse(free, now), 0);
      expect(firstWeekOfUse(free, now), isTrue);
      firstUseDay = '2026-11-10';
      expect(dayOfUse(free, now), 10);
      expect(firstWeekOfUse(free, now), isFalse);
    });
    test('guard: a purchase without a trial stays far on', () {
      firstUseDay = '2026-11-20';
      const bought = Access(trialStartUtc: null, purchased: true);
      expect(dayOfUse(bought, now), 365);
    });
    test('the first look keeps today; an older install is far on', () async {
      _prefs();
      await withClock(Clock.fixed(now), () => loadFirstUseDay(boxStateKey: boxKey));
      expect(firstUseDay, isoDay(placeTime(now)));
      _prefs({boxKey: '{}'});
      await withClock(Clock.fixed(now), () => loadFirstUseDay(boxStateKey: boxKey));
      expect(dayOfUse(free, now), greaterThan(300));
    });
    test('(fix) the free cheap line leaves out the stretches that are over',
        () {
      final s = _utrecht(panels: false, contract: _night);
      final day = DateTime(2026, 11, 16);
      final at15 = placeToUtc(DateTime(2026, 11, 16, 15));
      expect(FreeCheapLine.textOf(s, day, nowUtc: at15),
          S.prijsGoedkoopTitel('23:00–07:00', isToday: true));
      final at5 = placeToUtc(DateTime(2026, 11, 16, 5));
      expect(FreeCheapLine.textOf(s, day, nowUtc: at5),
          S.prijsGoedkoopTitel('00:00–07:00, 23:00–07:00', isToday: true));
    });
  });

  group('C32 the week strip counts from the day shown', () {
    final week = WeekOutlook(floorKwh: 1, days: [
      _d(0, DayVerdict.weinigZon, 0.5, 0.05),
      _d(1, DayVerdict.weinigZon, 0.6, 0.06),
      _d(2, DayVerdict.wisselend, 1.5, 0.3),
      _d(3, DayVerdict.zonnig, 3.0, 0.5),
      _d(4, DayVerdict.weinigZon, 0.5, 0.05),
      _d(5, DayVerdict.weinigZon, 0.5, 0.05),
    ]);

    testWidgets('(fix) on Morgen "beste" is the day the advice names',
        (t) async {
      expect(week.lowSunAdvice(1, DateTime.utc(2026, 11, 18, 18)).day!.index,
          3);
      expect(week.bestAfter(0)!.index, 2, reason: 'the old mark');
      t.view.physicalSize = const Size(1080, 3000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final handle = t.ensureSemantics();
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [
        WeekStrip(
            week: week,
            tab: 1,
            onTomorrow: () {},
            settings: _utrecht(),
            onHabitsChanged: () {}),
      ]))));
      await t.pump();
      final best = find.bySemanticsLabel(RegExp(S.besteLabel));
      expect(best, findsOneWidget);
      expect(
          t.getSemantics(best).label,
          startsWith(S.weekdagLang(DateTime(2026, 11, 21).weekday)));
      // Fixer 77 (r202): tomorrow is spoken with its shown word.
      expect(
          find.bySemanticsLabel(RegExp('^${RegExp.escape(S.morgen)}, '
              '${RegExp.escape(S.weekdagLang(week.days[1].day.weekday))}: ')),
          findsWidgets);
      handle.dispose();
    });
  });

  group('C47 the "Waarom?" sheets keep their own rules', () {
    test('(fix) a day without a window: no 0,2 kWh rule its figures break',
        () {
      final week = WeekOutlook(floorKwh: 0.1, days: [
        _d(0, DayVerdict.wisselend, 1.0, 0.30),
        _d(1, DayVerdict.zonnig, 3.0, 0.32),
        _d(2, DayVerdict.wisselend, 1.0, 0.3),
      ]);
      final plan = DayPlan(
          verdict: DayVerdict.wisselend,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.4,
          runs: const []);
      final why = greyDayWhy(
          plan: plan,
          week: week,
          tab: 0,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          steps: const [])!;
      final text = why.lines.map((l) => l.text).join(' ');
      // Number and unit stay together (\u00A0, update 1 u1taal); \s takes
      // either space.
      expect(text, isNot(contains(RegExp(r'0,2\skWh'))));
      expect(text, contains('geen goed zonnig moment'));
    });
    test('guard: from a grey day the rule is said', () {
      final week = WeekOutlook(floorKwh: 0.1, days: [
        _d(0, DayVerdict.weinigZon, 0.5, 0.05),
        _d(1, DayVerdict.zonnig, 3.0, 0.5),
        _d(2, DayVerdict.wisselend, 1.0, 0.3),
      ]);
      final plan = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.1,
          runs: const []);
      final why = greyDayWhy(
          plan: plan,
          week: week,
          tab: 0,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          steps: const [])!;
      expect(why.lines.map((l) => l.text).join(' '),
          contains(RegExp(r'0,2\skWh')));
    });
    // Fixer 7 (r11): no laundry machine: the advice says "wacht met je
    // apparaten", so the why never says "was" or „bewaar”.
    test('without laundry the why fits "wacht met je apparaten"', () {
      final week = WeekOutlook(floorKwh: 0.1, days: [
        _d(0, DayVerdict.weinigZon, 0.5, 0.05),
        _d(1, DayVerdict.zonnig, 3.0, 0.5),
        _d(2, DayVerdict.wisselend, 1.0, 0.3),
      ]);
      final plan = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0.1,
          runs: const []);
      final text = greyDayWhy(
              plan: plan,
              week: week,
              tab: 0,
              nowUtc: DateTime.utc(2026, 11, 18, 8),
              steps: const [],
              laundry: false)!
          .lines
          .map((l) => l.text)
          .join(' ');
      expect(text, contains('„wacht”'));
      expect(text, isNot(contains('bewaar')));
      expect(text, isNot(contains(' was ')));
    });
  });

  group('E6 the essence in the first week', () {
    test('the line fits the home', () {
      expect(essenceText(_utrecht()),
          'Het beste moment voor je apparaten: op eigen zon.');
      expect(essenceText(_utrecht(contract: _night)),
          'Het beste moment voor je apparaten: op eigen zon of in de goedkope uren.');
      expect(essenceText(_utrecht(panels: false, contract: _night)),
          'Het beste moment voor je apparaten: in de goedkope uren.');
      expect(
          essenceText(_utrecht(
              panels: false,
              contract: const Contract(kind: ContractKind.single))),
          isNull);
    });

    testWidgets('on Today on the first day, one line at the top', (t) async {
      _prefs();
      await _today(t, _utrecht(), DateTime(2027, 5, 18), 9,
          const [1.0, 1.0, 1.0]);
      expect(find.byKey(const ValueKey('essentie_regel')), findsOneWidget);
    });

    testWidgets('gone after day 7', (t) async {
      _prefs();
      await _at(DateTime(2027, 5, 1), 9, Access.startTrialIfNeeded);
      await _today(t, _utrecht(), DateTime(2027, 5, 18), 9,
          const [1.0, 1.0, 1.0]);
      expect(find.byKey(const ValueKey('essentie_regel')), findsNothing);
    });
  });

  group('C31 a snow day keeps its way back', () {
    testWidgets('(fix) "Panelen onder sneeuw · Ongedaan maken"', (t) async {
      _prefs();
      final s = _utrecht();
      final day = DateTime(2027, 1, 12);
      s.markSnow(day);
      await _today(t, s, day, 10, const [1.0, 1.0, 1.0]);
      expect(find.byKey(const ValueKey('sneeuw_regel')), findsOneWidget);
      await _at(day, 10, () async {
        await t.tap(find.byKey(const ValueKey('sneeuw_ongedaan')));
        await _settle(t, 6);
      });
      expect(s.snowOn(day), isFalse);
    });
  });

  group('C7 the evening on fixed cheap hours', () {
    testWidgets('(fix) tonight\'s rows keep Today in view', (t) async {
      _prefs();
      final s = _utrecht(
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
      final text = await _today(t, s, DateTime(2026, 11, 18), 18,
          const [0.05, 0.05, 1, 1, 1],
          autoTomorrow: true);
      expect(text, isNot(contains('Morgen goedkoop')));
    });
  });

  group('the snow text and the new lines, in every language', () {
    test('all 23 say it, and differ by case', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final both = S.essentieRegel(zon: true, goedkoop: true);
        final sun = S.essentieRegel(zon: true, goedkoop: false);
        final cheap = S.essentieRegel(zon: false, goedkoop: true);
        expect({both, sun, cheap}.length, 3, reason: l.name);
        expect(S.regelNaVensterZon, isNot(contains('%')), reason: l.name);
        expect(
            S.waaromBewaarZonniger('X', '0,32', '0,30', isToday: true),
            allOf(contains('0,32'), contains('0,30')),
            reason: l.name);
        expect(
            S.waaromWachtZonniger('X', '0,32', '0,30', isToday: true),
            allOf(contains('0,32'), contains('0,30'),
                isNot(S.waaromBewaarZonniger('X', '0,32', '0,30',
                    isToday: true))),
            reason: l.name);
        expect(S.waaromWacht('X', '0,32', '0,30', '0,2', isToday: false),
            allOf(contains('0,32'), contains('0,30'), contains('0,2')),
            reason: l.name);
        expect(S.sneeuwUitleg, isNotEmpty, reason: l.name);
      }
      useLanguage(AppLanguage.nl);
      expect(S.sneeuwUitleg,
          'Vandaag rekent de app niet op zon. Deze dag gebruikt de app niet om te leren hoeveel je panelen opleveren.');
      useLanguage(AppLanguage.en);
      expect(S.sneeuwUitleg,
          'Today the app does not plan on sun. The app leaves this day out when it learns how much your panels make.');
      useLanguage(AppLanguage.nl);
    });
  });
}
