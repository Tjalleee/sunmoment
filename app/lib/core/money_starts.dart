import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'day_plan.dart';
import 'place_clock.dart';
import 'pv_system.dart';
import 'quiet_hours.dart';
import 'sun_gain.dart';

/// What a kWh costs a home with panels at each moment: from the grid
/// ([priceAt]), and what it misses when a kWh of its own sun is used
/// instead of fed in ([feedInAt], below zero when feeding in costs money).
/// Both in the same money.
class MoneyRates {
  final double Function(DateTime utc) priceAt;
  final double Function(DateTime utc) feedInAt;

  /// The feed-in limit, kW: the sun above it is lost unless it is used.
  final double? exportLimitKw;

  /// Whether what the plan leaves out goes to the cheapest hours of the
  /// evening and the night (core/price_plan.dart).
  final bool nightPlan;

  /// Whether the price changes in the day. Without it the most own sun is
  /// the cheapest, and nothing starts outside the sunny window without
  /// [kAfterSunMinShare] of it on the sun, but a wash for the dryer.
  final bool varies;

  /// Until when the prices are known (hourly prices: the end of the last
  /// file); null: always.
  final DateTime? untilUtc;

  /// Hourly prices: they can change in the day. A start advised before
  /// that has passed at this moment stays, and nothing new goes before it.
  final DateTime? nowUtc;
  const MoneyRates(
      {required this.priceAt,
      required this.feedInAt,
      this.exportLimitKw,
      this.nightPlan = true,
      this.varies = true,
      this.untilUtc,
      this.nowUtc});
}

/// A plan on the sun changes for the price only when that saves at least
/// this much, counted in kWh at the day's mean price: about two or three
/// cents. Own choice: a smaller difference is not worth another time.
const kMoneyMinKwh = 0.1;

/// Tests only: leave every plan as the sun made it.
@visibleForTesting
bool debugNoMoneyStarts = false;

/// [plan] with its runs at the starts that cost least together: each
/// machine pays the price of the hour for what the sun leaves, and what
/// the feed-in would have paid for the sun it uses. The rules of the plan
/// on the sun hold: never two machines heating at once, the dryer after
/// the wash and within [kMaxWetLaundryWait] of it, outside the quiet
/// hours, someone home where that is needed. A machine that costs less in
/// the cheap night is left out: the plan on the price gives it its time.
/// [plan] itself when nothing saves [kMoneyMinKwh], and on a day without
/// a sunny window.
DayPlan withCheapestStarts(
  DayPlan plan, {
  required List<WeatherStep> steps,
  required List<double> acKw,
  required List<Appliance> appliances,
  required bool someoneHome,
  required MoneyRates rates,
  required DateTime earliestUtc,
  Map<String, double> shareCaps = const {},
  PlanAnchor? keep,
}) {
  if (debugNoMoneyStarts ||
      plan.windowStartUtc == null ||
      plan.anchoredRun != null ||
      plan.tooLittleSun ||
      !someoneHome ||
      appliances.any((a) => a.readyBy != null) ||
      steps.isEmpty ||
      acKw.length != steps.length) {
    return plan;
  }
  final w = placeFields(plan.windowStartUtc!);
  final day = DateTime(w.year, w.month, w.day);
  final t0 = placeDateUtc(day.year, day.month, day.day);
  final midnight = placeDateUtc(day.year, day.month, day.day + 1);
  const slot = Duration(minutes: 5);
  // The day and the night after it.
  final n = midnight.add(const Duration(hours: 10)).difference(t0).inMinutes ~/ 5;
  final sun = SunPower(steps, acKw,
      baseLoadKw(someoneHome: someoneHome, heatingKw: plan.heatingKw));
  final avail = List<double>.filled(n, 0), free = List<double>.filled(n, 0);
  final price = List<double>.filled(n, 0), feed = List<double>.filled(n, 0);
  final limit = rates.exportLimitKw;
  for (var i = 0; i < n; i++) {
    final t = t0.add(slot * i);
    avail[i] = sun.at(t);
    free[i] = limit == null ? 0 : max(0, avail[i] - limit);
    if (i % 3 == 0) {
      price[i] = rates.priceAt(t);
      feed[i] = rates.feedInAt(t);
    } else {
      price[i] = price[i - 1];
      feed[i] = feed[i - 1];
    }
  }
  int slotOf(DateTime t) => t.difference(t0).inMinutes ~/ 5;
  final first = slotOf(placeDateUtc(day.year, day.month, day.day, 7));
  final last = slotOf(placeDateUtc(day.year, day.month, day.day, 22));
  if (last <= first) return plan;
  final mean =
      price.sublist(first, last).fold(0.0, (a, b) => a + b) / (last - first);
  // Hourly prices: a start advised before that has passed. That machine
  // runs, or is late; the others go around it.
  final now0 = rates.nowUtc;
  final passed = {
    if (now0 != null && keep != null)
      for (final a in appliances)
        if (keep.starts[a.id] case final at?
            when !isLongLoad(a) && at.isBefore(now0))
          a.id: at
  };
  // Machines that run for hours keep their place in the sun; so does
  // everything when there are many.
  final fixed = [
    for (final r in plan.runs)
      if (isLongLoad(r.appliance)) r,
    for (final a in appliances)
      if (passed[a.id] case final at?) PlannedRun(appliance: a, startUtc: at)
  ];
  final move = [
    for (final a in appliances)
      if (!isLongLoad(a) &&
          !passed.containsKey(a.id) &&
          (plan.runs.any((r) => r.appliance.id == a.id) ||
              plan.noRoomInSun.contains(a.id)))
        a
  ];
  if ((move.isEmpty && passed.isEmpty) || move.length > 4 || mean <= 0) {
    return plan;
  }

  final loads = {
    for (final a in [...move, for (final r in fixed) r.appliance])
      a.id: runLoadPer5Min(a)
  };
  final total = List<double>.filled(n, 0);
  // What the runs cost together, started [late] later each (a relative
  // timer).
  double costOnce(List<PlannedRun> runs, double late) {
    var lo = n, hi = 0;
    for (final r in runs) {
      final from = slotOf(r.startUtc) +
          (timerSlackOf(r.appliance).inMinutes * late) ~/ 5;
      final load = loads[r.appliance.id]!;
      if (from < 0 || from >= n) continue;
      lo = min(lo, from);
      hi = max(hi, min(n, from + load.length));
      for (var k = 0; k < load.length && from + k < n; k++) {
        total[from + k] += load[k];
      }
    }
    var sum = 0.0;
    for (var i = lo; i < hi; i++) {
      final own = min(total[i], avail[i]);
      sum += (total[i] - own) * price[i] + max(0.0, own - free[i]) * feed[i];
      total[i] = 0;
    }
    return sum / 12;
  }

  // Set at any moment of the morning a timer in steps starts the run up
  // to a step later: the ends and the middle count.
  double costOfAll(List<PlannedRun> runs) =>
      runs.any((r) => timerSlackOf(r.appliance) > Duration.zero)
          ? (costOnce(runs, 0) + costOnce(runs, .5) + costOnce(runs, 1)) / 3
          : costOnce(runs, 0);
  // Runs that never overlap cost what each costs alone, kept per start.
  final alone = <(String, DateTime), double>{};
  double costOf(List<PlannedRun> runs) {
    for (var i = 0; i < runs.length; i++) {
      for (var j = 0; j < i; j++) {
        final a = runs[i], b = runs[j];
        if (a.startUtc.isBefore(b.endUtc.add(timerSlackOf(b.appliance))) &&
            b.startUtc.isBefore(a.endUtc.add(timerSlackOf(a.appliance)))) {
          return costOfAll(runs);
        }
      }
    }
    var sum = 0.0;
    for (final r in runs) {
      sum += alone[(r.appliance.id, r.startUtc)] ??= costOfAll([r]);
    }
    return sum;
  }

  bool clear(PlannedRun a, PlannedRun b) => a.startUtc.isBefore(b.startUtc)
      ? !b.startUtc.isBefore(nextStartAfter(a))
      : !a.startUtc.isBefore(nextStartAfter(b));
  final washer = [
    ...move,
    for (final r in fixed)
      if (passed.containsKey(r.appliance.id)) r.appliance
  ].where((a) => a.id == Appliance.washer.id).firstOrNull;
  final gain = plan.gain;
  final ws = plan.windowStartUtc!, we = plan.windowEndUtc!;
  // Chosen on the plain forecast; what the app says of it counts clouds.
  final plain = gain?.withClouds(false);
  double shareOf(PlannedRun r, List<PlannedRun> runs, SunGain? by) =>
      by == null
          ? 0
          : countedSunShare(by, r.appliance, r.startUtc,
              earlierRuns(runs, r.appliance.id, r.startUtc));
  bool outside(PlannedRun r) =>
      r.startUtc.isBefore(ws) ||
      r.endUtc.isAfter(we.add(const Duration(minutes: 30)));
  // One price: planned outside the window only with enough of it on the
  // sun, or as the wash for a dryer; else it is only named as the best
  // hour ([DayPlan.greyRuns]).
  bool sunny(PlannedRun r, List<PlannedRun> runs) =>
      rates.varies ||
      !outside(r) ||
      isLongLoad(r.appliance) ||
      r.appliance.id == Appliance.washer.id &&
          r.startUtc.isBefore(ws) &&
          runs.any((d) =>
              d.appliance.id == Appliance.dryer.id && !outside(d)) ||
      plan.runs.any((o) =>
          o.appliance.id == r.appliance.id && o.startUtc == r.startUtc) ||
      shareOf(r, runs, plain) >= kAfterSunMinShare;
  bool valid(List<PlannedRun> runs) {
    for (var i = 0; i < runs.length; i++) {
      for (var j = 0; j < i; j++) {
        if (!clear(runs[i], runs[j])) return false;
      }
    }
    final dry =
        runs.where((r) => r.appliance.id == Appliance.dryer.id).firstOrNull;
    if (dry == null || washer == null) return true;
    final wash =
        runs.where((r) => r.appliance.id == Appliance.washer.id).firstOrNull;
    if (wash == null) return false;
    final done = washerDoneAt(wash);
    return !dry.startUtc.isBefore(done) &&
        !dry.startUtc.isAfter(done.add(kMaxWetLaundryWait));
  }

  bool open(Appliance a, DateTime at, {QuietHours? quiet}) =>
      !runTouchesQuiet(quiet, a, at) && !nobodyAwakeFor(a, at);
  const half = Duration(minutes: 30);
  final latest = placeDateUtc(day.year, day.month, day.day, kAwakeUntilHour);
  final firstUtc = roundToHalfHour(
      now0 != null && now0.isAfter(earliestUtc) ? now0 : earliestUtc,
      up: true);
  final starts = {
    for (final a in move)
      a.id: [
        for (var t = firstUtc;
            !t.isAfter(latest) &&
                !t.add(a.programDuration).isAfter(midnight);
            t = t.add(half))
          if (open(a, t, quiet: plan.quiet)) t
      ]
  };
  // What a machine costs when the plan leaves it out: the cheapest hours
  // it can reach, without the sun; without such hours an ordinary moment
  // of the day.
  final outCost = <String, double>{};
  for (final a in move) {
    final load = loads[a.id]!;
    double gridAt(DateTime t) {
      final s = slotOf(t);
      var sum = 0.0;
      for (var k = 0; k < load.length && s + k < n; k++) {
        sum += load[k] * price[s + k];
      }
      return sum / 12;
    }

    double? night;
    if (rates.nightPlan && !a.needsSomeoneHome) {
      var until = midnight.add(const Duration(hours: 7));
      if (rates.untilUtc case final u? when u.isBefore(until)) until = u;
      for (var t = firstUtc;
          !t.add(a.programDuration).isAfter(until);
          t = t.add(half)) {
        if (!open(a, t, quiet: plan.quiet)) continue;
        final c = gridAt(t);
        if (night == null || c < night) night = c;
      }
    }
    var ordinary = 0.0;
    var count = 0;
    for (var s = first; s < last; s += 6) {
      ordinary += costOnce(
          [PlannedRun(appliance: a, startUtc: t0.add(slot * s))], 0);
      count++;
    }
    ordinary /= count;
    outCost[a.id] = night == null ? ordinary : min(night, ordinary);
  }
  // Where the grid never costs less than the feed-in, runs that share the
  // sun cost at least what each costs alone: no need to add those up.
  final sharingCosts = [for (var i = 0; i < n; i++) price[i] >= feed[i]]
      .every((x) => x);
  // Where it can cost less, every kWh at the cheapest it can be there.
  final cheapest = <(String, DateTime), double>{};
  double cheapestOf(PlannedRun r) {
    final load = loads[r.appliance.id]!;
    final slack = timerSlackOf(r.appliance).inMinutes;
    var sum = 0.0;
    final lates = slack == 0 ? const [0.0] : const [0.0, .5, 1.0];
    for (final late in lates) {
      final from = slotOf(r.startUtc) + (slack * late) ~/ 5;
      if (from < 0) continue;
      for (var k = 0; k < load.length && from + k < n; k++) {
        final i = from + k;
        final own = free[i] > 0 ? min(0.0, feed[i]) : feed[i];
        sum += load[k] * min(price[i], own);
      }
    }
    return sum / lates.length / 12;
  }

  // The least [r] can cost, whatever runs beside it.
  double least(PlannedRun r) => sharingCosts
      ? alone[(r.appliance.id, r.startUtc)] ??= costOfAll([r])
      : cheapest[(r.appliance.id, r.startUtc)] ??= cheapestOf(r);
  double leastOf(List<PlannedRun> runs) =>
      [...runs, ...fixed].fold(0.0, (sum, r) => sum + least(r));
  // A dryer left out goes in the hours after a wash in the plan, not in
  // the cheap night: the laundry waits [kMaxWetLaundryWait] at most.
  final dryer = move.where((a) => a.id == Appliance.dryer.id).firstOrNull;
  final dryAfter = <DateTime, double>{};
  double dryOut(PlannedRun wash) => dryAfter[wash.startUtc] ??= () {
        final done = washerDoneAt(wash);
        double? least;
        for (var t = done;
            !t.isAfter(done.add(kMaxWetLaundryWait));
            t = t.add(half)) {
          if (!open(dryer!, t, quiet: plan.quiet)) continue;
          final c = alone[(dryer.id, t)] ??=
              costOfAll([PlannedRun(appliance: dryer, startUtc: t)]);
          if (least == null || c < least) least = c;
        }
        return max(least ?? 0, outCost[dryer!.id]!);
      }();
  double outOf(List<PlannedRun> runs) {
    var sum = 0.0;
    for (final a in move) {
      if (runs.any((r) => r.appliance.id == a.id)) continue;
      final wash = rates.nightPlan && a.id == Appliance.dryer.id
          ? runs.where((r) => r.appliance.id == Appliance.washer.id).firstOrNull
          : null;
      sum += wash == null ? outCost[a.id]! : dryOut(wash);
    }
    return sum;
  }

  double score(List<PlannedRun> runs) =>
      costOf([...runs, ...fixed]) + outOf(runs);

  final now = [
    for (final r in [
      ...plan.runs,
      if (!rates.varies) ...plan.greyRuns
    ])
      if (move.any((a) => a.id == r.appliance.id)) r
  ];
  // Also the starts the sun's plan has now, before [earliestUtc]: without
  // them the message said 09:30 and the screen, planning beside it, 13:00.
  for (final r in now) {
    final open = starts[r.appliance.id]!;
    if (!open.contains(r.startUtc)) open.add(r.startUtc);
  }
  final nowCost = score(now);
  var best = now;
  var bestCost = passed.isEmpty || valid([...now, ...fixed])
      ? nowCost
      : double.infinity;
  void look(List<PlannedRun> runs) {
    if (leastOf(runs) + outOf(runs) >= bestCost - 1e-6) return;
    if (!valid([...runs, ...fixed])) return;
    final c = score(runs);
    if (c < bestCost - 1e-6) {
      best = runs;
      bestCost = c;
    }
  }

  List<PlannedRun> without(List<PlannedRun> l, Set<String> ids) => [
        for (final r in l)
          if (!ids.contains(r.appliance.id)) r
      ];
  final leastAt = {
    for (final a in move)
      a.id: [
        for (final t in starts[a.id]!)
          least(PlannedRun(appliance: a, startUtc: t))
      ]
  };
  // One machine at a time, then two at once (the wash and its dryer, two
  // machines that swap), until nothing gets cheaper; from the sun's plan
  // and from an empty day, and the cheaper of the two.
  void improve() {
    for (var round = 0; round < 6; round++) {
      final before = bestCost;
      for (final a in move) {
        final rest = without(best, {a.id});
        look(rest);
        for (final t in starts[a.id]!) {
          look([...rest, PlannedRun(appliance: a, startUtc: t)]);
        }
      }
      for (var i = 0; i < move.length; i++) {
        for (var j = 0; j < i; j++) {
          final a = move[i], b = move[j];
          final others = without(best, {a.id, b.id});
          // Also with a third machine out of the way: it finds another
          // place in the next round.
          for (final rest in [
            others,
            for (final o in others) without(others, {o.appliance.id})
          ]) {
            look(rest);
            final ofA = leastAt[a.id]!, ofB = leastAt[b.id]!;
            if (ofA.isEmpty || ofB.isEmpty) continue;
            // Most pairs cannot be cheaper: found out without building them.
            var aside = leastOf(rest);
            for (final x in move) {
              if (x.id != a.id &&
                  x.id != b.id &&
                  rest.every((r) => r.appliance.id != x.id)) {
                aside += outCost[x.id]!;
              }
            }
            final leastB = ofB.reduce(min);
            for (final (k, t) in starts[a.id]!.indexed) {
              final withA = aside + ofA[k];
              if (withA + leastB >= bestCost - 1e-6) continue;
              for (final (l, u) in starts[b.id]!.indexed) {
                if (withA + ofB[l] >= bestCost - 1e-6) continue;
                look([
                  ...rest,
                  PlannedRun(appliance: a, startUtc: t),
                  PlannedRun(appliance: b, startUtc: u)
                ]);
              }
            }
          }
        }
      }
      if (bestCost >= before - 1e-6) break;
    }
  }

  improve();
  final fromPlan = best, fromPlanCost = bestCost;
  best = const [];
  bestCost = score(best);
  improve();
  if (bestCost > fromPlanCost - 1e-6) {
    best = fromPlan;
    bestCost = fromPlanCost;
  }
  // The times advised before stay while they cost about the same.
  final margin = kMoneyMinKwh * mean;
  var stays = false;
  if (keep != null && keep.starts.isNotEmpty) {
    final fresh = bestCost > nowCost - margin ? now : best;
    final old = [
      for (final a in move)
        if (keep.starts[a.id] case final at? when starts[a.id]!.contains(at))
          PlannedRun(appliance: a, startUtc: at)
        else
          // Not planned before: as this plan says without the advice of
          // before (the sun's plan when nothing saves enough). Before, a
          // plan read again gave a machine another time than at first.
          ...fresh.where((r) => r.appliance.id == a.id)
    ];
    if (valid([...old, ...fixed]) && score(old) <= bestCost + margin) {
      best = old;
      stays = old.any((r) => keep.starts[r.appliance.id] == r.startUtc);
    }
  }
  if (!stays && passed.isEmpty && bestCost > nowCost - margin) {
    return plan;
  }
  // The advice of before is the sun's plan: that plan as it is.
  if (stays &&
      passed.isEmpty &&
      best.length == now.length &&
      best.every((r) => now.any((o) =>
          o.appliance.id == r.appliance.id && o.startUtc == r.startUtc))) {
    return plan;
  }
  // The room around each start for a timer in steps: about the same cost.
  final all = [...best, ...fixed];
  bool named(PlannedRun r) => !sunny(r, all);
  final noWash = all.any(
      (r) => r.appliance.id == Appliance.washer.id && named(r));
  final runs = [
    for (final r in all)
      if (!named(r) && !(noWash && r.appliance.id == Appliance.dryer.id)) r
  ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  if (!rates.varies && runs.length < plan.runs.length) return plan;
  final base = costOnce(runs, 0);
  // What the day costs with run [i] at [t].
  double costWith(int i, DateTime t) => costOnce([
        for (final (j, o) in runs.indexed)
          j == i ? PlannedRun(appliance: o.appliance, startUtc: t) : o
      ], 0);
  bool afterThe(List<PlannedRun> before, DateTime t) =>
      before.every((b) => !t.isBefore(nextStartAfter(b)));
  // For a timer in steps of hours: the steps on both sides, by their money
  // as kWh of the average price.
  StepWorth? stepsOf(int i, PlannedRun r) {
    final step = r.appliance.timerStep;
    if (!r.appliance.relativeTimer || step <= const Duration(hours: 1)) {
      return null;
    }
    PlannedRun fine(PlannedRun b) => PlannedRun(
        appliance: b.appliance.copyWith(timerStep: Appliance.halfHourSteps),
        startUtc: b.startUtc);
    final before = [for (final b in runs.take(i)) fine(b)];
    final a = fine(r).appliance;
    final from = r.startUtc.subtract(step);
    final cost = [
      for (var t = from;
          !t.isAfter(r.startUtc.add(step));
          t = t.add(const Duration(minutes: 15)))
        open(a, t, quiet: plan.quiet) && afterThe(before, t)
            ? costWith(i, t)
            : null
    ];
    final most = cost.nonNulls.fold(0.0, max);
    return StepWorth(
        from, [for (final c in cost) c == null ? -1 : (most - c) / mean]);
  }

  final withRoom = [
    for (final (i, r) in runs.indexed)
      isLongLoad(r.appliance)
          ? r
          : PlannedRun(
              appliance: r.appliance,
              startUtc: r.startUtc,
              stepWorth: stepsOf(i, r),
              room: roomAround(r.appliance, r.startUtc,
                  asGood: (t) => costWith(i, t) <= base + margin / 2,
                  earlierOk: (t) =>
                      open(r.appliance, t, quiet: plan.quiet) &&
                      afterThe(runs.sublist(0, i), t),
                  notBeforeUtc: r.appliance.id == Appliance.dryer.id &&
                          runs.any((b) => b.appliance.id == Appliance.washer.id)
                      ? washerDoneAt(runs.firstWhere(
                          (b) => b.appliance.id == Appliance.washer.id))
                      : null))
  ];
  // The best hour for what still has no place, beside these runs.
  final rest = [
    for (final a in appliances)
      if (withRoom.every((r) => r.appliance.id != a.id) &&
          (move.contains(a) || plan.noRoomInSun.contains(a.id)))
        a
  ];
  return plan.withCheapest(withRoom, move,
      priced: rates.varies,
      grey: rest.isEmpty
          ? null
          : greyRunsOf(
              steps: steps,
              acKw: acKw,
              appliances: rest,
              placed: withRoom,
              someoneHome: someoneHome,
              heatingKw: plan.heatingKw,
              shareCaps: shareCaps,
              quiet: plan.quiet,
              clouds: gain?.sun.clouds ?? false),
      afterSun: {
        for (final r in withRoom)
          if (r.startUtc.isAfter(ws) && outside(r))
            r.appliance.id: shareOf(r, withRoom, gain)
      });
}
