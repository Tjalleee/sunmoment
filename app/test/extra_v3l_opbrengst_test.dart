// Group L (round 3, yield): the planner measured against what the
// panels could give. Each test compares the plan with and without a
// change, on a made-up day or a made-up year, and proves the gain in kWh
// of own sun (the planner's own measure: the run's measured shape,
// [sunShareAfter] with refit, the runs before it taking their part).
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/money_starts.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show PriceHour, PriceRank;
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/small_surplus.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

/// One local day of hourly steps for [day] in the town's zone, with the
/// AC power per local hour from [ac] (missing hours: 0).
(List<WeatherStep>, List<double>) _day(DateTime day, List<double> ac) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final steps = <WeatherStep>[];
  final kw = <double>[];
  var h = 0;
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final p = h < ac.length ? ac[h] : 0.0;
    steps.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: p * 250,
        dni: 0,
        dhi: p * 250,
        temperatureC: 5,
        windMs: 3));
    kw.add(p);
    h++;
  }
  return (steps, kw);
}

/// The kWh of [apps] the sun covers in [plan] (the planner's measured
/// shape, runs sharing the sun); an appliance the plan leaves out runs at
/// an ordinary moment (the mean over 07:00–22:00).
double _ownSun(DayPlan plan, List<Appliance> apps, SunPower sun,
    DateTime day) {
  var kwh = 0.0;
  for (final a in apps) {
    final r = plan.runs.where((r) => r.appliance.id == a.id).firstOrNull;
    if (r != null) {
      kwh += sunShareAfter(a, r.startUtc, sun,
              earlierRuns(plan.runs, a.id, r.startUtc),
              refit: true) *
          planRunKwh(a);
      continue;
    }
    var sum = 0.0, n = 0;
    for (var q = 7 * 4; q < 22 * 4; q++) {
      sum += sunShareAt(
          a,
          placeDateUtc(day.year, day.month, day.day, q ~/ 4, (q % 4) * 15),
          sun,
          refit: true);
      n++;
    }
    kwh += sum / n * planRunKwh(a);
  }
  return kwh;
}

/// A made-up sky for [day]: clear, mixed, grey, or sun only in the
/// morning or only in the afternoon; the same date gives the same sky.
List<WeatherStep> _sky(DateTime day, double lat, double lon) {
  final r = Random(day.year * 1000 + day.month * 40 + day.day);
  final pick = r.nextDouble();
  final type = pick < 0.25
      ? 0
      : pick < 0.55
          ? 1
          : pick < 0.75
              ? 2
              : pick < 0.87
                  ? 3
                  : 4;
  final k = switch (type) {
    0 => 0.9 + 0.08 * r.nextDouble(),
    1 => 0.4 + 0.3 * r.nextDouble(),
    _ => 0.1 + 0.15 * r.nextDouble(),
  };
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  final out = <WeatherStep>[];
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    final mid = t.add(const Duration(minutes: 30));
    final cz = cos(solarPosition(mid, lat, lon).zenithDeg * pi / 180);
    final clear = cz <= 0.02 ? 0.0 : 1098 * cz * exp(-0.057 / cz);
    final h = placeFields(t).hour;
    var kk = k;
    if (type == 3) kk = h < 12 ? 0.92 : 0.15;
    if (type == 4) kk = h >= 13 ? 0.92 : 0.15;
    final hourK = (kk * (0.85 + 0.3 * r.nextDouble())).clamp(0.05, 1.0);
    final ghi = clear * hourK;
    final dhi = ghi * (hourK > 0.75 ? 0.2 : 0.8);
    final dni = cz <= 0.02 ? 0.0 : max(0.0, (ghi - dhi) / cz);
    out.add(WeatherStep(
        startUtc: t,
        duration: const Duration(hours: 1),
        ghi: ghi,
        dni: dni,
        dhi: dhi,
        temperatureC: 8,
        windMs: 3));
  }
  return out;
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugPlanOrderOnly = false;
    debugNoWashBeforeSun = false;
    debugNoGreyRuns = false;
    debugNoMoneyStarts = false;
  });

  _evGroup();
  _textGroup();
  _washFirstGroup();
  _washGuardGroup();
  _greyGroup();
  _smallGroup();

  group('L1: other orders on a short window', () {
    // Sun only from 13:00 to 16:00 (a winter afternoon: the sky of 17
    // January 2027 in the made-up year below).
    final day = DateTime(2027, 1, 17);
    const ac = <double>[
      0.0, 0, 0, 0, 0, 0, 0, 0, 0, //
      0.03, 0.11, 0.13, 0.18, 2.84, 2.13, 1.61, 0.34,
    ];
    DayPlan plan() {
      final (steps, kw) = _day(day, ac);
      return buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: const [Appliance.washer, Appliance.dishwasher],
          someoneHome: true,
          capacityKw: 4.2,
          honest: true,
          afterSun: true);
    }

    test('both machines fit when the dishwasher goes first', () {
      debugPlanOrderOnly = true;
      final before = plan();
      debugPlanOrderOnly = false;
      final after = plan();
      expect(before.runs.map((r) => r.appliance.id), [Appliance.washer.id]);
      expect(after.runs.map((r) => r.appliance.id),
          [Appliance.dishwasher.id, Appliance.washer.id]);
      // Every run still starts in the window.
      for (final r in after.runs) {
        expect(r.startUtc.isBefore(after.windowStartUtc!), isFalse);
        expect(r.startUtc.isBefore(after.windowEndUtc!), isTrue);
      }
      final (steps, kw) = _day(day, ac);
      final sun = SunPower(steps, kw, baseLoadKw(someoneHome: true));
      const apps = [Appliance.washer, Appliance.dishwasher];
      final gained = _ownSun(after, apps, sun, day) -
          _ownSun(before, apps, sun, day);
      // 0.83 -> 1.51 kWh of the two runs' 1.55 kWh on the own sun.
      expect(gained, greaterThan(0.5), reason: 'kWh own sun gained');
    });

    test('a long sunny day keeps the fixed order (nothing to gain)', () {
      final (steps, kw) = _day(day, [
        for (var h = 0; h < 24; h++) h >= 9 && h < 16 ? 3.0 : 0.0,
      ]);
      DayPlan p() => buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: const [Appliance.washer, Appliance.dishwasher],
          someoneHome: true,
          capacityKw: 4.2);
      debugPlanOrderOnly = true;
      final before = p();
      debugPlanOrderOnly = false;
      final after = p();
      expect([for (final r in after.runs) (r.appliance.id, r.startUtc)],
          [for (final r in before.runs) (r.appliance.id, r.startUtc)]);
    });
  });

  test('L1: a made-up year in Utrecht: more own sun, never a worse day',
      () {
    // The planner's own orders alone, before the choice by money.
    debugNoMoneyStarts = true;
    const lat = 52.1, lon = 5.1;
    var old = 0.0, now = 0.0, better = 0;
    for (var i = 0; i < 365; i += 4) {
      final day = DateTime(2027, 1, 1 + i);
      final s = Settings(placeName: 'Utrecht', lat: lat, lon: lon)
        ..panels = 12;
      final steps = _sky(day, lat, lon);
      DayInputs run() => withClock(
          Clock.fixed(placeDateUtc(day.year, day.month, day.day, 5)),
          () => planDays(s, {day: steps}, day)).first;
      debugPlanOrderOnly = true;
      final a = run();
      debugPlanOrderOnly = false;
      final b = run();
      final apps = s.toAppliances();
      final sun = SunPower(
          a.steps,
          a.acKw,
          baseLoadKw(
              someoneHome: s.homeOn(day), heatingKw: a.plan.heatingKw));
      final x = _ownSun(a.plan, apps, sun, day);
      final y = _ownSun(b.plan, apps, sun, day);
      expect(y, greaterThanOrEqualTo(x - 0.01), reason: '$day');
      if (y > x + 0.05) better++;
      old += x;
      now += y;
    }
    // Measured on 22 December 2026: 92 days, 97.5 -> 102.9 kWh (+5.5%),
    // 9 days better, none worse.
    expect(now, greaterThan(old * 1.04), reason: '$old -> $now');
    expect(better, greaterThan(3));
  });
}

void _evGroup() {
  group('L2: the car picks the sunnier of two equal stretches', () {
    test('a weak morning no longer beats a strong afternoon', () {
      final day = DateTime(2027, 5, 10);
      // Two stretches of two hours above the 6 A minimum (1.38 kW on one
      // phase), the afternoon one twice as strong.
      final (steps, _) = _day(day, const []);
      final residual = [
        for (var h = 0; h < 24; h++)
          h == 9 || h == 10
              ? 1.6
              : h == 14 || h == 15
                  ? 3.4
                  : 0.0,
      ];
      final ev = evAdvice(
          steps: steps,
          residual: residual,
          verdict: DayVerdict.zonnig,
          phases: 1,
          maxAmps: 16)!;
      expect(placeTime(ev.fromUtc), DateTime(2027, 5, 10, 14));
      expect(placeTime(ev.toUtc), DateTime(2027, 5, 10, 16));
      // Before: 09:00-11:00 at 6 A, 2.76 kWh; now 14 A, about 6.4 kWh.
      expect(ev.kwh, greaterThan(6.0));
    });
  });
}

void _smallGroup() {
  test('L3: small things pick the sunnier of two equal stretches', () {
    final day = DateTime(2027, 5, 10);
    final (steps, _) = _day(day, const []);
    // A charger of 200 W: two stretches of two hours with room for it,
    // the afternoon one with twice as much to spare.
    final surplus = [
      for (var h = 0; h < 24; h++)
        h == 9 || h == 10
            ? 0.25
            : h == 14 || h == 15
                ? 0.5
                : 0.0,
    ];
    final w = smallSurplusWindow(steps, surplus, needW: 200)!;
    expect(placeTime(w.fromUtc), DateTime(2027, 5, 10, 14));
    expect(w.watts, 500);
  });
}

const _three = [Appliance.washer, Appliance.dishwasher, Appliance.dryer];

void _washFirstGroup() {
  group('L6: on a short day wash before the sun, dry in it', () {
    // Sun from 09:00 to 12:00, a window of 10:00-12:00 (22 January 2027
    // in the made-up year).
    final day = DateTime(2027, 1, 22);
    const ac = <double>[
      0.0, 0, 0, 0, 0, 0, 0, 0, 0, //
      1.01, 2.05, 2.61, 0.18, 0.20, 0.14, 0.09, 0.01,
    ];
    DayPlan plan(
        {List<Appliance> apps = _three,
        bool home = true,
        QuietHours? quiet}) {
      final (steps, kw) = _day(day, ac);
      return buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: apps,
          someoneHome: home,
          capacityKw: 4.2,
          honest: true,
          afterSun: true,
          quiet: quiet);
    }

    double own(DayPlan p, List<Appliance> apps) {
      final (steps, kw) = _day(day, ac);
      return _ownSun(
          p, apps, SunPower(steps, kw, baseLoadKw(someoneHome: true)), day);
    }

    test('the dryer gets the window, the wash is done before it', () {
      debugNoWashBeforeSun = true;
      final before = plan();
      debugNoWashBeforeSun = false;
      final after = plan();
      expect(before.runs.map((r) => r.appliance.id),
          isNot(contains(Appliance.dryer.id)));
      final ids = {for (final r in after.runs) r.appliance.id};
      // Every run of before is still planned, plus the dryer.
      expect(ids, containsAll({for (final r in before.runs) r.appliance.id}));
      expect(ids, contains(Appliance.dryer.id));
      final wash =
          after.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
      final dry =
          after.runs.firstWhere((r) => r.appliance.id == Appliance.dryer.id);
      expect(wash.startUtc.isBefore(after.windowStartUtc!), isTrue);
      expect(placeTime(wash.startUtc).hour, greaterThanOrEqualTo(7));
      expect(dry.startUtc.isBefore(washerDoneAt(wash)), isFalse);
      expect(dry.startUtc.isBefore(after.windowStartUtc!), isFalse);
      // The dishwasher starts early too, so all three get their sun.
      expect(after.beforeSun, {Appliance.washer.id, Appliance.dishwasher.id});
      expect(after.runs, hasLength(3));
      expect(before.beforeSun, isEmpty);
      expect(own(after, _three), greaterThan(own(before, _three) + 0.5));
    });

    test('never in the quiet hours', () {
      final p = plan(quiet: const QuietHours(22, 10));
      for (final r in p.runs) {
        expect(runTouchesQuiet(p.quiet, r.appliance, r.startUtc), isFalse);
      }
      expect(p.beforeSun, isEmpty);
    });

    test('never past the washer\'s own end time', () {
      final washer = Appliance.washer.copyWith(readyBy: const Duration(hours: 9));
      final p = plan(apps: [washer, Appliance.dishwasher, Appliance.dryer]);
      for (final r in p.runs) {
        expect(pastReadyBy(r.appliance, r.startUtc), isFalse);
      }
    });

    test('nobody home: no dryer, so no early wash', () {
      final p = plan(home: false);
      expect(p.beforeSun, isEmpty);
      expect(p.runs.map((r) => r.appliance.id),
          isNot(contains(Appliance.dryer.id)));
    });

    test('without a dryer nothing changes', () {
      const two = [Appliance.washer, Appliance.dishwasher];
      debugNoWashBeforeSun = true;
      final before = plan(apps: two);
      debugNoWashBeforeSun = false;
      final after = plan(apps: two);
      expect([for (final r in after.runs) (r.appliance.id, r.startUtc)],
          [for (final r in before.runs) (r.appliance.id, r.startUtc)]);
    });
  });

  test('L6: a made-up year with a dryer: more own sun, never a worse day',
      () {
    // The planner's own orders alone, before the choice by money.
    debugNoMoneyStarts = true;
    const lat = 52.1, lon = 5.1;
    var old = 0.0, now = 0.0, better = 0;
    for (var i = 0; i < 365; i += 4) {
      final day = DateTime(2027, 1, 1 + i);
      final s = Settings(placeName: 'Utrecht', lat: lat, lon: lon)
        ..panels = 12
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'};
      final steps = _sky(day, lat, lon);
      DayInputs run() => withClock(
          Clock.fixed(placeDateUtc(day.year, day.month, day.day, 5)),
          () => planDays(s, {day: steps}, day)).first;
      debugNoWashBeforeSun = true;
      final a = run();
      debugNoWashBeforeSun = false;
      final b = run();
      final apps = s.toAppliances();
      final sun = SunPower(a.steps, a.acKw,
          baseLoadKw(someoneHome: s.homeOn(day), heatingKw: a.plan.heatingKw));
      final x = _ownSun(a.plan, apps, sun, day);
      final y = _ownSun(b.plan, apps, sun, day);
      expect(y, greaterThanOrEqualTo(x - 0.01), reason: '$day');
      if (y > x + 0.05) better++;
      old += x;
      now += y;
    }
    // Measured on 22 December 2026: 92 days, 244.9 -> 250.0 kWh (+2.1%),
    // 5 days better, none worse. Again with the guard (the wash after the
    // 07:30 message plus a quarter): the same, every early wash already
    // started after 07:45.
    expect(now, greaterThan(old), reason: '$old -> $now');
    expect(better, greaterThan(0));
  });
}

void _greyGroup() {
  group('L5: a grey day names the best moment that still helps', () {
    final day = DateTime(2027, 1, 10);
    // A grey January day: at most 0.97 kW from a 4.2 kW roof.
    const ac = <double>[
      0.0, 0, 0, 0, 0, 0, 0, 0, 0, //
      0.17, 0.54, 0.73, 0.97, 0.97, 0.57, 0.44, 0.01,
    ];
    DayPlan plan({bool home = true, bool onGrid = true,
        List<Appliance> apps = const [Appliance.washer, Appliance.dishwasher]}) {
      final (steps, kw) = _day(day, ac);
      return buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: apps,
          someoneHome: home,
          capacityKw: 4.2,
          honest: true,
          afterSun: onGrid);
    }

    test('no window, no runs, but a moment per appliance', () {
      final p = plan();
      expect(p.verdict, DayVerdict.weinigZon);
      expect(p.windowStartUtc, isNull);
      expect(p.runs, isEmpty);
      expect(p.greyRuns, isNotEmpty);
      final (steps, kw) = _day(day, ac);
      final sun = SunPower(steps, kw, baseLoadKw(someoneHome: true));
      final gain = SunGain(sun, day, const [Appliance.washer, Appliance.dishwasher]);
      for (final r in p.greyRuns) {
        final t = placeTime(r.startUtc);
        expect(t.hour, inInclusiveRange(7, 21));
        // Worth a word by the app's own "too little sun" test.
        expect(
            gain.savedKwh(r.appliance.id, r.startUtc,
                before: earlierRuns(p.greyRuns, r.appliance.id, r.startUtc)),
            greaterThanOrEqualTo(kTooLittleSunKwh));
        expect(p.greyPct(r.appliance.id), inInclusiveRange(10, 90));
      }
      // Never two heating together.
      if (p.greyRuns.length == 2) {
        expect(p.greyRuns[1].startUtc.isBefore(nextStartAfter(p.greyRuns[0])),
            isFalse);
      }
      // Following them gives more own sun than an ordinary moment.
      const apps = [Appliance.washer, Appliance.dishwasher];
      final followed = _ownSun(p.withRuns(p.greyRuns), apps, sun, day);
      final plain = _ownSun(p, apps, sun, day);
      expect(followed, greaterThan(plain + 0.3));
    });

    test('off the grid, or nobody home without a timer: none', () {
      expect(plan(onGrid: false).greyRuns, isEmpty);
      final noTimer = Appliance.washer.copyWith(timerKind: TimerKind.none);
      expect(plan(home: false, apps: [noTimer]).greyRuns, isEmpty);
      expect(plan(home: false, apps: const [Appliance.dryer]).greyRuns,
          isEmpty);
    });

    test('"Vandaag niet" takes its moment away', () {
      final p = plan();
      final id = p.greyRuns.first.appliance.id;
      final q = p.withoutAppliances({id});
      expect(q.greyRuns.map((r) => r.appliance.id), isNot(contains(id)));
      expect(q.greyShares.containsKey(id), isFalse);
    });

    test('a dark day names nothing', () {
      final (steps, kw) = _day(day, const []);
      final p = buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: const [Appliance.washer],
          someoneHome: true,
          capacityKw: 4.2,
          honest: true,
          afterSun: true);
      expect(p.greyRuns, isEmpty);
    });
  });

  test('L5: a made-up year: the grey moments give more own sun', () {
    const lat = 52.1, lon = 5.1;
    var plain = 0.0, followed = 0.0, days = 0;
    for (var i = 0; i < 365; i += 3) {
      final day = DateTime(2027, 1, 1 + i);
      final s = Settings(placeName: 'Utrecht', lat: lat, lon: lon)
        ..panels = 12;
      final steps = _sky(day, lat, lon);
      final d = withClock(
          Clock.fixed(placeDateUtc(day.year, day.month, day.day, 5)),
          () => planDays(s, {day: steps}, day)).first;
      if (d.plan.windowStartUtc != null) continue;
      final apps = s.toAppliances();
      final sun = SunPower(d.steps, d.acKw,
          baseLoadKw(someoneHome: s.homeOn(day), heatingKw: d.plan.heatingKw));
      final x = _ownSun(d.plan, apps, sun, day);
      final y = _ownSun(d.plan.withRuns(d.plan.greyRuns), apps, sun, day);
      expect(y, greaterThanOrEqualTo(x - 0.01), reason: '$day');
      plain += x;
      followed += y;
      days++;
    }
    // Measured on 22 December 2026: 38 grey days, 6.3 -> 12.8 kWh.
    expect(days, greaterThan(20));
    expect(followed, greaterThan(plain * 1.5));
  });
}

void _textGroup() {
  test('L5/L6: the new lines in every language', () {
    final nl = Strings.of(AppLanguage.nl);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      final grey = s.lGrijsBeste('Xyz', '11:30');
      expect(grey, contains('Xyz'), reason: l.name);
      expect(grey, contains('11:30'), reason: l.name);
      expect(s.lVoorDeZon.trim(), isNotEmpty, reason: l.name);
      if (l != AppLanguage.nl && s.runtimeType != nl.runtimeType) {
        expect(s.lVoorDeZon, isNot(nl.lVoorDeZon), reason: l.name);
      }
    }
  });
}

void _washGuardGroup() {
  group('L6 guard: known to the user first, never dearer', () {
    // The winter morning below an hour later (22 January 2027): the
    // window from 11:00, so the wash fits after an 07:30 message.
    final day = DateTime(2027, 1, 22);
    const ac = <double>[
      0.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, //
      1.01, 2.05, 2.61, 0.18, 0.20, 0.14, 0.09, 0.01,
    ];
    // The winter morning of the group above: the window at 10:00.
    const morning = <double>[
      0.0, 0, 0, 0, 0, 0, 0, 0, 0, //
      1.01, 2.05, 2.61, 0.18, 0.20, 0.14, 0.09, 0.01,
    ];
    DayPlan plan(List<double> sky,
        {Duration? notBefore,
        List<PriceHour>? prices,
        bool blocked = false,
        DateTime? on}) {
      final (steps, kw) = _day(on ?? day, sky);
      return buildDayPlan(
          steps: steps,
          acKw: kw,
          appliances: _three,
          someoneHome: true,
          capacityKw: 4.2,
          honest: true,
          afterSun: true,
          earlyWashNotBefore: notBefore,
          earlyWashBlocked: blocked,
          earlyWashPrices: prices
              ?.map((h) => (
                    startUtc: h.startUtc,
                    endUtc: h.endUtc,
                    cost: h.cost,
                    expensive: h.rank == PriceRank.expensive,
                  ))
              .toList());
    }

    List<(String, DateTime)> runsOf(DayPlan p) =>
        [for (final r in p.runs) (r.appliance.id, r.startUtc)];

    DayPlan old(List<double> sky, {DateTime? on}) {
      debugNoWashBeforeSun = true;
      try {
        return plan(sky, on: on);
      } finally {
        debugNoWashBeforeSun = false;
      }
    }

    test('the afternoon day washes early, after the morning message', () {
      final p = plan(ac, notBefore: const Duration(hours: 7, minutes: 45));
      expect(p.beforeSun, contains(Appliance.washer.id));
      final wash =
          p.runs.firstWhere((r) => r.appliance.id == Appliance.washer.id);
      expect(placeTime(wash.startUtc).isBefore(DateTime(2027, 1, 22, 8)),
          isFalse);
    });

    test('a wash that would start before the message: the old plan', () {
      final d = day;
      // Without the guard the wash starts 07:30 for the 10:00 window.
      expect(plan(morning, on: d).beforeSun, contains(Appliance.washer.id));
      final p = plan(morning,
          on: d, notBefore: const Duration(hours: 7, minutes: 45));
      expect(p.beforeSun, isEmpty);
      expect(runsOf(p), runsOf(old(morning, on: d)));
    });

    test('a message at 10:00 pushes it later or away', () {
      final p = plan(ac, notBefore: const Duration(hours: 10));
      for (final r in p.runs) {
        if (p.beforeSun.contains(r.appliance.id)) {
          expect(placeTime(r.startUtc).hour, greaterThanOrEqualTo(10));
        }
      }
    });

    test('blocked (hourly prices the plan does not see): the old plan', () {
      final p = plan(ac, blocked: true);
      expect(p.beforeSun, isEmpty);
      expect(runsOf(p), runsOf(old(ac)));
    });

    List<PriceHour> hours(double Function(int h) price,
        {Set<int> dear = const {}}) {
      final from = placeDateUtc(2027, 1, 22);
      return [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: from.add(Duration(hours: h)),
              endUtc: from.add(Duration(hours: h + 1)),
              mean: price(h),
              rank: dear.contains(h) ? PriceRank.expensive : PriceRank.normal),
      ];
    }

    test('one price all day: the early wash costs more, so the old plan',
        () {
      final p = plan(ac, prices: hours((_) => 100));
      expect(p.beforeSun, isEmpty);
      expect(runsOf(p), runsOf(old(ac)));
    });

    test('a dear morning hour: never there', () {
      final p = plan(ac,
          prices: hours((h) => h < 12 ? -50 : 100, dear: {8, 9, 10, 11}));
      for (final r in p.runs) {
        if (!p.beforeSun.contains(r.appliance.id)) continue;
        expect(placeTime(r.startUtc).hour, lessThan(6));
      }
      expect(p.beforeSun, isEmpty);
    });

    test('a morning below zero: the early wash is cheaper, so it stays', () {
      final p = plan(ac, prices: hours((h) => h < 12 ? -50 : 100));
      expect(p.beforeSun, contains(Appliance.washer.id));
    });

    test('which message counts', () {
      Settings s() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(earlyWashNotBefore(s()), const Duration(hours: 7, minutes: 45));
      expect(
          earlyWashNotBefore(s()
            ..notifyHour = 9
            ..notifyMinute = 0),
          const Duration(hours: 9, minutes: 15));
      // The evening message alone named the plan the evening before.
      expect(
          earlyWashNotBefore(s()
            ..morningNotification = false
            ..eveningNotification = true),
          isNull);
      // Neither on: the morning time all the same.
      expect(earlyWashNotBefore(s()..morningNotification = false),
          const Duration(hours: 7, minutes: 45));
    });
  });
}
