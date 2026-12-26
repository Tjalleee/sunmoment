// FLAGS agent (16 November 2026, internal notes):
// the after-launch items behind switches that are OFF in 1.0, each tested
// with its switch on and off. M1 the Sunday message as a choice
// (kWeekMessage), V1 "Gisteren: verwacht …, echt …" on Today
// (kYesterdayOnToday), M2 the record day (kRecordDay), M8 the low-price
// message (kPriceAlert), M3 the month message (kMonthMessage).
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
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/record_day.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/today/today_controller.dart' show recordDayKey;

import 'helpers_clock.dart';

/// Every call the notification plugin gets, as Android would see it.
final calls = <MethodCall>[];

List<MethodCall> scheduled(int id) => [
      for (final c in calls)
        if (c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == id) c
    ];

List<MethodCall> cancelled(int id) => [
      for (final c in calls)
        if (c.method == 'cancel' && (c.arguments as Map)['id'] == id) c
    ];

String scheduledAt(MethodCall c) =>
    (c.arguments as Map)['scheduledDateTime'] as String;

Future<void> setUpNotifications() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    calls.add(call);
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone('Europe/Amsterdam');
}

Settings utrecht({bool weekMessage = false}) => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': true,
      'nudgeRhythm': 'every',
      if (weekMessage) 'weekMessage': true,
    })
      ..notifyHour = 7
      ..notifyMinute = 30
      ..eveningHour = 17
      ..eveningMinute = 0;

/// Plans the messages at [now] (the roof's clock) with a week of sun from
/// yesterday on ([clouds]: 1.0 clear, per day).
Future<void> plan(Settings s, DateTime now,
    {List<double>? clouds,
    DateTime? lockAtUtc,
    List<List<PriceHour>> prices = const [[], []]}) async {
  final first = DateTime.utc(now.year, now.month, now.day - 1);
  final steps = await FakeWeatherSource(
          firstDayUtc: first,
          cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 10);
  final byDay = groupByLocalDay(steps);
  final week =
      buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day));
  await planMessages(s, byDay, now, week,
      lockAtUtc: lockAtUtc, inRoofZone: true, prices: prices);
}

/// [body] with the clock at [wall] on the roof's clock.
Future<T> withClockAt<T>(DateTime wall, Future<T> Function() body) =>
    withClock(Clock.fixed(placeToUtc(wall)), body);

/// One Berlin household with hourly prices; with [formula] its own price.
Settings berlin({bool formula = false}) => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.dynamic),
    dynamicContract: true,
    allInFormula: formula
        ? const AllInFormula(
            taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR')
        : null)
  ..priceAlert = true;

/// 24 hours of [day] (the roof's clock) at [eurMwh] per hour.
List<PriceHour> hoursOf(DateTime day, double Function(int hour) eurMwh) => [
      for (var h = 0; h < 24; h++)
        PriceHour(
            startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
            endUtc: placeToUtc(DateTime(day.year, day.month, day.day, h + 1)),
            mean: eurMwh(h),
            rank: PriceRank.normal),
    ];

/// A summer week of rain with one clear Tuesday (from yesterday on).
const summer = [0.05, 0.05, 0.05, 1.0, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05];

void main() {
  // LAUNCH-FLAGS (16 November 2026): four of these five are on at the
  // launch; the tests here compare both states, so each starts "off" and
  // switches its own on.
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    weekMessageEnabled = false;
    yesterdayOnTodayEnabled = false;
    recordDayEnabled = false;
    priceAlertEnabled = false;
    monthMessageEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    weekMessageEnabled = kWeekMessage;
    yesterdayOnTodayEnabled = kYesterdayOnToday;
    recordDayEnabled = kRecordDay;
    priceAlertEnabled = kPriceAlert;
    monthMessageEnabled = kMonthMessage;
  });

  test('the launch: on, "Gisteren" on Today too (24 November 2026)', () {
    expect(kWeekMessage, isTrue);
    expect(kRecordDay, isTrue);
    expect(kPriceAlert, isTrue);
    expect(kMonthMessage, isTrue);
    expect(kYesterdayOnToday, isTrue);
  });

  test('the new texts exist in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final t in [
        s.weekKeuze,
        s.weekKeuzeUitleg,
        s.kanaalOverzicht,
        s.kanaalOverzichtUitleg,
        s.gisterenVergeleken('± 12 kWh', '10,4 kWh'),
        s.gisterenAlleenVerwacht('± 12 kWh'),
        s.recordSindsBegin,
        s.recordSinds(s.datumKort(DateTime(2026, 10, 3))),
        s.prijsMeldingSchakelaar,
        s.prijsMeldingUitleg,
        s.prijsMeldingNegatief,
        s.prijsMeldingOnder('€ 0,10'),
        s.prijsMeldingEigenPrijs,
        s.prijsMeldingNegTitel('13:00–15:00'),
        s.prijsMeldingNegTekst,
        s.prijsMeldingGrensTitel('13:00–15:00'),
        s.prijsMeldingGrensTekst('€ 0,10'),
      ]) {
        expect(t.trim(), isNotEmpty, reason: l.name);
        expect(t, isNot(contains('!')), reason: '${l.name}: calm');
      }
      expect(s.gisterenVergeleken('± 12 kWh', '10,4 kWh'), contains('10,4'),
          reason: l.name);
      expect(s.prijsMeldingGrensTekst('€ 0,10'), contains('0,10'),
          reason: l.name);
      expect(s.prijsMeldingNegTitel('13:00–15:00'), contains('13:00'),
          reason: l.name);
    }
  });

  test('settings keep the new choices, and write nothing while unchosen', () {
    final plain = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final j = plain.toJson();
    expect(j.containsKey('weekMessage'), isFalse);
    expect(j.containsKey('priceAlert'), isFalse);
    final s = berlin(formula: true)
      ..weekMessage = true
      ..priceAlertBelow = 0.10
      ..priceAlertCurrency = 'EUR';
    final back = Settings.fromJson(s.toJson());
    expect(back.weekMessage, isTrue);
    expect(back.priceAlert, isTrue);
    expect(back.priceAlertBelow, 0.10);
    expect(back.priceAlertCurrency, 'EUR');
    expect(back.priceAlertLimit, 0.10);
    // Without the own formula, or in another currency: the exchange
    // price under 0.
    expect((berlin()..priceAlertBelow = 0.1..priceAlertCurrency = 'EUR')
        .priceAlertLimit, isNull);
    expect((berlin(formula: true)..priceAlertBelow = 0.1..priceAlertCurrency = 'DKK')
        .priceAlertLimit, isNull);
    // A broken stored limit is dropped.
    expect(
        Settings.fromJson({
          ...s.toJson(),
          'priceAlert': {'below': -3, 'c': 'EUR'}
        }).priceAlertBelow,
        isNull);
  });

  group('M1: the Sunday message as a choice', () {
    // Sunday 3 October 2027; Tuesday stands out (as achtergrond_2710).
    final clouds = [0.4, 0.4, 0.4, 1.0, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4];
    final now = DateTime(2027, 10, 3, 16, 50);
    tearDown(() => weekMessageEnabled = false);

    test('switch off (1.0): nothing, also when chosen', () async {
      await setUpNotifications();
      await plan(utrecht(weekMessage: true), now, clouds: clouds);
      expect(scheduled(3), isEmpty);
    });

    test('switch on, not chosen: nothing', () async {
      weekMessageEnabled = true;
      await setUpNotifications();
      await plan(utrecht(), now, clouds: clouds);
      expect(scheduled(3), isEmpty);
    });

    test('switch on and chosen: Sunday 19:00, the best day', () async {
      weekMessageEnabled = true;
      await setUpNotifications();
      await plan(utrecht(weekMessage: true), now, clouds: clouds);
      expect(scheduled(3), hasLength(1));
      expect(scheduledAt(scheduled(3).single), startsWith('2027-10-03T19:00'));
      expect((scheduled(3).single.arguments as Map)['title'],
          S.weekTitel(DateTime.tuesday));
      // The channel is the overviews now.
      final channel = calls.lastWhere((c) =>
          c.method == 'createNotificationChannel' &&
          (c.arguments as Map)['id'] == 'week');
      expect((channel.arguments as Map)['name'], S.kanaalOverzicht);
    });

    test('chosen: also outside the winter', () async {
      weekMessageEnabled = true;
      await setUpNotifications();
      // Sunday 6 June 2027.
      await plan(utrecht(weekMessage: true), DateTime(2027, 6, 6, 16, 50),
          clouds: summer);
      expect(scheduled(3), hasLength(1));
      expect(weeklySlotFor(DateTime(2027, 6, 6, 10)), isNull);
      expect(weeklySlotFor(DateTime(2027, 6, 6, 10), allYear: true),
          DateTime(2027, 6, 6, 19));
      expect(weeklySlotFor(DateTime(2027, 6, 5, 10), allYear: true), isNull);
    });

    test('no clear best day: nothing (weekBest)', () async {
      weekMessageEnabled = true;
      await setUpNotifications();
      await plan(utrecht(weekMessage: true), now,
          clouds: List.filled(10, 1.0));
      expect(scheduled(3), isEmpty);
    });

    test('messages off: nothing', () async {
      weekMessageEnabled = true;
      await setUpNotifications();
      final s = utrecht(weekMessage: true)
        ..morningNotification = false
        ..eveningNotification = false;
      await plan(s, now, clouds: clouds);
      expect(scheduled(3), isEmpty);
    });
  });

  group('V1: yesterday next to what it was', () {
    test('the line, honest without a real figure', () {
      expect(yesterdayCompareLine(expected: null, actual: 10), isNull);
      expect(yesterdayCompareLine(expected: 12, actual: 10.4),
          S.gisterenVergeleken(S.approxKwh('12'), S.withKwh('10,4')));
      // update 4 (u4texts, a50 #42): as the day line wrote it (whole above 10).
      expect(yesterdayCompareLine(expected: 12.5),
          S.gisterenAlleenVerwacht(S.approxKwh('13')));
      expect(
          S
              .gisterenVergeleken(S.approxKwh('12'), S.withKwh('10,4'))
              .replaceAll('\u00A0', ' '),
          'Gisteren: verwacht ongeveer 12 kWh, echt 10,4 kWh.');
    });

    Future<void> card(WidgetTester t, {required bool compare}) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final today = roofToday();
      final y = isoDay(DateTime(today.year, today.month, today.day - 1));
      // c5pkg3: the line reads what the app really expected (shown).
      final log = YieldLog(baselineK: 1)
        ..expected[y] = 12
        ..shown[y] = 12
        ..actual[y] = 10.4;
      await t.runAsync(log.save);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: YesterdayCard(
                  settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
                  onChanged: () {},
                  compare: compare))));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('on Today: the line on top of the card', (t) async {
      await atRoofTime(9, 40, () async {
        await card(t, compare: true);
        expect(find.byKey(const ValueKey('gisteren_vergeleken')), findsOneWidget);
        expect(find.textContaining('echt 10,4'), findsOneWidget);
      });
    });

    testWidgets('in Settings (as in 1.0): no line', (t) async {
      await atRoofTime(9, 40, () async {
        await card(t, compare: false);
        expect(find.byKey(const ValueKey('gisteren_vergeleken')), findsNothing);
      });
    });
  });

  group('M2: the record day', () {
    final today = DateTime(2027, 4, 20);
    YieldLog log({int days = 30, double kwh = 15}) {
      final l = YieldLog(baselineK: 1);
      for (var i = 1; i <= days; i++) {
        l.expected[isoDay(DateTime(today.year, today.month, today.day - i))] =
            kwh;
      }
      return l;
    }

    RecordDay? check(YieldLog l,
            {double todayKwh = 20,
            bool sunny = true,
            DateTime? lastShown,
            DateTime? startedOn}) =>
        recordDay(l, today,
            todayKwh: todayKwh,
            sunny: sunny,
            ratedKw: 4,
            lastShown: lastShown,
            startedOn: startedOn);

    test('beats every stored day: a record since the oldest day', () {
      final r = check(log());
      expect(r, isNotNull);
      expect(r!.since, DateTime(2027, 3, 21));
      expect(r.sinceStart, isFalse);
      // The log starts with the use: "sinds je begon".
      expect(check(log(), startedOn: DateTime(2027, 3, 21, 9))!.sinceStart,
          isTrue);
      expect(check(log(), startedOn: DateTime(2027, 3, 20))!.sinceStart,
          isTrue);
      // A roof changed later: the log starts after the use did.
      expect(check(log(), startedOn: DateTime(2026, 6, 1))!.sinceStart,
          isFalse);
    });

    test('no record: too few days, a tie, a grey or dark day', () {
      expect(check(log(days: kRecordMinStoredDays - 1)), isNull);
      expect(check(log(days: kRecordMinStoredDays)), isNotNull);
      expect(check(log(), todayKwh: 15.2), isNull, reason: 'within 2%');
      expect(check(log(), sunny: false), isNull);
      expect(check(log(kwh: 3), todayKwh: 5), isNull, reason: 'dark day');
      expect(check(log(), todayKwh: 0), isNull);
    });

    test('once, then quiet for two weeks (no streaks)', () {
      expect(check(log(), lastShown: today), isNotNull, reason: 'stays today');
      expect(
          check(log(),
              lastShown: DateTime(today.year, today.month, today.day - 3)),
          isNull);
      expect(
          check(log(),
              lastShown: DateTime(
                  today.year, today.month, today.day - kRecordQuietDays)),
          isNotNull);
    });

    test('never a stored future or today in the comparison', () {
      final l = log()
        ..expected[isoDay(today)] = 30
        ..expected[isoDay(DateTime(2027, 4, 21))] = 40;
      expect(check(l), isNotNull);
    });

    Future<void> open(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final day = roofToday();
      final l = YieldLog(baselineK: 1);
      for (var i = 1; i <= 20; i++) {
        l.expected[isoDay(DateTime(day.year, day.month, day.day - i))] = 15;
      }
      l.expected[isoDay(day)] = 22;
      await t.runAsync(l.save);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          key: UniqueKey(),
          settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(day.year, day.month, day.day),
              cloudFactorPerDay: const [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('switch on: one line in the day card, kept for the day',
        (t) async {
      recordDayEnabled = true;
      addTearDown(() => recordDayEnabled = false);
      await atRoofTime(9, 40, () async {
        await open(t);
        expect(find.byKey(const ValueKey('record_dag')), findsOneWidget);
        expect(
            await t.runAsync(
                () => SharedPreferencesAsync().getString(recordDayKey)),
            isoDay(roofToday()));
      });
    });

    testWidgets('switch off (1.0): no line, nothing kept', (t) async {
      await atRoofTime(9, 40, () async {
        await open(t);
        expect(find.byKey(const ValueKey('record_dag')), findsNothing);
        expect(
            await t.runAsync(
                () => SharedPreferencesAsync().getString(recordDayKey)),
            isNull);
      });
    });
  });

  group('M8: the low-price message', () {
    setUp(() => priceFilesUrl = 'https://cdn.example');
    tearDown(() {
      priceFilesUrl = '';
      priceAlertEnabled = false;
    });
    final day = DateTime(2027, 5, 16);
    // Late: on the town's clock set by setUp, not the phone's.
    late final nowUtc = placeToUtc(DateTime(2027, 5, 16, 8));
    // Negative 12:00–15:00, 0.5 ct exchange at 16:00–17:00.
    double prices(int h) => h >= 12 && h < 15 ? -5 : (h == 16 ? 5 : 90);

    test('the exchange price under 0: the start of the stretch, in words',
        () {
      final m = priceAlertFor(berlin(), day,
          nowUtc: nowUtc, lockAtUtc: null, hours: hoursOf(day, prices))!;
      expect(m.atUtc, placeToUtc(DateTime(2027, 5, 16, 12)));
      expect(m.untilUtc, placeToUtc(DateTime(2027, 5, 16, 15)));
      expect(m.title, S.prijsMeldingNegTitel('12:00–15:00'));
      expect(m.body, S.prijsMeldingNegTekst);
    });

    test('the own limit: the own price of the hour under it', () {
      // 0.5 ct exchange: (0.005 + 0.12) × 1.21 = 0.151; under 0.16.
      final s = berlin(formula: true)
        ..priceAlertBelow = 0.16
        ..priceAlertCurrency = 'EUR';
      final m = priceAlertFor(s, day,
          nowUtc: nowUtc, lockAtUtc: null, hours: hoursOf(day, prices))!;
      expect(m.atUtc, placeToUtc(DateTime(2027, 5, 16, 12)));
      // 12–15 negative, 15:00 at 90 is over, so the stretch ends at 15.
      expect(m.untilUtc, placeToUtc(DateTime(2027, 5, 16, 15)));
      expect(m.title, S.prijsMeldingGrensTitel('12:00–15:00'));
      expect(m.body, S.prijsMeldingGrensTekst(priceLimitText('EUR', 0.16)));
      expect(m.body, contains('0,16'));
    });

    test('nothing: off, no hourly prices, paused, all past, asleep, locked',
        () {
      final hours = hoursOf(day, prices);
      expect(
          priceAlertFor(berlin()..priceAlert = false, day,
              nowUtc: nowUtc, lockAtUtc: null, hours: hours),
          isNull);
      expect(
          priceAlertFor(berlin()..dynamicContract = false, day,
              nowUtc: nowUtc, lockAtUtc: null, hours: hours),
          isNull);
      expect(
          priceAlertFor(berlin()..quietUntil = isoDay(day), day,
              nowUtc: nowUtc, lockAtUtc: null, hours: hours),
          isNull);
      expect(
          priceAlertFor(berlin(), day,
              nowUtc: placeToUtc(DateTime(2027, 5, 16, 14, 30)),
              lockAtUtc: null,
              hours: hours),
          isNull,
          reason: 'the stretch began before now');
      expect(
          priceAlertFor(berlin(), day,
              nowUtc: nowUtc, lockAtUtc: nowUtc, hours: hours),
          isNull);
      // Only at night: never a message then.
      expect(
          priceAlertFor(berlin(), day,
              nowUtc: placeToUtc(DateTime(2027, 5, 16, 0, 30)),
              lockAtUtc: null,
              hours: hoursOf(day, (h) => h >= 2 && h < 5 ? -5 : 90)),
          isNull);
    });

    test('respects "Niet \'s nachts plannen"', () {
      final s = berlin()
        ..quietFromHour = 11
        ..quietToHour = 13
        ..quietHours = true;
      final m = priceAlertFor(s, day,
          nowUtc: nowUtc, lockAtUtc: null, hours: hoursOf(day, prices))!;
      // 12:00 is quiet: the first low hour after it, 13:00.
      expect(m.atUtc, placeToUtc(DateTime(2027, 5, 16, 13)));
    });

    test('scheduled once a day; switch off: never touched', () async {
      final prices = [hoursOf(day, (h) => h >= 12 && h < 15 ? -5 : 90), <PriceHour>[]];
      await setUpNotifications();
      await withClockAt(DateTime(2027, 5, 16, 8), () async {
        await plan(berlin(), DateTime(2027, 5, 16, 8), prices: prices);
      });
      expect(scheduled(8), isEmpty);
      expect(cancelled(8), isEmpty);
      priceAlertEnabled = true;
      await setUpNotifications();
      await withClockAt(DateTime(2027, 5, 16, 8), () async {
        await plan(berlin(), DateTime(2027, 5, 16, 8), prices: prices);
      });
      expect(scheduled(8), hasLength(1));
      expect(scheduledAt(scheduled(8).single), startsWith('2027-05-16T12:00'));
      // At 12:30 it reached the phone; new prices with a later stretch
      // plan no second one that day.
      calls.clear();
      final later = [hoursOf(day, (h) => h >= 17 && h < 19 ? -5 : 90), <PriceHour>[]];
      await withClockAt(DateTime(2027, 5, 16, 12, 30), () async {
        await plan(berlin(), DateTime(2027, 5, 16, 12, 30), prices: later);
      });
      expect(scheduled(8), isEmpty);
      expect(cancelled(8), isEmpty, reason: 'the delivered one stays');
    });
  });

  group('M3: the month message on the 1st', () {
    tearDown(() => monthMessageEnabled = false);
    Future<void> runs(int n, {String month = '2027-04'}) async {
      final log = SunLog([
        for (var i = 0; i < n; i++)
          '$month-${(i + 2).toString().padLeft(2, '0')}|wasmachine',
      ]);
      await log.save();
    }

    test('monthSlotFor: the 1st before 19:00 only', () {
      expect(monthSlotFor(DateTime(2027, 5, 1, 10)), DateTime(2027, 5, 1, 19));
      expect(monthSlotFor(DateTime(2027, 5, 1, 19, 30)), isNull);
      expect(monthSlotFor(DateTime(2027, 5, 2, 10)), isNull);
    });

    test('switch off (1.0): nothing, the plugin untouched', () async {
      await setUpNotifications();
      await runs(9);
      await plan(utrecht(), DateTime(2027, 5, 1, 10));
      expect(scheduled(9), isEmpty);
      expect(cancelled(9), isEmpty);
    });

    test('switch on: the 1st at 19:00, in the month card\'s words', () async {
      monthMessageEnabled = true;
      await setUpNotifications();
      await runs(9);
      await plan(utrecht()..eveningNotification = false,
          DateTime(2027, 5, 1, 10));
      expect(scheduled(9), hasLength(1));
      final args = scheduled(9).single.arguments as Map;
      expect(scheduledAt(scheduled(9).single), startsWith('2027-05-01T19:00'));
      expect(args['title'], S.maandTitel(4));
      expect(args['body'], S.maandBeurten(9, 9, samen: false));
      expect('${args['body']}', isNot(contains('€')));
    });

    test('switch on: under three runs, messages off, or paused: nothing',
        () async {
      monthMessageEnabled = true;
      await setUpNotifications();
      await runs(2);
      await plan(utrecht()..eveningNotification = false,
          DateTime(2027, 5, 1, 10));
      expect(scheduled(9), isEmpty);
      await setUpNotifications();
      await runs(9);
      await plan(
          utrecht()
            ..morningNotification = false
            ..eveningNotification = false,
          DateTime(2027, 5, 1, 10));
      expect(scheduled(9), isEmpty);
      await setUpNotifications();
      await runs(9);
      await plan(
          utrecht()
            ..eveningNotification = false
            ..quietUntil = '2027-05-01',
          DateTime(2027, 5, 1, 10));
      expect(scheduled(9), isEmpty);
    });

    test('a Sunday the 1st: the month, not the Sunday message', () async {
      monthMessageEnabled = true;
      weekMessageEnabled = true;
      addTearDown(() => weekMessageEnabled = false);
      await setUpNotifications();
      await runs(9, month: '2027-07');
      // Sunday 1 August 2027; Tuesday stands out.
      await plan(utrecht(weekMessage: true)..eveningNotification = false,
          DateTime(2027, 8, 1, 10),
          clouds: summer);
      expect(scheduled(9), hasLength(1));
      expect(scheduled(3), isEmpty);
    });
  });

  group('Settings', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      priceFilesUrl = 'https://cdn.example';
    });
    tearDown(() {
      weekMessageEnabled = false;
      priceAlertEnabled = false;
      priceFilesUrl = '';
    });

    Future<void> open(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
    }

    Settings panels() => Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, timersConfirmed: true)
      ..morningNotification = true;

    testWidgets('switches off (1.0): no new rows', (t) async {
      await open(t, panels());
      expect(find.byKey(const ValueKey('week_melding')), findsNothing);
      await open(t, berlin(formula: true)..morningNotification = true);
      expect(find.byKey(const ValueKey('prijs_melding')), findsNothing);
    });

    testWidgets('the Sunday choice: off by default, a tap turns it on',
        (t) async {
      weekMessageEnabled = true;
      final s = panels();
      await open(t, s);
      final row = find.byKey(const ValueKey('week_melding'));
      expect(row, findsOneWidget);
      expect(s.weekMessage, isFalse);
      await t.ensureVisible(row);
      await t.tap(row);
      await t.pumpAndSettle();
      expect(s.weekMessage, isTrue);
    });

    testWidgets('the low-price message: own limit from a list', (t) async {
      priceAlertEnabled = true;
      final s = berlin(formula: true)
        ..priceAlert = false
        ..morningNotification = true;
      await open(t, s);
      final row = find.byKey(const ValueKey('prijs_melding'));
      expect(row, findsOneWidget);
      await t.ensureVisible(row);
      await t.tap(row);
      await t.pumpAndSettle();
      expect(s.priceAlert, isTrue);
      expect(find.text(S.prijsMeldingNegatief), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('prijs_melding_grens')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('prijsgrens_0.1')));
      await t.pumpAndSettle();
      expect(s.priceAlertBelow, 0.1);
      expect(s.priceAlertCurrency, 'EUR');
      expect(find.text(S.prijsMeldingOnder(priceLimitText('EUR', 0.1))),
          findsOneWidget);
    });

    testWidgets('without the own price: only the exchange price', (t) async {
      priceAlertEnabled = true;
      await open(t, berlin()..morningNotification = true);
      expect(find.byKey(const ValueKey('prijs_melding_grens')), findsNothing);
      expect(find.byKey(const ValueKey('prijs_melding_beurs')), findsOneWidget);
      // P062-1: the language's own full stop between the two parts.
      expect(
          find.text('${S.prijsMeldingNegatief}${S.zinPunt}${S.zinTussen}'
              '${S.prijsMeldingEigenPrijs} '
              '(${S.stroomEnPrijs} → ${S.allInTitel})'),
          findsOneWidget);
    });
  });
}
