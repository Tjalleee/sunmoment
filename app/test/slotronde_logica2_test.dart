// Final round before the freeze (18 November 2026), SLOT-LOGICA-2: the
// points the first logic walk (slotronde_logica_test.dart) left open, and
// three defects a review found in that walk's own fixes (11 to 13). Each
// "(fix)" test failed before its fix.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/slotronde_logica2_test.dart

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/background/scheduler/common.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';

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
    {List<double> clouds = const [1, 1, 1],
    String zone = _ams,
    Future<void> Function()? seed}) async {
  usePlaceZone(zone);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await withClock(Clock.fixed(placeToUtc(local)), () async {
    await Access.startTrialIfNeeded();
    await seed?.call();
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
  setUp(() {
    usePlaceZone(_ams);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  const dayNight = Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

  group('1: the night, 00:00 to 07:00, on cheap hours at night', () {
    // Marked on 17 November at 22:30: the dishwasher, start 23:00.
    // (Read inside each test: the place zone is set in setUp.)
    DateTime start() => placeToUtc(DateTime(2026, 11, 17, 23));
    ShiftEntry dish() =>
        ShiftEntry('2026-11-17', 'vaatwasser', 1.0, startUtc: start());
    final today = DateTime(2026, 11, 18);
    DateTime at(int h, int m) => placeToUtc(DateTime(2026, 11, 18, h, m));

    // SLOT-LOGICA-3: the run of last evening is no longer "started" for
    // the whole plan made before 07:00 (that took tonight's run away
    // too): it is [ShiftLog.lastNightFor], and the plan gives the
    // appliance no new start before 07:00 (slotronde_logica3_test.dart).
    test('(fix) a run of last evening is last night\'s; the card shows it '
        'until 07:00', () {
      final log = ShiftLog([dish()]);
      expect(log.lastNightFor(today), {'vaatwasser': start()});
      expect(log.startedFor(today), isEmpty);
      expect(log.runsFor(today, at(0, 30)).single.id, 'vaatwasser');
      expect(log.runsFor(today, at(6, 59)).single.id, 'vaatwasser');
      expect(log.runsFor(today, at(7, 0)), isEmpty);
      // Only the asked appliances, as [ShiftLog.startedOn].
      expect(log.lastNightFor(today, ['wasmachine']), isEmpty);
    });

    test('a run of yesterday afternoon does not; today\'s own goes first',
        () {
      final noon = ShiftEntry('2026-11-17', 'vaatwasser', 1.0,
          startUtc: placeToUtc(DateTime(2026, 11, 17, 14)));
      expect(ShiftLog([noon]).lastNightFor(today), isEmpty);
      expect(ShiftLog([noon]).runsFor(today, at(0, 30)), isEmpty);
      // Without a start: not known to be last night's.
      final bare =
          ShiftLog([const ShiftEntry('2026-11-17', 'vaatwasser', 1.0)]);
      expect(bare.lastNightFor(today), isEmpty);
      expect(bare.runsFor(today, at(0, 30)), isEmpty);
      final own = ShiftEntry('2026-11-18', 'vaatwasser', 1.0,
          startUtc: at(0, 30));
      final both = ShiftLog([dish(), own]);
      expect(both.startedFor(today), {'vaatwasser': at(0, 30)});
      expect(both.lastNightFor(today), isEmpty);
      expect(both.runsFor(today, at(1, 0)).single.day, '2026-11-18');
      // Two days back: never.
      final next = DateTime(2026, 11, 19);
      expect(ShiftLog([dish()]).lastNightFor(next), isEmpty);
      expect(ShiftLog([dish()]).startedFor(next), isEmpty);
      expect(ShiftLog([dish()]).runsFor(next, at(0, 30)), isEmpty);
    });

    test('(fix) marked yesterday for today in the daytime ("Start morgen '
        'rond 11:00"): today\'s run all day', () {
      final e = ShiftEntry('2026-11-17', 'vaatwasser', 1.0,
          startUtc: at(11, 0));
      final log = ShiftLog([e]);
      expect(log.startedFor(today), {'vaatwasser': at(11, 0)});
      expect(log.lastNightFor(today), isEmpty);
      expect(log.runsFor(today, at(0, 30)).single.id, 'vaatwasser');
      expect(log.runsFor(today, at(21, 0)).single.id, 'vaatwasser');
      expect(log.startedFor(DateTime(2026, 11, 19)), isEmpty);
    });

    testWidgets('(fix) Today at 00:30 does not propose the dishwasher that '
        'runs since 23:00; "Ongedaan maken" takes yesterday\'s mark back',
        (t) async {
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false;
      await _today(t, s, DateTime(2026, 11, 18, 0, 30), () async {
        final screen = _texts(t);
        expect(screen, isNot(contains('Vaatwasser: zet de timer')),
            reason: screen);
        expect(screen, isNot(contains('Vaatwasser: zet hem nu aan')),
            reason: screen);
        expect(screen, contains(S.aangezetOm('23:00')), reason: screen);
        // Counted yesterday: not in today's kWh again.
        expect(screen, isNot(contains('2,6 kWh')), reason: screen);
        await t.tap(find.text(S.ongedaanMaken).first);
        await _settle(t);
        expect((await ShiftLog.load()).entries, isEmpty);
        // a25fix1 (appliances-1): the run on the cheap hours starts within
        // one timer step: "zet hem nu aan".
        expect(_texts(t), contains('Vaatwasser: zet hem nu aan'));
      },
          clouds: const [0.08, 0.08, 0.08],
          seed: () => ShiftLog([dish()]).save());
    });

    testWidgets('guard: at 07:05 the dishwasher is on the plan for tonight',
        (t) async {
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false;
      await _today(t, s, DateTime(2026, 11, 18, 7, 5), () async {
        final screen = _texts(t);
        expect(screen, contains('Vaatwasser: zet de timer'), reason: screen);
        expect(screen, isNot(contains(S.aangezetOm('23:00'))));
      },
          clouds: const [0.08, 0.08, 0.08],
          seed: () => ShiftLog([dish()]).save());
    });

    test('(fix) the plan at 00:30 has no new start of it before 07:00; '
        'from 07:00 on it is planned as usual', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false;
      await withClock(Clock.fixed(at(0, 30)), () async {
        await ShiftLog([dish()]).save();
        expect(await shiftStarted(s, today), isEmpty);
        final night = await shiftLastNight(s, today);
        expect(night.keys, ['vaatwasser']);
        expect(night['vaatwasser']!.isAtSameMomentAs(start()), isTrue);
        final early = pricePlan(s, today,
            nowUtc: at(0, 30), isToday: true, lastNight: night)!;
        final run = early.runs
            .firstWhere((r) => r.applianceIds.contains('vaatwasser'));
        expect(run.startUtc.isBefore(at(7, 0)), isFalse,
            reason: '${placeTime(run.startUtc)}');
        final p = pricePlan(s, today,
            nowUtc: at(7, 30), isToday: true, lastNight: night)!;
        expect(p.applianceIds, contains('vaatwasser'));
      });
    });

    test('(fix) the washing machine "done before getting up" is tonight\'s, '
        'not the night after', () {
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false;
      final p = pricePlan(s, today, nowUtc: at(0, 30), isToday: true)!;
      final washer =
          p.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
      expect(washer.endUtc.isAfter(at(7, 0)), isFalse,
          reason: '${placeTime(washer.startUtc)}');
      // Still late in the night (with room for the timer's step before
      // the dear hours), not right after the dishwasher.
      expect(placeTime(washer.startUtc), DateTime(2026, 11, 18, 4));
      // Guard: seen in the daytime, the coming night, as before.
      final noon = pricePlan(s, today, nowUtc: at(12, 0), isToday: true)!;
      final w2 =
          noon.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
      expect(placeTime(w2.startUtc).day, 19);
      expect(placeTime(w2.endUtc).hour * 60 + placeTime(w2.endUtc).minute,
          lessThanOrEqualTo(7 * 60));
    });
  });

  group('2: the dryer that has no moment on the price', () {
    test('(fix) the sentence is true when there are cheap hours in the '
        'daytime too (full, or before the wash is done)', () {
      expect(S.prijsNietWakker('Wasdroger', '07:00', '22:00'),
          'Wasdroger: past vandaag overdag niet in de goedkope uren. '
          'Zet hem aan wanneer het jou uitkomt.');
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.prijsNietWakker('X', '07:00', '22:00');
        expect(t.contains('!'), isFalse, reason: l.name);
        expect(seen.add(t) || l == AppLanguage.ptBR, isTrue,
            reason: '${l.name}: $t');
      }
      useLanguage(AppLanguage.en);
      expect(S.prijsNietWakker('X', '', ''), isNot(contains('no cheap')));
    });
  });

  group('3: the month card\'s kWh', () {
    SunMonth month(double kwh) => SunMonth(
        year: 2026,
        month: 10,
        runs: 3,
        days: 2,
        kwh: kwh,
        perAppliance: const {'wasmachine': 3},
        together: false);

    test('(fix) rounded, not rounded down: 1,95 kWh is "ongeveer 2"', () {
      expect(month(1.95).wholeKwh, 2);
      expect(month(3.1).wholeKwh, 3);
      expect(month(0.95).wholeKwh, isNull);
    });

    test('(fix) the line says what the figure is: used at a good moment, '
        'not "van je eigen dak"', () {
      expect(S.maandKwh(2).replaceAll('\u00A0', ' '),
          'Ongeveer 2 kWh gebruikt op een goed moment (schatting)');
      expect(S.maandKwh(2, balkon: true), S.maandKwh(2));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.maandKwh(31), contains('31'), reason: l.name);
        expect(S.maandKwh(31), contains('kWh'), reason: l.name);
      }
      useLanguage(AppLanguage.en);
      expect(S.maandKwh(2), isNot(contains('roof')));
      useLanguage(AppLanguage.de);
      expect(S.maandKwh(2), isNot(contains('Dach')));
    });
  });

  group('4: the message\'s line and Today\'s head say the act alike', () {
    Settings home() => _utrecht()
      ..contract = dayNight
      ..hasPanels = false;

    ({String title, String body}) message() {
      final s = home();
      final now = placeToUtc(DateTime(2026, 11, 18, 0, 30));
      final p = pricePlan(s, DateTime(2026, 11, 18),
          nowUtc: now, isToday: true)!;
      return buildPriceMorningMessage(p, pricePlanAsDay(p, s), now)!;
    }

    test('(fix) nl: a small letter after the colon', () {
      // a25fix1 (appliances-1): the run is due within one timer step.
      expect(message().body, startsWith('Vaatwasser: zet hem nu aan.'));
    });

    test('guard: German keeps its capital', () {
      useLanguage(AppLanguage.de);
      expect(message().body, contains(': Jetzt'));
    });
  });

  group('5: the cheapest moment on the widget and in the message', () {
    test('(fix) its end to five minutes, as Today shows it', () {
      final r = CheapRun(['wasdroger'], placeToUtc(DateTime(2026, 11, 18, 12)),
          placeToUtc(DateTime(2026, 11, 18, 13, 52)));
      expect(cheapLine(r), contains('12:00–13:50'));
      expect(cheapLine(r), contains(cheapRunWindow(r, S.morgenTijd)));
    });
  });

  group('6: the widget on a grey day with cheap hours tonight', () {
    final wall = DateTime(2026, 11, 18, 10);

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

    DateTime until(Map<String, Object?> p) =>
        DateTime.fromMillisecondsSinceEpoch(
            int.parse('${p['zn_today_until']}'),
            isUtc: true);

    test('(fix) today\'s line stays until the day ends, as Today\'s rows; '
        'not until sunset', () async {
      final p = await widget(_utrecht()..contract = dayNight);
      expect(p['zn_today_note'] as String, startsWith('Goedkoopste moment'));
      expect(until(p).isAtSameMomentAs(placeToUtc(DateTime(2026, 11, 19))),
          isTrue, reason: '${placeTime(until(p))}');
    });

    test('guard: without a price contract the grey day ends as it did',
        () async {
      final p = await widget(_utrecht());
      expect(until(p).isBefore(placeToUtc(DateTime(2026, 11, 18, 18))),
          isTrue, reason: '${placeTime(until(p))}');
    });
  });

  group('8: "Past je contract bij je?" after a switch in the month', () {
    const priced = Contract(
        kind: ContractKind.timeOfUse,
        preset: 'nl_dubbel',
        prices: {Band.offPeak: 0.20, Band.peak: 0.30},
        price: 0.27,
        currency: 'EUR');
    Settings home() => _utrecht()
      ..contract = priced
      ..hasPanels = false;
    // October: three night runs early, three after the 20th.
    final log = ShiftLog([
      for (final d in const [2, 5, 8, 21, 24, 27])
        ShiftEntry('2026-10-${d.toString().padLeft(2, '0')}', 'wasmachine',
            0.65,
            startMin: 23 * 60),
    ]);
    final today = DateTime(2026, 11, 3);

    test('(fix) only the runs since the switch count', () {
      expect(contractCheck(home(), log, today)!.runs, 6);
      final s = home()..contractSince = '2026-10-20';
      expect(contractCheck(s, log, today)!.runs, 3);
      // Fewer than three since: silent.
      expect(contractCheck(home()..contractSince = '2026-10-25', log, today),
          isNull);
      // Switched after that month: its runs were all on the old hours.
      expect(contractCheck(home()..contractSince = '2026-11-02', log, today),
          isNull);
      // Switched before it: the whole month, as before.
      expect(
          contractCheck(home()..contractSince = '2026-09-12', log, today)!.runs,
          6);
    });

    test('(fix) saving another kind or other hours keeps the day; other '
        'prices, or the first save, do not', () async {
      SharedPreferences.setMockInitialValues({});
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 10, 20, 9))),
          () async {
        final s = home();
        await s.save();
        expect(s.contractSince, isNull);
        s.contract = priced.copyWith(price: 0.29);
        await s.save();
        expect(s.contractSince, isNull);
        s.contract = const Contract(kind: ContractKind.single);
        await s.save();
        expect(s.contractSince, '2026-10-20');
        final back = (await Settings.load())!;
        expect(back.contractSince, '2026-10-20');
      });
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 10, 28, 9))),
          () async {
        final s = (await Settings.load())!;
        s.notifyHour = 8;
        await s.save();
        expect(s.contractSince, '2026-10-20');
        s.contract = priced.copyWith(blocks: const [], clearPreset: true);
        await s.save();
        expect(s.contractSince, '2026-10-28');
      });
    });

    test('old settings read as before; the key is in the register; a bad '
        'value is no day', () {
      final j = home().toJson();
      expect(j.containsKey('contractSince'), isFalse);
      expect(Settings.fromJson(j).contractSince, isNull);
      expect(Settings.fromJson({...j, 'contractSince': 20261020}).contractSince,
          isNull);
      expect(Settings.fromJson({...j, 'contractSince': 'gisteren'})
          .contractSince, isNull);
      final info = settingsKeyInfo['contractSince']!;
      expect(info.shared, isFalse);
      expect(info.scope, KeyScope.learned);
    });
  });

  group('9: "Deel met huisgenoot" on Today without panels', () {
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
      await t.tap(find.byTooltip(S.deelKnop));
      await _settle(t, 4);
      return shared;
    }

    testWidgets('(fix) the day\'s head has the button; it hands over the '
        'plan on the price', (t) async {
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false;
      await _today(t, s, DateTime(2026, 11, 18, 19, 30), () async {
        expect(find.byTooltip(S.deelKnop), findsOneWidget);
        final text = (await share(t))!;
        expect(text, contains('23:00'));
        expect(text, contains('Vaatwasser'));
        expect(text, endsWith(S.appName));
      }, clouds: const [0.08, 0.08, 0.08]);
    });

    testWidgets('guard: one price all day: nothing to hand over, no button',
        (t) async {
      final s = _utrecht()
        ..contract = const Contract(kind: ContractKind.single)
        ..hasPanels = false;
      await _today(t, s, DateTime(2026, 11, 18, 19, 30), () async {
        expect(find.byTooltip(S.deelKnop), findsNothing);
      }, clouds: const [0.08, 0.08, 0.08]);
    });
  });

  group('11: the way back after "Tijd aanpassen"', () {
    testWidgets('(fix) after the row\'s own "Ongedaan maken" the message\'s '
        '"Ongedaan maken" does not log the run again', (t) async {
      await _today(t, _utrecht(), DateTime(2026, 6, 16, 11), () async {
        // a25fix1 (appliances-1): the late washer says "zet hem nu aan",
        // so its button is "Gedaan" rather than "Timer gezet".
        await t.tap(find.text(S.gedaan).first);
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('tijd_wasmachine')));
        await t.pumpAndSettle();
        final dial = find.byType(TimePickerDialog);
        await t.tapAt(t.getCenter(dial) + const Offset(0, 60));
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await _settle(t);
        Finder inBar() => find.descendant(
            of: find.byType(SnackBar), matching: find.text(S.ongedaanMaken));
        expect(inBar(), findsOneWidget);
        expect((await SunLog.load()).isLogged(DateTime(2026, 6, 16),
            'wasmachine'), isTrue);
        // The row's own way back: the run is gone.
        final row = find.byWidgetPredicate((w) =>
            w is Text &&
            w.data == S.ongedaanMaken &&
            find
                .ancestor(of: find.byWidget(w), matching: find.byType(SnackBar))
                .evaluate()
                .isEmpty);
        expect(row, findsWidgets);
        await t.tap(row.first);
        await _settle(t);
        expect((await SunLog.load()).isLogged(DateTime(2026, 6, 16),
            'wasmachine'), isFalse);
        // The message about the changed time goes with it; and a tap that
        // still lands on it changes nothing.
        if (inBar().evaluate().isNotEmpty) {
          await t.tap(inBar(), warnIfMissed: false);
          await _settle(t);
        }
        await _settle(t, 30);
        expect(inBar(), findsNothing);
        expect((await SunLog.load()).isLogged(DateTime(2026, 6, 16),
            'wasmachine'), isFalse);
      });
    });
  });

  group('12: the shared plan with a run of tomorrow on the cheap hours', () {
    test('(fix) every language: under a line "Morgen", the plain time in '
        'the row', () async {
      final s = _utrecht();
      final day = DateTime(2026, 6, 16);
      final plan = planDay(s, await _clear(s, day), day).plan;
      final start = placeToUtc(DateTime(2026, 6, 17, 11));
      final tomorrow = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: start,
          windowEndUtc: placeToUtc(DateTime(2026, 6, 17, 15)),
          maxSurplusKw: 0,
          runs: [PlannedRun(appliance: Appliance.dishwasher, startUtc: start)]);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final text = buildShareText(
            plan: plan,
            nowUtc: placeToUtc(DateTime(2026, 6, 16, 20, 30)),
            isToday: true,
            lowSunLine: '',
            roofTz: _ams,
            cheapRuns: tomorrow,
            cheapHeading: S.bandDal,
            cheapNextDay: const {'vaatwasser'});
        final lines = text.split('\n');
        final at = lines.indexOf(S.morgen);
        expect(at, greaterThan(0), reason: '${l.name}\n$text');
        expect(lines[at - 1], S.bandDal, reason: '${l.name}\n$text');
        final row = lines[at + 1];
        // The row as the template writes it for a plain time: its own
        // words right before "11:00", no "tomorrow" inside.
        final end = RegExp(r'\d{2}:\d{2}').allMatches(row).last.group(0)!;
        expect(row, S.deelRegel(S.applianceName('vaatwasser'), '11:00', end),
            reason: '${l.name}\n$text');
        expect(text, isNot(contains(S.morgenTijd('11:00'))),
            reason: '${l.name}\n$text');
      }
    });

    test('guard: a run of tonight stays under the heading, without "Morgen"',
        () async {
      final s = _utrecht();
      final day = DateTime(2026, 6, 16);
      final plan = planDay(s, await _clear(s, day), day).plan;
      final start = placeToUtc(DateTime(2026, 6, 16, 23));
      final tonight = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: start,
          windowEndUtc: placeToUtc(DateTime(2026, 6, 17, 7)),
          maxSurplusKw: 0,
          runs: [PlannedRun(appliance: Appliance.dishwasher, startUtc: start)]);
      final text = buildShareText(
          plan: plan,
          nowUtc: placeToUtc(DateTime(2026, 6, 16, 9)),
          isToday: true,
          lowSunLine: '',
          roofTz: _ams,
          cheapRuns: tonight,
          cheapHeading: S.bandDal);
      expect(text.split('\n'), isNot(contains(S.morgen)));
      expect(text, contains('Vaatwasser: start 23:00'));
    });
  });

  group('13: the head "zet de timer vanaf …" with two timers', () {
    testWidgets('(fix) it names the timer that can be set first, with its '
        'own time', (t) async {
      // The dishwasher runs first (23:00) but its timer reaches 3 hours;
      // the washing machine's reaches 20 hours.
      final s = _utrecht()
        ..contract = dayNight
        ..hasPanels = false
        ..applianceIds = {'wasmachine', 'vaatwasser'}
        ..timerMaxAheadHours = 20
        ..dishwasherMaxAheadHours = 3;
      await _today(t, s, DateTime(2026, 11, 18, 8), () async {
        final head = t
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
            .firstWhere((x) => x.contains('zet de timer vanaf'),
                orElse: () => '');
        expect(head, startsWith('Wasmachine: zet de timer vanaf '),
            reason: _texts(t));
        final from = RegExp(r'\d{2}:\d{2}').firstMatch(head)!.group(0)!;
        // The washing machine's row says the same time.
        expect(_texts(t), contains('Stel hem in vanaf $from'));
      }, clouds: const [0.08, 0.08, 0.08]);
    });
  });
}
