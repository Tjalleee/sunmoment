// Update 2, build agent u2today (logica-audit-100-2026-11-21.md: D15, D16,
// D27, D33, D35, D43, D59, D63, D64, D66, D67, D77 and lows): Today's
// screen, its controller and the start a tap logs.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update2_u2today_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/notification_actions.dart'
    show loggedStartUtc;
import 'package:sunmoment/background/scheduler/message_policy.dart'
    show firstWeekGreyMessage;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

const _zone = 'Europe/Amsterdam';

DateTime _june(int h, [int m = 0]) =>
    placeToUtc(DateTime(2027, 6, 15, h, m));

/// Whole-hour steps, 12 hours of reach: the default guessed timer.
final _washer = Appliance.washer.copyWith(
    timerStep: const Duration(hours: 1),
    maxTimerAhead: const Duration(hours: 12));
final _dish = Appliance.dishwasher.copyWith(
    timerStep: const Duration(hours: 1),
    maxTimerAhead: const Duration(hours: 12));

DayPlan _plan(List<PlannedRun> runs) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _june(10),
      windowEndUtc: _june(19),
      maxSurplusKw: 3,
      runs: runs,
    );

Settings _utrecht({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    panels: panels ? 10 : 0,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true,
    contract: contract);

void _prefs([SharedPreferencesAsyncPlatform? platform]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      platform ?? InMemorySharedPreferencesAsync.empty();
  resetForecastFetch();
}

Future<T> _at<T>(DateTime day, int hour, Future<T> Function() body) =>
    withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, hour))),
        body);

/// Settings that read a stored log as broken storage.
final class _BrokenSunLog extends InMemorySharedPreferencesAsync {
  _BrokenSunLog() : super.empty();
  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) {
    if (key == 'sun_log_v2') throw StateError('storage read failed');
    return super.getString(key, options);
  }
}

class _SlowSource implements WeatherSource {
  final WeatherSource inner;
  final Duration delay;
  _SlowSource(this.inner, this.delay);
  @override
  String get attribution => inner.attribution;
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    await Future<void>.delayed(delay);
    return inner.forecast(latitude: latitude, longitude: longitude, days: days);
  }
}

class _NoSource implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      throw StateError('offline');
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

Future<String> _today(WidgetTester t, Settings s, DateTime day, int hour,
    List<double> clouds,
    {bool autoTomorrow = false,
    Size size = const Size(1080, 7000),
    WeatherSource? weather}) async {
  return _at(day, hour, () async {
    await Access.startTrialIfNeeded();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: s,
        autoTomorrow: autoTomorrow,
        weather: weather ??
            FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: clouds))));
    await _settle(t);
    return t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
        .join('\n');
  });
}

void main() {
  setUp(() {
    usePlaceZone(_zone);
    useLanguage(AppLanguage.nl);
  });

  group('D15 the timer not known: the planned start, never a guessed one',
      () {
    test('(fix) the row logs the start it says, and says "Aangezet"', () {
      final plan = _plan([PlannedRun(appliance: _washer, startUtc: _june(10))]);
      final now = _june(8, 10);
      final rows = PlanRows.of(
          plan: plan,
          runs: runViews(plan, now),
          nowUtc: now,
          today: true,
          timerUnknown: true);
      final row = rows.rows.single;
      // The guessed whole-hour timer would start it later than planned.
      expect(row.view.shownStartUtc, isNot(_june(10)));
      expect(row.action, PlanRowAction.startOnly);
      expect(row.clock, isTrue);
      expect(row.logStartUtc, _june(10));
      expect(placeTime(_june(10)), row.startLocal);
    });

    test('(fix) a late run: "zet hem nu aan", the start does not move', () {
      final plan =
          _plan([PlannedRun(appliance: _dish, startUtc: _june(11, 30))]);
      final a = runView(staggeredRuns(plan, _june(12)).single, _june(12));
      final b =
          runView(staggeredRuns(plan, _june(12, 15)).single, _june(12, 15));
      final sa = runSentence(a, unknownTimer: true);
      final sb = runSentence(b, unknownTimer: true);
      expect(sa.act.toLowerCase(), contains('nu aan'));
      expect(sb.act, sa.act);
      expect(a.handStartUtc.isAtSameMomentAs(_june(12)), isTrue);
      expect(b.handStartUtc.isAtSameMomentAs(_june(12, 15)), isTrue);
      // The row says it too, and logs now.
      final rows = PlanRows.of(
          plan: plan,
          runs: [b],
          nowUtc: _june(12, 15),
          today: true,
          timerUnknown: true);
      expect(rows.rows.single.line, S.zetNuAan);
      expect(rows.rows.single.action, PlanRowAction.instruction);
      expect(rows.rows.single.logStartUtc.isAtSameMomentAs(_june(12, 15)),
          isTrue);
    });

    test('(fix) the message\'s "Geregeld" logs the planned start', () {
      final plan = _plan([PlannedRun(appliance: _washer, startUtc: _june(10))]);
      final v = runViews(plan, _june(8, 10)).single;
      expect(loggedStartUtc(v, _june(8, 10), unknownTimer: true), _june(10));
      expect(loggedStartUtc(v, _june(8, 10), unknownTimer: false),
          v.shownStartUtc);
    });

    test('(fix) the sun morning message beyond the guessed reach: a clock '
        'time with its button', () {
      final plan = _plan([PlannedRun(appliance: _washer, startUtc: _june(17))]);
      final now = _june(6);
      expect(runViews(plan, now).single.instr.beyondTimerRange, isTrue);
      final msg = buildMorningMessage(plan, now, unknownAll: true)!;
      final all = '${msg.title} ${msg.body}';
      expect(all, contains('17:00'));
      expect(all, isNot(contains('te ver')));
      final runs = morningActionRuns(plan, now, unknownAll: true);
      expect(runs.map((r) => r.id), ['wasmachine']);
      expect(runs.single.clock, isTrue);
      // A known timer keeps the old way: set it later, no button.
      expect(morningActionRuns(plan, now), isEmpty);
    });
  });

  group('D33 and D77: the tab and the box', () {
    test('(fix) Morgen from the message keeps the box where the screen '
        'would pick Morgen too', () async {
      _prefs();
      await _at(DateTime(2026, 11, 18), 20, () async {
        await Access.startTrialIfNeeded();
        final c = TodayController(
            settings: _utrecht(),
            autoTomorrow: true,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2026, 11, 18),
                cloudFactorPerDay: List.filled(5, 1.0)));
        c.start();
        final loaded = await c.future;
        c.tab = c.tabFor(loaded, utcNow());
        expect(c.tab, 1);
        expect(c.openedOnTomorrow, isTrue);
        // The evening message's tap, or the app icon's "Morgen".
        c.chooseTab(1);
        expect(c.openedOnTomorrow, isTrue);
        c.tab = c.tabFor(loaded, utcNow());
        expect(c.openedOnTomorrow, isTrue);
        // A tap on Vandaag is the user's own choice.
        c.chooseTab(0);
        expect(c.openedOnTomorrow, isFalse);
        c.dispose();
      });
    });

    test('(fix) a grey away evening does not hold Vandaag for rows it never '
        'shows', () async {
      _prefs();
      await _at(DateTime(2026, 11, 18), 18, () async {
        await Access.startTrialIfNeeded();
        final s = _utrecht(
            contract: const Contract(
                kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
          ..awayFrom = '2026-11-16'
          ..awayUntil = '2026-11-18';
        final c = TodayController(
            settings: s,
            autoTomorrow: true,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2026, 11, 18),
                cloudFactorPerDay: const [0.05, 1, 1, 1, 1]));
        c.start();
        final loaded = await c.future;
        expect(c.priceRowsLeft(loaded, utcNow()), isFalse);
        expect(c.tabFor(loaded, utcNow()), 1);
        // Home again: tonight's rows hold Vandaag (C7).
        s
          ..awayFrom = null
          ..awayUntil = null;
        c.recompute();
        final home = await c.future;
        expect(c.priceRowsLeft(home, utcNow()), isTrue);
        c.dispose();
      });
    });
  });

  group('D77 the first-week grey message', () {
    test('(fix) hourly prices: the cheap hours still to come', () {
      final day = DateTime(2026, 11, 18);
      final week = WeekOutlook(days: [
        for (var i = 0; i < 2; i++)
          DayOutlook(
              day: DateTime(day.year, day.month, day.day + i),
              index: i,
              hasForecast: i == 0,
              verdict: DayVerdict.weinigZon,
              blockKwh: 0.4,
              fromUtc: null,
              toUtc: null),
      ], floorKwh: 1);
      final s = _utrecht()..dynamicContract = true;
      DateTime h(int x) => placeToUtc(DateTime(2026, 11, 18, x));
      final hours = [
        for (var x = 0; x < 24; x++)
          PriceHour(
              startUtc: h(x),
              endUtc: h(x + 1),
              mean: x == 13 || x == 14 ? 0.10 : 0.30,
              rank: x == 13 || x == 14 ? PriceRank.cheap : PriceRank.normal),
      ];
      final at = h(7) .add(const Duration(minutes: 30));
      final m = firstWeekGreyMessage(s, week, 0, at, day: day, hours: hours);
      expect(m.title, isNot(S.geenGoedMoment(isToday: true)));
      expect(m.title, contains('13:00'));
      // Without the hours: as before.
      expect(firstWeekGreyMessage(s, week, 0, at, day: day).title,
          S.geenGoedMoment(isToday: true));
    });
  });

  group('D27 the car on the Morgen the screen opened on', () {
    testWidgets('(fix) tonight\'s cheap charge, not "charge whenever"',
        (t) async {
      _prefs();
      final s = _utrecht(
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
        ..evPhases = 1;
      final text = await _today(
          t, s, DateTime(2026, 11, 18), 20, const [1, 0.05, 0.05, 0.05, 0.05],
          autoTomorrow: true);
      expect(text, isNot(contains(S.autoNiet)));
      expect(text, isNot(contains(S.autoNietMorgen)));
      expect(text, contains(S.autoGoedkoop('23:00', '07:00')));
    });

    testWidgets('(fix) one price: the fallback does not say "today"',
        (t) async {
      _prefs();
      final s = _utrecht()..evPhases = 1;
      final text = await _today(
          t, s, DateTime(2026, 11, 18), 20, const [1, 0.05, 0.05, 0.05, 0.05],
          autoTomorrow: true);
      expect(text, isNot(contains(S.autoNiet)));
      expect(text, contains(S.autoNietMorgen));
    });
  });

  group('D43 a failed load', () {
    test('(fix) is noted in the error log', () async {
      _prefs(_BrokenSunLog());
      await _at(DateTime(2026, 11, 18), 10, () async {
        final c = TodayController(
            settings: _utrecht(),
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2026, 11, 18),
                cloudFactorPerDay: List.filled(5, 1.0)));
        c.start();
        await expectLater(c.future, throwsStateError);
        final lines = await recentErrors();
        expect(lines.any((l) => l.contains('today.load')), isTrue,
            reason: lines.join('\n'));
        c.dispose();
      });
    });

    testWidgets('(fix) the screen does not blame the internet', (t) async {
      await t.pumpWidget(_app(Scaffold(body: ErrorView(onRetry: () {}))));
      expect(find.text(S.planNietGemaakt), findsOneWidget);
      expect(find.textContaining('Controleer je internet'), findsNothing);
      expect(S.planNietGemaakt, contains('niet aan je internet'));
    });
  });

  group('D63 a first start on a network that hangs', () {
    test('(fix) the typical day after a few seconds, then the forecast',
        () async {
      _prefs();
      await _at(DateTime(2026, 11, 18), 10, () async {
        final watch = Stopwatch()..start();
        final c = TodayController(
            settings: _utrecht(),
            weather: _SlowSource(
                FakeWeatherSource(
                    firstDayUtc: DateTime.utc(2026, 11, 18),
                    cloudFactorPerDay: List.filled(5, 1.0)),
                kSlowForecast + const Duration(seconds: 3)));
        c.start();
        final first = await c.future;
        expect(first.forecast.typical, isTrue);
        expect(c.typicalShown, isTrue);
        expect(watch.elapsed, lessThan(kSlowForecast + const Duration(seconds: 2)));
        // The real forecast replaces it when it comes.
        await Future<void>.delayed(const Duration(seconds: 5));
        final late = await c.future;
        expect(late.forecast.typical, isFalse);
        expect(c.typicalShown, isFalse);
        // A slow network is no error.
        expect((await recentErrors()).where((l) => l.contains('fetch')),
            isEmpty);
        c.dispose();
      });
    }, timeout: const Timeout(Duration(seconds: 40)));
  });

  group('D64 the typical day', () {
    testWidgets('(fix) a tap logs no saved sun from an invented day',
        (t) async {
      _prefs();
      final s = _utrecht();
      await _today(t, s, DateTime(2027, 6, 15), 9, const [],
          weather: _NoSource());
      final log = find.byKey(const ValueKey('log'));
      expect(log, findsWidgets);
      await _at(DateTime(2027, 6, 15), 9, () async {
        await t.tap(log.first);
        await _settle(t);
      });
      final sun = await t.runAsync(SunLog.load);
      expect(sun!.saved.values.every((v) => v == 0), isTrue,
          reason: '${sun.saved}');
    });
  });

  group('D35, D59 the grey day', () {
    testWidgets('(fix) no "wacht tot" where the time does not matter',
        (t) async {
      _prefs();
      final s = _utrecht()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.30, currency: 'EUR');
      expect(s.timingQuiet, isTrue);
      final text = await _today(
          t, s, DateTime(2026, 11, 18), 10, const [0.05, 1, 1, 1, 1]);
      expect(text, contains(S.zelfGebruikGeenWinst));
      expect(text, isNot(contains('Wacht tot')));
    });

    testWidgets('(fix) the home battery says the evening, with "Hoe vol"',
        (t) async {
      _prefs();
      final s = _utrecht()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..homeBatteryLevelPct = 80
        ..homeBatteryLevelAtUtc = placeToUtc(DateTime(2026, 11, 18, 8));
      await _today(t, s, DateTime(2026, 11, 18), 10,
          const [0.05, 0.05, 0.05, 0.05, 0.05]);
      expect(find.byKey(const ValueKey('plan_batterij')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan_batterij_stand')), findsOneWidget);
    });

    test('(low) tomorrow\'s battery line says tomorrow evening', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.accuRegelMorgen('6', ochtend: true),
            isNot(S.accuRegel('6', ochtend: true)), reason: l.name);
        expect(S.accuRijMorgen('X', '19:00'), isNot(S.accuRij('X', '19:00')),
            reason: l.name);
        expect(S.autoNietMorgen, isNot(S.autoNiet), reason: l.name);
        expect(S.planNietGemaakt, isNotEmpty, reason: l.name);
      }
      useLanguage(AppLanguage.nl);
      expect(S.accuRijMorgen('Wasdroger', '19:00'), contains('morgenavond'));
      expect(batteryRowText(_plan(const []), 'wasdroger', isToday: false),
          isNull);
    });
  });

  group('D66 a wide screen with nothing beside the day', () {
    testWidgets('(fix) one column in the middle', (t) async {
      _prefs();
      final s = _utrecht(
          panels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      await _today(t, s, DateTime(2026, 11, 18), 10, List.filled(5, 1.0),
          size: const Size(1280 * 2.5, 800 * 2.5));
      expect(find.byKey(const ValueKey('vandaag_een_kolom')), findsOneWidget);
      expect(find.byKey(const ValueKey('vandaag_rechts')), findsNothing);
    });
  });

  group('D67 a run started without a tap', () {
    test('(fix) an over row keeps "Andere tijd"', () {
      final plan = _plan([PlannedRun(appliance: _washer, startUtc: _june(11))]);
      final now = _june(20);
      final row = PlanRows.of(
              plan: plan,
              runs: runViews(plan, now),
              nowUtc: now,
              today: true)
          .rows
          .single;
      expect(row.view.over, isTrue);
      expect(row.button, isFalse);
      expect(row.skipMenu, isTrue);
      // Not on another day's tab.
      expect(
          PlanRows.of(
                  plan: plan,
                  runs: runViews(plan, now),
                  nowUtc: now,
                  today: false)
              .rows
              .single
              .skipMenu,
          isFalse);
    });
  });

  group('D16 home early', () {
    testWidgets('(fix) "Ik ben terug" plans the day again', (t) async {
      _prefs();
      final s = _utrecht()
        ..awayFrom = '2026-11-18'
        ..awayUntil = '2026-11-20';
      await _today(t, s, DateTime(2026, 11, 18), 8, List.filled(5, 1.0));
      expect(find.byKey(const ValueKey('weg_regel')), findsOneWidget);
      await _at(DateTime(2026, 11, 18), 8, () async {
        await t.tap(find.text(S.wegTerug));
        await _settle(t);
      });
      expect(find.byKey(const ValueKey('weg_regel')), findsNothing);
      expect(find.byKey(const ValueKey('log')), findsWidgets);
    });
  });
}
