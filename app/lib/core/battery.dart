// r5-d (review 5, product decision of 9 November 2026: develop the home
// battery further). One battery type for the home battery and the
// off-grid battery (architect review 5, §3.4 and §8), and an honest
// half-hour state-of-charge estimate of the home battery per day.
library;

import 'dart:math';

import '../config.dart'
    show batterySplitEfficiencyEnabled, ownBatteryRoundTripEnabled;

import 'day_plan.dart';
import 'live_reading.dart';
import 'place_clock.dart';
import 'quiet_hours.dart' show QuietHours, kAwakeUntilHour;
import 'pv_system.dart';
import 'step_index.dart';
import 'sun_gain.dart'
    show planRunKwh, kOrdinaryFromHour, kOrdinaryUntilHour;

/// The kind of an off-grid battery: it sets the share that may be used by
/// default. Lead-acid loses much of its life when discharged beyond half
/// (internal notes §2, source 4); lithium (LiFePO4)
/// is commonly used to 80%.
enum BatteryChem {
  lithium(80),
  leadAcid(50);

  const BatteryChem(this.defaultUsablePct);
  final int defaultUsablePct;
}

/// One battery, as the user described it: the home battery
/// ([Settings.homeBatterySpec]) and the off-grid battery ([OffGrid.battery])
/// are both this. Nothing comes from hardware.
class Battery {
  /// The whole battery, kWh.
  final double capacityKwh;

  /// The part of [capacityKwh] that may be used, percent. Below
  /// 100 − [usablePct] percent the battery counts as empty.
  final int usablePct;

  /// How fast it charges and discharges, kW; infinite when not given
  /// (off-grid: the inverter is a separate question).
  final double powerKw;

  /// Off-grid: lithium or lead-acid; null for a home battery.
  final BatteryChem? chem;

  /// Core batch (P004-1): [powerKw] is the app's own assumption, not
  /// filled in. Then the day never says "it charges slower than your sun
  /// gives" ([BatteryDay.exportsFromUtc]): that claim rests on the power.
  final bool powerAssumed;

  /// [kOwnBatteryRoundTrip]: the round trip the user typed in for this
  /// battery (Settings.homeBatteryRoundTripPct), as a fraction; null: not
  /// filled in. 7.4.2: part of the battery, not a global, so a Settings
  /// object made on the side (a housemate's, a preview) changes nothing.
  final double? roundTrip;

  const Battery({
    required this.capacityKwh,
    required this.usablePct,
    this.powerKw = double.infinity,
    this.chem,
    this.powerAssumed = false,
    this.roundTrip,
  });

  /// The round trip the estimate uses for this battery: its own
  /// ([roundTrip], behind [ownBatteryRoundTripEnabled]), else
  /// [kBatteryRoundTrip].
  double get roundTripEff {
    final own = roundTrip;
    return ownBatteryRoundTripEnabled && own != null ? own : kBatteryRoundTrip;
  }

  /// [batteryInEff] with this battery's [roundTripEff].
  double get inEff =>
      batterySplitEfficiencyEnabled ? sqrt(roundTripEff) : 1.0;

  /// [batteryOutEff] with this battery's [roundTripEff].
  double get outEff =>
      batterySplitEfficiencyEnabled ? sqrt(roundTripEff) : roundTripEff;

  /// The part that may be used, kWh.
  double get usableKwh => capacityKwh * usablePct / 100;

  /// Usable kWh as the battery percent a monitor or the battery's app
  /// shows.
  int pctOf(double usable) => capacityKwh <= 0
      ? 0
      : (100 - usablePct + usable / capacityKwh * 100).round().clamp(0, 100);

  /// A monitor's percent as usable kWh (0 at or below the floor).
  double usableAt(int pct) =>
      ((pct - (100 - usablePct)) / 100 * capacityKwh).clamp(0.0, usableKwh);

  @override
  bool operator ==(Object other) =>
      other is Battery &&
      other.capacityKwh == capacityKwh &&
      other.usablePct == usablePct &&
      other.powerKw == powerKw &&
      other.chem == chem &&
      other.powerAssumed == powerAssumed &&
      other.roundTrip == roundTrip;

  @override
  int get hashCode => Object.hash(
      capacityKwh, usablePct, powerKw, chem, powerAssumed, roundTrip);
}

/// Of what goes into a home battery, the part that comes back out (round
/// trip, solar → battery → home). Not measured for the user's own
/// battery: the figure one manufacturer publishes, Tesla Powerwall 3,
/// "Solar to Battery to Grid Round Trip Efficiency 89%" (datasheet rev. 1,
/// 31 March 2023,
/// https://digitalassets.tesla.com/tesla-contents/image/upload/Powerwall_3_Datasheet_Rev-1_03312023.pdf).
/// The app says it is one manufacturer's figure. Every kWh that goes in
/// and comes back out of the battery in this file has it applied
/// ([batteryInEff] on the way in, [batteryOutEff] on the way out; together
/// this figure); so does every saving.
const kBatteryRoundTrip = 0.89;

/// The round trip of a battery without its own figure
/// ([kBatteryRoundTrip]); a battery's own is [Battery.roundTripEff].
double get batteryRoundTrip => kBatteryRoundTrip;

/// A-18, B5 (cluster gamma, [batterySplitEfficiencyEnabled]): the part of
/// the sun that ends up stored while charging. Off: 1 (the whole loss is
/// counted on the way out, [batteryOutEff]). On: the square root of
/// [kBatteryRoundTrip], half the loss each way (in and out together
/// still [kBatteryRoundTrip]), so the level is closer to what a battery
/// app shows.
double get batteryInEff =>
    batterySplitEfficiencyEnabled ? sqrt(batteryRoundTrip) : 1.0;

/// A-18, B5: the part of what is stored that comes out for the house.
/// Off: [kBatteryRoundTrip]; on: its square root ([batteryInEff]).
double get batteryOutEff => batterySplitEfficiencyEnabled
    ? sqrt(batteryRoundTrip)
    : batteryRoundTrip;

/// The estimate's step: half an hour.
const kBatterySlot = Duration(minutes: 30);

// Update 1, S6 (u1money): numbers that look alike but mean something
// else, kept apart on purpose:
// - 07:00 here ends the battery's night ("tot de ochtend"); 07:00–22:00
//   in core/sun_gain.dart ([kOrdinaryFromHour], [kOrdinaryUntilHour]) is
//   the "ordinary moment" a run is compared with. Moving one must not
//   move the other.
// - 23:00 here is where the house's night load starts; 22:00 there ends
//   the ordinary moment.
// - 36 h: a battery reading's life ([kBatteryLevelValidFor], shared with
//   off-grid [OffGrid.levelValidFor]); the 36 h of a stale background run
//   (feedback/diagnostics.dart) and the 30 h of weather packs and the
//   ahead message are freshness rules of their own.
// - 0,05 kWh: "bijna geen zon" for the battery (ui/today/battery_line.dart
//   kBatteryNoSunKwh) and the planner's "te weinig zon"
//   ([kTooLittleSunKwh]) are both "too little to show", decided apart.

/// OWN assumptions, said in the explanation (S.accuAannames; update 4): in the
/// evening and the early morning (07:00–23:00 without sun) the house takes
/// [houseLoadKw] with someone home (0.4 kW: fridge, light, standby); at
/// night (23:00–07:00) the base load without anyone up (0.25 kW).
///
/// R6-B (review 6, §1.15a): a heat pump ([DayPlan.heatingKw], from
/// [PlanContext.heatingLoadKw], already scaled by the month's heating
/// need: 0 in summer) counts after the sun too, in the evening and at
/// night: that is when it runs most.
const kBatteryNightFromHour = 23, kBatteryMorningHour = 7;

/// update 4 (#16): on a day the panels give nothing at all (marked under
/// snow, the polar night) the evening counts from this hour on the
/// town's clock. OWN ASSUMPTION, no source: about sunset in the winter
/// months such days fall in. Only the fallback since review (Dec 2026):
/// the evening starts where the forecast's daylight ends (the last step
/// with any irradiance, [_darkEveningUtc]); this hour only when the
/// forecast has none at all (the polar night).
const kBatteryDarkEveningHour = 17;

/// Review (Dec 2026): where a dark day's evening starts, UTC: the end of
/// the last weather step of [day] with any light (GHI > 0), so the north
/// and a Canadian winter (sunset well before 17:00) start the evening at
/// their own dusk; [kBatteryDarkEveningHour] when no step has light.
DateTime _darkEveningUtc(DateTime day, List<WeatherStep> steps) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  DateTime? last;
  for (final w in steps) {
    if (w.ghi <= 0 || w.startUtc.isBefore(from) || !w.startUtc.isBefore(to)) {
      continue;
    }
    final end = w.startUtc.add(w.duration);
    if (last == null || end.isAfter(last)) last = end;
  }
  return last ??
      placeDateUtc(day.year, day.month, day.day, kBatteryDarkEveningHour);
}

/// update 4 (#16): from this much sun beyond what the battery can take
/// (kW) while it is not full, the line says that part goes to the grid.
/// OWN CHOICE, no source: less is within the forecast's error, not worth
/// moving a run for.
const kBatteryExportMinKw = 0.3;

/// R6-B (review 6, §1.15c): "Genoeg tot de ochtend" only with margin: what
/// is left at midnight must cover this many times the night's use (an own
/// choice: the evening's use is an assumption). With less, the line gives
/// the hour, counted with the same margin.
const kBatteryMorningMargin = 1.25;

/// R6-B (review 6, §1.3): the starts of "a normal moment" for the saving
/// with a home battery: every half hour ([kBatterySlot]) from 07:00 up to
/// 22:00 ([kOrdinaryFromHour], [kOrdinaryUntilHour]), as [SunGain].
const kBatteryOrdinaryStep = kBatterySlot;

/// A run "uit je batterij" starts at the latest at this local hour by
/// default; the plan takes the hour before [kAwakeUntilHour] (7.4.1),
/// which is this hour with the usual waking hours
/// (an own choice: a machine that runs past midnight is no evening
/// advice).
const kBatteryRunLatestHour = 21;

/// A run counts as "uit je batterij" when the own sun (directly, or
/// through the battery with [kBatteryRoundTrip]) covers at least this
/// share of it.
const kBatteryRunMinShare = 0.9;

/// R3-B (review 6, §1.38, E-7): a long load next to the plan's runs that
/// takes the same surplus as the battery: the car in its advised window
/// (window × kW) and the boiler in its time switch's block. The battery's
/// sum counts it after the house and the runs, before the battery charges,
/// so car, boiler and battery are never promised the same sun.
class BatteryLoad {
  final DateTime fromUtc, toUtc;
  final double kw;

  /// update 4 (#16): the car (else the boiler), so the explanation names
  /// only what the home has.
  final bool car;
  const BatteryLoad(
      {required this.fromUtc,
      required this.toUtc,
      required this.kw,
      this.car = false});

  /// The average kW over [from]..[to].
  double drawKw(DateTime from, DateTime to) {
    final a = from.isAfter(fromUtc) ? from : fromUtc;
    final b = to.isBefore(toUtc) ? to : toUtc;
    final slot = to.difference(from).inSeconds;
    if (!b.isAfter(a) || slot <= 0) return 0;
    return kw * b.difference(a).inSeconds / slot;
  }
}

/// E14 (schaduw group): one half hour in which the sun had power left
/// after the house and the runs ([BatteryDay.spare]): its start (UTC),
/// that power (kW) and what the battery held at its start (usable kWh).
typedef BatterySpare = ({DateTime atUtc, double kw, double socKwh});

/// R3-B (review 6, §25.7, §6.9): the house as the user described it under
/// "Meer details", for the battery's sum. Empty: the app's own
/// assumptions ([houseLoadKw]).
class BatteryHouse {
  /// "Je huis gebruikt 's avonds ongeveer": what the house takes without
  /// sun between 07:00 and 23:00, kW, without the heat pump; null = the
  /// app's assumption ([houseLoadKw] with someone home, plus [deltaKw]).
  final double? eveningKw;

  /// The user's base load minus the app's ([Settings.houseDeltaKw]); the
  /// plans already carry it inside [DayPlan.heatingKw]. Here only to take
  /// it out again where [eveningKw] replaces it.
  final double deltaKw;
  const BatteryHouse({this.eveningKw, this.deltaKw = 0});

  static const none = BatteryHouse();

  /// The house in the evening without sun, kW, with [heatingKw] (the heat
  /// pump and [deltaKw], as the plan has it).
  double eveningWith(double heatingKw) => eveningKw == null
      ? houseLoadKw(someoneHome: true) + heatingKw
      : max(0.0, eveningKw! + heatingKw - deltaKw);

  /// The evening's and the night's use as the explanation says them, kW,
  /// without the heat pump.
  double get shownEveningKw =>
      eveningKw ?? houseLoadKw(someoneHome: true) + deltaKw;
  double get shownNightKw => houseLoadKw(someoneHome: false) + deltaKw;
}

/// Where the day's first state of charge comes from.
enum BatteryStart {
  /// The level the user read ("Hoe vol is hij nu?"), at most
  /// [kBatteryLevelValidFor] old.
  level,

  /// The estimate of the day before (a day of this outlook, or yesterday's
  /// forecast).
  carried,

  /// Nothing known: the app assumes it is empty at midnight (the safe
  /// side: it never promises more than the day's own sun).
  assumedEmpty,
}

/// A level read longer ago than this no longer counts (as off-grid).
const kBatteryLevelValidFor = Duration(hours: 36);

/// The home battery on one day: an estimate, every kWh labelled so.
class BatteryDay {
  /// The local date.
  final DateTime day;
  final Battery battery;

  /// Stored at local midnight, kWh (what is in the battery, after the
  /// loss on the way in; what comes out is [batteryOutEff] of it), and
  /// where that figure comes from.
  final double startKwh;
  final BatteryStart startFrom;

  /// The sun's surplus that went to the battery today, kWh, before the
  /// loss on the way in ([storedFromSunKwh] is what it stored).
  final double chargedKwh;

  /// The end of the last half hour the sun had power left for the battery;
  /// null when it had none all day.
  final DateTime? sunEndUtc;

  /// Stored at [sunEndUtc], kWh.
  final double sunsetKwh;

  /// The runs that do not fit in the sun but do in the evening "uit je
  /// batterij" ([PlannedRun.fromBattery]), in the order chosen: one after
  /// the other, from [sunEndUtc] on.
  final List<PlannedRun> runs;

  /// Per run of [runs], the kWh the battery gives it (with the round trip).
  final Map<String, double> runBatteryKwh;

  /// Per run of [runs], what counts as saved ([BatteryGain.savedKwh],
  /// R6-B: what it takes less from the grid than at an ordinary moment;
  /// often little, the battery had kept that sun anyway). What "Timer
  /// gezet" / "Aangezet" logs for it.
  final Map<String, double> runSavedKwh;

  /// The house's own use the battery covers after [sunEndUtc] until
  /// midnight, kWh (with the round trip).
  final double houseEveningKwh;

  /// When it runs empty after [sunEndUtc]; null when it lasts into the
  /// next morning ([untilMorning]) or never had anything.
  final DateTime? emptyAtUtc;

  /// Hours from [sunEndUtc] until it is empty (or 07:00 the next morning).
  final double eveningHours;

  /// It lasts until 07:00 the next morning.
  final bool untilMorning;

  /// What is still in it at 23:00 after the house and the battery runs,
  /// kWh with the round trip: what the car could take instead of the
  /// house at night (the same kWh, never on top). For the car card
  /// ("± X kWh uit je batterij").
  final double carFromBatteryKwh;

  /// Stored at the next midnight, kWh: the next day's [startKwh].
  final double endKwh;

  /// R6-B (review 6, §1.3): what a run saves with this battery: what the
  /// house takes less from the grid than with the run at an ordinary
  /// moment. [DayPlan.savedKwhOf] and the log use it instead of
  /// [SunGain], which knows no battery. Null on hand-made days (tests).
  final BatteryGain? gain;

  /// R3-B (review 6, §6.5): the end of the first half hour in which the
  /// sun had more left than the battery could take because it was full;
  /// null when it does not fill today. After it the sun's surplus goes to
  /// the grid: the best moment for a run.
  final DateTime? fullAtUtc;

  /// update 4 (#16): the start of the first half hour in which the sun
  /// had more left than the battery could take while it was NOT full (it
  /// charges slower than the roof gives: a plug-in battery of 0.8 kW);
  /// null when that does not happen before [fullAtUtc]. From then a part
  /// of the sun goes to the grid, so the moment of a run matters.
  final DateTime? exportsFromUtc;

  /// R3-B (§6.5): the sun plan's runs were moved to after [fullAtUtc]
  /// (core/day_inputs.dart), because that saves more by this file's sum.
  final bool movedAfterFull;

  /// R3-B (§1.38): what the car and the boiler took of the sun before the
  /// battery, kWh; 0 without them.
  final double loadsSunKwh;

  /// update 4 (#16): the car's part of [loadsSunKwh].
  final double loadsSunCarKwh;

  /// R3-B (§25.7): the house this day was counted with.
  final BatteryHouse house;

  /// Update 1, C24 (u1money): where the evening starts ([sunEndUtc], a
  /// later reading, or the end of the daylight on a day without sun to
  /// spare) and what is stored then, kWh; null/[sunsetKwh] on hand-made
  /// days.
  final DateTime? eveningFromUtc;
  final double eveningStoredKwh;

  /// Update 1, C24 (u1money): the level the user read today (its kWh and
  /// moment), when this day counts from it; the midnight figure
  /// ([startKwh]) then still comes from yesterday or is assumed empty.
  final ({double kwh, DateTime atUtc})? levelToday;

  /// With [levelToday]: where the midnight figure [startKwh] comes from
  /// ([BatteryStart.carried] or [BatteryStart.assumedEmpty]).
  final BatteryStart? midnightFrom;

  /// Ronde 8 (AF19): [levelToday] is a linked battery's live charge
  /// ([liveBatteryLevel]), not a level the user gave.
  final bool levelMeasured;

  /// E14 (schaduw group, `kExportLimitBattery`): each half hour in which
  /// the sun had power left after the house and the runs: its start, that
  /// power (kW), and what the battery held at its start (usable kWh).
  /// What [limitChargeStart] counts with; empty on hand-made days.
  final List<BatterySpare> spare;

  /// 7.6.2: the battery at each half-hour boundary of the day (UTC,
  /// usable kWh), as the estimate runs; empty on hand-made days.
  final List<(DateTime, double)> levels;

  const BatteryDay({
    required this.day,
    required this.battery,
    required this.startKwh,
    required this.startFrom,
    required this.chargedKwh,
    required this.sunEndUtc,
    required this.sunsetKwh,
    required this.runs,
    required this.runBatteryKwh,
    required this.runSavedKwh,
    required this.houseEveningKwh,
    required this.emptyAtUtc,
    required this.eveningHours,
    required this.untilMorning,
    required this.carFromBatteryKwh,
    required this.endKwh,
    this.gain,
    this.fullAtUtc,
    this.exportsFromUtc,
    this.movedAfterFull = false,
    this.loadsSunKwh = 0,
    this.loadsSunCarKwh = 0,
    this.house = BatteryHouse.none,
    this.eveningFromUtc,
    double? eveningStoredKwh,
    this.levelToday,
    this.midnightFrom,
    this.levelMeasured = false,
    this.spare = const [],
    this.levels = const [],
  }) : eveningStoredKwh = eveningStoredKwh ?? sunsetKwh;

  /// This day marked as planned after the battery is full.
  BatteryDay asMoved() => BatteryDay(
      day: day,
      battery: battery,
      startKwh: startKwh,
      startFrom: startFrom,
      chargedKwh: chargedKwh,
      sunEndUtc: sunEndUtc,
      sunsetKwh: sunsetKwh,
      runs: runs,
      runBatteryKwh: runBatteryKwh,
      runSavedKwh: runSavedKwh,
      houseEveningKwh: houseEveningKwh,
      emptyAtUtc: emptyAtUtc,
      eveningHours: eveningHours,
      untilMorning: untilMorning,
      carFromBatteryKwh: carFromBatteryKwh,
      endKwh: endKwh,
      gain: gain,
      fullAtUtc: fullAtUtc,
      exportsFromUtc: exportsFromUtc,
      movedAfterFull: true,
      loadsSunKwh: loadsSunKwh,
      loadsSunCarKwh: loadsSunCarKwh,
      house: house,
      eveningFromUtc: eveningFromUtc,
      eveningStoredKwh: eveningStoredKwh,
      levelToday: levelToday,
      midnightFrom: midnightFrom,
      levelMeasured: levelMeasured,
      spare: spare,
      levels: levels);

  /// Update 2 (u2msg, D2): this day without the battery runs of the
  /// appliances in [ids] (left alone today, "Vandaag niet"). The sums
  /// stay as they were (an estimate: the battery keeps a bit more for the
  /// evening then). Every other field as it is.
  BatteryDay withoutRuns(Set<String> ids) {
    if (!runs.any((r) => ids.contains(r.appliance.id))) return this;
    return BatteryDay(
        day: day,
        battery: battery,
        startKwh: startKwh,
        startFrom: startFrom,
        chargedKwh: chargedKwh,
        sunEndUtc: sunEndUtc,
        sunsetKwh: sunsetKwh,
        runs: [
          for (final r in runs)
            if (!ids.contains(r.appliance.id)) r
        ],
        runBatteryKwh: {
          for (final e in runBatteryKwh.entries)
            if (!ids.contains(e.key)) e.key: e.value
        },
        runSavedKwh: {
          for (final e in runSavedKwh.entries)
            if (!ids.contains(e.key)) e.key: e.value
        },
        houseEveningKwh: houseEveningKwh,
        emptyAtUtc: emptyAtUtc,
        eveningHours: eveningHours,
        untilMorning: untilMorning,
        carFromBatteryKwh: carFromBatteryKwh,
        endKwh: endKwh,
        gain: gain,
        fullAtUtc: fullAtUtc,
        exportsFromUtc: exportsFromUtc,
        movedAfterFull: movedAfterFull,
        loadsSunKwh: loadsSunKwh,
        loadsSunCarKwh: loadsSunCarKwh,
        house: house,
        eveningFromUtc: eveningFromUtc,
        eveningStoredKwh: eveningStoredKwh,
        levelToday: levelToday,
        midnightFrom: midnightFrom,
        levelMeasured: levelMeasured,
        spare: spare,
        levels: levels);
  }

  /// 7.6.2: the estimate's usable kWh at [t] (the last half-hour
  /// boundary at or before it); null outside the day's estimate.
  double? kwhAt(DateTime t) {
    if (levels.isEmpty || t.isBefore(levels.first.$1)) return null;
    if (t.isAfter(levels.last.$1.add(kBatterySlot))) return null;
    double? kwh;
    for (final (at, v) in levels) {
      if (at.isAfter(t)) break;
      kwh = v;
    }
    return kwh;
  }

  /// What comes out of it after the sun for the evening, kWh
  /// ([eveningStoredKwh] with the round trip; update 1, C24: a later
  /// reading counts, and a day without sun to spare has an evening too).
  double get eveningKwh => eveningStoredKwh * battery.outEff;

  /// What today's sun stored in it, kWh: [chargedKwh] after the loss on
  /// the way in ([batteryInEff]). What the texts say the sun puts in it
  /// (S.accuWhyLaden, S.accuNietVol): never more than the battery holds.
  /// Tester readyBy/battery (30 Nov 2026): with the loss split
  /// ([batterySplitEfficiencyEnabled]) [chargedKwh] read 9,5 kWh for a
  /// full 9 kWh battery.
  double get storedFromSunKwh => chargedKwh * battery.inEff;

  /// The run of [applianceId] "uit je batterij", or null.
  PlannedRun? runOf(String applianceId) {
    for (final r in runs) {
      if (r.appliance.id == applianceId) return r;
    }
    return null;
  }

  /// The kWh "via je batterij" today: what it gives the house and the
  /// battery runs after the sun, with the round trip.
  double get viaBatteryKwh =>
      houseEveningKwh + runBatteryKwh.values.fold(0.0, (a, b) => a + b);
}

/// One day for [planHomeBattery].
typedef BatteryDayInput = ({
  DateTime day,
  List<WeatherStep> steps,
  List<double> acKw,
  DayPlan plan,
  bool someoneHome,
  // Whether the user's own evening use counts (7.3.1): someone comes home
  // in the evening, also on a day nobody is home in the daytime. Only a
  // day away takes the empty house's base load in the evening.
  bool homeEvening,
});

/// What a run draws on average over [from]..[to], kW, in the planner's
/// load model ([planRunKwh]): its heavy part, then the rest of its kWh
/// spread over the rest of its program. An average over the half hour, so
/// a short heavy part (the washer's 12 minutes) is never missed.
double _drawKw(PlannedRun r, DateTime from, DateTime to) {
  final a = r.appliance;
  final kwh = planRunKwh(a);
  final program = a.programDuration.inSeconds;
  final slot = to.difference(from).inSeconds;
  if (program <= 0 || slot <= 0 || !(kwh > 0)) return 0;
  final peak = min(a.peakDuration.inSeconds, program);
  final peakKwh = min(a.peakKw * peak / 3600, kwh);
  // Seconds of [lo, hi) (after the run's start) inside the slot.
  final s0 = from.difference(r.startUtc).inSeconds;
  final s1 = to.difference(r.startUtc).inSeconds;
  double overlap(int lo, int hi) =>
      max(0, min(hi, s1) - max(lo, s0)).toDouble();
  final double got;
  if (peak >= program || peak <= 0) {
    got = kwh * overlap(0, program) / program;
  } else {
    got = peakKwh * overlap(0, peak) / peak +
        (kwh - peakKwh) * overlap(peak, program) / (program - peak);
  }
  return got / (slot / 3600);
}

class _Sim {
  double soc;
  double charged = 0;
  DateTime? sunEnd;
  double sunsetSoc = 0;
  double house = 0;
  double at23 = -1;
  DateTime? emptyAt;
  final Map<PlannedRun, double> own = {};
  final Map<PlannedRun, double> fromBattery = {};

  /// R6-B (§1.3): what the house and the runs take from the grid, kWh,
  /// from midnight until 07:00 the next morning.
  double grid = 0;

  /// R3-B: [BatteryDay.fullAtUtc], [BatteryDay.loadsSunKwh].
  DateTime? fullAt;
  double loadsSun = 0;
  double loadsSunCar = 0;

  /// update 4 (#16): [BatteryDay.exportsFromUtc].
  DateTime? exportsFrom;

  /// E14: [BatteryDay.spare].
  final List<BatterySpare> spare = [];

  /// Update 1, C24 (u1money): the end of the last half hour the panels
  /// gave anything; the level read today and what it held then; the
  /// battery at every slot boundary (UTC, usable kWh).
  DateTime? lightEnd;
  DateTime? levelAt;
  double levelSoc = 0;
  final List<(DateTime, double)> marks = [];

  /// update 4 (#16): [kBatteryDarkEveningHour] of the day, UTC: where
  /// the evening starts when the panels gave nothing all day.
  DateTime? darkEvening;

  /// Update 2 (u2money, D68): what the battery gave the house (run null)
  /// and each run "uit je batterij", per half hour (its end, UTC), so the
  /// evening's lines count from the evening's own start ([evening]).
  final List<(DateTime, PlannedRun?, double)> drains = [];
  _Sim(this.soc);

  /// What the battery gave [run] (null: the house) in the half hours that
  /// end after [from], kWh. A reading inside a half hour counts only the
  /// part after it already ([_simulate]).
  double drainedAfter(DateTime from, [PlannedRun? run]) {
    var sum = 0.0;
    for (final (end, r, kwh) in drains) {
      if (r == run && end.isAfter(from)) sum += kwh;
    }
    return sum;
  }

  /// The battery at the slot boundary [t] (the last one before it).
  double socAt(DateTime t) {
    var v = soc;
    for (final (at, s) in marks.reversed) {
      v = s;
      if (!at.isAfter(t)) break;
    }
    return v;
  }

  /// Update 1, C24 (u1money): where the evening starts, and what is in
  /// the battery then: the end of the sun ([sunEnd]), on a day without
  /// sun to spare the end of the daylight ([lightEnd]), or a level read
  /// later than that (the reading is newer than the estimate).
  ///
  /// Update 2 (u2money, low of dim. 11): the later of the two ends, so
  /// one half hour of spare sun in the morning no longer starts the
  /// evening at 11:00 (before hours of afternoon use): the battery as it
  /// is then ([socAt]). A reading at that very moment counts (it is what
  /// the user saw).
  ({DateTime at, double kwh})? get evening {
    final se = sunEnd, le = lightEnd;
    DateTime? at = se == null
        ? le
        : (le != null && le.isAfter(se) ? le : se);
    var kwh = at == null ? 0.0 : (at == se ? sunsetSoc : socAt(at));
    final l = levelAt;
    // update 4 (#16): no sun and no light at all (panels under snow, the
    // polar night): a reading in the morning is not the evening. The
    // evening starts at [darkEvening], with what is left by then.
    final dark = darkEvening;
    if (at == null && l != null && dark != null && l.isBefore(dark)) {
      return (at: dark, kwh: socAt(dark));
    }
    // a25fix3 (battery-2): the same without a reading: a battery carried
    // from yesterday into a day without any sun still has its evening.
    // Before, the evening line was missing there (and only there).
    if (at == null && l == null && dark != null) {
      final kwh = socAt(dark);
      if (kwh > 1e-6) return (at: dark, kwh: kwh);
    }
    if (l != null && (at == null || !l.isBefore(at))) {
      at = l;
      kwh = levelSoc;
    }
    return at == null ? null : (at: at, kwh: kwh);
  }
}

/// Half an hour after half an hour from local midnight of [day] to the
/// next, in UTC (a 23- or 25-hour day has 46 or 50).
List<DateTime> _slots(DateTime day) {
  final from = placeDateUtc(day.year, day.month, day.day);
  final to = placeDateUtc(day.year, day.month, day.day + 1);
  return [
    for (var t = from; t.isBefore(to); t = t.add(kBatterySlot)) t,
  ];
}

/// The house's own use at [mid] (UTC) with [ac] kW from the roof. A heat
/// pump's [heatingKw] counts in the sun and after it (R6-B, §1.15a).
double _houseKw(DateTime mid, double ac, bool someoneHome, double heatingKw,
    [BatteryHouse house = BatteryHouse.none, bool? homeEvening]) {
  if (ac > 0.01) {
    return baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw);
  }
  final h = placeFields(mid).hour;
  // a25fix3 (battery-5): on a day nobody is home (the away period) the
  // evening takes the base load of an empty house, as the night does;
  // the user's own evening use is for the days someone is home.
  // 7.3.1: a day someone comes home (from 17:00, say) is an empty house
  // in the daytime but takes the user's own use in the evening.
  return (homeEvening ?? someoneHome) && h >= kBatteryMorningHour && h < kBatteryNightFromHour
      ? house.eveningWith(heatingKw)
      : houseLoadKw(someoneHome: false) + heatingKw;
}

/// The house's use in the night after the day (midnight to 07:00), kW:
/// the night's base load and a heat pump's [heatingKw].
double _nightKw(double heatingKw) =>
    houseLoadKw(someoneHome: false) + heatingKw;

_Sim _simulate(
  Battery b,
  BatteryDayInput d,
  double startKwh, {
  List<PlannedRun> extra = const [],
  ({double kwh, DateTime atUtc})? level,
  List<PlannedRun>? planRuns,
  List<BatteryLoad> loads = const [],
  BatteryHouse house = BatteryHouse.none,
}) {
  final house_ = house;
  final sunRuns = planRuns ?? d.plan.runs;
  final cap = b.usableKwh;
  final sim = _Sim(startKwh.clamp(0.0, cap))
    ..darkEvening = _darkEveningUtc(d.day, d.steps);
  final index = StepIndex(d.steps);
  final hSlot = kBatterySlot.inMinutes / 60.0;
  final slots = _slots(d.day);
  final night = placeDateUtc(d.day.year, d.day.month, d.day.day, kBatteryNightFromHour);
  for (final t in slots) {
    final end = t.add(kBatterySlot);
    sim.marks.add((t, sim.soc));
    // Update 1 (u1money, low of dim 4): a level read inside this half
    // hour counts from its moment: only the part of the slot after it
    // changes the battery ([h] below).
    var h = hSlot;
    if (level != null &&
        !level.atUtc.isBefore(t) &&
        level.atUtc.isBefore(end)) {
      sim.soc = level.kwh.clamp(0.0, cap);
      sim.levelAt = level.atUtc;
      sim.levelSoc = sim.soc;
      h = hSlot * end.difference(level.atUtc).inSeconds /
          kBatterySlot.inSeconds;
    }
    if (sim.at23 < 0 && !t.isBefore(night)) {
      sim.at23 = sim.soc * b.outEff;
    }
    final mid = t.add(kBatterySlot ~/ 2);
    final i = index.indexOf(mid);
    final raw = i < 0 || i >= d.acKw.length ? 0.0 : d.acKw[i];
    final ac = raw.isFinite ? max(0.0, raw) : 0.0;
    if (ac > 0.01) sim.lightEnd = end;
    final house =
        _houseKw(mid, ac, d.someoneHome, d.plan.heatingKw, house_,
            d.homeEvening);
    // The sun goes to the house first, then the sun plan's runs, then the
    // runs from the battery; what is left charges the battery.
    var left = ac;
    final houseSun = min(left, house);
    left -= houseSun;
    final houseShort = house - houseSun;
    final runsKw = sunRuns.fold(0.0, (a, r) => a + _drawKw(r, t, end));
    // R3-B (§1.38): the car and the boiler after the runs, before the
    // battery; what the sun does not give them comes from the battery
    // like the house's use (the careful side for the evening), then from
    // the grid.
    final loadsKw = loads.fold(0.0, (a, l) => a + l.drawKw(t, end));
    final runsSun = min(left, runsKw);
    final loadsSun = min(left - runsSun, loadsKw);
    sim.loadsSun += loadsSun * h;
    if (loadsKw > 0) {
      final carKw = loads.fold(
          0.0, (a, l) => l.car ? a + l.drawKw(t, end) : a);
      sim.loadsSunCar += loadsSun * h * carKw / loadsKw;
    }
    final planKw = runsKw + loadsKw;
    final planSun = runsSun + loadsSun;
    left -= planSun;
    final planShort = planKw - planSun;
    final short = <PlannedRun, double>{};
    for (final r in extra) {
      final kw = _drawKw(r, t, end);
      if (kw <= 0) continue;
      final sun = min(left, kw);
      left -= sun;
      short[r] = kw - sun;
      sim.own[r] = (sim.own[r] ?? 0) + sun * h;
    }
    if (left > 1e-9) {
      // The sun still has power left: the evening has not begun (a cloud
      // in the afternoon is no evening).
      sim.sunEnd = end;
      sim.emptyAt = null;
      sim.house = 0;
      sim.spare.add((atUtc: t, kw: left, socKwh: sim.soc));
      // A-18, B5: what the sun puts in, before the charging loss.
      final kw = h <= 0
          ? 0.0
          : min(left, min(b.powerKw, (cap - sim.soc) / h / b.inEff));
      if (kw > 0) {
        sim.soc = min(cap, sim.soc + kw * h * b.inEff);
        sim.charged += kw * h;
      }
      // R3-B (§6.5): full, and the sun still has more: from here it goes
      // to the grid.
      if (sim.fullAt == null &&
          cap > 0 &&
          sim.soc >= cap - 1e-6 &&
          left - max(0.0, kw) > 0.05) {
        sim.fullAt = end;
      }
      // update 4 (#16): not full, yet sun to spare after charging at
      // full power: the battery is the limit, the rest goes to the grid.
      if (sim.exportsFrom == null &&
          sim.fullAt == null &&
          h > 0 &&
          sim.soc < cap - 1e-6 &&
          left - max(0.0, kw) >= kBatteryExportMinKw) {
        sim.exportsFrom = t;
      }
      sim.sunsetSoc = sim.soc;
      continue;
    }
    final need =
        houseShort + planShort + short.values.fold(0.0, (a, v) => a + v);
    if (need <= 0) continue;
    final give = h <= 0
        ? 0.0
        : min(need, min(b.powerKw, sim.soc * b.outEff / h));
    sim.grid += (need - max(0.0, give)) * h;
    if (give <= 0) {
      if (sim.sunEnd != null && sim.emptyAt == null && sim.soc <= 1e-6) {
        sim.emptyAt = t;
      }
      continue;
    }
    sim.soc = max(0.0, sim.soc - give * h / b.outEff);
    // The battery covers the house first, then the plan's runs, then the
    // runs from the battery in their order.
    final toHouse = min(give, houseShort);
    if (sim.sunEnd != null) sim.house += toHouse * h;
    if (toHouse > 0) sim.drains.add((end, null, toHouse * h));
    var rest = give - toHouse - min(give - toHouse, planShort);
    for (final r in extra) {
      final s = short[r];
      if (s == null) continue;
      final got = min(rest, s);
      rest -= got;
      sim.own[r] = (sim.own[r] ?? 0) + got * h;
      sim.fromBattery[r] = (sim.fromBattery[r] ?? 0) + got * h;
      if (got > 0) sim.drains.add((end, r, got * h));
    }
    if (sim.sunEnd != null && sim.emptyAt == null && sim.soc <= 1e-6) {
      sim.emptyAt = end;
    }
  }
  if (sim.at23 < 0) sim.at23 = sim.soc * b.outEff;
  if (slots.isNotEmpty) sim.marks.add((slots.last.add(kBatterySlot), sim.soc));
  // R6-B (§1.3): the night after the day, to 07:00, without sun: the
  // house (and what is left of a late run) on what the battery still
  // has, the rest from the grid. What is left at 07:00 counts for
  // nothing (the cautious side: the next sun may fill it anyway).
  final midnight = placeDateUtc(d.day.year, d.day.month, d.day.day + 1);
  final morning = placeDateUtc(d.day.year, d.day.month, d.day.day + 1, kBatteryMorningHour);
  final nightH = morning.difference(midnight).inMinutes / 60.0;
  if (nightH > 0) {
    final kw = _nightKw(d.plan.heatingKw) +
        [...sunRuns, ...extra]
            .fold(0.0, (a, r) => a + _drawKw(r, midnight, morning)) +
        loads.fold(0.0, (a, l) => a + l.drawKw(midnight, morning));
    final give = min(sim.soc * b.outEff, min(kw, b.powerKw) * nightH);
    sim.grid += kw * nightH - give;
  }
  return sim;
}

/// R6-B (review 6, §1.3, E-1): the honest saving of a run with a home
/// battery of a known size. [SunGain] counts the extra own sun compared
/// with an ordinary moment; with a battery that run would have had own
/// sun in the evening too, out of the battery. So here: what the house
/// takes from the grid (midnight to 07:00 the next morning, the half-hour
/// reckoning of this file) with the run at an ordinary moment (the mean
/// over every half hour from 07:00 to 22:00), minus the same with the run
/// at its start. Never below 0, never more than the run uses. On a day
/// the battery does not fill and lasts the night this is about the
/// battery's loss; on a day it fills, what would have gone to the grid.
class BatteryGain {
  final Battery battery;
  final BatteryDayInput input;
  final double startKwh;
  final ({double kwh, DateTime atUtc})? level;

  /// The runs "uit je batterij" of the day ([BatteryDay.runs]).
  final List<PlannedRun> batteryRuns;

  /// R3-B: the car and the boiler, and the house, as the day's sum.
  final List<BatteryLoad> loads;
  final BatteryHouse house;
  final Map<String, Appliance> _byId;
  final Map<(String, int), double> _saved = {};

  BatteryGain({
    required this.battery,
    required this.input,
    required this.startKwh,
    required this.batteryRuns,
    this.level,
    this.loads = const [],
    this.house = BatteryHouse.none,
    Map<String, Appliance> appliances = const {},
  }) : _byId = {
          ...appliances,
          for (final r in input.plan.runs) r.appliance.id: r.appliance,
          for (final r in batteryRuns) r.appliance.id: r.appliance,
        };

  double _grid(List<PlannedRun> sun, List<PlannedRun> extra) =>
      _simulate(battery, input, startKwh,
              extra: extra,
              level: level,
              planRuns: sun,
              loads: loads,
              house: house)
          .grid;

  /// What a run of [applianceId] from [startUtc] saves, kWh; 0 for an
  /// appliance this day does not know.
  double savedKwh(String applianceId, DateTime startUtc) {
    final a = _byId[applianceId];
    if (a == null) return 0;
    return _saved.putIfAbsent((applianceId, startUtc.millisecondsSinceEpoch),
        () {
      final kwh = planRunKwh(a);
      if (!(kwh > 0)) return 0.0;
      final sun = [
        for (final r in input.plan.runs)
          if (r.appliance.id != applianceId) r,
      ];
      final extra = [
        for (final r in batteryRuns)
          if (r.appliance.id != applianceId) r,
      ];
      double at(DateTime t) =>
          _grid([...sun, PlannedRun(appliance: a, startUtc: t)], extra);
      final day = input.day;
      final from = placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
      final until = placeDateUtc(day.year, day.month, day.day, kOrdinaryUntilHour);
      var sum = 0.0;
      var n = 0;
      for (var t = from; t.isBefore(until); t = t.add(kBatteryOrdinaryStep)) {
        sum += at(t);
        n++;
      }
      if (n == 0) return 0.0;
      return (sum / n - at(startUtc)).clamp(0.0, kwh);
    });
  }
}

/// [t] rounded up to the next half hour of [day]'s slots ([_slots]).
/// Update 1 (u1money, low of dim 4): counted from the local midnight, not
/// from the UTC epoch, so a zone with a :45 offset (Nepal) keeps the
/// local :00/:30 the slots use.
DateTime _upToSlot(DateTime t, DateTime day) {
  final ms = kBatterySlot.inMilliseconds;
  final from = placeDateUtc(day.year, day.month, day.day)
      .millisecondsSinceEpoch;
  final v = t.millisecondsSinceEpoch - from;
  final up = (v + ms - 1) ~/ ms * ms;
  return DateTime.fromMillisecondsSinceEpoch(from + up, isUtc: true);
}

/// The chosen appliances of [plan] that the sun has no room for today,
/// in their order: those may go "uit je batterij". Only on a day with a
/// sunny window ([DayPlan.skipped] is empty otherwise); never what the
/// off-grid battery or inverter left out.
///
/// The same as [DayPlan.noRoomInSun]: what Today shows a row "uit je
/// batterij" for. Logic cycle 2, round 5: an appliance left out because
/// nobody is home ([SkipReason.notHome], the dryer) was planned from the
/// battery at the end of the sun, with nobody home to start it; Today
/// never showed that run, but the battery line counted its kWh, so the
/// evening looked shorter than it is.
List<String> batteryCandidates(DayPlan plan) => plan.noRoomInSun;

/// One day of the home battery, from [startKwh] at local midnight.
/// [appliances]: the chosen appliances by id (to place the runs that did
/// not fit in the sun). [level]: a level the user read today, set at
/// its moment. [quiet]: "Niet 's nachts plannen" ([QuietHours]): no run
/// "uit je batterij" touches those hours (logic cycle 2, round 4: a
/// dryer from 21:00 ran into the quiet hours from 22:00).
BatteryDay simulateBatteryDay(
  Battery b,
  BatteryDayInput d, {
  required double startKwh,
  required BatteryStart startFrom,
  Map<String, Appliance> appliances = const {},
  ({double kwh, DateTime atUtc})? level,
  List<BatteryLoad> loads = const [],
  BatteryHouse house = BatteryHouse.none,
  QuietHours? quiet,
  BatteryStart? midnightFrom,
  DateTime? nowUtc,
  bool levelMeasured = false,
  DateTime? homeFromUtc,
}) {
  final first =
      _simulate(b, d, startKwh, level: level, loads: loads, house: house);
  final runs = <PlannedRun>[];
  final sunEnd = first.sunEnd;
  if (sunEnd != null && d.plan.windowStartUtc != null) {
    final day = d.day;
    final latest = placeDateUtc(
        day.year, day.month, day.day, min(kAwakeUntilHour - 1, 23));
    var next = sunEnd;
    final done = d.plan.doneByUtc;
    if (done != null && done.isAfter(next)) next = done;
    next = _upToSlot(next, day);
    if (next.isAfter(latest)) next = latest;
    // a25fix3 (battery-3): today a run "uit je batterij" never starts in
    // the past: from the next half hour after [nowUtc] on, up to
    // [kBatteryRunLatestHour]. Before, at 20:30 the row still said
    // "vanaf 17:00" and "Aangezet" logged 17:00.
    if (nowUtc != null) {
      final fromNow = _upToSlot(nowUtc, day);
      if (fromNow.isAfter(next)) next = fromNow;
    }
    // The washing machine first, then the dryer: wet laundry waits at most
    // [kMaxWetLaundryWait].
    int rank(String id) => switch (id) {
          'wasmachine' => 0,
          'wasdroger' => 1,
          _ => 2,
        };
    final ids = batteryCandidates(d.plan);
    final order = [
      for (var k = 0; k < 3; k++)
        for (final id in ids)
          if (rank(id) == k) id,
    ];
    for (final id in order) {
      final a = appliances[id];
      if (a == null) continue;
      final kwh = planRunKwh(a);
      if (!(kwh > 0)) continue;
      var at = next;
      // Started by hand, or only with someone at home: from the homecoming.
      if (homeFromUtc != null &&
          (a.needsSomeoneHome || a.timerKind == TimerKind.none) &&
          homeFromUtc.isAfter(at)) {
        at = _upToSlot(homeFromUtc, day);
      }
      RunRoom? room;
      if (a.id == Appliance.dryer.id) {
        final wash = [...d.plan.runs, ...runs]
            .where((r) => r.appliance.id == Appliance.washer.id)
            .firstOrNull;
        if (wash == null) {
          // No wash today, though it was asked for: nothing to dry.
          if (ids.contains(Appliance.washer.id)) continue;
        } else {
          final ready = washerDoneAt(wash);
          if (ready.isAfter(at)) at = ready;
          if (at.isAfter(ready.add(kMaxWetLaundryWait))) continue;
          room = (fromUtc: at, untilUtc: at, notBeforeUtc: ready);
        }
      }
      if (at.isAfter(latest)) continue;
      final run = PlannedRun(
          appliance: a, startUtc: at, fromBattery: true, room: room);
      // Not in them: this appliance gets no run "uit je batterij" (a
      // shorter one after it may still fit before them). Its timer's step
      // and its own end time count, as in the sun.
      if (runTouchesQuiet(quiet, a, at) ||
          runTouchesQuiet(d.plan.quiet, a, at) ||
          pastReadyBy(a, at)) {
        continue;
      }
      // P057-0 (honderd perspectieven): a run that needs someone awake
      // (the dryer) ends by 22:00 on the town's clock, as in the price
      // plan ([kAwakeUntilHour]) and the FAQ ("tussen 07:00 en 22:00").
      // Before, a dryer from 21:00 ran until 23:30.
      if (a.needsSomeoneHome) {
        final e = placeFields(run.endUtc);
        if (!sameDate(e, day) ||
            e.hour * 60 + e.minute > kAwakeUntilHour * 60) {
          continue;
        }
      }
      final sim = _simulate(b, d, startKwh,
          extra: [...runs, run], level: level, loads: loads, house: house);
      final own = sim.own[run] ?? 0;
      final fromB = sim.fromBattery[run] ?? 0;
      if (own >= kBatteryRunMinShare * kwh && fromB > 0) {
        runs.add(run);
        next = _upToSlot(run.endUtc, day);
      }
    }
  }
  final sim = runs.isEmpty
      ? first
      : _simulate(b, d, startKwh,
          extra: runs, level: level, loads: loads, house: house);
  // R6-B (§1.3): one rule for every run of the day, in the sun or from
  // the battery: what it takes less from the grid than at an ordinary
  // moment.
  final gain = BatteryGain(
      battery: b,
      input: d,
      startKwh: startKwh,
      batteryRuns: List.unmodifiable(runs),
      level: level,
      loads: loads,
      house: house,
      appliances: appliances);
  // How long it lasts after the sun: until empty, or on at the night's
  // base load into the next morning (07:00).
  //
  // Update 1, C24 (u1money): from the start of the evening ([_Sim.evening]):
  // the end of the sun, or a later reading (a level read at 19:00 is
  // newer than the estimate of 16:00), or on a day with no sun to spare
  // the end of the daylight; so a grey day with a full battery gets its
  // evening line too.
  final eve = sim.evening;
  DateTime? emptyAt = sim.emptyAt;
  if (eve != null && eve.at != sim.sunEnd) {
    // The first slot boundary after the evening's start at which it is
    // empty.
    emptyAt = null;
    for (final (at, kwh) in sim.marks) {
      if (at.isAfter(eve.at) && kwh <= 1e-6) {
        emptyAt = at;
        break;
      }
    }
  }
  var hours = 0.0;
  var untilMorning = false;
  if (eve != null && eve.kwh > 1e-6) {
    if (emptyAt != null) {
      hours = emptyAt.difference(eve.at).inMinutes / 60.0;
    } else {
      final midnight =
          placeDateUtc(d.day.year, d.day.month, d.day.day + 1);
      final morning = placeDateUtc(d.day.year, d.day.month, d.day.day + 1, kBatteryMorningHour);
      // R6-B (§1.15): the night's use with the heat pump, and "tot de
      // ochtend" only with margin ([kBatteryMorningMargin]).
      // a25fix3 (battery-4): per half hour, with the loads (the boiler
      // heating at night) and the runs between midnight and 07:00, as
      // [_simulate]'s grid count has them.
      final toMorning = morning.difference(midnight).inMinutes / 60.0;
      final nightRuns = [...d.plan.runs, ...runs];
      var budget = sim.soc * b.outEff / kBatteryMorningMargin;
      var more = 0.0;
      for (var t = midnight; t.isBefore(morning); t = t.add(kBatterySlot)) {
        final end = t.add(kBatterySlot).isAfter(morning)
            ? morning
            : t.add(kBatterySlot);
        final h = end.difference(t).inSeconds / 3600;
        final kw = min(
            b.powerKw,
            _nightKw(d.plan.heatingKw) +
                nightRuns.fold(0.0, (a, r) => a + _drawKw(r, t, end)) +
                loads.fold(0.0, (a, l) => a + l.drawKw(t, end)));
        if (kw <= 0) {
          more += h;
          continue;
        }
        if (budget >= kw * h) {
          budget -= kw * h;
          more += h;
        } else {
          more += budget / kw;
          budget = 0;
          break;
        }
      }
      untilMorning = more >= toMorning - 1e-9;
      final extraH = min(more, toMorning);
      hours = midnight.difference(eve.at).inMinutes / 60.0 + extraH;
      if (!untilMorning) {
        emptyAt = midnight.add(Duration(minutes: (extraH * 60).round()));
      }
    }
  }
  return BatteryDay(
    day: d.day,
    battery: b,
    startKwh: startKwh.clamp(0.0, b.usableKwh),
    startFrom: startFrom,
    chargedKwh: sim.charged,
    sunEndUtc: sim.sunEnd,
    sunsetKwh: sim.sunsetSoc,
    runs: List.unmodifiable(runs),
    // Update 2 (u2money, D68): from the evening's start, as the amount
    // above them counts (a reading at 22:00 already holds what went
    // before it).
    runBatteryKwh: {
      for (final r in runs)
        r.appliance.id: eve == null
            ? sim.fromBattery[r] ?? 0
            : sim.drainedAfter(eve.at, r),
    },
    runSavedKwh: {
      for (final r in runs)
        // As [DayPlan.savedKwhOf]: nothing on a plan without [SunGain].
        r.appliance.id: d.plan.gain == null
            ? 0.0
            : gain.savedKwh(r.appliance.id, r.startUtc),
    },
    houseEveningKwh: eve == null ? sim.house : sim.drainedAfter(eve.at),
    emptyAtUtc: untilMorning || eve == null || eve.kwh <= 1e-6 ? null : emptyAt,
    eveningHours: hours,
    untilMorning: untilMorning,
    carFromBatteryKwh: max(0.0, sim.at23),
    endKwh: sim.soc,
    eveningFromUtc: eve?.at,
    eveningStoredKwh: eve?.kwh ?? 0,
    levelToday: level,
    midnightFrom: midnightFrom,
    levelMeasured: level != null && levelMeasured,
    gain: gain,
    fullAtUtc: sim.fullAt,
    // Core batch (P004-1): not on an assumed power.
    exportsFromUtc: b.powerAssumed ? null : sim.exportsFrom,
    loadsSunKwh: sim.loadsSun,
    loadsSunCarKwh: sim.loadsSunCar,
    house: house,
    spare: List.unmodifiable(sim.spare),
    levels: List.unmodifiable(sim.marks),
  );
}

/// R3-B (§6.5): the plan's runs move to after the battery is full only
/// when that saves at least this much more, kWh (an own choice: below it
/// the difference is smaller than the estimate is sure of).
const kBatteryMoveMinKwh = 0.1;

/// What the sun plan's runs save together on [day] ([BatteryGain]).
double _planSaved(BatteryDay day, DayPlan plan) {
  final g = day.gain;
  if (g == null) return 0;
  return plan.runs
      .fold(0.0, (a, r) => a + g.savedKwh(r.appliance.id, r.startUtc));
}

/// [d] with its sun plan's runs moved, all by the same time, so that the
/// first starts when the battery is full ([BatteryDay.fullAtUtc] of
/// [est]); null when it does not fill, the first run starts after it
/// anyway, a run is tied to the moment someone comes home
/// ([DayPlan.anchoredRun]), or the moved runs no longer end before the
/// plan was done ([DayPlan.doneByUtc]).
BatteryDayInput? _movedAfterFull(BatteryDayInput d, BatteryDay est) {
  final full = est.fullAtUtc;
  final plan = d.plan;
  final doneBy = plan.doneByUtc;
  if (full == null ||
      doneBy == null ||
      plan.runs.isEmpty ||
      plan.gain == null ||
      plan.anchoredRun != null) {
    return null;
  }
  var first = plan.runs.first.startUtc;
  for (final r in plan.runs) {
    if (r.startUtc.isBefore(first)) first = r.startUtc;
  }
  final shift = _upToSlot(full, d.day).difference(first);
  if (shift <= Duration.zero) return null;
  final runs = [
    for (final r in plan.runs)
      () {
        final at = r.startUtc.add(shift);
        final wet = r.room?.notBeforeUtc;
        // The dryer still waits for its laundry, moved by the same time.
        return PlannedRun(
            appliance: r.appliance,
            startUtc: at,
            room: wet == null
                ? null
                : (fromUtc: at, untilUtc: at, notBeforeUtc: wet.add(shift)));
      }(),
  ];
  if (runs.any((r) => r.endUtc.isAfter(doneBy))) return null;
  // A-15 (kReadyBy): never past an appliance's own end time.
  if (runs.any((r) => pastReadyBy(r.appliance, r.startUtc))) return null;
  // Nor into the hours the plan keeps free (asleep, or "rather no power"
  // today).
  if (runs.any((r) => runTouchesQuiet(plan.quiet, r.appliance, r.startUtc))) {
    return null;
  }
  return (
    day: d.day,
    steps: d.steps,
    acKw: d.acKw,
    plan: plan.withRuns(runs),
    someoneHome: d.someoneHome,
    homeEvening: d.homeEvening,
  );
}

/// The level the user read ([pct] of the whole battery at [atUtc]) as
/// stored kWh, or null when there is none or it is older than
/// [kBatteryLevelValidFor] at [nowUtc].
({double kwh, DateTime atUtc})? batteryLevel(Battery b, int? pct,
    DateTime? atUtc, DateTime nowUtc) {
  if (pct == null || atUtc == null) return null;
  final age = nowUtc.difference(atUtc);
  if (age.isNegative || age > kBatteryLevelValidFor) return null;
  return (kwh: b.usableAt(pct), atUtc: atUtc);
}

/// Ronde 8 (AF19): the linked home battery's newest live reading, as the
/// app's live service holds it (devices/live_service.dart sets this);
/// none by default (no link, a background run, a test).
LiveReading? Function() liveHomeBatteryReading = _noLiveReading;
LiveReading? _noLiveReading() => null;

/// Ronde 8 (AF19): a linked battery's live charge in [r] as the start
/// level of the estimate ([BatteryStart.level]): stored kWh of [b] and
/// the reading's moment. Only when [r] is fresh at [nowUtc]
/// ([LiveReading.freshAt], the same bound the advice to charge from the
/// grid uses, measuredMidnightKwh on Today) and says a charge; else null (the
/// estimate starts as before).
({double kwh, DateTime atUtc})? liveBatteryLevel(
    Battery b, LiveReading? r, DateTime nowUtc) {
  final soc = r?.batterySocPct;
  if (r == null || soc == null || !soc.isFinite || !r.freshAt(nowUtc)) {
    return null;
  }
  return (kwh: b.usableAt(soc.round().clamp(0, 100)), atUtc: r.at);
}

/// The home battery over [days] (today first, then the coming days):
/// each day starts with what the day before left ([BatteryStart.carried]).
/// Today starts from the user's level when it is fresh ([level]), else
/// from [yesterday]'s estimate (from empty), else empty
/// ([BatteryStart.assumedEmpty]). A day without a forecast ends the
/// reckoning: it and the days after it get null.
List<BatteryDay?> planHomeBattery(
  Battery b,
  List<BatteryDayInput> days, {
  Map<String, Appliance> appliances = const {},
  ({double kwh, DateTime atUtc})? level,
  BatteryDayInput? yesterday,
  List<BatteryLoad> Function(BatteryDayInput day)? loadsOf,
  BatteryHouse house = BatteryHouse.none,
  bool moveAfterFull = false,
  QuietHours? quiet,
  DateTime? nowUtc,
  bool levelMeasured = false,
  DateTime? Function(BatteryDayInput day)? homeFromOf,
}) {
  final out = <BatteryDay?>[];
  if (days.isEmpty) return out;
  var start = 0.0;
  var from = BatteryStart.assumedEmpty;
  ({double kwh, DateTime atUtc})? todayLevel;
  BatteryStart? midnightFrom;
  final todayStart = placeDateUtc(days.first.day.year, days.first.day.month, days.first.day.day);
  // From a reading to [until] at the night's base load (the careful side).
  // SLOT-LOGICA (backlog L8): with the heat pump of [of]'s plan
  // ([DayPlan.heatPumpKw]; [BatteryHouse.shownNightKw] is the house
  // without it), as the sum of the night itself counts it ([_nightKw]).
  // Before, a reading from yesterday evening kept a little too much in a
  // cold night.
  //
  // Update 2 (u2money, low of dim. 11): per half hour with the house as
  // the day's own reckoning has it ([_houseKw] without sun): the evening's
  // use from 07:00 to 23:00, the night's after. The night's base load all
  // the way kept too much from a reading at 18:00.
  double decayed(({double kwh, DateTime atUtc}) l, DateTime until,
      BatteryDayInput of) {
    var used = 0.0;
    for (var t = l.atUtc; t.isBefore(until); t = t.add(kBatterySlot)) {
      final next = t.add(kBatterySlot);
      final end = next.isAfter(until) ? until : next;
      final mid = t.add(end.difference(t) ~/ 2);
      // a25fix3 (battery-5): home or away as the day itself.
      used += _houseKw(mid, 0, of.someoneHome, of.plan.heatingKw, house,
              of.homeEvening) *
          end.difference(t).inSeconds /
          3600;
    }
    return max(0.0, l.kwh - used / b.outEff);
  }
  if (yesterday != null && yesterday.steps.isNotEmpty) {
    // Logic cycle 2, round 1: a reading from before yesterday (up to
    // [kBatteryLevelValidFor] old) starts yesterday; before, yesterday
    // started empty and today's line still said "from your reading".
    final yStart = placeDateUtc(yesterday.day.year, yesterday.day.month, yesterday.day.day);
    final y = simulateBatteryDay(b, yesterday,
        startKwh: level != null && level.atUtc.isBefore(yStart)
            ? decayed(level, yStart, yesterday)
            : 0,
        startFrom: BatteryStart.assumedEmpty,
        loads: loadsOf?.call(yesterday) ?? const [],
        house: house,
        level: level != null && level.atUtc.isBefore(todayStart)
            ? level
            : null);
    start = y.endKwh;
    from = BatteryStart.carried;
  }
  if (level != null) {
    if (level.atUtc.isBefore(todayStart)) {
      if (yesterday == null || yesterday.steps.isEmpty) {
        // From the reading to midnight at the night's base load.
        start = decayed(level, todayStart, days.first);
      }
    } else {
      todayLevel = level;
      // Update 1, C24 (u1money): midnight still comes from yesterday's
      // estimate or is assumed empty; the why sheet says both.
      midnightFrom = from;
    }
    from = BatteryStart.level;
  }
  // a25fix3 (battery-3): "now" only for today's runs from the battery.
  DateTime? nowOn(BatteryDayInput d) =>
      nowUtc != null && sameDate(placeFields(nowUtc), d.day) ? nowUtc : null;
  var stop = false;
  for (final (i, d) in days.indexed) {
    if (stop || d.steps.isEmpty || d.acKw.length != d.steps.length) {
      stop = true;
      out.add(null);
      continue;
    }
    final day = simulateBatteryDay(b, d,
        startKwh: start,
        startFrom: i == 0 ? from : BatteryStart.carried,
        appliances: appliances,
        loads: loadsOf?.call(d) ?? const [],
        house: house,
        level: i == 0 ? todayLevel : null,
        quiet: quiet,
        midnightFrom: i == 0 ? midnightFrom : null,
        nowUtc: nowOn(d),
        homeFromUtc: homeFromOf?.call(d),
        levelMeasured: i == 0 && levelMeasured);
    // R3-B (review 6, §6.5): on a day the battery fills, the best moment
    // is after it is full. The plan's runs move there when that saves
    // clearly more by this sum.
    final moved = moveAfterFull ? _movedAfterFull(d, day) : null;
    if (moved != null) {
      final m = simulateBatteryDay(b, moved,
          startKwh: start,
          startFrom: i == 0 ? from : BatteryStart.carried,
          appliances: appliances,
          loads: loadsOf?.call(moved) ?? const [],
          house: house,
          level: i == 0 ? todayLevel : null,
          quiet: quiet,
          midnightFrom: i == 0 ? midnightFrom : null,
          nowUtc: nowOn(moved),
          homeFromUtc: homeFromOf?.call(moved),
          levelMeasured: i == 0 && levelMeasured);
      if (_planSaved(m, moved.plan) >=
          _planSaved(day, d.plan) + kBatteryMoveMinKwh) {
        final adopted = m.asMoved();
        out.add(adopted);
        start = adopted.endKwh;
        continue;
      }
    }
    out.add(day);
    start = day.endKwh;
  }
  return out;
}
