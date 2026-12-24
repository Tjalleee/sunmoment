// Review 4 (r4-a2): the winter start (nr. 4), the card when the morning
// message stayed away (nr. 6), the evening choice on the notification
// card (nr. 9), fewer evergreen cards (nr. 18) and calmer ask cards with a
// list of times (nr. 25).
import 'helpers_settings.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(
        placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

/// The trial started [daysAgo] days before 3 November, 09:00.
Map<String, Object> _trial(int daysAgo) => {
      'access_trial_start_utc': placeToUtc(
              DateTime(_nov3.year, _nov3.month, _nov3.day - daysAgo, 9))
          .toIso8601String(),
    };

Settings _utrecht({Set<String>? asks, bool home = true}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    timerMaxAheadHours: 24,
    timersConfirmed: true,
    someoneHome: home,
    morningNotification: false,
    openAsks: asks);

Future<void> _today(WidgetTester t, Settings s,
    {List<double> clouds = const [1.0, 1.0, 1.0]}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

DayOutlook _day(int i, DayVerdict v, double kwh, {double? wash}) =>
    DayOutlook(
        day: DateTime(_nov3.year, _nov3.month, _nov3.day + i),
        index: i,
        hasForecast: true,
        verdict: v,
        blockKwh: kwh,
        washKwh: wash,
        fromUtc: v == DayVerdict.weinigZon
            ? null
            : DateTime.utc(_nov3.year, _nov3.month, _nov3.day + i, 10),
        toUtc: v == DayVerdict.weinigZon
            ? null
            : DateTime.utc(_nov3.year, _nov3.month, _nov3.day + i, 13));

void main() {
  // Kernflow round A (§7.1): off Today for 1.0 behind a switch; these
  // tests render it through the switch's test variant.
  setUp(() {
    yesterdayOnTodayEnabled = true;
  });
  tearDown(() {
    yesterdayOnTodayEnabled = false;
    debugBoxTurn = null;
  });
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    _prefs();
  });

  group('pure rules', () {
    test('missed mornings: days without a run and a held-back message', () {
      final now = DateTime(2026, 11, 8, 10);
      String d(int i) => isoDay(DateTime(2026, 11, 8 + i));
      // A record four days ago, then nothing: the app did not run.
      final records = <String, MorningRecord>{
        d(-4): (why: MorningWhy.planned, at: DateTime(2026, 11, 4, 7, 30)),
      };
      expect(missedMorningDays(records, now), 3);
      // Every day planned and sent: nothing missed.
      final fine = {
        for (var i = -4; i <= 0; i++)
          d(i): (
            why: MorningWhy.planned,
            at: DateTime(2026, 11, 8 + i, 7, 30)
          ),
      };
      expect(missedMorningDays(fine, now), 0);
      // Today's message still held by Android long after its time.
      expect(missedMorningDays(fine, now, pendingDay: d(0)), 1);
      // A grey day without a message is not "missed".
      final grey = {
        ...fine,
        d(-1): (why: MorningWhy.noGoodMoment, at: null),
      };
      expect(missedMorningDays(grey, now), 0);
    });

    test('yesterday question: weekly, or after a run', () {
      expect(
          yesterdayAskDue(
              lastShown: null, today: '2026-11-08', ranYesterday: false),
          isTrue);
      expect(
          yesterdayAskDue(
              lastShown: '2026-11-08',
              today: '2026-11-08',
              ranYesterday: false),
          isTrue);
      expect(
          yesterdayAskDue(
              lastShown: '2026-11-05',
              today: '2026-11-08',
              ranYesterday: false),
          isFalse);
      expect(
          yesterdayAskDue(
              lastShown: '2026-11-05',
              today: '2026-11-08',
              ranYesterday: true),
          isTrue);
      expect(
          yesterdayAskDue(
              lastShown: '2026-11-01',
              today: '2026-11-08',
              ranYesterday: false),
          isTrue);
    });

    test('morning times as a list, the current one kept', () {
      final list = morningTimeChoices(const TimeOfDay(hour: 7, minute: 30));
      // Review 6, §5.9 (R3-A): 05:00 to 11:00 (was 06:30 to 09:00).
      expect(list.first, const TimeOfDay(hour: 5, minute: 0));
      expect(list.last, const TimeOfDay(hour: 11, minute: 0));
      expect(list, hasLength(25));
      final odd = morningTimeChoices(const TimeOfDay(hour: 4, minute: 50));
      expect(odd, hasLength(26));
      expect(odd.first, const TimeOfDay(hour: 4, minute: 50));
    });

    test('next day with enough sun: only when no day is named already', () {
      final now = placeToUtc(DateTime(2026, 11, 3, 9));
      // Grey today; Thursday mixed but not worth waiting for (the wash
      // gains too little): u2plan (grey-day low) the line no longer names
      // it either ([kWaitMinKwh], as the widget and the messages).
      final week = WeekOutlook(floorKwh: 1, days: [
        _day(0, DayVerdict.weinigZon, 0.4, wash: 0.5),
        _day(1, DayVerdict.weinigZon, 0.4, wash: 0.5),
        _day(2, DayVerdict.wisselend, 2, wash: 0.6),
        _day(3, DayVerdict.weinigZon, 0.4, wash: 0.5),
      ]);
      expect(week.lowSunAdvice(0, now).kind, isNot(LowSun.waitFor));
      expect(nextSunDay(week, 0, now), isNull);
      // A gain of 0.2 kWh or more is worth naming.
      final enough = WeekOutlook(floorKwh: 1, days: [
        _day(0, DayVerdict.weinigZon, 0.4, wash: 0.5),
        _day(1, DayVerdict.weinigZon, 0.4, wash: 0.5),
        _day(2, DayVerdict.wisselend, 2, wash: 0.75),
      ]);
      expect(enough.lowSunAdvice(0, now).kind, LowSun.waitFor);
      // Worth waiting for: the advice says the day already.
      final wait = WeekOutlook(floorKwh: 1, days: [
        _day(0, DayVerdict.weinigZon, 0.4, wash: 0.2),
        _day(1, DayVerdict.weinigZon, 0.4, wash: 0.2),
        _day(2, DayVerdict.zonnig, 5, wash: 1.5),
      ]);
      expect(wait.lowSunAdvice(0, now).kind, LowSun.waitFor);
      expect(nextSunDay(wait, 0, now), isNull);
      // All grey: nothing to say.
      final grey = WeekOutlook(floorKwh: 1, days: [
        for (var i = 0; i < 5; i++) _day(i, DayVerdict.weinigZon, 0.3),
      ]);
      expect(nextSunDay(grey, 0, now), isNull);
    });

    test('the new strings exist in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final text in [
          s.meldingWinterSub,
          s.meldingAvondSub,
          s.meldingGemist(2),
          s.meldingGemist(3),
          s.balkUitlegKnop,
        ]) {
          expect(text.trim(), isNotEmpty, reason: l.name);
        }
        expect(s.meldingGemist(3), anyOf(contains('3'), contains('٣')),
            reason: l.name);
      }
    });
  });

  group('Today', () {
    // FLAGS agent: the Sunday message is promised only where it can come:
    // its switch on (off in 1.0) and chosen in Settings.
    testWidgets('grey winter day, Sunday message off (1.0): no promise',
        (t) => _at(9, 0, () async {
      // LAUNCH-FLAGS: kWeekMessage is on at the launch; this is the state
      // with the switch off.
      weekMessageEnabled = false;
      addTearDown(() => weekMessageEnabled = kWeekMessage);
      final s = _utrecht(asks: {Settings.askNotify})..weekMessage = true;
      await _today(t, s, clouds: const [0.1, 0.1, 0.1]);
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
      expect(find.text(S.meldingWinterSub), findsNothing);
      expect(find.text(S.meldingSub), findsOneWidget);
    }));

    testWidgets('grey winter day: the notification card with the Sunday',
        (t) => _at(9, 0, () async {
      weekMessageEnabled = true;
      addTearDown(() => weekMessageEnabled = kWeekMessage);
      final s = _utrecht(asks: {Settings.askNotify})..weekMessage = true;
      await _today(t, s, clouds: const [0.1, 0.1, 0.1]);
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
      expect(find.text(S.meldingWinterSub), findsOneWidget);
      // The cross has words now; review 6, §2.2: words that say what
      // happens.
      expect(find.text(S.geenMeldingen), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
      await _settle(t);
      expect(s.morningNotification, isTrue);
      expect(s.eveningNotification, isFalse);
      expect(s.openAsks, isEmpty);
      expect(t.takeException(), isNull);
    }));

    testWidgets('grey day: the other questions wait', (t) => _at(9, 0, () async {
      final s = _utrecht(asks: {Settings.askAppliances, Settings.askNotify});
      await _today(t, s, clouds: const [0.1, 0.1, 0.1]);
      expect(find.byKey(const ValueKey('vraag_apparaten')), findsNothing);
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
    }));

    // Review 7, fix 12: one button "Ja, meld het me"; it takes the
    // default of kernflow B4 (with the [SIM]); the other moments are in
    // Settings → Meldingen.
    testWidgets('nobody home, a timer of 24 hours: the evening before',
        (t) => _at(9, 0, () async {
      final s = _utrecht(asks: {Settings.askNotify}, home: false);
      await _today(t, s);
      expect(find.byKey(const ValueKey('melding_evening')), findsNothing);
      expect(find.text(S.meldingAvondSub), findsOneWidget);
      expect(find.text(S.jaMeldHetMe), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
      await _settle(t);
      expect(s.morningNotification, isFalse);
      expect(s.eveningNotification, isTrue);
    }));

    testWidgets('nobody home, a timer of 12 hours: the morning',
        (t) => _at(9, 0, () async {
      final s = _utrecht(asks: {Settings.askNotify}, home: false)
        ..timerMaxAheadHours = 12;
      await _today(t, s);
      await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
      await _settle(t);
      expect(s.morningNotification, isTrue);
      expect(s.eveningNotification, isFalse);
    }));

    testWidgets('only a dryer without a timer, someone home: the moment '
        'itself; after the tap a test message is offered',
        (t) => _at(9, 0, () async {
      final s = _utrecht(asks: {Settings.askNotify})
        ..applianceIds = {'wasdroger'}
        ..dryerTimerKind = TimerKind.none;
      await _today(t, s);
      expect(find.byKey(const ValueKey('melding_startsein')), findsNothing);
      await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
      await _settle(t);
      expect(s.notifyWhen, NotifyWhen.moment);
      expect(s.startNudge, isTrue);
      expect(find.byKey(const ValueKey('melding_aan_proef')), findsOneWidget);
      expect(find.text(S.testMeldingKnop), findsOneWidget);
      expect(t.takeException(), isNull);
    }));

    testWidgets('one button: no choice of moments, no time on the card',
        (t) => _at(9, 0, () async {
      final s = _utrecht(asks: {Settings.askNotify})
        ..applianceIds = {'wasmachine', 'wasdroger'};
      await _today(t, s);
      for (final k in [
        'melding_morning',
        'melding_evening',
        'melding_both',
        'melding_tijd_ochtend',
        'melding_tijd_avond',
        'melding_startsein'
      ]) {
        expect(find.byKey(ValueKey(k)), findsNothing, reason: k);
      }
      await t.tap(find.byKey(const ValueKey('melding_aanzetten')));
      await _settle(t);
      expect(s.morningNotification, isTrue);
      expect(s.eveningNotification, isFalse);
      expect(s.startNudge, isNull);
    }));

    testWidgets('first week: "iemand thuis" waits, the notifications not',
        (t) => _at(9, 0, () async {
      _prefs(_trial(2));
      final s = _utrecht(asks: {Settings.askHome, Settings.askNotify});
      await _today(t, s);
      expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
      expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
    }));

    testWidgets('after the first week: "iemand thuis" is asked', (t) => _at(9, 0, () async {
      _prefs(_trial(10));
      final s = _utrecht(asks: {Settings.askHome, Settings.askNotify});
      await _today(t, s);
      expect(find.byKey(const ValueKey('vraag_thuis')), findsOneWidget);
    }));

    testWidgets('the bar legend folds behind (i) after the first week',
        (t) => _at(9, 0, () async {
      _prefs(_trial(2));
      await _today(t, _utrecht());
      expect(find.byKey(const ValueKey('zon_balk_uitleg')), findsOneWidget);
      expect(find.byKey(const ValueKey('zon_balk_info')), findsNothing);

      _prefs(_trial(10));
      await _today(t, _utrecht());
      expect(find.byKey(const ValueKey('zon_balk_uitleg')), findsNothing);
      expect(find.text(S.weekOnzeker), findsNothing);
      await t.tap(find.byKey(const ValueKey('zon_balk_info')));
      await t.pumpAndSettle();
      expect(find.text(S.zonBalkUitleg), findsOneWidget);
      expect(find.text(S.weekOnzeker), findsOneWidget);
    }));

    testWidgets('missed mornings: one card, to the help, closable',
        (t) => _at(9, 0, () async {
      String d(int i) => isoDay(DateTime(_nov3.year, _nov3.month, _nov3.day + i));
      _prefs({
        'morning_why_v1': ['${d(-4)}|planned|'],
      });
      final s = _utrecht()..morningNotification = true;
      await _today(t, s);
      expect(find.byKey(const ValueKey('melding_gemist')), findsOneWidget);
      expect(find.text(S.meldingGemist(3)), findsOneWidget);
      // One notice at a time: not the winter card as well.
      expect(find.byKey(const ValueKey('winterkaart')), findsNothing);
      await t.ensureVisible(
          find.byKey(const ValueKey('melding_gemist_later')));
      await t.tap(find.byKey(const ValueKey('melding_gemist_later')));
      await _settle(t);
      expect(find.byKey(const ValueKey('melding_gemist')), findsNothing);
      // Closed: not again the next time Today opens.
      await _today(t, s);
      expect(find.byKey(const ValueKey('melding_gemist')), findsNothing);
    }));

    testWidgets('missed mornings: no card with the morning message off',
        (t) => _at(9, 0, () async {
      String d(int i) => isoDay(DateTime(_nov3.year, _nov3.month, _nov3.day + i));
      _prefs({
        'morning_why_v1': ['${d(-4)}|planned|'],
      });
      await _today(t, _utrecht());
      expect(find.byKey(const ValueKey('melding_gemist')), findsNothing);
    }));

    testWidgets('yesterday question: not again within the week', (t) => _at(9, 0, () async {
      // Kernflow A4: one card a day in the one box; here it is this
      // card's turn.
      debugBoxTurn = BoxCard.yesterday;
      String d(int i) => isoDay(DateTime(_nov3.year, _nov3.month, _nov3.day + i));
      _prefs({'yesterday_ask_shown_v1': d(-3)});
      await _today(t, _utrecht());
      expect(find.text(S.opbrengstLink), findsNothing);
      expect(find.text(S.kloptGisteren), findsNothing);
      _prefs({'yesterday_ask_shown_v1': d(-8)});
      await _today(t, _utrecht());
      expect(
          find.text(S.opbrengstLink).evaluate().length +
              find.text(S.kloptGisteren).evaluate().length,
          1);
    }));
  });

  group('Settings', () {
    testWidgets('the morning time from a list, not a dial', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht()..morningNotification = true;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.tijdOchtendmelding));
      await t.tap(find.text(S.tijdOchtendmelding));
      await t.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('ochtendtijd_8_15')));
      await t.pumpAndSettle();
      expect(s.notifyHour, 8);
      expect(s.notifyMinute, 15);
    });
  });
}
