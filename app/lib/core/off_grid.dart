import 'dart:math';

import '../l10n/strings.dart';
import 'battery.dart';
import 'day_plan.dart';
import 'place_clock.dart';
import 'pv_system.dart';
import 'sun_gain.dart' show kWasherRunKwh, planRunKwh, sunShareAfter;
import 'week_ahead.dart';

/// Off-grid mode (internal notes): no grid connection,
/// only panels and a battery. The question is not money but "is my
/// battery enough today and the coming days, and when can the washing
/// machine run?". Everything here is in kWh and battery percent.

// r5-d (review 5, architect §3.4 and §8): the battery's kind and the
// battery itself are one type for the home and the off-grid battery
// (core/battery.dart); the stored fields and JSON keys stay as they were.
export 'battery.dart' show Battery, BatteryChem;

/// What the user told the app about the off-grid system. Nothing comes
/// from hardware: every value is typed in (or the default).
class OffGrid {
  /// The battery's size, kWh (system volts × Ah ÷ 1000; 12, 24 or 48 V).
  final double batteryKwh;
  final BatteryChem chem;

  /// The share of [batteryKwh] that may be used, percent. Below
  /// 100 − [usablePct] percent the battery counts as empty.
  final int usablePct;

  /// What the household uses per day without the big appliances (fridge,
  /// lights, pump, charging), kWh.
  final double baseKwhPerDay;

  /// R3-B (review 6, §9.4, E-42): "Als ik weg ben: … kWh per dag": the
  /// fixed use on the days of the pause ("Ik ben weg"); null = a quarter
  /// of [baseKwhPerDay] ([awayBaseShare], an own assumption).
  final double? awayBaseKwh;
  static const awayBaseShare = 0.25;

  /// The fixed use on a day of the pause, kWh.
  double get awayKwhPerDay => awayBaseKwh ?? baseKwhPerDay * awayBaseShare;

  /// The battery's level as the user read it (percent of the whole
  /// battery, as a battery monitor shows it), and when; null when not
  /// given.
  final int? levelPct;
  final DateTime? levelAtUtc;

  /// The most the inverter can deliver, watts; null = not given (no cap).
  final int? inverterW;

  /// A message the evening before a tight day.
  final bool warnEvening;

  /// "Ik laat de generator … uur draaien (… kW)" (r4-m5, review 4 #50):
  /// per local day ('yyyy-mm-dd'), the hours and the kW the generator
  /// puts into the battery, as the user said. Days before today are
  /// dropped when a new one is set ([withGenerator]).
  final Map<String, GeneratorRun> generator;

  /// The kW the user gave last time (to start the next question with).
  final double? generatorKw;

  /// The battery's system voltage for reading the level in volt
  /// (lead-acid: 12, 24 or 48 V); null = not given yet.
  final int? systemVolt;

  static const defaultBatteryKwh = 5.0;

  /// About a fridge, lights and charging, rounded up (research §5).
  static const defaultBaseKwh = 1.0;
  // The upper limits only stop a typing error; a farm, a school or a
  // large off-grid house goes past 200 kWh and 30 kW (review: the old
  // limits cut such systems off).
  static const minBatteryKwh = 0.2, maxBatteryKwh = 1000.0;
  static const minBaseKwh = 0.0, maxBaseKwh = 50.0;
  static const minUsablePct = 20, maxUsablePct = 100;
  static const minInverterW = 100, maxInverterW = 150000;
  static const maxGeneratorHours = 24.0, maxGeneratorKw = 150.0;
  static const systemVolts = [12, 24, 48];

  /// How far a battery reading may lie in the future and still count: a
  /// phone clock a few minutes ahead of the one that stored it. Further
  /// ahead it is a wrong clock, and the reading is not used.
  static const levelClockSlack = Duration(minutes: 5);

  /// A level read longer ago than this no longer counts. Update 1, S6
  /// (u1money): the same rule as the home battery's reading, so one
  /// constant ([kBatteryLevelValidFor]).
  static const levelValidFor = kBatteryLevelValidFor;

  /// Kept as a reserve, a share of the usable part: the forecast can be
  /// wrong, and an empty battery is worse than a skipped wash.
  static const reserveShare = 0.2;

  const OffGrid({
    this.batteryKwh = defaultBatteryKwh,
    this.chem = BatteryChem.lithium,
    int? usablePct,
    this.baseKwhPerDay = defaultBaseKwh,
    this.awayBaseKwh,
    this.levelPct,
    this.levelAtUtc,
    this.inverterW,
    this.warnEvening = true,
    this.generator = const {},
    this.generatorKw,
    this.systemVolt,
  }) : usablePct = usablePct ?? (chem == BatteryChem.lithium ? 80 : 50);

  /// What the generator puts in on [localDay], kWh (0 when nothing).
  double generatorKwhOn(DateTime localDay) =>
      generator[isoDay(localDay)]?.kwh ?? 0;

  /// The battery as the one [Battery] type (r5-d): its size, usable part
  /// and kind; the inverter's watts as its power when given.
  Battery get battery => Battery(
      capacityKwh: batteryKwh,
      usablePct: usablePct,
      powerKw: inverterW == null ? double.infinity : inverterW! / 1000,
      chem: chem);

  /// The part that may be used, kWh.
  double get usableKwh => batteryKwh * usablePct / 100;

  /// Below this (usable kWh) a day counts as tight.
  double get reserveKwh => usableKwh * reserveShare;

  /// Usable kWh as the battery percent a monitor would show. SM-037: 0
  /// for a battery of no size (as [Battery.pctOf]); before, the division
  /// by zero made `round()` throw.
  int pctOf(double usable) => batteryKwh <= 0
      ? 0
      : (100 - usablePct + usable / batteryKwh * 100).round().clamp(0, 100);

  /// A monitor's percent as usable kWh (0 at or below the floor).
  double usableAt(int pct) =>
      ((pct - (100 - usablePct)) / 100 * batteryKwh).clamp(0.0, usableKwh);

  OffGrid copyWith({
    double? batteryKwh,
    BatteryChem? chem,
    int? usablePct,
    double? baseKwhPerDay,
    double? awayBaseKwh,
    bool clearAwayBase = false,
    int? inverterW,
    bool clearInverter = false,
    bool? warnEvening,
    int? systemVolt,
  }) =>
      OffGrid(
        batteryKwh: batteryKwh ?? this.batteryKwh,
        chem: chem ?? this.chem,
        usablePct: usablePct ?? this.usablePct,
        baseKwhPerDay: baseKwhPerDay ?? this.baseKwhPerDay,
        awayBaseKwh: clearAwayBase ? null : awayBaseKwh ?? this.awayBaseKwh,
        levelPct: levelPct,
        levelAtUtc: levelAtUtc,
        inverterW: clearInverter ? null : inverterW ?? this.inverterW,
        warnEvening: warnEvening ?? this.warnEvening,
        generator: generator,
        generatorKw: generatorKw,
        systemVolt: systemVolt ?? this.systemVolt,
      );

  /// The generator on [localDay] set ([run]) or taken away (null); days
  /// before [today] are dropped.
  ///
  /// Update 1, C23 (u1money): the run keeps when it was set ([atUtc], now
  /// when not given), so a level read later that day, which already holds
  /// what the generator put in, does not count it twice ([OffGridOutlook]).
  ///
  /// u2plan (D30): yesterday's run stays (a reading from before it still
  /// counts it overnight, [offGridOutlook]); saving the same hours and kW
  /// again keeps the moment it was first set, so a reading in between
  /// keeps holding it.
  OffGrid withGenerator(DateTime localDay, GeneratorRun? run,
      {required DateTime today, DateTime? atUtc}) {
    final keep = isoDay(DateTime(today.year, today.month, today.day - 1));
    final g = {
      for (final e in generator.entries)
        if (e.key.compareTo(keep) >= 0) e.key: e.value,
    };
    if (run == null || run.kwh <= 0) {
      g.remove(isoDay(localDay));
    } else {
      final old = generator[isoDay(localDay)];
      final same = old != null && old.hours == run.hours && old.kw == run.kw;
      g[isoDay(localDay)] = GeneratorRun(run.hours, run.kw,
          atUtc: run.atUtc ?? (same ? old.atUtc : null) ?? atUtc ?? utcNow());
    }
    return OffGrid(
      batteryKwh: batteryKwh,
      chem: chem,
      usablePct: usablePct,
      baseKwhPerDay: baseKwhPerDay,
      awayBaseKwh: awayBaseKwh,
      levelPct: levelPct,
      levelAtUtc: levelAtUtc,
      inverterW: inverterW,
      warnEvening: warnEvening,
      generator: g,
      generatorKw: run?.kw ?? generatorKw,
      systemVolt: systemVolt,
    );
  }

  /// The level read now (or cleared with null).
  OffGrid withLevel(int? pct, DateTime? atUtc) => OffGrid(
        batteryKwh: batteryKwh,
        chem: chem,
        usablePct: usablePct,
        baseKwhPerDay: baseKwhPerDay,
      awayBaseKwh: awayBaseKwh,
        levelPct: pct?.clamp(0, 100),
        levelAtUtc: pct == null ? null : atUtc,
        inverterW: inverterW,
        warnEvening: warnEvening,
        generator: generator,
        generatorKw: generatorKw,
        systemVolt: systemVolt,
      );

  Map<String, dynamic> toJson() => {
        'batteryKwh': batteryKwh,
        'chem': chem.name,
        'usablePct': usablePct,
        'baseKwhPerDay': baseKwhPerDay,
        if (awayBaseKwh != null) 'awayBaseKwh': awayBaseKwh,
        if (levelPct != null && levelAtUtc != null) ...{
          'levelPct': levelPct,
          'levelAt': levelAtUtc!.millisecondsSinceEpoch,
        },
        if (inverterW != null) 'inverterW': inverterW,
        if (!warnEvening) 'warnEvening': false,
        if (generator.isNotEmpty)
          'generator': {
            for (final e in generator.entries) e.key: e.value.toJson(),
          },
        if (generatorKw != null) 'generatorKw': generatorKw,
        if (systemVolt != null) 'systemVolt': systemVolt,
      };

  /// Null for anything that is not an off-grid setup; values out of range
  /// are clamped.
  static OffGrid? fromJson(Object? j) {
    if (j is! Map) return null;
    double? num_(Object? v) =>
        v is num && v.isFinite ? v.toDouble() : null;
    final chem = BatteryChem.values
            .where((c) => c.name == j['chem'])
            .firstOrNull ??
        BatteryChem.lithium;
    final level = num_(j['levelPct'])?.round();
    // impl3-12: a time outside what DateTime can hold (a damaged file)
    // drops the level, not the whole set-up.
    final atRaw = num_(j['levelAt']);
    final at = atRaw != null && atRaw.abs() <= 8.64e15 ? atRaw.toInt() : null;
    final inv = num_(j['inverterW'])?.round();
    return OffGrid(
      batteryKwh: (num_(j['batteryKwh']) ?? defaultBatteryKwh)
          .clamp(minBatteryKwh, maxBatteryKwh),
      chem: chem,
      usablePct: (num_(j['usablePct'])?.round() ?? chem.defaultUsablePct)
          .clamp(minUsablePct, maxUsablePct),
      baseKwhPerDay: (num_(j['baseKwhPerDay']) ?? defaultBaseKwh)
          .clamp(minBaseKwh, maxBaseKwh),
      awayBaseKwh: num_(j['awayBaseKwh'])?.clamp(minBaseKwh, maxBaseKwh),
      levelPct: level == null || at == null ? null : level.clamp(0, 100),
      levelAtUtc: level == null || at == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      inverterW: inv?.clamp(minInverterW, maxInverterW),
      warnEvening: j['warnEvening'] != false,
      generator: {
        if (j['generator'] case final Map g)
          for (final e in g.entries)
            if (e.key is String &&
                RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(e.key as String))
              e.key as String: ?GeneratorRun.fromJson(e.value),
      },
      generatorKw: num_(j['generatorKw'])?.clamp(0.1, maxGeneratorKw),
      systemVolt: systemVolts.contains(num_(j['systemVolt'])?.round())
          ? num_(j['systemVolt'])!.round()
          : null,
    );
  }
}

/// A generator run the user plans for one day: how long and how many kW
/// it puts into the battery (their own figures: the charger, not the
/// generator's label, sets this).
class GeneratorRun {
  final double hours;
  final double kw;

  /// Update 1, C23 (u1money): when the user set it (UTC); null for runs
  /// kept before. A level read on that day after this already holds what
  /// the generator put in.
  final DateTime? atUtc;
  const GeneratorRun(this.hours, this.kw, {this.atUtc});

  double get kwh => hours * kw;

  Map<String, dynamic> toJson() => {
        'h': hours,
        'kw': kw,
        if (atUtc != null) 'at': atUtc!.toUtc().toIso8601String(),
      };

  static GeneratorRun? fromJson(Object? j) {
    if (j is! Map) return null;
    final h = j['h'], kw = j['kw'];
    if (h is! num || kw is! num || !h.isFinite || !kw.isFinite) return null;
    if (h <= 0 || kw <= 0) return null;
    final at = j['at'] is String ? DateTime.tryParse(j['at'] as String) : null;
    return GeneratorRun(h.toDouble().clamp(0.0, OffGrid.maxGeneratorHours),
        kw.toDouble().clamp(0.0, OffGrid.maxGeneratorKw),
        atUtc: at?.toUtc());
  }
}

/// A lead-acid battery's resting voltage as a state of charge (r4-m5,
/// review 4 #50b). The table is Trojan's for its flooded deep-cycle
/// T-1275 ("State of charge measure of open-circuit voltage", per cell, at
/// 25 °C, after at least 6 hours without charging or use; product page
/// https://trojanbattery.com/products/t-1275-12v-flooded-battery, the data
/// sheet as a copy: https://cdn.autosolar.es/pdf/TROJAN-T1275.pdf). AGM
/// and gel batteries read higher (Trojan's AGM table: 12.84 V full), so
/// this is an estimate for them. Between two rows: in a straight line.
/// Above 100%: 100. Below the 10% row: 0 (review: a deeply discharged
/// battery, 11,0-11,4 V on 12 V, read as 10% and made the reserve look
/// better than it is; the table stops at 10%, so below it the app takes
/// the safe side and counts nothing left).
const leadAcidCellVolts = <(int, double)>[
  (100, 2.122),
  (90, 2.103),
  (80, 2.083),
  (70, 2.062),
  (60, 2.040),
  (50, 2.017),
  (40, 1.993),
  (30, 1.969),
  (20, 1.943),
  (10, 1.918),
];

/// [volt] on a [systemVolt] lead-acid battery (12, 24 or 48 V: 6, 12 or 24
/// cells) as percent ([leadAcidCellVolts]).
int leadAcidPct(double volt, int systemVolt) {
  final cell = volt / (systemVolt / 2);
  const t = leadAcidCellVolts;
  if (cell >= t.first.$2) return 100;
  if (cell < t.last.$2) return 0;
  for (var i = 1; i < t.length; i++) {
    final (pHi, vHi) = t[i - 1];
    final (pLo, vLo) = t[i];
    if (cell >= vLo) {
      return (pLo + (cell - vLo) / (vHi - vLo) * (pHi - pLo)).round();
    }
  }
  return 10;
}

/// The other way: the resting voltage of a [systemVolt] lead-acid battery
/// at [pct] (to start the volt slider where the level is now).
double leadAcidVolt(int pct, int systemVolt) {
  const t = leadAcidCellVolts;
  final p = pct.clamp(10, 100);
  for (var i = 1; i < t.length; i++) {
    final (pHi, vHi) = t[i - 1];
    final (pLo, vLo) = t[i];
    if (p >= pLo) {
      return (vLo + (p - pLo) / (pHi - pLo) * (vHi - vLo)) * systemVolt / 2;
    }
  }
  return t.last.$2 * systemVolt / 2;
}

/// The round trip of a lead-acid battery: 82%. Source: PNNL for the US
/// Department of Energy, "2020 Grid Energy Storage Technology Cost and
/// Performance Assessment" (DOE/PA-0204, December 2020), lead-acid
/// methodology: "The RTE of lead-acid systems is typically estimated to
/// fall between 75-84%"; 82% is the value it assumes for a 6-hour
/// discharge (77% for 2 hours, 85% for 10), the closest to an off-grid
/// evening and night.
/// https://www.pnnl.gov/sites/default/files/media/file/LeadAcid_Methodology.pdf
const kLeadAcidRoundTrip = 0.82;

/// R6-B (review 6, §1.13, E-38): of what goes into the off-grid battery,
/// the part that comes back out; every kWh the battery gives takes
/// 1 / this out of it. Lithium: the home battery's figure
/// ([kBatteryRoundTrip], one manufacturer's lithium battery). Lead-acid
/// loses more: [kLeadAcidRoundTrip] (review: it counted with the lithium
/// figure, and the balance and warnings were too hopeful). The app says
/// which figure and where it comes from (S.ogRendement, S.ogRendementLood).
double offGridRoundTrip(BatteryChem chem) =>
    chem == BatteryChem.leadAcid ? kLeadAcidRoundTrip : kBatteryRoundTrip;

/// The line that says the round trip of [chem] and its source.
String offGridRoundTripLine(BatteryChem chem) {
  final pct = (offGridRoundTrip(chem) * 100).round();
  return chem == BatteryChem.leadAcid
      ? S.ogRendementLood(pct)
      : S.ogRendement(pct);
}

/// R3-B (review 6, §9.3, E-39): lead-acid does not charge in one straight
/// line to 100%. After the bulk stage a lead-acid battery is at about 80%
/// (Victron Energy, Blue Smart IP65 Charger manual, "4. Operation":
/// "A lead acid battery is at approximately 80% state of charge (SOC)
/// when the bulk charge stage is completed",
/// https://www.victronenergy.com/media/pg/Blue_Smart_IP65_Charger_230V_manual/en/operation---bsc---psc.html);
/// in the absorption stage after it the current falls, and that stage
/// lasts 30 minutes to 8 hours (the same manual).
const kLeadAcidBulkPct = 80;

/// OWN assumption on top of that source: above [kLeadAcidBulkPct] the last
/// part takes at least this long however much sun there is (about the
/// middle of the manual's 30 minutes to 8 hours), so per hour at most
/// (100 − 80)% / 4 of the whole battery goes in.
const kLeadAcidAbsorptionHours = 4.0;

/// One day of the forecast, as the budget needs it.
class BudgetInput {
  /// Local midnight on the town's clock.
  final DateTime day;
  final List<WeatherStep> steps;

  /// The panels' output per step, kW.
  final List<double> acKw;

  /// R3-B (review 6, §9.4): a day of the pause ("Ik ben weg"): the fixed
  /// use is [OffGrid.awayKwhPerDay].
  final bool away;
  const BudgetInput(this.day, this.steps, this.acKw, {this.away = false});
}

/// One day of the battery outlook. All energy in usable kWh.
class BudgetDay {
  /// Local midnight.
  final DateTime day;

  /// What the panels give (from the start of the reckoning on this day).
  final double pvKwh;

  /// The fixed use and the planned runs.
  final double baseKwh, loadKwh;

  /// The battery at the start (midnight, or when the reckoning starts),
  /// at the end of the day, and its lowest point.
  final double startKwh, endKwh, minKwh;

  /// Sun lost because the battery was full; use the battery could not
  /// give (the generator, or nothing).
  final double spillKwh, shortKwh;

  /// What this day has for appliances (its own planned runs use part of
  /// it) without any later day sinking lower than it would anyway, or
  /// below the reserve: "over".
  final double spareKwh;

  /// Ends below the reserve, or runs empty.
  final bool tight;

  /// What the user's generator run puts in on this day (counted at the
  /// day's lowest point, [OffGrid.generator]); 0 without one. Update 1,
  /// C23 (u1money): what the battery took (never above full), not the
  /// hours × kW; 0 once a later reading holds it.
  final double generatorKwh;

  /// Open findings (30 Nov 2026): the user set a generator run for this
  /// day (not yet held by a reading), but it changes nothing: the sun
  /// fills the battery anyway, so [generatorKwh] is 0.
  final bool generatorIdle;

  /// R6-B (review 6, §1.14, E-40): the battery's lowest point in the hours
  /// still to come on this day (usable kWh), and the local hour (0..23)
  /// at whose end it is reached; null when the day is over.
  final double? lowKwh;
  final int? lowHour;

  /// The first local hour (still to come) in which the battery runs
  /// empty; null when it does not.
  final int? emptyHour;

  /// u2plan (D31): a day of the away period ([BudgetInput.away]): nobody
  /// runs an appliance, so it has no [spareKwh] and "do it sooner" never
  /// points to it ([sunnierDayBefore]).
  final bool away;

  const BudgetDay({
    required this.day,
    required this.pvKwh,
    required this.baseKwh,
    required this.loadKwh,
    required this.startKwh,
    required this.endKwh,
    required this.minKwh,
    required this.spillKwh,
    required this.shortKwh,
    required this.spareKwh,
    required this.tight,
    this.generatorKwh = 0,
    this.generatorIdle = false,
    this.lowKwh,
    this.lowHour,
    this.emptyHour,
    this.away = false,
  });

  /// Runs empty: the generator, or no power.
  bool get empty => shortKwh > 0.05;

  /// Sun minus the fixed use (before the runs): + over, − short.
  double get netKwh => pvKwh - baseKwh;

  /// Enough over for a run of the washing machine (and a bit).
  bool get surplus => spareKwh >= kSurplusKwh;
}

/// "Over" from this much on: one wash ([kWasherRunKwh]) would not fit in
/// less. Fixer 42 (r116): was 0.5, so "over voor de was" could show for a
/// spare the planner itself would not fit a wash into.
const kSurplusKwh = kWasherRunKwh;

/// The battery over the coming days.
class OffGridOutlook {
  final OffGrid setup;
  final List<BudgetDay> days;

  /// The battery now (usable kWh), or null when the reckoning starts
  /// later than now.
  final double? nowKwh;

  /// No (recent) level from the user: the start is a guess (half the
  /// usable part).
  final bool estimated;

  const OffGridOutlook(this.setup, this.days,
      {required this.nowKwh, required this.estimated});

  BudgetDay? dayAt(DateTime localDay) {
    for (final d in days) {
      if (sameDate(d.day, localDay)) return d;
    }
    return null;
  }

  int pct(double usable) => setup.pctOf(usable);

  /// How much [d] falls short: what the battery could not give, or how
  /// far it ends below the reserve (0 when not tight).
  double shortOf(BudgetDay d) =>
      d.tight ? max(d.shortKwh, setup.reserveKwh - d.endKwh) : 0;

  /// What a generator must put into the battery to make [d] no longer
  /// tight: what the house did not get comes back out of the battery with
  /// loss (1 / round trip), and on top of that the gap up to the reserve
  /// (impl3-12: the proposal took the larger of the two, without loss).
  double generatorNeedKwh(BudgetDay d) => d.tight
      ? d.shortKwh / offGridRoundTrip(setup.chem) +
          max(0.0, setup.reserveKwh - d.endKwh)
      : 0;

  /// The first tight day after today, as an index into [days].
  int? get firstTightAhead {
    for (var i = 1; i < days.length; i++) {
      if (days[i].tight) return i;
    }
    return null;
  }
}

/// The hours of a day the reckoning covers, with the sun per hour (kWh).
class _Hours {
  final List<double> pv = List.filled(24, 0.0);

  /// The share of each hour inside the reckoning (the first may be part).
  /// SCEN #11: real hours per wall hour, so on the day the clocks change
  /// the missing hour counts 0 (March) and the double one 2 (October).
  final List<double> share = List.filled(24, 0.0);
}

_Hours _hoursOf(BudgetInput d, {DateTime? fromWall}) {
  final h = _Hours();
  // Group U: the town's midnights as moments ([placeDateUtc]); a
  // DateTime of midnight on a phone whose clock skips it is 01:00.
  final endUtc = placeDateUtc(d.day.year, d.day.month, d.day.day + 1);
  for (var t = placeDateUtc(d.day.year, d.day.month, d.day.day);
      t.isBefore(endUtc);
      t = t.add(const Duration(hours: 1))) {
    // a25fix3 (time-1): fields only ([placeFields]): the town's hour also
    // on the night the phone's own clock skips one.
    final w = placeFields(t);
    if (sameDate(w, d.day)) h.share[w.hour] += 1;
  }
  for (var i = 0; i < d.steps.length && i < d.acKw.length; i++) {
    final st = d.steps[i];
    final kw = d.acKw[i];
    if (!kw.isFinite || kw <= 0) continue;
    final wall = placeFields(st.startUtc);
    if (!sameDate(wall, d.day)) continue;
    h.pv[wall.hour] += kw * st.duration.inMinutes / 60;
  }
  if (fromWall != null && sameDate(fromWall, d.day)) {
    final f = fromWall.hour + fromWall.minute / 60;
    for (var k = 0; k < 24; k++) {
      final s = ((k + 1) - f).clamp(0.0, 1.0);
      h.share[k] *= s;
      h.pv[k] *= s;
    }
  }
  return h;
}

/// The extra load per day and hour (kWh) of [runs] on [day].
///
/// u2plan (D30): parts before [fromUtc] (a reading made today, which
/// already holds them) are left out, as the sun and the fixed use are.
void _addRuns(List<double> hours, DateTime day, List<PlannedRun> runs,
    double Function(Appliance) kwhOf, {DateTime? fromUtc}) {
  for (final r in runs) {
    final kwh = kwhOf(r.appliance);
    final minutes = max(1, r.appliance.programDuration.inMinutes);
    // Per 5 minutes over the program, into the hour it falls in.
    final per = kwh / (minutes / 5).ceil();
    for (var m = 0; m < minutes; m += 5) {
      final t = r.startUtc.add(Duration(minutes: m));
      if (fromUtc != null && t.isBefore(fromUtc)) continue;
      final wall = placeFields(t);
      if (!sameDate(wall, day)) continue;
      hours[wall.hour] += per;
    }
  }
}

/// The battery over [inputs] (today first, consecutive days, each with
/// its forecast; the list stops at the first day without one), seen at
/// [nowUtc]. [runs] are the planned runs per day index, [kwhOf] what one
/// run uses.
///
/// It reckons per hour: sun in, the fixed use ([OffGrid.baseKwhPerDay]
/// spread over the day) and the runs out; the battery stays between empty
/// (its usable floor) and full.
///
/// The start is the user's level when read within [OffGrid.levelValidFor]
/// (hours before today without a forecast count without sun: the safe
/// side), else half the usable part from midnight, marked [estimated].
OffGridOutlook offGridOutlook(
  OffGrid og,
  List<BudgetInput> inputs, {
  required DateTime nowUtc,
  Map<int, List<PlannedRun>> runs = const {},
  required double Function(Appliance) kwhOf,
}) {
  final ctx = _Ctx.of(og, inputs, nowUtc);
  final loads = [
    for (var i = 0; i < inputs.length; i++)
      List<double>.filled(24, 0.0),
  ];
  for (final e in runs.entries) {
    if (e.key >= 0 && e.key < inputs.length) {
      _addRuns(loads[e.key], inputs[e.key].day, e.value, kwhOf,
          fromUtc: ctx.readTodayUtc);
    }
  }
  final base = ctx.simulate(loads);
  // u2plan (low, dims 12/72): what the generator changes, not what went
  // in: on a day the sun fills the battery anyway it changes nothing.
  final noGen = ctx.gen.any((g) => g > 0)
      ? ctx.simulate(loads, withGenerator: false)
      : base;
  final days = <BudgetDay>[];
  for (var i = 0; i < inputs.length; i++) {
    // What the day has for appliances: without its own runs (those use
    // it), with the runs of the other days.
    final others = [
      for (var k = 0; k < loads.length; k++)
        k == i ? List<double>.filled(24, 0.0) : loads[k],
    ];
    final genKwh = ctx.genAt[i] == null
        ? 0.0
        : min(
            base.genIn[i],
            max(
                0.0,
                base.end[i] -
                    noGen.end[i] +
                    // A shortfall is what the house did not get; out of
                    // the battery it takes 1 / rt of that.
                    (noGen.short[i] - base.short[i]) / ctx.rt));
    days.add(BudgetDay(
      day: inputs[i].day,
      pvKwh: base.pv[i],
      baseKwh: base.base[i],
      loadKwh: loads[i].fold(0.0, (a, b) => a + b),
      startKwh: base.start[i],
      endKwh: base.end[i],
      minKwh: base.min[i],
      spillKwh: base.spill[i],
      shortKwh: base.short[i],
      spareKwh:
          inputs[i].away ? 0 : ctx.spare(others, ctx.simulate(others), i),
      tight: base.short[i] > 0.05 || base.end[i] < og.reserveKwh - 1e-9,
      generatorKwh: genKwh,
      generatorIdle:
          ctx.gen[i] > 0 && ctx.genAt[i] != null && genKwh < 0.05,
      lowKwh: base.lowAhead[i],
      lowHour: base.lowHour[i],
      emptyHour: base.emptyHour[i],
      away: inputs[i].away,
    ));
  }
  return OffGridOutlook(og, days,
      nowKwh: base.now, estimated: ctx.estimated);
}

/// Why a run is left out of an off-grid plan.
enum OffGridSkip { battery, inverter }

/// [plans] (today first, one per [inputs] day) with only the runs the
/// battery and the inverter allow, and the outlook with those runs. Runs
/// are tried in the planner's priority ([planPriority], u2plan D18) and
/// kept in time order; a run stays only when no day from then on sinks
/// lower than without it, or below the reserve.
///
/// [replan] makes a day's plan without some appliances (their ids): when a
/// run drops out, the others move up to the sunnier moment it leaves, if the
/// battery and the inverter allow that too.
({List<DayPlan> plans, OffGridOutlook outlook}) planOffGrid(
  OffGrid og,
  List<BudgetInput> inputs,
  List<DayPlan> plans, {
  required DateTime nowUtc,
  required double Function(Appliance) kwhOf,
  DayPlan Function(int i, Set<String> without)? replan,
}) {
  final ctx = _Ctx.of(og, inputs, nowUtc);
  final loads = [
    for (var i = 0; i < inputs.length; i++)
      List<double>.filled(24, 0.0),
  ];
  final baseW = og.baseKwhPerDay / 24 * 1000;
  final out = <DayPlan>[];
  final kept = <int, List<PlannedRun>>{};
  for (var i = 0; i < plans.length; i++) {
    final plan = plans[i];
    if (i >= inputs.length || plan.runs.isEmpty) {
      out.add(plan);
      continue;
    }
    // u1plan (C18): a day of the away period counts no runs (nobody
    // starts one); its fixed use is [OffGrid.awayKwhPerDay].
    if (inputs[i].away) {
      kept[i] = const [];
      out.add(plan.withoutRuns());
      continue;
    }
    final before = ctx.simulate(loads);
    final empty = List.of(loads[i]);
    var keep = <PlannedRun>[];
    final skips = <String, OffGridSkip>{};
    // u2plan (D18): tried in the planner's own priority ([planPriority]),
    // not in time order: a zonwekker puts the washing last on purpose,
    // and an own appliance earlier that day took its room.
    final order = planPriority([for (final r in plan.runs) r.appliance]);
    final byPriority = [...plan.runs]..sort((a, b) => order
        .indexOf(a.appliance)
        .compareTo(order.indexOf(b.appliance)));
    for (final r in byPriority) {
      if (!_inverterFits(og, baseW, r, keep)) {
        skips[r.appliance.id] = OffGridSkip.inverter;
        continue;
      }
      // No wash today: nothing to dry, for the same reason.
      final noWash = skips[Appliance.washer.id];
      if (r.appliance.id == Appliance.dryer.id && noWash != null) {
        skips[r.appliance.id] = noWash;
        continue;
      }
      final trial = [for (final l in loads) List.of(l)];
      _addRuns(trial[i], inputs[i].day, [r], kwhOf,
          fromUtc: ctx.readTodayUtc);
      if (ctx.fits(ctx.simulate(trial), before, i)) {
        loads[i] = trial[i];
        keep.add(r);
      } else {
        skips[r.appliance.id] = OffGridSkip.battery;
      }
    }
    keep.sort((a, b) => a.startUtc.compareTo(b.startUtc));
    if (replan != null && skips.isNotEmpty && keep.isNotEmpty) {
      final moved = _movedUp(plan, keep, replan(i, skips.keys.toSet()), nowUtc);
      if (moved != null) {
        final trial = [for (final l in loads) List.of(l)];
        trial[i] = List.of(empty);
        _addRuns(trial[i], inputs[i].day, moved, kwhOf,
            fromUtc: ctx.readTodayUtc);
        if (moved.indexed.every((r) =>
                _inverterFits(og, baseW, r.$2, moved.take(r.$1))) &&
            ctx.fits(ctx.simulate(trial), before, i)) {
          loads[i] = trial[i];
          keep = moved;
        }
      }
    }
    kept[i] = keep;
    out.add(skips.isEmpty ? plan : _without(plan, keep, skips));
  }
  return (
    plans: out,
    outlook: offGridOutlook(og, inputs,
        nowUtc: nowUtc, runs: kept, kwhOf: kwhOf),
  );
}

/// The heavy part of [r] together with the fixed use ([baseW]) and the
/// heavy parts of [keep] at the same time stays within the inverter.
bool _inverterFits(
    OffGrid og, double baseW, PlannedRun r, Iterable<PlannedRun> keep) {
  final cap = og.inverterW;
  if (cap == null) return true;
  var w = baseW + r.appliance.peakKw * 1000;
  final rEnd = r.startUtc.add(r.appliance.peakDuration);
  for (final k in keep) {
    final kEnd = k.startUtc.add(k.appliance.peakDuration);
    if (k.startUtc.isBefore(rEnd) && r.startUtc.isBefore(kEnd)) {
      w += k.appliance.peakKw * 1000;
    }
  }
  return w <= cap;
}

/// The runs of [without] (the day planned without the dropped appliances)
/// when they are the runs of [keep] and use more of the day's sun; else
/// null. A run still ahead never moves to before [nowUtc].
List<PlannedRun>? _movedUp(DayPlan plan, List<PlannedRun> keep,
    DayPlan without, DateTime nowUtc) {
  final sun = plan.gain?.sun;
  if (sun == null || without.runs.length != keep.length) return null;
  final old = {for (final r in keep) r.appliance.id: r.startUtc};
  for (final r in without.runs) {
    final was = old[r.appliance.id];
    if (was == null) return null;
    if (r.startUtc.isBefore(nowUtc) && !r.startUtc.isAtSameMomentAs(was)) {
      return null;
    }
  }
  final moved = [...without.runs]
    ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  double own(List<PlannedRun> runs) => [
        for (final (i, r) in runs.indexed)
          planRunKwh(r.appliance) *
              sunShareAfter(r.appliance, r.startUtc, sun, runs.take(i))
      ].fold(0.0, (a, b) => a + b);
  return own(moved) > own(keep) + 0.05 ? moved : null;
}

DayPlan _without(
    DayPlan plan, List<PlannedRun> keep, Map<String, OffGridSkip> skips) {
  final ids = {for (final r in keep) r.appliance.id};
  final anchored = plan.anchoredRun;
  return DayPlan(
    verdict: plan.verdict,
    windowStartUtc: plan.windowStartUtc,
    windowEndUtc: plan.windowEndUtc,
    maxSurplusKw: plan.maxSurplusKw,
    runs: keep,
    gain: plan.gain,
    heatingKw: plan.heatingKw,
    houseDeltaKw: plan.houseDeltaKw,
    quiet: plan.quiet,
    readyByLossKwh: plan.readyByLossKwh,
    powerRoom: plan.powerRoom,
    anchoredRun: anchored != null && ids.contains(anchored.appliance.id)
        ? keep.firstWhere((r) => r.appliance.id == anchored.appliance.id)
        : null,
    skipped: {
      for (final e in skips.entries)
        e.key: e.value == OffGridSkip.inverter
            ? SkipReason.inverter
            : SkipReason.battery,
      ...plan.skipped,
    },
  );
}

class _Run {
  final List<double> pv, base, start, end, min, spill, short;
  double? now;

  /// Update 1, C23 (u1money): per day, what the generator put in (what
  /// fitted below full).
  final List<double> genIn;

  /// R6-B (§1.14): per day, the lowest point in the hours still to come,
  /// its hour, and the first hour the battery runs empty.
  final List<double?> lowAhead;
  final List<int?> lowHour, emptyHour;
  _Run(int n)
      : genIn = List.filled(n, 0.0),
        lowAhead = List.filled(n, null),
        lowHour = List.filled(n, null),
        emptyHour = List.filled(n, null),
        pv = List.filled(n, 0.0),
        base = List.filled(n, 0.0),
        start = List.filled(n, 0.0),
        end = List.filled(n, 0.0),
        min = List.filled(n, 0.0),
        spill = List.filled(n, 0.0),
        short = List.filled(n, 0.0);
}

/// Where the reckoning starts and the hours it covers.
class _Ctx {
  final OffGrid og;
  final List<_Hours> hours;
  final List<DateTime> days;
  final double startKwh;

  /// Hours before today (from the user's level) without a forecast: the
  /// fixed use only.
  final double preHours;
  final bool estimated;

  /// Day index and fractional hour of "now", or null when now lies
  /// before the reckoning.
  final int? nowDay;
  final double nowHour;

  /// The generator per day (kWh, [OffGrid.generator]) and the hour it is
  /// counted in: the start of the hour in which the battery, without it
  /// and without runs, first reaches its lowest point of the day (from now
  /// on, today). Null: not counted (no generator, or the day is over).
  final List<double> gen;
  final List<int?> genAt;

  /// R3-B (§9.4): per day, whether it is a day of the pause.
  final List<bool> away;

  /// u2plan (D30): the moment of a reading made today ("now" of the
  /// reckoning), or null: run parts before it are in the reading already.
  final DateTime? readTodayUtc;

  _Ctx(this.og, this.hours, this.days, this.startKwh, this.preHours,
      this.estimated, this.nowDay, this.nowHour,
      {this.away = const [],
      DateTime? readAtUtc,
      this.readTodayUtc,
      int? lowHourToday})
      : gen = [
          for (final (i, d) in days.indexed)
            _readAfter(og.generator[isoDay(d)], d, readAtUtc,
                    lowHour: i == 0 ? lowHourToday : null)
                ? 0.0
                : og.generatorKwhOn(d)
        ],
        genAt = List<int?>.filled(days.length, null) {
    if (!gen.any((g) => g > 0)) return;
    // The battery without the generator and without runs, hour by hour.
    final none = [for (final _ in days) List<double>.filled(24, 0.0)];
    final lows = _lowestHours(none);
    for (var i = 0; i < days.length; i++) {
      if (gen[i] > 0) genAt[i] = lows[i];
    }
  }

  /// Update 1, C23 (u1money): the level was read on [day] after [run] had
  /// run, so it already holds what the generator put in.
  ///
  /// u2plan (D30): a run is a plan ("Ik laat de generator … draaien"), so
  /// a reading only holds it when the generator can have run before it:
  /// at least its hours after it was set, and either set on that day
  /// itself (started when entered) or read after the day's lowest point
  /// ([lowHour], where the app counts it). A run planned the evening
  /// before and a reading in the morning before starting it: still
  /// counted (before, any later reading dropped it).
  /// a25fix3 (battery-1): for a day before today, the hour after which a
  /// reading holds that day's generator run ([_readAfter]'s lowHour): a
  /// reading from 12:00 on. An own choice: the forecast of that day is
  /// gone, and a generator set for a day runs in its morning or at its
  /// lowest point, which on a day with some sun lies before midday.
  static const _kPastDayLowHour = 11;

  static bool _readAfter(GeneratorRun? run, DateTime day, DateTime? readAtUtc,
      {int? lowHour}) {
    final set = run?.atUtc;
    if (run == null || set == null || readAtUtc == null) return false;
    final read = placeTime(readAtUtc);
    if (!sameDate(read, day)) return false;
    final ran = set.add(Duration(minutes: (run.hours * 60).round()));
    if (readAtUtc.isBefore(ran)) return false;
    return sameDate(placeTime(set), day) ||
        (lowHour != null && read.hour > lowHour);
  }

  /// The hour (0..23) at whose end the battery is lowest over the whole
  /// of [h] (sun minus fixed use, from midnight, without full or empty):
  /// where a generator run is counted (u2plan, D30).
  static int _lowestOfDay(_Hours h, double perHour) {
    var s = 0.0, low = double.infinity, at = 23;
    for (var k = 0; k < 24; k++) {
      s += h.pv[k] - perHour * h.share[k];
      if (s < low - 1e-9) {
        low = s;
        at = k;
      }
    }
    return at;
  }

  factory _Ctx.of(OffGrid og, List<BudgetInput> inputs, DateTime nowUtc) {
    final nowWall = placeTime(nowUtc);
    final today = inputs.isEmpty ? dateOf(nowWall) : inputs.first.day;
    final at = og.levelAtUtc;
    final lvl = og.levelPct;
    final valid = lvl != null &&
        at != null &&
        !at.isAfter(nowUtc.add(OffGrid.levelClockSlack)) &&
        nowUtc.difference(at) <= OffGrid.levelValidFor;
    DateTime? fromWall;
    var pre = 0.0;
    var genBefore = 0.0;
    if (valid) {
      final w = placeTime(at);
      if (sameDate(w, today)) {
        fromWall = w;
      } else if (w.isBefore(today)) {
        // Hours from the reading up to today's midnight: no forecast
        // here, so no sun (never more than the battery really has).
        final midnightUtc = placeDateUtc(today.year, today.month, today.day);
        pre = max(0, midnightUtc.difference(at).inMinutes) / 60;
        // u2plan (D30): but the generator the user set for those days
        // and that the reading does not hold yet: it was counted the
        // evening before, and overnight it was lost.
        for (var d = dateOf(w);
            d.isBefore(today);
            d = DateTime(d.year, d.month, d.day + 1)) {
          final run = og.generator[isoDay(d)];
          // a25fix3 (battery-1): a past day decides "the reading holds
          // it" as today does ([lowHourToday]), with a fixed hour for the
          // day's lowest point (its forecast is gone): a reading from
          // midday on holds a run set before that day; one in the morning
          // (u2plan, D30: before the run) does not. Before, the run set
          // the evening before was added on top of a reading taken after
          // it the next morning (25% became 85% overnight).
          if (run != null &&
              !_readAfter(run, d, at, lowHour: _kPastDayLowHour)) {
            genBefore += run.kwh;
          }
        }
      }
    }
    final hs = [
      for (final (i, d) in inputs.indexed)
        _hoursOf(d, fromWall: i == 0 ? fromWall : null),
    ];
    final nowIn = sameDate(nowWall, today) ? 0 : null;
    final perHour0 = inputs.isNotEmpty && inputs.first.away
        ? og.awayKwhPerDay / 24
        : og.baseKwhPerDay / 24;
    return _Ctx(
      og,
      hs,
      [for (final d in inputs) d.day],
      valid
          ? min(og.usableKwh, og.usableAt(lvl) + genBefore)
          : og.usableKwh / 2,
      pre,
      !valid,
      nowIn,
      nowWall.hour + nowWall.minute / 60,
      away: [for (final d in inputs) d.away],
      readAtUtc: valid ? at : null,
      readTodayUtc: fromWall == null ? null : at,
      // fixer 41 (r109): never later than a past day's hour: on a grey
      // day the unclamped low is at 23:00, so a reading after the run
      // never held it and the run was counted twice.
      lowHourToday: fromWall == null || inputs.isEmpty
          ? null
          : min(_lowestOfDay(_hoursOf(inputs.first), perHour0),
              _kPastDayLowHour),
    );
  }

  /// The round trip ([offGridRoundTrip]) and what an hour's balance
  /// ([net]: sun minus use, kWh) changes in the battery: what is over goes
  /// in whole, what is short takes 1 / [rt] out (R6-B, §1.13).
  double get rt => offGridRoundTrip(og.chem);
  double _stored(double net) => net >= 0 ? net : net / rt;

  /// R3-B (§9.4): the fixed use per hour on day [i], kWh.
  double _perHour(int i) =>
      (i < away.length && away[i] ? og.awayKwhPerDay : og.baseKwhPerDay) / 24;

  /// R3-B (§9.3): the battery after an hour's balance [net] from [s]
  /// (usable kWh, before the cap), and the sun it did not take ([over]).
  /// Lead-acid above [kLeadAcidBulkPct] takes at most its absorption
  /// rate ([kLeadAcidAbsorptionHours]).
  ({double s, double over}) _after(double s, double net) {
    if (net < 0 || og.chem != BatteryChem.leadAcid) {
      return (s: s + _stored(net), over: 0);
    }
    final knee = og.usableAt(kLeadAcidBulkPct);
    final cap = og.usableKwh;
    final toKnee = max(0.0, knee - s);
    if (knee >= cap || net <= toKnee) return (s: s + net, over: 0);
    final rate = (100 - kLeadAcidBulkPct) /
        100 *
        og.batteryKwh /
        kLeadAcidAbsorptionHours;
    final from = max(s, knee);
    final rest = net - toKnee;
    final taken = min(rest, min(rate, max(0.0, cap - from)));
    return (s: from + taken, over: rest - taken);
  }

  /// Per day, the hour (0..23) at whose end the battery is lowest, first
  /// time; only hours still to come today and inside the reckoning.
  List<int?> _lowestHours(List<List<double>> loads) {
    final out = List<int?>.filled(hours.length, null);
    final cap = og.usableKwh;
    var s = max(0.0, startKwh - _perHour(0) * preHours / rt);
    for (var i = 0; i < hours.length; i++) {
      final h = hours[i];
      final perHour = _perHour(i);
      double? low;
      for (var k = 0; k < 24; k++) {
        s = _after(s, h.pv[k] - perHour * h.share[k] - loads[i][k])
            .s
            .clamp(0.0, cap);
        if (h.share[k] <= 0) continue;
        // The same rule as in simulate: the hour going on now still
        // counts (impl3-12: after 23:00 no hour of today was left).
        if (i == nowDay && k + 1 <= nowHour) continue;
        if (low == null || s < low - 1e-9) {
          low = s;
          out[i] = k;
        }
      }
    }
    return out;
  }

  /// [withGenerator] false: as if no generator ran (what it changes).
  _Run simulate(List<List<double>> loads, {bool withGenerator = true}) {
    final cap = og.usableKwh;
    final r = _Run(hours.length);
    var s = startKwh - _perHour(0) * preHours / rt;
    var lostBefore = 0.0;
    if (s < 0) {
      lostBefore = -s * rt;
      s = 0;
    }
    for (var i = 0; i < hours.length; i++) {
      final h = hours[i];
      final perHour = _perHour(i);
      r.start[i] = s;
      var low = s, spill = 0.0, short = i == 0 ? lostBefore : 0.0;
      var pv = 0.0, base = 0.0;
      for (var k = 0; k < 24; k++) {
        final b = perHour * h.share[k];
        if (i == nowDay && r.now == null && k + 1 > nowHour) {
          // The level now: the part of this hour that has gone by.
          final share = min(1.0, h.share[k]);
          final f = share <= 0
              ? 0.0
              : ((nowHour - (k + 1 - share)) / share).clamp(0.0, 1.0);
          r.now = (s + f * (_after(s, h.pv[k] - b - loads[i][k]).s - s))
              .clamp(0.0, cap);
        }
        // The generator, from the start of its hour (never above full).
        if (withGenerator && genAt[i] == k) {
          final before = s;
          if (og.chem == BatteryChem.leadAcid) {
            // fixer 41 (r116): lead-acid takes the generator as it takes
            // the sun: above [kLeadAcidBulkPct] at most the absorption
            // rate per hour of the run (whole hours, the run's own length).
            final run = og.generator[isoDay(days[i])];
            final hrs = max(1, (run?.hours ?? 1).ceil());
            for (var j = 0; j < hrs; j++) {
              s = min(cap, _after(s, gen[i] / hrs).s);
            }
            s = max(s, before);
          } else {
            s = max(s, min(cap, s + gen[i]));
          }
          r.genIn[i] = s - before;
        }
        pv += h.pv[k];
        base += b;
        final next = _after(s, h.pv[k] - b - loads[i][k]);
        s = next.s;
        spill += next.over;
        if (s > cap) {
          spill += s - cap;
          s = cap;
        }
        // Still to come (R6-B, §1.14): not the hours gone by today, nor
        // those before the reckoning starts.
        final ahead = h.share[k] > 0 && !(i == nowDay && k + 1 <= nowHour);
        if (s < 0) {
          // What the house did not get (out of the battery: with the loss).
          short += -s * rt;
          s = 0;
          if (ahead) r.emptyHour[i] ??= k;
        }
        if (s < low) low = s;
        if (ahead && (r.lowAhead[i] == null || s < r.lowAhead[i]! - 1e-9)) {
          r.lowAhead[i] = s;
          r.lowHour[i] = k;
        }
      }
      r.pv[i] = pv;
      r.base[i] = base;
      r.end[i] = s;
      r.min[i] = low;
      r.spill[i] = spill;
      r.short[i] = short;
    }
    return r;
  }

  /// [withRun] is no worse than [before] from day [from] on: no day sinks
  /// lower than it would anyway or below the reserve, and none runs
  /// emptier.
  bool fits(_Run withRun, _Run before, int from) {
    final reserve = og.reserveKwh;
    for (var k = from; k < hours.length; k++) {
      if (withRun.end[k] < min(before.end[k], reserve) - 1e-6) return false;
      if (withRun.min[k] < min(before.min[k], reserve) - 1e-6) return false;
      if (withRun.short[k] > before.short[k] + 1e-6) return false;
    }
    return true;
  }

  /// What may still be used on day [i] (in its sunniest remaining hour)
  /// with [loads] already planned: found by halving, rounded down to
  /// 0.1 kWh.
  double spare(List<List<double>> loads, _Run before, int i) {
    final h = hours[i];
    var best = -1;
    for (var k = 0; k < 24; k++) {
      if (i == nowDay && k + 1 <= nowHour) continue;
      if (best < 0 || h.pv[k] > h.pv[best]) best = k;
    }
    if (best < 0) return 0;
    bool ok(double x) {
      final trial = [for (final l in loads) List.of(l)];
      trial[i][best] += x;
      return fits(simulate(trial), before, i);
    }

    var lo = 0.0, hi = og.usableKwh + h.pv.fold(0.0, (a, b) => a + b);
    if (!ok(0.05)) return 0;
    if (ok(hi)) return (hi * 10).floorToDouble() / 10;
    for (var n = 0; n < 24; n++) {
      final mid = (lo + hi) / 2;
      if (ok(mid)) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (lo * 10).floorToDouble() / 10;
  }
}

/// The day between today and [tight] (both left out) with the most sun,
/// when it has more than today; null otherwise. Where "do it sooner"
/// can point to (background/scheduler.dart, batteryTightLine). u2plan
/// (D31): never a day of the away period ([BudgetDay.away]): nobody is
/// home to do the laundry then.
DateTime? sunnierDayBefore(OffGridOutlook outlook, DateTime tight) {
  if (outlook.days.isEmpty) return null;
  BudgetDay? best;
  for (final d in outlook.days.skip(1)) {
    if (!d.day.isBefore(tight)) break;
    if (d.away) continue;
    if (best == null || d.pvKwh > best.pvKwh) best = d;
  }
  if (best == null || best.pvKwh <= outlook.days.first.pvKwh) return null;
  return best.day;
}

/// Off-grid on a grey day: the battery goes first (usability review of 6
/// November 2026, point 1). When today ([tab] 0) still has enough but the
/// battery gets tight on a coming day, and the grey-day [advice] would
/// wait for that day or a later one (or has nothing better to say), the
/// advice is "do it sooner": the first tight day, else null. The battery
/// card says the same, so the two cards never contradict each other.
DateTime? batteryBeforeWaiting(
    OffGridOutlook? outlook, ({LowSun kind, DayOutlook? day}) advice,
    {int tab = 0}) {
  if (outlook == null || tab != 0 || outlook.days.isEmpty) return null;
  if (outlook.days.first.tight) return null;
  final ahead = outlook.firstTightAhead;
  if (ahead == null) return null;
  final tight = outlook.days[ahead].day;
  return switch (advice.kind) {
    LowSun.waitFor => advice.day!.day.isBefore(tight) ? null : tight,
    LowSun.bestChance => null,
    LowSun.generic => tight,
  };
}
