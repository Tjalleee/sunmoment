// Kernflow round B, the rest (KC, 14 November 2026;
// internal notes §8): when the one message comes (B4),
// the evening message in the B1 form, quiet by itself and the steady sun
// (B5), the start's "Iets anders?" (B3), a grey day with cheap hours (B6).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/quiet_card.dart';

import 'helpers_clock.dart';

void _freshPrefs([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(values);
}

Settings _utrecht({Set<String> appliances = const {'wasmachine'}}) =>
    Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..applianceIds = {...appliances};

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

/// A week of [n] days from 15 June 2027, each sunny from [from] to [to]
/// (hours of the town's day) unless [grey] holds its index.
WeekOutlook _week(int n,
    {int from = 10, int to = 18, Set<int> grey = const {}, int shiftAt = -1}) {
  final first = DateTime(2027, 6, 15);
  return WeekOutlook(floorKwh: 1, days: [
    for (var i = 0; i < n; i++)
      DayOutlook(
        day: DateTime(first.year, first.month, first.day + i),
        index: i,
        hasForecast: true,
        verdict: grey.contains(i) ? DayVerdict.weinigZon : DayVerdict.zonnig,
        blockKwh: 10,
        fromUtc: placeToUtc(DateTime(first.year, first.month, first.day + i,
            i >= shiftAt && shiftAt >= 0 ? from + 3 : from)),
        toUtc: placeToUtc(
            DateTime(first.year, first.month, first.day + i, to)),
      ),
  ]);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });

  group('B4: "Wanneer wil je het horen?"', () {
    test('from the stored switches of before (§7.2), and back', () {
      Settings read(Map<String, Object> j) => Settings.fromJson({
            ..._utrecht().toJson(),
            ...j,
          });
      expect(read({'morningNotification': true, 'eveningNotification': false})
          .notifyWhen, NotifyWhen.morning);
      expect(read({'morningNotification': false, 'eveningNotification': true})
          .notifyWhen, NotifyWhen.evening);
      expect(read({'morningNotification': true, 'eveningNotification': true})
          .notifyWhen, NotifyWhen.both);
      // The start-moment switch of before stays on, beside the morning.
      final nudge = read({
        'morningNotification': true,
        'eveningNotification': false,
        'startNudge': true
      });
      expect(nudge.notifyWhen, NotifyWhen.morning);
      expect(nudge.startNudge, isTrue);
      // The new key, only for "Op het moment zelf".
      final s = _utrecht()..notifyWhen = NotifyWhen.moment;
      expect(s.toJson()['notifyWhen'], 'moment');
      expect(s.startNudge, isTrue);
      final back = Settings.fromJson(s.toJson());
      expect(back.notifyWhen, NotifyWhen.moment);
      back.notifyWhen = NotifyWhen.evening;
      expect(back.toJson().containsKey('notifyWhen'), isFalse);
      expect((back.morningNotification, back.eveningNotification),
          (false, true));
    });

    test('the default follows the [SIM]: the evening only with a timer of '
        '20 hours or more; the moment itself without timers', () {
      final s = _utrecht();
      expect(s.defaultNotifyWhen, NotifyWhen.morning);
      s.someoneHome = false;
      // The usual 12-hour timer never reaches the next day's sun from 21:00.
      expect(s.timerMaxAheadHours, 12);
      expect(s.defaultNotifyWhen, NotifyWhen.morning);
      s.timerMaxAheadHours = 19;
      expect(s.defaultNotifyWhen, NotifyWhen.morning);
      s.timerMaxAheadHours = kEveningDefaultMinTimerHours;
      expect(s.defaultNotifyWhen, NotifyWhen.evening);
      final dryer = _utrecht(appliances: {'wasdroger'})
        ..dryerTimerKind = TimerKind.none;
      expect(dryer.toAppliances().single.timerKind, TimerKind.none);
      expect(dryer.defaultNotifyWhen, NotifyWhen.moment);
      dryer.someoneHome = false;
      expect(dryer.defaultNotifyWhen, NotifyWhen.morning);
    });
  });

  group('B1: the evening message in the form of the one sentence', () {
    test('the act is the title, without a full stop; the rest follows', () {
      expect(
          eveningHeadTail(
              'Wasmachine: zet vanavond de timer op \u0001. Dan is hij '
              'morgen rond \u0002 klaar.',
              split: true),
          (
            'Wasmachine: zet vanavond de timer op \u0001',
            'Dan is hij morgen rond \u0002 klaar.'
          ));
      expect(
          eveningHeadTail('洗濯機：今夜、タイマーを\u0001に設定してください。明日\u0002頃に終了します。',
              split: true),
          ('洗濯機：今夜、タイマーを\u0001に設定してください', '明日\u0002頃に終了します。'));
      expect(eveningHeadTail('Wasmachine: zet hem morgen om 11:00 aan.',
          split: false), ('Wasmachine: zet hem morgen om 11:00 aan', ''));
    });

    test('every language: the head names the appliance, the hours sit in '
        'the head (also "14 val." in Lithuanian)', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final full = S.avondKlaarOver(S.wasmachine, S.uren(
            const Duration(hours: 14)), '10:50');
        final (h, t) = eveningHeadTail(
            S.avondKlaarOver(S.wasmachine, '\u0001', '\u0002'),
            split: true);
        final head = h.replaceAll('\u0001', S.uren(const Duration(hours: 14)));
        final tail = t.replaceAll('\u0002', '10:50');
        expect(head, startsWith(S.wasmachine), reason: l.name);
        expect(head, contains(S.uren(const Duration(hours: 14))),
            reason: l.name);
        expect(tail, contains('10:50'), reason: l.name);
        expect(full, contains(head), reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('B5: quiet by itself after five messages without a tap', () {
    test('counts the messages after the last opening, up to now', () {
      final opened = DateTime(2027, 6, 10, 8);
      final at = [
        for (var d = 9; d <= 16; d++) ('2027-06-${d.toString().padLeft(2, '0')}|'
            '2027-06-${d.toString().padLeft(2, '0')}T07:30:00.000'),
      ];
      expect(untappedCount(at, null, DateTime(2027, 6, 16, 9)), 0);
      // 11, 12, 13, 14, 15 and 16 June came after the opening on the 10th.
      expect(untappedCount(at, opened, DateTime(2027, 6, 14, 9)), 4);
      expect(untappedCount(at, opened, DateTime(2027, 6, 15, 9)),
          kAutoQuietAfter);
    });

    test('opening the app ends it; Today asks once why it was quiet',
        () async {
      await NudgeLog.opened(DateTime(2027, 6, 10, 8));
      for (var d = 11; d <= 15; d++) {
        await NudgeLog.plannedAt(
            DateTime(2027, 6, d), DateTime(2027, 6, d, 7, 30));
      }
      expect(await NudgeLog.autoQuiet(DateTime(2027, 6, 15, 7)), isFalse);
      expect(await NudgeLog.autoQuiet(DateTime(2027, 6, 15, 9)), isTrue);
      expect(await WasQuietCard.due(), isTrue);
      // No trial day while it is quiet (Android, §7.3).
      expect(await NudgeLog.silentDay(DateTime(2027, 6, 15)), isTrue);
      await NudgeLog.opened(DateTime(2027, 6, 15, 10));
      expect(await NudgeLog.autoQuiet(DateTime(2027, 6, 15, 11)), isFalse);
      // The card waits for its answer.
      expect(await WasQuietCard.due(), isTrue);
    });

    testWidgets('"Ja, ik ben terug" keeps the messages; "Liever geen '
        'meldingen" turns them off', (t) async {
      _freshPrefs({NudgeLog.autoQuietKey: true});
      final s = _utrecht();
      var changed = 0;
      await t.pumpWidget(
          _app(WasQuietCard(settings: s, onChanged: () => changed++)));
      expect(find.text(S.stilVraag), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('was_stil_terug')));
      await t.pumpAndSettle();
      expect(changed, 1);
      expect(s.morningNotification, isTrue);
      expect(await WasQuietCard.due(), isFalse);

      _freshPrefs({NudgeLog.autoQuietKey: true});
      await t.tap(find.byKey(const ValueKey('was_stil_geen')));
      await t.pumpAndSettle();
      expect(s.morningNotification, isFalse);
      expect(s.eveningNotification, isFalse);
      expect(await WasQuietCard.due(), isFalse);
    });
  });

  group('B5: the steady sun ("vaste zon")', () {
    setUp(() => debugSteadySunOff = false);
    tearDown(() => debugSteadySunOff = true);

    test('five sunny days with the same window make a streak', () {
      expect(steadyWindow(_week(6), 0), '600|1080');
      expect(steadyWindow(_week(6), 1), '600|1080');
      // Not five days left in the forecast.
      expect(steadyWindow(_week(6), 2), isNull);
      // A grey day in it, or a window that moves three hours: no streak.
      expect(steadyWindow(_week(6, grey: {3}), 0), isNull);
      expect(steadyWindow(_week(6, shiftAt: 2), 0), isNull);
    });

    test('after its one message the streak is quiet until the window '
        'changes, at most a week', () {
      final week = _week(6);
      const stored = '2027-06-14|600|1080';
      expect(steadyQuiet(week, 0, stored: stored, today: '2027-06-15'),
          isTrue);
      // The day of the message itself still has it.
      expect(steadyQuiet(week, 0, stored: stored, today: '2027-06-14'),
          isFalse);
      // A week later the safety net speaks again.
      expect(steadyQuiet(week, 0, stored: stored, today: '2027-06-22'),
          isFalse);
      // Another window: something to say.
      expect(steadyQuiet(_week(6, shiftAt: 0), 0, stored: stored,
          today: '2027-06-15'), isFalse);
      expect(steadyQuiet(_week(6, grey: {0}), 0, stored: stored,
          today: '2027-06-15'), isFalse);
      expect(steadyQuiet(week, 0, stored: null, today: '2027-06-15'),
          isFalse);
    });

    test('off in the tests whose weather is the same every day', () {
      debugSteadySunOff = true;
      expect(
          steadyQuiet(_week(6),
              0, stored: '2027-06-14|600|1080', today: '2027-06-15'),
          isFalse);
    });

    test('a quiet steady day does not count for the trial', () async {
      expect(await NudgeLog.silentDay(DateTime(2027, 6, 16)), isFalse);
      await NudgeLog.markSteadyQuiet(DateTime(2027, 6, 16));
      expect(await NudgeLog.silentDay(DateTime(2027, 6, 16)), isTrue);
      expect(await NudgeLog.silentDay(DateTime(2027, 6, 17)), isFalse);
    });
  });

  group('B3: the first question', () {
    testWidgets('[Ja] [Nee], "Ook een balkonset telt.", off-grid behind '
        '"Iets anders?"', (t) async {
      var answer = PanelAnswer.yes;
      await t.pumpWidget(_app(StatefulBuilder(
          builder: (context, set) => PanelsQuestion(
              value: answer,
              large: true,
              onChanged: (a) => set(() => answer = a)))));
      expect(find.byKey(const ValueKey('panelen_ja')), findsOneWidget);
      expect(find.byKey(const ValueKey('panelen_nee')), findsOneWidget);
      expect(find.text(S.balkonsetTelt), findsOneWidget);
      expect(find.byKey(const ValueKey('panelen_offgrid')), findsNothing);
      await t.tap(find.byKey(const ValueKey('iets_anders')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      expect(answer, PanelAnswer.offGrid);
      expect(find.byKey(const ValueKey('iets_anders')), findsNothing);
    });

    testWidgets('Settings keeps the three answers in view', (t) async {
      await t.pumpWidget(_app(PanelsQuestion(
          value: PanelAnswer.yes, onChanged: (_) {})));
      expect(find.byKey(const ValueKey('panelen_offgrid')), findsOneWidget);
      expect(find.byKey(const ValueKey('iets_anders')), findsNothing);
      expect(find.text(S.balkonsetTelt), findsNothing);
    });
  });

  group('B6: a grey day with known cheap hours', () {
    test('"Weinig zon vandaag. Goedkoop: …", never "wacht"', () {
      withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 3, 9))), () {
        final s = _utrecht()
          ..contract =
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
        expect(s.tariffSchedule, isNotNull);
        final line = greyCheapLine(s, 0)!;
        expect(line, startsWith('Weinig zon vandaag. Goedkoop: '));
        expect(line, contains('23:00'));
        expect(greyCheapLine(s, 1), startsWith('Weinig zon morgen.'));
        // One price all day, or no contract: the usual grey advice.
        expect(greyCheapLine(_utrecht(), 0), isNull);
        expect(
            greyCheapLine(
                _utrecht()
                  ..contract = const Contract(kind: ContractKind.single),
                0),
            isNull);
      });
    });
  });

  group('B11: after the trial', () {
    Future<void> pumpToday(WidgetTester t, double cloud,
        {Contract? contract}) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final now = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'})
            ..contract = contract,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: [cloud, cloud]),
        ),
      ));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('a grey day: no big buy card, one calm line with the way '
        'to it', (t) => atRoofTime(8, 0, () async {
      await Access.startTrialIfNeeded(
          nowUtc: clock.now().toUtc().subtract(const Duration(days: 30)));
      await pumpToday(t, 0.05);
      expect(find.byType(PaywallCard), findsNothing);
      expect(find.byKey(const ValueKey('proef_voorbij_grijs')), findsOneWidget);
      expect(find.text(S.proefVoorbijGrijs), findsOneWidget);
    }));

    // Fixer 2: with cheap hours still to come today the paid head names
    // them, so the line never says nothing is missed. On a weekday: on
    // a Saturday or Sunday nl_dubbel is cheap all day, the time of day
    // saves nothing, and "mis je niets" is right (it failed on weekends).
    testWidgets('a grey day with cheap hours: no "mis je niets"',
        (t) => atRoofTime(8, 0, date: DateTime(2027, 3, 10), () async {
      await Access.startTrialIfNeeded(
          nowUtc: clock.now().toUtc().subtract(const Duration(days: 30)));
      await pumpToday(t, 0.05,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      expect(find.byKey(const ValueKey('proef_voorbij_grijs')), findsOneWidget);
      expect(find.text(S.proefVoorbijGrijs), findsNothing);
      expect(find.text(S.proefVoorbijTitel), findsOneWidget);
    }));

    testWidgets('a sunny day: the buy card, as before',
        (t) => atRoofTime(8, 0, () async {
      await Access.startTrialIfNeeded(
          nowUtc: clock.now().toUtc().subtract(const Duration(days: 30)));
      await pumpToday(t, 1.0);
      expect(find.byType(PaywallCard), findsOneWidget);
      expect(find.byKey(const ValueKey('proef_voorbij_grijs')), findsNothing);
    }));
  });
}
