// Review 6, build round R6-B: home battery, off-grid and balcony set.
// §1.3 the saving with a home battery (what the house takes less from the
// grid), §1.13 the off-grid round trip, §1.14 the lowest point and its
// hour, §1.15 the heat pump after the sun and "tot de ochtend" with
// margin, and the new texts in every language.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/r6_b_battery_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';

final _d = DateTime(2026, 6, 10);

/// One local day of hourly steps with [kw] from 10:00 to 16:00.
(List<WeatherStep>, List<double>) _steps(DateTime day, double kw) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (steps, ac);
}

DateTime _at(int hour, [int minute = 0]) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, hour, minute));

/// A sunny day of [kw] with the washing machine at 11:00, with its
/// [SunGain] (the reckoning without a battery).
BatteryDayInput _input(double kw, {double heatingKw = 0}) {
  final (steps, ac) = _steps(_d, kw);
  final sun = SunPower(steps, ac, baseLoadKw(someoneHome: true));
  return (
    day: _d,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(16),
      maxSurplusKw: kw,
      runs: [PlannedRun(appliance: Appliance.washer, startUtc: _at(11))],
      gain: SunGain(sun, _d, [Appliance.washer]),
      heatingKw: heatingKw,
    ),
    someoneHome: true, homeEvening: true,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

BudgetInput _sunDay(int i, double kwh) {
  final d = DateTime(2026, 6, 10 + i);
  final (steps, _) = _steps(d, 0);
  return BudgetInput(d, steps, [
    for (var h = 0; h < 24; h++) h >= 10 && h < 16 ? kwh / 6 : 0.0,
  ]);
}

double _kwhOf(Appliance a) => 0.65;

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('§1.3 the saving with a home battery', () {
    test('a day the battery does not fill: only about its loss', () {
      // 1.2 kW for six hours: the battery (9 kWh usable) never fills, and
      // it lasts the night. Without a battery the wash at 11:00 counts as
      // much more own sun than at an ordinary moment.
      final d = _input(1.2);
      final without = d.plan.savedKwhOf('wasmachine', _at(11));
      final day = simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.chargedKwh, lessThan(_big.usableKwh));
      final plan = d.plan.withBattery(day);
      final saved = plan.savedKwhOf('wasmachine', _at(11));
      expect(without, greaterThan(0.2));
      // Before the fix this was [without]: the battery was not counted.
      expect(saved, lessThan(without / 2));
      expect(saved, greaterThanOrEqualTo(0));
      // At most the loss on the part an ordinary moment takes from the
      // battery.
      final kwh = planRunKwh(Appliance.washer);
      expect(saved, lessThan(kwh * (1 / kBatteryRoundTrip - 1) + 0.15));
      expect(plan.gainKwh, closeTo(saved, 1e-9));
    });

    test('the log takes the battery\'s figure', () {
      final d = _input(1.2);
      final day = simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      final plan = d.plan.withBattery(day);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(loggedSavedKwh(s, plan, 'wasmachine', _at(11)),
          plan.savedKwhOf('wasmachine', _at(11)));
      expect(loggedSavedKwh(s, d.plan, 'wasmachine', _at(11)),
          d.plan.savedKwhOf('wasmachine', _at(11)));
    });

    test('a small battery that fills and empties: timing still saves', () {
      // 2 kWh: full before noon, the rest of the sun goes to the grid;
      // empty in the evening. The wash in the sun then saves real grid
      // power, more than with the big battery.
      const small = Battery(capacityKwh: 2, usablePct: 100, powerKw: 2);
      final d = _input(3.0);
      final withSmall = d.plan.withBattery(simulateBatteryDay(small, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty));
      final withBig = d.plan.withBattery(simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty));
      final a = withSmall.savedKwhOf('wasmachine', _at(11));
      final b = withBig.savedKwhOf('wasmachine', _at(11));
      expect(a, greaterThan(0.1));
      expect(a, greaterThan(b));
      // Never more than without a battery, never more than the run uses.
      expect(a, lessThanOrEqualTo(planRunKwh(Appliance.washer)));
    });

    test('an appliance the day does not know saves nothing', () {
      final d = _input(1.2);
      final day = simulateBatteryDay(_big, d,
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.gain!.savedKwh('onbekend', _at(11)), 0);
    });

    test('without the size: no amount, with the size: an amount', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          ownTariff:
              const OwnTariff(price: 0.30, export: 0.05, currency: 'EUR'));
      expect(s.savings.gap, isNotNull);
      s.battery = BatteryKind.home;
      expect(s.homeBatteryNeedsSize, isTrue);
      expect(s.savings.gap, isNull);
      expect(s.savings.none, NoMoney.battery);
      expect(s.savings.invite, isFalse);
      expect(worthOf(s.savings, 2.0), isNull);
      s.homeBatteryKwh = 5;
      expect(s.savings.gap, isNotNull);
      // c5pkg5 (concurrentie p7, kPlugBatteryEstimate on): a plug
      // battery alone without its size: no amount either; with it, one.
      s.battery = BatteryKind.plug;
      s.homeBatteryKwh = null;
      expect(s.savings.gap, isNull);
      s.plugBatteryKwh = 2;
      expect(s.savings.gap, isNotNull);
    });
  });

  group('§1.15 the evening with a heat pump', () {
    test('the heat pump counts after the sun', () {
      final plain = simulateBatteryDay(_big, _input(3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      final pump = simulateBatteryDay(_big, _input(3.6, heatingKw: 0.6),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      // Both fill (the pump's day has that much more sun).
      expect(plain.sunsetKwh, closeTo(9, 1e-9));
      expect(pump.sunsetKwh, closeTo(9, 1e-9));
      // 16:00–24:00: 7 h at 0.4 kW and 1 h at 0.25 kW, plus 8 h of pump.
      expect(plain.houseEveningKwh, closeTo(0.4 * 7 + 0.25, 1e-6));
      expect(pump.houseEveningKwh, closeTo(0.4 * 7 + 0.25 + 0.6 * 8, 1e-6));
      // Before the fix both lasted "tot de ochtend".
      expect(plain.untilMorning, isTrue);
      expect(pump.untilMorning, isFalse);
      expect(pump.emptyAtUtc, isNotNull);
    });

    test('"tot de ochtend" only with margin', () {
      // What is left at midnight covers the night's 7 h × 0.25 kW, but
      // not 1.25 times it: no "tot de ochtend", an hour instead.
      final night = 7 * houseLoadKw(someoneHome: false);
      final evening = 0.4 * 7 + 0.25;
      // Stored kWh: what comes out has the loss out (batteryOutEff).
      final need = (evening + night * 1.1) / batteryOutEff;
      final b = Battery(capacityKwh: need, usablePct: 100, powerKw: 2.5);
      final day = simulateBatteryDay(b, _input(3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(day.sunsetKwh, closeTo(need, 1e-6));
      expect(day.untilMorning, isFalse);
      final at = placeTime(day.emptyAtUtc!);
      expect(at.day, _d.day + 1);
      expect(at.hour, inInclusiveRange(5, 6));
      // With 1.3 times the night it is said.
      final more = (evening + night * 1.3) / kBatteryRoundTrip;
      final day2 = simulateBatteryDay(
          Battery(capacityKwh: more, usablePct: 100, powerKw: 2.5),
          _input(3.0),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty);
      expect(day2.untilMorning, isTrue);
    });
  });

  group('§1.13 and §1.14 off-grid', () {
    OffGrid og(DateTime levelAt) => OffGrid(
        batteryKwh: 10,
        chem: BatteryChem.lithium,
        usablePct: 100,
        baseKwhPerDay: 2.4,
        levelPct: 50,
        levelAtUtc: levelAt);

    test('what comes out of the battery takes the round trip', () {
      final start = placeToUtc(DateTime(2026, 6, 10));
      final o = offGridOutlook(og(start), [_sunDay(0, 0)],
          nowUtc: start, kwhOf: _kwhOf);
      final d = o.days.single;
      // 2.4 kWh of use without any sun: 2.4 / 0.89 out of the battery
      // (before the fix: 2.4).
      expect(d.startKwh, closeTo(5, 1e-9));
      expect(d.endKwh, closeTo(5 - 2.4 / kBatteryRoundTrip, 1e-6));
      expect(offGridRoundTrip(BatteryChem.lithium), kBatteryRoundTrip);
      // Lead-acid loses more (PNNL 2020, kLeadAcidRoundTrip).
      expect(offGridRoundTrip(BatteryChem.leadAcid), 0.82);
      expect(offGridRoundTripLine(BatteryChem.leadAcid), S.ogRendementLood(82));
    });

    test('sun that covers the use directly has no loss', () {
      final start = placeToUtc(DateTime(2026, 6, 10));
      // 0.1 kW of use, 0.1 kW of sun from 10:00 to 16:00: those hours
      // leave the battery alone.
      final o = offGridOutlook(og(start), [_sunDay(0, 0.6)],
          nowUtc: start, kwhOf: _kwhOf);
      expect(o.days.single.endKwh,
          closeTo(5 - 18 * 0.1 / kBatteryRoundTrip, 1e-6));
    });

    test('the lowest point and its hour, and the hour it runs empty', () {
      final start = placeToUtc(DateTime(2026, 6, 10));
      // Day 0 without sun, day 1 with 8 kWh from 10:00: the battery is
      // lowest at 10:00 on day 1, and well filled again at night.
      final o = offGridOutlook(og(start), [_sunDay(0, 0), _sunDay(1, 8)],
          nowUtc: start, kwhOf: _kwhOf);
      final d1 = o.days[1];
      expect(d1.lowHour, 9);
      expect(d1.lowKwh, closeTo(d1.minKwh, 1e-9));
      expect(d1.lowKwh!, lessThan(d1.endKwh));
      expect(d1.emptyHour, isNull);
      // A small battery runs empty in the night before the sun.
      final small = OffGrid(
          batteryKwh: 2,
          chem: BatteryChem.lithium,
          usablePct: 100,
          baseKwhPerDay: 2.4,
          levelPct: 50,
          levelAtUtc: start);
      final e = offGridOutlook(small, [_sunDay(0, 0), _sunDay(1, 8)],
          nowUtc: start, kwhOf: _kwhOf);
      // 1 kWh at 0.1 / 0.89 per hour: empty in the ninth hour.
      expect(e.days[0].emptyHour, 8);
      expect(e.days[0].tight, isTrue);
      expect(e.days[1].emptyHour, 0);
    });

    test('hours gone by today do not count for the lowest point', () {
      final start = placeToUtc(DateTime(2026, 6, 10));
      final now = placeToUtc(DateTime(2026, 6, 10, 20));
      final o = offGridOutlook(
          OffGrid(
              batteryKwh: 10,
              chem: BatteryChem.lithium,
              usablePct: 100,
              baseKwhPerDay: 2.4,
              levelPct: 50,
              levelAtUtc: start),
          [_sunDay(0, 8)],
          nowUtc: now,
          kwhOf: _kwhOf);
      // The day's low was at 10:00; from 20:00 on it is the day's end.
      expect(o.days.single.lowHour, 23);
    });
  });

  group('the off-grid tiles (§1.14, §1.28)', () {
    OffGridOutlook outlook() {
      final start = placeToUtc(DateTime(2026, 6, 10));
      return offGridOutlook(
          OffGrid(
              batteryKwh: 2,
              chem: BatteryChem.lithium,
              usablePct: 100,
              baseKwhPerDay: 2.4,
              levelPct: 50,
              levelAtUtc: start),
          [_sunDay(0, 0), _sunDay(1, 12)],
          nowUtc: start,
          kwhOf: _kwhOf);
    }

    Future<void> pump(WidgetTester t, TextDirection dir) async {
      await t.pumpWidget(MaterialApp(
          home: Directionality(
              textDirection: dir,
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: OffGridCard(
                          outlook: outlook(), tab: 0, onLevel: () {}))))));
      // Review 7, fix 13: the days are behind "Meer details".
      await t.tap(find.byKey(const ValueKey('offgrid_details')));
      await t.pump();
    }

    testWidgets('a tight day: "leeg" and its hour, not the evening level',
        (t) async {
      await pump(t, TextDirection.ltr);
      // Day 0 runs empty in the ninth hour.
      expect(find.text(S.ogTegelLeeg), findsWidgets);
      expect(find.text(S.ogTegelRond('08:00')), findsOneWidget);
      // Day 1 is tight too (empty from midnight), then has sun over.
      expect(find.text(S.ogTegelRond('00:00')), findsOneWidget);
    });

    // Fixer 43 (r115): Today rebuilds the day part per tab (a new key);
    // "Meer details" stays open across that switch.
    testWidgets('the details stay open when the card is built again',
        (t) async {
      Widget card(int tab) => MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: OffGridCard(
                      key: ValueKey(tab),
                      outlook: outlook(),
                      tab: 0,
                      onLevel: () {}))));
      await t.pumpWidget(card(0));
      expect(find.text(S.ogTegelLeeg), findsNothing);
      await t.tap(find.byKey(const ValueKey('offgrid_details')));
      await t.pump();
      expect(find.text(S.ogTegelLeeg), findsWidgets);
      await t.pumpWidget(card(1));
      expect(find.text(S.ogTegelLeeg), findsWidgets);
      await t.tap(find.byKey(const ValueKey('offgrid_details')));
      await t.pump();
      await t.pumpWidget(card(0));
      expect(find.text(S.ogTegelLeeg), findsNothing);
    });

    testWidgets('Arabic: the kWh value is isolated left-to-right',
        (t) async {
      useLanguage(AppLanguage.ar);
      addTearDown(() => useLanguage(AppLanguage.nl));
      final start = placeToUtc(DateTime(2026, 6, 10));
      final o = offGridOutlook(
          OffGrid(
              batteryKwh: 10,
              chem: BatteryChem.lithium,
              usablePct: 100,
              baseKwhPerDay: 1,
              levelPct: 60,
              levelAtUtc: start),
          [_sunDay(0, 12), _sunDay(1, 12)],
          nowUtc: start,
          kwhOf: _kwhOf);
      await t.pumpWidget(MaterialApp(
          home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: OffGridCard(
                          outlook: o, tab: 0, onLevel: () {}))))));
      await t.tap(find.byKey(const ValueKey('offgrid_details')));
      await t.pump();
      final plus = find.byWidgetPredicate((w) =>
          w is Text &&
          (w.data ?? '').startsWith('\u2066+') &&
          // R3-B (review 6, §9.5): the unit stands once under the strip.
          (w.data ?? '').endsWith('\u2069'));
      expect(plus, findsWidgets);
      // And never without the isolates.
      expect(
          find.byWidgetPredicate(
              (w) => w is Text && (w.data ?? '').startsWith('+')),
          findsNothing);
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final texts = [
        s.dakKwh('1,6'),
        s.dakKwh('1,6', balkon: true),
        s.planExtraKwh('0,7'),
        s.planExtraKwh('0,7', balkon: true),
        s.waaromDak('0,61', 94),
        s.waaromDak('0,61', 94, balkon: true),
        s.waaromTijdstip('0,26'),
        s.ogPlanGebruikt('1,6', '8,3'),
        s.balkonVerwacht('1,3', isToday: true),
        s.balkonVerwacht('1,3', isToday: false),
        s.batterijNietOplost,
        s.batterijNetLaden,
        s.batterijKort(null),
        s.batterijKort('5'),
        s.ogTegelLeeg,
        s.ogTegelLaagst(12),
        s.ogTegelRond('08:00'),
        s.ogRendement(89),
        s.ogRendementLood(82),
        s.accuAannames('0,4', '0,25', null),
        s.accuAannames('0,4', '0,25', '0,6'),
        s.accuBesparing('07:00', '22:00'),
        s.geldBatterijOnbekend,
      ];
      for (final t in texts) {
        expect(t.trim(), isNotEmpty, reason: l.name);
        expect(t, isNot(matches(RegExp(r'\bnull\b'))),
            reason: '${l.name}: $t');
      }
      if (l != AppLanguage.nl) {
        final nl = Strings.of(AppLanguage.nl);
        expect(s.batterijNietOplost, isNot(nl.batterijNietOplost),
            reason: l.name);
        expect(s.geldBatterijOnbekend, isNot(nl.geldBatterijOnbekend),
            reason: l.name);
      }
      // The three fixed words differ from each other (§1.16).
      expect(s.dakKwh('1'), isNot(s.planExtraKwh('1')), reason: l.name);
      expect(s.dakKwh('1'), isNot(s.dakKwh('1', balkon: true)),
          reason: l.name);
      expect(s.accuAannames('0,4', '0,25', '0,6'), contains('0,6'),
          reason: l.name);
      expect(s.ogPlanGebruikt('1,6', '8,3'), allOf(contains('1,6'), contains('8,3')),
          reason: l.name);
    }
    final nl = Strings.of(AppLanguage.nl);
    expect(nl.planExtraKwh('0,7'),
        // R3-I: review 6, §3.18 (R3-D): "ongeveer" at the start of a
        // line, with a capital.
        '${nl.approxStart(nl.withKwh('0,7'))} extra van je eigen dak door dit tijdstip');
    expect(nl.dakKwh('1,6', balkon: true),
        '${nl.approxStart(nl.withKwh('1,6'))} van je balkonset');
    expect(nl.batterijKort('5'), 'batterij ${nl.withKwh('5')}');
  });
}
