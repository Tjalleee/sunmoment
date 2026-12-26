// The product decisions on the simulation of 6 November 2026
// (internal notes, weaknesses 1–6 and 8): an
// appliance after the sunny window when the sun still covers 60% of it,
// nudges on the best of the next 7 ÷ rhythm days, overlapping runs that
// share the sun, "bewaar de was" only for 0.2 kWh more, tomorrow's midday
// on hourly prices, the night tariff's message when the timer can be set,
// and Denmark's grid company in its own price zone.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';

const _apps = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];

/// A day of hourly steps with [ac] kW per local hour.
({List<WeatherStep> steps, List<double> ac}) _day(
    DateTime d, double Function(int hour) ac) {
  final steps = [
    for (var h = 0; h < 24; h++)
      WeatherStep(
          startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
          duration: const Duration(hours: 1),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 15,
          windMs: 2),
  ];
  return (steps: steps, ac: [for (var h = 0; h < 24; h++) ac(h)]);
}

/// A narrow window (11:00–13:00, 4.4 kW) and [after] kW from 13:00 to
/// 18:00: just under the window's threshold.
DayPlan _narrow(double after, {bool afterSun = true}) {
  final d = _day(
      DateTime(2026, 6, 16),
      (h) => h == 11 || h == 12
          ? 4.4
          : h >= 13 && h < 18
              ? after
              : h >= 8 && h < 11
                  ? 1.0
                  : 0.0);
  return buildDayPlan(
      steps: d.steps,
      acKw: d.ac,
      appliances: _apps,
      someoneHome: true,
      // Told only when the window starts: nothing runs before it.
      earlyWashNotBefore: const Duration(hours: 11),
      afterSun: afterSun);
}

PriceHour _hour(DateTime wall, double price) {
  final u = placeToUtc(wall);
  return PriceHour(
      startUtc: u,
      endUtc: u.add(const Duration(hours: 1)),
      mean: price,
      rank: PriceRank.normal);
}

/// A day of ranked hours with [price] per local hour.
List<PriceHour> _hours(DateTime d, double Function(int hour) price) {
  final raw = [for (var h = 0; h < 24; h++) _hour(DateTime(d.year, d.month, d.day, h), price(h))];
  final sorted = [for (final h in raw) h.mean]..sort();
  final q = raw.length ~/ 4;
  return [
    for (final h in raw)
      PriceHour(
          startUtc: h.startUtc,
          endUtc: h.endUtc,
          mean: h.mean,
          rank: h.mean <= sorted[q - 1]
              ? PriceRank.cheap
              : h.mean >= sorted[raw.length - q]
                  ? PriceRank.expensive
                  : PriceRank.normal),
  ];
}

/// A clear day with a narrow window: full sun 11:00–13:00, 40% from 13:00
/// to 18:00, 20% else (on the town's clock).
class _NarrowWeather extends FakeWeatherSource {
  _NarrowWeather(DateTime firstDayUtc)
      : super(firstDayUtc: firstDayUtc, cloudFactorPerDay: const [1.0, 1.0]);

  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    final raw = await super
        .forecast(latitude: latitude, longitude: longitude, days: days);
    return [
      for (final s in raw)
        () {
          final h = placeTime(s.startUtc).hour;
          final k = h == 11 || h == 12 ? 1.0 : (h >= 13 && h < 18 ? 0.4 : 0.2);
          return WeatherStep(
              startUtc: s.startUtc,
              duration: s.duration,
              ghi: s.ghi * k,
              dni: s.dni * k,
              dhi: s.dhi * k,
              temperatureC: 12,
              windMs: 3);
        }(),
    ];
  }
}

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    S = const StringsNl();
  });
  tearDown(() => usePlaceZone(null));

  group('1. after the sunny window', () {
    test('the dryer is planned after the window when the sun covers 60%', () {
      final before = _narrow(1.1, afterSun: false);
      expect(before.skipped.keys, contains('wasdroger'));
      final p = _narrow(1.1);
      expect(p.skipped, isEmpty);
      final dryer = p.runs.firstWhere((r) => r.appliance.id == 'wasdroger');
      expect(dryer.startUtc.isBefore(p.windowEndUtc!), isFalse);
      // The washer is done before it (the laundry), the dishwasher's
      // heating is over.
      final washer = p.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      expect(dryer.startUtc.isBefore(washerDoneAt(washer)), isFalse);
      expect(p.afterSun['wasdroger'], greaterThanOrEqualTo(kAfterSunMinShare));
      // a25fix1 (texts-1): the counted share, as "Waarom?" shows it.
      expect(p.afterSunPct('wasdroger'), 90);
      expect(p.afterSunPct('wasmachine'), isNull);
      // The plan saves more, and is in view until the dryer is done.
      expect(p.gainKwh, greaterThan(before.gainKwh + 0.3));
      expect(p.doneByUtc, dryer.endUtc);
      expect(p.windowEndUtc, before.windowEndUtc);
    });

    test('below 60% it stays out, with its line', () {
      final p = _narrow(0.9);
      expect(p.afterSun, isEmpty);
      expect(p.noRoomInSun, ['wasdroger']);
    });

    test('Today, widget, messages and the shared text say it alike', () {
      final p = _narrow(1.1);
      final morning = placeToUtc(DateTime(2026, 6, 16, 7, 30));
      final w = widgetDay(p, DateTime(2026, 6, 16), nowUtc: morning)!;
      final row = w.runs.firstWhere((r) => r.applianceId == 'wasdroger');
      // r5-b (review 5, §3.7): the widget says when it is ready; R5-B
      // (user test): for an appliance without a timer, when it starts.
      expect(row.label,
          'Wasdroger ${S.widgetStart(clockAt(placeToUtc(DateTime(2026, 6, 16, 14, 30))))} (ongeveer\u00A090% zon)');
      expect(w.untilUtc, p.doneByUtc);
      final share = buildShareText(
          plan: p, nowUtc: morning, isToday: true, lowSunLine: '');
      expect(share, contains('Dekt ongeveer\u00A090% met zon.'));
      // A message about the dryer itself (the others are done).
      final late = placeToUtc(DateTime(2026, 6, 16, 14, 0));
      final msg = buildMorningMessage(p, late)!;
      expect(msg.title, contains('Wasdroger'));
      expect(msg.body, contains('Dekt ongeveer\u00A090% met zon.'));
      // The dryer is not over while it may still start, after the window.
      final view = runViews(p, late).firstWhere((v) => v.applianceId == 'wasdroger');
      expect(view.over, isFalse);
    });

    testWidgets('the card on Today says it under the dryer', (t) async {
      // The line itself; with the dryer of 0.8 kW of this day's numbers.
      // With the label's 3.0 kWh (kDryerLabelKwh, decision H1) the
      // dryer of 1.2 kW covers less of this narrow day and may stay out
      // with its own line ('below 60% it stays out').
      dryerLabelKwhEnabled = false;
      addTearDown(() => dryerLabelKwhEnabled = kDryerLabelKwh);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 16, 7))), () async {
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
            settings: Settings(
                placeName: 'Utrecht',
                lat: 52.1,
                lon: 5.1,
                applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
                dryerTimerKind: TimerKind.none,
                timersConfirmed: true),
            weather: _NarrowWeather(DateTime.utc(2026, 6, 16)),
          ),
        ));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        final line = find.byKey(const ValueKey('dekt_wasdroger'));
        expect(line, findsOneWidget);
        // a25fix1 (texts-1): the counted share, as "Waarom?" shows it
        // (the measured shape's share was 70%); 80% before it counted
        // passing clouds ([SunPower.clouds]).
        expect(find.descendant(of: line, matching: find.text('Dekt ongeveer\u00A060% met zon.')),
            findsOneWidget);
        // The washer, in the window, has no such line.
        expect(find.byKey(const ValueKey('dekt_wasmachine')), findsNothing);
        expect(find.textContaining('geen zonnig moment'), findsNothing);
      });
    });

    test('a late washer pushes the dryer after the window, not out', () {
      final p = _narrow(1.1);
      final washer = p.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      // The washer was really started at 12:00 instead of 11:00.
      final started = {'wasmachine': washer.startUtc.add(const Duration(hours: 1))};
      final now = placeToUtc(DateTime(2026, 6, 16, 12, 30));
      final dryer = staggeredRuns(p, now, started: started)
          .firstWhere((l) => l.run.appliance.id == 'wasdroger');
      expect(dryer.over, isFalse);
      expect(dryer.run.startUtc.isBefore(washerDoneAt(PlannedRun(
              appliance: Appliance.washer, startUtc: started['wasmachine']!))),
          isFalse);
    });
  });

  group('2. nudges on the best of the next days', () {
    WeekOutlook week(List<double> kwh) => WeekOutlook(floorKwh: 1, days: [
          for (var i = 0; i < kwh.length; i++)
            DayOutlook(
                day: DateTime(2026, 10, 5 + i),
                index: i,
                hasForecast: true,
                verdict: DayVerdict.zonnig,
                blockKwh: kwh[i]),
        ]);

    test('3 a week compares today and tomorrow only', () {
      expect(nudgeHorizonDays(3), 2);
      expect(nudgeHorizonDays(2), 3);
      // Today is better than tomorrow; three sunnier days come later.
      final w = week([2.0, 1.5, 3.0, 3.0, 3.0, 3.0]);
      expect(worthNudge(w, 0, perWeek: 3, nudgedLastSixDays: 2), isTrue);
      // Tomorrow is better: today waits (one nudge left).
      final w2 = week([2.0, 2.5, 1, 1, 1, 1]);
      expect(worthNudge(w2, 0, perWeek: 3, nudgedLastSixDays: 2), isFalse);
      // 2 a week: three days compete.
      final w3 = week([2.0, 1.0, 2.5, 3, 3, 3]);
      expect(worthNudge(w3, 0, perWeek: 2, nudgedLastSixDays: 1), isFalse);
      expect(worthNudge(w3, 0, perWeek: 2, nudgedLastSixDays: 0), isTrue);
    });
  });

  group('3a. runs that overlap share the sun', () {
    test('the second run counts only the sun the first leaves', () {
      // A balcony-like day: 0.9 kW (0.5 kW over the base load) all day.
      final d = _day(DateTime(2026, 6, 16),
          (h) => h >= 8 && h < 18 ? 0.9 : 0.0);
      final gain = SunGain(SunPower(d.steps, d.ac, 0.4),
          DateTime(2026, 6, 16), _apps);
      final at = placeToUtc(DateTime(2026, 6, 16, 12));
      final washer = PlannedRun(appliance: Appliance.washer, startUtc: _t0);
      final w = PlannedRun(appliance: Appliance.washer, startUtc: at);
      final alone = gain.savedKwh('vaatwasser', at);
      final shared = gain.savedKwh('vaatwasser', at, before: [w]);
      expect(shared, lessThan(alone));
      // A run long done takes nothing.
      expect(gain.savedKwh('vaatwasser', at, before: [washer]), alone);
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at,
          windowEndUtc: at.add(const Duration(hours: 4)),
          maxSurplusKw: 0.5,
          runs: [w, PlannedRun(appliance: Appliance.dishwasher, startUtc: at.add(const Duration(minutes: 30)))],
          gain: gain);
      final indep = gain.savedKwh('wasmachine', at) +
          gain.savedKwh('vaatwasser', at.add(const Duration(minutes: 30)));
      expect(plan.gainKwh, lessThan(indep));
      expect(plan.savedKwhOf('wasmachine', at), gain.savedKwh('wasmachine', at));
    });
  });

  group('3b. "bewaar de was" only for 0.2 kWh more', () {
    DayOutlook day(int i, DayVerdict v, double block, double wash) =>
        DayOutlook(
            day: DateTime(2026, 10, 17 + i),
            index: i,
            hasForecast: true,
            verdict: v,
            blockKwh: block,
            fromUtc: placeToUtc(DateTime(2026, 10, 17 + i, 11)),
            toUtc: placeToUtc(DateTime(2026, 10, 17 + i, 13)),
            washKwh: wash);

    test('a later day that saves less than 0.2 kWh more is not named', () {
      expect(kWaitMinKwh, 0.2);
      final w = WeekOutlook(floorKwh: 0.3, days: [
        day(0, DayVerdict.weinigZon, 0.2, 0.0),
        day(1, DayVerdict.zonnig, 0.9, 0.15),
        day(2, DayVerdict.weinigZon, 0.2, 0.0),
      ]);
      expect(w.bestAfter(0), isNull);
      final w2 = WeekOutlook(floorKwh: 0.3, days: [
        day(0, DayVerdict.weinigZon, 0.2, 0.0),
        day(1, DayVerdict.zonnig, 0.9, kWaitMinKwh),
      ]);
      expect(w2.bestAfter(0)?.index, 1);
    });

    test('what a wash gets: the own sun at its best start', () {
      final d = _day(DateTime(2026, 10, 17),
          (h) => h >= 10 && h < 15 ? 2.5 : 0.0);
      final got = bestWashKwh(d.steps, d.ac, baseKw: 0.4);
      expect(got, greaterThan(0.5));
      expect(got, lessThanOrEqualTo(kWasherRunKwh));
      // A balcony set gives at most its share ([sunShares]).
      expect(bestWashKwh(d.steps, d.ac, baseKw: 0.4, cap: 0.3),
          closeTo(0.3 * kWasherRunKwh, 1e-9));
      final dark = _day(DateTime(2026, 10, 17), (_) => 0.3);
      expect(bestWashKwh(dark.steps, dark.ac, baseKw: 0.4), 0);
    });
  });

  group('3c. hourly prices: tomorrow midday when cheaper', () {
    final today = DateTime(2026, 6, 2);
    final tomorrow = DateTime(2026, 6, 3);
    // Tonight is dear; tomorrow 11–15 is cheap (sun on the grid). Built
    // in each test, on the town's clock.
    List<PriceHour> todayHours() =>
        _hours(today, (h) => h >= 17 && h < 21 ? 200 : 100);

    test('the evening plan waits for tomorrow 11:00', () {
      final a = priceAdvice(
          hours: todayHours(),
          nextHours: _hours(tomorrow, (h) => h >= 11 && h < 15 ? 10 : 90),
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: const [
            Appliance(
                id: 'wasmachine',
                peakKw: 2,
                programDuration: Duration(minutes: 112),
                peakDuration: Duration(minutes: 12),
                timerKind: TimerKind.readyIn,
                maxTimerAhead: Duration(hours: 12)),
          ],
          day: today,
          nowUtc: placeToUtc(DateTime(2026, 6, 2, 20)),
          isToday: true,
          someoneHome: true,
          nextDaytime: true);
      final r = a.cheapest.single;
      expect(placeTime(r.startUtc), DateTime(2026, 6, 3, 11));
      expect(r.nextDay, isTrue);
      expect(r.overnight, isFalse);
      expect(cheapRunWindow(r, S.morgenTijd), 'morgen 11:00–12:50');
      expect(
          S.prijsGoedkoopst('Wasmachine', cheapRunWindow(r, S.morgenTijd),
              nacht: r.overnight),
          'Goedkoopste moment: morgen 11:00–12:50 (Wasmachine)');
    });

    test('a cheaper night still wins, and the dryer stays today', () {
      final night = _hours(tomorrow,
          (h) => h < 7 ? 5 : (h >= 11 && h < 15 ? 10 : 90));
      final hours = todayHours();
      List<CheapRun> cheapest(List<Appliance> apps) => priceAdvice(
              hours: hours,
              nextHours: night,
              plan: const DayPlan(
                  verdict: DayVerdict.weinigZon,
                  windowStartUtc: null,
                  windowEndUtc: null,
                  maxSurplusKw: 0,
                  runs: []),
              appliances: apps,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 6, 2, 20)),
              isToday: true,
              someoneHome: true,
              nextDaytime: true)
          .cheapest;
      final washer = cheapest(const [Appliance.washer]).single;
      expect(washer.overnight, isTrue);
      expect(washer.nextDay, isFalse);
      // The dryer needs someone awake today: never tomorrow's midday.
      for (final r in cheapest(const [Appliance.dryer])) {
        expect(sameDate(placeTime(r.startUtc), today), isTrue);
      }
    });
  });

  group('3d. night tariff: the message when the timer can be set', () {
    // Review 6, §4.7 (R3-D): the dishwasher is the night's first run now
    // (the washing machine is done just before getting up); its "klaar
    // over" timer of 12 hours reaches it from 13:30.
    test('07:30 becomes 13:30, with the timer to set', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
          applianceIds: {'wasmachine', 'vaatwasser'},
          timersConfirmed: true);
      final notify = placeToUtc(DateTime(2026, 11, 16, 7, 30));
      final price = pricePlan(s, DateTime(2026, 11, 16),
          nowUtc: notify, isToday: true)!;
      final plan = pricePlanAsDay(price, s);
      final at = priceMorningAt(plan, notify);
      expect(placeTime(at), DateTime(2026, 11, 16, 13, 30));
      final early = buildPriceMorningMessage(price, plan, notify)!;
      expect(early.body, contains('nog te ver weg')); // update 4 (u4texts)
      final msg = buildPriceMorningMessage(price, plan, at)!;
      expect(msg.body, isNot(contains('te ver')));
      expect(msg.body, contains('Vaatwasser: zet de timer op'));
      // Reachable at the usual time: that time stays.
      final s24 = s..timerMaxAheadHours = 24;
      final p24 = pricePlan(s24, DateTime(2026, 11, 16),
          nowUtc: notify, isToday: true)!;
      expect(priceMorningAt(pricePlanAsDay(p24, s24), notify), notify);
    });
  });

  group('8. Denmark: grid company and price zone', () {
    test('the list gives the zone; the grid company wins over the town', () {
      final list = GridCompany.parseIndex(
          '{"v":1,"companies":[{"id":"5790000705689","name":"Radius Elnet A/S","zones":["DK2"]},'
          '{"id":"5790000611003","name":"N1 A/S","zones":["DK1"]},'
          '{"id":"1","name":"Oud"}]}');
      expect(list[0].zone, 'DK2');
      expect(list[1].zone, 'DK1');
      expect(list[2].zone, isNull);
      final s = Settings(
          country: Country.dk, placeName: 'Aarhus', lat: 56.16, lon: 10.2)
        ..dkGridId = list[0].id
        ..dkGridName = list[0].name
        ..dkGridZone = list[0].zone;
      expect(townZoneFor(s), PriceZone.dk1);
      expect(priceZoneFor(s), PriceZone.dk2);
      final back = Settings.fromJson(s.toJson());
      expect(back.dkGridZone, 'DK2');
      expect(priceZoneFor(back), PriceZone.dk2);
      // Without a zone (an older list): the town, as before.
      s.dkGridZone = null;
      expect(priceZoneFor(s), PriceZone.dk1);
      // A town on the Great Belt with no zone of its own gets the grid
      // company's.
      final mid = Settings(
          country: Country.dk, placeName: 'Ergens', lat: 55.3, lon: 11.0)
        ..dkGridId = list[0].id
        ..dkGridZone = 'DK2';
      expect(townZoneFor(mid), isNull);
      expect(priceZoneFor(mid), PriceZone.dk2);
      expect(S.netbedrijfAndereZone(oost: true), contains('Oost-Denemarken (DK2)'));
    });
  });
}

final _t0 = DateTime.utc(2026, 6, 16, 4);
