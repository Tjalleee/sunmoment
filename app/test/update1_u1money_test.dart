// Update 1, build agent u1money (dims 4, 5, 23, 28 of
// internal notes): earn-back (C22), the
// off-grid generator (C23), the home battery's evening (C24), the
// calculator (S4), money and number formatting (C50, T4) and the lows of
// these dimensions.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update1_u1money_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/savings_screen.dart' show recentSunRuns;
import 'package:sunmoment/ui/why_text.dart';

import 'off_grid_model_test.dart' show sunDay, day, at, kwhOf;

void _fresh() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// One local day of hourly steps with [kw] from 10:00 to 16:00.
BatteryDayInput _input(DateTime d, double kw, {DayVerdict? verdict}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (
    day: d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: verdict ?? DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 10)),
      windowEndUtc: placeToUtc(DateTime(d.year, d.month, d.day, 16)),
      maxSurplusKw: kw,
      runs: const [],
    ),
    someoneHome: true, homeEvening: true,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

Settings _de() => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    dynamicContract: true,
    exportHourly: true,
    ownTariff: const OwnTariff(price: 0.35, export: 0.08, currency: 'EUR'));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

void main() {
  setUp(() {
    _fresh();
    useLanguage(AppLanguage.nl);
    HourlyWorth.debugReset();
  });

  group('C22 earn-back', () {
    test('(a) the netting gate holds for the sun part only', () {
      // No panels in the Netherlands before 2027: no sun money, but the
      // cheap hours keep theirs (the overview shows them too).
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false);
      final today = DateTime(2026, 11, 20);
      final shift = ShiftLog([
        const ShiftEntry('2026-11-18', 'wasmachine', 0.65,
            money: 0.20, currency: 'EUR'),
      ], lifeKwh: 0.65, lifeCount: 1, lifeMoney: {'EUR': 0.20});
      final m = measuredBetween(
          settings: s,
          sun: SunLog([]),
          shift: shift,
          fromDay: '2026-11-01',
          toDay: '2026-11-21',
          today: today);
      // Before: null (the sun's gate closed all money).
      expect(m.money, closeTo(0.20, 1e-9));
      expect(runsToEarnBack(m, 2.99, 'EUR'), 14);
      expect(
          savedSinceStart(
              settings: s, sun: SunLog([]), shift: shift, today: today),
          closeTo(0.20, 1e-9));
      // Off-grid: no money at all, as before.
      final og = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1)
        ..offGrid = const OffGrid();
      expect(
          measuredBetween(
                  settings: og,
                  sun: SunLog([]),
                  shift: shift,
                  fromDay: '2026-11-01',
                  toDay: '2026-11-21',
                  today: today)
              .money,
          isNull);
    });

    test('(b) paid per hour for export: a past year keeps its value', () {
      final s = _de();
      expect(s.exportHourlyHere, isTrue);
      final jan2 = DateTime(2027, 1, 2);
      // Before: 2026's 100 kWh were worth nothing on 2 January 2027.
      expect(
          sunMoneyByYear(s, {2026: 100}, jan2, 'EUR', lenient: true), 0);
      HourlyWorth.add('2026-11-03', 0.20, 'EUR');
      HourlyWorth.add('2026-11-04', 0.40, 'EUR');
      // The same day twice counts once.
      HourlyWorth.add('2026-11-04', 9, 'EUR');
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.30, 1e-9));
      expect(sunMoneyByYear(s, {2026: 100}, jan2, 'EUR', lenient: true),
          closeTo(30, 1e-9));
      // Another day's gap of 2027 does not move 2026.
      s
        ..hourlyGap = 0.02
        ..hourlyGapDay = '2027-01-02';
      withClock(Clock.fixed(DateTime(2027, 1, 2, 12)), () {
        expect(
            sunMoneyByYear(s, {2026: 100, 2027: 1}, jan2, 'EUR',
                lenient: true),
            closeTo(30.02, 1e-9));
      });
      // Money is allowed on a day without today's gap.
      s.hourlyGap = null;
      expect(moneyAllowed(s, jan2), isTrue);
    });

    test('(b) noteHourlyGap keeps the day once and stores it', () async {
      final s = _de()
        ..hourlyGap = 0.16
        ..hourlyGapDay = '2026-11-03';
      await noteHourlyGap(s);
      await noteHourlyGap(s);
      s
        ..hourlyGap = 0.24
        ..hourlyGapDay = '2026-11-04';
      await noteHourlyGap(s);
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.20, 1e-9));
      HourlyWorth.debugReset();
      expect(HourlyWorth.gapIn(2026, 'EUR'), isNull);
      await HourlyWorth.load();
      expect(HourlyWorth.gapIn(2026, 'EUR'), closeTo(0.20, 1e-9));
    });
  });

  group('C23 the generator', () {
    setUp(() => usePlaceZone('Europe/Oslo'));

    test('a reading after it was set already holds it', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final inputs = [sunDay(0, 0.5)];
      // Set at 08:00, read 80% at 11:30.
      final g = og
          .withGenerator(day(0), const GeneratorRun(3, 2),
              today: day(0), atUtc: at(0, 8))
          .withLevel(80, at(0, 11, 30));
      final o = offGridOutlook(g, inputs, nowUtc: at(0, 11, 45), kwhOf: kwhOf);
      // Before: +6 kWh again at the evening's lowest point.
      expect(o.days[0].generatorKwh, 0);
      final plain = offGridOutlook(og.withLevel(80, at(0, 11, 30)), inputs,
          nowUtc: at(0, 11, 45), kwhOf: kwhOf);
      expect(o.days[0].endKwh, closeTo(plain.days[0].endKwh, 1e-9));
      // A reading before it was set: it still counts.
      final early = og
          .withLevel(30, at(0, 7))
          .withGenerator(day(0), const GeneratorRun(1, 1),
              today: day(0), atUtc: at(0, 8));
      expect(
          offGridOutlook(early, inputs, nowUtc: at(0, 9), kwhOf: kwhOf)
              .days[0]
              .generatorKwh,
          closeTo(1, 1e-9));
    });

    test('the line says what fitted, not hours × kW', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 1);
      final g = og
          .withLevel(95, at(0, 6))
          .withGenerator(day(0), const GeneratorRun(3, 2),
              today: day(0), atUtc: at(0, 6, 30));
      final o = offGridOutlook(g, [sunDay(0, 0)], nowUtc: at(0, 7), kwhOf: kwhOf);
      expect(o.days[0].generatorKwh, greaterThan(0));
      expect(o.days[0].generatorKwh, lessThan(6));
      expect(o.days[0].endKwh, lessThanOrEqualTo(g.usableKwh + 1e-9));
    });

    test('the set time is stored and read back', () {
      final g = const OffGrid().withGenerator(
          day(0), const GeneratorRun(1, 2),
          today: day(0), atUtc: at(0, 8));
      final back = OffGrid.fromJson(g.toJson())!;
      expect(back.generator[isoDay(day(0))]!.atUtc!.millisecondsSinceEpoch,
          at(0, 8).millisecondsSinceEpoch);
    });
  });

  group('C24 the battery evening', () {
    final d = DateTime(2026, 6, 10);

    test('a later reading sets the evening amount', () {
      final level = batteryLevel(_big, 80, placeToUtc(DateTime(2026, 6, 10, 19)),
          placeToUtc(DateTime(2026, 6, 10, 19)))!;
      final days = planHomeBattery(_big, [_input(d, 0.8)], level: level);
      final b = days[0]!;
      // 7 kWh read at 19:00; before: the 16:00 estimate (about 2 kWh).
      expect(b.eveningKwh, closeTo(7 * batteryOutEff, 1e-6));
      expect(b.eveningFromUtc, level.atUtc);
    });

    test('a grey day with a reading gets an evening line', () {
      final at8 = placeToUtc(DateTime(2026, 6, 10, 8));
      final level = batteryLevel(_big, 80, at8, at8)!;
      final days = planHomeBattery(
          _big, [_input(d, 0.3, verdict: DayVerdict.weinigZon)],
          level: level);
      final b = days[0]!;
      expect(b.sunEndUtc, isNull);
      // Before: 0 (no sun window, no evening).
      expect(b.eveningKwh, greaterThan(0.5));
      expect(b.untilMorning || b.emptyAtUtc != null, isTrue);
    });

    test('the why sheet keeps midnight and the reading apart', () {
      final at8 = placeToUtc(DateTime(2026, 6, 10, 8));
      final level = batteryLevel(_big, 80, at8, at8)!;
      final b = planHomeBattery(_big, [_input(d, 0.8)], level: level)[0]!;
      final lines = batteryWhy(b).lines.map((l) => l.text).toList();
      // Before: "Om middernacht zat er ongeveer 0 kWh in: vanaf de stand
      // die je gaf."
      expect(lines, contains(S.accuWhyStartLeeg));
      expect(lines.any((l) => l.startsWith('Om 08:00 gaf je de stand')),
          isTrue);
    });
  });

  group('C50 / T4 money and numbers', () {
    test('the price sum adds up as written, or says ≈', () {
      const f = PriceRunFacts(
          kwh: 0.65, normal: 0.3149, at: 0.1151, saved: 0.65 * 0.1998);
      final t = priceSum(f, 'EUR');
      // Before: "0,65 kWh × (€ 0,31 − € 0,12) = € 0,13" (that is 0,12).
      expect(t, isNot(contains('0,31 − € 0,12) = € 0,13')));
      expect(t, contains('0,65 kWh'));
    });

    test('currencies without decimals: none written', () {
      expect(perKwhText('VND', 2500), isNot(contains('00,')));
      expect(perKwhText('VND', 2500), isNot(contains(',00')));
      expect(S.moneyEstimate('COP', 19900, digits: 2), isNot(contains(',00')));
      expect(S.moneyEstimate('XOF', 125, digits: 2), isNot(contains(',00')));
      // A small amount above zero is never written as zero.
      expect(amountText('JPY', 0.3), contains('0,3'));
    });

    test('no minus sign on a value that rounds to zero', () {
      expect(S.decimal(-0.00002, digits: 3), '0,000');
      expect(S.decimal(-0.04, digits: 0), '0');
      expect(S.decimal(-0.5, digits: 1), '-0,5');
      useLanguage(AppLanguage.en);
      expect(S.decimal(-0.0001, digits: 3), '0.000');
    });

    test('percent and kWh the language\'s way', () {
      useLanguage(AppLanguage.de);
      expect(S.accuStand(62, '20:00'), contains('62 %'));
      useLanguage(AppLanguage.nl);
      expect(S.ogGenerator('3'), contains('3 kWh'));
    });

    test('half hours take the CLDR form', () {
      useLanguage(AppLanguage.da);
      expect(S.uren(const Duration(minutes: 90)), '1,5\u00A0time');
      useLanguage(AppLanguage.ptBR);
      expect(S.uren(const Duration(minutes: 90)), '1,5\u00A0hora');
      expect(S.uren(const Duration(minutes: 150)), '2,5\u00A0horas');
    });
  });

  group('S4 the calculator', () {
    testWidgets('a day/night contract counts the cheap band, as Je besparing',
        (t) async {
      await withClock(Clock.fixed(DateTime(2028, 3, 1, 12)), () async {
        final s = Settings(
            country: Country.nl,
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'})
          ..contract = const Contract(
              kind: ContractKind.timeOfUse,
              preset: 'nl_dubbel',
              prices: {Band.peak: 0.40, Band.offPeak: 0.25},
              currency: 'EUR');
        await t.pumpWidget(_app(OwnPowerScreen(settings: s)));
        final fields = find.byType(TextField);
        await t.enterText(fields.at(0), '0,40');
        await t.enterText(fields.at(1), '0,08');
        await t.pump();
        final shown = t
            .widget<Text>(find.byKey(const ValueKey('rekenhulp_uitkomst')))
            .data!;
        // Before: 0,40 − 0,08 = € 0,32, while Je besparing counts 0,17.
        expect(shown, contains('0,17'));
        expect(s.savings.gap!.low, closeTo(0.17, 1e-9));
      });
    });
  });

  group('lows', () {
    test('EV: the kWh are those of the advised window', () {
      final steps = <WeatherStep>[];
      final residual = <double>[];
      final d = DateTime(2026, 6, 10);
      for (var q = 0; q < 96; q++) {
        steps.add(WeatherStep(
            startUtc: placeToUtc(DateTime(d.year, d.month, d.day))
                .add(Duration(minutes: 15 * q)),
            duration: const Duration(minutes: 15),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 2));
        // 12:15–15:15 above 6 A on 3 phases (4,14 kW).
        residual.add(q >= 49 && q < 61 ? 6.0 : 0.0);
      }
      final ev = evAdvice(
          steps: steps,
          residual: residual,
          verdict: DayVerdict.zonnig,
          phases: 3,
          maxAmps: 7)!;
      final hours = ev.toUtc.difference(ev.fromUtc).inMinutes / 60;
      final kw = 7 * kEvKwPerAmpPhase * 3;
      // Before: the whole stretch (3 h × 4,83 kW).
      expect(ev.kwh, closeTo(hours * kw, 1e-9));
    });

    test('the export preview counts a run as it was logged', () {
      final r = recentSunRuns(
          ['2026-11-03|wasmachine'], DateTime(2026, 11, 4), (_) => 1.5,
          usedOf: (e) => 0.9);
      expect(r.kwh, closeTo(0.9, 1e-9));
    });
  });
}
