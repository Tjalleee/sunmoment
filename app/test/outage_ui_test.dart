// "Vaste uren zonder stroom": the row in Settings, filling in, changing and
// removing slots, and what Today and the messages say with them.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/outage_text.dart';
import 'package:sunmoment/core/outage_windows.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/home_away_group.dart'
    show outageHoursApply;
import 'package:sunmoment/ui/settings/outage_hours_screen.dart';
import 'package:sunmoment/ui/today.dart';

final _day = DateTime(2027, 6, 14); // a Monday

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home([List<OutageSlot> slots = const []]) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..outages = slots;

Finder _key(String k) => find.byKey(ValueKey(k));

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    outageWindowsEnabled = kOutageWindows;
    usePlaceZone(null);
  });

  group('settings', () {
    void tall(WidgetTester t) {
      t.view.physicalSize = const Size(1080, 3000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
    }

    Future<void> tap(WidgetTester t, Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    testWidgets('add, change and remove', (t) async {
      tall(t);
      final s = _home();
      var saved = 0;
      await t.pumpWidget(_app(
          OutageHoursScreen(settings: s, save: () async => saved++)));
      expect(find.text(S.stroomuitvalUitleg), findsOneWidget);

      await tap(t, _key('stroomuitval_toevoegen'));
      expect(_key('stroomuitval_nacht'), findsNothing);
      await tap(t, _key('stroomuitval_opslaan'));
      expect(s.outages, const [OutageSlot(840, 960)]);
      expect(find.text('14:00–16:00'), findsOneWidget);
      expect(find.text(S.ritmeElkeDag), findsOneWidget);

      // The same hours again: said, not stored twice.
      await tap(t, _key('stroomuitval_toevoegen'));
      await tap(t, _key('stroomuitval_opslaan'));
      expect(s.outages.length, 1);
      expect(find.text(S.alNetUrenAlEr), findsOneWidget);

      // Only on Monday to Friday.
      await tap(t, _key('stroomuitval_0'));
      await tap(t, _key('stroomuitval_dag_6'));
      await tap(t, _key('stroomuitval_dag_7'));
      await tap(t, _key('stroomuitval_opslaan'));
      expect(s.outages, const [
        OutageSlot(840, 960, days: {1, 2, 3, 4, 5})
      ]);
      expect(find.text('Ma Di Wo Do Vr'), findsOneWidget);
      expect(saved, 2);

      await tap(t, _key('stroomuitval_weg_0'));
      expect(s.outages, isEmpty);
      expect(saved, 3);
    });

    testWidgets('no day: Save waits, and says why; back asks', (t) async {
      tall(t);
      final s = _home([const OutageSlot(1320, 30, days: {1})]);
      await t.pumpWidget(
          _app(OutageHoursScreen(settings: s, save: () async {})));
      await tap(t, _key('stroomuitval_0'));
      expect(_key('stroomuitval_nacht'), findsOneWidget);
      await tap(t, _key('stroomuitval_dag_1'));
      expect(find.text(S.stroomuitvalGeenDag), findsOneWidget);
      expect(t.widget<FilledButton>(_key('stroomuitval_opslaan')).onPressed,
          isNull);
      await tap(t, _key('stroomuitval_dag_2'));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text(S.wijzigingenBewaren), findsOneWidget);
      await tap(t, find.text(S.weggooien));
      expect(s.outages, const [OutageSlot(1320, 30, days: {1})]);
    });

    test('the row: where a time is planned, never off-grid', () {
      final s = _home();
      expect(outageHoursApply(s), isTrue);
      expect(outageHoursSummary(s), S.stroomuitvalHint);
      s.outages = const [
        OutageSlot(600, 720),
        OutageSlot(840, 960, days: {1, 3}),
      ];
      expect(outageHoursSummary(s), '10:00–12:00, 14:00–16:00 (Ma Wo)');
      s.offGrid = const OffGrid();
      expect(outageHoursApply(s), isFalse);
      s.offGrid = null;
      outageWindowsEnabled = false;
      expect(outageHoursApply(s), isFalse);
    });
  });

  group('the timer', () {
    const cuts = OutageWindows([OutageSlot(300, 420)]); // 05:00-07:00
    DateTime at(int h, [int d = 14]) => placeDateUtc(2027, 6, d, h);
    DayPlan plan(Appliance a, {int hour = 11, OutageWindows? w = cuts}) =>
        DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: at(10),
            windowEndUtc: at(16),
            maxSurplusKw: 3,
            quiet: w == null ? null : QuietHours.outages(w),
            runs: [PlannedRun(appliance: a, startUtc: at(hour))]);

    setUp(() => usePlaceZone('Europe/Amsterdam'));

    test('a cut before the start: one sentence, with when it is over', () {
      final p = plan(Appliance.washer);
      expect(timerCutLines(runViews(p, at(4)), at(4), cuts),
          [S.uitvalTimer('Wasmachine', '07:00')]);
      // After the cut there is nothing to say.
      expect(timerCutLines(runViews(p, at(8)), at(8), cuts), isEmpty);
      // Without a timer nothing can be lost.
      final hand = Appliance.washer.copyWith(timerKind: TimerKind.none);
      expect(timerCutLines(runViews(plan(hand), at(4)), at(4), cuts), isEmpty);
      expect(
          timerCutLines(runViews(p, at(4)), at(4), cuts,
              except: {'wasmachine'}),
          isEmpty);
    });

    test('in the evening and the morning message, and not without cuts', () {
      final p = plan(Appliance.dishwasher);
      final line = S.uitvalTimer('Vaatwasser', '07:00');
      final evening = at(20, 13);
      expect(buildEveningMessage(p, evening)!.body, endsWith(line));
      expect(
          buildEveningMessage(plan(Appliance.dishwasher, w: null), evening)!
              .body,
          isNot(contains('stroom')));
      expect(buildEveningMessage(p, evening, unknownAll: true)!.body,
          isNot(contains(line)));
      expect(morningBodyWithPlan('x', p, at(4)), contains(line));
      expect(morningBodyWithPlan('x', p, at(8)), isNot(contains(line)));
      expect(
          morningBodyWithPlan('x', p, at(4), unknownAll: true),
          isNot(contains(line)));
    });
  });

  test('the whole sunny part cut: no best moment in share, widget, week', () {
    usePlaceZone('Europe/Amsterdam');
    final now = placeDateUtc(2027, 6, 14, 7);
    DayPlan plan(OutageWindows w) => DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeDateUtc(2027, 6, 14, 9),
        windowEndUtc: placeDateUtc(2027, 6, 14, 17),
        maxSurplusKw: 3,
        quiet: QuietHours.outages(w),
        runs: const []);
    String share(DayPlan p) => buildShareText(
        plan: p, nowUtc: now, isToday: true, lowSunLine: 'laag');
    DayOutlook week(DayPlan p) => dayOutlook(
        day: _day, index: 1, steps: const [], acKw: const [], plan: p,
        hasForecast: true);
    final all = plan(const OutageWindows([OutageSlot(500, 1000)]));
    expect(all.windowCuts, isNotEmpty);
    expect(share(all), contains(S.uitvalZon('09:00–16:40')));
    expect(share(all), isNot(contains('beste moment')));
    final w = widgetDay(all, _day, nowUtc: now)!;
    expect(w.window, isNull);
    expect(w.line, S.uitvalUren('08:20–16:40'));
    expect(week(all).usable, isFalse);
    // An hour or more left: as on any day.
    final part = plan(const OutageWindows([OutageSlot(500, 900)]));
    expect(part.windowCuts, isEmpty);
    expect(share(part), contains('beste moment'));
    expect(week(part).usable, isTrue);
  });

  group('Vandaag', () {
    void on(String name, Settings Function() home,
            Future<void> Function(WidgetTester t) check, {int hour = 7}) =>
        testWidgets(name, (t) async {
          usePlaceZone('Europe/Amsterdam');
          await withClock(Clock.fixed(placeDateUtc(2027, 6, 14, hour)),
              () async {
            t.view.physicalSize = const Size(1080, 8000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            await t.pumpWidget(_app(TodayScreen(
              settings: home(),
              weather: FakeWeatherSource(
                  firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
                  cloudFactorPerDay: List.filled(5, 1.0)),
            )));
            await _settle(t);
            await check(t);
          });
        });

    on('the timer sentence under the plan',
        () => _home(const [OutageSlot(480, 540)]), (t) async {
      expect(find.textContaining('De timer kan dan gewist zijn'),
          findsOneWidget);
    });

    on('without slots no word about it', () => _home(), (t) async {
      expect(find.textContaining('valt de stroom'), findsNothing);
      expect(find.textContaining('rooster'), findsNothing);
    });

    on('the whole sunny part cut: says why',
        () => _home(const [OutageSlot(420, 1230)]), (t) async {
      expect(find.textContaining('In de zonnige uren valt de stroom'),
          findsOneWidget);
    });

    on('cheap hours only: the run stays out, and says what has no moment',
        () => _home(const [OutageSlot(1320, 480)])
          ..hasPanels = false
          ..contract = const Contract(
              kind: ContractKind.timeOfUse, blocks: [HourBlock(1380, 420)]),
        (t) async {
      expect(find.textContaining('zonder stroom (22:00–08:00)'),
          findsOneWidget);
    }, hour: 20);

    on('the car and the boiler: the hours without power beside them',
        () => _home(const [OutageSlot(720, 780)])
          ..evPhases = 1
          ..boiler = BoilerKind.electric, (t) async {
      expect(_key('flex_stroomuitval'), findsOneWidget);
    });
  });
}
