// Tester cluster gamma (30 Nov 2026): a whole year of made-up days through
// the real planner (planDays), each planner and battery switch of
// cluster gamma on against off, for a home in Utrecht. The totals must
// never get worse for the user with a switch on (less own sun, more
// sun lost above the feed-in limit, more money) unless the feature says
// why.
//
// Prices (no prices are given to the planner: it plans on the sun; the
// money is only how this test values each kWh):
//   hourly  NL/DK/BE-like day-ahead: dear in the evening, cheap at noon;
//           export at the spot part only (can go below zero);
//   fixed   one price, a small export price;
//   none    kWh only.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/gamma_year_stress_test.dart
@Tags(['slow'])
library;

import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart' show batteryGridLine;
import 'package:sunmoment/ui/today/today_model.dart';

const _lat = 52.1, _lon = 5.1;

/// One local day of hourly steps with a made-up sky: the same date always
/// gives the same sky (clear, mixed or grey).
List<WeatherStep> _sky(DateTime day) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day);
  final pick = r.nextDouble();
  final k = pick < 0.3
      ? 0.9 + 0.08 * r.nextDouble()
      : pick < 0.7
          ? 0.4 + 0.3 * r.nextDouble()
          : 0.1 + 0.15 * r.nextDouble();
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final out = <WeatherStep>[];
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, _lat, _lon).zenithDeg * pi / 180);
    // Haurwitz clear sky, times the day's sky and a little per hour.
    final clear = cz <= 0.02 ? 0.0 : 1098 * cz * exp(-0.057 / cz);
    final hourK = (k * (0.85 + 0.3 * r.nextDouble())).clamp(0.05, 1.0);
    final ghi = clear * hourK;
    final dhi = ghi * (hourK > 0.75 ? 0.2 : 0.8);
    final dni = cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz);
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: dni,
        dhi: dhi,
        temperatureC: 5 + 15 * sin(pi * (day.month - 1) / 11),
        windMs: 3));
  }
  return out;
}

/// The day-ahead part of an hourly price at [t] (EUR/kWh): dear in the
/// evening, cheap around noon in the sunny half of the year.
double _spot(DateTime t, DateTime day) {
  final h = placeFields(t).hour;
  final summer = sin(pi * (day.month - 1) / 11);
  final noon = h >= 10 && h < 16 ? -0.09 * summer : 0.0;
  final evening = h >= 17 && h < 21 ? 0.08 : 0.0;
  return 0.09 + noon + evening;
}

enum _Price { hourly, fixed, none }

/// What a year adds up to.
class _Year {
  double ownSun = 0; // kWh of the runs and the car on the own sun
  double lostAboveLimit = 0; // kWh of sun above the feed-in limit
  double carSun = 0;
  double money = 0; // what the loads cost minus what export earns
  double batteryOut = 0; // kWh the home battery gives the house
  double savedShown = 0; // the plan's own "saved" figure
  int days = 0;
  @override
  String toString() => 'own ${ownSun.toStringAsFixed(1)} kWh, car '
      '${carSun.toStringAsFixed(1)}, lost ${lostAboveLimit.toStringAsFixed(1)}, '
      'money ${money.toStringAsFixed(2)}, battery out '
      '${batteryOut.toStringAsFixed(1)}, shown ${savedShown.toStringAsFixed(1)}';
}

_Year _runYear(Settings Function() home, _Price price,
    {int stride = 1, double? exportLimitKw}) {
  final y = _Year();
  final start = DateTime(2027, 1, 1);
  for (var i = 0; i < 365; i += stride) {
    final day = DateTime(start.year, start.month, start.day + i);
    final s = home();
    final steps = _sky(day);
    final inputs = withClock(
        Clock.fixed(placeDateUtc(day.year, day.month, day.day, 6)),
        () => planDays(s, {day: steps}, day));
    final d = inputs.first;
    final plan = d.plan;
    final surplus = surplusSeries(d.acKw,
        someoneHome: s.homeOn(day), heatingKw: plan.heatingKw);
    final residual = residualAfterRuns(d.steps, surplus, plan);
    final ev = s.evPhases > 0
        ? evAdvice(
            steps: d.steps,
            residual: residual,
            verdict: plan.verdict,
            phases: s.evPhases,
            maxAmps: s.evMaxAmps,
            busy: carWaitFor(s, plan, day),
            room: carRoomFor(s, plan, day, steps: d.steps, acKw: d.acKw))
        : null;
    final carKw = ev == null ? 0.0 : ev.amps! * kEvKwPerAmpPhase * s.evPhases;
    for (var j = 0; j < d.steps.length; j++) {
      final st = d.steps[j];
      final h = st.duration.inSeconds / 3600;
      final runs = surplus[j] - residual[j];
      final runsKw = runs; // the part of the runs' draw the sun covers
      var car = 0.0;
      if (ev != null) {
        final a = st.startUtc, b = a.add(st.duration);
        final lo = a.isAfter(ev.fromUtc) ? a : ev.fromUtc;
        final hi = b.isBefore(ev.toUtc) ? b : ev.toUtc;
        if (hi.isAfter(lo)) {
          car = carKw * hi.difference(lo).inSeconds / st.duration.inSeconds;
        }
      }
      final carSun = min(car, residual[j]);
      final left = residual[j] - carSun;
      final lost =
          exportLimitKw == null ? 0.0 : max(0.0, left - exportLimitKw);
      final exported = left - lost;
      y.ownSun += (runsKw + carSun) * h;
      y.carSun += carSun * h;
      y.lostAboveLimit += lost * h;
      final spot = _spot(st.startUtc, day);
      final (pi, pe) = switch (price) {
        _Price.hourly => (spot + 0.16, spot),
        _Price.fixed => (0.27, 0.05),
        _Price.none => (0.0, 0.0),
      };
      // The car's grid part is paid at the hour's price; the runs' grid
      // part is the same energy in either plan only when they run at the
      // same hour: counted through what the sun did not cover.
      y.money += (car - carSun) * pi * h - exported * pe * h;
    }
    // The runs' whole energy is fixed; what the sun did not cover is
    // bought (at the hour each run's grid part falls in, approximated by
    // the day's mean import price).
    final runsKwh = plan.runs.fold(
        0.0, (a, r) => a + _runKwh(r.appliance));
    final runsSunKwh = [
      for (var j = 0; j < d.steps.length; j++)
        (surplus[j] - residual[j]) * d.steps[j].duration.inSeconds / 3600
    ].fold(0.0, (a, b) => a + b);
    final meanPi = switch (price) {
      _Price.hourly => 0.25,
      _Price.fixed => 0.27,
      _Price.none => 0.0,
    };
    y.money += max(0.0, runsKwh - runsSunKwh) * meanPi;
    for (final r in plan.runs) {
      y.savedShown += plan.savedKwhOf(r.appliance.id, r.startUtc);
    }
    final b = plan.battery;
    if (b != null) {
      y.batteryOut += b.houseEveningKwh +
          b.runBatteryKwh.values.fold(0.0, (a, v) => a + v);
    }
    y.days++;
  }
  return y;
}

double _runKwh(Appliance a) =>
    a.peakKw * a.peakDuration.inMinutes / 60 +
    min(0.15, a.peakKw) *
        (a.programDuration - a.peakDuration).inMinutes /
        60;

Settings _home() => Settings(placeName: 'Utrecht', lat: _lat, lon: _lon)
  ..panels = 12;

void _allOff() {
  oneHousePlanEnabled = false;
  readyByEnabled = false;
  exportLimitPlanEnabled = false;
  ownPowerLimitEnabled = false;
  batteryGridAdviceEnabled = false;
  batterySplitEfficiencyEnabled = false;
  contractCheckAllEnabled = false;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    _allOff();
  });
  tearDown(() {
    usePlaceZone(null);
    _allOff();
  });

  // Every other day keeps the run short; both clock changes of 2027 (28
  // March, 31 October) are in the set (day 86 and day 303 are even).
  const stride = 1;

  test('kReadyBy on without any end time: the year is the same', () {
    final off = _runYear(_home, _Price.hourly, stride: stride);
    readyByEnabled = true;
    final on = _runYear(_home, _Price.hourly, stride: stride);
    expect(on.ownSun, closeTo(off.ownSun, 1e-6), reason: '$on\n$off');
    expect(on.savedShown, closeTo(off.savedShown, 1e-6));
  });

  test('kReadyBy with an end time: the loss is the loss the plan shows',
      () {
    Settings late() => _home()..readyBy = {Appliance.washer.id: 13 * 60};
    final off = _runYear(late, _Price.fixed, stride: 3);
    readyByEnabled = true;
    final on = _runYear(late, _Price.fixed, stride: 3);
    // An end time can only cost own sun, never add any.
    expect(on.savedShown, lessThanOrEqualTo(off.savedShown + 1e-6),
        reason: '$on\n$off');
  });

  for (final price in _Price.values) {
    test('kExportLimitPlan (${price.name}): no more sun lost, and no worse',
        () {
      // 20 panels of 430 Wp (8.6 kWp) behind a 3 kW feed-in limit.
      Settings big() => _home()
        ..panels = 20
        ..exportLimitW = 3000;
      final off = _runYear(big, price, stride: stride, exportLimitKw: 3);
      exportLimitPlanEnabled = true;
      final on = _runYear(big, price, stride: stride, exportLimitKw: 3);
      // ignore: avoid_print
      print('export limit ${price.name}\n on  $on\n off $off');
      expect(on.lostAboveLimit, lessThanOrEqualTo(off.lostAboveLimit + 0.01),
          reason: '$on\n$off');
      if (price != _Price.none) {
        expect(on.money, lessThanOrEqualTo(off.money + 0.5),
            reason: '$on\n$off');
      }
    });
  }

  test('kExportLimitPlan without a limit: the year is the same', () {
    final off = _runYear(_home, _Price.hourly, stride: stride);
    exportLimitPlanEnabled = true;
    final on = _runYear(_home, _Price.hourly, stride: stride);
    expect(on.ownSun, closeTo(off.ownSun, 1e-6));
  });

  test('kOneHousePlan: what the car loses on the own sun in a year', () {
    Settings car() => _home()
      ..panels = 16
      ..evPhases = 1
      ..evMaxAmps = 16;
    final off = _runYear(car, _Price.hourly, stride: stride);
    oneHousePlanEnabled = true;
    final on = _runYear(car, _Price.hourly, stride: stride);
    // ignore: avoid_print
    print('one house plan\n on  $on\n off $off');
    // The car never gains own sun by waiting for the runs.
    expect(on.carSun, lessThanOrEqualTo(off.carSun + 1e-6));
  });

  for (final kwh in [3.0, 13.5]) {
    test('kBatterySplitEfficiency ($kwh kWh): the battery never gives less',
        () {
      Settings bat() => _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = kwh;
      final off = _runYear(bat, _Price.fixed, stride: 2);
      batterySplitEfficiencyEnabled = true;
      final on = _runYear(bat, _Price.fixed, stride: 2);
      // ignore: avoid_print
      print('split $kwh\n on  $on\n off $off');
      expect(on.batteryOut, greaterThanOrEqualTo(off.batteryOut - 0.01),
          reason: '$on\n$off');
      // The same round trip: never more than a few percent apart.
      expect(on.batteryOut, lessThanOrEqualTo(off.batteryOut * 1.08 + 0.5));
    });
  }
  for (final limit in [25.0, 5.8]) {
    test('kOwnPowerLimit ($limit kW): the car loses sun only where the '
        'limit asks', () {
      Settings car() => _home()
        ..panels = 16
        ..evPhases = 1
        ..evMaxAmps = 16
        ..powerLimitKw = limit;
      final off = _runYear(car, _Price.hourly, stride: stride);
      ownPowerLimitEnabled = true;
      final on = _runYear(car, _Price.hourly, stride: stride);
      // ignore: avoid_print
      print('own power limit $limit\n on  $on\n off $off');
      if (limit >= 10) {
        expect(on.carSun, closeTo(off.carSun, 1e-6));
      } else {
        expect(on.carSun, lessThanOrEqualTo(off.carSun + 1e-6));
      }
    });
  }

  test('kExportLimitPlan with a home battery: no worse', () {
    Settings big() => _home()
      ..panels = 20
      ..exportLimitW = 3000
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 5;
    final off = _runYear(big, _Price.hourly, stride: 3, exportLimitKw: 3);
    exportLimitPlanEnabled = true;
    final on = _runYear(big, _Price.hourly, stride: 3, exportLimitKw: 3);
    // ignore: avoid_print
    print('export limit + battery\n on  $on\n off $off');
    expect(on.savedShown, greaterThanOrEqualTo(off.savedShown - 0.5));
    expect(on.batteryOut, greaterThanOrEqualTo(off.batteryOut - 0.5));
  });

  for (final kwh in [3.0, 15.0]) {
    test('kBatteryGridAdvice ($kwh kWh, cheap nights): every advised range '
        'holds a realistic amount', () {
      useLanguage(AppLanguage.nl);
      batteryGridAdviceEnabled = true;
      final s = _home()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = kwh
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60)],
            prices: {Band.offPeak: 0.25, Band.peak: 0.36},
            currency: 'EUR');
      var advised = 0, notNeeded = 0;
      for (var i = 0; i < 365; i += 2) {
        final day = DateTime(2027, 1, 1 + i);
        final next = DateTime(2027, 1, 2 + i);
        final at = placeDateUtc(day.year, day.month, day.day, 20);
        final line = withClock(Clock.fixed(at), () {
          final ins = planDays(s, {day: _sky(day), next: _sky(next)}, day);
          final days = [
            for (final d in ins.take(2))
              DayData(d.day, d.steps, d.acKw, d.plan, null)
          ];
          return batteryGridLine(s, days);
        });
        if (line == null) continue;
        if (line == S.accuNetNiet) {
          notNeeded++;
          continue;
        }
        advised++;
        final m = RegExp(r'ongeveer (\d+) tot (\d+)').firstMatch(line)!;
        final lo = int.parse(m.group(1)!), hi = int.parse(m.group(2)!);
        expect(lo, lessThanOrEqualTo(hi));
        expect(hi, lessThanOrEqualTo(kwh));
        // The house in tomorrow's dear hours (07-23), heat pump left out
        // (none here), through the battery: never more than that.
        expect(hi, lessThanOrEqualTo(0.4 * 16 / 0.89 + 1e-9), reason: line);
      }
      // ignore: avoid_print
      print('grid advice $kwh: $advised advised, $notNeeded not needed');
      expect(advised + notNeeded, greaterThan(0));
    });
  }
}
