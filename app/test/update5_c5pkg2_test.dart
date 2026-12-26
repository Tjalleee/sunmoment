// c5pkg2 (concurrentie build round, 21 November 2026): design p2 parts A
// and B. A: "Heb je een elektrische auto of een boiler?" on Today
// (flag kBigUsersAsk), from day 8, after the timer question, one ask card
// a day, not on a grey day, only while nothing is set. B: the car's line
// in the morning message (flag kMorningCarLine), from the same sum as
// Today's car card.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update5_c5pkg2_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart'
    show morningCarLine;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show settingsPath;

import 'nep_meldingen.dart';

/// A home with panels as the short start leaves it: every question open,
/// the timers not answered yet.
Settings _fresh() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..timersConfirmed = false
  ..openAsks = {
    Settings.askAppliances,
    Settings.askHome,
    Settings.askNotify,
    Settings.askBattery,
    Settings.askBigUsers,
  };

/// What the timer card's "Opslaan" leaves (timer_question_card.dart).
Settings _timersAnswered(Settings s) => s
  ..timersConfirmed = true
  ..openAsks.remove(Settings.askAppliances);

Settings _msgSettings() => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': false,
      'nudgeRhythm': 'every',
    })
      ..notifyHour = 7
      ..notifyMinute = 30;

Future<List<WeatherStep>> _forecast(Settings s, DateTime day) =>
    FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: List.filled(10, 1.0))
        .forecast(latitude: s.lat, longitude: s.lon, days: 10);

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
    bigUsersAskEnabled = true;
    morningCarLineEnabled = true;
    timersAnsweredDay = null;
  });
  tearDown(() {
    bigUsersAskEnabled = kBigUsersAsk;
    morningCarLineEnabled = kMorningCarLine;
    timersAnsweredDay = null;
  });

  test('both flags are on (coordinator choice of 21 November)', () {
    expect(kBigUsersAsk, isTrue);
    expect(kMorningCarLine, isTrue);
  });

  group('A: the route on Today', () {
    test('after the timer question, from day 8: the car and the boilers',
        () {
      final s = _fresh();
      expect(nextAsk(s, timeMatters: true), TodayAsk.timers);
      _timersAnswered(s);
      // a25fix5 (today-2): an open battery question comes first, also
      // after the first week.
      expect(nextAsk(s, timeMatters: true), TodayAsk.battery);
      s.openAsks.remove(Settings.askBattery);
      // Before this package no card asked the car once the timer card had
      // taken the appliances: the car stayed in Settings only.
      expect(nextAsk(s, timeMatters: true), TodayAsk.bigUsers);
      // Not in the first week.
      expect(nextAsk(s, timeMatters: true, firstWeek: true),
          isNot(TodayAsk.bigUsers));
    });

    test('flag off: the queue as before', () {
      final s = _timersAnswered(_fresh())
        ..openAsks.remove(Settings.askBattery);
      bigUsersAskEnabled = false;
      expect(nextAsk(s, timeMatters: true), TodayAsk.home);
      expect(bigUsersAskDue(s), isFalse);
    });

    test('not on a grey day', () {
      final s = _timersAnswered(_fresh());
      expect(nextAsk(s, timeMatters: true, greyDay: true),
          isNot(TodayAsk.bigUsers));
    });

    test('not while the timer question is open', () {
      final s = _fresh()..openAsks.remove(Settings.askAppliances);
      expect(timerUnknown(s), isTrue);
      expect(bigUsersAskDue(s), isFalse);
    });

    test('only while nothing is set, on the grid', () {
      Settings open() => _timersAnswered(_fresh());
      expect(bigUsersAskDue(open()), isTrue);
      expect(bigUsersAskDue(open()..evPhases = 1), isFalse);
      expect(bigUsersAskDue(open()..evSelf = true), isFalse);
      expect(bigUsersAskDue(open()..boiler = BoilerKind.electric), isFalse);
      expect(bigUsersAskDue(open()..boiler = BoilerKind.heatPump), isFalse);
      expect(bigUsersAskDue(open()..offGrid = const OffGrid()), isFalse);
      expect(bigUsersAskDue(open()..openAsks.remove(Settings.askBigUsers)),
          isFalse);
    });

    test('without panels: only where the time matters for the price', () {
      final s = _timersAnswered(_fresh())..hasPanels = false;
      // One price all day: the time does not matter.
      expect(bigUsersAskDue(s), isFalse);
      expect(nextAsk(s, timeMatters: false), isNot(TodayAsk.bigUsers));
      // Hourly prices: the car can charge in the cheap hours.
      s.dynamicContract = true;
      expect(bigUsersAskDue(s), isTrue);
      expect(nextAsk(s, timeMatters: true), TodayAsk.bigUsers);
    });

    test('one ask card a day: not on the day the timers were answered', () {
      final s = _timersAnswered(_fresh());
      timersAnsweredDay = '2027-06-15';
      expect(bigUsersAskDue(s, today: '2027-06-15'), isFalse);
      expect(bigUsersAskDue(s, today: '2027-06-16'), isTrue);
    });
  });

  group('A: the migration of an older setup', () {
    test('nothing set: the question is opened once', () {
      final s = Settings.fromJson(
          {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1});
      expect(s.runMigrations(), isTrue);
      expect(s.openAsks, contains(Settings.askBigUsers));
      expect(s.settingsSchema, Settings.kSettingsSchema);
      // A second run changes nothing.
      expect(s.runMigrations(), isFalse);
    });

    test('a car, a charger or a boiler set: never asked', () {
      for (final extra in <Map<String, Object>>[
        {'evPhases': 1},
        {'evPhases': 3},
        {'evSelf': true},
        {'boiler': 'electric'},
        {'boiler': 'heatPump'},
      ]) {
        final s = Settings.fromJson(
            {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1, ...extra});
        s.runMigrations();
        expect(s.openAsks, isNot(contains(Settings.askBigUsers)),
            reason: '$extra');
      }
    });

    test('a setup already at step 2 is left alone', () {
      final s = Settings.fromJson(
          {'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1, 'schema': 2});
      expect(s.runMigrations(), isFalse);
      expect(s.openAsks, isNot(contains(Settings.askBigUsers)));
    });
  });

  group('A: the card', () {
    Future<int> pump(WidgetTester t, Settings s) async {
      var changed = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: askCard(TodayAsk.bigUsers, s, () => changed++)))));
      await t.pumpAndSettle();
      return changed;
    }

    testWidgets('with panels: the car, then the heat pump, then the electric '
        'boiler; the two boilers exclude each other', (t) async {
      final s = _timersAnswered(_fresh());
      var changed = 0;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: askCard(TodayAsk.bigUsers, s, () => changed++)))));
      expect(find.text(S.grootVraag(boiler: true)), findsOneWidget);
      expect(find.text(S.grootTijdschakelaar), findsOneWidget);
      expect(find.text(S.kanAltijdBij(settingsPath(S.grpApparaten, S.autoBoilerWarmtepompTitel))),
          findsOneWidget);
      final car = find.byKey(const ValueKey('vraag_groot_auto'));
      final hp = find.byKey(const ValueKey('vraag_groot_wpboiler'));
      final el = find.byKey(const ValueKey('vraag_groot_eboiler'));
      // The order on the card.
      expect(t.getTopLeft(car).dy, lessThan(t.getTopLeft(hp).dy));
      expect(t.getTopLeft(hp).dy, lessThan(t.getTopLeft(el).dy));
      // No "auto thuis" chips (§25.8), no heating heat pump.
      expect(find.byKey(const ValueKey('auto_thuis_daily')), findsNothing);
      expect(find.byKey(const ValueKey('vraag_warmtepomp')), findsNothing);

      // Fixer 40 (r101): the assumed 1 phase and amps once the car is ticked.
      // Owner (December 2026): with the way to it in Settings.
      final assumed = S.autoAanname(
          16,
          settingsPath(S.instellingen,
              settingsPath(S.grpApparaten, S.autoBoilerWarmtepompTitel)));
      expect(carAssumption(s), assumed);
      expect(assumed, contains(S.grpApparaten));
      expect(find.text(assumed), findsNothing);
      await t.tap(car);
      await t.tap(hp);
      await t.pump();
      expect(find.text(assumed), findsOneWidget);
      // Nothing written before "Opslaan": the card stays put.
      expect(s.evPhases, 0);
      expect(s.boiler, BoilerKind.none);
      await t.tap(el);
      await t.pumpAndSettle();
      expect(t.widget<CheckboxListTile>(hp).value, isFalse);
      expect(t.widget<CheckboxListTile>(el).value, isTrue);

      await t.tap(find.byKey(const ValueKey('vraag_groot_opslaan')));
      await t.pumpAndSettle();
      expect(s.evPhases, 1);
      expect(s.evSelf, isFalse);
      expect(s.boiler, BoilerKind.electric);
      expect(s.openAsks, isNot(contains(Settings.askBigUsers)));
      expect(changed, 1);
      expect(nextAsk(s, timeMatters: true), isNot(TodayAsk.bigUsers));
    });

    testWidgets('the appliances card says the car assumption with its way',
        (t) async {
      final s = _timersAnswered(_fresh());
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: askCard(TodayAsk.appliances, s, () {})))));
      expect(find.text(carAssumption(s)), findsNothing);
      await t.tap(find.byKey(const ValueKey('vraag_auto')));
      await t.pumpAndSettle();
      expect(s.evPhases, 1);
      expect(find.text(carAssumption(s)), findsOneWidget);
      expect(carAssumption(s), contains(S.grpApparaten));
    });

    testWidgets('the heat-pump boiler is kept as such', (t) async {
      final s = _timersAnswered(_fresh());
      await pump(t, s);
      await t.tap(find.byKey(const ValueKey('vraag_groot_wpboiler')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('vraag_groot_opslaan')));
      await t.pumpAndSettle();
      expect(s.boiler, BoilerKind.heatPump);
      expect(s.evPhases, 0);
    });

    testWidgets('"Zo laten" closes it for good and sets nothing', (t) async {
      final s = _timersAnswered(_fresh());
      await pump(t, s);
      await t.tap(find.byKey(const ValueKey('vraag_groot_auto')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('vraag_groot_sluiten')));
      await t.pumpAndSettle();
      expect(s.evPhases, 0);
      expect(s.boiler, BoilerKind.none);
      expect(s.openAsks, isNot(contains(Settings.askBigUsers)));
    });

    testWidgets('"Opslaan" with nothing ticked closes it too', (t) async {
      final s = _timersAnswered(_fresh());
      await pump(t, s);
      await t.tap(find.byKey(const ValueKey('vraag_groot_opslaan')));
      await t.pumpAndSettle();
      expect(s.openAsks, isNot(contains(Settings.askBigUsers)));
      expect(s.evPhases, 0);
    });

    testWidgets('without panels, on hourly prices: the car and the boiler',
        (t) async {
      final s = _timersAnswered(_fresh())
        ..hasPanels = false
        ..dynamicContract = true;
      await pump(t, s);
      // No promise about the sun, and no "set the time once": the cheap
      // hours move every day.
      final question = S.grootVraag(boiler: true, panels: false);
      expect(question, isNot(contains('zon')));
      expect(find.text(question), findsOneWidget);
      expect(find.text(S.grootTijdschakelaar), findsNothing);
      expect(
          find.text(S.kanAltijdBij(settingsPath(S.grpApparaten, S.autoBoilerTitel(car: true, boiler: true)))),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('vraag_groot_eboiler')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('vraag_groot_opslaan')));
      await t.pumpAndSettle();
      expect(s.evPhases, 0);
      expect(s.boiler, BoilerKind.electric);
    });

    testWidgets('the appliances card asks the boiler without panels too',
        (t) async {
      Future<Settings> card({required bool hourly}) async {
        final s = _timersAnswered(_fresh())
          ..hasPanels = false
          ..dynamicContract = hourly;
        if (!hourly) {
            s.contract = const Contract(kind: ContractKind.single);
          }
        await t.pumpWidget(MaterialApp(
            key: UniqueKey(),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: askCard(TodayAsk.appliances, s, () {})))));
        expect(find.byKey(const ValueKey('vraag_boiler')),
            hourly ? findsOneWidget : findsNothing);
        expect(find.byKey(const ValueKey('vraag_warmtepomp')), findsNothing);
        await t.tap(find.text(S.zoLaten));
        await t.pumpAndSettle();
        return s;
      }

      // The later card is answered here too (asks-4): one question once.
      for (final hourly in [true, false]) {
        expect((await card(hourly: hourly)).openAsks,
            isNot(contains(Settings.askBigUsers)));
      }
    });
  });

  group('B: the morning message', () {
    final day = DateTime(2027, 6, 15); // a Tuesday
    // Late: on the town's clock set by setUp, not the phone's.
    late final notifyUtc = placeToUtc(DateTime(2027, 6, 15, 7, 30));

    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    Future<(Settings, Map<DateTime, List<WeatherStep>>)> home(
        {int phases = 1}) async {
      final s = _msgSettings()..evPhases = phases;
      final byDay = groupByLocalDay(
          await _forecast(s, DateTime(2027, 6, 14)));
      return (s, byDay);
    }

    test('the same sum as Today: evAdvice on the plan\'s rest', () async {
      final (s, byDay) = await home();
      final d = planDay(s, byDay, day);
      final line = morningCarLine(s, d, notifyUtc);
      final ev = evAdvice(
          steps: d.steps,
          residual: residualAfterRuns(
              d.steps,
              surplusSeries(d.acKw,
                  someoneHome: s.homeOn(day), heatingKw: d.plan.heatingKw),
              d.plan),
          verdict: d.plan.verdict,
          phases: s.evLoadPhases,
          maxAmps: s.evLoadAmps,
          sunShare: s.evSunShareOn(day),
          needKwh: s.evNeedKwh,
          nowUtc: notifyUtc);
      expect(ev, isNotNull, reason: 'a sunny June day has a car window');
      expect(line,
          S.autoOchtend(clockAt(ev!.fromUtc), clockAt(ev.toUtc), ev.amps!));
      expect(line, startsWith('Auto: laden kan van '));
      // P005-2: the current the window was worked out for.
      expect(line, endsWith(', op ${ev.amps}\u00A0A.'));
    });

    test('no line: flag off, no car, a self-regulating charger, the car '
        'away, nobody home, off-grid, no panels, or the window is over',
        () async {
      final (s, byDay) = await home();
      final d = planDay(s, byDay, day);
      expect(morningCarLine(s, d, notifyUtc), isNotNull);
      morningCarLineEnabled = false;
      expect(morningCarLine(s, d, notifyUtc), isNull);
      morningCarLineEnabled = true;
      expect(morningCarLine(_msgSettings(), d, notifyUtc), isNull);
      expect(
          morningCarLine(_msgSettings()..evSelf = true, d, notifyUtc), isNull);
      // The car at home only at the weekend: not on a Tuesday.
      expect(
          morningCarLine(
              _msgSettings()
                ..evPhases = 1
                ..evHome = EvHome.weekend,
              d,
              notifyUtc),
          isNull);
      // Nobody home on Tuesdays by the week schedule.
      final away = _msgSettings()
        ..evPhases = 1
        ..weekHome = List.filled(7, Settings.awayNoHour);
      expect(away.homeOn(day), isFalse);
      expect(morningCarLine(away, d, notifyUtc), isNull);
      expect(
          morningCarLine(
              _msgSettings()
                ..evPhases = 1
                ..hasPanels = false,
              d,
              notifyUtc),
          isNull);
      expect(
          morningCarLine(
              _msgSettings()
                ..evPhases = 1
                ..offGrid = const OffGrid(),
              d,
              notifyUtc),
          isNull);
      // Read in the evening: the sun is over.
      expect(
          morningCarLine(
              s, d, placeToUtc(DateTime(2027, 6, 15, 21, 0))),
          isNull);
    });

    test('buildMorningMessage: the car line in the place of "Tik voor je '
        'hele plan"; grey days and the cheap line go first', () async {
      final (s, byDay) = await home();
      final plan = planDay(s, byDay, day).plan;
      final plain = buildMorningMessage(plan, notifyUtc)!;
      final same = buildMorningMessage(plan, notifyUtc, carLine: null)!;
      expect(same.body, plain.body);
      expect(same.title, plain.title);
      const car = 'Auto: laden kan van 11:00 tot 15:00.';
      final withCar = buildMorningMessage(plan, notifyUtc, carLine: car)!;
      expect(withCar.title, plain.title);
      expect(withCar.body, endsWith(' $car'));
      expect(withCar.body, isNot(contains(S.tikVoorPlan.trim())));
      final grey =
          buildMorningMessage(plan, notifyUtc, greyAfter: true, carLine: car)!;
      expect(grey.body, isNot(contains(car)));
      expect(grey.body, endsWith(S.grijsNa));
      final cheap = buildMorningMessage(plan, notifyUtc,
          cheapLine: 'Goedkoopste moment: 23:00–01:00 (Wasdroger)',
          carLine: car)!;
      expect(cheap.body, isNot(contains(car)));
      // Opened, the way to the plan still stands last.
      if (plan.runs.length > 1) {
        expect(morningBodyWithPlan(withCar.body, plan, notifyUtc),
            endsWith(S.tikVoorPlan.trim()));
      }
    });

    test('Android: the scheduled morning message has the car line',
        () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
      final now = DateTime(2027, 6, 14, 17, 50);
      Future<String?> body(Settings s) async {
        phone.pending.clear();
        await withClock(Clock.fixed(placeToUtc(now)), () async {
          final byDay = groupByLocalDay(await _forecast(s, now));
          final week = buildWeekOutlook(
              s, byDay, DateTime(now.year, now.month, now.day));
          await planMessages(s, byDay, now, week,
              lockAtUtc: null, inRoofZone: true);
        });
        return phone.pending[1]?['body'] as String?;
      }

      final withCar = await body(_msgSettings()..evPhases = 1);
      expect(withCar, isNotNull);
      expect(withCar, contains('Auto: laden kan van '));
      final without = await body(_msgSettings());
      expect(without, isNot(contains('Auto:')));
      morningCarLineEnabled = false;
      final off = await body(_msgSettings()..evPhases = 1);
      expect(off, without);
    });

    test('iOS: the messages set ahead have it too', () async {
      final now = DateTime(2027, 6, 14, 20, 0);
      Future<String> first(Settings s) =>
          withClock(Clock.fixed(placeToUtc(now)), () async {
            final byDay = groupByLocalDay(await _forecast(s, now));
            final week = buildWeekOutlook(
                s, byDay, DateTime(now.year, now.month, now.day));
            final out = aheadMessages(s, byDay, week,
                now: now,
                firstDay: DateTime(2027, 6, 15),
                fetchedUtc: placeToUtc(now),
                lockAtUtc: null,
                nudgedBefore: const {},
                nudgedDays: const {});
            return out.firstWhere((m) => m.day == day).body;
          });
      expect(await first(_msgSettings()..evPhases = 1),
          contains('Auto: laden kan van '));
      expect(await first(_msgSettings()), isNot(contains('Auto:')));
    });
  });

  test('every language has the four texts, the morning line short', () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      expect(S.grootVraag(boiler: true), isNotEmpty, reason: lang.name);
      expect(S.grootVraag(boiler: false), isNotEmpty, reason: lang.name);
      expect(S.grootTijdschakelaar, isNotEmpty, reason: lang.name);
      final where = S.kanAltijdBij('X');
      expect(where, contains('X'), reason: lang.name);
      expect(where, contains(S.instellingen), reason: lang.name);
      final car = S.autoOchtend('11:00', '15:00', 16);
      expect(car, contains('11:00'), reason: lang.name);
      expect(car, contains('15:00'), reason: lang.name);
      // P005-2: with the current (a few characters more than before).
      expect(car, contains('16'), reason: lang.name);
      expect(car.length, lessThanOrEqualTo(72), reason: lang.name);
    }
  });
}
