// Hourly prices with panels: on a sunny day the starts are chosen on the
// own sun and the price of the hour together, the same on every screen.
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/hour_prices.dart';
import 'package:sunmoment/data/plan_anchor_store.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

import 'nep_meldingen.dart';

const _tz = 'Australia/Sydney';
final _day = DateTime(2027, 1, 14);
DateTime _at(int h, [int m = 0, DateTime? day]) {
  final d = day ?? _day;
  return placeToUtc(DateTime(d.year, d.month, d.day, h, m));
}

/// A day with the same part of the clear sky's sun in every hour.
List<WeatherStep> _sky([DateTime? day, double clear = .75]) {
  final d = day ?? _day;
  final from = placeDateUtc(d.year, d.month, d.day);
  final to = placeDateUtc(d.year, d.month, d.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1)))
      () {
        final h = placeFields(t).hour;
        final ghi = max(0.0, sin((h + .5 - 5.5) / 15 * pi)) * 900 * clear;
        return WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: ghi,
            dni: ghi * .5,
            dhi: ghi * .4,
            temperatureC: 22,
            windMs: 2);
      }()
  ];
}

Settings _home(
        {int panels = 4,
        bool dryer = true,
        bool spot = false,
        bool quiet = false,
        bool someoneHome = true}) =>
    Settings(
      placeName: 'Sydney',
      country: Country.world,
      placeCc: 'AU',
      placeAdm: 'AU-NSW',
      placeTz: _tz,
      lat: -33.9,
      lon: 151.2,
      hasPanels: true,
      panels: panels,
      azimuthDeg: 0,
      applianceIds: {'wasmachine', 'vaatwasser', if (dryer) 'wasdroger'},
      contract: const Contract(kind: ContractKind.dynamic),
      dynamicContract: true,
      exportHourly: spot,
      ownTariff: const OwnTariff(price: .30, export: .04, currency: 'AUD'),
      washerTimerKind: TimerKind.readyIn,
      timerMaxAheadHours: 24,
      dryerTimerKind: TimerKind.readyIn,
      dryerMaxAheadHours: 24,
      someoneHome: someoneHome,
    )..quietHours = quiet;

/// The hours of [day], AUD per MWh by the hour of the clock.
List<PriceHour> _hours(double Function(int hour) price, [DateTime? day]) {
  final d = day ?? _day;
  final from = placeDateUtc(d.year, d.month, d.day);
  final n = placeDateUtc(d.year, d.month, d.day + 1).difference(from).inHours;
  return rankHours(DayPrices(
      zone: 'NSW1',
      day: isoDay(d),
      startUtc: from,
      step: const Duration(hours: 1),
      prices: [
        for (var i = 0; i < n; i++)
          price(placeFields(from.add(Duration(hours: i))).hour)
      ]));
}

class _Weather implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      [
        for (var i = 0; i < max(days, 9); i++)
          ..._sky(DateTime(_day.year, _day.month, _day.day + i))
      ];
}

/// Cheap from 9:00 to 12:00, dear at noon and after.
double _morning(int h) => h >= 9 && h < 12
    ? 20
    : h >= 12 && h < 16
        ? 260
        : 180;

DayPlan _plan(Settings s, List<PriceHour>? hours, [DateTime? day]) {
  final d = day ?? _day;
  knownHourPrices = hours == null
      ? null
      : KnownHourPrices(hourlySourceCode(s)!, {isoDay(d): hours});
  return planDay(s, {d: _sky(d)}, d).plan;
}

/// The kWh of [p] in the hours [from] to [to] of the clock.
double _kwhIn(DayPlan p, int from, int to) {
  var sum = 0.0;
  for (final r in p.runs) {
    for (final (i, kw) in runLoadPer5Min(r.appliance).indexed) {
      final h = placeFields(r.startUtc.add(Duration(minutes: 5 * i))).hour;
      if (h >= from && h < to) sum += kw / 12;
    }
  }
  return sum;
}

Map<String, DateTime> _starts(DayPlan p) =>
    {for (final r in p.runs) r.appliance.id: r.startUtc};

void _expectRules(DayPlan p) {
  final by = {for (final r in p.runs) r.appliance.id: r};
  final wash = by['wasmachine'], dry = by['wasdroger'];
  if (wash != null && dry != null) {
    expect(dry.startUtc.isBefore(washerDoneAt(wash)), isFalse);
    expect(dry.startUtc.isAfter(washerDoneAt(wash).add(kMaxWetLaundryWait)),
        isFalse);
  }
  for (var i = 1; i < p.runs.length; i++) {
    expect(p.runs[i].startUtc.isBefore(nextStartAfter(p.runs[i - 1])), isFalse);
  }
}

void main() {
  T at<T>(T Function() f, [int h = 7, int m = 15]) =>
      withClock(Clock.fixed(_at(h, m)), f);
  setUp(() {
    usePlaceZone(_tz);
    nemPricesEnabled = true;
    priceFilesUrl = 'https://example.test';
    keptPlanAnchors = const {};
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    nemPricesEnabled = kNemPrices;
    priceFilesUrl = '';
    knownHourPrices = null;
    keptPlanAnchors = const {};
  });

  test('a cheap morning: the machines go into it', () {
    at(() {
      final s = _home(dryer: false);
      final sun = _plan(s, null);
      final money = _plan(s, _hours(_morning));
      expect(sun.windowStartUtc, isNotNull);
      expect(sun.cheapest, isEmpty);
      expect(money.cheapest, isNotEmpty);
      expect(_kwhIn(money, 9, 12), greaterThan(_kwhIn(sun, 9, 12) + .5));
      _expectRules(money);
    });
  });

  test('hours in which feeding in costs money: the machines go there', () {
    // The same hours for what goes back: below zero from 9:00 to 12:00.
    double below(int h) => h >= 9 && h < 12 ? -150 : 90;
    at(() {
      final s = _home(panels: 10, spot: true, dryer: false);
      final sun = _plan(s, null), money = _plan(s, _hours(below));
      expect(_kwhIn(money, 9, 12), greaterThan(_kwhIn(sun, 9, 12) + .5));
      _expectRules(money);
    });
  });

  test('hours missing, a flat day or another market: the plan of the sun', () {
    at(() {
      final sun = _starts(_plan(_home(), null));
      final all = _hours(_morning);
      expect(_starts(_plan(_home(), all)), isNot(sun));
      expect(_starts(_plan(_home(), all.sublist(0, 18))), sun);
      expect(
          _starts(_plan(
              _home(), [...all.sublist(0, 10), ...all.sublist(11)])),
          sun);
      expect(_starts(_plan(_home(), _hours((_) => 100))), sun);
      knownHourPrices = KnownHourPrices('SA1', {isoDay(_day): all});
      expect(_starts(planDay(_home(), {_day: _sky()}, _day).plan), sun);
    });
  });

  test('prices that change a little keep the times advised before', () {
    final first = at(() => _plan(_home(), _hours(_morning)));
    keptPlanAnchors = {isoDay(_day): PlanAnchor.of(first)!};
    final later = at(
        () => _plan(_home(), _hours((h) => _morning(h) + (h == 10 ? 6 : 0))),
        8);
    expect(_starts(later), _starts(first));
  });

  test('a start that has passed stays, whatever the new prices', () {
    final first = at(() => _plan(_home(), _hours(_morning)));
    final wash = _starts(first)['wasmachine']!;
    keptPlanAnchors = {isoDay(_day): PlanAnchor.of(first)!};
    final h = placeFields(wash).hour + 1;
    // Now the afternoon is the cheap part.
    final later = at(
        () => _plan(_home(), _hours((x) => x >= h + 2 && x < 18 ? 5 : 300)),
        h);
    expect(_starts(later)['wasmachine'], wash);
    for (final r in later.runs) {
      if (_starts(first)[r.appliance.id] == r.startUtc) continue;
      expect(r.startUtc.isBefore(_at(h)), isFalse);
    }
    _expectRules(later);
  });

  test('quiet hours and nobody home hold', () {
    at(() {
      final p = _plan(_home(quiet: true), _hours((h) => h < 9 ? 5 : 200));
      for (final r in p.runs) {
        expect(runTouchesQuiet(p.quiet, r.appliance, r.startUtc), isFalse);
      }
      final sun = _plan(_home(someoneHome: false), null);
      final away = _plan(_home(someoneHome: false), _hours(_morning));
      expect(_starts(away), _starts(sun));
    });
  });

  test('the days the clock changes', () {
    // Sydney 2027: back on 4 April (25 hours), ahead on 3 October (23).
    for (final (day, n) in [
      (DateTime(2027, 4, 4), 25),
      (DateTime(2027, 10, 3), 23)
    ]) {
      withClock(Clock.fixed(_at(7, 15, day)), () {
        final hours = _hours((h) => h >= 14 && h < 17 ? 20 : 220, day);
        expect(hours, hasLength(n));
        final sun = _plan(_home(dryer: false), null, day);
        final p = _plan(_home(dryer: false), hours, day);
        expect(_kwhIn(p, 14, 17), greaterThan(_kwhIn(sun, 14, 17)));
        for (final r in p.runs) {
          expect(placeFields(r.startUtc).day, day.day);
        }
        _expectRules(p);
      });
    }
  });

  /// A file as the mirror makes it, on the market's own time.
  String file(DateTime day, {DateTime? made}) {
    final start = nemMidnightUtc(day);
    return jsonEncode({
      'v': 1,
      'zone': 'NSW1',
      'day': isoDay(day),
      'start': start.toIso8601String().replaceAll('.000Z', 'Z'),
      'step': 30,
      'unit': 'AUD/MWh',
      'p': [
        for (var i = 0; i < 48; i++)
          _morning(placeFields(start.add(Duration(minutes: 30 * i))).hour)
      ],
      'src': 'AEMO (NEMWEB)',
      if (made != null)
        'made': made.toIso8601String().replaceAll('.000Z', 'Z'),
    });
  }

  Future<void> keep({DateTime? made}) async {
    for (var i = -1; i < 2; i++) {
      final d = DateTime(_day.year, _day.month, _day.day + i);
      await PriceFileStore.prefs.write(
          'https://example.test/${PriceZone.nsw1.filePath(isoDay(d))}',
          file(d, made: made));
    }
  }

  test('a button outside the app plans with the prices Today had', () async {
    await withClock(Clock.fixed(_at(7, 15)), () async {
      await keep(made: _at(6));
      final s = _home();
      final today = await storedHourlyDayPrices(s, isoDay(_day));
      expect(today, isNotNull);
      setKnownHourPrices(s, _day, [rankHours(today!), const []]);
      final shown = _starts(planDay(s, {_day: _sky()}, _day).plan);
      final had = knownHourPrices;
      expect(had, isNotNull);
      // The same prices again: nothing is planned anew.
      setKnownHourPrices(s, _day, [rankHours(today), const []]);
      expect(identical(knownHourPrices, had), isTrue);
      knownHourPrices = null;
      final sun = _starts(planDay(s, {_day: _sky()}, _day).plan);
      expect(shown, isNot(sun));
      await loadKnownHourPrices(s);
      expect(_starts(planDay(s, {_day: _sky()}, _day).plan), shown);
      // And the plan made on another core.
      final days = await planDaysInBackground(s, {_day: _sky()}, _day);
      expect(_starts(days.first.plan), shown);
    });
  });

  test('Today and the run in the background give the same starts', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    ensureTzLoaded();
    SharedPreferences.setMockInitialValues({});
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final phone = FakeNotificationStore()..install();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), (_) async => null);
    await Notifications.useTimeZone(_tz);
    final client = priceHttpClient;
    priceHttpClient = () => MockClient((q) async {
          final m = RegExp(r'NSW1/(\d+)-(\d+)-(\d+)\.json').firstMatch(q.url.path);
          if (m == null) return http.Response('', 404);
          final d =
              DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
          return d.isAfter(DateTime(2027, 1, 15))
              ? http.Response('', 404)
              : http.Response(file(d, made: _at(6)), 200);
        });
    resetForecastFetch();
    debugForecastSource = (_) => _Weather();
    addTearDown(() {
      priceHttpClient = client;
      debugForecastSource = null;
      resetForecastFetch();
    });
    await withClock(Clock.fixed(_at(7, 15)), () async {
      final s = _home();
      await s.save();
      await Access.setPurchased(true);
      await runMorningPipeline();
      final kept = PlanAnchorStore.anchorsOf(await PlanAnchorStore.read());
      final sun = _starts(_plan(s, null));
      final money = _starts(_plan(s, _hours(_morning)));
      expect(money, isNot(sun));
      expect(kept[isoDay(_day)]!.starts, money);

      // The test message and a message's button, in a process of its own.
      DateTime? shown(List<PriceHour>? hours) =>
          runViews(_plan(s, hours), _at(7, 15))
              .where((v) => v.applianceId == 'wasmachine')
              .firstOrNull
              ?.shownStartUtc;
      final start = shown(_hours(_morning));
      expect(start, isNot(shown(null)));
      Future<void> newProcess() async {
        await PlanAnchorStore.write('[]');
        keptPlanAnchors = const {};
        knownHourPrices = null;
      }

      await newProcess();
      await Notifications.sendTest(s);
      expect(_starts(planDay(s, {_day: _sky()}, _day).plan), money);
      expect(phone.active, isNotEmpty);
      await newProcess();
      await logRunFromMessage(s, isoDay(_day), 'wasmachine');
      expect((await SunLog.load()).shownStart(_day, 'wasmachine'), start);

      // Today, afresh: no plan or prices kept from the run.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      keptPlanAnchors = const {};
      knownHourPrices = null;
      await s.save();
      await Access.setPurchased(true);
      final c = TodayController(settings: s, weather: _Weather())..start();
      expect(_starts((await c.future).days.first.plan), money);
      c.dispose();
    });
  });

  test('prices forecast more than a day ago do not count', () async {
    await withClock(Clock.fixed(_at(7, 15)), () async {
      await keep(made: _at(6, 0, DateTime(2027, 1, 12)));
      await loadKnownHourPrices(_home());
      expect(knownHourPrices, isNull);
    });
  });

  test('another contract forgets the prices', () async {
    await withClock(Clock.fixed(_at(7, 15)), () async {
      await keep(made: _at(6));
      await loadKnownHourPrices(_home());
      expect(knownHourPrices, isNotNull);
      final one = _home()
        ..dynamicContract = false
        ..contract = const Contract(kind: ContractKind.single);
      await loadKnownHourPrices(one);
      expect(knownHourPrices, isNull);
    });
  });
}
