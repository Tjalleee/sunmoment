import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../config.dart'
    show exportLimitPlanEnabled, readyByEnabled, stickyPlanEnabled;

import 'battery.dart';
import 'place_clock.dart';
import 'outage_windows.dart' show OutageSpan;
import 'quiet_hours.dart';
import 'pv_system.dart';
import 'run_shape.dart' show kRunShapes, runPieces;
import 'step_index.dart';
import 'sun_gain.dart';

/// One hour's price for the early-wash check (L6): what it costs and
/// whether it ranks expensive. A plain record, so the planner does not
/// lean on the price code (the planner is exported on its own:
/// tool/export_rekenregels.sh). Built from a PriceHour by the caller.
typedef WashPriceHour = ({
  DateTime startUtc,
  DateTime endUtc,
  double cost,
  bool expensive,
});

/// Logica-ronde 5: the order that puts [steps] in time order with one step
/// per start (the first of a repeated start), or null when they already
/// are. Every source gives them so; a broken cache or answer must not
/// give a window that ends before it begins.
List<int>? stepOrder(List<WeatherStep> steps) {
  var ordered = true;
  for (var i = 1; ordered && i < steps.length; i++) {
    ordered = steps[i].startUtc.isAfter(steps[i - 1].startUtc);
  }
  if (ordered) return null;
  final byTime = [for (var i = 0; i < steps.length; i++) i]..sort((a, b) {
      final c = steps[a].startUtc.compareTo(steps[b].startUtc);
      return c != 0 ? c : a.compareTo(b);
    });
  final out = <int>[];
  for (final i in byTime) {
    if (out.isEmpty || steps[i].startUtc.isAfter(steps[out.last].startUtc)) {
      out.add(i);
    }
  }
  return out;
}

/// Kind of timer the user's appliance has.
enum TimerKind { startIn, readyIn, endTime, none }

/// An appliance the user wants to run on solar power.
class Appliance {
  final String id;

  /// Peak draw during the heating phase, kW.
  final double peakKw;

  /// How long the program runs.
  final Duration programDuration;

  /// How long the heavy (heating) phase at the start lasts.
  final Duration peakDuration;

  final TimerKind timerKind;

  /// How far ahead the timer can be set, or null if unlimited/unknown.
  final Duration? maxTimerAhead;

  /// Only schedule when someone is home and awake (dryer fire safety).
  final bool needsSomeoneHome;

  /// The steps a relative timer ("ready in", "start in") goes in: half an
  /// hour, or whole hours (many machines). Every delay the app gives is
  /// rounded up to it.
  final Duration timerStep;

  /// A relative timer in steps of more than an hour.
  bool get longTimerSteps =>
      relativeTimer && timerStep > const Duration(hours: 1);
  static const halfHourSteps = Duration(minutes: 30);

  /// The kWh per run the user entered (washer and dishwasher; r4-b2,
  /// review 4, #12), or null: the app's own figure ([planRunKwh]). The
  /// dryer's own number is in its [peakKw] already.
  final double? runKwh;

  /// A-15 ([readyByEnabled]): "Klaar vóór …": the latest local time of day
  /// the run must be done, as time after midnight on the town's clock
  /// (Settings.readyBy); null: no own end time. The plan picks the best
  /// start that ends before it ([DayPlan.readyByLossKwh]).
  final Duration? readyBy;

  const Appliance({
    required this.id,
    required this.peakKw,
    required this.programDuration,
    required this.peakDuration,
    this.timerKind = TimerKind.none,
    this.maxTimerAhead,
    this.needsSomeoneHome = false,
    this.timerStep = halfHourSteps,
    this.runKwh,
    this.readyBy,
  });

  /// u1plan (C14, S3): this appliance with the fields given changed and
  /// every other field as it is ([noTimerReach]: no known reach). Whoever
  /// adds a field to [Appliance] adds it here too; a hand-written copy
  /// lost [runKwh] before.
  Appliance copyWith({
    double? peakKw,
    Duration? programDuration,
    Duration? peakDuration,
    TimerKind? timerKind,
    Duration? maxTimerAhead,
    bool noTimerReach = false,
    bool? needsSomeoneHome,
    Duration? timerStep,
    double? runKwh,
    Duration? readyBy,
    bool noReadyBy = false,
  }) =>
      Appliance(
        id: id,
        peakKw: peakKw ?? this.peakKw,
        programDuration: programDuration ?? this.programDuration,
        peakDuration: peakDuration ?? this.peakDuration,
        timerKind: timerKind ?? this.timerKind,
        maxTimerAhead:
            noTimerReach ? null : maxTimerAhead ?? this.maxTimerAhead,
        needsSomeoneHome: needsSomeoneHome ?? this.needsSomeoneHome,
        timerStep: timerStep ?? this.timerStep,
        runKwh: runKwh ?? this.runKwh,
        readyBy: noReadyBy ? null : readyBy ?? this.readyBy,
      );

  /// u2plan (D14): the timer the plans can really use. A "ready in" or
  /// end-time timer whose reach is not longer than the program (rounded
  /// to its step) can only be set at the very moment of the start, so it
  /// is no help: the machine is switched on by hand, as without a timer.
  /// [timerInstruction] used this only for its text (C51), while the
  /// planners, the start message, the widget and "Waarom?" still read the
  /// stored kind; [withUsableTimer] now decides it once, where the
  /// appliance is built (Settings.toAppliances).
  TimerKind get usableTimerKind {
    final reach = maxTimerAhead;
    if (reach == null) return timerKind;
    return switch (timerKind) {
      TimerKind.readyIn when _ceilTo(programDuration, timerStep) >= reach =>
        TimerKind.none,
      TimerKind.endTime when programDuration >= reach => TimerKind.none,
      _ => timerKind,
    };
  }

  /// The furthest the timer can really be set: [maxTimerAhead], for a timer
  /// in steps down to a whole step (nine hours in steps of two: eight).
  Duration? get furthestSetting {
    final max = maxTimerAhead;
    if (max == null || !relativeTimer) return max;
    final most = _floorTo(max, timerStep);
    return most > Duration.zero ? most : max;
  }

  /// This appliance with [usableTimerKind] as its kind (u2plan, D14).
  Appliance withUsableTimer() {
    final k = usableTimerKind;
    return k == timerKind ? this : copyWith(timerKind: k);
  }

  /// True for a timer that counts from the moment it is set.
  bool get relativeTimer =>
      timerKind == TimerKind.readyIn || timerKind == TimerKind.startIn;

  /// True when it draws its heavy power for an hour or more (the dryer
  /// heats for its whole program): the whole run must then be in the sun,
  /// not only its start.
  bool get heatsLong => peakDuration >= const Duration(hours: 1);

  /// Defaults from the product plan (§6). The kWh per run is calibrated
  /// against Milieu Centraal yearly-use figures. The program lengths come
  /// from that load model (a heavy phase and a quiet tail), not from a
  /// measured program: an eco program can take much longer (P056-2,
  /// honderd perspectieven). The user can set the real length.
  static const washer = Appliance(
    id: 'wasmachine',
    peakKw: 2.0,
    programDuration: Duration(minutes: 112),
    peakDuration: Duration(minutes: 12),
    timerKind: TimerKind.readyIn,
  );
  static const dishwasher = Appliance(
    id: 'vaatwasser',
    peakKw: 2.0,
    programDuration: Duration(minutes: 150),
    peakDuration: Duration(minutes: 23),
    timerKind: TimerKind.readyIn,
  );
  static const dryer = Appliance(
    id: 'wasdroger',
    peakKw: 0.8,
    programDuration: Duration(minutes: 150),
    peakDuration: Duration(minutes: 150),
    needsSomeoneHome: true,
  );
}

/// Overall judgement of a day, for the big label on the home screen.
enum DayVerdict { zonnig, wisselend, weinigZon }

/// Why a chosen appliance is not in the day's plan.
enum SkipReason {
  /// It needs someone at home, and nobody is home in the daytime.
  notHome,

  /// No room left in the sunny window (after the runs before it).
  noRoom,

  /// It would still be heating well after the sun is gone (the dryer).
  heatsAfterSun,

  /// Off-grid: it does not fit in what the battery has over
  /// (core/off_grid.dart).
  battery,

  /// Off-grid: it asks more than the inverter can give.
  inverter,
}

/// The room around a planned start, for a timer that cannot hit it exactly
/// ([timerInstruction]): every start from [fromUtc] to [untilUtc] is as
/// good as the planned one. [notBeforeUtc]: never a start before it (the
/// dryer: its laundry is still in the washing machine).
typedef RunRoom = ({
  DateTime fromUtc,
  DateTime untilUtc,
  DateTime? notBeforeUtc
});

/// One scheduled appliance inside the day plan.
class PlannedRun {
  final Appliance appliance;
  final DateTime startUtc;
  DateTime get endUtc => startUtc.add(appliance.programDuration);

  /// r5-d (review 5, the home battery): the run does not fit in the sun
  /// but does in the evening "uit je batterij", from [startUtc] (after the
  /// sun). Such runs are never in [DayPlan.runs] (the sun plan, its
  /// notifications and widget); they are in [DayPlan.battery]
  /// ([BatteryDay.runs]) and [DayPlan.batteryRunOf]. The row says
  /// "Wasdroger: vanavond uit je batterij, vanaf 19:00"
  /// (S.accuRij); "Timer gezet" / "Aangezet" logs it as own sun with
  /// the round trip ([BatteryDay.runSavedKwh], loggedSavedKwh).
  final bool fromBattery;

  /// The room around [startUtc] for a timer in steps; null: not known.
  final RunRoom? room;

  /// For a timer in steps of more than an hour: what each start around the
  /// planned one saves, so the step before or after it is chosen by the sun
  /// ([_setting]); null: not known.
  final StepWorth? stepWorth;

  /// Nobody is home on the day of this run: its timer is set before people
  /// leave, about this moment, and cannot be set later. Null: any time.
  final DateTime? setByUtc;

  /// With [setByUtc]: the quiet hours of the day. The furthest setting of
  /// a timer that does not reach the planned start keeps out of them too.
  final QuietHours? quiet;
  const PlannedRun(
      {required this.appliance,
      required this.startUtc,
      this.fromBattery = false,
      this.room,
      this.stepWorth,
      this.setByUtc,
      this.quiet});
}

/// The kWh a run saves per start (on the price: how much cheaper it is, on
/// the same scale), a quarter of an hour apart from [fromUtc]; negative: no
/// start for it (quiet hours, another machine still heating).
class StepWorth {
  final DateTime fromUtc;
  final List<double> kwh;

  /// For a run on the price: with the cheaper side beyond the timer's
  /// reach, it is set later, not started before the cheap hours.
  final bool onPrice;
  const StepWorth(this.fromUtc, this.kwh, {this.onPrice = false});

  double at(DateTime t) {
    final i = (t.difference(fromUtc).inSeconds / 900).round();
    return i < 0 || i >= kwh.length ? -1 : kwh[i];
  }
}

/// Timers set at [setAtUtc] on a day nobody is home after it: the last
/// start of [a] its timer reaches, or null without a known reach.
DateTime? _lastSettable(Appliance a, DateTime setAtUtc) {
  final reach = a.maxTimerAhead;
  if (reach == null || a.timerKind == TimerKind.none) return null;
  final far =
      setAtUtc.add(a.relativeTimer ? _floorTo(reach, a.timerStep) : reach);
  return a.timerKind == TimerKind.startIn
      ? far
      : far.subtract(a.programDuration);
}

/// Whether the timer of [a] goes in steps of more than an hour: a start
/// between two of them can be an hour or more off.
bool _longSteps(Appliance a) => a.longTimerSteps;

/// Whether a timer in long steps ([_longSteps]) set at [setAtUtc] starts
/// [a] at [at], to a quarter of an hour. True for every other timer.
bool _onTimerStep(Appliance a, DateTime at, DateTime setAtUtc) {
  if (!_longSteps(a)) return true;
  final ahead = (a.timerKind == TimerKind.readyIn
          ? at.add(a.programDuration)
          : at)
      .difference(setAtUtc)
      .inMinutes;
  final step = a.timerStep.inMinutes;
  final off = ahead % step;
  return ahead > 15 && min(off, step - off) <= 15;
}

/// The [RunRoom] of a run of [a] at [startUtc]: a quarter of an hour at a
/// time, at most one timer step either way, as long as [asGood] says so.
/// Earlier only as far as [earlierOk] and [notBeforeUtc] let it. Null when
/// it adds nothing.
RunRoom? roomAround(Appliance a, DateTime startUtc,
    {required bool Function(DateTime t) asGood,
    required bool Function(DateTime t) earlierOk,
    DateTime? notBeforeUtc}) {
  var from = startUtc, until = startUtc;
  if (a.relativeTimer) {
    const q = Duration(minutes: 15);
    final first = startUtc.subtract(a.timerStep);
    final last = startUtc.add(a.timerStep);
    for (var t = startUtc.subtract(q);
        !t.isBefore(first) &&
            (notBeforeUtc == null || !t.isBefore(notBeforeUtc)) &&
            earlierOk(t) &&
            asGood(t);
        t = t.subtract(q)) {
      from = t;
    }
    for (var t = startUtc.add(q); !t.isAfter(last) && asGood(t); t = t.add(q)) {
      until = t;
    }
  } else if (notBeforeUtc == null) {
    return null;
  }
  return (fromUtc: from, untilUtc: until, notBeforeUtc: notBeforeUtc);
}

/// Ronde 6, groep AC (V13): what the app advised before for one day: the
/// window and the start of each run in it. Given to [buildDayPlan] as
/// `keep`, the plan keeps that window and those starts while the new
/// forecast does not make others clearly better ([kStickyMinKwh],
/// [kStickyShare], [kStickyWindowSlack]): a new forecast with the same
/// weather and a bit of noise no longer moves the start back and forth.
class PlanAnchor {
  final DateTime? windowStartUtc;
  final DateTime? windowEndUtc;

  /// Appliance id → the start the app advised (the runs in the sun, a
  /// wash before it, [DayPlan.beforeSun], and the runs after the window,
  /// [DayPlan.afterSun]; not a run from the home battery).
  final Map<String, DateTime> starts;

  /// The car's charging window advised before ([evAdvice] in
  /// core/flex_load.dart), or null.
  final ({DateTime fromUtc, DateTime toUtc})? car;

  const PlanAnchor(
      {this.windowStartUtc,
      this.windowEndUtc,
      this.starts = const {},
      this.car});

  /// This anchor with [car] as the car's window.
  PlanAnchor withCar(({DateTime fromUtc, DateTime toUtc})? car) => PlanAnchor(
      windowStartUtc: windowStartUtc,
      windowEndUtc: windowEndUtc,
      starts: starts,
      car: car);

  /// What [plan] advises: its window and the starts of its runs; on a
  /// grey day without a window the moments it names "if it must run
  /// today" ([DayPlan.greyRuns]). Null when it advises nothing.
  static PlanAnchor? of(DayPlan plan) {
    final ws = plan.windowStartUtc, we = plan.windowEndUtc;
    if (ws == null || we == null) {
      if (plan.greyRuns.isEmpty) return null;
      return PlanAnchor(starts: {
        for (final r in plan.greyRuns) r.appliance.id: r.startUtc,
      });
    }
    return PlanAnchor(windowStartUtc: ws, windowEndUtc: we, starts: {
      for (final r in plan.runs)
        if (!r.fromBattery) r.appliance.id: r.startUtc,
    });
  }
}

/// The most the runs may draw together from [fromUtc] to [toUtc] ([kwAt],
/// kW). With an own power limit: that limit less the house, plus the least
/// own sun of the stretch; it holds always ([hard]). With only a capacity
/// tariff: what one machine alone takes, plus that sun; a run that would
/// then find no moment left starts all the same. Machines heat together
/// within it only when there is no half hour left for one alone
/// ([_oneByOne]).
class PowerRoom {
  final double Function(DateTime fromUtc, DateTime toUtc) kwAt;
  final bool hard;
  const PowerRoom(this.kwAt, {this.hard = true});
}

class DayPlan {
  final DayVerdict verdict;

  /// Best contiguous window, or null on a dark day.
  final DateTime? windowStartUtc;
  final DateTime? windowEndUtc;

  /// Peak surplus of the day, kW.
  final double maxSurplusKw;
  final List<PlannedRun> runs;

  /// With a zonwekker: the run timed to finish when the user comes home.
  final PlannedRun? anchoredRun;

  /// The chosen appliances that are not in [runs], and why. Only filled
  /// on a day with a sunny window (on a grey day nothing is planned).
  final Map<String, SkipReason> skipped;

  /// What a run on this plan really gains from the own sun, compared with
  /// an ordinary moment of the day ([SunGain]); null on a grey day.
  final SunGain? gain;

  /// The panels give too little for the appliances today: the sunny
  /// window would gain nothing the app can show over an ordinary moment
  /// ([kTooLittleSunKwh]). The plan is then a grey day (no window, no
  /// runs) with one honest line instead.
  final bool tooLittleSun;

  /// The day's word where the sky and the panels disagree; else null.
  /// With [tooLittleSun] the [verdict] is "weinig zon" for the plan's
  /// sake, but one panel under a cloudless July sky has no lack of sun.
  /// A fence of panels is "wisselend" on every cloudless day of the year
  /// ([kCloudlessSunShare]).
  final DayVerdict? skyVerdict;

  /// The day's word and picture: [skyVerdict], else [verdict].
  DayVerdict get sky => skyVerdict ?? verdict;

  /// With [tooLittleSun]: what the sunny window would have gained over an
  /// ordinary moment, kWh (below [kTooLittleSunKwh]); shown behind
  /// "Waarom?".
  final double? tooLittleKwh;

  /// The runs that did not fit in the sunny window but are planned after
  /// it, because the forecast sun still covers at least
  /// [kAfterSunMinShare] of them: appliance id → the share it covers
  /// (0..1). Every channel says it: "Dekt ± 70% met zon". a25fix1
  /// (texts-1): that share is the counted one ([countedSunShare]), as in
  /// "Waarom?"; the measured shape only chooses the start.
  final Map<String, double> afterSun;

  /// r5-a (review 5, §2.8): the heat pump's daytime load this plan took
  /// off the sun, kW ([PlanContext.heatingLoadKw]); 0 without one. The [verdict] is
  /// the weather's (judged without it); the window and the runs are what
  /// is left after it. The screen says the effect in one line. One
  /// exception without a heat pump: with [tooLittleSun] the verdict is
  /// [DayVerdict.weinigZon] whatever the weather; the day's word and
  /// picture are then [sky].
  final double heatingKw;

  const DayPlan({
    required this.verdict,
    required this.windowStartUtc,
    required this.windowEndUtc,
    required this.maxSurplusKw,
    required this.runs,
    this.anchoredRun,
    this.skipped = const {},
    this.gain,
    this.tooLittleSun = false,
    this.tooLittleKwh,
    this.skyVerdict,
    this.afterSun = const {},
    this.heatingKw = 0,
    this.houseDeltaKw = 0,
    this.battery,
    this.quiet,
    this.readyByLossKwh = const {},
    this.beforeSun = const {},
    this.greyRuns = const [],
    this.greyShares = const {},
    this.onPrice = false,
    this.powerRoom,
    this.cheapest = const {},
  });

  /// The runs in [runs] whose start the price chose together with the own
  /// sun (core/money_starts.dart). Their row says why
  /// ([Strings.bwZonEnPrijs]).
  final Set<String> cheapest;

  /// What the user's own power limit or a capacity tariff leaves the runs
  /// of this day; null without. [staggeredRuns] then starts late runs one by one.
  final PowerRoom? powerRoom;

  /// The plan on the price as a day (core/price_plan.dart). It is made anew
  /// at each look and already spaces its runs, by the hours that cost least:
  /// [staggeredRuns] moves none of its coming runs.
  final bool onPrice;

  /// Group L (round 3, L6): the runs in [runs] planned before the sunny
  /// window on purpose: the washing machine on a short day, so the dryer
  /// (more kWh) gets the window. Their row says why ([Strings.lVoorDeZon]).
  final Set<String> beforeSun;

  /// Group L (round 3, L5): on a day without a window ("weinig zon", not
  /// [tooLittleSun]) the best start per appliance when the sun still
  /// covers a real part of it ([kGreyMinShare], and at least
  /// [kTooLittleSunKwh] more than an ordinary moment). Never in [runs]:
  /// no message, timer or widget plans on them; the grey day's card names
  /// them as "if it must run today". Empty otherwise.
  final List<PlannedRun> greyRuns;

  /// The counted share ([countedSunShare]) of each run of [greyRuns].
  final Map<String, double> greyShares;

  /// "± 40%" for a run of [greyRuns], in whole tens of percent.
  int? greyPct(String applianceId) {
    final share = greyShares[applianceId];
    if (share == null) return null;
    return ((share * 10).round() * 10).clamp(10, 90);
  }

  /// A-15 ([readyByEnabled]): for each appliance with its own end time
  /// ([Appliance.readyBy]): the own-sun kWh that end time costs against
  /// the plan without it (0 when the best moment is before it anyway; the
  /// whole saving when the run does not fit before it).
  final Map<String, double> readyByLossKwh;

  /// a25fix1 (plan-2): the quiet hours the plan was made with ("Niet
  /// plannen als je slaapt"), or null. [staggeredRuns] and [isRunOver]
  /// keep a late or pushed run out of them, as the planner did
  /// ([runTouchesQuiet]).
  final QuietHours? quiet;

  /// R3-B (review 6, §25.7): the part of [heatingKw] that is not a heat
  /// pump but the user's own base load minus the app's
  /// ([Settings.houseDeltaKw]); 0 when not given. May be negative.
  final double houseDeltaKw;

  /// The heat pump alone, kW: what the screen calls the heat pump.
  double get heatPumpKw => max(0.0, heatingKw - houseDeltaKw);

  /// GROUP-R (angles 172 and 173): the heat pump takes something off the
  /// sun worth a word ([heatPumpKw] above [kHeatPumpNoticeKw]) on a day
  /// that has sun to take from. One test for the line in the day's card
  /// (ui/today/day_cards.dart) and for [heatingTookTheSun], so the card
  /// never names a heat pump the plan did not count.
  bool get heatPumpNoticeable =>
      heatPumpKw > kHeatPumpNoticeKw && verdict != DayVerdict.weinigZon;

  /// r5-d: the home battery on this day ([planHomeBattery], an estimate);
  /// null without a home battery of a known size, off-grid, or without a
  /// forecast.
  final BatteryDay? battery;

  /// This plan with [b] as its [battery]. Every other field as it is:
  /// whoever adds a field to [DayPlan] adds it here too.
  DayPlan withBattery(BatteryDay? b) => DayPlan(
        verdict: verdict,
        windowStartUtc: windowStartUtc,
        windowEndUtc: windowEndUtc,
        maxSurplusKw: maxSurplusKw,
        runs: runs,
        anchoredRun: anchoredRun,
        skipped: skipped,
        gain: gain,
        tooLittleSun: tooLittleSun,
        tooLittleKwh: tooLittleKwh,
        skyVerdict: skyVerdict,
        afterSun: afterSun,
        heatingKw: heatingKw,
        houseDeltaKw: houseDeltaKw,
        battery: b,
        quiet: quiet,
        readyByLossKwh: readyByLossKwh,
        beforeSun: beforeSun,
        greyRuns: greyRuns,
        greyShares: greyShares,
        onPrice: onPrice,
        powerRoom: powerRoom,
        cheapest: cheapest,
      );

  /// This plan with [room] as its [powerRoom]; every other field as it is.
  DayPlan withPowerRoom(PowerRoom? room) => DayPlan(
        verdict: verdict,
        windowStartUtc: windowStartUtc,
        windowEndUtc: windowEndUtc,
        maxSurplusKw: maxSurplusKw,
        runs: runs,
        anchoredRun: anchoredRun,
        skipped: skipped,
        gain: gain,
        tooLittleSun: tooLittleSun,
        tooLittleKwh: tooLittleKwh,
        afterSun: afterSun,
        heatingKw: heatingKw,
        houseDeltaKw: houseDeltaKw,
        battery: battery,
        quiet: quiet,
        readyByLossKwh: readyByLossKwh,
        beforeSun: beforeSun,
        greyRuns: greyRuns,
        greyShares: greyShares,
        onPrice: onPrice,
        powerRoom: room,
        cheapest: cheapest,
      );

  /// This plan with [runs] as the price and the own sun together chose
  /// them (core/money_starts.dart): a start that moved is in [cheapest];
  /// what [chosen] holds and has no run is left out ([SkipReason.noRoom],
  /// so the plan on the price takes it).
  /// [afterSun]: the share of the runs past the window. [priced]: the price
  /// changes in the day; else only the own sun chose.
  DayPlan withCheapest(List<PlannedRun> runs, List<Appliance> chosen,
      {required bool priced,
      required Map<String, double> afterSun,
      ({List<PlannedRun> runs, Map<String, double> shares})? grey}) {
    final ids = {for (final r in runs) r.appliance.id};
    final moved = {
      for (final r in runs)
        if (!this.runs.any((o) =>
            o.appliance.id == r.appliance.id &&
            o.startUtc.isAtSameMomentAs(r.startUtc)))
          r.appliance.id
    };
    final sorted = [...runs]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    return DayPlan(
      verdict: verdict,
      windowStartUtc: windowStartUtc,
      windowEndUtc: windowEndUtc,
      maxSurplusKw: maxSurplusKw,
      runs: sorted,
      skipped: {
        for (final e in skipped.entries)
          if (!ids.contains(e.key)) e.key: e.value,
        for (final a in chosen)
          if (!ids.contains(a.id) && !skipped.containsKey(a.id))
            a.id: SkipReason.noRoom,
      },
      gain: gain,
      skyVerdict: skyVerdict,
      afterSun: afterSun,
      heatingKw: heatingKw,
      houseDeltaKw: houseDeltaKw,
      battery: battery,
      quiet: quiet,
      beforeSun: {
        for (final r in runs)
          if (r.appliance.id == Appliance.washer.id &&
              r.startUtc.isBefore(windowStartUtc!) &&
              ids.contains(Appliance.dryer.id) &&
              !(priced && moved.contains(r.appliance.id)))
            r.appliance.id
      },
      greyRuns: grey?.runs ?? const [],
      greyShares: grey?.shares ?? const {},
      onPrice: onPrice,
      powerRoom: powerRoom,
      cheapest: priced ? moved : const {},
    );
  }

  /// u1plan (C18): this plan for a day of the away period: no runs, no
  /// skipped appliances (nobody starts anything), the window and the
  /// weather as they are. The off-grid battery, the home battery and
  /// Today then count no runs on that day. The fields that belong to a
  /// run ([anchoredRun], [afterSun]) go with the runs; every other field
  /// as it is.
  DayPlan withoutRuns() => DayPlan(
        verdict: verdict,
        windowStartUtc: windowStartUtc,
        windowEndUtc: windowEndUtc,
        maxSurplusKw: maxSurplusKw,
        runs: const [],
        skipped: const {},
        gain: gain,
        tooLittleSun: tooLittleSun,
        tooLittleKwh: tooLittleKwh,
        skyVerdict: skyVerdict,
        heatingKw: heatingKw,
        houseDeltaKw: houseDeltaKw,
        battery: battery,
        quiet: quiet,
        readyByLossKwh: readyByLossKwh,
        onPrice: onPrice,
        powerRoom: powerRoom,
      );

  /// R3-B (review 6, §6.5): this plan with its runs at other starts
  /// ([runs], the same appliances): the home battery's sum moves them to
  /// after the battery is full (core/battery.dart). Every other field as
  /// it is: whoever adds a field to [DayPlan] adds it here too.
  DayPlan withRuns(List<PlannedRun> runs) => DayPlan(
        verdict: verdict,
        windowStartUtc: windowStartUtc,
        windowEndUtc: windowEndUtc,
        maxSurplusKw: maxSurplusKw,
        runs: runs,
        anchoredRun: anchoredRun,
        skipped: skipped,
        gain: gain,
        tooLittleSun: tooLittleSun,
        tooLittleKwh: tooLittleKwh,
        skyVerdict: skyVerdict,
        afterSun: afterSun,
        heatingKw: heatingKw,
        houseDeltaKw: houseDeltaKw,
        battery: battery,
        quiet: quiet,
        readyByLossKwh: readyByLossKwh,
        // Moved into the window it is no run before the sun any more.
        beforeSun: {
          for (final r in runs)
            if (beforeSun.contains(r.appliance.id) &&
                windowStartUtc != null &&
                r.startUtc.isBefore(windowStartUtc!))
              r.appliance.id
        },
        greyRuns: greyRuns,
        greyShares: greyShares,
        onPrice: onPrice,
        powerRoom: powerRoom,
        cheapest: cheapest,
      );

  /// Update 2 (u2msg, D2): this plan without the appliances in [ids]
  /// ("Vandaag niet"): their sun runs, their run from the home battery
  /// ([BatteryDay.withoutRuns]), the anchored run when it is one of them
  /// and their share after the sun. Every other field as it is (the
  /// battery, the heat pump, the house): whoever adds a field to
  /// [DayPlan] adds it here too. The plan itself when none is in it.
  DayPlan withoutAppliances(Set<String> ids) {
    bool gone(PlannedRun r) => ids.contains(r.appliance.id);
    final b = battery;
    if (ids.isEmpty ||
        (!runs.any(gone) &&
            !greyRuns.any(gone) &&
            !(b?.runs.any(gone) ?? false))) {
      return this;
    }
    final anchored = anchoredRun;
    return DayPlan(
      verdict: verdict,
      windowStartUtc: windowStartUtc,
      windowEndUtc: windowEndUtc,
      maxSurplusKw: maxSurplusKw,
      runs: [
        for (final r in runs)
          if (!gone(r)) r
      ],
      anchoredRun: anchored != null && gone(anchored) ? null : anchored,
      skipped: skipped,
      gain: gain,
      tooLittleSun: tooLittleSun,
      tooLittleKwh: tooLittleKwh,
      skyVerdict: skyVerdict,
      afterSun: {
        for (final e in afterSun.entries)
          if (!ids.contains(e.key)) e.key: e.value
      },
      heatingKw: heatingKw,
      houseDeltaKw: houseDeltaKw,
      battery: b?.withoutRuns(ids),
      quiet: quiet,
      readyByLossKwh: {
        for (final e in readyByLossKwh.entries)
          if (!ids.contains(e.key)) e.key: e.value
      },
      beforeSun: beforeSun.difference(ids),
      greyRuns: [
        for (final r in greyRuns)
          if (!gone(r)) r
      ],
      greyShares: {
        for (final e in greyShares.entries)
          if (!ids.contains(e.key)) e.key: e.value
      },
      onPrice: onPrice,
      powerRoom: powerRoom,
    );
  }

  /// ([PlannedRun.fromBattery]), or null. For the row's one advice
  /// (design review 5, §3.0 #1): the dryer that has no room in the sun
  /// ([noRoomInSun]) says this instead of "past niet" when it is set.
  PlannedRun? batteryRunOf(String applianceId) =>
      battery?.runOf(applianceId);

  /// The heat pump left no room in the sun: a sunny or mixed day by the
  /// weather, without a window ([heatingKw] > 0).
  bool get heatingTookTheSun =>
      heatPumpNoticeable && windowStartUtc == null;

  /// When the last planned run is done, or the window's end when that is
  /// later: until then the plan has something to say (a run after the
  /// window, [afterSun], ends after it). Null on a grey day.
  DateTime? get doneByUtc {
    var end = windowEndUtc;
    if (end == null) return null;
    for (final r in runs) {
      if (r.endUtc.isAfter(end!)) end = r.endUtc;
    }
    return end;
  }

  /// "± 70%": [afterSun] of [applianceId] in whole tens of percent, or
  /// null when the run is not an after-the-window run or the sun covers
  /// it (nearly) whole.
  int? afterSunPct(String applianceId) {
    final share = afterSun[applianceId];
    if (share == null) return null;
    final pct = (share * 10).round() * 10;
    // a25fix1 (texts-1): never "± 0%" for a run planned on the sun.
    return pct >= 100 ? null : max(10, pct);
  }

  /// The extra own-sun kWh of the planned runs at their planned starts
  /// ([savedKwhOf]): what the plan saves, in kWh. 0 without [gain].
  double get gainKwh => runs.fold(
      0.0, (a, r) => a + savedKwhOf(r.appliance.id, r.startUtc));

  /// [runs], each from the start in [starts] when it has one there.
  List<PlannedRun> runsAt(Map<String, DateTime> starts) => [
        for (final r in runs)
          PlannedRun(
              appliance: r.appliance,
              startUtc: starts[r.appliance.id] ?? r.startUtc,
              fromBattery: r.fromBattery),
      ];

  /// [gainKwh] with each run from the start in [starts] (the start its
  /// row shows, [RunView.shownStartUtc]), else its planned start. Logic
  /// round 3: a late run counts as "Aangezet" will count it, so the
  /// plan's figure in "Waarom?" adds up with the run's own lines.
  /// The other runs take their part of the sun from their shown start
  /// too, so runs that really overlap share the sun.
  double gainKwhAt(Map<String, DateTime> starts) {
    final shown = runsAt(starts);
    return shown.fold(
        0.0, (a, r) => a + savedKwhOf(r.appliance.id, r.startUtc, runs: shown));
  }

  /// What a run of [applianceId] from [startUtc] saves on this plan
  /// ([SunGain.savedKwh]), with the plan's runs that start before it
  /// taking their part of the sun first: runs that overlap share the same
  /// sun (simulation of 6 November 2026, weakness 3). 0 without [gain].
  double savedKwhOf(String applianceId, DateTime startUtc,
      {List<PlannedRun>? runs}) {
    // R6-B (review 6, §1.3): with a home battery of a known size the
    // battery's own reckoning counts (what the house takes less from the
    // grid), not the extra own sun: the battery had kept that sun too.
    final bg = battery?.gain;
    if (bg != null) return gain == null ? 0 : bg.savedKwh(applianceId, startUtc);
    final g = gain;
    if (g == null) return 0;
    return g.savedKwh(applianceId, startUtc,
        before: earlierRuns(runs ?? this.runs, applianceId, startUtc));
  }

  /// The chosen appliances that do not fit in the sun on this day (not the
  /// ones left out because nobody is home), in the order they were chosen.
  List<String> get noRoomInSun => [
        for (final e in skipped.entries)
          if (e.value == SkipReason.noRoom ||
              e.value == SkipReason.heatsAfterSun)
            e.key,
      ];

  /// [noRoomInSun] without the runs "uit je batterij" ([batteryRunOf]):
  /// what the price (cheap hours, hourly prices) may still place. Logic
  /// cycle 2, round 4: one advice per appliance (r5-b); before, a dryer
  /// "vanavond uit je batterij" also got the cheap night on Today and in
  /// the morning message.
  List<String> get noRoomForPrice => [
        for (final id in noRoomInSun)
          if (batteryRunOf(id) == null) id,
      ];

  /// The hours without power on a schedule in the window, when they leave
  /// less than an hour of it: the window is then only where the sun is, no
  /// moment to start anything. Empty on any other day.
  List<OutageSpan> get windowCuts {
    final cuts = quiet?.allOutages;
    final from = windowStartUtc, to = windowEndUtc;
    if (cuts == null || from == null || to == null) return const [];
    final free = cuts
        .freeIn(from, to)
        .fold(Duration.zero, (d, f) => d + f.toUtc.difference(f.fromUtc));
    return free < const Duration(hours: 1) ? cuts.between(from, to) : const [];
  }

  /// Off-grid: the appliances the battery has no room for on this day.
  List<String> get overBattery => [
        for (final e in skipped.entries)
          if (e.value == SkipReason.battery) e.key,
      ];

  /// Off-grid: the appliances too heavy for the inverter.
  List<String> get tooHeavy => [
        for (final e in skipped.entries)
          if (e.value == SkipReason.inverter) e.key,
      ];
}

/// The runs of [runs] other than [applianceId] that start before
/// [startUtc]: they take their part of the sun first. A run with the same
/// start that comes earlier in [runs] counts as earlier too, so two runs
/// started at the same moment never both get all the sun.
List<PlannedRun> earlierRuns(
    List<PlannedRun> runs, String applianceId, DateTime startUtc) {
  final own = runs.indexWhere((r) => r.appliance.id == applianceId);
  return [
    for (final (i, r) in runs.indexed)
      if (r.appliance.id != applianceId &&
          (r.startUtc.isBefore(startUtc) ||
              (own >= 0 && i < own && r.startUtc.isAtSameMomentAs(startUtc))))
        r,
  ];
}

/// What the day's [steps] give in all, kWh ([acKw] per step).
double dayKwh(List<WeatherStep> steps, List<double> acKw) {
  var kwh = 0.0;
  for (var i = 0; i < steps.length; i++) {
    kwh += acKw[i] * steps[i].duration.inMinutes / 60.0;
  }
  return kwh;
}

/// Below this much left the app no longer says how much of the day's yield
/// is still to come. OWN CHOICE, not from a source.
const kStillToComeMinKwh = 0.2;

/// The part of [dayKwh] that is still ahead at [nowUtc]: the step that runs
/// now counts for the time it has left.
double kwhStillToCome(
    List<WeatherStep> steps, List<double> acKw, DateTime nowUtc) {
  var kwh = 0.0;
  for (var i = 0; i < steps.length; i++) {
    final end = steps[i].startUtc.add(steps[i].duration);
    if (!end.isAfter(nowUtc)) continue;
    final from =
        steps[i].startUtc.isAfter(nowUtc) ? steps[i].startUtc : nowUtc;
    kwh += acKw[i] * end.difference(from).inSeconds / 3600.0;
  }
  return kwh;
}

/// The house's own base load (fridge, router, standby), kW, plus a heat
/// pump's daytime load for heating ([heatingKw],
/// [PlanContext.heatingLoadKw]; 0 without one).
double baseLoadKw({required bool someoneHome, double heatingKw = 0}) =>
    houseLoadKw(someoneHome: someoneHome) + heatingKw;

/// The house's own base load without the heat pump: what the day's label
/// is judged on (r5-a, review 5, §2.8: the label follows the weather).
double houseLoadKw({required bool someoneHome}) => someoneHome ? 0.4 : 0.25;

/// How much of the winter's daytime heating a month needs, 0..1, January
/// (July in the south, [southern]) being 1. An OWN rough shape, no
/// source: most heating in the dark months, less in spring and autumn,
/// none in summer; the app says it is an estimate.
double heatingMonthShare(int month, {bool southern = false}) {
  const north = [1.0, 0.9, 0.7, 0.4, 0.15, 0.0, 0.0, 0.0, 0.1, 0.4, 0.7, 0.9];
  final m = (southern ? month + 5 : month - 1) % 12;
  return north[m];
}

/// R3-C (review 6, §8.6, E-28): the heating need by the day's expected
/// temperature instead of by the month: nothing from [kHeatingLimitC] up,
/// everything at [kHeatingFullC] (frost) and below, a straight line
/// between them (the idea of degree days). OWN ASSUMPTION, no source: 18
/// °C is the base that degree-day counts commonly use, frost as "the
/// depth of winter" the user's kW is asked for.
const kHeatingLimitC = 18.0;
const kHeatingFullC = 0.0;

/// GROUP-R (angle 172): below this a heat pump's daytime load, kW, is
/// rounding noise (a month that needs almost no heating): the plan and
/// the screen say nothing about it ([DayPlan.heatPumpNoticeable]).
/// update 4 (#17): 0.05, so the line, which shows one decimal, never
/// says "ongeveer 0,0 kW".
const kHeatPumpNoticeKw = 0.05;

/// The share (0..1) of the heat pump's winter load a day needs at an
/// expected temperature of [tempC] (the caller gives the mean over the
/// daylight, `Settings.heatingLoadKwFor`): 0 from [kHeatingLimitC] up, 1 at
/// [kHeatingFullC] and colder, a straight line in between (9 °C: 0.5).
double heatingTempShare(double tempC) =>
    ((kHeatingLimitC - tempC) / (kHeatingLimitC - kHeatingFullC))
        .clamp(0.0, 1.0);

/// Batch 2 (cooling, [coolingLoadEnabled]): the share (0..1) of the heat
/// pump's kW that cooling takes at an expected daytime temperature of
/// [tempC]. Source for the start: Eurostat, cooling degree days
/// (https://ec.europa.eu/eurostat/cache/metadata/en/nrg_chdd_esms.htm,
/// opened 4 December 2026): a day counts from a mean of 24 °C, as the
/// mean minus 21 °C. The full load at [kCoolingFullC] is an OWN
/// ASSUMPTION, no source, as is using the same kW as for heating.
const kCoolingLimitC = 24.0;
const kCoolingBaseC = 21.0;
const kCoolingFullC = 35.0;
double coolingTempShare(double tempC) => tempC < kCoolingLimitC
    ? 0
    : ((tempC - kCoolingBaseC) / (kCoolingFullC - kCoolingBaseC))
        .clamp(0.0, 1.0);

/// The mean real air temperature of [steps] while the sun gives light
/// (the heat pump's load counts against the daytime sun); null when the
/// source gave no temperature ([WeatherStep.tempKnown]) or no daylight.
double? daytimeMeanTemp(List<WeatherStep> steps) {
  var sum = 0.0, n = 0;
  for (final s in steps) {
    if (!s.tempKnown || !(s.ghi > 0)) continue;
    sum += s.temperatureC;
    n++;
  }
  return n == 0 ? null : sum / n;
}

/// Surplus per step: production minus the house's own base load (with a
/// heat pump's [heatingKw], [baseLoadKw]).
List<double> surplusSeries(List<double> acKw,
    {required bool someoneHome, double heatingKw = 0}) {
  final base = baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw);
  return [for (final p in acKw) max(0.0, p - base)];
}

/// Thresholds from the product plan (§6) for a normal rooftop system.
const _kwSunny = 1.5;
const _kwMixed = 0.7;

/// Cycle 3, group D (angle 33): a day is only labelled "zonnig" when the
/// roof gives at least this share of its rated output for an hour: the
/// share the small systems' "wisselend" needs ([verdictBasis], 30 %).
/// OWN CHOICE, not from a source: on a typical roof (3.4 kW) the fixed
/// thresholds (1.9 kW, 55 %) are stricter, so only roofs above about
/// 6 kW AC (±7 kWp) can meet it, and there a sky that gives under 30 %
/// of the panels' power is no sunny sky.
const kSunnyShareOfRated = 0.3;

/// A day is only labelled "zonnig" when the sun shines for at least about
/// 3/8 of the time it is up ([sunShareOfDay], sun_hours.dart). With less it
/// is "mostly cloudy" for the US National Weather Service (clouds over 5/8
/// to 7/8 of the sky, https://www.weather.gov/bgm/forecast_terms, read 25
/// December 2026). 0.33 and not 0.375, as the share from hourly light comes
/// out 0.05 below the measured one. Tested on 388 days of 2025 at NOAA's
/// seven SURFRAD stations (one-minute sun): on a roof of 4 kWp 34 of the
/// 299 days called "zonnig" had less than 3/8 sun; this rule takes 31 of
/// them out, and one day with sun for more than half of the time.
const kSunnySunShare = 0.33;

/// From this [sunShareOfDay] on hardly a cloud passes: "wisselend" is then
/// the panels' direction, not the sky ([DayPlan.skyVerdict]). OWN CHOICE.
const kCloudlessSunShare = 0.8;

/// How a day is judged, in kW. Without a known [capacityKw]: the plan's
/// fixed thresholds on surplus above the base load. With it: on production,
/// where the same fixed thresholds (1.5 / 0.7 kW above the base load) apply
/// as long as the system can reach them, and smaller systems are judged
/// relative to what they can deliver (55% / 30% of rated output). One
/// continuous yardstick, so a bigger roof never gets a worse label for the
/// same sky, and a balcony system can still have a sunny day.
///
/// [heatingKw]: a heat pump's load in the base load (the plan's
/// yardstick); 0 for the day's label, which follows the weather.
({bool onProduction, double sunnyKw, double mixedKw}) verdictBasis({
  double? capacityKw,
  required bool someoneHome,
  double heatingKw = 0,
}) {
  if (capacityKw == null) {
    return (onProduction: false, sunnyKw: _kwSunny, mixedKw: _kwMixed);
  }
  final base = baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw);
  final sunny = min(_kwSunny + base, 0.55 * capacityKw);
  final mixed = min(_kwMixed + base, 0.3 * capacityKw);
  if (heatingKw <= 0) {
    return (onProduction: true, sunnyKw: sunny, mixedKw: mixed);
  }
  // u1plan (C13), moved here by update 2 (u2money, D19): the caps
  // relative to the rated output ignored the heat pump. The room is what
  // the sun leaves after the base load AND the heat pump: the yardstick
  // without it, plus its load. One yardstick for the plan and the winter
  // card (core/season.dart).
  final plain = verdictBasis(capacityKw: capacityKw, someoneHome: someoneHome);
  return (
    onProduction: true,
    sunnyKw: max(sunny, plain.sunnyKw + heatingKw),
    mixedKw: max(mixed, plain.mixedKw + heatingKw),
  );
}

DayVerdict _verdict(
  List<double> surplus,
  Duration step,
  double sunnyKw,
  double mixedKw,
) {
  Duration above(double kw) {
    var total = Duration.zero;
    for (final s in surplus) {
      if (s >= kw) total += step;
    }
    return total;
  }

  if (above(sunnyKw) >= const Duration(hours: 1)) return DayVerdict.zonnig;
  if (above(mixedKw) >= const Duration(hours: 1)) return DayVerdict.wisselend;
  return DayVerdict.weinigZon;
}

/// [t] rounded to a half hour, up or down, on the town's clock: in
/// Kathmandu (UTC+5:45) a half hour of UTC would show as :15 or :45.
DateTime roundToHalfHour(DateTime t, {required bool up}) {
  final utc = t.toUtc();
  final wall = placeFields(utc);
  final partial =
      wall.second > 0 || wall.millisecond > 0 || wall.microsecond > 0;
  final minutes = wall.minute + (up && partial ? 1 : 0);
  final rounded = up ? ((minutes + 29) ~/ 30) * 30 : (minutes ~/ 30) * 30;
  final intoHour = Duration(
      minutes: wall.minute,
      seconds: wall.second,
      milliseconds: wall.millisecond,
      microseconds: wall.microsecond);
  return utc.subtract(intoHour).add(Duration(minutes: rounded));
}

/// Builds the plan for one day from weather-derived AC power.
///
/// Window rule (§6): the longest contiguous period where surplus is at least
/// min(1.5 kW, 60% of the day's peak surplus); edges rounded to half hours.
/// The biggest appliance starts first; the next starts 1 hour later because
/// appliances draw most power while heating at the start.
/// [anchorEndUtc] is the "zonwekker": when set, runs are placed so the last
/// one finishes as close as possible before this moment (e.g. coming home),
/// still inside the solar window.
/// [capacityKw] is the system's [PvSystem.ratedAcKw]; see [verdictBasis].
///
/// Since 6 November 2026 (effectiveness review, product decisions 2 and
/// 3): without a zonwekker the first (biggest) run no longer simply starts
/// at the window's start, but at the half hour where the forecast sun
/// covers the runs best in their measured shape (REFIT, [refitCoveredKwh]);
/// no run that fits from the window's start is ever lost by it. With
/// [honest] (on the grid, no battery) a window that gains less than
/// [kTooLittleSunKwh] over an ordinary moment is no window
/// ([DayPlan.tooLittleSun]). [shareCaps]: the most of each run the panels
/// can give ([PlanContext.sunShares]), for [DayPlan.gain]. [heatingKw]: a
/// heat pump's daytime load ([PlanContext.heatingLoadKw]), in every
/// surplus the plan uses ([baseLoadKw]).
///
/// [sunShare]: the part of the day with sun, for the label only
/// ([kSunnySunShare]).
/// With [afterSun] (on the grid; product decision on the simulation of 6
/// November 2026): an appliance that does not fit in the window is planned
/// after it when the forecast sun still covers at least
/// [kAfterSunMinShare] of it, together with the runs before it
/// ([_afterTheWindow], [DayPlan.afterSun]).
///
/// [timersSetUtc]: on a day nobody is home, about when the timers are set
/// before people leave. A run then only gets a start its timer can give
/// from that moment: within its reach, and on its steps when those are
/// longer than an hour. A timer that does not reach the sun is no timer.
/// [clouds] (a roof on the grid without a battery): what the app says the
/// sun covers of a run ([DayPlan.gain]) counts passing clouds
/// ([SunPower.clouds]). The starts are chosen without it: measured over the
/// same days as [kSkySpread], choosing with it gave no more own sun.
DayPlan buildDayPlan({
  required List<WeatherStep> steps,
  required List<double> acKw,
  required List<Appliance> appliances,
  required bool someoneHome,
  DateTime? anchorEndUtc,
  double? capacityKw,
  double? labelCapacityKw,
  double? sunShare,
  bool honest = false,
  Map<String, double> shareCaps = const {},
  bool afterSun = false,
  double heatingKw = 0,
  double houseDeltaKw = 0,
  QuietHours? quiet,
  double? exportLimitKw,
  Duration? earlyWashNotBefore,
  bool earlyWashBlocked = false,
  List<WashPriceHour>? earlyWashPrices,
  PlanAnchor? keep,
  DateTime? timersSetUtc,
  bool clouds = false,
}) {
  DayPlan build(List<Appliance> list, PlanAnchor? keep, OutageSpan? within) =>
      _buildDayPlan(
      steps: steps,
      acKw: acKw,
      appliances: list,
      someoneHome: someoneHome,
      anchorEndUtc: anchorEndUtc,
      capacityKw: capacityKw,
      labelCapacityKw: labelCapacityKw,
      sunShare: sunShare,
      honest: honest,
      shareCaps: shareCaps,
      afterSun: afterSun,
      heatingKw: heatingKw,
      houseDeltaKw: houseDeltaKw,
      quiet: quiet,
      exportLimitKw: exportLimitKw,
      earlyWashNotBefore: earlyWashNotBefore,
      earlyWashBlocked: earlyWashBlocked,
      earlyWashPrices: earlyWashPrices,
      keep: stickyPlanEnabled ? keep : null,
      timersSetUtc: someoneHome ? null : timersSetUtc,
      clouds: clouds,
      within: within);
  DayPlan make(List<Appliance> list, {PlanAnchor? keep}) {
    final plan = build(list, keep, null);
    // Hours without power on a schedule can split the sunny part of the
    // day, and the longest piece is not always the one a program fits in:
    // the piece whose runs save the most sun is the window then. The piece
    // advised before stays unless another is clearly better.
    final cuts = quiet?.allOutages;
    if (cuts == null || steps.isEmpty || plan.windowStartUtc == null) {
      return plan;
    }
    final before = keep?.windowStartUtc;
    double worth(DayPlan p) {
      final kwh = p.gainKwh;
      final start = p.windowStartUtc;
      return before != null && start != null && !cuts.touches(before, start) &&
              !cuts.touches(start, before)
          ? kwh + stickyMarginKwh(kwh)
          : kwh;
    }

    var best = plan;
    var most = worth(plan);
    final free = cuts.freeIn(
        steps.first.startUtc, steps.last.startUtc.add(steps.last.duration));
    for (final span in free.length < 2 ? const <OutageSpan>[] : free) {
      final other = build(list, keep, span);
      final start = other.windowStartUtc;
      if (start == null || start == best.windowStartUtc) continue;
      final w = worth(other);
      if (w > most + 0.01 ||
          (w > most - 0.01 && other.runs.length > best.runs.length)) {
        best = other;
        most = w;
      }
    }
    return best;
  }

  // A-15 (kReadyBy): the plan with the own end times, and what they cost
  // against the same plan without them.
  if (!readyByEnabled || !appliances.any((a) => a.readyBy != null)) {
    return make(appliances, keep: keep);
  }
  // Ronde 6, groep AC: the plan without the end times keeps the advice of
  // before too, so what an end time costs never counts what keeping the
  // advice costs (at most [stickyMarginKwh]).
  final free = make([for (final a in appliances) a.copyWith(noReadyBy: true)],
      keep: keep);
  return _withReadyBy(make(appliances, keep: keep), free, appliances);
}

DayPlan _buildDayPlan({
  required List<WeatherStep> steps,
  required List<double> acKw,
  required List<Appliance> appliances,
  required bool someoneHome,
  DateTime? anchorEndUtc,
  double? capacityKw,
  double? labelCapacityKw,
  double? sunShare,
  bool honest = false,
  Map<String, double> shareCaps = const {},
  bool afterSun = false,
  double heatingKw = 0,
  double houseDeltaKw = 0,
  QuietHours? quiet,
  double? exportLimitKw,
  Duration? earlyWashNotBefore,
  bool earlyWashBlocked = false,
  List<WashPriceHour>? earlyWashPrices,
  PlanAnchor? keep,
  DateTime? timersSetUtc,
  bool clouds = false,
  // Only a window within these hours (one piece of a day with cuts).
  OutageSpan? within,
}) {
  assert(steps.length == acKw.length);
  // A broken value must not crash the plan; treat it as no sun.
  acKw = [for (final v in acKw) v.isFinite ? v : 0.0];
  // Logica-ronde 5: steps out of order or twice gave a window that ended
  // before it began, or past the day.
  final order = stepOrder(steps);
  if (order != null) {
    steps = [for (final i in order) steps[i]];
    acKw = [for (final i in order) i < acKw.length ? acKw[i] : 0.0];
  }
  if (steps.isEmpty) {
    return const DayPlan(
      verdict: DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: 0,
      runs: [],
    );
  }
  final setAt = timersSetUtc;
  // The appliances as given; the plan below counts a timer in long steps as
  // one in half hours, because it only looks at the starts the timer gives.
  final given = {for (final a in appliances) a.id: a};
  if (setAt != null) {
    appliances = [
      for (final a in appliances)
        _longSteps(a) ? a.copyWith(timerStep: Appliance.halfHourSteps) : a
    ];
  }
  // A start the timer of [a] cannot give when it is set at [setAt].
  bool notOnTimer(Appliance a, DateTime at) =>
      setAt != null &&
      !a.needsSomeoneHome &&
      ((_lastSettable(given[a.id] ?? a, setAt)?.isBefore(at) ?? false) ||
          !_onTimerStep(given[a.id] ?? a, at, setAt));
  final stepLen = steps.first.duration;
  final surplus =
      surplusSeries(acKw, someoneHome: someoneHome, heatingKw: heatingKw);
  final maxSurplus = surplus.fold(0.0, max);
  var basis = verdictBasis(
      capacityKw: capacityKw, someoneHome: someoneHome, heatingKw: heatingKw);
  // u1plan (C13): judged on production, the caps relative to the rated
  // output (55% / 30%) ignored the heat pump, so a 2.2 kW heat pump on a
  // 4 kW roof at 2.6 kW gave a window and runs with no surplus at all.
  // The room is what the sun leaves after the base load AND the heat
  // pump: the yardstick without it, plus its load.
  if (heatingKw > 0 && basis.onProduction) {
    final plain =
        verdictBasis(capacityKw: capacityKw, someoneHome: someoneHome);
    basis = (
      onProduction: true,
      sunnyKw: max(basis.sunnyKw, plain.sunnyKw + heatingKw),
      mixedKw: max(basis.mixedKw, plain.mixedKw + heatingKw),
    );
  }
  final series = basis.onProduction ? acKw : surplus;
  final maxSeries = series.fold(0.0, max);
  // What the sun leaves after the base load with the heat pump: whether
  // there is anything to plan.
  final room = _verdict(series, stepLen, basis.sunnyKw, basis.mixedKw);
  // r5-a (review 5, §2.8): the day's label follows the weather, judged
  // without the heat pump; a clear winter day stays "zonnig" even when
  // the heat pump leaves no room for a run.
  final heating = heatingKw;
  // Core batch (P008-0): the label judges the sky against what this
  // system can give today on a clear sky ([labelCapacityKw], e.g. a set
  // on a railing in June), when that is below its rated output. The
  // window and the runs keep [capacityKw] ([room]). Only for a system
  // small enough that the yardstick is relative to its output (55 % of
  // it below the fixed threshold): a bigger roof keeps its label, so a
  // grey December stays grey there. Never below half the rated output:
  // a north façade in January, whose clear sky gives next to nothing,
  // stays "weinig zon".
  final small = capacityKw != null &&
      0.55 * capacityKw < _kwSunny + baseLoadKw(someoneHome: someoneHome);
  final labelCap = small &&
          labelCapacityKw != null &&
          labelCapacityKw > 0 &&
          labelCapacityKw < capacityKw
      ? max(labelCapacityKw, 0.5 * capacityKw)
      : capacityKw;
  DayVerdict verdict;
  if (heating > 0 || labelCap != capacityKw) {
    final house = houseLoadKw(someoneHome: someoneHome);
    final wBasis =
        verdictBasis(capacityKw: labelCap, someoneHome: someoneHome);
    final wSeries = wBasis.onProduction
        ? acKw
        : [for (final p in acKw) max(0.0, p - house)];
    verdict = _verdict(wSeries, stepLen, wBasis.sunnyKw, wBasis.mixedKw);
  } else {
    verdict = room;
  }
  // Cycle 3, group D (angle 33): the label is about the sky. On a large
  // roof the fixed 1.9 kW of [verdictBasis] is a small share of what it
  // can give (7 % of 30 kWp), so a day under thick cloud was "zonnig",
  // with a sunny sky picture. "Zonnig" now also needs an hour at
  // [kSunnyShareOfRated] of the rated output; otherwise "wisselend". The
  // runs and the window stay as the room for them says ([room]). Below
  // about 7 kWp the fixed thresholds are stricter already: no change.
  if (verdict == DayVerdict.zonnig &&
      capacityKw != null &&
      capacityKw > 0 &&
      _verdict(acKw, stepLen, kSunnyShareOfRated * capacityKw,
              double.infinity) !=
          DayVerdict.zonnig) {
    verdict = DayVerdict.wisselend;
  }
  // One bright hour gives the panels enough for "zonnig"; whoever looks
  // outside sees a cloudy day ([kSunnySunShare]). The runs and the window
  // stay as they are.
  if (verdict == DayVerdict.zonnig &&
      sunShare != null &&
      sunShare < kSunnySunShare) {
    verdict = DayVerdict.wisselend;
  }

  if (room == DayVerdict.weinigZon ||
      maxSeries <= 0 ||
      (heatingKw > 0 && maxSurplus <= 0)) {
    // Group L (round 3, L5): on the grid, the best moments that still get
    // a real part of their run from the sun ([greyRunsOf]).
    final grey = afterSun && maxSurplus > 0
        ? greyRunsOf(
            steps: steps,
            acKw: acKw,
            appliances: appliances,
            someoneHome: someoneHome,
            heatingKw: heatingKw,
            shareCaps: shareCaps,
            quiet: quiet,
            keep: keep?.starts ?? const {},
            notOnTimer: setAt == null ? null : notOnTimer,
            clouds: clouds)
        : null;
    return DayPlan(
      verdict: verdict,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: maxSurplus,
      runs: const [],
      heatingKw: heating,
      houseDeltaKw: houseDeltaKw,
      greyRuns: [
        for (final r in grey?.runs ?? const <PlannedRun>[])
          setAt == null
              ? r
              : PlannedRun(
                  appliance: given[r.appliance.id] ?? r.appliance,
                  startUtc: r.startUtc,
                  setByUtc: setAt,
                  quiet: quiet)
      ],
      greyShares: grey?.shares ?? const {},
    );
  }

  // Production-based, this is the plan's surplus rule shifted by the base
  // load. For small systems the floor is their own "mixed" level instead, so
  // a hazy day does not shrink the window to the single peak hour.
  final floor = min(
      baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw),
      basis.mixedKw);
  bool inPiece(int i) =>
      within == null ||
      (!steps[i].startUtc.isBefore(within.fromUtc) &&
          !steps[i].startUtc.add(stepLen).isAfter(within.toUtc));
  // One piece of the day is measured by its own best hour: the noon peak
  // of a cut is no use to it.
  var top = maxSeries;
  if (within != null) {
    top = 0;
    for (var i = 0; i < series.length; i++) {
      if (inPiece(i)) top = max(top, series[i]);
    }
    if (top <= floor || top <= 0) top = maxSeries;
  }
  final threshold = basis.onProduction
      ? min(
          top,
          min(basis.sunnyKw, floor + 0.6 * max(0.0, top - floor)),
        )
      : min(basis.sunnyKw, 0.6 * top);
  // Longest stretch above the threshold; between equally long stretches
  // the one with the most energy wins, not simply the earliest.
  //
  // Cycle 3, group G (coordinator, persona 54: a night-shift worker who
  // sleeps by day): with quiet hours ("Niet plannen als je slaapt") the
  // window is the best stretch outside them ([outside]). When the sun
  // only shines in those hours, the window stays where the sun is (the
  // day's picture is the weather) and no run is placed in it: every
  // run below must keep out of the quiet hours, and the appliances get
  // the line "geen zonnig moment over" (and the price, when it counts).
  (int, int) longest({required bool outside}) {
    var bestStart = -1, bestLen = 0, curStart = -1, curLen = 0;
    var bestSum = 0.0, curSum = 0.0;
    for (var i = 0; i <= series.length; i++) {
      final inWindow = i < series.length &&
          series[i] >= threshold &&
          inPiece(i) &&
          (!outside ||
              quiet == null ||
              !quiet.touches(
                  steps[i].startUtc, steps[i].startUtc.add(stepLen)));
      if (inWindow) {
        if (curLen == 0) curStart = i;
        curLen++;
        curSum += series[i];
        if (curLen > bestLen || (curLen == bestLen && curSum > bestSum)) {
          bestLen = curLen;
          bestStart = curStart;
          bestSum = curSum;
        }
      } else {
        curLen = 0;
        curSum = 0;
      }
    }
    return (bestStart, bestLen);
  }

  var (bestStart, bestLen) = longest(outside: true);
  if (bestStart < 0 && quiet != null && within == null) {
    (bestStart, bestLen) = longest(outside: false);
  }

  if (bestStart < 0) {
    return DayPlan(
      verdict: heating > 0 ? verdict : DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: maxSurplus,
      runs: const [],
      heatingKw: heating,
      houseDeltaKw: houseDeltaKw,
    );
  }
  final rawStart = steps[bestStart].startUtc;
  final rawEnd = steps[bestStart + bestLen - 1].startUtc.add(stepLen);
  var windowStart = roundToHalfHour(rawStart, up: true);
  var windowEnd = roundToHalfHour(rawEnd, up: false);
  if (!windowEnd.isAfter(windowStart)) windowEnd = rawEnd;
  // Ronde 6, groep AC (V13): the window advised before stays while the
  // new forecast still calls it sunny and the new window is not clearly
  // better ([keepsWindow]).
  if (keep case PlanAnchor(
        windowStartUtc: final ws?,
        windowEndUtc: final we?
      )
      when (ws != windowStart || we != windowEnd) &&
          keepsWindow(steps, series, threshold,
              oldStart: ws,
              oldEnd: we,
              newStart: windowStart,
              newEnd: windowEnd,
              quiet: quiet)) {
    windowStart = ws;
    windowEnd = we;
  }

  // Group G: a run (its whole program, plus a relative timer's step)
  // that touches the quiet hours is not planned on the sun.
  // Nor one that asks for a person while people sleep ([_nobodyAwake]):
  // in June the sun is there at 05:30, a hand start is not.
  bool inQuiet(Appliance a, DateTime at) =>
      runTouchesQuiet(quiet, a, at) || _nobodyAwake(a, at);
  // From the homecoming on, a timer is set (or the machine switched on) as
  // on any day.
  bool noStart(Appliance a, DateTime at) =>
      inQuiet(a, at) ||
      (notOnTimer(a, at) &&
          (anchorEndUtc == null || at.isBefore(anchorEndUtc)));

  // Nobody home in the daytime: a washing machine or dishwasher without a
  // timer has nobody to switch it on, so it waits for someone at home, as
  // the dryer does (the price plan does the same, core/price_advice.dart).
  // update 4 (#14): an own appliance too: "may run while nobody is home"
  // is about safety, not about who switches it on; without a timer
  // nobody can (as in the price plan).
  // A timer that does not reach the sun from the moment it can be set
  // ([setAt]) is no help either.
  bool outOfReach(Appliance a) =>
      setAt != null &&
      (_lastSettable(given[a.id] ?? a, setAt)?.isBefore(windowStart) ??
          false);
  bool needsHome(Appliance a) =>
      a.needsSomeoneHome ||
      (!someoneHome && a.timerKind == TimerKind.none) ||
      outOfReach(a);

  // Schedule: biggest peak first, staggered by 1 hour, dryer only if home
  // (with a zonwekker: from the moment the user is home).
  bool canRun(Appliance a) =>
      !needsHome(a) || someoneHome || anchorEndUtc != null;
  // A washing machine nobody can start gives nothing to dry: the dryer
  // then waits with it.
  final noLaundry =
      appliances.any((a) => a.id == Appliance.washer.id && !canRun(a));
  final all = readyByFirst(planPriority([
    for (final a in appliances)
      if (canRun(a) && !(noLaundry && a.id == Appliance.dryer.id)) a,
  ]));
  // The long loads come last, on what the others leave ([_placeLong]).
  final long = [
    for (final a in all)
      if (isLongLoad(a)) a
  ];
  final toRun = [
    for (final a in all)
      if (!isLongLoad(a)) a
  ];

  // The share of a heating phase from [start] that the forecast surplus
  // covers (per 5 minutes). The step of each moment in O(1) (r4-m2,
  // review 4, #40: this was a scan over all steps).
  final stepIndex = StepIndex(steps);
  double heatShare(Appliance a, DateTime start) {
    final minutes = a.peakDuration.inMinutes;
    if (minutes <= 0 || a.peakKw <= 0) return 1;
    var got = 0.0, n = 0;
    for (var m = 0; m < minutes; m += 5) {
      final i = stepIndex.indexOf(start.add(Duration(minutes: m)));
      final kw = i < 0 ? 0.0 : surplus[i];
      got += min(kw, a.peakKw) / a.peakKw;
      n++;
    }
    return got / n;
  }

  // The sun left for appliances after the base load, and the local day
  // (for "an ordinary moment", 07:00–22:00).
  final sunPower = SunPower(steps, acKw,
      baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw));
  final mid = placeTime(steps[steps.length ~/ 2].startUtc);
  final gain = SunGain(
      sunPower, DateTime(mid.year, mid.month, mid.day), appliances,
      caps: shareCaps);

  var runs = <PlannedRun>[];
  var skipped = <String, SkipReason>{};
  final beforeSun = <String>{};
  final afterShares = <String, double>{};
  PlannedRun? anchoredRun;
  // Why [a] cannot start at [at] in the sun after [placed], or null when it
  // can. One set of checks for the plan with and without a zonwekker
  // (u1plan, C11: the zonwekker had only some of them).
  SkipReason? whyNot(Appliance a, DateTime at, List<PlannedRun> placed) {
    // A run starting when the window closes gets no sun at all.
    if (!_startsInSun(a, at, windowEnd, heatShare: heatShare)) {
      return SkipReason.noRoom;
    }
    if (!_heatsInSun(a, at, windowEnd)) return SkipReason.heatsAfterSun;
    if (noStart(a, at)) return SkipReason.noRoom;
    if (_pastReadyBy(a, at)) return SkipReason.noRoom;
    // R3-C (review 6, §1.43, E-34): a run that heats again late (the
    // dishwasher: over 60% of its kWh in the second half) and ends
    // after the window: the same demand as for a run after the window
    // ([kAfterSunMinShare] of it on the sun, in its measured shape,
    // also when a relative timer starts it a step later). Before, the
    // start in the window was enough, and the rinse and drying heat
    // ran after the sun.
    if (_heatsLate(a) && at.add(a.programDuration).isAfter(windowEnd)) {
      var share = sunShareAfter(a, at, sunPower, placed, refit: true);
      final slack = _timerSlack(a);
      if (slack > Duration.zero) {
        share = min(share,
            sunShareAfter(a, at.add(slack), sunPower, placed, refit: true));
      }
      if (share < kAfterSunMinShare) return SkipReason.heatsAfterSun;
    }
    return null;
  }

  // [at], or the first half hour after it that the timer of [a] can give
  // when it goes in long steps ([_onTimerStep]).
  DateTime nextOnTimer(Appliance a, DateTime at) {
    final g = given[a.id] ?? a;
    if (setAt == null || !_longSteps(g) || _onTimerStep(g, at, setAt)) {
      return at;
    }
    var t = at;
    while (!_onTimerStep(g, t, setAt) && t.isBefore(windowEnd)) {
      t = t.add(const Duration(minutes: 30));
    }
    return t;
  }

  // A-12 (kExportLimitPlan): with a feed-in limit, the sun above it is
  // lost unless the house uses it: the start that uses more of it wins
  // too ([rescuedAboveLimitKwh]).
  final limit = exportLimitPlanEnabled &&
          exportLimitKw != null &&
          exportLimitKw > 0
      ? exportLimitKw
      : null;
  // Runs that overlap share the same sun here too, as in [savedKwhOf]:
  // each run gets only what the earlier runs leave.
  double covered(List<PlannedRun> list) =>
      list.fold(
          0.0,
          (sum, r) =>
              sum +
              sunShareAfter(r.appliance, r.startUtc, sunPower,
                      earlierRuns(list, r.appliance.id, r.startUtc),
                      refit: true) *
                  planRunKwh(r.appliance)) +
      (limit == null
          ? 0.0
          : rescuedAboveLimitKwh(steps, surplus, list, limit));

  if (anchorEndUtc == null) {
    // The runs one after the other, the first from [first].
    // A washing machine that must be done before the sun is of use
    // ([Appliance.readyBy]) and has no moment in it: the laundry is done by
    // then, so the dryer need not wait for a run of the plan, only for
    // that end time. Set below, when the plan has room for neither.
    DateTime? washedBy;
    (List<PlannedRun>, Map<String, SkipReason>) place(DateTime first,
        [List<Appliance>? order, List<PlannedRun> pre = const []]) {
      final placed = <PlannedRun>[...pre];
      final skips = <String, SkipReason>{};
      var startAt = first;
      for (final r in pre) {
        // Started before the window, it may still be heating in it.
        final next = _nextStart(r);
        if (next.isAfter(startAt)) startAt = next;
      }
      for (final a in order ?? toRun) {
        final by = washedBy;
        if (by == null && _waitsForWasher(a, toRun, placed)) {
          skips[a.id] = SkipReason.noRoom;
          continue;
        }
        var at = _afterWasher(a, startAt, placed);
        if (by != null && a.id == Appliance.dryer.id && by.isAfter(at)) {
          at = by;
        }
        at = _fromAwake(a, at);
        at = nextOnTimer(a, at);
        final why = whyNot(a, at, placed);
        if (why != null) {
          skips[a.id] = why;
          continue;
        }
        final run = PlannedRun(appliance: a, startUtc: at);
        placed.add(run);
        final next = _nextStart(run);
        if (next.isAfter(startAt)) startAt = next;
      }
      return (placed, skips);
    }

    // Group L: what a run of [a] gets from the sun at an ordinary moment
    // (07:00-22:00, the mean per quarter hour), in the same measured
    // shape as [covered]: the yardstick for a run the plan leaves out.
    final ordinaryCache = <String, double>{};
    double ordinaryKwh(Appliance a) => ordinaryCache.putIfAbsent(a.id, () {
          final d = gain.day;
          var sum = 0.0, n = 0;
          for (var q = kOrdinaryFromHour * 4; q < kOrdinaryUntilHour * 4; q++) {
            sum += sunShareAt(
                a,
                placeDateUtc(d.year, d.month, d.day, q ~/ 4, (q % 4) * 15),
                sunPower,
                refit: true);
            n++;
          }
          return sum / n * planRunKwh(a);
        });

    // From the window's start, as before; a later half hour only when it
    // keeps every run and the sun covers the runs clearly better
    // ([kBetterStartKwh]).
    var best = place(windowStart);
    final ids = {for (final r in best.$1) r.appliance.id};
    var bestCovered = covered(best.$1);
    for (var t = windowStart.add(const Duration(minutes: 30));
        !debugStartAtWindow && t.isBefore(windowEnd);
        t = t.add(const Duration(minutes: 30))) {
      final c = place(t);
      if (c.$1.length < ids.length ||
          !c.$1.every((r) => ids.contains(r.appliance.id))) {
        continue;
      }
      final got = covered(c.$1);
      if (got > bestCovered + kBetterStartKwh) {
        best = c;
        bestCovered = got;
      }
    }
    // Group L (yield, round 3): a short window (a winter day, sun only
    // in the morning) had room for one machine in the plan's fixed order
    // (biggest first), while the other order fitted both: the
    // dishwasher, which heats again at its end, first and the washing
    // machine after it. When the fixed order leaves a machine out, the
    // other orders are tried too (at most three machines: six orders).
    // One only wins when it keeps every run of the plan above, plans
    // more, and the sun covers more than the extra machines would get at
    // an ordinary moment anyway ([ordinaryKwh]). Measured on a
    // made-up year in Utrecht (washer and dishwasher daily,
    // test/extra_v3l_opbrengst_test.dart): about 4% more own sun.
    if (!debugStartAtWindow &&
        !debugPlanOrderOnly &&
        toRun.length > 1 &&
        toRun.length <= 3 &&
        best.$1.length < toRun.length) {
      double score(List<PlannedRun> list) {
        final inIt = {for (final r in list) r.appliance.id};
        return covered(list) +
            toRun.where((a) => !inIt.contains(a.id)).fold(
                0.0, (s, a) => s + ordinaryKwh(a));
      }

      var bestScore = score(best.$1);
      for (final order in _orders(toRun).skip(1)) {
        for (var t = windowStart;
            t.isBefore(windowEnd);
            t = t.add(const Duration(minutes: 30))) {
          final c = place(t, order);
          final cIds = {for (final r in c.$1) r.appliance.id};
          if (cIds.length == ids.length || !cIds.containsAll(ids)) continue;
          final sc = score(c.$1);
          if (sc > bestScore + kBetterStartKwh) {
            best = c;
            bestScore = sc;
          }
        }
      }
    }
    // Group L (round 3, L6, product decision of 22 December 2026): on a
    // short day the washing machine (the biggest peak, but 0.65 kWh) took
    // the window and the dryer (2 kWh) had no room. Washing before the
    // window, so the laundry is done when the sun comes, and drying in it
    // keeps every run and gives more own sun. Only when the plan above
    // leaves the dryer out; the wash starts at most two hours before the
    // latest start that is done by the window, never before 07:00 (an
    // ordinary moment, [kOrdinaryFromHour]), never in the quiet hours or
    // after its own end time; the rest are placed in the window as above.
    final washer =
        toRun.where((a) => a.id == Appliance.washer.id).firstOrNull;
    // The dishwasher too: started up to two hours before the window it
    // heats again in the sun, and the dryer gets the window.
    final dishwasher =
        toRun.where((a) => a.id == Appliance.dishwasher.id).firstOrNull;
    final hasDryer = toRun.any((a) => a.id == Appliance.dryer.id);
    if (!debugStartAtWindow &&
        !debugPlanOrderOnly &&
        !debugNoWashBeforeSun &&
        !earlyWashBlocked &&
        (washer != null || dishwasher != null) &&
        hasDryer &&
        toRun.length <= 4 &&
        !best.$1.any((r) => r.appliance.id == Appliance.dryer.id)) {
      double score(List<PlannedRun> list) {
        final inIt = {for (final r in list) r.appliance.id};
        return covered(list) +
            toRun.where((a) => !inIt.contains(a.id)).fold(
                0.0, (s, a) => s + ordinaryKwh(a));
      }

      final plain = best;
      var bestScore = score(best.$1);
      var bestIds = {for (final r in best.$1) r.appliance.id};
      final w0 = placeFields(windowStart);
      // The coordinator's guard (22 December 2026): never before the user
      // can know about it: the day's message ([earlyWashNotBefore], the
      // morning message's time plus a quarter), and never before 07:00.
      var earliest =
          placeDateUtc(w0.year, w0.month, w0.day, kOrdinaryFromHour);
      if (earlyWashNotBefore case final nb?) {
        final told = roundToHalfHour(
            placeDateUtc(w0.year, w0.month, w0.day).add(nb),
            up: true);
        if (told.isAfter(earliest)) earliest = told;
      }
      // With hourly prices: the early run's grid part may cost no more
      // than at its spot in the plan above, and never in a dear hour.
      bool priceOk(Appliance a, DateTime w) {
        final hours = earlyWashPrices;
        if (hours == null) return true;
        final plainRun =
            plain.$1.where((r) => r.appliance.id == a.id).firstOrNull;
        if (plainRun == null) return false;
        WashPriceHour? hourAt(DateTime t) => hours
            .where((h) => !t.isBefore(h.startUtc) && t.isBefore(h.endUtc))
            .firstOrNull;
        for (var t = w;
            t.isBefore(w.add(a.programDuration));
            t = t.add(const Duration(minutes: 15))) {
          final h = hourAt(t);
          if (h == null || h.expensive) return false;
        }
        double? gridCost(DateTime start) {
          final kwh = planRunKwh(a);
          var sum = 0.0;
          for (final piece in runPieces(a.id, start, a.programDuration)) {
            final h = hourAt(piece.fromUtc);
            if (h == null) return null;
            final hours = piece.toUtc.difference(piece.fromUtc).inSeconds /
                3600;
            final kw = hours <= 0 ? 0.0 : piece.share * kwh / hours;
            final mid = piece.fromUtc.add(
                Duration(seconds: (hours * 1800).round()));
            final fromSun = kw <= 0 ? 0.0 : min(kw, sunPower.at(mid)) / kw;
            sum += piece.share * kwh * (1 - fromSun) * h.cost;
          }
          return sum;
        }

        final early = gridCost(w), normal = gridCost(plainRun.startUtc);
        return early != null && normal != null && early <= normal + 1e-9;
      }

      bool earlyOk(Appliance a, DateTime at) =>
          !at.isBefore(earliest) &&
          !noStart(a, at) &&
          !_pastReadyBy(a, at) &&
          priceOk(a, at);
      const half = Duration(minutes: 30);
      final pres = <List<PlannedRun>>[];
      final washes = <PlannedRun>[];
      if (washer != null) {
        var latest = roundToHalfHour(
            windowStart.subtract(washer.programDuration), up: false);
        while (washerDoneAt(PlannedRun(appliance: washer, startUtc: latest))
            .isAfter(windowStart)) {
          latest = latest.subtract(half);
        }
        // With an own end time before the sun the wash may be done longer
        // before it, as long as wet laundry may wait.
        final back = washer.readyBy == null
            ? const Duration(hours: 2)
            : kMaxWetLaundryWait;
        // From just before the window: a wash that is only done in it still
        // leaves the dryer the sunniest hours of a long morning.
        for (var w = windowStart.subtract(half);
            !w.isBefore(earliest) && !w.isBefore(latest.subtract(back));
            w = w.subtract(half)) {
          if (earlyOk(washer, w)) {
            washes.add(PlannedRun(appliance: washer, startUtc: w));
          }
        }
        pres.addAll([for (final w in washes) [w]]);
      }
      if (dishwasher != null) {
        for (var d = windowStart.subtract(half);
            !d.isBefore(earliest) &&
                !d.isBefore(windowStart.subtract(const Duration(hours: 2)));
            d = d.subtract(half)) {
          if (!earlyOk(dishwasher, d)) continue;
          final dish = PlannedRun(appliance: dishwasher, startUtc: d);
          if (washer == null) {
            pres.add([dish]);
            continue;
          }
          for (final w in washes) {
            // Never two machines heating together.
            if (d.isBefore(_nextStart(w)) &&
                w.startUtc.isBefore(_nextStart(dish))) {
              continue;
            }
            pres.add([w, dish]);
          }
        }
      }
      for (final pre in pres) {
        // The dishwasher stays in the window when washing early is enough.
        if (washer != null &&
            pre.length > 1 &&
            bestIds.length == toRun.length) {
          continue;
        }
        final early = {for (final r in pre) r.appliance.id};
        final rest = [
          for (final a in toRun)
            if (!early.contains(a.id)) a
        ];
        for (final order in _orders(rest)) {
          for (var t = windowStart;
              t.isBefore(windowEnd);
              t = t.add(half)) {
            final c = place(t, order, pre);
            final cIds = {for (final r in c.$1) r.appliance.id};
            if (cIds.length <= ids.length ||
                !cIds.containsAll(ids) ||
                !cIds.contains(Appliance.dryer.id) ||
                _wetTooLong(c.$1)) {
              continue;
            }
            final sc = score(c.$1);
            if (sc > bestScore + kBetterStartKwh &&
                (cIds.length > bestIds.length ||
                    cIds.containsAll(bestIds))) {
              best = c;
              bestScore = sc;
              bestIds = cIds;
            }
          }
        }
      }
      // The plan above may still place the dryer after the window
      // ([_afterTheWindow]): the early wash only wins when it beats that
      // too, both with what comes after the window.
      if (!identical(best, plain) && afterSun) {
        List<PlannedRun> finished(
            (List<PlannedRun>, Map<String, SkipReason>) c) {
          final r = [...c.$1];
          _afterTheWindow(
              toRun: toRun,
              runs: r,
              skipped: Map.of(c.$2),
              shares: <String, double>{},
              sun: sunPower,
              gain: gain,
              windowStart: windowStart,
              inQuiet: noStart);
          return r;
        }

        final p0 = finished(plain), p1 = finished(best);
        final ids0 = {for (final r in p0) r.appliance.id};
        if (!{for (final r in p1) r.appliance.id}.containsAll(ids0) ||
            score(p1) <=
                score(p0) +
                    (p0.length == toRun.length
                        ? kTooLittleSunKwh
                        : kBetterStartKwh)) {
          best = plain;
        }
      }
    }
    if (!debugStartAtWindow && !debugPlanOrderOnly) {
      best = (_spread(best.$1,
          windowStart: windowStart,
          windowEnd: windowEnd,
          whyNot: whyNot,
          covered: covered), best.$2);
    }
    if (hasDryer && !debugStartAtWindow && !debugPlanOrderOnly) {
      final inIt = {for (final r in best.$1) r.appliance.id};
      final by = washer == null ? null : _readyByOn(washer, windowStart);
      if (by != null &&
          by.isBefore(windowEnd) &&
          !inIt.contains(Appliance.washer.id) &&
          !inIt.contains(Appliance.dryer.id)) {
        washedBy = roundToHalfHour(by, up: true);
        final rest = [
          for (final a in toRun)
            if (a.id != Appliance.washer.id) a
        ];
        (List<PlannedRun>, Map<String, SkipReason>)? found;
        var foundKwh = 0.0;
        for (final order in _orders(rest.take(4).toList())) {
          for (var t = windowStart;
              t.isBefore(windowEnd);
              t = t.add(const Duration(minutes: 30))) {
            final c = place(t, [...order, ...rest.skip(4)]);
            final cIds = {for (final r in c.$1) r.appliance.id};
            if (!cIds.contains(Appliance.dryer.id) || !cIds.containsAll(inIt)) {
              continue;
            }
            final got = covered(c.$1);
            if (found == null || got > foundKwh + kBetterStartKwh) {
              found = c;
              foundKwh = got;
            }
          }
        }
        if (found != null) {
          found.$2[Appliance.washer.id] = SkipReason.noRoom;
          best = found;
        }
      }
    }
    runs = best.$1;
    skipped = best.$2;
    for (final r in runs) {
      if (r.startUtc.isBefore(windowStart)) beforeSun.add(r.appliance.id);
    }
    if (afterSun) {
      _afterTheWindow(
          toRun: toRun,
          runs: runs,
          skipped: skipped,
          shares: afterShares,
          sun: sunPower,
          gain: gain,
          windowStart: windowStart,
          inQuiet: noStart);
    }
    // Ronde 6, groep AC (V13): the starts advised before stay when they
    // plan the same appliances, every run still passes the plan's checks
    // (in the window [whyNot], after it the rules of [_afterTheWindow]),
    // and the sun covers them nearly as well as the new starts
    // ([stickyMarginKwh]).
    if (keep != null && keep.starts.isNotEmpty && !debugStartAtWindow) {
      final kept = _keptRuns(
          keep: keep,
          toRun: toRun,
          fresh: runs,
          freshBefore: beforeSun,
          windowStart: windowStart,
          whyNot: whyNot,
          washedBy: washedBy,
          inQuiet: noStart,
          sun: sunPower,
          gain: gain);
      if (kept != null) {
        final now = covered(runs);
        if (covered(kept.runs) >= now - stickyMarginKwh(now)) {
          runs = kept.runs;
          afterShares
            ..clear()
            ..addAll(kept.shares);
          beforeSun
            ..clear()
            ..addAll({
              for (final r in runs)
                if (r.startUtc.isBefore(windowStart)) r.appliance.id
            });
        }
      }
    }
    runs.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  } else {
    // Zonwekker: the laundry should be fresh when the user comes home, so
    // the washing machine goes last and the whole sequence shifts to end
    // right before the anchor (clamped to the window). Appliances that need
    // someone at home (the dryer, fire safety) never run before the anchor.
    // Nor does the dryer when there is a wash that day: its laundry comes
    // out of the washing machine, which is done at the homecoming.
    final washes = toRun.any((a) => a.id == Appliance.washer.id);
    bool waits(Appliance a) =>
        needsHome(a) || (washes && a.id == Appliance.dryer.id);
    final away = [
      for (final a in toRun)
        if (!waits(a) && a.id != Appliance.washer.id) a,
      for (final a in toRun)
        if (!waits(a) && a.id == Appliance.washer.id) a,
    ];
    // The time from the first start to the last one, with the real gaps
    // between runs ([_nextStart]); an own appliance with a steady load
    // needs its whole program before the next one starts, not one hour.
    Duration lead(List<Appliance> list) => list.length < 2
        ? Duration.zero
        : list.sublist(0, list.length - 1).fold(Duration.zero, (sum, a) {
            final t = DateTime.utc(2000);
            return sum + _nextStart(PlannedRun(appliance: a, startUtc: t))
                .difference(t);
          });
    final homeBy = anchorEndUtc;
    final effectiveEnd = homeBy.isBefore(windowEnd) ? homeBy : windowEnd;
    // When the runs do not all fit, the laundry wins: the runs before it
    // go first (real gaps since the review of 25 October 2026). Coming home
    // before the sun is gone: everything must be done by then. Otherwise
    // every run must start in the sun, as in the plan without a zonwekker
    // (a strict rule there dropped the dishwasher on short winter days).
    bool fits() => anchorEndUtc.isBefore(windowEnd) &&
            anchorEndUtc.isAfter(windowStart)
        ? !windowStart
            .add(lead(away))
            .add(away.last.programDuration)
            .isAfter(anchorEndUtc)
        : _startsInSun(away.last, windowStart.add(lead(away)), windowEnd) &&
            // The last run (the laundry) also ends at most half an hour
            // after the sun, also when runs before it have whole-hour
            // timers.
            !windowStart
                .add(lead(away))
                .add(away.last.programDuration)
                .isAfter(windowEnd.add(const Duration(minutes: 30)));
    // u1plan (C11): what does not fit goes from the lowest priority up
    // (own appliances first, then the smaller built-ins; the laundry
    // stays), not from the front: a dishwasher no longer makes way for an
    // own appliance. What goes is tried again from the homecoming below.
    final dropped = <Appliance>{};
    while (away.length > 1 && !fits()) {
      final washerLast = away.last.id == Appliance.washer.id;
      dropped.add(away.removeAt(away.length - (washerLast ? 2 : 1)));
    }
    var startAt = windowStart;
    if (away.isNotEmpty && effectiveEnd.isAfter(windowStart)) {
      final shifted = effectiveEnd
          .subtract(away.last.programDuration)
          .subtract(lead(away));
      if (shifted.isAfter(windowStart)) {
        startAt = roundToHalfHour(shifted, up: false);
        if (startAt.isBefore(windowStart)) startAt = windowStart;
      }
    }
    // Never later than the timers reach when they are set before leaving.
    if (setAt != null) {
      for (final (i, a) in away.indexed) {
        final last = _lastSettable(given[a.id] ?? a, setAt);
        if (last == null) continue;
        final first = roundToHalfHour(
            last.subtract(lead(away.sublist(0, i + 1))),
            up: false);
        if (first.isBefore(startAt)) startAt = first;
      }
      if (startAt.isBefore(windowStart)) startAt = windowStart;
    }
    for (final (i, a) in away.indexed) {
      // A timer in long steps: the step before this start, or after it.
      final from = runs.isEmpty ? windowStart : startAt;
      var step = startAt;
      while (step.isAfter(from) && notOnTimer(a, step)) {
        step = step.subtract(const Duration(minutes: 30));
      }
      if (notOnTimer(a, step)) {
        step = nextOnTimer(a, startAt);
        // Done only after someone is home: started by then instead.
        if (homeBy.isBefore(windowEnd) &&
            step.add(a.programDuration).isAfter(homeBy)) {
          dropped.add(a);
          continue;
        }
      }
      startAt = step;
      final why = whyNot(a, startAt, runs);
      if (why == SkipReason.noRoom &&
          !_startsInSun(a, startAt, windowEnd, heatShare: heatShare)) {
        // No sun left from here on: this one and the rest wait for the
        // homecoming.
        dropped.addAll(away.sublist(i));
        break;
      }
      if (why != null) {
        skipped[a.id] = why;
        dropped.add(a);
        continue;
      }
      final run = PlannedRun(appliance: a, startUtc: startAt);
      runs.add(run);
      anchoredRun = run;
      startAt = _nextStart(run);
    }
    // Ending just before the homecoming keeps the laundry fresh, but puts
    // the runs in the last and weakest hours of the sun. Each run moves to a
    // stronger hour when that clearly pays ([kSpreadMinKwh]); the laundry
    // then waits at most [kLaundryBeforeHome], or an hour longer than it
    // did where the sun is gone long before anyone is home.
    if (runs.isNotEmpty && !debugStartAtWindow) {
      final washerEnd = runs
          .where((r) => r.appliance.id == Appliance.washer.id)
          .firstOrNull
          ?.endUtc;
      final lastEnd = runs
          .map((r) => r.endUtc)
          .fold(homeBy, (a, b) => b.isAfter(a) ? b : a);
      var soonest = homeBy.subtract(kLaundryBeforeHome);
      if (washerEnd != null) {
        final hour = washerEnd.subtract(const Duration(hours: 1));
        if (hour.isBefore(soonest)) soonest = hour;
      }
      SkipReason? whyNotAway(
          Appliance a, DateTime at, List<PlannedRun> placed) {
        final end = at.add(a.programDuration);
        return end.isAfter(lastEnd) ||
                (a.id == Appliance.washer.id && end.isBefore(soonest))
            ? SkipReason.noRoom
            : whyNot(a, at, placed);
      }

      runs = _spread(runs,
          windowStart: windowStart,
          windowEnd: windowEnd,
          whyNot: whyNotAway,
          covered: covered);
      // The starts advised before stay, as without a homecoming.
      if (keep != null && keep.starts.isNotEmpty) {
        final kept = _keptRuns(
            keep: keep,
            toRun: [for (final r in runs) r.appliance],
            fresh: runs,
            freshBefore: const {},
            windowStart: windowStart,
            whyNot: whyNotAway,
            inQuiet: noStart,
            sun: sunPower,
            gain: gain);
        final now = covered(runs);
        if (kept != null &&
            kept.shares.isEmpty &&
            covered(kept.runs) >= now - stickyMarginKwh(now)) {
          runs = kept.runs;
        }
      }
      anchoredRun = runs.last;
      startAt = _nextStart(runs.last);
    }
    var homeAt = roundToHalfHour(anchorEndUtc, up: true);
    // Never before or together with the runs above (keep the 1 h stagger:
    // the washing machine comes before the dryer).
    if (homeAt.isBefore(startAt)) homeAt = startAt;
    // From the homecoming: what needs someone at home, and (u1plan, C11)
    // what did not fit before it, in the plan's order, with the same
    // checks as the plan without a zonwekker.
    for (final a in toRun.where((a) => waits(a) || dropped.contains(a))) {
      if (_waitsForWasher(a, toRun, runs)) {
        skipped[a.id] = SkipReason.noRoom;
        continue;
      }
      final at = _afterWasher(a, homeAt, runs);
      final why = whyNot(a, at, runs);
      if (why != null) {
        skipped[a.id] = why;
        continue;
      }
      skipped.remove(a.id);
      final run = PlannedRun(appliance: a, startUtc: at);
      runs.add(run);
      final next = _nextStart(run);
      if (next.isAfter(homeAt)) homeAt = next;
    }
    // u1plan (C11): and after the window, as without a zonwekker; never
    // before the homecoming for what needs someone at home.
    if (afterSun) {
      _afterTheWindow(
          toRun: toRun,
          runs: runs,
          skipped: skipped,
          shares: afterShares,
          sun: sunPower,
          gain: gain,
          windowStart: windowStart,
          inQuiet: noStart,
          homeFrom: roundToHalfHour(anchorEndUtc, up: true),
          needsHome: waits);
    }
    runs.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  }

  if (long.isNotEmpty) {
    _placeLong(long,
        runs: runs,
        skipped: skipped,
        shares: afterShares,
        sun: sunPower,
        gain: gain,
        windowStart: windowStart,
        windowEnd: windowEnd,
        inQuiet: inQuiet,
        keep: keep?.starts ?? const {},
        homeFrom: anchorEndUtc == null
            ? null
            : roundToHalfHour(anchorEndUtc, up: true),
        needsHome: needsHome);
    runs.sort((a, b) => a.startUtc.compareTo(b.startUtc));
  }

  // Too little sun for the appliances (a balcony set on a mixed day): the
  // window would gain nothing over an ordinary moment. One honest line
  // instead of a window that looks as if it helps.
  final windowGain = !honest || runs.isEmpty
      ? null
      : runs.fold(
          0.0,
          (a, r) =>
              a +
              gain.savedKwh(r.appliance.id, r.startUtc,
                  before: earlierRuns(runs, r.appliance.id, r.startUtc)));
  if (windowGain != null && windowGain < kTooLittleSunKwh) {
    return DayPlan(
      // The plan's word: nothing to wait for. The day itself is shown with
      // [DayPlan.sky]: "little sun" under a blue sky, day after day, is not
      // true for a small set.
      verdict: heating > 0 ? verdict : DayVerdict.weinigZon,
      windowStartUtc: null,
      windowEndUtc: null,
      maxSurplusKw: maxSurplus,
      runs: const [],
      tooLittleSun: true,
      skyVerdict: verdict,
      tooLittleKwh: windowGain,
      heatingKw: heating,
      houseDeltaKw: houseDeltaKw,
    );
  }

  runs = _withRoom([
    for (final r in runs)
      PlannedRun(
          appliance: given[r.appliance.id] ?? r.appliance,
          startUtc: r.startUtc,
          fromBattery: r.fromBattery,
          // Before the homecoming (or with none): set before leaving.
          setByUtc: r.appliance.needsSomeoneHome ||
                  r.appliance.timerKind == TimerKind.none ||
                  (anchorEndUtc != null && !r.startUtc.isBefore(anchorEndUtc))
              ? null
              : setAt,
          quiet: quiet)
  ], gain: gain, inQuiet: inQuiet);
  // Chosen on the plain forecast; what the app says of it counts clouds.
  final shown = gain.withClouds(clouds);
  final planned = {for (final r in runs) r.appliance.id};
  skipped.removeWhere((id, _) => planned.contains(id));
  final orderedSkips = <String, SkipReason>{
    for (final a in appliances)
      if (!planned.contains(a.id))
        a.id: skipped[a.id] ??
            (all.contains(a) ? SkipReason.noRoom : SkipReason.notHome),
  };
  // What the sunny window has no place for still has a better and a worse
  // hour: the best one beside the runs above, for who runs it today anyway.
  final rest = [
    for (final a in appliances)
      if (orderedSkips[a.id] == SkipReason.noRoom ||
          orderedSkips[a.id] == SkipReason.heatsAfterSun)
        a
  ];
  final grey = afterSun && rest.isNotEmpty
      ? greyRunsOf(
          steps: steps,
          acKw: acKw,
          appliances: rest,
          placed: runs,
          someoneHome: someoneHome,
          heatingKw: heatingKw,
          shareCaps: shareCaps,
          quiet: quiet,
          clouds: clouds)
      : null;

  return DayPlan(
    verdict: verdict,
    // Panels that never face the sun squarely (a fence or a steep
    // east-west roof, a roof away from the sun) stay below the yardstick
    // of "zonnig" on every day of the year. With hardly a cloud the day
    // is sunny all the same; the window and the runs are as they were.
    skyVerdict: verdict == DayVerdict.wisselend &&
            sunShare != null &&
            sunShare >= kCloudlessSunShare &&
            capacityKw != null &&
            labelCapacityKw != null &&
            labelCapacityKw >= kSunnyShareOfRated * capacityKw
        ? DayVerdict.zonnig
        : null,
    windowStartUtc: windowStart,
    windowEndUtc: windowEnd,
    maxSurplusKw: maxSurplus,
    runs: runs,
    anchoredRun: anchoredRun,
    skipped: orderedSkips,
    gain: shown,
    afterSun: _shownShares(afterShares, runs, shown, clouds),
    heatingKw: heating,
      houseDeltaKw: houseDeltaKw,
    quiet: quiet,
    beforeSun: beforeSun,
    greyRuns: grey?.runs ?? const [],
    greyShares: grey?.shares ?? const {},
  );
}

/// [shares] of [runs] as the app says them ([shown], [SunPower.clouds]).
Map<String, double> _shownShares(Map<String, double> shares,
        List<PlannedRun> runs, SunGain shown, bool clouds) =>
    !clouds
        ? shares
        : {
            for (final r in runs)
              if (shares.containsKey(r.appliance.id))
                r.appliance.id: countedSunShare(shown, r.appliance, r.startUtc,
                    earlierRuns(runs, r.appliance.id, r.startUtc)),
          };

/// [runs] (in time order) with the room around each start
/// ([PlannedRun.room]): starts that get as much of the own sun, to the
/// least the app can show ([kTooLittleSunKwh]), after the runs before it.
List<PlannedRun> _withRoom(List<PlannedRun> runs,
    {required SunGain gain,
    required bool Function(Appliance a, DateTime at) inQuiet}) {
  return [
    for (final (i, r) in runs.indexed)
      PlannedRun(
          appliance: r.appliance,
          startUtc: r.startUtc,
          fromBattery: r.fromBattery,
          setByUtc: r.setByUtc,
          quiet: r.quiet,
          stepWorth: !_longSteps(r.appliance)
              ? null
              : () {
                  Appliance fine(Appliance a) =>
                      a.copyWith(timerStep: Appliance.halfHourSteps);
                  final before = [
                    for (final b in runs.take(i))
                      PlannedRun(
                          appliance: fine(b.appliance), startUtc: b.startUtc)
                  ];
                  final a = fine(r.appliance);
                  final from = r.startUtc.subtract(r.appliance.timerStep);
                  return StepWorth(from, [
                    for (var t = from;
                        !t.isAfter(r.startUtc.add(r.appliance.timerStep));
                        t = t.add(const Duration(minutes: 15)))
                      inQuiet(a, t) ||
                              _pastReadyBy(a, t) ||
                              before.any((b) => t.isBefore(_nextStart(b)))
                          ? -1
                          : gain.savedKwh(a.id, t, before: before)
                  ]);
                }(),
          room: () {
            final before = runs.sublist(0, i);
            double saved(DateTime t) =>
                gain.savedKwh(r.appliance.id, t, before: before);
            final least = saved(r.startUtc) - kTooLittleSunKwh;
            final washer = before
                .where((b) => b.appliance.id == Appliance.washer.id)
                .firstOrNull;
            return roomAround(r.appliance, r.startUtc,
                asGood: (t) => saved(t) >= least,
                earlierOk: (t) =>
                    !inQuiet(r.appliance, t) &&
                    before.every((b) => !t.isBefore(_nextStart(b))),
                notBeforeUtc:
                    r.appliance.id == Appliance.dryer.id && washer != null
                        ? washerDoneAt(washer)
                        : null);
          }()),
  ];
}

/// Ronde 6, groep AC (V13): the runs of [keep] (the starts advised
/// before), when they plan the same appliances as [fresh] (the new plan)
/// at other starts and every one still passes the plan's checks: a wash
/// before the sun only while [fresh] washes before the sun too
/// ([freshBefore]); a run in the window [whyNot]; a run after it the
/// rules of [_afterTheWindow] (at least [kAfterSunMinShare] on the sun,
/// also a timer step later, and [kTooLittleSunKwh] saved), with its share
/// in `shares`. Null otherwise.
({List<PlannedRun> runs, Map<String, double> shares})? _keptRuns({
  required PlanAnchor keep,
  required List<Appliance> toRun,
  required List<PlannedRun> fresh,
  required Set<String> freshBefore,
  required DateTime windowStart,
  required SkipReason? Function(
          Appliance a, DateTime at, List<PlannedRun> placed)
      whyNot,
  DateTime? washedBy,
  required bool Function(Appliance a, DateTime at) inQuiet,
  required SunPower sun,
  required SunGain gain,
}) {
  final old = [
    for (final a in toRun)
      if (keep.starts[a.id] case final at?)
        PlannedRun(appliance: a, startUtc: at)
  ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  final ids = {for (final r in fresh) r.appliance.id};
  if (old.length != ids.length ||
      !old.every((r) => ids.contains(r.appliance.id))) {
    return null;
  }
  bool sameAs(PlannedRun r) => fresh.any((f) =>
      f.appliance.id == r.appliance.id &&
      f.startUtc.isAtSameMomentAs(r.startUtc));
  if (old.every(sameAs)) return null;
  final placed = <PlannedRun>[];
  final shares = <String, double>{};
  // The plan's spacing still holds (settings may have changed since): no
  // run heats with the one before it ([_nextStart]; a wash before the
  // sun excepted, as the planner places it), and the dryer comes after
  // the washing machine ([_waitsForWasher], [_afterWasher]).
  DateTime? notBefore;
  for (final r in old) {
    final a = r.appliance, at = r.startUtc;
    if (washedBy == null
        ? _waitsForWasher(a, toRun, placed) ||
            _afterWasher(a, at, placed) != at
        : a.id == Appliance.dryer.id && at.isBefore(washedBy)) {
      return null;
    }
    if (!at.isBefore(windowStart) &&
        notBefore != null &&
        at.isBefore(notBefore)) {
      return null;
    }
    if (!at.isBefore(windowStart)) {
      final next = _nextStart(r);
      if (notBefore == null || next.isAfter(notBefore)) notBefore = next;
    }
    if (at.isBefore(windowStart)) {
      if (!freshBefore.contains(a.id) ||
          inQuiet(a, at) ||
          _pastReadyBy(a, at)) {
        return null;
      }
    } else if (whyNot(a, at, placed) != null) {
      // After the window: as [_afterTheWindow] places it.
      if (inQuiet(a, at) || _pastReadyBy(a, at)) return null;
      final kwh = planRunKwh(a);
      if (!(kwh > 0)) return null;
      final before = [
        for (final p in placed)
          if (p.startUtc.isBefore(at)) p
      ];
      var share = sunShareAfter(a, at, sun, before, refit: true);
      final slack = _timerSlack(a);
      if (slack > Duration.zero) {
        share = min(
            share, sunShareAfter(a, at.add(slack), sun, before, refit: true));
      }
      if (share < kAfterSunMinShare) return null;
      if (gain.savedKwh(a.id, at, before: before) < kTooLittleSunKwh) {
        return null;
      }
      final counted = countedSunShare(gain, a, at, before);
      if (counted < kAfterSunMinShare) return null;
      shares[a.id] = counted;
    }
    placed.add(r);
  }
  return (runs: placed, shares: shares);
}

/// The least share of a run the forecast sun must cover to plan it after
/// the window: 60%. Measured with the simulation of 6 November 2026
/// (Utrecht, 4.3 kWp, June and October 2026, internal notes
/// simulatie-2026-11.md): at 60% the plan placed 11 runs after the window
/// in June and 9 in October (on average 93% and 81% of them on the sun,
/// against 56% and 43% at an ordinary moment). At 70% or 80% October kept
/// only 6 of them (1.5 kWh less own sun that month); at 40–50% June got 3
/// more, but with less sun each (85% on average) and only 0.6 kWh more
/// own sun that month. So 60% is the highest level that keeps every useful run, and a run
/// it names is still mostly on the sun.
const kAfterSunMinShare = 0.6;

/// Plans the appliances of [toRun] that [skipped] has no room for in the
/// window ([SkipReason.noRoom], [SkipReason.heatsAfterSun]) after it,
/// when the forecast sun still covers at least [kAfterSunMinShare] of the
/// run in its measured shape, after the runs already planned have taken
/// their part ([sunShareAfter]), also when a relative timer starts it one
/// step later; and when it saves at least [kTooLittleSunKwh] over an
/// ordinary moment. Never two runs heating together: it starts after the
/// heating of every run before it ([_nextStart]); the dryer after the
/// washing machine ([_afterWasher]). The start with the most sun wins, the
/// earliest of near-equal ones ([kBetterStartKwh]). Fills [shares] with the
/// share the forecast sun covers.
void _afterTheWindow({
  required List<Appliance> toRun,
  required List<PlannedRun> runs,
  required Map<String, SkipReason> skipped,
  required Map<String, double> shares,
  required SunPower sun,
  required SunGain gain,
  required DateTime windowStart,
  bool Function(Appliance a, DateTime at)? inQuiet,
  DateTime? homeFrom,
  bool Function(Appliance a)? needsHome,
}) {
  // The day's last moment worth a look: the end of the forecast steps.
  final last = sun.steps.isEmpty
      ? windowStart
      : sun.steps.last.startUtc.add(sun.steps.last.duration);
  for (final a in toRun) {
    final why = skipped[a.id];
    if (why != SkipReason.noRoom && why != SkipReason.heatsAfterSun) continue;
    if (_waitsForWasher(a, toRun, runs)) continue;
    var from = windowStart;
    for (final r in runs) {
      final next = _nextStart(r);
      if (next.isAfter(from)) from = next;
    }
    from = _afterWasher(a, from, runs);
    // A zonwekker: what needs someone at home not before the homecoming.
    if (homeFrom != null &&
        (needsHome?.call(a) ?? false) &&
        from.isBefore(homeFrom)) {
      from = homeFrom;
    }
    final kwh = planRunKwh(a);
    if (!(kwh > 0)) continue;
    final slack = _timerSlack(a);
    DateTime? bestAt;
    var bestShare = 0.0;
    for (var t = from;
        t.isBefore(last);
        t = t.add(const Duration(minutes: 30))) {
      if (inQuiet?.call(a, t) ?? false) continue;
      if (_pastReadyBy(a, t)) continue;
      final before = [
        for (final r in runs)
          if (r.startUtc.isBefore(t)) r
      ];
      var share = sunShareAfter(a, t, sun, before, refit: true);
      // A relative timer may start it a step later: that start counts too.
      if (slack > Duration.zero) {
        share = min(
            share, sunShareAfter(a, t.add(slack), sun, before, refit: true));
      }
      if (share > bestShare + kBetterStartKwh / kwh) {
        bestShare = share;
        bestAt = t;
      }
    }
    if (bestAt == null || bestShare < kAfterSunMinShare) continue;
    final saved = gain.savedKwh(a.id, bestAt,
        before: [
          for (final r in runs)
            if (r.startUtc.isBefore(bestAt)) r
        ]);
    if (saved < kTooLittleSunKwh) continue;
    // a25fix1 (texts-1): the share every channel says ("Dekt ± 70% met
    // zon") is the one the saving and "Waarom?" count
    // ([countedSunShare]), not the measured shape's that chose the start:
    // the two differed by up to 57 points.
    final counted = countedSunShare(gain, a, bestAt, [
      for (final r in runs)
        if (r.startUtc.isBefore(bestAt)) r
    ]);
    // fixer 33 (r85, r86): the share it shows meets the same 60% too, so
    // "Dekt ± 20% met zon" never stands next to "vanaf 60% plant de app
    // hem toch" ([Strings.regelNaVenster]).
    if (counted < kAfterSunMinShare) continue;
    runs.add(PlannedRun(appliance: a, startUtc: bestAt));
    skipped.remove(a.id);
    shares[a.id] = counted;
  }
}

/// a25fix1 (texts-1): the share of a run of [a] from [at] that counts as
/// own sun ([SunGain]): the planner's load model, after the runs [before]
/// it took their part, at most what the panels can give ([SunGain.caps]).
/// One source for "Dekt ± X% met zon" ([DayPlan.afterSun]), "Waarom?"
/// (core/why.dart sunRunFacts) and the saving ([SunGain.savedKwh]).
double countedSunShare(
        SunGain g, Appliance a, DateTime at, Iterable<PlannedRun> before) =>
    min(sunShareAfter(a, at, g.sun, before), g.caps[a.id] ?? 1.0);

/// Tests only: plan in the fixed order only (biggest first), as before
/// group L (round 3) tried the other orders on a short window.
@visibleForTesting
bool debugPlanOrderOnly = false;

/// Group L (round 3, L5): the least share of a run the sun must cover
/// (in its measured shape, as the planner chooses the start) before a
/// grey day names its moment: 30%. OWN CHOICE, not from a source: below it "Dekt ± 20% met
/// zon" is a moment no better than many others.
const kGreyMinShare = 0.3;

/// The same for an appliance the advice of before named already
/// ([PlanAnchor.starts]): a bit lower, so a share around the limit does
/// not come and go with every new forecast.
const kGreyKeepShare = 0.25;

/// Tests only: no moments on a grey day (L5, group L).
@visibleForTesting
bool debugNoGreyRuns = false;

/// Group L (round 3, L5, product decision of 22 December 2026): on a day
/// without a sunny window ("weinig zon") the best start per appliance,
/// for a run that must happen today anyway. In the plan's order
/// ([planPriority], own end times first), each at the half hour from
/// 07:00 on ([kOrdinaryFromHour], up to [kOrdinaryUntilHour]) where the
/// forecast sun covers most of it in its measured shape, after the runs
/// before it took their part, also when a relative timer starts it a step
/// later. The same rules as the plan: no two runs heating together
/// ([nextStartAfter]), the dryer after the washing machine, the quiet
/// hours, an own end time, and without anyone at home only what has a
/// timer. A run is only named when it saves at least [kTooLittleSunKwh]
/// over an ordinary moment and the sun covers at least [kGreyMinShare] of
/// it in its measured shape ([kGreyKeepShare] when named before); [greyShares] keeps the counted share
/// ([countedSunShare]) every channel shows. Null when none is. [placed]:
/// the day's planned runs, for what its window has no place for: they take
/// their sun and their hour first, and are not in the result.
({List<PlannedRun> runs, Map<String, double> shares})? greyRunsOf({
  required List<WeatherStep> steps,
  required List<double> acKw,
  required List<Appliance> appliances,
  required bool someoneHome,
  double heatingKw = 0,
  Map<String, double> shareCaps = const {},
  QuietHours? quiet,
  Map<String, DateTime> keep = const {},
  List<PlannedRun> placed = const [],
  bool Function(Appliance a, DateTime at)? notOnTimer,
  bool clouds = false,
}) {
  if (debugNoGreyRuns || steps.isEmpty || appliances.isEmpty) return null;
  final sun = SunPower(
      steps, acKw, baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw));
  final mid = placeTime(steps[steps.length ~/ 2].startUtc);
  final day = DateTime(mid.year, mid.month, mid.day);
  final gain = SunGain(sun, day, appliances, caps: shareCaps);
  final toRun = readyByFirst(planPriority([
    for (final a in appliances)
      if (someoneHome ||
          (!a.needsSomeoneHome && a.timerKind != TimerKind.none))
        a,
  ]));
  final from = placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
  final until =
      placeDateUtc(day.year, day.month, day.day, kOrdinaryUntilHour);
  // The moments one after the other; with [laundryBy] the wash is done by
  // then. `kwh`: what they get from the sun more than an ordinary moment.
  ({List<PlannedRun> runs, Map<String, double> shares, double kwh}) moments(
      [DateTime? laundryBy]) {
    final runs = [...placed];
    final shares = <String, double>{};
    var total = 0.0;
    for (final a in toRun) {
      if (_waitsForWasher(a, toRun, runs)) continue;
      final kwh = planRunKwh(a);
      if (!(kwh > 0)) continue;
      final slack = _timerSlack(a);
      // The share of [a] from [t] the sun covers, or null when [t] is no
      // start for it.
      double? shareAt(DateTime t) {
        if (t.isBefore(from) || !t.isBefore(until)) return null;
        if (runTouchesQuiet(quiet, a, t) ||
            (notOnTimer?.call(a, t) ?? false) ||
            _nobodyAwake(a, t) ||
            _pastReadyBy(a, t)) {
          return null;
        }
        if (_afterWasher(a, t, runs) != t) return null;
        if (laundryBy != null &&
            a.id == Appliance.washer.id &&
            washerDoneAt(PlannedRun(appliance: a, startUtc: t))
                .isAfter(laundryBy)) {
          return null;
        }
        final end = _nextStart(PlannedRun(appliance: a, startUtc: t));
        if (runs.any((r) => t.isBefore(_nextStart(r)) && r.startUtc.isBefore(end))) {
          return null;
        }
        final before = [
          for (final r in runs)
            if (r.startUtc.isBefore(t)) r
        ];
        var share = sunShareAfter(a, t, sun, before, refit: true);
        if (slack > Duration.zero) {
          share = min(
              share, sunShareAfter(a, t.add(slack), sun, before, refit: true));
        }
        return share;
      }

      DateTime? bestAt;
      var bestShare = 0.0;
      for (var t = from; t.isBefore(until); t = t.add(const Duration(minutes: 30))) {
        final share = shareAt(t);
        if (share != null && share > bestShare + kBetterStartKwh / kwh) {
          bestShare = share;
          bestAt = t;
        }
      }
      if (bestAt == null) continue;
      // Ronde 6, groep AC (V13): the moment named before stays while the
      // sun covers it nearly as well ([stickyMarginKwh]).
      if (keep[a.id] case final k? when k != bestAt) {
        final share = shareAt(k);
        if (share != null &&
            share * kwh >= bestShare * kwh - stickyMarginKwh(bestShare * kwh)) {
          bestShare = share;
          bestAt = k;
        }
      }
      final before = [
        for (final r in runs)
          if (r.startUtc.isBefore(bestAt)) r
      ];
      final saved = gain.savedKwh(a.id, bestAt, before: before);
      if (saved < kTooLittleSunKwh) continue;
      if (bestShare <
          (keep.containsKey(a.id) ? kGreyKeepShare : kGreyMinShare)) {
        continue;
      }
      final counted = countedSunShare(gain, a, bestAt, before);
      runs.add(PlannedRun(appliance: a, startUtc: bestAt));
      shares[a.id] = counted;
      total += saved;
    }
    return (
      runs: runs.sublist(placed.length),
      shares: shares,
      kwh: total
    );
  }

  var best = moments();
  // The wash took the best hour and left none for the dryer, which uses
  // about three times as much: washing earlier, so that it can dry in that
  // hour, wins when it gives clearly more.
  bool dries(List<PlannedRun> l) =>
      l.any((r) => r.appliance.id == Appliance.dryer.id);
  if (best.runs.any((r) => r.appliance.id == Appliance.washer.id) &&
      toRun.any((a) => a.id == Appliance.dryer.id) &&
      !dries(best.runs)) {
    final wash = best.runs
        .firstWhere((r) => r.appliance.id == Appliance.washer.id)
        .startUtc;
    // As the advice of before, unless the plain moments are clearly better.
    var most = best.kwh +
        (keep.containsKey(Appliance.dryer.id) ? -1 : 1) * kTooLittleSunKwh;
    for (var k = 0; k <= 6; k++) {
      final c = moments(wash.add(Duration(minutes: 30 * k)));
      if (dries(c.runs) &&
          c.runs.length > best.runs.length &&
          c.kwh > most) {
        best = c;
        most = c.kwh;
      }
    }
  }
  final runs = best.runs;
  if (runs.isEmpty) return null;
  runs.sort((x, y) => x.startUtc.compareTo(y.startUtc));
  return (
    runs: runs,
    shares: _shownShares(best.shares, runs, gain.withClouds(clouds), clouds)
  );
}

/// How long wet laundry may wait between the end of the washing machine
/// and the start of the dryer. Product decision of 27 November 2026, on
/// the developer's advice: wet laundry in a closed drum starts to smell
/// within hours.
const kMaxWetLaundryWait = Duration(hours: 3);

/// How long before the homecoming the laundry may be done when a stronger
/// hour of sun clearly pays. An own choice, within [kMaxWetLaundryWait].
const kLaundryBeforeHome = Duration(hours: 2);

/// How long before the timers are usually set ([PlannedRun.setByUtc]) the
/// app already gives the furthest setting a timer has.
const kSetEarly = Duration(hours: 2);

/// How much more own sun the day's runs must get before one of them leaves
/// its place right after the run before it ([_spread]): the least the app
/// can show ([kTooLittleSunKwh]), so nobody walks to a machine at another
/// time for a difference the app calls nothing.
const kSpreadMinKwh = kTooLittleSunKwh;

/// The runs of a plan one after the other ([runs]), each moved to the half
/// hour in the window where the sun covers the runs best, or changed places
/// with the next one, as long as one move at a time gains at least [kSpreadMinKwh]: past a cloudy hour, or
/// to a stronger afternoon. Every run is kept and passes the same checks
/// at its new start ([whyNot]); no two heat together ([_nextStart]) and
/// the dryer stays after the washing machine. A run before the window
/// keeps its place, and an own appliance never passes a machine that the
/// plan put before it.
List<PlannedRun> _spread(
  List<PlannedRun> runs, {
  required DateTime windowStart,
  required DateTime windowEnd,
  required SkipReason? Function(
          Appliance a, DateTime at, List<PlannedRun> placed)
      whyNot,
  required double Function(List<PlannedRun> runs) covered,
}) {
  if (runs.isEmpty) return runs;
  bool fits(List<PlannedRun> l) {
    for (final (i, r) in l.indexed) {
      if (i > 0 && r.startUtc.isBefore(_nextStart(l[i - 1]))) return false;
      final placed = l.sublist(0, i);
      if (_waitsForWasher(r.appliance, [for (final x in l) x.appliance],
              placed) ||
          _afterWasher(r.appliance, r.startUtc, placed) != r.startUtc) {
        return false;
      }
      if (!r.startUtc.isBefore(windowStart) &&
          whyNot(r.appliance, r.startUtc, placed) != null) {
        return false;
      }
    }
    return !_wetTooLong(l);
  }

  // The own appliances with a built-in machine later than them.
  int passed(List<PlannedRun> l) => [
        for (final (i, r) in l.indexed)
          if (_isOwn(r.appliance) == 1)
            l.skip(i + 1).where((x) => _isOwn(x.appliance) == 0).length
      ].fold(0, (a, n) => a + n);

  var now = [...runs]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  final ownFirst = passed(now);
  var got = covered(now);
  for (var pass = 0; pass < runs.length; pass++) {
    List<PlannedRun>? better;
    var most = got + kSpreadMinKwh;
    void tryIt(List<PlannedRun> l) {
      if (passed(l) > ownFirst || !fits(l)) return;
      final kwh = covered(l);
      if (kwh > most) {
        most = kwh;
        better = l;
      }
    }

    for (final r in now) {
      if (r.startUtc.isBefore(windowStart)) continue;
      for (var t = windowStart;
          t.isBefore(windowEnd);
          t = t.add(const Duration(minutes: 30))) {
        if (t.isAtSameMomentAs(r.startUtc)) continue;
        final l = [
          for (final x in now)
            identical(x, r) ? PlannedRun(appliance: r.appliance, startUtc: t) : x
        ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
        tryIt(l);
      }
    }
    // Or two runs in a row the other way round.
    for (var i = 0; i + 1 < now.length; i++) {
      final a = now[i], b = now[i + 1];
      if (a.startUtc.isBefore(windowStart)) continue;
      final first = PlannedRun(appliance: b.appliance, startUtc: a.startUtc);
      var next = _nextStart(first);
      if (next.isBefore(b.startUtc)) next = b.startUtc;
      if (!next.isBefore(windowEnd)) continue;
      tryIt([
        ...now.take(i),
        first,
        PlannedRun(appliance: a.appliance, startUtc: next),
        ...now.skip(i + 2),
      ]);
    }
    if (better == null) break;
    now = better!;
    got = most;
  }
  return now;
}

/// Whether the dryer of [runs] starts more than [kMaxWetLaundryWait] after
/// their washing machine is done.
bool _wetTooLong(List<PlannedRun> runs) {
  final wash =
      runs.where((r) => r.appliance.id == Appliance.washer.id).firstOrNull;
  final dry =
      runs.where((r) => r.appliance.id == Appliance.dryer.id).firstOrNull;
  return wash != null &&
      dry != null &&
      dry.startUtc.isAfter(washerDoneAt(wash).add(kMaxWetLaundryWait));
}

/// Tests only: no wash before the window for the dryer (L6, group L).
@visibleForTesting
bool debugNoWashBeforeSun = false;

/// Every order of [l], [l] itself first.
List<List<Appliance>> _orders(List<Appliance> l) {
  if (l.length <= 1) return [l];
  return [
    for (var i = 0; i < l.length; i++)
      for (final rest in _orders([...l.sublist(0, i), ...l.sublist(i + 1)]))
        [l[i], ...rest]
  ];
}

/// Tests only: plan as before 6 November 2026, the first run at the
/// window's start (to compare the old and the new start).
@visibleForTesting
bool debugStartAtWindow = false;

/// How much more of the runs' kWh (in their measured shape) the sun must
/// cover before the first run moves away from the window's start: 0.01
/// kWh, so a plan never moves for a rounding difference.
const kBetterStartKwh = 0.01;

/// Ronde 6, groep AC (V13): the starts advised before ([PlanAnchor]) stay
/// unless the new best starts let the sun cover at least this much more
/// of the runs' kWh: [kTooLittleSunKwh], the least the app can show
/// ("0,1 kWh" rounds from 0.05), or [kStickyShare] of what the new
/// starts get, whichever is more. A smaller difference is within the
/// noise of a forecast update.
double stickyMarginKwh(double coveredKwh) =>
    max(kStickyMinKwh, kStickyShare * coveredKwh);

/// See [stickyMarginKwh]: the absolute part, kWh.
const kStickyMinKwh = kTooLittleSunKwh;

/// See [stickyMarginKwh]: the relative part, 5% of the runs' own sun.
/// OWN CHOICE, measured with test/extra_v6ac_plakvenster_test.dart (a
/// made-up year in Utrecht, six forecast updates a day with ±10% noise,
/// 23 December 2026): with [kStickyWindowSlack] it brings the updates
/// that move a start by an hour or more from 306 of 1825 (17%) to 80
/// (4%), back-and-forth moves from 109 to 17, and the runs' own sun on
/// the true sky from 869 to 901 kWh (the first advice averages out the
/// noise of the later ones). 3% or 10% here changed next to nothing; the
/// window's slack decides most.
const kStickyShare = 0.05;

/// Ronde 6, groep AC (V13): the window advised before ([PlanAnchor]) stays
/// while every step in it still gives at least (1 − this share) of the
/// window's threshold and it holds at least (1 − this share) of the new
/// window's energy. 15%: a bit more than the ±10% a forecast update moves
/// the same sky by. OWN CHOICE, measured with
/// test/extra_v6ac_plakvenster_test.dart (1825 updates): 10% left 114
/// moves of an hour or more against 80 at 15%; 25% left 52, but 2.5% less
/// own sun than 15% (878 against 901 kWh): a window kept too long keeps
/// runs from a better hour.
const kStickyWindowSlack = 0.15;

/// Whether the window [oldStart]–[oldEnd] advised before may stay instead
/// of the new [newStart]–[newEnd] (see [kStickyWindowSlack]): it lies in
/// this day's [steps], every step it touches has [series] at least
/// (1 − slack) × [threshold] and keeps out of [quiet], and its energy is
/// at least (1 − slack) × the new window's.
bool keepsWindow(List<WeatherStep> steps, List<double> series,
    double threshold,
    {required DateTime oldStart,
    required DateTime oldEnd,
    required DateTime newStart,
    required DateTime newEnd,
    QuietHours? quiet}) {
  if (steps.isEmpty || !oldEnd.isAfter(oldStart)) return false;
  final dayEnd = steps.last.startUtc.add(steps.last.duration);
  if (oldStart.isBefore(steps.first.startUtc) || oldEnd.isAfter(dayEnd)) {
    return false;
  }
  double energy(DateTime from, DateTime to, {bool check = false}) {
    var kwh = 0.0;
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i].startUtc, e = s.add(steps[i].duration);
      final a = s.isAfter(from) ? s : from;
      final b = e.isBefore(to) ? e : to;
      if (!b.isAfter(a)) continue;
      if (check) {
        if (series[i] < (1 - kStickyWindowSlack) * threshold) return -1;
        if (quiet != null && quiet.touches(s, e)) return -1;
      }
      kwh += series[i] * b.difference(a).inMinutes / 60;
    }
    return kwh;
  }

  final old = energy(oldStart, oldEnd, check: true);
  if (old < 0) return false;
  return old >= (1 - kStickyWindowSlack) * energy(newStart, newEnd);
}

/// Below this many extra own-sun kWh for all the day's planned runs
/// together (compared with an ordinary moment, [SunGain]) the window does
/// not help: 0.05 kWh is what the app shows as "0,0 kWh" (one decimal).
/// It covers every day on which the panels give less than the house's
/// base load during the window (then the gain is 0). Product decision 3,
/// 6 November 2026.
const kTooLittleSunKwh = 0.05;

/// A-15 ([readyByEnabled]): a run of [a] from [at] would end (with its
/// timer's step) after its own end time ([Appliance.readyBy]) on the
/// town's clock of the day it starts.
bool _pastReadyBy(Appliance a, DateTime at) {
  final deadline = _readyByOn(a, at);
  if (deadline == null) return false;
  return at.add(a.programDuration + _timerSlack(a)).isAfter(deadline);
}

/// The moment on the town's day of [at] a run of [a] must be done by, or
/// null without an own end time.
DateTime? _readyByOn(Appliance a, DateTime at) {
  final by = a.readyBy;
  if (!readyByEnabled || by == null) return null;
  final w = placeFields(at);
  // 00:00 from the time picker means "before midnight": the end of the
  // day the run starts, not its start (tester gamma, 30 Nov 2026).
  return by.inMinutes <= 0
      ? placeDateUtc(w.year, w.month, w.day + 1)
      : placeDateUtc(w.year, w.month, w.day, by.inHours, by.inMinutes % 60);
}

/// [_pastReadyBy] for the home battery's moved runs (core/battery.dart).
bool pastReadyBy(Appliance a, DateTime at) => _pastReadyBy(a, at);

/// A-15 ([readyByEnabled]) for the plan on the price (core/price_advice.dart):
/// the moment a run of [a] must be done by (its timer's step counted),
/// for a plan that can start it from [fromUtc] on: the first time the
/// town's clock reads its own end time ([Appliance.readyBy]) once a run
/// started at [fromUtc] could be done. That plan runs into the night and
/// the next day, so the end time is the coming one: "klaar vóór 07:00"
/// seen in the evening is tomorrow morning; "klaar vóór 18:00" seen in
/// the morning is today, not tomorrow. 00:00 means before midnight, as
/// in the sun ([_pastReadyBy]). Null without an end time.
DateTime? readyByDeadline(Appliance a, DateTime fromUtc) {
  final by = a.readyBy;
  if (!readyByEnabled || by == null) return null;
  final done = fromUtc.add(a.programDuration + _timerSlack(a));
  final w = placeFields(done);
  final minutes = by.inMinutes % (24 * 60);
  DateTime on(int plus) => placeDateUtc(
      w.year, w.month, w.day + plus, minutes ~/ 60, minutes % 60);
  final today = on(0);
  return today.isBefore(done) ? on(1) : today;
}

/// A-15: [toRun] with the appliances that have their own end time first
/// (earliest end time first), so a later run in the chain does not push
/// them past it; the washing machine goes with a dryer that has one (the
/// dryer needs the washing). The rest keeps its order. [toRun] itself
/// without [readyByEnabled] or without any end time.
@visibleForTesting
List<Appliance> readyByFirst(List<Appliance> toRun) {
  if (!readyByEnabled || !toRun.any((a) => a.readyBy != null)) return toRun;
  final dryerBy = toRun
      .where((a) => a.id == Appliance.dryer.id)
      .firstOrNull
      ?.readyBy;
  Duration? by(Appliance a) => a.readyBy ??
      (a.id == Appliance.washer.id ? dryerBy : null);
  final first = [
    for (final a in toRun)
      if (by(a) != null) a
  ];
  // Stable: equal end times keep the plan's order; the washing machine
  // before the dryer.
  final order = {for (final (i, a) in toRun.indexed) a.id: i};
  first.sort((a, b) {
    if (a.id == Appliance.washer.id && b.id == Appliance.dryer.id) return -1;
    if (b.id == Appliance.washer.id && a.id == Appliance.dryer.id) return 1;
    // 00:00 means "before midnight" ([_pastReadyBy]): the latest end.
    int key(Duration d) => d.inMinutes <= 0 ? 24 * 60 : d.inMinutes;
    final c = key(by(a)!).compareTo(key(by(b)!));
    return c != 0 ? c : order[a.id]!.compareTo(order[b.id]!);
  });
  return [
    ...first,
    for (final a in toRun)
      if (by(a) == null) a
  ];
}

/// A-15: [plan] (made with the own end times) with
/// [DayPlan.readyByLossKwh]: per appliance with an end time, what [free]
/// (the same plan without them) saves more for it.
DayPlan _withReadyBy(DayPlan plan, DayPlan free, List<Appliance> appliances) {
  double saved(DayPlan p, String id) {
    for (final r in p.runs) {
      if (r.appliance.id == id) return p.savedKwhOf(id, r.startUtc);
    }
    return 0;
  }

  final loss = <String, double>{
    for (final a in appliances)
      if (a.readyBy != null)
        a.id: max(0.0, saved(free, a.id) - saved(plan, a.id)),
  };
  return DayPlan(
    verdict: plan.verdict,
    windowStartUtc: plan.windowStartUtc,
    windowEndUtc: plan.windowEndUtc,
    maxSurplusKw: plan.maxSurplusKw,
    runs: plan.runs,
    anchoredRun: plan.anchoredRun,
    skipped: plan.skipped,
    gain: plan.gain,
    tooLittleSun: plan.tooLittleSun,
    tooLittleKwh: plan.tooLittleKwh,
    skyVerdict: plan.skyVerdict,
    afterSun: plan.afterSun,
    heatingKw: plan.heatingKw,
    houseDeltaKw: plan.houseDeltaKw,
    battery: plan.battery,
    quiet: plan.quiet,
    readyByLossKwh: loss,
    beforeSun: plan.beforeSun,
    greyRuns: plan.greyRuns,
    greyShares: plan.greyShares,
  );
}

/// A-12 ([exportLimitPlanEnabled]): the kWh of sun above the feed-in limit
/// [limitKw] that the runs of [runs] use, so that it is not lost: per
/// step the least of what the runs draw and what the surplus is above the
/// limit. The runs draw as in core/flex_load.dart: their peak while they
/// heat, at most 0.15 kW after.
double rescuedAboveLimitKwh(List<WeatherStep> steps, List<double> surplus,
    List<PlannedRun> runs, double limitKw) {
  var kwh = 0.0;
  for (var i = 0; i < steps.length && i < surplus.length; i++) {
    final over = surplus[i] - limitKw;
    if (over <= 0) continue;
    final s = steps[i];
    final from = s.startUtc, to = s.startUtc.add(s.duration);
    double overlap(DateTime a, DateTime b) {
      final start = a.isAfter(from) ? a : from;
      final end = b.isBefore(to) ? b : to;
      return end.isAfter(start)
          ? end.difference(start).inSeconds / s.duration.inSeconds
          : 0;
    }

    var load = 0.0;
    for (final r in runs) {
      final heatEnd = r.startUtc.add(r.appliance.peakDuration);
      load += overlap(r.startUtc, heatEnd) * r.appliance.peakKw +
          overlap(heatEnd, r.endUtc) * min(0.15, r.appliance.peakKw);
    }
    kwh += min(load, over) * s.duration.inSeconds / 3600;
  }
  return kwh;
}

/// The order in which the planners try [appliances] (u2plan, D18: one
/// rule, shared with the off-grid check, core/off_grid.dart): the biggest
/// peak first, the user's own appliances after the washer, dishwasher and
/// dryer, and the dryer never before the washing machine.
List<Appliance> planPriority(Iterable<Appliance> appliances) {
  final toRun = [...appliances]..sort((a, b) {
      // The user's own appliances come after the washer, dishwasher and
      // dryer (a long steady load must not push those out of the sun).
      final own = _isOwn(a).compareTo(_isOwn(b));
      return own != 0 ? own : b.peakKw.compareTo(a.peakKw);
    });
  // Logic cycle 2, round 1: the dryer needs the washed laundry, so it never
  // goes before the washing machine ([_afterWasher] only looks at runs
  // already placed). A dryer whose own kWh make it heavier than the
  // washer (3.5 kWh in 90 minutes: 2.3 kW) came first and was planned
  // before the wash.
  //
  // u1plan (C12): the moved dryer goes after every built-in appliance (just
  // before the own ones), not right behind the washer: it waits for the
  // washing anyway, and in that gap the dishwasher waited for the dryer's
  // heat and lost the window (2.33 kW dryer, window 10-14).
  final dryerAt = toRun.indexWhere((a) => a.id == Appliance.dryer.id);
  final washerAt = toRun.indexWhere((a) => a.id == Appliance.washer.id);
  if (dryerAt >= 0 && washerAt > dryerAt) {
    final dryer = toRun.removeAt(dryerAt);
    final firstOwn = toRun.indexWhere((a) => _isOwn(a) != 0);
    toRun.insert(firstOwn < 0 ? toRun.length : firstOwn, dryer);
  }
  return toRun;
}

int _isOwn(Appliance a) => a.id.startsWith('eigen_') ? 1 : 0;

/// How much later than the shown start a relative timer ("ready in", "start
/// in") can really start the run, depending on when it is set: just under
/// one timer step (half an hour, or an hour).
Duration _timerSlack(Appliance a) =>
    a.relativeTimer ? a.timerStep : Duration.zero;

/// a25fix1 (plan-2): a run of [a] set to start at [at] touches the [quiet]
/// hours ("Niet plannen als je slaapt"): its whole program, plus a
/// relative timer's step (it may start that much later). One rule for
/// the planner ([buildDayPlan]) and for a run pushed later
/// ([staggeredRuns]).
bool runTouchesQuiet(QuietHours? quiet, Appliance a, DateTime at) =>
    quiet != null &&
    quiet.touchesRun(at, at.add(a.programDuration).add(_timerSlack(a)));

/// Whether a run of [a] from [at] asks for a person while people sleep: a
/// machine without a timer is switched on, and one that needs someone at
/// home starts, from [kAwakeFromHour] to [kAwakeUntilHour]; the last is
/// also done by then. The same hours as the plan on the price.
bool nobodyAwakeFor(Appliance a, DateTime at) => _nobodyAwake(a, at);

bool _nobodyAwake(Appliance a, DateTime at) {
  if (a.timerKind != TimerKind.none && !a.needsSomeoneHome) return false;
  final s = placeFields(at);
  final m = s.hour * 60 + s.minute;
  if (m < kAwakeFromHour * 60 || m > kAwakeUntilHour * 60) return true;
  if (!a.needsSomeoneHome) return false;
  final e = placeFields(at.add(a.programDuration));
  return !sameDate(e, s) || e.hour * 60 + e.minute > kAwakeUntilHour * 60;
}

/// [at], or the start of the awake hours when a run of [a] from [at] would
/// ask for a person before it ([_nobodyAwake]).
DateTime _fromAwake(Appliance a, DateTime at) {
  if (a.timerKind != TimerKind.none && !a.needsSomeoneHome) return at;
  final w = placeFields(at);
  final awake = placeDateUtc(w.year, w.month, w.day, kAwakeFromHour);
  return at.isBefore(awake) ? awake : at;
}

/// How much later than planned a run may end and still count: the half
/// hour every rounding gives, or a whole timer step when that is longer.
Duration _endMargin(Appliance a) {
  const half = Duration(minutes: 30);
  final slack = _timerSlack(a);
  return slack > half ? slack : half;
}

/// A run may start at [at] when that is inside the window. A timer in whole
/// hours can start it up to an hour later: that later start must still be
/// inside the window too, so rounding never moves a run out of the sun.
/// (A half hour was always accepted: starts and window ends are half hours.)
///
/// With [heatShare] (the share of a heating phase the forecast sun covers):
/// a later start is fine too when, wherever the timer really starts it, at
/// least 60% of its heating still gets sun. Short winter windows otherwise
/// had no room for a second machine with an hour timer.
bool _startsInSun(Appliance a, DateTime at, DateTime windowEnd,
    {double Function(Appliance a, DateTime start)? heatShare}) {
  if (!at.isBefore(windowEnd)) return false;
  final slack = _timerSlack(a);
  if (slack <= const Duration(minutes: 30) ||
      !at.add(slack).isAfter(windowEnd)) {
    return true;
  }
  if (heatShare == null) return false;
  for (var d = Duration.zero;
      d <= slack;
      d += const Duration(minutes: 15)) {
    if (heatShare(a, at.add(d)) < minHeatShareInSun) return false;
  }
  return true;
}

/// R3-C (review 6, §1.43): half or more of the run's kWh falls in the
/// second half of its measured shape ([kRunShapes]): it heats again late
/// (the dishwasher's rinse and drying). No shape (an own appliance): no.
bool _heatsLate(Appliance a) {
  final shape = kRunShapes[a.id];
  if (shape == null || shape.isEmpty) return false;
  final late = shape.sublist(shape.length ~/ 2).fold(0.0, (x, y) => x + y);
  final all = shape.fold(0.0, (x, y) => x + y);
  return all > 0 && late / all >= 0.5;
}

/// See [_startsInSun]: the share of the heating that must get sun when a
/// whole-hour timer may start a run after the window.
const minHeatShareInSun = 0.6;

/// An appliance that heats for an hour or more ([Appliance.heatsLong], the
/// dryer) must be done at most half an hour after the window, also when its
/// timer starts it a step later (a half-hour step is free, as everywhere).
/// Others only need to start in the sun.
bool _heatsInSun(Appliance a, DateTime at, DateTime windowEnd) {
  if (!a.heatsLong) return true;
  final slack = _timerSlack(a);
  final extra = slack > const Duration(minutes: 30)
      ? slack - const Duration(minutes: 30)
      : Duration.zero;
  return !at
      .add(a.programDuration)
      .add(extra)
      .isAfter(windowEnd.add(const Duration(minutes: 30)));
}

/// update 4 (#14): below this a run's load is small enough that the next
/// run need not wait for it (a few hundred watts beside a kettle-sized
/// heater).
const kSmallLoadKw = 0.5;

/// How long the next run waits for a run of [a]: its heating phase, or not
/// at all for a small load ([kSmallLoadKw]). One rule for the plan
/// ([_nextStart]) and the late advice ([staggeredRuns]).
Duration _heavyFor(Appliance a) => a.peakKw < kSmallLoadKw || isLongLoad(a)
    ? Duration.zero
    : a.peakDuration;

/// An own appliance that draws the same modest power for hours: a pool
/// pump, an air conditioner, a dehumidifier. It is no peak the others must
/// wait for, and it is often longer than the sunny window: it runs around
/// the sunniest hours, beside the other machines ([_placeLong]).
bool isLongLoad(Appliance a) =>
    _isOwn(a) == 1 &&
    a.peakDuration >= kLongLoadFrom &&
    a.peakKw <= kLongLoadMaxKw;

/// See [isLongLoad]; own choices.
const kLongLoadFrom = Duration(hours: 3);
const kLongLoadMaxKw = 1.5;

/// Plans the long loads ([isLongLoad]) of [loads] on the sun the other
/// [runs] leave, each at the half hour where the sun covers most of it: it
/// may begin before the sunny window and end after it. At least
/// [kAfterSunMinShare] on the sun, also when its timer starts it a step
/// later. [keep]: the starts advised before stay while they get nearly as
/// much. A run that does not lie in the window gets its share in [shares].
void _placeLong(
  List<Appliance> loads, {
  required List<PlannedRun> runs,
  required Map<String, SkipReason> skipped,
  required Map<String, double> shares,
  required SunPower sun,
  required SunGain gain,
  required DateTime windowStart,
  required DateTime windowEnd,
  required bool Function(Appliance a, DateTime at) inQuiet,
  Map<String, DateTime> keep = const {},
  DateTime? homeFrom,
  bool Function(Appliance a)? needsHome,
}) {
  final first = roundToHalfHour(sun.steps.first.startUtc, up: true);
  final last = sun.steps.last.startUtc.add(sun.steps.last.duration);
  for (final a in loads) {
    final kwh = planRunKwh(a);
    final slack = _timerSlack(a);
    double? shareAt(DateTime t) {
      if (t.isBefore(first) ||
          t.add(a.programDuration).isAfter(last) ||
          inQuiet(a, t) ||
          _pastReadyBy(a, t) ||
          (homeFrom != null &&
              (needsHome?.call(a) ?? false) &&
              t.isBefore(homeFrom))) {
        return null;
      }
      final now = sunShareAfter(a, t, sun, runs);
      return slack > Duration.zero
          ? min(now, sunShareAfter(a, t.add(slack), sun, runs))
          : now;
    }

    DateTime? at;
    var most = 0.0;
    for (var t = first;
        kwh > 0 && t.isBefore(windowEnd);
        t = t.add(const Duration(minutes: 30))) {
      final share = shareAt(t);
      if (share != null && share > most + kBetterStartKwh / kwh) {
        most = share;
        at = t;
      }
    }
    if (keep[a.id] case final k? when at != null && k != at) {
      final share = shareAt(k);
      if (share != null &&
          share * kwh >= most * kwh - stickyMarginKwh(most * kwh)) {
        at = k;
        most = share;
      }
    }
    final counted = at == null ? 0.0 : countedSunShare(gain, a, at, runs);
    if (at == null ||
        min(most, counted) < kAfterSunMinShare ||
        gain.savedKwh(a.id, at, before: runs) < kTooLittleSunKwh) {
      skipped[a.id] = SkipReason.noRoom;
      continue;
    }
    final run = PlannedRun(appliance: a, startUtc: at);
    if (at.isBefore(windowStart) || run.endUtc.isAfter(windowEnd)) {
      shares[a.id] = counted;
    }
    skipped.remove(a.id);
    runs.add(run);
  }
}

/// When the next run may start in the plan: after this run's heating phase,
/// counting the timer's step, and at least an hour later. The same
/// rule as [staggeredRuns], so the plan and the late advice agree.
DateTime _nextStart(PlannedRun run) {
  // update 4 (#14): a small steady load (an e-bike charger, a
  // dehumidifier) does not raise the peak: the next run waits the hour,
  // not its whole program.
  final heavy = _heavyFor(run.appliance);
  final gap = heavy == Duration.zero
      ? heavy
      : _ceilToHalfHour(heavy + _timerSlack(run.appliance));
  return run.startUtc.add(gap < const Duration(hours: 1)
      ? const Duration(hours: 1)
      : gap);
}

/// How much later than shown a relative timer ("ready in", "start in")
/// can really start (and end) a run: one timer step; none for a clock time
/// or no timer.
Duration timerSlackOf(Appliance a) => _timerSlack(a);

/// [_nextStart] for the plan on the price (R6-C, review 6, §1.10): there
/// too the next run starts after the heating of the one before it.
DateTime nextStartAfter(PlannedRun run) => _nextStart(run);

/// When the user can switch [a] on by hand on this [plan]'s day, when only
/// the long steps of its timer (over an hour) keep it out: a half hour
/// from [fromUtc] in the sunny window with the whole program done before the
/// window ends, clear of the heating of every planned run. Null when it is
/// planned, when its timer goes in steps of an hour or less, for the dryer
/// (it waits for the washing) and with an own end time.
///
/// With hours without power on a schedule a step of an hour or less counts
/// too: between two cuts it can be all that is missing. The moment may then
/// lie in any piece of the day where the sun covers at least
/// [kAfterSunMinShare] of the run; the best covered one, clear of the
/// starts in [also] too.
DateTime? handStartOf(DayPlan plan, Appliance a,
    {required DateTime fromUtc, List<PlannedRun> also = const []}) {
  final from = plan.windowStartUtc, to = plan.windowEndUtc;
  final cuts = plan.quiet?.allOutages;
  if (from == null ||
      to == null ||
      !plan.noRoomInSun.contains(a.id) ||
      !a.relativeTimer ||
      (a.timerStep <= const Duration(hours: 1) && cuts == null) ||
      a.needsSomeoneHome ||
      a.readyBy != null ||
      (cuts != null && a.id == Appliance.dryer.id)) {
    return null;
  }
  final byHand = a.copyWith(timerKind: TimerKind.none);
  Duration gap(Appliance x) =>
      _nextStart(PlannedRun(
              appliance: x.copyWith(timerKind: TimerKind.none),
              startUtc: from))
          .difference(from);
  bool clear(DateTime at) => plan.runs.followedBy(also).every((r) =>
      !at.isBefore(r.startUtc.add(gap(r.appliance))) ||
      !r.startUtc.isBefore(at.add(gap(byHand))));
  if (cuts != null) {
    final gain = plan.gain;
    if (gain == null || gain.sun.steps.isEmpty) return null;
    DateTime? best;
    var most = kAfterSunMinShare - 0.01;
    final first = gain.sun.steps.first.startUtc;
    final last = gain.sun.steps.last.startUtc.add(gain.sun.steps.last.duration);
    for (var at = roundToHalfHour(first.isAfter(fromUtc) ? first : fromUtc,
            up: true);
        !at.add(a.programDuration).isAfter(last);
        at = at.add(const Duration(minutes: 30))) {
      if (runTouchesQuiet(plan.quiet, byHand, at) ||
          _nobodyAwake(byHand, at) ||
          !clear(at)) {
        continue;
      }
      final share = sunShareAfter(byHand, at, gain.sun,
          [...plan.runs, ...also]..sort((x, y) => x.startUtc.compareTo(y.startUtc)),
          refit: true);
      if (share > most + 0.01) {
        most = share;
        best = at;
      }
    }
    return best;
  }
  for (var at = roundToHalfHour(from.isAfter(fromUtc) ? from : fromUtc,
          up: true);
      !at.add(a.programDuration).isAfter(to);
      at = at.add(const Duration(minutes: 30))) {
    if (runTouchesQuiet(plan.quiet, byHand, at)) continue;
    if (clear(at)) return at;
  }
  return null;
}

/// When the dryer may start after the washing machine's [run]: when it is
/// done, plus its timer's step, rounded up to the half hour.
DateTime washerDoneAt(PlannedRun run) =>
    roundToHalfHour(run.endUtc.add(_timerSlack(run.appliance)), up: true);

/// The dryer needs the wet laundry: never before the planned washing
/// machine is done (plus its timer's step), rounded up to the half hour.
/// u2plan (D17): the dryer waits while the washing machine is to run
/// today ([toRun]) but has no run yet: it dries the washing, so it is
/// never planned before it (quiet hours that skip the washer in the window
/// gave "droger 10:00, wasmachine 18:00").
bool _waitsForWasher(
        Appliance a, List<Appliance> toRun, List<PlannedRun> runs) =>
    a.id == Appliance.dryer.id &&
    toRun.any((t) => t.id == Appliance.washer.id) &&
    !runs.any((r) => r.appliance.id == Appliance.washer.id);

DateTime _afterWasher(Appliance a, DateTime at, List<PlannedRun> runs) {
  if (a.id != Appliance.dryer.id) return at;
  for (final r in runs) {
    if (r.appliance.id != Appliance.washer.id) continue;
    final done = washerDoneAt(r);
    if (done.isAfter(at)) return done;
  }
  return at;
}

/// The instruction for one appliance, phrased for its own timer. All math is
/// done in UTC instants, so it stays correct across DST changes.
class TimerInstruction {
  /// The appliance's timer; [TimerKind.none] (no timer) shows the start
  /// time.
  final TimerKind kind;

  /// For startIn/readyIn: the delay to set, already rounded up to the
  /// timer's step (half hours or whole hours).
  final Duration? delay;

  /// For endTime/clock: the UTC instant to show (UI converts to local time).
  final DateTime? atUtc;

  /// True when the run is further away than the appliance's timer reaches.
  final bool beyondTimerRange;

  /// When [beyondTimerRange]: from this moment on the timer reaches.
  final DateTime? settableFromUtc;

  /// The planned start has passed (start-in timer or no timer): switch it on
  /// now. Never "start over 0 uur" or a clock time in the past.
  final bool startNow;

  /// u2plan (D83): an end-time timer whose end ([atUtc]) lies after a
  /// change of the clocks (summer or winter time) from now: a machine
  /// without Wi-Fi keeps its old time, so it would finish an hour off.
  /// The end shown is on the town's clock after the change.
  bool get clockChangeBefore => clockShift != Duration.zero;

  /// update 4 (u4infra, a50 #30): how far the town's clock moves between
  /// now and the end ([atUtc]): +1 h when summer time starts, -1 h when
  /// it ends. A machine whose clock was not changed shows the end
  /// [clockShift] earlier ([endTimeOldClock]).
  final Duration clockShift;

  const TimerInstruction({
    required this.kind,
    this.delay,
    this.atUtc,
    this.beyondTimerRange = false,
    this.settableFromUtc,
    this.startNow = false,
    this.clockShift = Duration.zero,
  });
}

/// The town's clock minus UTC at [utc] (u2plan, D83). update 4 (u4infra,
/// a50 #30): read from the town's own fields ([placeFields]), not from a
/// phone-local wall time: a phone in Amsterdam cannot hold 02:30 on the
/// night its own clock skips it, which made a Tokyo roof "change" its
/// clock.
Duration _clockOffset(DateTime utc) {
  final w = placeFields(utc);
  return DateTime.utc(w.year, w.month, w.day, w.hour, w.minute)
      .difference(DateTime.utc(
          utc.year, utc.month, utc.day, utc.hour, utc.minute));
}

/// How far the town's clock moves between now and [at] (u2plan, D83).
/// P039-0 (open findings, 30 Nov 2026): when it does not move before
/// [at], the change of the past week: a machine without Wi-Fi keeps its
/// old time until someone sets it, also on the days after the change.
Duration _endClockShift(DateTime at, DateTime nowUtc) {
  final ahead = _clockOffset(at) - _clockOffset(nowUtc);
  if (ahead != Duration.zero) return ahead;
  return _clockOffset(nowUtc) -
      _clockOffset(nowUtc.subtract(const Duration(days: 7)));
}

/// The moment from which a timer with reach [max] can be set for [target]
/// (the start for "start in", the end otherwise), rounded up to the half hour.
DateTime? _settableFrom(DateTime target, Duration? max, bool beyond) =>
    beyond ? roundToHalfHour(target.subtract(max!), up: true) : null;

Duration _ceilToHalfHour(Duration d) => _ceilTo(d, const Duration(minutes: 30));

/// a25fix1 (appliances-1), core batch (P054): how long before its planned
/// start a timer run says "Zet hem nu aan" instead, and how early a timer
/// set one step lower may start it.
const kStartNowEarly = Duration(minutes: 15);

/// [d] rounded up to whole [step]s (counted in minutes).
Duration _ceilTo(Duration d, Duration step) {
  final m = step.inMinutes < 1 ? 1 : step.inMinutes;
  final n = (d.inMinutes + m - 1) ~/ m;
  return Duration(minutes: m * n);
}

/// [d] rounded down to whole [step]s (counted in minutes).
Duration _floorTo(Duration d, Duration step) {
  final m = step.inMinutes < 1 ? 1 : step.inMinutes;
  return Duration(minutes: m * (d.inMinutes ~/ m));
}

/// True when it is too late to follow this run's instruction. Before its
/// planned start a run is never over. After it, any run can still be
/// started late ("zet nu aan"), but only while the program, set as the
/// instruction says now (a timer rounds up), still finishes by the window
/// end or the run's own planned end, whichever is later, plus what the
/// timer rounding already gives (half an hour, or a whole timer step).
/// Without a window, a run is over at its start.
///
/// a25fix1 (plan-2): with [quiet] hours, a late run is also over when,
/// started as the instruction says now, it would still run in them: the
/// planner never puts a run there. The instruction's ready time already
/// holds the timer's rounding of this moment, so no step is added.
bool isRunOver(PlannedRun run, DateTime nowUtc,
    {DateTime? windowEndUtc, QuietHours? quiet}) {
  if (run.startUtc.isAfter(nowUtc)) return false;
  if (windowEndUtc == null) return true;
  // A long load started late still gets sun: until less than half of it
  // would run in the sunny window.
  if (isLongLoad(run.appliance) &&
      !nowUtc.add(run.appliance.programDuration ~/ 2).isAfter(windowEndUtc)) {
    return runTouchesQuiet(quiet, run.appliance, nowUtc);
  }
  final latest =
      (run.endUtc.isAfter(windowEndUtc) ? run.endUtc : windowEndUtc).add(
        _endMargin(run.appliance),
      );
  final ready = readyAtUtc(run, timerInstruction(run, nowUtc), nowUtc);
  if (ready.isAfter(latest)) return true;
  return quiet != null &&
      quiet.touches(ready.subtract(run.appliance.programDuration), ready);
}

/// A run not marked started whose planned start has passed: [staggeredRuns]
/// counts it as started on time, so the next runs keep their times (review
/// 14 #1). Since review 16 (A2) without waiting for its heating phase to
/// pass first: that made the next run move half an hour later and then
/// jump back.
bool assumedStartedOnTime(PlannedRun run, DateTime nowUtc) =>
    !run.startUtc.isAfter(nowUtc);

/// One run as it can still be followed at a given moment.
class LateRun {
  /// The run, with a later start when it had to wait for another late run.
  final PlannedRun run;

  /// Too late to follow (it would no longer finish in the sun).
  final bool over;
  const LateRun(this.run, {required this.over});
}

/// The own sun that late runs must gain by starting one by one, kWh, before
/// one of them waits (an own choice: about half a dishwasher run).
const kOneByOneMinKwh = 0.5;

/// When a run of [a] planned at [startUtc] can begin at the earliest, with
/// its timer set at [nowUtc] ([timerInstruction]): that start, or a little
/// before it.
DateTime _startsFrom(Appliance a, DateTime startUtc, DateTime nowUtc) {
  if (!startUtc.isAfter(nowUtc)) return startUtc;
  final run = PlannedRun(appliance: a, startUtc: startUtc);
  final set = readyAtUtc(run, timerInstruction(run, nowUtc), nowUtc)
      .subtract(a.programDuration);
  return set.isBefore(startUtc) ? set : startUtc;
}

/// Late runs one by one within the own power limit ([DayPlan.powerRoom]).
///
/// Without a limit every run whose start has passed says "start now", also
/// two at once, unless two are half an hour late or more and one by one
/// they get [kOneByOneMinKwh] more own sun. With a limit or a capacity
/// tariff a run gets the next half hour in which nothing else heats, still
/// in time and in the sun (the screen says "one after another"); without
/// such a half hour the next one that fits the limit together. When the
/// first late run leaves another none, that one goes first if the first can
/// wait. A late run without any room left is [gone] for today; a coming
/// run then keeps its planned start.
({DayPlan plan, Set<String> gone}) _oneByOne(
    DayPlan plan, DateTime nowUtc, Map<String, DateTime?> started) {
  final limit = plan.powerRoom, windowEnd = plan.windowEndUtc;
  final sun = plan.gain?.sun;
  final same = (plan: plan, gone: const <String>{});
  if (windowEnd == null || plan.onPrice || (limit == null && sun == null)) {
    return same;
  }
  // Nothing heats beside another; else what the limit leaves together.
  final rooms = [(DateTime _, DateTime _) => 0.0, ?limit?.kwAt];
  bool late(PlannedRun r) => !r.startUtc.isAfter(nowUtc);
  final open = [
    for (final r in plan.runs)
      if (!started.containsKey(r.appliance.id) &&
          _heavyFor(r.appliance) > Duration.zero &&
          !isRunOver(r, nowUtc, windowEndUtc: windowEnd, quiet: plan.quiet))
        r
  ];
  if (!open.any(late)) return same;
  if (limit == null &&
      open
              .where((r) => !r.startUtc
                  .isAfter(nowUtc.subtract(const Duration(minutes: 30))))
              .length <
          2) {
    return same;
  }
  final heating = <(DateTime, DateTime, double)>[
    for (final r in plan.runs)
      if (started[r.appliance.id] case final DateTime s)
        if (_heavyFor(r.appliance) > Duration.zero)
          (
            s,
            s.add(_heavyFor(r.appliance) +
                (s == r.startUtc ? _timerSlack(r.appliance) : Duration.zero)),
            r.appliance.peakKw
          ),
  ];

  // [beside]: the runs that heat beside another.
  ({Map<String, DateTime> at, Set<String> gone, Set<String> beside}) place(
      List<PlannedRun> order) {
    final busy = [...heating];
    final at = <String, DateTime>{};
    final gone = <String>{}, together = <String>{};
    (DateTime, DateTime, double) span(Appliance a, DateTime s) => (
          // The timer may start it a little early, or say "start now".
          _startsFrom(a, s, nowUtc),
          // Starting now needs no timer.
          s.add(_heavyFor(a) + (s == nowUtc ? Duration.zero : _timerSlack(a))),
          a.peakKw
        );
    bool fits(Appliance a, DateTime s,
        double Function(DateTime from, DateTime to) room) {
      final (from, to, kw) = span(a, s);
      final beside = [
        for (final b in busy)
          if (b.$1.isBefore(to) && b.$2.isAfter(from)) b
      ];
      // One moment of overlap per start: there the most runs heat.
      for (final m in [from, for (final b in beside) b.$1]) {
        if (m.isBefore(from)) continue;
        final others = [
          for (final b in beside)
            if (!b.$1.isAfter(m) && b.$2.isAfter(m)) b
        ];
        if (others.isEmpty) continue;
        final until = [to, for (final b in others) b.$2]
            .reduce((x, y) => x.isBefore(y) ? x : y);
        if (kw + others.fold(0.0, (x, b) => x + b.$3) > room(m, until)) {
          return false;
        }
      }
      return true;
    }

    for (final r in order) {
      final a = r.appliance;
      var first = late(r) ? nowUtc : r.startUtc;
      final wash = at[Appliance.washer.id];
      if (a.id == Appliance.dryer.id && wash != null) {
        final washer = open
            .firstWhere((x) => x.appliance.id == Appliance.washer.id)
            .appliance;
        final done = wash.add(washer.programDuration +
            (wash == nowUtc ? Duration.zero : _timerSlack(washer)));
        if (done.isAfter(first)) first = roundToHalfHour(done, up: true);
      }
      final after = plan.afterSun.containsKey(a.id);
      final end = (after || (r.endUtc.isAfter(windowEnd) && !a.heatsLong)
              ? r.endUtc
              : windowEnd)
          .add(_endMargin(a));
      DateTime? start;
      for (final (i, room) in rooms.indexed) {
        for (var s = first;
            start == null &&
                !s
                    .add(a.programDuration +
                        (s == nowUtc ? Duration.zero : _timerSlack(a)))
                    .isAfter(end);
            s = roundToHalfHour(s.add(const Duration(minutes: 1)), up: true)) {
          final planned = s == first;
          if (!planned &&
              (runTouchesQuiet(plan.quiet, a, s) ||
                  _pastReadyBy(a, s) ||
                  (!after && !_startsInSun(a, s, windowEnd)))) {
            continue;
          }
          if (fits(a, s, room)) start = s;
        }
        if (start != null) {
          if (i > 0) together.add(a.id);
          break;
        }
      }
      if (start == null) {
        if (late(r) && !fits(a, first, rooms.last)) {
          gone.add(a.id);
          continue;
        }
        start = first;
      }
      at[a.id] = start;
      busy.add(span(a, start));
    }
    return (at: at, gone: gone, beside: together);
  }

  var best = place(open);
  for (final r in open) {
    if (best.gone.isEmpty && best.beside.isEmpty) break;
    if (!late(r) ||
        !best.gone.contains(r.appliance.id) &&
            !best.beside.contains(r.appliance.id)) {
      continue;
    }
    final other = place([
      r,
      for (final x in open)
        if (x != r) x
    ]);
    final fewer = other.gone.length - best.gone.length;
    if (fewer < 0 || fewer == 0 && other.beside.length < best.beside.length) {
      best = other;
    }
  }
  final (:at, :gone, beside: _) = best;
  if (gone.isEmpty &&
      open.every((r) => late(r)
          ? !at[r.appliance.id]!.isAfter(nowUtc)
          : at[r.appliance.id] == r.startUtc)) {
    return same;
  }
  if (gone.isNotEmpty && !(limit?.hard ?? false)) return same;
  if (limit == null) {
    double own(DateTime Function(PlannedRun r) startOf) {
      final runs = [
        for (final r in open)
          PlannedRun(appliance: r.appliance, startUtc: startOf(r))
      ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
      return [
        for (final (i, r) in runs.indexed)
          planRunKwh(r.appliance) *
              sunShareAfter(r.appliance, r.startUtc, sun!, runs.take(i))
      ].fold(0.0, (a, b) => a + b);
    }

    final apart = own((r) => at[r.appliance.id]!);
    final together = own((r) => late(r) ? nowUtc : r.startUtc);
    if (apart - together < kOneByOneMinKwh) return same;
  }
  final runs = [
    for (final r in plan.runs)
      switch (at[r.appliance.id]) {
        final DateTime s
            when s.isAfter(nowUtc) && !s.isAtSameMomentAs(r.startUtc) =>
          PlannedRun(appliance: r.appliance, startUtc: s),
        _ => r,
      }
  ]..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  return (plan: plan.withRuns(runs), gone: gone);
}

/// The plan's runs as they can still be followed at [nowUtc].
///
/// With an own power limit late runs start one by one ([_oneByOne]).
///
/// A run whose planned start has passed becomes "start now". A run the user
/// marked as started ("Aangezet") keeps the start it had then ([started]: its
/// id, with that start when known); with a known start, the runs after it
/// wait for its heating phase as for any other run (with an unknown start
/// it pushes no other run). The saved start is the real one (the card
/// showed what the timer set then gives), so no timer step is added, except
/// when it is the planned start itself (it may have been tapped while the
/// timer could not be set yet). Two runs never
/// heat up together: each run waits until the previous run's heating phase
/// is over,
/// counted from the moment that run really starts (a late run as its
/// instruction says now, a relative timer up to one timer step after the
/// shown time), and rounded up to the half hour. While nothing is late, the
/// planner's own spacing already does this, so every run keeps its planned
/// start.
///
/// A run is never moved out of the sun, and never made "over" by waiting:
/// it waits at most until its last start that still finishes in time inside
/// the window, also when its timer rounds up. Only [isRunOver] makes a run
/// over, with one exception below.
///
/// The dryer needs the washed laundry: when the washing machine runs later
/// than planned (late, pushed back, or marked started at another time), the
/// dryer waits until it is really done, with the same margin as the planner
/// ([_afterWasher]); also within the limit above. When even its last start
/// comes before the washer is done, the dryer is over for today: it never
/// shows a start (or "start now") while the laundry is still washing.
List<LateRun> staggeredRuns(DayPlan dayPlan, DateTime nowUtc,
    {Map<String, DateTime?> started = const {}}) {
  final (:plan, :gone) = _oneByOne(dayPlan, nowUtc, started);
  final windowEnd = plan.windowEndUtc;
  DateTime? notBefore;
  // When the washing machine is really done, plus its timer's margin and
  // rounded up as in the planner: the dryer's earliest start.
  DateTime? washerDone;
  // When it is done at the earliest, without that margin: the dryer can
  // never start before this.
  DateTime? washerReadyAt;
  // Marked started: when it is done, on five minutes, as its start is shown.
  DateTime? washerMarkedDone;
  // Only when the washer runs otherwise than planned: the planner itself
  // already put the dryer after it.
  // [slack]: how much later than [ready] it can really be done.
  void washerReady(PlannedRun r, PlannedRun planned, DateTime ready,
      Duration slack) {
    if (r.appliance.id != Appliance.washer.id) return;
    if (r.startUtc == planned.startUtc &&
        (r.startUtc.isAfter(nowUtc) ||
            plan.onPrice && !r.startUtc.isBefore(nowUtc))) {
      return;
    }
    washerDone = roundToHalfHour(ready.add(slack), up: true);
    washerReadyAt = ready;
  }

  final out = <LateRun>[];
  for (final run in plan.runs) {
    if (started.containsKey(run.appliance.id)) {
      // Keeps the start it had when it was marked started, also when a new
      // forecast has moved the plan since.
      final s = started[run.appliance.id];
      final kept =
          s == null ? run : PlannedRun(appliance: run.appliance, startUtc: s);
      if (s != null) {
        // The saved start is where the timer set then really starts it
        // (run_view.dart), so its rounding is already in it: counting a
        // timer step again put the dryer an hour late. Only a saved start
        // equal to the planned one may have been tapped before the timer
        // could be set; then it can still start up to one step later.
        final slack =
            s == run.startUtc ? _timerSlack(run.appliance) : Duration.zero;
        washerReady(kept, run, kept.endUtc, slack);
        if (run.appliance.id == Appliance.washer.id && slack == Duration.zero) {
          washerMarkedDone = _up5(kept.endUtc);
        }
        // The next runs wait for its heating, as for any other run: a late
        // run marked started must not make the next one heat with it.
        final next =
            roundToHalfHour(s.add(slack).add(_heavyFor(run.appliance)), up: true);
        if (notBefore == null || next.isAfter(notBefore)) notBefore = next;
      }
      out.add(LateRun(kept,
          over: isRunOver(kept, nowUtc,
              windowEndUtc: windowEnd, quiet: plan.quiet)));
      continue;
    }
    final over = gone.contains(run.appliance.id) ||
        isRunOver(run, nowUtc, windowEndUtc: windowEnd, quiet: plan.quiet);
    if (over || windowEnd == null) {
      // a25fix1 (plan-1): a washing machine that was not marked started
      // and is over now. Until this moment its "start now" made the
      // dryer wait for it (or made it over); from now on the dryer keeps
      // waiting for the latest the washer could have been done, its last
      // "start now". Before, the dryer went from "Voorbij" back to "Zet
      // hem nu aan" the moment the washer itself became over, for laundry
      // that may never have been washed.
      if (over && windowEnd != null) {
        final latest =
            (run.endUtc.isAfter(windowEnd) ? run.endUtc : windowEnd)
                .add(_endMargin(run.appliance));
        washerReady(run, run, latest, _timerSlack(run.appliance));
      }
      out.add(LateRun(run, over: over));
      continue;
    }
    // A relative timer can start the run up to one timer step after the
    // shown time, depending on when it is set.
    final timerSlack = _timerSlack(run.appliance);
    var r = run;
    var wait = isLongLoad(run.appliance) ? null : notBefore;
    // A wash marked as set is done minutes after the dryer's start when the
    // shown start was rounded ("done at 13:00" starts at 11:08, shown as
    // 11:10): the dryer waits those minutes, not half an hour, and does not
    // drop out for them.
    final marked = washerMarkedDone;
    final byMinutes = marked != null &&
        run.startUtc.isAfter(nowUtc) &&
        marked.isAfter(run.startUtc) &&
        marked.difference(run.startUtc) <= const Duration(minutes: 5) &&
        !_pastReadyBy(run.appliance, marked) &&
        !runTouchesQuiet(plan.quiet, run.appliance, marked);
    final done = byMinutes ? marked : washerDone;
    if (run.appliance.id == Appliance.dryer.id &&
        done != null &&
        (wait == null || done.isAfter(wait))) {
      wait = done;
    }
    if (wait != null && run.startUtc.isBefore(wait)) {
      var start = wait;
      // An appliance that heats all the time (the dryer) must not be pushed
      // to end after the window: its planned end is no extension then.
      // A run planned after the window ([DayPlan.afterSun]) has its own
      // end as its limit.
      final after = plan.afterSun.containsKey(run.appliance.id);
      final latest = (after ||
                  (run.endUtc.isAfter(windowEnd) && !run.appliance.heatsLong)
              ? run.endUtc
              : windowEnd)
          .add(_endMargin(run.appliance));
      final lastStart = roundToHalfHour(
          latest.subtract(run.appliance.programDuration).subtract(timerSlack),
          up: false);
      if (start.isAfter(lastStart)) start = lastStart;
      // A timer in whole hours may start it an hour later: that start
      // must still be in the window too ([_startsInSun]).
      final lastInWindow = roundToHalfHour(
          windowEnd.subtract(timerSlack > const Duration(minutes: 30)
              ? timerSlack
              : const Duration(minutes: 1)),
          up: false);
      if (!after && start.isAfter(lastInWindow)) start = lastInWindow;
      // a25fix1 (plan-2): never pushed into the quiet hours (with its
      // timer's step, as the planner counts it): back to the last half
      // hour that stays out of them, at most to its planned start.
      // Nor past its own end time ([Appliance.readyBy]).
      while (start.isAfter(run.startUtc) &&
          (runTouchesQuiet(plan.quiet, run.appliance, start) ||
              _pastReadyBy(run.appliance, start))) {
        final back = roundToHalfHour(
            start.subtract(const Duration(minutes: 1)),
            up: false);
        start = back.isAfter(run.startUtc) ? back : run.startUtc;
      }
      // Near the end of the window there may be no later start left: then
      // the run stays as it is ("start now") rather than being given up.
      if (start.isAfter(run.startUtc) && start.isAfter(nowUtc)) {
        r = PlannedRun(
            appliance: run.appliance,
            startUtc: start,
            room: run.appliance.id == Appliance.dryer.id && done != null
                ? (fromUtc: start, untilUtc: start, notBeforeUtc: done)
                : null);
      }
    }
    // The laundry is not washed before the dryer's last start that is
    // still done in time: no dryer today, rather than a start before the
    // washing machine is done (werklijst B2, 2 November 2026).
    final ready = washerReadyAt;
    if (run.appliance.id == Appliance.dryer.id &&
        ready != null &&
        (r.startUtc.isAfter(nowUtc) ? r.startUtc : nowUtc).isBefore(ready)) {
      if (!byMinutes || r.startUtc != run.startUtc) {
        out.add(LateRun(run, over: true));
        continue;
      }
      r = PlannedRun(
          appliance: run.appliance,
          startUtc: marked,
          room: (fromUtc: marked, untilUtc: marked, notBeforeUtc: marked));
    }
    // When the run really starts. A late run: as its instruction says now.
    // A later run: count the timer's whole step, so the next run's time
    // does not flip from minute to minute.
    // A late run not marked started (and not moved) counts as started on
    // time, as the shown time said (with its timer step): the next runs
    // keep the time they showed before its start, so they never move later
    // and then back (review 14 #1, review 16 A2). The dryer still
    // waits for the washing to be done ([washerReady]): it cannot dry
    // laundry that may not be washed yet.
    final assumedOnTime = r.startUtc == run.startUtc &&
        assumedStartedOnTime(run, nowUtc);
    final realStart = r.startUtc.isAfter(nowUtc)
        ? r.startUtc.add(timerSlack)
        : assumedOnTime
            ? run.startUtc.add(timerSlack)
            : readyAtUtc(r, timerInstruction(r, nowUtc), nowUtc)
                .subtract(r.appliance.programDuration);
    final next =
        roundToHalfHour(realStart.add(_heavyFor(r.appliance)), up: true);
    // On the price only a late run holds the next one back ([onPrice]):
    // not one planned for this very minute.
    if (!(plan.onPrice && !r.startUtc.isBefore(nowUtc)) &&
        (notBefore == null || next.isAfter(notBefore))) {
      notBefore = next;
    }
    washerReady(
        r,
        run,
        r.startUtc.isAfter(nowUtc)
            ? r.endUtc
            : readyAtUtc(r, timerInstruction(r, nowUtc), nowUtc),
        timerSlack);
    out.add(LateRun(r, over: false));
  }
  return out;
}

/// [t] on five minutes ([round5]'s steps), up.
DateTime _up5(DateTime t) =>
    round5(t.add(const Duration(minutes: 2, seconds: 29)));

/// When a run following [timerInstruction] at [nowUtc] will be done. A
/// relative timer is rounded up to its step, so the run can end (and
/// start) a little later than planned.
DateTime readyAtUtc(PlannedRun run, TimerInstruction i, DateTime nowUtc) {
  if (i.startNow) return nowUtc.add(run.appliance.programDuration);
  return switch (i.kind) {
    TimerKind.readyIn => nowUtc.add(i.delay!),
    TimerKind.startIn =>
      nowUtc.add(i.delay!).add(run.appliance.programDuration),
    TimerKind.endTime => i.atUtc!,
    TimerKind.none => run.endUtc,
  };
}

/// The setting of a relative timer for a run whose start (its end for
/// "ready in") lies [ahead] from now: on the timer's step,
/// never below [least]. Down when that starts it at most
/// [kStartNowEarly] early; also when rounding up would leave the room
/// around the start ([PlannedRun.room]: the sun or the cheap hours) and
/// rounding down stays in it. Else up. Zero: switch it on now.
Duration _setting(PlannedRun run, Duration ahead, Duration least,
    DateTime nowUtc) {
  final step = run.appliance.timerStep;
  final room = run.room;
  final down = _floorTo(ahead, step), up = _ceilTo(ahead, step);
  // Steps of two or three hours: the step on the side with the most sun,
  // the nearest one when that hardly differs.
  final worth = run.stepWorth;
  if ((worth != null || run.setByUtc != null) &&
      _longSteps(run.appliance) &&
      down != up &&
      down > Duration.zero &&
      down >= least) {
    final downAt = run.startUtc.subtract(ahead - down);
    final upAt = run.startUtc.add(up - ahead);
    final max = run.appliance.maxTimerAhead;
    if (room?.notBeforeUtc?.isAfter(downAt) ?? false) return up;
    if (max != null && up > max) {
      return worth != null && worth.onPrice ? up : down;
    }
    // No start at all on the early side ([StepWorth]).
    if (worth != null && worth.at(downAt) <= -1) return up;
    final more = worth == null ? 0.0 : worth.at(downAt) - worth.at(upAt);
    return more.abs() > kTooLittleSunKwh
        ? (more > 0 ? down : up)
        : (ahead - down <= up - ahead ? down : up);
  }
  final early = ahead - down, late = up - ahead;
  final canDown = down > Duration.zero && down >= least;
  final downStart = canDown ? run.startUtc.subtract(early) : nowUtc;
  final hard = room?.notBeforeUtc;
  if (hard == null || !downStart.isBefore(hard)) {
    if (canDown && early <= kStartNowEarly) return down;
    if (room != null &&
        late > kStartNowEarly &&
        run.startUtc.add(late).isAfter(room.untilUtc.add(kStartNowEarly)) &&
        !downStart.isBefore(room.fromUtc)) {
      return canDown ? down : Duration.zero;
    }
  }
  return up;
}

/// The furthest setting of a timer that must be set before people leave
/// ([PlannedRun.setByUtc]) when [delay] lies just beyond its reach and that
/// moment is near ([kSetEarly]): "set it later" is no help to someone who
/// is about to go. Null when the timer reaches, or there is time left.
Duration? _furthest(
    PlannedRun run, Duration delay, Duration least, DateTime nowUtc) {
  final max = run.appliance.maxTimerAhead, by = run.setByUtc;
  if (max == null ||
      by == null ||
      delay <= max ||
      by.difference(nowUtc) > kSetEarly) {
    return null;
  }
  final most =
      run.appliance.relativeTimer ? _floorTo(max, run.appliance.timerStep) : max;
  if (most <= Duration.zero || most < least) return null;
  // [least]: the program for a timer on the finish, zero for one on the
  // start. Not into the quiet hours: then it is set later after all.
  final start = nowUtc.add(most - least);
  return run.quiet?.touches(start, start.add(run.appliance.programDuration)) ??
          false
      ? null
      : most;
}

/// What to set on [run]'s appliance at [nowUtc] so it runs as planned, by
/// the kind of timer it has ([Appliance.timerKind]):
/// - "start in": the time until the planned start, on the timer's step
///   (down when that starts it at most [kStartNowEarly] early, else up);
///   from [kStartNowEarly] before the start: switch it on now
///   ([TimerInstruction.startNow]);
/// - "ready in": the time until the planned end, on the step the same
///   way, and never shorter than the program itself; from
///   [kStartNowEarly] before the start: "start now";
/// - an end time: the planned end, or the earliest end the program can
///   still make, on a half hour;
/// - the dryer in the last quarter of an hour before the washing machine is
///   done: its start as a clock time, not "now";
/// - no timer: the planned start as a clock time.
/// A setting further ahead than the timer reaches ([Appliance.maxTimerAhead])
/// is marked [TimerInstruction.beyondTimerRange], with the moment from
/// which it can be set. [readyAtUtc] says when the run is then done.
///
/// Ronde 8 (AK17): [endTimeStartNow]: an end-time timer whose run starts
/// within [kStartNowEarly] (or has passed its start) says "Zet hem nu
/// aan" as the other kinds do, instead of an end time that only delays
/// the start. Off by default: [runViews] gives it to at most one late run
/// at a time (P055-3: two late runs heated at once).
TimerInstruction timerInstruction(PlannedRun run, DateTime nowUtc,
    {bool endTimeStartNow = false}) {
  final a = run.appliance;
  final hard = run.room?.notBeforeUtc;
  final wait = hard != null && nowUtc.isBefore(hard);
  // u2plan (D14): the usable kind, the same as the planners use.
  switch (a.usableTimerKind) {
    case TimerKind.startIn || TimerKind.readyIn
        when wait && run.startUtc.difference(nowUtc) <= kStartNowEarly:
      return TimerInstruction(kind: TimerKind.none, atUtc: run.startUtc);
    case TimerKind.startIn:
      final toStart = run.startUtc.difference(nowUtc);
      // a25fix1 (plan-4), core batch (P054-0): at most a quarter of an
      // hour before the start (the same margin as "ready in" below), the
      // run is switched on now, never "wait a whole timer step".
      if (toStart <= kStartNowEarly) {
        return const TimerInstruction(
            kind: TimerKind.startIn, delay: Duration.zero, startNow: true);
      }
      final delay = _setting(run, toStart, Duration.zero, nowUtc);
      if (delay == Duration.zero) {
        return const TimerInstruction(
            kind: TimerKind.startIn, delay: Duration.zero, startNow: true);
      }
      if (_furthest(run, delay, Duration.zero, nowUtc) case final most?) {
        return TimerInstruction(kind: TimerKind.startIn, delay: most);
      }
      final beyond = a.maxTimerAhead != null && delay > a.maxTimerAhead!;
      return TimerInstruction(
        kind: TimerKind.startIn,
        delay: delay.isNegative ? Duration.zero : delay,
        beyondTimerRange: beyond,
        settableFromUtc: _settableFrom(run.startUtc, a.furthestSetting, beyond),
      );
    case TimerKind.readyIn:
      // u1plan (C51), u2plan (D14): a reach not longer than the program
      // never reaches this branch ([Appliance.usableTimerKind]: none).
      // A "ready in" setting shorter than the program itself is impossible;
      // once the planned start has passed, the shortest one means "start now".
      final toEnd = run.endUtc.difference(nowUtc);
      // a25fix1 (appliances-1): when only the shortest setting is left
      // (the program, rounded up to the step), the run starts within one
      // step anyway: "Zet hem nu aan", which every machine can do. Some
      // cannot be set that short (a Samsung "Delay End": 3 hours at
      // least), and the app knows no minimum per machine. At most a
      // quarter of an hour before the planned start (as an end-time timer
      // may move a run): further ahead the setting is long enough anyway.
      // core batch (P054-1): any run that starts within that quarter of
      // an hour (the shortest setting is then always left too).
      if (run.startUtc.difference(nowUtc) <= kStartNowEarly) {
        return const TimerInstruction(
            kind: TimerKind.readyIn, delay: Duration.zero, startNow: true);
      }
      final delay = _setting(run, toEnd, a.programDuration, nowUtc);
      if (delay == Duration.zero) {
        return const TimerInstruction(
            kind: TimerKind.readyIn, delay: Duration.zero, startNow: true);
      }
      if (_furthest(run, delay, a.programDuration, nowUtc) case final most?) {
        return TimerInstruction(kind: TimerKind.readyIn, delay: most);
      }
      final beyond = a.maxTimerAhead != null && delay > a.maxTimerAhead!;
      return TimerInstruction(
        kind: TimerKind.readyIn,
        delay: delay.isNegative ? Duration.zero : delay,
        beyondTimerRange: beyond,
        settableFromUtc: _settableFrom(run.endUtc, a.furthestSetting, beyond),
      );
    case TimerKind.endTime:
      if (endTimeStartNow && !wait && run.startUtc.difference(nowUtc) <= kStartNowEarly) {
        return const TimerInstruction(kind: TimerKind.endTime, startNow: true);
      }
      // Same rule as ready-in: never an end time the program cannot make.
      final earliest = nowUtc.add(a.programDuration);
      // update 4 (#13): an end-time timer is set on a half hour (Miele:
      // steps of 15 minutes; others 30), never to the minute: "11:52"
      // cannot be dialled. The nearest half hour moves the run at most
      // 15 minutes; never earlier than the program can make. P055-4
      // (open findings, 30 Nov 2026): a tie (exactly 15 minutes) goes
      // later, so rounding never starts a run before its planned start
      // (the planner's checks give an end-time timer no slack).
      final down = roundToHalfHour(run.endUtc, up: false);
      final near = run.endUtc.difference(down) < const Duration(minutes: 15) &&
              (hard == null ||
                  !down.subtract(a.programDuration).isBefore(hard))
          ? down
          : roundToHalfHour(run.endUtc, up: true);
      final at = near.isBefore(earliest)
          ? roundToHalfHour(earliest, up: true)
          : near;
      if (_furthest(run, at.difference(nowUtc), a.programDuration, nowUtc)
          case final most?) {
        final end = roundToHalfHour(nowUtc.add(most), up: false);
        if (!end.isBefore(earliest) &&
            !(run.quiet?.touches(end.subtract(a.programDuration), end) ??
                false)) {
          return TimerInstruction(
              kind: TimerKind.endTime,
              atUtc: end,
              clockShift: _endClockShift(end, nowUtc));
        }
      }
      // An end-time timer has a reach too (e.g. at most 24 h ahead).
      final beyond = a.maxTimerAhead != null &&
          at.difference(nowUtc) > a.maxTimerAhead!;
      return TimerInstruction(
        kind: TimerKind.endTime,
        atUtc: at,
        beyondTimerRange: beyond,
        settableFromUtc: _settableFrom(at, a.maxTimerAhead, beyond),
        clockShift: _endClockShift(at, nowUtc),
      );
    case TimerKind.none:
      return TimerInstruction(
        kind: TimerKind.none,
        atUtc: run.startUtc,
        startNow: !run.startUtc.isAfter(nowUtc),
      );
  }
}
