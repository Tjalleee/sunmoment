// Improvement round of 25 December 2026, group O: defects found by
// walking through whole days of different homes.

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/widget_texts.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/morning_why.dart' show NotificationFix;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/feedback/system.dart' show SystemInfo;
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

Settings _home() => Settings(
  country: Country.nl,
  placeName: 'Utrecht',
  lat: 52.09,
  lon: 5.12,
  panels: 10,
  applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
);

const _night = Contract(
  kind: ContractKind.timeOfUse,
  blocks: [HourBlock(23 * 60, 7 * 60)],
);

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 60));
  }
}

/// Today's text at [h]:[m] on [day], every "Meer details" open.
Future<String> _today(
  WidgetTester t,
  Settings s,
  DateTime day,
  int h, {
  int m = 0,
  double sky = 1.0,
  String zone = nlZone,
}) => atRoofTime(h, m, zone: zone, date: day, () async {
  useLanguage(AppLanguage.nl);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(420, 9000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
  await t.pumpWidget(
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day),
          cloudFactorPerDay: List.filled(8, sky),
        ),
      ),
    ),
  );
  await _settle(t);
  final more = find.byKey(const ValueKey('meer_details'));
  for (var i = 0; i < more.evaluate().length; i++) {
    await t.tap(more.at(i), warnIfMissed: false);
    await _settle(t, 4);
  }
  final out = [
    for (final e in find.byType(RichText).evaluate())
      (e.widget as RichText).text.toPlainText(),
  ].join('\n');
  await t.pumpWidget(const SizedBox());
  await _settle(t, 2);
  return out;
});

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => usePlaceZone(null));

  test('the widget the evening before the first day away', () {
    usePlaceZone(nlZone);
    final day = DateTime(2027, 6, 16);
    final inputs = planDay(_home(), const {}, day);
    final first = awayWidgetDay(day, inputs, homeBefore: true);
    expect(first.titleBefore, 'Morgen ben je weg');
    expect(first.titleOnDay, 'Je bent weg');
    // Away already: no "tomorrow".
    expect(awayWidgetDay(day, inputs).titleBefore, 'Je bent weg');
  });

  test('the widget: own end times keep the runs out, not an empty house', () {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    final wall = DateTime(2027, 6, 15, 8);
    return withClock(Clock.fixed(placeToUtc(wall)), () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await Access.startTrialIfNeeded();
      // The dryer too: with only the washing machine's end time it dries
      // in the sun after it.
      final s = _home()
        ..readyBy = {'wasmachine': 540, 'vaatwasser': 660, 'wasdroger': 600};
      final steps = await FakeWeatherSource(
        firstDayUtc: DateTime.utc(2027, 6, 14),
        cloudFactorPerDay: List.filled(5, 1.0),
      ).forecast(latitude: s.lat, longitude: s.lon, days: 5);
      await syncWidgetForTest(s, groupByLocalDay(steps), wall);
      final p = await SharedPreferences.getInstance();
      expect(
        p.get('zn_today_note'),
        S.pastNietInZon('Wasmachine, Vaatwasser, Wasdroger', isToday: true),
      );
      expect(p.get('zn_tomorrow_note'), isNot(contains('niemand thuis')));
    });
  });

  testWidgets('no moment left today: the line names tomorrow\'s cheap hours',
      (t) async {
    final s = _home()
      ..hasPanels = false
      ..contract = const Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(11 * 60, 14 * 60)],
      );
    final late = await _today(t, s, DateTime(2027, 1, 13), 15);
    // One line for both: the same reason (test/groep_ai_stil_test.dart).
    expect(
      late,
      contains(
        S.prijsNietDuur(
          S.joinNames(['wasmachine', 'vaatwasser'].map(S.applianceName)),
        ),
      ),
    );
    expect(late, contains(S.prijsMorgenGoedkoop('11:00–14:00')));
    final morning = await _today(t, s, DateTime(2027, 1, 13), 9);
    expect(morning, isNot(contains(S.prijsMorgenGoedkoop('11:00–14:00'))));
  });

  group('the car on fixed cheap hours', () {
    Settings car(int kwh) => _home()
      ..hasPanels = false
      ..contract = _night
      ..evPhases = 1
      ..evKwh = kwh;
    final day = DateTime(2027, 1, 12);

    testWidgets('a charge longer than the cheap hours: no "cheapest"', (
      t,
    ) async {
      final text = await _today(t, car(40), day, 8);
      expect(text, contains(S.autoGoedkoopTeKort('18:45', '07:00', '40')));
      expect(text, isNot(contains('goedkoopst. ')));
      expect(text, isNot(contains(S.autoGoedkoop('18:45', '07:00', kwh: '40'))));
    });

    testWidgets('a weekend cheap all day: no "from 09:00 to 07:00"', (t) async {
      final s = car(20)
        ..evKwh = null
        ..contract = const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(22 * 60, 7 * 60)],
          weekendCheap: true,
        );
      final sunday = await _today(t, s, DateTime(2027, 1, 17), 9);
      expect(sunday, contains(S.autoGoedkoopHeleTijd('07:00')));
      expect(sunday, isNot(contains(S.autoGoedkoop('09:00', '07:00'))));
    });

    testWidgets('a charge that fits keeps it', (t) async {
      final text = await _today(t, car(20), day, 8);
      expect(text, contains('(20\u00A0kWh). Dan is stroom het goedkoopst.'));
    });
  });

  group('the car: no moment is called cheapest that is not', () {
    final day = DateTime(2027, 1, 12);
    Settings car(Contract? c) => _home()
      ..hasPanels = false
      ..contract = c
      ..evPhases = 1;
    // Free at noon only.
    const noon = Contract(
      kind: ContractKind.timeOfUse,
      blocks: [HourBlock(11 * 60, 14 * 60)],
    );

    testWidgets('one price until it must be full: no window', (t) async {
      final late = await _today(t, car(noon)..evKwh = 15, day, 15);
      expect(late, isNot(contains('laad van')));
      expect(late, isNot(contains(S.autoTijdMaaktNietUit)));
      final early = await _today(t, car(noon)..evReadyHour = 17, day, 8);
      expect(early, contains(S.autoGoedkoop('11:00', '14:00')));
    });

    testWidgets('cheaper hours not filled in, or unknown: no claim', (t) async {
      for (final kind in [ContractKind.timeOfUse, ContractKind.unknown]) {
        final text = await _today(t, car(Contract(kind: kind)), day, 8);
        expect(text, isNot(contains(S.autoTijdMaaktNietUit)));
      }
      final one = await _today(
        t,
        car(const Contract(kind: ContractKind.single)),
        day,
        8,
      );
      expect(one, contains(S.autoTijdMaaktNietUit));
    });

    test('the last half hour is not picked over the same price tonight', () {
      usePlaceZone(nlZone);
      final slots = evTariffSlots(
        const TariffSchedule(
          blocks: [HourBlock(0, 16 * 60), HourBlock(21 * 60, 24 * 60)],
        ),
        placeToUtc(DateTime(2027, 1, 12, 15, 30)),
      );
      final a = evCheapAdvice(
        slots: slots,
        nowUtc: placeToUtc(DateTime(2027, 1, 12, 15, 30)),
        readyByUtc: placeToUtc(DateTime(2027, 1, 13, 7)),
      )!;
      expect(placeTime(a.fromUtc).hour, 21);
      expect(placeTime(a.toUtc).hour, 7);
    });
  });

  testWidgets('cheap at two prices all day: the head names the run\'s own', (
    t,
  ) async {
    // Ontario's ultra-low overnight price: on Saturday every hour is cheap.
    Settings s() => Settings(
      country: Country.world,
      placeName: 'Toronto',
      lat: 43.65,
      lon: -79.38,
      placeCc: 'CA',
      placeTz: 'America/Toronto',
      placeAdm: 'ON',
      hasPanels: false,
      applianceIds: {'wasmachine', 'vaatwasser'},
    )..contract = const Contract(
      kind: ContractKind.timeOfUse,
      preset: 'on_ulo',
    );
    final day = DateTime(2027, 1, 16);
    const zone = 'America/Toronto';
    final late = await _today(t, s(), day, 22, m: 30, zone: zone);
    expect(late, contains(S.prijsVannachtTitel('23:00–07:00')));
    expect(late, isNot(contains(S.prijsRedenMinstDuur)));
  });

  testWidgets('"also good" never repeats the start the head gives now', (
    t,
  ) async {
    Settings s() => _home()
      ..heatPumpKw = 2
      ..boiler = BoilerKind.heatPump;
    final text = await _today(t, s(), DateTime(2027, 2, 10), 14);
    expect(text, contains('zet hem nu aan'));
    expect(text, isNot(contains(S.ookGoed('14:00'))));
  });

  testWidgets('the battery is full at noon: not said once the sun is over', (
    t,
  ) async {
    Settings s() => _home()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    final day = DateTime(2027, 5, 4);
    final line = RegExp(r'Je batterij is rond \d\d:\d\d vol\.');
    expect(await _today(t, s(), day, 9), matches(line));
    expect(await _today(t, s(), day, 19), isNot(matches(line)));
  });

  testWidgets('two cars: the same sun is not promised to both', (t) async {
    Settings s({required bool second}) => _home()
      ..evPhases = 3
      ..evKwh = 30
      ..ev2Phases = second ? 1 : 0
      ..heatPumpKw = 2;
    final day = DateTime(2027, 5, 4);
    final onePhase = RegExp(r'Op 1 fase kan het van');
    expect(await _today(t, s(second: false), day, 8), matches(onePhase));
    final both = await _today(t, s(second: true), day, 8);
    expect(both, contains('Tweede auto: zet de laadstroom op'));
    expect(both, isNot(matches(onePhase)));
  });

  testWidgets('the boiler: the day\'s sun only until its hours are over', (
    t,
  ) async {
    Settings s() => _home()..boiler = BoilerKind.electric;
    final day = DateTime(2027, 5, 4);
    bool status(String text) => [
      S.boilerKlokGenoeg(today: true),
      S.boilerKlokDeels(today: true),
      S.boilerKlokWeinig(today: true),
    ].any(text.contains);
    expect(status(await _today(t, s(), day, 9)), isTrue);
    final evening = await _today(t, s(), day, 19);
    expect(evening, contains('Boiler: zet de tijdschakelaar op'));
    expect(status(evening), isFalse);
  });

  group('a Level 2 charger in the United States', () {
    test('a lower current on it is still at 240 V', () {
      expect(evChargeKw(1, 11, cc: 'US'), closeTo(1.32, 1e-9));
      expect(evChargeKw(1, 11, cc: 'US', maxAmps: 32), closeTo(2.64, 1e-9));
      expect(evChargeKw(1, 11, cc: 'NL', maxAmps: 32), closeTo(2.53, 1e-9));
    });

    test('the advised current does not take twice the sun', () {
      final start = DateTime.utc(2027, 4, 6, 17);
      final steps = [
        for (var i = 0; i < 4; i++)
          WeatherStep(
            startUtc: start.add(Duration(hours: i)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 12,
            windMs: 3,
          ),
      ];
      FlexAdvice advice(int max) => evAdvice(
        steps: steps,
        residual: List.filled(4, 2.4),
        verdict: DayVerdict.zonnig,
        phases: 1,
        maxAmps: max,
        cc: 'US',
      )!;
      // 2.4 kW of sun: 10 A at 240 V; 16 A on a 120 V plug is 1.92 kW.
      expect(advice(32).amps, 10);
      expect(advice(16).amps, 16);
      final left = residualAfterCar(
        steps,
        List.filled(4, 2.4),
        advice(32),
        1,
        cc: 'US',
      );
      expect(left.every((v) => v < 0.01), isTrue);
    });
  });

  test('the trial is over: that comes before the pause', () {
    usePlaceZone(nlZone);
    final now = placeNow();
    final s = _home()
      ..morningNotification = true
      ..quietUntil = isoDay(DateTime(now.year, now.month, now.day + 5));
    Diagnostics d(bool unlocked) => Diagnostics(
      app: const SystemInfo(versionName: '1', versionCode: 1, android: '15', sdk: 35, device: 'x'),
      settings: s,
      unlocked: unlocked,
      notificationsAllowed: true,
      morningScheduled: false,
      batteryUnrestricted: true,
      lastForecastUtc: null,
      lastBackgroundRunUtc: null,
    );
    expect(
      notificationProblem(d(false), nowUtc: utcNow())!.text,
      S.meldingenVolledig,
    );
    expect(
      notificationProblem(d(true), nowUtc: utcNow())!.fix,
      NotificationFix.resume,
    );
  });
}
