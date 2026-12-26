// One plan on every surface, and one thing changed in a home: the advice may
// not get worse for it. Fixed seeds ([randomSpec]), so a failure comes back.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/quiet_hours.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/settings.dart';

import 'willekeurig_huis.dart';

typedef _Weather = Map<DateTime, List<WeatherStep>>;

/// Home [seed] on the grid with panels, its prices known, no battery.
Spec _spec(int seed) {
  final c = randomSpec(Random(seed));
  c.addAll({
    'lang': 'nl',
    'panels': true,
    'offGrid': false,
    'batt': 'none',
    'tariff': true,
    'expFactor': min(1.0, (c['expFactor'] as num).toDouble()),
    'contract': seed.isEven ? 'single' : 'tou',
    'week': null,
    'ev': false,
    'home': true,
    'unknown': <String>[],
    if (c['kwp'] == 0.0) 'kwp': 4.0,
  });
  if ((c['apps'] as List).isEmpty) c['apps'] = ['wasmachine', 'vaatwasser'];
  if (seed % 3 != 0) {
    c['readyBy'] = <String, int>{};
    c['quiet'] = null;
  }
  return c;
}

Future<_Weather> _sky(Spec c) async {
  final s = homeOf(c);
  return groupByLocalDay(
      await SpecWeather(c).forecast(latitude: s.lat, longitude: s.lon));
}

typedef _Advice = ({Settings s, DayInputs d, Map<String, DateTime> starts});

/// The advice for [c] at a quarter past seven: the plan and what goes on
/// the price beside it. [keep]: the advice given before.
_Advice _advice(Spec c, _Weather sky, {PlanAnchor? keep}) {
  final now = momentOf(c, 7 * 60 + 15);
  return withClock(Clock.fixed(now), () {
    final p = placeNow();
    final day = DateTime(p.year, p.month, p.day);
    final s = homeOf(c);
    keptPlanAnchors = {isoDay(day): ?keep};
    final d = planDay(s, sky, day);
    keptPlanAnchors = const {};
    final price = pricePlan(s, day, nowUtc: now, isToday: true, sunPlan: d.plan);
    return (
      s: s,
      d: d,
      starts: {
        for (final r in d.plan.greyRuns) r.appliance.id: r.startUtc,
        for (final r in d.plan.runs) r.appliance.id: r.startUtc,
        for (final r in price?.runs ?? const <CheapRun>[])
          for (final id in r.applianceIds) id: r.startUtc,
      }
    );
  });
}

/// What the runs of [a]'s home cost from [starts], added up here from the
/// sun, the price of each hour and the feed-in, in kWh at the mean price of
/// the day. A machine without a start runs at an ordinary moment.
double _cost(_Advice a, Map<String, DateTime> starts) {
  final s = a.s, day = a.d.day, t = s.tariffSchedule, own = s.ownTariff;
  final export = own?.export ?? 0;
  double price(DateTime u) =>
      t?.priceAt(placeFields(u)) ?? own?.price ?? 1;
  final sun = SunPower(a.d.steps, a.d.acKw,
      baseLoadKw(someoneHome: true, heatingKw: a.d.plan.heatingKw));
  final from = placeDateUtc(day.year, day.month, day.day, 7);
  final hours = [
    for (var i = 0; i < 30; i++) from.add(Duration(minutes: 30 * i))
  ];
  final mean = hours.fold(0.0, (x, u) => x + price(u)) / hours.length;
  double bill(Iterable<(Appliance, DateTime)> runs) {
    final kw = <DateTime, double>{};
    for (final (a, at) in runs) {
      for (final (i, x) in runLoadPer5Min(a).indexed) {
        final u = at.add(Duration(minutes: 5 * i));
        kw[u] = (kw[u] ?? 0) + x;
      }
    }
    return kw.entries.fold(0.0, (x, e) {
      final used = min(e.value, sun.at(e.key));
      return x + ((e.value - used) * price(e.key) + used * export) / 12;
    });
  }

  final apps = s.toAppliances();
  return (bill([for (final x in apps) if (starts[x.id] case final at?) (x, at)]) +
          apps.where((x) => !starts.containsKey(x.id)).fold(
              0.0,
              (sum, x) =>
                  sum +
                  hours.fold(0.0, (y, u) => y + bill([(x, u)])) /
                      hours.length)) /
      mean;
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 12000);
  t.view.devicePixelRatio = 2.0;
  addTearDown(t.view.reset);
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  phone.install();
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('app.sunmoment/widget'), (_) async => null);
}

DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 4, 8, h, m);

void main() {
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  test('the same moment again: the advice given stays as it was', () async {
    for (final seed in [514, 609, 618, 710, 973, 1063]) {
      final c = _spec(seed);
      usePlaceZone(homeOf(c).tzName);
      final sky = await _sky(c);
      final a = _advice(c, sky);
      final b = _advice(c, sky, keep: PlanAnchor.of(a.d.plan));
      expect(b.starts, a.starts, reason: '#$seed $c');
    }
  });

  test('an hour of sun more: not a dearer day', () async {
    // An hour of clear sky more on a grey day: the wash went to that weak
    // sun and took the dryer to the dear afternoon.
    for (final seed in [1055, 1229]) {
      final c = _spec(seed);
      usePlaceZone(homeOf(c).tzName);
      final sky = await _sky(c);
      final a = _advice(c, sky);
      final h = 9 + seed % 7, day = a.d.day;
      final clear =
          await _sky({...c, 'cloud': List.filled(11, 1.0), 'ripple': 0.0});
      final b = _advice(c, {
        ...sky,
        day: [
          for (final (i, x) in sky[day]!.indexed)
            placeFields(x.startUtc).hour == h ? clear[day]![i] : x
        ]
      });
      expect(_cost(b, b.starts), lessThan(_cost(b, a.starts) + .3),
          reason: '#$seed $c');
    }
  });

  test('four machines: two of them find a place past the third', () async {
    // The big one stood in the poorest hours, behind the small ones; in the
    // last home the wash could not go back to the plan's own start.
    for (final (seed, most) in [(635, 3.6), (749, 2.7), (1679, 14.0), (2141, 1.6)]) {
      final c = _spec(seed);
      usePlaceZone(homeOf(c).tzName);
      final a = _advice(c, await _sky(c));
      expect(_cost(a, a.starts), lessThan(most), reason: '#$seed $c');
    }
  });

  test('on the price: a run planned for this minute is not late', () {
    PlannedRun run(Appliance a, DateTime at) =>
        PlannedRun(appliance: a, startUtc: at);
    final plan = DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(16),
      maxSurplusKw: 0,
      onPrice: true,
      runs: [
        run(Appliance.washer, _at(10)),
        run(Appliance.dishwasher, _at(10)),
        run(Appliance.dryer, _at(13)),
      ],
    );
    for (final now in [_at(9, 59), _at(10)]) {
      expect([
        for (final v in runViews(plan, now)) (v.applianceId, v.run.startUtc)
      ], [
        for (final r in plan.runs) (r.appliance.id, r.startUtc)
      ], reason: '$now');
    }
  });

  test('a timer set before leaving stays out of the quiet hours', () {
    for (final kind in [
      TimerKind.startIn,
      TimerKind.readyIn,
      TimerKind.endTime
    ]) {
      final a = Appliance.dishwasher.copyWith(
          timerKind: kind,
          timerStep: Appliance.halfHourSteps,
          maxTimerAhead: const Duration(hours: 6),
          programDuration: const Duration(minutes: 90));
      TimerInstruction at(QuietHours? quiet) => timerInstruction(
          PlannedRun(
              appliance: a,
              startUtc: _at(13),
              setByUtc: _at(7),
              quiet: quiet),
          _at(5, 10));
      expect(at(null).beyondTimerRange, isFalse, reason: '$kind');
      expect(at(const QuietHours(21, 8)).beyondTimerRange, isFalse,
          reason: '$kind');
      expect(at(const QuietHours(21, 13)).beyondTimerRange, isTrue,
          reason: '$kind');
    }
    // An end time goes on a half hour, up to half an hour earlier: that
    // start keeps out of them too.
    final end = Appliance.dishwasher.copyWith(
        timerKind: TimerKind.endTime,
        maxTimerAhead: const Duration(hours: 6),
        programDuration: const Duration(minutes: 90));
    expect(
        timerInstruction(
                PlannedRun(
                    appliance: end,
                    startUtc: _at(13),
                    setByUtc: _at(7),
                    quiet: const QuietHours(21, 9, toMinute: 45)),
                _at(5, 20))
            .beyondTimerRange,
        isTrue);
  });

  test('"set it from 9:00": at 9:00 the timer reaches', () {
    // Steps of two or three hours do not divide a reach of 8, 9 or 10: the
    // last hours of it cannot be set.
    final start = _at(20);
    for (final kind in [TimerKind.startIn, TimerKind.readyIn]) {
      for (final step in [1, 2, 3]) {
        for (final reach in [3, 6, 8, 9, 10, 12]) {
          final a = Appliance.dishwasher.copyWith(
              timerKind: kind,
              timerStep: Duration(hours: step),
              maxTimerAhead: Duration(hours: reach),
              programDuration: const Duration(minutes: 90));
          if (a.usableTimerKind == TimerKind.none) continue;
          final run = PlannedRun(appliance: a, startUtc: start);
          final from = timerInstruction(run, _at(6)).settableFromUtc!;
          final i = timerInstruction(run, from);
          expect(i.beyondTimerRange, isFalse,
              reason: '$kind, steps of $step h, reach $reach h, $from');
          expect(i.delay, lessThanOrEqualTo(Duration(hours: reach)));
        }
      }
    }
  });

  testWidgets('a message that waits for the timer tells the plan of then',
      (t) async {
    // The dishwasher's timer reaches the cheap night from 16:30 on: the
    // message waits for it. The screen then also has the washing machine at
    // 22:00; the message, made from the plan of 7:30, left it out.
    _phone(t);
    final c = randomSpec(Random(1314));
    for (final x in (c['timers'] as Map).values) {
      if ((x['step'] as int) > 60) x['step'] = 60;
    }
    c.addAll({
      'lang': 'nl',
      'panels': false,
      'offGrid': false,
      'batt': 'none',
      'tariff': true,
      'contract': 'tou',
      'ev': false,
      'timersOk': true,
      'unknown': <String>[],
      'when': 'morning',
      'rhythm': 'every',
      'access': 'bought',
    });
    final at = momentOf(c, 5 * 60 + 10);
    final o = Outcome();
    await t.runAsync(() async {
      await prepare(c);
      await firstUse(c, at);
      await pipelineAt(c, at, o);
    });
    final m = o.messages.firstWhere((m) => m.id == 1);
    expect(m.at.isAfter(momentOf(c, 12 * 60)), isTrue, reason: '${m.at}');
    final seen = clean((await lookAt(t, c, m.at)).today.join('\n'));
    expect(seen, contains('Wasmachine: start om 22:00'));
    expect(clean('${m.title}\n${m.body}'), contains('Wasmachine'));
  });

  testWidgets('the message names the hour of the screen for the dryer',
      (t) async {
    // Its timer has steps of three hours, but its wash is still to come: the
    // screen says "Start om 13:30" and the message said 15:45.
    _phone(t);
    final c = randomSpec(Random(30620))
      ..addAll({
        'lang': 'nl',
        'apps': ['wasmachine', 'vaatwasser', 'wasdroger'],
        'access': 'bought',
        'timersOk': true,
        'unknown': <String>[],
        'rhythm': 'every',
        'when': 'morning',
        'ev': false,
      });
    final at = momentOf(c, c['atMin'] as int);
    final o = Outcome();
    await t.runAsync(() async {
      await prepare(c);
      await firstUse(c, at);
      await pipelineAt(c, at, o);
    });
    final body =
        clean(o.messages.singleWhere((m) => m.id == 1).body);
    expect(body, contains('13:30–14:15 (Wasdroger)'));
  });
}
