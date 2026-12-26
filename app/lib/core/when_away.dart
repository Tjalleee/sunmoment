/// A day nobody is home, for what cannot wait on a timer: which appliances
/// wait for someone, whether switching one on just before leaving uses the
/// sun, and whether the evening is as good as any moment. One rule for
/// Today, the morning message and the widget.
library;

import 'dart:math' show max, min;

import '../data/settings.dart' show Settings;
import 'tariff.dart' show ContractKind;
import 'day_plan.dart';
import 'place_clock.dart';
import 'quiet_hours.dart' show kAwakeUntilHour;
import 'sun_gain.dart' show sunShareAfter;

/// Whether [a] only starts with a person beside it: it runs under
/// supervision, or has no timer.
bool needsPerson(Appliance a) =>
    a.needsSomeoneHome || a.timerKind == TimerKind.none;

/// The chosen appliances left out of [plan] on [day] because someone has to
/// start them and people come home when the sun is (nearly) gone. The plan
/// itself says "no room" then ([SkipReason.noRoom]); the reason is that
/// nobody is home.
Set<String> waitingForHome(Settings s, DayPlan plan, DateTime day) =>
    s.homeOn(day) || s.awayOn(day) || s.offGrid != null
        ? const {}
        : {
            for (final a in s.toAppliances())
              if (needsPerson(a) &&
                  plan.batteryRunOf(a.id) == null &&
                  const {
                    SkipReason.notHome,
                    SkipReason.noRoom,
                    SkipReason.heatsAfterSun
                  }.contains(plan.skipped[a.id]))
                a.id,
          };

/// The least of a run the sun must cover for "switch it on as you leave",
/// and how much more that must be than in the evening. Own choices.
const kLeaveMinShare = 0.4, kLeaveMoreShare = 0.2;

/// The least of a run the sun must cover right after the homecoming for
/// "switch it on as soon as you are home", and how much less it must be an
/// hour and a half later. Own choices.
const kHomeMinShare = 0.3, kHomeMoreShare = 0.15;

/// Below this share the evening hardly uses the sun, whatever the hour.
const kEveningSunShare = 0.2;

/// Switching [applianceId] on just before leaving, at [startUtc]: the share
/// of the run on the sun then, and at the best start after coming home.
typedef LeaveStart = ({
  String applianceId,
  DateTime startUtc,
  double share,
  double eveningShare
});

bool _priceDecides(Settings s) =>
    s.contract?.kind == ContractKind.timeOfUse ||
    s.contract?.kind == ContractKind.dynamic ||
    s.dynamicContract ||
    s.tariffSchedule != null;

/// The best share of a run of [a] on the sun from a start by hand after
/// coming home on [day] (from 17:00 when that varies).
double _eveningShare(Settings s, DayPlan plan, DateTime day, Appliance a) {
  final sun = plan.gain!.sun;
  final from = max(s.homecomingOn(day) ?? 17, 0);
  var best = 0.0;
  for (var m = from * 60; m <= kAwakeUntilHour * 60; m += 30) {
    best = max(
        best,
        sunShareAfter(a, placeDateUtc(day.year, day.month, day.day, m ~/ 60, m % 60),
            sun, plan.runs,
            refit: true));
  }
  return min(best, plan.gain!.caps[a.id] ?? 1.0);
}

bool _asked(Settings s, DayPlan plan, DateTime day) =>
    plan.gain != null &&
    !s.homeOn(day) &&
    !s.awayOn(day) &&
    s.offGrid == null &&
    !s.timingQuiet &&
    !_priceDecides(s);

/// The appliances without a timer (or with one that does not reach the
/// sun) that run a good part on the sun when they are switched on as people
/// leave, about when the timers are set ([Settings.timersSetUtcFor]).
///
/// Only what the user said may run while nobody is home ([awayAnswer]):
/// no answer, no advice. Never the laundry: it would lie wet until the
/// evening. Not where the price decides, or a home battery gives the
/// evening its own run.
List<LeaveStart> leaveStarts(Settings s, DayPlan plan, DateTime day,
        {Set<String> except = const {}}) =>
    [
      for (final l in _leaveCandidates(s, plan, day, except))
        if (awayAnswer(s, l.applianceId) == true) l
    ];

/// The first appliance that would be in [leaveStarts] on [day] if the user
/// allowed it, and has no answer yet; null with none. Only then does Today
/// ask it. Not while "is anyone home by day?" itself is still open.
LeaveStart? leaveQuestion(Settings s, DayPlan plan, DateTime day,
        {Set<String> except = const {}}) =>
    s.openAsks.contains(Settings.askHome)
        ? null
        : _leaveCandidates(s, plan, day, except)
            .where((l) => awayAnswer(s, l.applianceId) == null)
            .firstOrNull;

/// The user's answer to "may it run while nobody is home?" for [id], or
/// null when it was not given. An own appliance has it in its own form.
bool? awayAnswer(Settings s, String id) =>
    s.customAppliances
        .where((c) => c.id == id)
        .map((c) => c.mayRunAway)
        .firstOrNull ??
    (Settings.awayChoices.contains(id) ? s.awayAnswer(id) : false);

/// Whether [leaveStarts] can ever name an appliance in this home: some
/// weekday nobody is home, and the sun decides. Settings asks only then.
bool leaveAdvicePossible(Settings s, DateTime today) =>
    s.hasPanels &&
    s.offGrid == null &&
    !s.timingQuiet &&
    !_priceDecides(s) &&
    [
      for (var i = 0; i < 7; i++)
        s.homeOn(DateTime(today.year, today.month, today.day + i))
    ].contains(false);

List<LeaveStart> _leaveCandidates(
    Settings s, DayPlan plan, DateTime day, Set<String> except) {
  if (!_asked(s, plan, day)) return const [];
  final at = roundToHalfHour(s.timersSetUtcFor(day)!, up: true);
  final g = plan.gain!;
  final out = <LeaveStart>[];
  for (final a in s.toAppliances()) {
    if (a.needsSomeoneHome ||
        awayAnswer(s, a.id) == false ||
        except.contains(a.id) ||
        plan.batteryRunOf(a.id) != null ||
        a.readyBy != null ||
        !const {SkipReason.notHome, SkipReason.noRoom}
            .contains(plan.skipped[a.id])) {
      continue;
    }
    if (runTouchesQuiet(
        plan.quiet, a.copyWith(timerKind: TimerKind.none), at)) {
      continue;
    }
    final share = min(sunShareAfter(a, at, g.sun, const [], refit: true),
        g.caps[a.id] ?? 1.0);
    final evening = _eveningShare(s, plan, day, a);
    if (share >= kLeaveMinShare && share >= evening + kLeaveMoreShare) {
      out.add((
        applianceId: a.id,
        startUtc: at,
        share: share,
        eveningShare: evening
      ));
    }
  }
  return out;
}

/// The one appliance to switch on as soon as someone is home on [day]: the
/// sun still covers at least [kHomeMinShare] of its run then, and clearly
/// less an hour and a half later. Not one that can start before leaving
/// ([leaveStarts]), nor the dryer (it waits for the laundry); null without a
/// known homecoming, or when none qualifies.
({String applianceId, DateTime startUtc})? homeStart(
    Settings s, DayPlan plan, DateTime day,
    {Set<String> except = const {}}) {
  final home = s.anchorEndUtcFor(day);
  if (!_asked(s, plan, day) || home == null || plan.runs.isNotEmpty) {
    return null;
  }
  final before = {
    for (final l in leaveStarts(s, plan, day, except: except)) l.applianceId
  };
  final waiting = waitingForHome(s, plan, day);
  final g = plan.gain!;
  ({String applianceId, DateTime startUtc})? best;
  var most = 0.0;
  for (final a in s.toAppliances()) {
    if (!waiting.contains(a.id) ||
        a.id == Appliance.dryer.id ||
        a.readyBy != null ||
        before.contains(a.id) ||
        except.contains(a.id) ||
        runTouchesQuiet(
            plan.quiet, a.copyWith(timerKind: TimerKind.none), home)) {
      continue;
    }
    double at(DateTime t) => min(
        sunShareAfter(a, t, g.sun, const [], refit: true), g.caps[a.id] ?? 1.0);
    final now = at(home);
    if (now >= kHomeMinShare &&
        now >= at(home.add(const Duration(minutes: 90))) + kHomeMoreShare &&
        now > most) {
      most = now;
      best = (applianceId: a.id, startUtc: home);
    }
  }
  return best;
}

/// Whether, on a day with nothing to plan because everything waits for
/// someone, the hour of the evening makes no difference: hardly any sun is
/// left when people are home, and no price or battery makes one hour better
/// than another.
bool eveningAllTheSame(Settings s, DayPlan plan, DateTime day) {
  if (!_asked(s, plan, day) || plan.runs.isNotEmpty) return false;
  final waiting = waitingForHome(s, plan, day);
  final apps = s.toAppliances();
  return waiting.isNotEmpty &&
      apps.every((a) => waiting.contains(a.id)) &&
      !s.hasPeakCharge &&
      s.estimateBattery == null &&
      apps.every((a) => _eveningShare(s, plan, day, a) < kEveningSunShare);
}

/// Whether nothing the user chose can use the sun of [day], because nobody
/// is there to start it: the washing machine when it is chosen, else every
/// appliance. Such a day is no day to wait for. [untilUtc]: the end of the
/// day's best hours, for a day without a window of its own.
bool nobodyToStart(Settings s, DayPlan plan, DateTime day,
    {DateTime? untilUtc}) {
  if (!s.hasPanels || s.homeOn(day) || s.awayOn(day) || s.offGrid != null) {
    return false;
  }
  final apps = s.toAppliances();
  final wash = [
    for (final a in apps)
      if (a.id == Appliance.washer.id) a
  ];
  final asked = wash.isEmpty ? apps : wash;
  if (asked.isEmpty || !asked.every(needsPerson)) return false;
  if (plan.windowStartUtc != null) {
    final waiting = waitingForHome(s, plan, day);
    return asked.every((a) => waiting.contains(a.id));
  }
  final home = s.anchorEndUtcFor(day);
  return untilUtc != null && (home == null || !home.isBefore(untilUtc));
}
