// Group AF (round 6): home battery, car and boiler: the battery check's
// first day, the battery line's empty time, the car's power at the
// country's voltage, the measured charge power and the level sheet.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/battery_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/power_limit.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/live_service.dart' show highestEvKw;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/battery_check_card.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show evPlugInTooSmall;
import 'package:sunmoment/ui/today/today_model.dart' show DayData;

DayPlan _plan({List<PlannedRun> runs = const []}) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: runs,
    );

BatteryDayInput _input(DateTime day, double kw) {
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
  return (
    day: day,
    steps: steps,
    acKw: ac,
    plan: _plan(),
    someoneHome: true,
    homeEvening: true,
  );
}

BatteryDay _day(DateTime day, {DateTime? emptyAt, double evening = 4}) =>
    BatteryDay(
        day: day,
        battery: const Battery(capacityKwh: 10, usablePct: 90),
        startKwh: 0,
        startFrom: BatteryStart.carried,
        chargedKwh: 6,
        sunEndUtc: placeToUtc(DateTime(day.year, day.month, day.day, 17)),
        sunsetKwh: evening,
        runs: const [],
        runBatteryKwh: const {},
        runSavedKwh: const {},
        houseEveningKwh: 2,
        emptyAtUtc: emptyAt,
        eveningHours: 10,
        untilMorning: false,
        carFromBatteryKwh: 0,
        endKwh: 0);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('AF: battery check', () {
    test('two days alike give the same amount: the first no longer starts '
        'empty', () {
      // Before: the first day counted only its evening up to midnight
      // (its night and morning had nothing to take), so "low" was far
      // under "high" for two days with the same sun.
      final days = [
        _input(DateTime(2026, 6, 10), 3),
        _input(DateTime(2026, 6, 11), 3),
      ];
      for (final size in kBatteryCheckSizes) {
        final r = batteryCheck(size, days)!;
        expect(r.days, 2);
        expect(r.high - r.low, lessThan(0.05), reason: '$size kWh: $r');
      }
    });

    test('the low end grows with the size where the sun allows it', () {
      final days = [
        _input(DateTime(2026, 6, 10), 4),
        _input(DateTime(2026, 6, 11), 4),
        _input(DateTime(2026, 6, 12), 4),
      ];
      final small = batteryCheck(5, days)!;
      final large = batteryCheck(15, days)!;
      expect(large.low, greaterThan(small.low + 0.5));
    });

    testWidgets('the size chips are read as kilowatt-hours', (t) async {
      final handle = t.ensureSemantics();
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..panels = 10;
      final d = _input(DateTime(2026, 6, 10), 3);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: BatteryCheckCard(settings: s, days: [
        DayData(d.day, d.steps, d.acKw, d.plan, null, hasForecast: true),
      ]))));
      for (final k in kBatteryCheckSizes) {
        expect(find.bySemanticsLabel(RegExp('^${S.kwhSpoken(k.round())}')),
            findsOneWidget,
            reason: '$k');
      }
      handle.dispose();
    });
  });

  group('AF: the battery line', () {
    test('the empty time after midnight to the quarter, as the (i) sheet',
        () {
      final day = DateTime(2026, 12, 10);
      final empty = placeToUtc(DateTime(2026, 12, 11, 3, 49));
      final plan = _plan().withBattery(_day(day, emptyAt: empty));
      final text = BatteryPlanLine.eveningText(plan)!;
      expect(text, contains('03:45'));
      expect(text, isNot(contains('03:49')));
      expect(BatteryPlanLine.eveningText(plan, isToday: false),
          contains('03:45'));
    });
  });

  group('AF: the car at the country\'s voltage', () {
    test('United States: a 1 kW plug-in set is not too small for a car on '
        '120 V', () {
      final s = Settings(placeName: 'Salt Lake City', lat: 40.76, lon: -111.9)
        ..placeCc = 'US'
        ..evPhases = 1
        ..evMaxAmps = 16
        ..plugInSolar = true
        ..plugInWatts = 800;
      // The sun window counts 6 A × 120 V = 0,72 kW; before, this said
      // 6 A × 240 V = 1,44 kW and gave the car no sun at all.
      if (s.plugInCapWatts >= 720) {
        expect(evPlugInTooSmall(s), isFalse);
      }
      s.plugInWatts = 600;
      if (s.plugInCapWatts < 720) expect(evPlugInTooSmall(s), isTrue);
      // Elsewhere as before: 6 A × 230 V = 1,38 kW.
      final nl = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..placeCc = 'NL'
        ..evPhases = 1
        ..plugInSolar = true
        ..plugInWatts = 800;
      expect(evPlugInTooSmall(nl), isTrue);
    });

    test('the power limit counts the car at the voltage of its window', () {
      final day = DateTime(2026, 6, 10);
      DateTime at(int h) => placeToUtc(DateTime(2026, 6, 10, h));
      final ev = FlexAdvice(fromUtc: at(11), toUtc: at(14), amps: 16, kwh: 4);
      final us = stackedPeak(_plan(), someoneHome: true,
          ev: ev, evPhases: 1, cc: 'US')!;
      final nl = stackedPeak(_plan(), someoneHome: true,
          ev: ev, evPhases: 1, cc: 'NL')!;
      final base = baseLoadKw(someoneHome: true, heatingKw: 0);
      expect(us.kw - base, closeTo(16 * 0.120, 1e-9));
      expect(nl.kw - base, closeTo(16 * 0.230, 1e-9));
      expect(day.day, 10);
    });
  });

  group('AF: the measured charge power', () {
    test('the highest steady power is kept, not a lower one after it', () {
      expect(highestEvKw(null, null), isNull);
      expect(highestEvKw(null, 7.2), 7.2);
      // The car followed the sun window's 8 A: 1,8 kW is no reason to put
      // the highest current down.
      expect(highestEvKw(7.2, 1.8), 7.2);
      expect(highestEvKw(3.7, 11.0), 11.0);
      expect(highestEvKw(7.2, null), 7.2);
    });
  });

  group('AF: "Hoe vol is hij nu?" starts from a linked battery', () {
    final now = DateTime.utc(2026, 6, 10, 12);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10
      ..homeBatteryLevelPct = 20;
    test('a fresh measured percent first', () {
      final r = LiveReading(at: now, source: 'evcc', batterySocPct: 63.4);
      expect(homeBatteryStartPct(s, now, live: r), 63);
    });
    test('a stale or empty reading: as before', () {
      final old = LiveReading(
          at: now.subtract(const Duration(hours: 2)),
          source: 'evcc',
          batterySocPct: 63);
      expect(homeBatteryStartPct(s, now, live: old), 20);
      final none = LiveReading(at: now, source: 'evcc', gridW: 300);
      expect(homeBatteryStartPct(s, now, live: none), 20);
      expect(homeBatteryStartPct(s, now), 20);
    });
  });

  test('AF: amperes stay with their number in every language', () {
    final bad = RegExp(r'\d A\b');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.autoKort(1, 16),
        S.autoKort(3, 16),
        S.autoOp1FaseStroom(10),
        S.autoAanname(16, 'X'),
        S.autoAanname(16, 'X', phases: false),
        S.eigenGrensUitleg,
        S.autoAdvies('11:00', '15:00', 10, '6'),
        S.autoOchtend('11:00', '15:00', 10),
        S.auto2Advies('11:00', '15:00', 10, '6'),
      ]) {
        expect(bad.hasMatch(t), isFalse, reason: '$l: $t');
      }
    }
  });
}
