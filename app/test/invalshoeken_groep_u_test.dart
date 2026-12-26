// Cycle 3, group U (angles 201–210: storytelling and comprehension),
// 17 November 2026: internal notes. Read
// with the launch switches as config.dart has them (decision G1).
//
// Failed before the fixes:
// 207/209: a grey day with cheap hours still to come said, in bold,
//     "Vandaag geen goed moment voor grote apparaten." right above the
//     cheap hours and above the plan's rows on those hours; and a third
//     moment ("Moet het vandaag? 11:00–13:00.") beside them.
// 204/209: that line named cheap hours that were over already ("Goedkoop:
//     00:00–07:00, 23:00–07:00" at nine in the morning).
// 207: the text shared with a housemate began with "geen goed moment"
//     above the cheap hours too.
// 202/206: in a morning message with more than one run, "Zet je hem
//     later? …" stood under the last run's line, while it is about the
//     first: "hem" read as the dryer.
// The rest (201, 203, 205, 208, 210): guards, see the doc.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_u_test.dart
import 'package:sunmoment/config.dart';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show kAwakeFromHour;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';

const _ams = 'Europe/Amsterdam';
const _cph = 'Europe/Copenhagen';
const _dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

Settings _utrecht({Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'})
  ..contract = contract;

Settings _aarhus() => Settings(
    country: Country.dk,
    language: AppLanguage.nl,
    placeName: 'Aarhus',
    lat: 56.1,
    lon: 10.2,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'})
  ..dynamicContract = true;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

/// The mirror's price file for [day] in zone DK1, from hourly [means].
String _priceFile(List<double> means, String day) {
  final d = DateTime.parse(day);
  return jsonEncode({
    'v': 1,
    'zone': 'DK1',
    'day': day,
    'start': placeToUtc(DateTime(d.year, d.month, d.day)).toIso8601String(),
    'step': 15,
    'p': [for (final m in means) ...List.filled(4, m)],
  });
}

/// Night cheap, evening (17–21) dear: at 09:40 no cheap hour is left.
final _nightCheap = <double>[
  for (var h = 0; h < 24; h++)
    h < 6
        ? 60 + h.toDouble()
        : h >= 17 && h < 21
            ? 200
            : 100 + h.toDouble(),
];

/// Cheap from 11:00 to 15:00.
final _noonCheap = <double>[
  for (var h = 0; h < 24; h++)
    h >= 11 && h < 15
        ? 5
        : h >= 17 && h < 21
            ? 200
            : h < 6
                ? 70
                : 110,
];

/// Everything Today says at [local] in [zone], as one text.
Future<String> _today(WidgetTester t, Settings s, DateTime local,
    List<double> clouds,
    {String zone = _ams, List<double>? prices}) async {
  usePlaceZone(zone);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  if (prices != null) {
    priceFilesUrl = 'https://cdn.example';
    priceHttpClient = () => MockClient((req) async {
          final m = RegExp(r'(\d{4}-\d{2}-\d{2})\.json')
              .firstMatch(req.url.path);
          return m == null
              ? http.Response('', 404)
              : http.Response(_priceFile(prices, m.group(1)!), 200);
        });
  }
  return withClock(Clock.fixed(placeToUtc(local)), () async {
    await Access.startTrialIfNeeded();
    await t.pumpWidget(_app(TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(local.year, local.month, local.day),
            cloudFactorPerDay: clouds))));
    for (var i = 0; i < 14; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    return t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
        .join('\n');
  });
}

/// A clear June day: 4 kW from 10:00 to 16:00, 1 kW around it.
DayPlan _sunny(List<Appliance> apps) {
  final d = DateTime(2026, 6, 16);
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
  final ac = [
    for (var h = 0; h < 24; h++)
      h >= 10 && h < 16
          ? 4.0
          : h >= 8 && h < 18
              ? 1.0
              : 0.0
  ];
  return buildDayPlan(
      steps: steps, acKw: ac, appliances: apps, someoneHome: true);
}

const _grey = [0.1, 0.1, 0.1, 0.1, 0.1];

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() {
    usePlaceZone(_ams);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
  });

  group('207/209 a grey day with cheap hours: one story, not three', () {
    final no = S.geenGoedMoment(isToday: true);

    testWidgets('(fix) fixed cheap hours tonight: the head names them, not '
        '"geen goed moment", and no second moment beside the plan',
        (t) async {
      final text = await _today(t, _utrecht(contract: _dayNight),
          DateTime(2026, 11, 18, 9), _grey);
      expect(text, isNot(contains(no)));
      // Group A (24 Dec 2026): hours that begin in the night are
      // "Vannacht goedkoop", as the head without panels says them.
      expect(text, contains('Vannacht goedkoop: 23:00–07:00.'));
      // 23.13.1: a screen reader hears "van 23:00 tot 07:00", no dash.
      final label = t
          .widgetList<Semantics>(find.byType(Semantics))
          .map((w) => w.properties.label ?? '')
          .firstWhere((l) => l.startsWith('Vannacht goedkoop'));
      expect(label, contains(S.tijdVanTot('23:00', '07:00')));
      expect(label, isNot(contains('–')));
      // The plan's rows on those hours stand under it.
      expect(text, contains(S.bandDal));
      expect(text, contains('Start rond 23:00'));
      // Not a third moment (the least grey two hours) next to them.
      expect(text, isNot(contains('Moet het vandaag?')));
      // Said once: not also "Weinig zon vandaag. Goedkoop: …" under it.
      expect(text, isNot(contains('Weinig zon vandaag.')));
    });

    testWidgets('(fix) late in the evening, inside the cheap hours: still '
        'no "geen goed moment"', (t) async {
      final text = await _today(t, _utrecht(contract: _dayNight),
          DateTime(2026, 11, 18, 23, 30), _grey);
      expect(text, isNot(contains(no)));
      // Group P (round 4, P9): what is left of it, from now.
      expect(text, contains('Vannacht goedkoop: 23:30–07:00.'));
    });

    testWidgets('(fix) hourly prices with cheap hours to come: the same',
        (t) async {
      final text = await _today(
          t, _aarhus(), DateTime(2026, 11, 3, 9, 40), const [0.05, 0.05, 0.05],
          zone: _cph, prices: _noonCheap);
      expect(text, isNot(contains(no)));
      expect(text, contains('Vandaag goedkoop: 11:00–15:00.'));
      expect(text, isNot(contains('Moet het vandaag?')));
    });

    testWidgets('quiet hours on: the night is not for the plan, so the '
        'least grey moment stays', (t) async {
      // u2plan (D56): quiet hours 22-07 cover the cheap night, so it is no
      // head either (before: named, while the plan avoided it).
      final s = _utrecht(contract: _dayNight)..quietHours = true;
      final text = await _today(t, s, DateTime(2026, 11, 18, 9), _grey);
      expect(text, isNot(contains('Vandaag goedkoop: 23:00–07:00.')));
      expect(text, contains('Moet het vandaag?'));
    });

    testWidgets('guard: hourly prices without a cheap hour left keep the '
        'honest "geen goed moment" above "Minst duur" (kernflow B7)',
        (t) async {
      final text = await _today(
          t, _aarhus(), DateTime(2026, 11, 3, 9, 40), const [0.05, 0.05, 0.05],
          zone: _cph, prices: _nightCheap);
      expect(text, contains(no));
      expect(text, contains(S.minstDuur));
      expect(text, isNot(contains('goedkoop:')));
    });

    testWidgets('guard: no price contract: the grey advice as it was',
        (t) async {
      final text =
          await _today(t, _utrecht(), DateTime(2026, 11, 18, 10), _grey);
      expect(text, contains(no));
      expect(text, contains('Moet het vandaag? 11:00\u2060–\u206013:00.'));
      expect(text, isNot(contains('goedkoop:')));
    });

    testWidgets('guard: a weekend that is cheap all day says nothing about '
        'cheap hours (the time makes no difference to the price)',
        (t) async {
      final text = await _today(t, _utrecht(contract: _dayNight),
          DateTime(2026, 11, 21, 10), _grey);
      expect(text, contains(no));
      expect(text, isNot(contains('goedkoop:')));
    });

    test('(fix) shared with a housemate: the cheap hours without "geen goed '
        'moment" above them', () {
      const grey = DayPlan(
          verdict: DayVerdict.weinigZon,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 0,
          runs: []);
      final line = S.weinigZonGoedkoop('23:00–07:00', isToday: true);
      final t = buildShareText(
          plan: grey,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          isToday: true,
          lowSunLine: line,
          cheapHours: true,
          roofTz: _ams);
      expect(t, startsWith(line));
      expect(t, isNot(contains(S.geenGoedMoment(isToday: true))));
      expect(t, endsWith(S.deelVoet));
      // Any other grey day: as it was.
      final u = buildShareText(
          plan: grey,
          nowUtc: DateTime.utc(2026, 11, 18, 8),
          isToday: true,
          lowSunLine: 'Bewaar de was tot donderdag.',
          roofTz: _ams);
      expect(u, startsWith(S.geenGoedMoment(isToday: true)));
    });
  });

  group('207/210 the one first-week message on a grey day', () {
    // Wednesday 18 November 2026, grey, and no better day in sight.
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
    // Late: on the town's clock set by setUp, not the phone's.
    late final at = placeToUtc(DateTime(2026, 11, 18, 7, 30));

    test('(fix) fixed cheap hours tonight: the message names them, not '
        '"geen goed moment" and "bewaar de was"', () {
      final m = firstWeekGreyMessage(
          _utrecht(contract: _dayNight), week, 0, at,
          day: day);
      expect(m.title, 'Vandaag goedkoop: 23:00–07:00');
      expect(m.body, S.tikVoorPlan.trim());
    });

    test('no price contract, or the night ruled out: as it was', () {
      for (final s in [
        _utrecht(),
        _utrecht(contract: _dayNight)..quietHours = true,
      ]) {
        final m = firstWeekGreyMessage(s, week, 0, at, day: day);
        expect(m.title, S.geenGoedMoment(isToday: true));
        expect(m.body, S.bewaarDeWas);
      }
    });

    test('a Saturday that is cheap all day: as it was', () {
      final sat = DateTime(2026, 11, 21);
      final m = firstWeekGreyMessage(_utrecht(contract: _dayNight), week, 0,
          placeToUtc(DateTime(2026, 11, 21, 7, 30)),
          day: sat);
      expect(m.title, S.geenGoedMoment(isToday: true));
    });
  });

  group('207 the widget on a grey day with cheap hours', () {
    final wall = DateTime(2026, 11, 18, 10);

    /// What the widget stores for today at [wall], grey from yesterday on.
    Future<Map<String, Object?>> widget(Settings s) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      return withClock(Clock.fixed(placeToUtc(wall)), () async {
        await Access.startTrialIfNeeded();
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day - 1),
                cloudFactorPerDay: List.filled(5, 0.05))
            .forecast(latitude: s.lat, longitude: s.lon, days: 5);
        await ForecastCache(
                fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
            .save();
        await syncWidgetForTest(s, groupByLocalDay(steps), wall);
        final p = await SharedPreferences.getInstance();
        return {for (final k in p.getKeys()) k: p.get(k)};
      });
    }

    test('(fix) the line under "Weinig zon vandaag" is the cheapest moment, '
        'not "wait" or "then mostly on grid power"', () async {
      final p = await widget(_utrecht(contract: _dayNight));
      expect(p['zn_today_head_on_day'], S.widgetWeinigZon(isToday: true));
      expect(p['zn_today_note'] as String, startsWith('Goedkoopste moment'));
      expect(p['zn_today_note'] as String, contains('23:00'));
      printOnFailure('${p['zn_today_note']}');
      expect(p['zn_today_note'],
          'Goedkoopste moment: 23:00–01:30 (Vaatwasser) · Wasmachine klaar 05:50');
      // Said once: not again on the extra line of the larger sizes.
      expect(p['zn_today_extra_on_day'], '');
    });

    test('guard: no price contract: the grey advice as it was', () async {
      final p = await widget(_utrecht());
      expect(p['zn_today_note'] as String,
          isNot(startsWith('Goedkoopste moment')));
      expect(p['zn_today_extra_on_day'], '');
    });
  });

  group('204/209 cheap hours that are over are not named', () {
    String? line(DateTime local, {int tab = 0}) => withClock(
        Clock.fixed(placeToUtc(local)),
        () => greyCheapLine(_utrecht(contract: _dayNight), tab));

    test('(fix) at 09:00 the night that is over is gone', () {
      expect(line(DateTime(2026, 11, 18, 9)),
          S.weinigZonGoedkoop('23:00–07:00', isToday: true));
    });

    test('at 06:00 the rest of this night still counts', () {
      expect(line(DateTime(2026, 11, 18, 6)),
          // Group P (round 4, P9): what is left of it, from now.
          S.weinigZonGoedkoop('06:00–07:00, 23:00–07:00', isToday: true));
    });

    // update 4 (u4today, a50 #6): read today, tomorrow's 00:00–07:00 is
    // tonight, which Morgen's plan does not use (its rows are the night
    // after).
    test('tomorrow: its cheap hours of the night after', () {
      expect(line(DateTime(2026, 11, 18, 9), tab: 1),
          S.weinigZonGoedkoop('23:00–07:00', isToday: false));
    });

    test('the windows alone, for the head of the day', () {
      withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 9))), () {
        expect(greyCheapWindows(_utrecht(contract: _dayNight), 0),
            '23:00–07:00');
        expect(greyCheapWindows(_utrecht(), 0), isNull);
      });
    });
  });

  group('209 common sense: laundry does not lie wet all night', () {
    // Cheap from 23:00 to 07:00 (a common day/night tariff).
    const tariff = TariffSchedule(
        blocks: [HourBlock(23 * 60, 24 * 60), HourBlock(0, 7 * 60)]);
    final day = DateTime(2027, 6, 15); // a Tuesday
    // Late: on the town's clock set by setUp, not the phone's.
    late final evening = placeToUtc(DateTime(2027, 6, 15, 20));
    Appliance timer(Appliance base) => Appliance(
        id: base.id,
        peakKw: base.peakKw,
        programDuration: base.programDuration,
        peakDuration: base.peakDuration,
        timerKind: TimerKind.readyIn,
        maxTimerAhead: const Duration(hours: 24),
        timerStep: const Duration(minutes: 30));
    final washer = timer(Appliance.washer);
    final dish = timer(Appliance.dishwasher);

    /// When the washing machine is done, in minutes after midnight.
    int washerDone(List<Appliance> apps) {
      final td = planTariffDay(tariff, day,
          nowUtc: evening, appliances: apps, someoneHome: true);
      final r =
          td.runs.firstWhere((r) => r.applianceIds.contains(washer.id));
      expect(tariff.bandAt(placeTime(r.startUtc)).cheap, isTrue);
      final end = placeTime(r.startUtc.add(washer.programDuration));
      return end.hour * 60 + end.minute;
    }

    test('(fix) a dryer in the house that gets no run in the night: the '
        'washing machine is still done just before getting up', () {
      // The dryer is switched on by hand, while someone is up: it has no
      // moment in a cheap night, so nothing waits for the laundry. Before,
      // owning a dryer was enough to have the wash done at about 01:00.
      final td = planTariffDay(tariff, day,
          nowUtc: evening,
          appliances: [washer, dish, Appliance.dryer],
          someoneHome: true);
      expect(td.runs.any((r) => r.applianceIds.contains(Appliance.dryer.id)),
          isFalse);
      final done = washerDone([washer, dish, Appliance.dryer]);
      expect(done, lessThanOrEqualTo(kAwakeFromHour * 60));
      expect(done, greaterThanOrEqualTo(5 * 60),
          reason: 'was done at about 01:00 and lay wet until the morning');
      // The same as in a house without a dryer.
      expect(done, washerDone([washer, dish]));
    });

    test('guard: a dryer that does run after the washing machine keeps '
        'the wash early', () {
      // A dryer with a timer (it may run in the night): it waits for the
      // laundry, so the washing machine goes first.
      final dryer = timer(Appliance.dryer);
      final td = planTariffDay(tariff, day,
          nowUtc: evening, appliances: [washer, dryer], someoneHome: true);
      final w = td.runs.firstWhere((r) => r.applianceIds.contains(washer.id));
      final d = td.runs.firstWhere((r) => r.applianceIds.contains(dryer.id));
      expect(d.startUtc.isBefore(w.startUtc.add(washer.programDuration)),
          isFalse);
      expect(placeTime(w.startUtc).hour, 23);
    });
  });

  group('202/206 the morning message reads right without the app', () {
    final all = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];
    // Late: on the town's clock set by setUp, not the phone's.
    late final morning = placeToUtc(DateTime(2026, 6, 16, 7, 30));

    for (final l in AppLanguage.values) {
      test('(fix) ${l.name}: "set it later?" stands with the run it is '
          'about, not under another appliance', () {
        useLanguage(l);
        final plan = _sunny(all);
        final m = buildMorningMessage(plan, morning)!;
        final lines =
            morningBodyWithPlan(m.body, plan, morning).split('\n');
        final first = runViews(plan, morning).first;
        expect(first.applianceId, 'wasmachine');
        final later = S.meldingLaterKlaar(clockAt(first.readyUtc));
        // The title is the washing machine's act; the first line of the
        // text its clock time. The line about setting it later follows.
        expect(m.title, contains(S.applianceName('wasmachine')));
        expect(lines.indexOf(later), 1, reason: lines.join(' | '));
        // The other appliances after it, the way to the plan last.
        expect(lines[2], contains(S.applianceName('vaatwasser')));
        expect(lines[3], contains(S.applianceName('wasdroger')));
        expect(lines.last, S.tikVoorPlan.trim());
      });
    }

    test('(fix) the timer in hours is the second run: the line follows '
        'that run, before the third', () {
      DateTime at(int h) => placeToUtc(DateTime(2026, 6, 16, h));
      // The dryer first (no timer: a clock time), then the dishwasher (a
      // timer in hours), then an appliance of one's own without a timer.
      const own = Appliance(
          id: 'eigen',
          peakKw: 1,
          programDuration: Duration(minutes: 60),
          peakDuration: Duration(minutes: 60));
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: at(10),
          windowEndUtc: at(17),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(appliance: Appliance.dryer, startUtc: at(10)),
            PlannedRun(appliance: Appliance.dishwasher, startUtc: at(12)),
            PlannedRun(appliance: own, startUtc: at(15)),
          ]);
      final views = runViews(plan, morning);
      final rel = views.firstWhere(isRelativeAct);
      expect(rel.applianceId, 'vaatwasser');
      final m = buildMorningMessage(plan, morning)!;
      final lines = morningBodyWithPlan(m.body, plan, morning).split('\n');
      // update 4 (a50 #9): the dishwasher's timer leads, as Today's head
      // (the dryer has no timer); its "later" line stands right under it.
      expect(m.title, startsWith('Vaatwasser: '));
      expect(lines[1], S.meldingLaterKlaar(clockAt(rel.readyUtc)));
      expect(lines[2], startsWith('Wasdroger: '));
      expect(lines.last, S.tikVoorPlan.trim());
    });

    test('one run: unchanged', () {
      final plan = _sunny([Appliance.washer]);
      final m = buildMorningMessage(plan, morning)!;
      final first = runViews(plan, morning).first;
      expect(
          morningBodyWithPlan(m.body, plan, morning),
          '${m.body}\n'
          '${S.meldingLaterKlaar(clockAt(first.readyUtc))}');
    });

    test('206 the whole act is in the message: appliance, what to set, '
        'when it is done, and why', () {
      final plan = _sunny(all);
      final m = buildMorningMessage(plan, morning)!;
      expect(m.title, matches(RegExp(r'^Wasmachine: zet de timer op [\d,]+\s*uur$')));
      expect(m.body, contains(RegExp(r'Klaar rond \d\d:\d\d\.')));
      expect(m.body, contains(RegExp(r'Zon \d\d:\d\d–\d\d:\d\d\.')));
    });
  });

  group('205/210 guards: doing nothing, and the first week', () {
    testWidgets('205 a sunny day that passed without a tap: said plainly, '
        'no reproach, nothing to make up for', (t) async {
      final text = await _today(
          t, _utrecht(), DateTime(2027, 5, 18, 20), const [1, 1, 1, 1, 1]);
      expect(text, contains(S.statusVoorbij));
      expect(text, contains(S.momentVoorbij));
      expect(text.toLowerCase(),
          isNot(contains(RegExp(r'gemist|helaas|jammer|vergeten|mis je'))));
      expect(text, isNot(contains('!')));
    });

    testWidgets('210 the first week without a single tap: one explanation '
        'that stays the week and then goes, the trial counting down, and '
        'every day one sentence about today', (t) async {
      usePlaceZone(_ams);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      t.view.physicalSize = const Size(1080, 12000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = _utrecht();
      // Day 1 (the evening of the setup) grey, day 3 sunny, day 9 sunny.
      const clouds = [0.1, 0.1, 1.0, 1.0, 0.5, 0.1, 1.0, 1.0, 1.0, 0.5, 0.5, 0.1, 0.1];
      final seen = <int, String>{};
      for (final d in [0, 2, 8]) {
        final local = DateTime(2027, 4, 12 + d, d == 0 ? 19 : 9);
        await withClock(Clock.fixed(placeToUtc(local)), () async {
          if (d == 0) await Access.startTrialIfNeeded();
          await t.pumpWidget(_app(TodayScreen(
              key: UniqueKey(),
              settings: s,
              weather: FakeWeatherSource(
                  firstDayUtc:
                      DateTime.utc(local.year, local.month, local.day),
                  cloudFactorPerDay: clouds.sublist(d, d + 5)))));
          for (var i = 0; i < 14; i++) {
            await t.runAsync(() =>
                Future<void>.delayed(const Duration(milliseconds: 30)));
            await t.pump(const Duration(milliseconds: 50));
          }
          seen[d] = t
              .widgetList<Text>(find.byType(Text))
              .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
              .join('\n');
        });
      }
      final how = S.eersteWeek(panelen: true);
      // Day 1: what the app does, what it can bring, and today's advice.
      // Group P (round 4, P10): a grey evening has no "Timer gezet"
      // button, so the hint leaves it out.
      expect(seen[0], contains(S.eersteWeek(panelen: true, knop: false)));
      expect(seen[0], isNot(contains(how)));
      expect(seen[0], contains('Wacht tot woensdag.'));
      expect(seen[0], contains('Nog 21 dagen gratis'));
      // Day 3, the first sunny day: the act itself.
      expect(seen[2], contains(RegExp(r'Wasmachine: zet de timer op \d+\s*uur\.')));
      expect(seen[2], contains(how));
      expect(seen[2], contains('Nog 19 dagen gratis'));
      // Day 9: the explanation is gone by itself; the act stays.
      expect(seen[8], isNot(contains(how)));
      expect(seen[8], contains(RegExp(r'Wasmachine: zet de timer op \d+\s*uur\.')));
      // Owner, 28 November 2026 (internal notes): the trial counts
      // calendar days on Android too, so grey days change nothing. Before,
      // a25fix3 (access-1) pinned the extension here ("1 van de 14 dagen
      // geteld").
      expect(seen[8], contains('Nog 13 dagen gratis'));
      expect(seen[8], isNot(contains('van de 14 dagen geteld')));
    });
  });

  group('208 guard: one word per kind of doubt', () {
    // Dutch: "waarschijnlijk" for what the forecast says, "nog onzeker"
    // for days far ahead, "misschien" only where the app cannot know (the
    // message set ahead from an old forecast), "ongeveer"/"schatting" for
    // numbers. No fourth word for the same thing.
    final nl = File('lib/l10n/strings_nl.dart').readAsStringSync();

    test('no stray synonyms in Dutch', () {
      for (final w in ['wellicht', 'vermoedelijk', 'mogelijk dat', 'denkelijk', 'eventueel', 'circa', 'grofweg']) {
        expect(nl.toLowerCase(), isNot(contains(w)), reason: w);
      }
      // "±" only in a code comment, never in a text (word list).
      for (final line in nl.split('\n')) {
        if (line.contains('±')) {
          expect(line.trimLeft(), startsWith('//'), reason: line);
        }
      }
    });

    test('"misschien" only for the message from an old forecast', () {
      expect(S.vooruitTitel, 'Vandaag misschien zon');
      final lines = [
        for (final l in nl.split('\n'))
          if (l.toLowerCase().contains('misschien') &&
              !l.trimLeft().startsWith('//'))
            l,
      ];
      // That title, and one sentence of advice in the heat-pump help.
      expect(lines.length, 2, reason: lines.join('\n'));
    });
  });
}
