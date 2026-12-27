// A whole year of made-up days (synthetic weather, no measured data)
// through the real planner for homes with and without hours without power on
// a schedule: no advised run, car window or boiler block ever touches such
// an hour, and how much of the own sun stays in use.
@Tags(['slow'])
library;

import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/outage_windows.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart' show sunShareAfter;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';

typedef _Home = ({
  String name,
  double lat,
  double lon,
  String cc,
  String zone,
  List<OutageSlot> slots,
});

// The slots are examples, not a published schedule of these towns.
const _homes = <_Home>[
  (
    name: 'Johannesburg', lat: -26.2, lon: 28.05, cc: 'ZA',
    zone: 'Africa/Johannesburg',
    slots: [
      OutageSlot(600, 750, days: {1, 3, 5}),
      OutageSlot(840, 990, days: {2, 4, 6}),
      OutageSlot(1320, 30),
    ],
  ),
  (
    name: 'Lagos', lat: 6.45, lon: 3.4, cc: 'NG', zone: 'Africa/Lagos',
    slots: [OutageSlot(360, 540), OutageSlot(720, 960)],
  ),
  (
    name: 'Beirut', lat: 33.89, lon: 35.5, cc: 'LB', zone: 'Asia/Beirut',
    slots: [OutageSlot(480, 660), OutageSlot(780, 900), OutageSlot(1380, 300)],
  ),
  (
    name: 'Utrecht', lat: 52.1, lon: 5.1, cc: 'NL', zone: 'Europe/Amsterdam',
    slots: [],
  ),
];

/// One local day of hourly steps with a made-up sky; the same date and
/// place always give the same sky.
List<WeatherStep> _sky(DateTime day, _Home h) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day);
  final pick = r.nextDouble();
  final k = pick < 0.4
      ? 0.9 + 0.08 * r.nextDouble()
      : pick < 0.75
          ? 0.4 + 0.3 * r.nextDouble()
          : 0.1 + 0.15 * r.nextDouble();
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final out = <WeatherStep>[];
  for (var t = placeDateUtc(day.year, day.month, day.day);
      t.isBefore(to);
      t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, h.lat, h.lon).zenithDeg * pi / 180);
    final clear = cz <= 0.02 ? 0.0 : 1098 * cz * exp(-0.057 / cz);
    final hourK = (k * (0.85 + 0.3 * r.nextDouble())).clamp(0.05, 1.0);
    final ghi = clear * hourK;
    final dhi = ghi * (hourK > 0.75 ? 0.2 : 0.8);
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz),
        dhi: dhi,
        temperatureC: 20,
        windMs: 3));
  }
  return out;
}

Settings _settings(_Home h, {bool panels = true, bool battery = false}) =>
    Settings(
        placeName: h.name,
        lat: h.lat,
        lon: h.lon,
        placeCc: h.cc,
        placeTz: h.zone,
        panels: 12,
        applianceIds: {
          'wasmachine', 'vaatwasser', 'wasdroger',
        })
      ..hasPanels = panels
      ..evPhases = 1
      ..evMaxAmps = 16
      ..boiler = BoilerKind.electric
      ..homeBatteryKwh = battery ? 8 : null;

class _Year {
  double ownSun = 0;
  double carSun = 0, handSun = 0;
  int byHand = 0, runs = 0, plans = 0, noRuns = 0;
  final touched = <String>[];
  @override
  String toString() => '$runs runs on $plans days ($noRuns without a run), '
      '$byHand by hand (${handSun.toStringAsFixed(0)} kWh sun), '
      'own sun of the runs ${ownSun.toStringAsFixed(0)} kWh, of the car '
      '${carSun.toStringAsFixed(0)} kWh';
}

_Year _year(_Home h, {required bool slots, bool battery = false}) {
  usePlaceZone(h.zone);
  final y = _Year();
  final cuts = OutageWindows(h.slots);
  final sky = {
    for (var i = 0; i < 367; i++)
      DateTime(2027, 1, 1 + i): _sky(DateTime(2027, 1, 1 + i), h),
  };
  for (var i = 0; i < 365; i++) {
    final day = DateTime(2027, 1, 1 + i);
    final next = DateTime(2027, 1, 2 + i);
    final s = _settings(h, battery: battery)
      ..outages = slots ? h.slots : const [];
    void check(String what, DateTime a, DateTime b) {
      if (slots && cuts.touches(a, b)) y.touched.add('$what $a - $b');
    }

    // In the morning, and once more at noon: a late run is advised then.
    for (final hour in const [6, 12]) {
      final now = placeDateUtc(day.year, day.month, day.day, hour);
      withClock(Clock.fixed(now), () {
        final days = planDays(s, {day: sky[day]!, next: sky[next]!}, day);
        for (final d in days) {
          for (final v in runViews(d.plan, now)) {
            if (v.over) continue;
            check('${v.applianceId} at $hour', v.shownStartUtc, v.readyUtc);
            check('${v.applianceId} by hand', v.handStartUtc,
                v.handStartUtc.add(v.run.appliance.programDuration));
          }
          for (final e in d.plan.battery?.runs ?? const <PlannedRun>[]) {
            check('battery ${e.appliance.id}', e.startUtc, e.endUtc);
          }
        }
        if (hour != 6) return;
        final d = days.first;
        y.plans++;
        y.runs += d.plan.runs.length;
        if (d.plan.runs.isEmpty) y.noRuns++;
        for (final r in d.plan.runs) {
          check('plan ${r.appliance.id}', r.startUtc, r.endUtc);
        }
        final byHand = handStartsFor(s, d.plan, day, fromUtc: now);
        y.byHand += byHand.length;
        for (final e in byHand.entries) {
          final a = s.toAppliances().firstWhere((a) => a.id == e.key);
          check('hand ${e.key}', e.value, e.value.add(a.programDuration));
          y.handSun += offGridRunKwh(a, s.planContext()) *
              sunShareAfter(a, e.value, d.plan.gain!.sun, d.plan.runs,
                  refit: true);
        }
        final surplus = surplusSeries(d.acKw,
            someoneHome: s.homeOn(day), heatingKw: d.plan.heatingKw);
        final left = residualAfterRuns(d.steps, surplus, d.plan);
        for (var j = 0; j < surplus.length; j++) {
          y.ownSun += surplus[j] - left[j];
        }
        final ev = evAdvice(
            steps: d.steps,
            residual: left,
            verdict: d.plan.verdict,
            phases: 1,
            maxAmps: 16,
            busy: carWaitFor(s, d.plan, day),
            room: carRoomFor(s, d.plan, day, steps: d.steps, acKw: d.acKw));
        if (ev != null) {
          check('car', ev.fromUtc, ev.toUtc);
          y.carSun += ev.kwh;
        }
        final b = s.boilerClockShown;
        if (b != null) {
          check('boiler', placeDateUtc(day.year, day.month, day.day, b.fromHour),
              placeDateUtc(day.year, day.month, day.day, b.toHour));
        }
      });
    }
  }
  return y;
}

void main() {
  tearDown(() {
    outageWindowsEnabled = kOutageWindows;
    usePlaceZone(null);
  });

  for (final h in _homes) {
    test('a year in ${h.name}', () {
      final without = _year(h, slots: false), with_ = _year(h, slots: true);
      // ignore: avoid_print
      print('${h.name} without slots: $without\n'
          '${h.name} with its slots:  $with_ '
          '(${(100 * (with_.ownSun + with_.handSun) / without.ownSun).round()}% runs, '
          '${without.carSun == 0 ? '-' : (100 * with_.carSun / without.carSun).round()}% car)');
      expect(with_.touched, isEmpty);
      expect(without.runs, greaterThan(0));
      expect(with_.runs + with_.byHand, greaterThan(100));
      if (h.slots.isEmpty) expect('$with_', '$without');
    }, timeout: const Timeout(Duration(minutes: 9)));
  }

  test('a year with a home battery in Beirut', () {
    final y = _year(_homes[2], slots: true, battery: true);
    expect(y.touched, isEmpty);
    expect(y.runs, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 9)));

  test('a year on the price without panels', () {
    for (final h in _homes) {
      usePlaceZone(h.zone);
      final cuts = OutageWindows(h.slots);
      var runs = 0;
      for (var i = 0; i < 365; i++) {
        final day = DateTime(2027, 1, 1 + i);
        final s = _settings(h, panels: false)
          // Cheap in the night, or every other week from 11 to 18.
          ..contract = Contract(kind: ContractKind.timeOfUse, blocks: [
            i ~/ 7 % 2 == 0
                ? const HourBlock(1380, 420)
                : const HourBlock(660, 1080)
          ])
          ..outages = h.slots;
        for (final hour in const [7, 13, 20]) {
          final now = placeDateUtc(day.year, day.month, day.day, hour);
          withClock(Clock.fixed(now), () {
            final p = pricePlan(s, day, nowUtc: now, isToday: true);
            for (final r in p?.runs ?? const <CheapRun>[]) {
              runs++;
              expect(cuts.touches(r.startUtc, r.endUtc), isFalse,
                  reason: '${h.name} $day $hour: ${r.applianceIds}');
            }
            if (p == null || p.runs.isEmpty) return;
            for (final v in runViews(pricePlanAsDay(p, s), now)) {
              if (v.over) continue;
              expect(cuts.touches(v.shownStartUtc, v.readyUtc), isFalse,
                  reason: '${h.name} $day $hour shown ${v.applianceId}');
            }
          });
        }
      }
      expect(runs, greaterThan(300), reason: h.name);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));

  test('no slots or the switch off: the same plan, to the letter', () {
    final h = _homes[3];
    usePlaceZone(h.zone);
    String plan(List<OutageSlot> slots) {
      final day = DateTime(2027, 6, 14);
      final now = placeDateUtc(2027, 6, 14, 6);
      return withClock(Clock.fixed(now), () {
        final s = _settings(h)..outages = slots;
        final d = planDays(s, {day: _sky(day, h)}, day).first;
        return jsonEncode([
          for (final r in d.plan.runs) '${r.appliance.id} ${r.startUtc}',
          '${d.plan.windowStartUtc}', '${d.plan.windowEndUtc}',
          '${d.plan.quiet}',
        ]);
      });
    }

    final free = plan(const []);
    outageWindowsEnabled = false;
    expect(plan(const [OutageSlot(600, 900)]), free);
    outageWindowsEnabled = true;
    expect(plan(const [OutageSlot(600, 900)]), isNot(free));
  });
}
