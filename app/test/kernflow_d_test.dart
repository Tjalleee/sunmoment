// Kernflow round B, the last items (KD, 14 November 2026;
// internal notes §8): the evening that falls back on the
// morning and "Op het moment zelf" in the scheduler (B4), the close of a
// steady streak (B5), netting first and the trial (B9), the car's days at
// home (B10), the free day name (B11), the calculator under "Meer" (B12)
// and a housemate after the third run (B13).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/household_ask.dart';

import 'helpers_clock.dart';

final _calls = <MethodCall>[];

List<MethodCall> _scheduled(int id) => [
      for (final c in _calls)
        if (c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == id) c
    ];

Future<void> _setUpNotifications() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  _calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    _calls.add(call);
    if (call.method == 'pendingNotificationRequests') return <Object>[];
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone('Europe/Amsterdam');
}

Settings _utrecht({Set<String> appliances = const {'wasmachine'}}) =>
    Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..applianceIds = {...appliances}
      ..nudgeRhythm = NudgeRhythm.every
      ..notifyHour = 7
      ..notifyMinute = 30
      ..eveningHour = 21
      ..eveningMinute = 0;

Future<void> _plan(Settings s, DateTime now) async {
  final first = DateTime.utc(now.year, now.month, now.day - 1);
  final steps = await FakeWeatherSource(
          firstDayUtc: first, cloudFactorPerDay: List.filled(10, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 10);
  final byDay = groupByLocalDay(steps);
  final week =
      buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
  await planMessages(s, byDay, now, week, lockAtUtc: null, inRoofZone: true);
}

WeekOutlook _week(int n, {Set<int> grey = const {}}) {
  final first = DateTime(2027, 6, 15);
  return WeekOutlook(floorKwh: 1, days: [
    for (var i = 0; i < n; i++)
      DayOutlook(
        day: DateTime(first.year, first.month, first.day + i),
        index: i,
        hasForecast: true,
        verdict: grey.contains(i) ? DayVerdict.weinigZon : DayVerdict.zonnig,
        blockKwh: 10,
        fromUtc: placeToUtc(DateTime(first.year, first.month, first.day + i, 10)),
        toUtc: placeToUtc(DateTime(first.year, first.month, first.day + i, 18)),
      ),
  ]);
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('B4: the scheduler', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('"Op het moment zelf": no morning message, the one at the start',
        () async {
      await _setUpNotifications();
      final s = _utrecht(appliances: {'wasdroger'})
        ..dryerTimerKind = TimerKind.none
        ..notifyWhen = NotifyWhen.moment;
      expect(s.toAppliances().single.timerKind, TimerKind.none);
      await _plan(s, DateTime(2027, 6, 15, 5));
      expect(_scheduled(1), isEmpty, reason: 'no morning message');
      expect(_scheduled(6), hasLength(1), reason: 'the start moment');
    });

    test('"De avond ervoor" with a timer that cannot reach: no evening '
        'message, the morning message instead', () async {
      await _setUpNotifications();
      final s = _utrecht()..notifyWhen = NotifyWhen.evening;
      expect(s.timerMaxAheadHours, 12);
      await _plan(s, DateTime(2027, 6, 14, 18));
      expect(_scheduled(2), isEmpty, reason: 'no evening message');
      expect((_scheduled(1).single.arguments as Map)['scheduledDateTime'],
          '2027-06-15T07:30:00');
    });

    test('"De avond ervoor" with a timer that reaches: the evening message',
        () async {
      await _setUpNotifications();
      final s = _utrecht()
        ..notifyWhen = NotifyWhen.evening
        ..timerMaxAheadHours = 24;
      await _plan(s, DateTime(2027, 6, 14, 18));
      expect(_scheduled(2), hasLength(1));
      expect(_scheduled(1), isEmpty);
    });

    test('without panels "Op het moment zelf" is "Nu goedkoop"', () {
      final s = _utrecht()..notifyWhen = NotifyWhen.moment;
      expect(cheapNowIsTheMoment(s), isFalse);
      s.cheapNowNotification = true;
      expect(cheapNowIsTheMoment(s), isTrue);
      s.notifyWhen = NotifyWhen.morning;
      expect(cheapNowIsTheMoment(s), isFalse);
    });
  });

  group('B5: the close of a steady streak', () {
    setUp(() => debugSteadySunOff = false);
    tearDown(() => debugSteadySunOff = true);

    test('the last quiet day before a grey one speaks once', () {
      const stored = '2027-06-14|600|1080';
      expect(
          steadyEnds(_week(6, grey: {1}), 0,
              stored: stored, today: '2027-06-15'),
          isTrue);
      // Tomorrow sunny too: still quiet.
      expect(steadyEnds(_week(6), 0, stored: stored, today: '2027-06-15'),
          isFalse);
      // Not in a quiet streak: nothing to close.
      expect(steadyEnds(_week(6, grey: {1}), 0,
          stored: null, today: '2027-06-15'), isFalse);
      expect(S.morgenMinderZon, 'Morgen minder zon.');
    });
  });

  group('B9: netting first, and the trial', () {
    Settings florida() => Settings(
        placeName: 'Miami', lat: 25.8, lon: -80.2, placeCc: 'US',
        placeAdm: 'US-FL');

    test('where everyone nets: asked, quiet after "Klopt", days do not '
        'count until "Bij mij is het anders"', () {
      final s = florida();
      expect(s.everyoneNetsHere, isTrue);
      expect(s.nettingQuiet, isFalse);
      final day = DateTime(2027, 6, 15);
      expect(s.nettingFreeOn(day), isTrue);
      s.nettingSaid = true;
      expect(s.nettingQuiet, isTrue);
      expect(s.timingQuiet, isTrue);
      final back = Settings.fromJson(s.toJson());
      expect(back.nettingSaid, isTrue);
      s.nettingSaid = false;
      expect(s.nettingQuiet, isFalse);
      expect(s.nettingFreeOn(day), isFalse);
      expect(_utrecht().toJson().containsKey('nettingSaid'), isFalse);
      expect(_utrecht().everyoneNetsHere, isFalse);
    });

    test('the Netherlands: netting without feed-in costs until the end',
        () {
      final s = _utrecht()
        ..ownTariff = const OwnTariff(netMetering: true, currency: 'EUR');
      final end = Country.nl.nettingEnds!;
      expect(s.nettingFreeOn(end.subtract(const Duration(days: 1))), isTrue);
      expect(s.nettingFreeOn(end), isFalse);
      // Feed-in costs per kWh: timing saves money, the days count.
      s.ownTariff = const OwnTariff(
          netMetering: true, exportCost: 0.1, currency: 'EUR');
      expect(s.nettingFreeOn(end.subtract(const Duration(days: 1))), isFalse);
    });

    test('export pays as much as the price: the time does not matter', () {
      final s = _utrecht()
        ..ownTariff =
            const OwnTariff(price: 0.25, export: 0.25, currency: 'EUR');
      expect(s.ownUseSavesNothing, isTrue);
      expect(s.timingQuiet, isTrue);
      s.ownTariff = const OwnTariff(price: 0.25, export: 0.05, currency: 'EUR');
      expect(s.ownUseSavesNothing, isFalse);
    });

    test('every language has the sentences', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.salderenZin('X'), contains('X'), reason: l.name);
        expect(S.salderenKlopt, isNotEmpty);
        expect(S.zelfGebruikGeenWinst, isNotEmpty);
        expect(S.wachtTotDag('Y', isToday: true), contains('Y'));
        expect(S.batterijNietGerekend('Z'), contains('Z'));
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('B10: the car on its days at home', () {
    test('only in the weekend', () {
      final s = _utrecht()..evPhases = 1;
      expect(s.carHomeOn(DateTime(2027, 6, 15)), isTrue);
      s.evHome = EvHome.weekend;
      expect(s.carHomeOn(DateTime(2027, 6, 15)), isFalse); // Tuesday
      expect(s.carHomeOn(DateTime(2027, 6, 19)), isTrue); // Saturday
      final j = s.toJson();
      expect(j['evHome'], 'weekend');
      expect(Settings.fromJson(j).evHome, EvHome.weekend);
      s.evHome = EvHome.varies;
      expect(s.carHomeOn(DateTime(2027, 6, 15)), isTrue);
      expect((_utrecht()..evPhases = 1).toJson().containsKey('evHome'),
          isFalse);
    });
  });

  group('B12: "Wat is je eigen stroom waard?"', () {
    testWidgets('the result at once, kept as the own tariff', (t) async {
      final s = _utrecht();
      expect(s.currency, 'EUR');
      await t.pumpWidget(_app(OwnPowerScreen(settings: s)));
      expect(find.text(S.rekenhulpTitel), findsOneWidget);
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), '0,30');
      await t.enterText(fields.at(1), '0,05');
      await t.pump();
      expect(find.byKey(const ValueKey('rekenhulp_uitkomst')), findsOneWidget);
      expect(s.ownTariff?.price, 0.30);
      expect(s.ownTariff?.export, 0.05);
      await t.enterText(fields.at(1), '0,30');
      await t.pump();
      expect(find.text(S.zelfGebruikGeenWinst), findsOneWidget);
    });
  });

  group('B13: a housemate after the third run', () {
    setUp(() => debugHouseholdAskOff = false);
    tearDown(() => debugHouseholdAskOff = true);
    test('due after three runs, not with housemates, never after closing',
        () async {
      expect(await HouseholdAskCard.due(ownRuns: 2, linked: false), isFalse);
      expect(await HouseholdAskCard.due(ownRuns: 3, linked: false), isTrue);
      expect(await HouseholdAskCard.due(ownRuns: 3, linked: true), isFalse);
      await SharedPreferencesAsync().setBool(householdAskKey, true);
      expect(await HouseholdAskCard.due(ownRuns: 9, linked: false), isFalse);
    });
  });

  group('B11: after the trial, the day name stays free', () {
    testWidgets('a grey day with a sunny tomorrow: "Wacht tot …"',
        (t) => atRoofTime(8, 0, () async {
              t.view.physicalSize = const Size(1080, 5000);
              t.view.devicePixelRatio = 2.5;
              addTearDown(t.view.reset);
              await Access.startTrialIfNeeded(
                  nowUtc: clock.now()
                      .toUtc()
                      .subtract(const Duration(days: 30)));
              final now = roofToday();
              await t.pumpWidget(_app(TodayScreen(
                settings: Settings(
                    placeName: 'Utrecht',
                    lat: 52.1,
                    lon: 5.1,
                    applianceIds: {'wasmachine'}),
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                    cloudFactorPerDay: [0.05, 1.0, 1.0, 1.0]),
              )));
              for (var i = 0; i < 6; i++) {
                await t.runAsync(() =>
                    Future<void>.delayed(const Duration(milliseconds: 30)));
                await t.pump(const Duration(milliseconds: 50));
              }
              expect(find.byType(PaywallCard), findsNothing);
              expect(find.byKey(const ValueKey('wacht_tot_gratis')),
                  findsOneWidget);
            }));
  });
}
