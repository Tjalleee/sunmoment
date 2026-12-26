// Homes with nobody in by day: a timer set before leaving that reaches its
// start, long timer steps, a finish with the sun and near the homecoming,
// and what an appliance without a timer can still do.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart' show Country;
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/core/when_away.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/leave_time.dart';
import 'package:sunmoment/ui/setup_fields.dart' show ApplianceTimerFields;
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/away_question.dart';

import 'helpers_clock.dart';

final _summer = DateTime(2027, 7, 5); // a Monday
final _winter = DateTime(2027, 1, 11);

Settings _home(
        {int panels = 10,
        int? back = 18,
        TimerKind timer = TimerKind.readyIn,
        int reach = 12,
        int step = 60,
        Set<String> ids = const {'wasmachine', 'vaatwasser'},
        bool? mayRun}) =>
    Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        panels: panels,
        someoneHome: false,
        homecomingHour: back,
        timersConfirmed: true,
        washerTimerKind: timer,
        washerTimerStepMinutes: step,
        timerMaxAheadHours: reach,
        applianceIds: ids)
      ..setAwayAnswer('vaatwasser', mayRun);

Future<List<DayInputs>> _days(Settings s, DateTime day,
    {List<double>? clouds}) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day),
          cloudFactorPerDay: clouds ?? List.filled(7, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 7);
  return planDays(s, groupByLocalDay(steps), day);
}

DateTime _at(DateTime day, int h, [int m = 0]) =>
    placeDateUtc(day.year, day.month, day.day, h, m);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(() => usePlaceZone('Europe/Amsterdam'));
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('the timer set before leaving', () {
    test('reaches every planned start', () async {
      for (final (kind, reach) in [
        (TimerKind.readyIn, 9),
        (TimerKind.startIn, 6),
        (TimerKind.endTime, 9),
      ]) {
        for (final back in [17, 18, null]) {
          final s = _home(timer: kind, reach: reach, back: back);
          final plan = (await _days(s, _summer)).first.plan;
          expect(plan.runs, isNotEmpty, reason: '$kind $back');
          for (final r in plan.runs) {
            final i = timerInstruction(r, _at(_summer, 7, 15));
            expect(i.beyondTimerRange, isFalse,
                reason: '$kind $reach h, home $back: ${r.appliance.id}');
          }
        }
      }
    });

    test('at 7:15 the furthest setting instead of "set it later"', () async {
      final s = _home(timer: TimerKind.startIn, reach: 6);
      final plan = (await _days(s, _summer)).first.plan;
      final last = plan.runs.last;
      final early = timerInstruction(last, _at(_summer, 6, 45));
      expect(early.beyondTimerRange, isFalse);
      expect(early.delay, lessThanOrEqualTo(const Duration(hours: 6)));
      // The night before there is time left: no setting is made up.
      final night = timerInstruction(last, _at(_summer, 0, 30));
      expect(night.beyondTimerRange, isTrue);
    });

    test('someone home: the plan does not change', () async {
      final s = _home(timer: TimerKind.startIn, reach: 6)..someoneHome = true;
      expect(s.timersSetUtcFor(_summer), isNull);
      expect((await _days(s, _summer)).first.plan.runs.first.setByUtc, isNull);
    });
  });

  test('steps of three hours: the run lands on the sun', () async {
    final s = _home(
        panels: 4,
        timer: TimerKind.startIn,
        reach: 9,
        step: 180,
        ids: {'wasmachine'});
    final plan = (await _days(s, _summer)).first.plan;
    final run = plan.runs.single;
    final now = _at(_summer, 7, 45);
    final i = timerInstruction(run, now);
    expect(i.delay!.inMinutes % 180, 0);
    final start = i.startNow ? now : now.add(i.delay!);
    final got = plan.gain!.savedKwh('wasmachine', start);
    var best = 0.0;
    for (final h in [3, 6, 9]) {
      final t = now.add(Duration(hours: h));
      if (t.add(run.appliance.programDuration).isAfter(_at(_summer, 18, 15))) {
        continue;
      }
      final k = plan.gain!.savedKwh('wasmachine', t);
      if (k > best) best = k;
    }
    expect(got, greaterThan(best - 0.06));
  });

  test('home at 18:00: the laundry is done in good sun, at most two hours '
      'before', () async {
    final s = _home(panels: 4, reach: 24);
    final plan = (await _days(s, _summer)).first.plan;
    final wash = plan.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
    expect(wash.endUtc.isAfter(_at(_summer, 18)), isFalse);
    expect(wash.endUtc.isBefore(_at(_summer, 16)), isFalse);
    // Ending right at 18:00 leaves the weakest hours to the last run.
    final last = plan.runs
        .map((r) => r.endUtc)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    expect(last.isBefore(_at(_summer, 17, 30)), isTrue);
  });

  group('without a timer', () {
    test('switching on as people leave, only what may and only when it pays',
        () async {
      final s = _home(timer: TimerKind.none, mayRun: true);
      final plan = (await _days(s, _summer)).first.plan;
      expect(plan.runs, isEmpty);
      expect(waitingForHome(s, plan, _summer), {'wasmachine', 'vaatwasser'});
      final l = leaveStarts(s, plan, _summer);
      // Never the laundry: it would lie wet until the evening.
      expect(l.map((x) => x.applianceId), ['vaatwasser']);
      expect(l.single.share, greaterThan(l.single.eveningShare + 0.2));

      final few = _home(timer: TimerKind.none, ids: {'wasmachine'});
      final w = (await _days(few, _winter)).first.plan;
      expect(w.windowStartUtc, isNotNull);
      expect(leaveStarts(few, w, _winter), isEmpty);
      expect(eveningAllTheSame(few, w, _winter), isTrue);

      s.attendedOnly = {'vaatwasser'};
      expect(leaveStarts(s, plan, _summer), isEmpty);
    });

    test('no answer or a no: no advice and no message; never the dryer',
        () async {
      final ids = {'wasmachine', 'vaatwasser', 'wasdroger'};
      for (final answer in [null, false]) {
        final s = _home(timer: TimerKind.none, ids: ids, mayRun: answer);
        final plan = (await _days(s, _summer)).first.plan;
        expect(leaveStarts(s, plan, _summer), isEmpty, reason: '$answer');
        expect(buildLeaveMessage(s, plan, _summer, _at(_summer, 7, 30)),
            isNull);
        // Asked only while open, and only where it would pay.
        expect(leaveQuestion(s, plan, _summer)?.applianceId,
            answer == null ? 'vaatwasser' : null);
        expect(homeStart(s, plan, _summer), isNotNull);
        s.openAsks = {Settings.askHome};
        expect(leaveQuestion(s, plan, _summer), isNull);
      }
      final yes = _home(timer: TimerKind.none, ids: ids, mayRun: true);
      expect(
          leaveQuestion(yes, (await _days(yes, _summer)).first.plan, _summer),
          isNull);
      for (final id in ['wasdroger', 'wasmachine']) {
        expect(awayAnswer(yes, id), isFalse);
      }
    });

    test('an own appliance: the answer from its own form', () async {
      for (final may in [true, false]) {
        final s = _home(
            timer: TimerKind.none, back: 21, ids: const {})
          ..customAppliances = [
            CustomAppliance(
                id: 'eigen_1',
                name: 'Ontvochtiger',
                watt: 1500,
                minutes: 240,
                heavyAtStart: false,
                mayRunAway: may)
          ];
        final plan = (await _days(s, _summer)).first.plan;
        expect(leaveStarts(s, plan, _summer), may ? isNotEmpty : isEmpty);
        expect(leaveQuestion(s, plan, _summer), isNull);
      }
    });

    test('the answer is stored, shared and moves along', () {
      final s = _home(timer: TimerKind.none);
      expect(s.toJson().containsKey('awayAllowed'), isFalse);
      s.setAwayAnswer('vaatwasser', true);
      final back = Settings.fromJson(s.toJson());
      expect(back.awayAnswer('vaatwasser'), isTrue);
      expect((sharedSettingsOf(s)['data'] as Map)['awayAllowed'],
          ['vaatwasser']);
      expect(settingsKeyInfo['awayAllowed']!.shared, isTrue);
      // A no also holds once it has a timer.
      back.setAwayAnswer('vaatwasser', false);
      expect(back.awayAllowed, isEmpty);
      expect(back.attendedOnly, {'vaatwasser'});
      expect(
          Settings.fromJson({
            ...s.toJson(),
            'awayAllowed': ['wasdroger', 'wasmachine', 3]
          }).awayAllowed,
          isEmpty);
    });

    test('the laundry as soon as someone is home, while there is sun',
        () async {
      final s = _home(timer: TimerKind.none);
      final plan = (await _days(s, _summer)).first.plan;
      final h = homeStart(s, plan, _summer)!;
      expect(h.applianceId, 'wasmachine');
      expect(h.startUtc, _at(_summer, 18));
      // Gone by then, or in winter: nothing to hurry for.
      final late = _home(timer: TimerKind.none, back: 21);
      expect(homeStart(late, (await _days(late, _summer)).first.plan, _summer),
          isNull);
      expect(homeStart(s, (await _days(s, _winter)).first.plan, _winter),
          isNull);
    });

    test('nobody can start it: no day to save the laundry for', () async {
      WeekOutlook out(Settings s, List<DayInputs> d) => weekOutlookOf(s, d);
      const clouds = [0.1, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0];
      final s = _home(timer: TimerKind.none);
      expect(out(s, await _days(s, _summer, clouds: clouds)).bestAfter(0),
          isNull);
      // Home on Wednesday: that day.
      s.weekHome = [18, 18, -1, 18, 18, -1, -1];
      expect(
          out(s, await _days(s, _summer, clouds: clouds)).bestAfter(0)?.index,
          2);
      // With a timer tomorrow is as good.
      final t = _home(reach: 24);
      expect(
          out(t, await _days(t, _summer, clouds: clouds)).bestAfter(0)?.index,
          1);
    });

    test('the morning message says it before leaving, not after', () async {
      final s = _home(timer: TimerKind.none, mayRun: true);
      final plan = (await _days(s, _summer)).first.plan;
      final m = buildLeaveMessage(s, plan, _summer, _at(_summer, 7, 30));
      expect(m!.body, startsWith('Vaatwasser: zet aan vlak voor je weggaat.'));
      expect(buildLeaveMessage(s, plan, _summer, _at(_summer, 10)), isNull);
    });

    Future<void> open(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      final n = placeNow();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(n.year, n.month, n.day),
                cloudFactorPerDay: List.filled(7, 1.0))),
      ));
      await _settle(t);
    }

    testWidgets(
        'Today says why, and what can be done',
        (t) => atRoofTime(7, 15, () async {
              await open(t, _home(timer: TimerKind.none, mayRun: true));
              expect(find.byKey(const ValueKey('weg_vraag')), findsNothing);
              expect(find.textContaining('zet aan vlak voor je weggaat'),
                  findsOneWidget);
              expect(find.textContaining('geen zonnig moment over'),
                  findsNothing);
              expect(find.textContaining('alleen als er iemand thuis is'),
                  findsOneWidget);
            }, date: _summer));

    for (final yes in [true, false]) {
      testWidgets(
          'Today asks once first: ${yes ? 'yes' : 'no'}',
          (t) => atRoofTime(7, 15, () async {
                final s = _home(timer: TimerKind.none);
                await open(t, s);
                expect(find.textContaining('zet aan vlak voor'), findsNothing);
                expect(find.text(S.eigenWegVraag), findsOneWidget);
                expect(find.text(S.brandveilig), findsOneWidget);
                final b =
                    find.byKey(ValueKey('weg_vraag_${yes ? 'ja' : 'nee'}'));
                await t.ensureVisible(b);
                await t.tap(b);
                await _settle(t);
                expect(find.text(S.eigenWegVraag), findsNothing);
                expect(find.textContaining('zet aan vlak voor'),
                    yes ? findsOneWidget : findsNothing);
                final kept = await t.runAsync(Settings.load);
                expect(kept!.awayAnswer('vaatwasser'), yes);
              }, date: _summer));
    }

    testWidgets(
        'not on a day with another question',
        (t) => atRoofTime(7, 15, () async {
              final s = _home(timer: TimerKind.none)
                ..openAsks = {Settings.askNotify};
              await open(t, s);
              expect(find.text(S.eigenWegVraag), findsNothing);
              expect(find.textContaining('zet aan vlak voor'), findsNothing);
            }, date: _summer));

    testWidgets('Settings: the answer can be changed, only without a timer',
        (t) async {
      t.view.physicalSize = const Size(1080, 5000);
      addTearDown(t.view.reset);
      Future<void> show(Settings s) => t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: StatefulBuilder(
                      builder: (context, set) => ApplianceTimerFields(
                          s: s,
                          set: (c) async => set(c),
                          foldDetails: true,
                          onAttended: (_, _) {},
                          onAway: (id, yes) =>
                              set(() => s.setAwayAnswer(id, yes))))))));
      final q = find.byKey(const ValueKey('weg_vraag_vaatwasser'));
      final s = _home(
          timer: TimerKind.none,
          ids: {'wasmachine', 'vaatwasser', 'wasdroger'},
          mayRun: true);
      await show(s);
      expect(find.text(S.eigenWegVraag), findsOneWidget);
      await t.tap(find.descendant(of: q, matching: find.text(S.nee)));
      await t.pumpAndSettle();
      expect(s.awayAnswer('vaatwasser'), isFalse);
      await t.tap(find.descendant(of: q, matching: find.text(S.ja)),
          warnIfMissed: false);
      await t.pumpAndSettle();
      expect(s.awayAnswer('vaatwasser'), isTrue);
      await show(_home());
      await t.pumpAndSettle();
      expect(q, findsNothing);
    });

    testWidgets('the question fits in every language, with large letters',
        (t) async {
      addTearDown(() => useLanguage(AppLanguage.nl));
      t.view.physicalSize = const Size(360, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        await t.pumpWidget(MaterialApp(
            home: MediaQuery(
                data: const MediaQueryData(
                    size: Size(360, 3000), textScaler: TextScaler.linear(2)),
                child: Scaffold(
                    body: AwayQuestion(
                        applianceId: 'vaatwasser', onAnswer: (_) {})))));
        expect(t.takeException(), isNull, reason: '$l');
        expect(find.text(S.eigenWegVraag), findsOneWidget);
      }
    });

    testWidgets(
        'in winter: the evening hour makes no difference',
        (t) => atRoofTime(7, 15, () async {
              await open(t, _home(
                  timer: TimerKind.none, ids: {'wasmachine'}));
              expect(find.textContaining(S.avondMaaktNietUit), findsOneWidget);
              expect(find.textContaining('zet aan vlak voor'), findsNothing);
            }, date: _winter));
  });

  group('"is anyone home by day?" in the first week', () {
    Settings asking(Set<String> asks) => _home()
      ..someoneHome = true
      ..openAsks = {...asks, Settings.askHome};
    TodayAsk? on(Settings s, int day, {bool country = false}) => nextAsk(s,
        timeMatters: true,
        firstWeek: day < 7,
        useDay: day,
        countryReady: country,
        today: '2027-07-${'${5 + day}'.padLeft(2, '0')}');
    tearDown(() => askedDays = const {});

    test('from the third day', () {
      final s = asking({});
      expect([for (var d = 0; d < 4; d++) on(s, d)],
          [null, null, TodayAsk.home, TodayAsk.home]);
    });

    test('behind the battery, the messages and the country question', () {
      final s = asking({Settings.askBattery, Settings.askNotify});
      expect(on(s, 2), TodayAsk.battery);
      s.openAsks.remove(Settings.askBattery);
      expect(on(s, 2), TodayAsk.notify);
      // Left alone the day before: not in the way for ever.
      askedDays = {'notify': '2027-07-06'};
      expect(on(s, 2), TodayAsk.home);
      askedDays = const {};
      s.openAsks.remove(Settings.askNotify);
      withClock(Clock.fixed(DateTime.utc(2026, 12, 20, 12)), () {
        // Madrid: its tariff question comes from day 3 of use.
        final es = Settings(
            country: Country.world,
            placeName: 'Madrid',
            lat: 40.4,
            lon: -3.7,
            placeCc: 'ES',
            timersConfirmed: true)
          ..openAsks = {Settings.askHome};
        final id = countryQuestionDue(es, useDay: 3)!.meta.id;
        expect(on(es, 2, country: true), TodayAsk.home);
        expect(on(es, 3, country: true), TodayAsk.country);
        // All that day, then home the next.
        askedDays = {'country:$id': '2027-07-08'};
        expect(on(es, 3, country: true), TodayAsk.country);
        expect(on(es, 4, country: true), TodayAsk.home);
      });
    });
  });

  testWidgets('leaving before the message: another time in one tap',
      (t) async {
    final s = _home()..morningNotification = true;
    s.notifyWhen = NotifyWhen.morning;
    expect(leaveTimeMatters(s), isTrue);
    expect(leaveTimeMatters(_home()..morningNotification = false), isFalse);
    expect(leaveTimeMatters(_home()..someoneHome = true), isFalse);
    t.view.physicalSize = const Size(1080, 5000);
    addTearDown(t.view.reset);
    var saved = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: LeaveTimeHint(settings: s, onChanged: () => saved++))));
    expect(find.text(S.eerderWegHint), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('eerder_weg_tijd')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('vertrektijd_6_30')));
    await t.pumpAndSettle();
    expect((s.notifyHour, s.notifyMinute, saved), (6, 30, 1));
  });
}
