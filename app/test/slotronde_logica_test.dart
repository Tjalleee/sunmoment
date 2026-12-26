// Final round before the freeze (18 November 2026), SLOT-LOGICA: the last
// walk through the logic and the small open items of
// internal notes §12 and the group docs' "open"
// sections. Each "(fix)" test failed before its fix.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/slotronde_logica_test.dart
import 'package:sunmoment/config.dart';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_text.dart';

const _ams = 'Europe/Amsterdam';
const _ids = {'wasmachine', 'vaatwasser', 'wasdroger'};

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: _ids);

/// A clear forecast for [day] and the day after, per local day.
Future<Map<DateTime, List<WeatherStep>>> _clear(Settings s, DateTime day) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
          cloudFactorPerDay: const [1, 1, 1, 1])
      .forecast(latitude: s.lat, longitude: s.lon, days: 4);
  return groupByLocalDay(steps);
}

/// Today for [s] at [local] on a clear day; [body] runs with that clock.
Future<void> _today(WidgetTester t, Settings s, DateTime local,
    Future<void> Function() body,
    {List<double> clouds = const [1, 1, 1], String zone = _ams}) async {
  usePlaceZone(zone);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await withClock(Clock.fixed(placeToUtc(local)), () async {
    await Access.startTrialIfNeeded();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(local.year, local.month, local.day),
              cloudFactorPerDay: clouds)),
    ));
    await _settle(t);
    await body();
  });
}

/// The price mirror: every day the same hourly means (EUR per MWh).
void _prices(List<double> means, {String zone = 'DE'}) {
  priceFilesUrl = 'https://cdn.example';
  priceHttpClient = () => MockClient((req) async {
        final m =
            RegExp(r'(\d{4}-\d{2}-\d{2})\.json').firstMatch(req.url.path);
        if (m == null) return http.Response('', 404);
        final d = DateTime.parse(m.group(1)!);
        return http.Response(
            jsonEncode({
              'v': 1,
              'zone': zone,
              'day': m.group(1),
              'start': placeToUtc(DateTime(d.year, d.month, d.day))
                  .toIso8601String(),
              'step': 60,
              'p': means,
            }),
            200);
      });
  addTearDown(() => priceFilesUrl = '');
}

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .join('\n');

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
  tearDown(() => usePlaceZone(null));

  group('L5: the dryer that waits for someone to come home', () {
    final day = DateTime(2026, 6, 16);

    test('(fix) its "Waarom?" does not say it waits for another appliance '
        'to heat up; the line about nobody home says why', () async {
      // No washing machine: the dryer waits for nothing but the people.
      final s = _utrecht()
        ..applianceIds = {'vaatwasser', 'wasdroger'}
        ..someoneHome = false
        ..homecomingHour = 15;
      final plan = planDay(s, await _clear(s, day), day).plan;
      final dryer =
          plan.runs.firstWhere((r) => r.appliance.id == 'wasdroger');
      // The plan puts it at the homecoming (buildDayPlan, homeAt).
      expect(clockAt(dryer.startUtc), '15:00');
      final now = placeToUtc(DateTime(2026, 6, 16, 7));
      final view =
          runViews(plan, now).firstWhere((v) => v.applianceId == 'wasdroger');
      final why = sunRunWhy(
          plan: plan, view: view, settings: s, nowUtc: now, steps: const []);
      final text = why.lines.map((l) => l.text).join('\n');
      expect(text, isNot(contains(S.regelNaElkaar)));
      expect(text, contains(S.regelThuis(thuis: false)));
    });

    test('guard: the dryer that waits for the washing machine says so',
        () async {
      // Wholly on the sun: below that the line about the window comes first.
      debugNoClouds = true;
      addTearDown(() => debugNoClouds = false);
      final s = _utrecht()
        ..someoneHome = false
        ..homecomingHour = 15;
      final plan = planDay(s, await _clear(s, day), day).plan;
      final now = placeToUtc(DateTime(2026, 6, 16, 7));
      final view =
          runViews(plan, now).firstWhere((v) => v.applianceId == 'wasdroger');
      final why = sunRunWhy(
          plan: plan, view: view, settings: s, nowUtc: now, steps: const []);
      expect(why.lines.map((l) => l.text), contains(S.regelNaWas));
    });

    test('guard: with someone home the dishwasher after the washing machine '
        'keeps "nooit tegelijk"', () async {
      final s = _utrecht();
      final plan = planDay(s, await _clear(s, day), day).plan;
      final now = placeToUtc(DateTime(2026, 6, 16, 7));
      final view =
          runViews(plan, now).firstWhere((v) => v.applianceId == 'vaatwasser');
      final why = sunRunWhy(
          plan: plan, view: view, settings: s, nowUtc: now, steps: const []);
      expect(why.lines.map((l) => l.text), contains(S.regelNaElkaar));
    });
  });

  group('L4: the amount of a run and the price in its "Waarom?"', () {
    // 3 November 2026: 02:00–03:00 free on the exchange, 03:00–04:00 dear.
    // The washing machine heats first: most of its kWh fall in the first
    // hour, so the mean per minute is not what the run pays per kWh.
    List<PriceHour> hoursOf() => [
      for (var h = 0; h < 24; h++)
        PriceHour(
            startUtc: placeToUtc(DateTime(2026, 11, 3, h)),
            endUtc: placeToUtc(DateTime(2026, 11, 3, h + 1)),
            mean: h == 2 ? 0 : (h == 3 ? 200 : 100),
            rank: h == 2
                ? PriceRank.cheap
                : (h == 3 ? PriceRank.expensive : PriceRank.normal)),
    ];
    const f = AllInFormula(
        taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 19, currency: 'EUR');

    test('(fix) kWh × price in "Waarom?" is the amount the row shows', () {
      usePlaceZone('Europe/Berlin');
      final hours = hoursOf();
      final de = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          allInFormula: f)
        ..dynamicContract = true;
      final start = placeToUtc(DateTime(2026, 11, 3, 2));
      final kwh = de.planContext().runKwh('wasmachine');
      // The row's amount (today/tariff_day.dart).
      final cost = allInRunCost('wasmachine', start,
          Appliance.washer.programDuration, kwh, hours, f)!;
      final perMinute = allInMean(hours, f,
          weight: (h) => runOverlapMinutes(
              h, start, start.add(Appliance.washer.programDuration)))!;
      // The case: the two weighings differ by more than a cent.
      expect((cost / kwh - perMinute).abs(), greaterThan(0.01));
      final why = priceRunWhy(
          settings: de,
          appliance: Appliance.washer,
          startUtc: start,
          nowUtc: placeToUtc(DateTime(2026, 11, 3, 1)),
          isToday: true,
          hours: hours);
      final text = why.lines.map((l) => l.text).join('\n');
      expect(why.lines.first.text, contains(perKwhText('EUR', cost / kwh)));
      expect(why.lines.first.text,
          isNot(contains(perKwhText('EUR', perMinute))));
      // P052-2: the sum itself (kWh × price = the row's amount), right
      // under the price, instead of only the kWh.
      expect(why.lines[1].sum, isTrue);
      expect(why.lines[1].text, kwhTimes(kwh, 'EUR', cost / kwh, cost));
      expect(text, isNot(contains(S.waaromGebruikt(S.approxKwh(whyKwh(kwh))))));
    });

    test('guard: without the own formula no kWh line (no amount on the row)',
        () {
      usePlaceZone('Europe/Berlin');
      final hours = hoursOf();
      final de = Settings(
          country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4)
        ..dynamicContract = true;
      final why = priceRunWhy(
          settings: de,
          appliance: Appliance.washer,
          startUtc: placeToUtc(DateTime(2026, 11, 3, 2)),
          nowUtc: placeToUtc(DateTime(2026, 11, 3, 1)),
          isToday: true,
          hours: hours);
      expect(
          why.lines.map((l) => l.text).join('\n'),
          isNot(contains(S.waaromGebruikt(S.approxKwh(
              whyKwh(de.planContext().runKwh('wasmachine')))))));
    });
  });

  group('L8: a battery reading from yesterday evening, with a heat pump', () {
    BatteryDayInput input(DateTime day, double heatingKw) => (
          day: day,
          steps: [
            for (var h = 0; h < 24; h++)
              WeatherStep(
                  startUtc:
                      placeToUtc(DateTime(day.year, day.month, day.day, h)),
                  duration: const Duration(hours: 1),
                  ghi: 0,
                  dni: 0,
                  dhi: 0,
                  temperatureC: 2,
                  windMs: 2),
          ],
          acKw: List.filled(24, 0.0),
          plan: DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: const [],
              heatingKw: heatingKw),
          someoneHome: true, homeEvening: true,
        );
    const b = Battery(capacityKwh: 10, usablePct: 100, powerKw: 5);
    final today = DateTime(2026, 1, 20);
    // Read at 20:00 yesterday: 80%, 8 kWh; four hours to midnight. (On
    // the roof's clock, set in setUp: read inside the tests.)
    DateTime at() => placeToUtc(DateTime(2026, 1, 19, 20));
    DateTime now() => placeToUtc(DateTime(2026, 1, 20, 8));

    test('(fix) the hours to midnight count the heat pump, as the '
        'battery sum of the night after does', () {
      final level = batteryLevel(b, 80, at(), now())!;
      final plain =
          planHomeBattery(b, [input(today, 0)], level: level)[0]!.startKwh;
      final pump =
          planHomeBattery(b, [input(today, 0.5)], level: level)[0]!.startKwh;
      // Four hours of 0.5 kW more, with the round trip.
      expect(plain - pump, closeTo(4 * 0.5 / batteryOutEff, 0.01));
    });

    test('guard: without a heat pump the start is what it was', () {
      final level = batteryLevel(b, 80, at(), now())!;
      final start =
          planHomeBattery(b, [input(today, 0)], level: level)[0]!.startKwh;
      // Update 2 (u2money, low of dim. 11): 20:00-23:00 at the evening's
      // use, 23:00-24:00 at the night's, as the day's own sum.
      expect(
          start,
          closeTo(
              8 -
                  (3 * houseLoadKw(someoneHome: true) +
                          houseLoadKw(someoneHome: false)) /
                      batteryOutEff,
              0.01));
    });
  });

  group('group U (open): "Waarom?" of a run on cheap hours without prices',
      () {
    const dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
    DateTime start() => placeToUtc(DateTime(2026, 11, 18, 23));
    DateTime now() => placeToUtc(DateTime(2026, 11, 18, 19, 30));

    test('(fix) no comparison without a number', () {
      final s = _utrecht()..contract = dayNight;
      final why = priceRunWhy(
          settings: s,
          appliance: Appliance.dishwasher,
          startUtc: start(),
          nowUtc: now(),
          isToday: true,
          schedule: s.tariffSchedule);
      final text = why.lines.map((l) => l.text).toList();
      expect(text.first, contains('23:00'));
      expect(text, isNot(contains(priceComparison(s))));
      expect(text, contains(S.regelGoedkoopst));
    });

    test('guard: with prices filled in the sum stands there', () {
      final s = _utrecht()
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            preset: 'nl_dubbel',
            prices: {Band.offPeak: 0.20, Band.peak: 0.30},
            currency: 'EUR');
      final why = priceRunWhy(
          settings: s,
          appliance: Appliance.dishwasher,
          startUtc: start(),
          nowUtc: now(),
          isToday: true,
          schedule: s.tariffSchedule);
      expect(why.lines.any((l) => l.sum), isTrue);
    });
  });

  group('group P (open): a slip in "Tijd aanpassen"', () {
    testWidgets('(fix) the old start comes back with one tap', (t) async {
      await _today(t, _utrecht(), DateTime(2026, 6, 16, 11), () async {
        // The washing machine is due: marked, with the start of now.
        // a25fix1 (appliances-1): the late washer says "zet hem nu aan",
        // so its button is "Gedaan" rather than "Timer gezet".
        await t.tap(find.text(S.gedaan).first);
        await _settle(t);
        final before = _texts(t);
        final adjust = find.byKey(const ValueKey('tijd_wasmachine'));
        expect(adjust, findsOneWidget);
        // The picker, another hour on the dial, OK.
        await t.tap(adjust);
        await t.pumpAndSettle();
        final dial = find.byType(TimePickerDialog);
        expect(dial, findsOneWidget);
        final c = t.getCenter(dial);
        await t.tapAt(c + const Offset(0, 60));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await _settle(t);
        final after = _texts(t);
        expect(after, isNot(before), reason: 'the time changed');
        // One way back, in a message at the bottom.
        final undo = find.descendant(
            of: find.byType(SnackBar), matching: find.text(S.ongedaanMaken));
        expect(undo, findsOneWidget);
        await t.tap(undo);
        await _settle(t);
        // The row says the old start again (the message itself goes).
        ScaffoldMessenger.of(t.element(find.byType(TodayScreen)))
            .removeCurrentSnackBar();
        await _settle(t, 4);
        expect(_texts(t), before);
      });
    });
  });

  group('group W (open): "Deel met huisgenoot" and the cheap hours', () {
    const dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

    /// Taps the share button and gives the text handed to the share sheet.
    Future<String?> share(WidgetTester t) async {
      String? shared;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), (c) async {
        if (c.method != 'share') return null;
        shared = '${(c.arguments as Map)['text']}';
        return true;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null));
      final b = find.byTooltip(S.deelKnop);
      expect(b, findsOneWidget);
      await t.tap(b);
      await _settle(t, 4);
      // V15 (kPlugText, on since 30 Nov 2026): with times to copy, a
      // small choice first: "Deel met huisgenoot".
      final mate = find.byKey(const ValueKey('deel_keuze_huisgenoot'));
      if (mate.evaluate().isNotEmpty) {
        await t.tap(mate);
        await _settle(t, 4);
      }
      return shared;
    }

    testWidgets('(fix) a grey day with cheap hours tonight: the runs on '
        'those hours are in the text, as on Today', (t) async {
      final s = _utrecht()..contract = dayNight;
      await _today(t, s, DateTime(2026, 11, 18, 19, 30), () async {
        // Today's rows.
        final screen = _texts(t);
        expect(screen, contains('Start rond 23:00'));
        final text = (await share(t))!;
        expect(
            text,
            startsWith('wo 18 nov.\n'
                'Weinig zon vandaag. Goedkoop: 23:00–07:00.'));
        expect(text, contains('Vaatwasser: start 23:00, klaar rond 01:30.'));
        expect(text, contains('Wasmachine: start '));
        // The head names the cheap hours: no second heading.
        expect(text, isNot(contains('\n${S.bandDal}\n')));
        expect(text, endsWith(S.deelVoet));
      }, clouds: const [0.08, 0.08, 0.08]);
    });

    test('(fix) a sunny day: what does not fit in the sun follows under '
        '"Goedkope uren"', () async {
      final s = _utrecht();
      final day = DateTime(2026, 6, 16);
      final plan = planDay(s, await _clear(s, day), day).plan;
      final tonight = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: placeToUtc(DateTime(2026, 6, 16, 23)),
          windowEndUtc: placeToUtc(DateTime(2026, 6, 17, 7)),
          maxSurplusKw: 0,
          runs: [
            PlannedRun(
                appliance: Appliance.dishwasher,
                startUtc: placeToUtc(DateTime(2026, 6, 16, 23))),
          ]);
      final text = buildShareText(
          plan: plan,
          nowUtc: placeToUtc(DateTime(2026, 6, 16, 9)),
          isToday: true,
          lowSunLine: '',
          roofTz: _ams,
          cheapRuns: tonight,
          cheapHeading: S.bandDal);
      final lines = text.split('\n');
      final at = lines.indexOf(S.bandDal);
      expect(at, greaterThan(1), reason: text);
      expect(lines[at + 1], startsWith('Vaatwasser: start 23:00'));
      expect(lines.last, S.deelVoet);
      // Guard: without such runs the text is what it was.
      final plain = buildShareText(
          plan: plan,
          nowUtc: placeToUtc(DateTime(2026, 6, 16, 9)),
          isToday: true,
          lowSunLine: '',
          roofTz: _ams);
      expect(plain, isNot(contains(S.bandDal)));
    });
  });

  group('the shared plan of tomorrow, in the evening', () {
    test('(fix) "klaar rond" belongs to the start beside it, whatever the '
        'minute of sharing', () async {
      final s = _utrecht();
      final day = DateTime(2026, 6, 17);
      final plan = planDay(s, await _clear(s, day), day).plan;
      final washer =
          plan.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      final line = S.deelRegel('Wasmachine', clockAt(washer.startUtc),
          clockAt(round5(washer.endUtc)));
      for (final (h, m) in [(20, 30), (21, 10), (22, 45)]) {
        final text = buildShareText(
            plan: plan,
            nowUtc: placeToUtc(DateTime(2026, 6, 16, h, m)),
            isToday: false,
            lowSunLine: '',
            roofTz: _ams);
        expect(text, contains(line), reason: '$h:$m\n$text');
      }
    });

    test('guard: within the timer\'s reach the setting of now stays', () async {
      final s = _utrecht();
      final day = DateTime(2026, 6, 16);
      final plan = planDay(s, await _clear(s, day), day).plan;
      final now = placeToUtc(DateTime(2026, 6, 16, 7, 40));
      final v = runViews(plan, now).first;
      expect(v.settableFromUtc, isNull);
      final text = buildShareText(
          plan: plan, nowUtc: now, isToday: true, lowSunLine: '', roofTz: _ams);
      expect(text, contains('klaar rond ${clockAt(v.readyUtc)}'));
    });
  });

  group('no panels, hourly prices, the evening: the cheapest is tomorrow',
      () {
    // Night cheap, 11:00–15:00 cheapest, 17:00–21:00 dear.
    final means = <double>[
      for (var h = 0; h < 24; h++)
        h < 6
            ? 60 + 3.0 * h
            : h >= 11 && h < 15
                ? 40.0 + h
                : h >= 17 && h < 21
                    ? 200.0 + h
                    : 100.0 + h,
    ];

    // Fixer 36 (r91) opened tomorrow's daytime to the dryer (started by
    // hand, someone home tomorrow), as pricePlan does. With a dryer the
    // pair search now washes tonight and dries tomorrow at 11:00, so the
    // first run (and the head) is tonight's. The head's own rule is
    // tested here on a home whose runs all go to tomorrow: the washing
    // machine and the dishwasher.
    testWidgets('(fix) the head says "Morgen goedkoop", as the rows under '
        'it and the widget do', (t) async {
      _prices(means);
      final s = Settings(
          country: Country.de,
          language: AppLanguage.nl,
          placeName: 'Köln',
          lat: 50.94,
          lon: 6.96,
          applianceIds: const {'wasmachine', 'vaatwasser'},
          hasPanels: false,
          dynamicContract: true);
      await _today(t, s, DateTime(2026, 11, 18, 20, 30), () async {
        final text = _texts(t);
        // The rows: tomorrow.
        expect(text, contains(S.startMorgenRond('11:00')));
        expect(text,
            contains(S.prijsGoedkoopTitel('11:00–15:00', isToday: false)));
        expect(
            text,
            isNot(contains(
                S.prijsGoedkoopTitel('11:00–15:00', isToday: true))));
      }, clouds: const [0.08, 0.08, 0.08], zone: 'Europe/Berlin');
    });

    // Fixer 36 (r91): the dryer by hand tomorrow at 11:00 says "morgen"
    // on today's card, not a bare "Start om 11:00" under tonight's head.
    testWidgets('(fix) a run by hand tomorrow says "morgen"', (t) async {
      _prices(means);
      final s = Settings(
          country: Country.de,
          language: AppLanguage.nl,
          placeName: 'Köln',
          lat: 50.94,
          lon: 6.96,
          applianceIds: _ids,
          hasPanels: false,
          dynamicContract: true);
      await _today(t, s, DateTime(2026, 11, 18, 20, 30), () async {
        final text = _texts(t);
        expect(text, contains(S.startMorgenRond('11:00')));
        expect(text, isNot(contains(S.startOm('11:00'))));
        expect(
            text,
            isNot(contains(
                S.prijsGoedkoopTitel('11:00–15:00', isToday: true))));
      }, clouds: const [0.08, 0.08, 0.08], zone: 'Europe/Berlin');
    });

    testWidgets('guard: at noon, inside today\'s cheap hours, "Vandaag"',
        (t) async {
      _prices(means);
      final s = Settings(
          country: Country.de,
          language: AppLanguage.nl,
          placeName: 'Köln',
          lat: 50.94,
          lon: 6.96,
          applianceIds: _ids,
          hasPanels: false,
          dynamicContract: true);
      await _today(t, s, DateTime(2026, 11, 18, 12, 30), () async {
        expect(_texts(t),
            contains(S.prijsGoedkoopTitel('11:00–15:00', isToday: true)));
      }, clouds: const [0.08, 0.08, 0.08], zone: 'Europe/Berlin');
    });
  });

  group('a day of the away period', () {
    test('(fix) one full stop after the date, in every language and month',
        () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (var m = 1; m <= 12; m++) {
          for (final og in [false, true]) {
            final t = awayText(DateTime(2026, m, 20), offGrid: og);
            expect(t.contains('..') || t.contains('.。'), isFalse,
                reason: '${l.name} $m: $t');
            expect(t, contains('20'), reason: l.name);
          }
        }
      }
      useLanguage(AppLanguage.nl);
      expect(awayText(DateTime(2026, 6, 20), offGrid: false),
          'Je bent weg t/\u2060m za 20 jun. Geen plan en geen meldingen tot dan.');
      // May has no full stop of its own: the sentence keeps its own.
      expect(awayText(DateTime(2026, 5, 20), offGrid: false),
          'Je bent weg t/\u2060m wo 20 mei. Geen plan en geen meldingen tot dan.');
    });

    testWidgets('(fix) no "Deel met huisgenoot" for a plan that is not there',
        (t) async {
      final s = _utrecht()
        ..awayFrom = '2026-06-15'
        ..awayUntil = '2026-06-20';
      await _today(t, s, DateTime(2026, 6, 16, 9), () async {
        expect(find.byKey(const ValueKey('weg_regel')), findsOneWidget);
        expect(find.byTooltip(S.deelKnop), findsNothing);
      });
    });

    testWidgets('guard: at home the button is there', (t) async {
      await _today(t, _utrecht(), DateTime(2026, 6, 16, 9), () async {
        expect(find.byTooltip(S.deelKnop), findsOneWidget);
      });
    });
  });
}
