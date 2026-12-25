import 'dart:math';

import '../config.dart'
    show
        gridVoltsByCountryEnabled,
        oneHousePlanEnabled,
        ownPowerLimitEnabled,
        stickyPlanEnabled;
import 'ev_charge.dart' show evChargeKw, evPhaseVolts;
import 'day_plan.dart';
import 'place_clock.dart';
import 'pv_model.dart';
import 'pv_system.dart';
import 'season_normal.dart' show typicalDayKwhOn;
import 'solar_position.dart';

/// Long, steady loads (an electric car, a hot-water boiler). They do not
/// join the washer/dishwasher chain: they get the sun that is left over
/// after those runs, each in its own window.

/// The boiler the household has.
///
/// [solarElectric]: a solar water heater with an electric element that
/// tops it up (only offered with [solarBoilerEnabled]). The collector
/// does most of the work on a sunny day, so the element runs at an
/// electric boiler's power for a shorter top-up.
enum BoilerKind { none, electric, heatPump, solarElectric }

/// Power while running and how long a daily heat-up takes (own rough
/// assumptions, see internal notes).
///
/// R3-B (review 6, §8.4, §25.7): [kw] and [hours] are the user's own
/// numbers from "Meer details"; null = the assumption.
({double kw, Duration duration}) boilerProfile(BoilerKind k,
    {double? kw, double? hours}) {
  final own = switch (k) {
    BoilerKind.electric => (kw: 2.0, duration: const Duration(hours: 2)),
    BoilerKind.heatPump => (kw: 0.6, duration: const Duration(hours: 6)),
    // Own rough assumption: the element of an electric boiler, for half
    // its heat-up; the user's own numbers in "Meer details" override it.
    BoilerKind.solarElectric => (kw: 2.0, duration: const Duration(hours: 1)),
    BoilerKind.none => (kw: 0.0, duration: Duration.zero),
  };
  if (k == BoilerKind.none) return own;
  return (
    kw: kw ?? own.kw,
    duration: hours == null
        ? own.duration
        : Duration(minutes: (hours * 60).round()),
  );
}

/// A boiler's power and heat-up time ([boilerProfile], or the user's).
typedef BoilerProfile = ({double kw, Duration duration});

/// One piece of advice: a window, and for the car the charging current.
class FlexAdvice {
  final DateTime fromUtc;
  final DateTime toUtc;

  /// Charging current per phase (car only).
  final int? amps;

  /// The highest current set for the charger: it tells the voltage in the
  /// United States ([evPhaseVolts]; car only).
  final int? maxAmps;

  /// Roughly how much of the roof's power it gets, kWh (an estimate).
  final double kwh;
  const FlexAdvice(
      {required this.fromUtc, required this.toUtc, this.amps, this.maxAmps, required this.kwh});
}

/// Power left per step after the house's base load and the planned runs
/// (heavy during their heating phase, light afterwards).
List<double> residualAfterRuns(
    List<WeatherStep> steps, List<double> surplus, DayPlan plan) {
  return [
    for (var i = 0; i < steps.length; i++)
      max(0.0, surplus[i] - _runsKw(plan, steps[i]))
  ];
}

/// The average power the planned runs draw during step [s]: each run's
/// heating phase and its lighter rest, by how much of the step they cover.
double _runsKw(DayPlan plan, WeatherStep s) {
  final from = s.startUtc, to = s.startUtc.add(s.duration);
  double overlap(DateTime a, DateTime b) {
    final start = a.isAfter(from) ? a : from;
    final end = b.isBefore(to) ? b : to;
    return end.isAfter(start)
        ? end.difference(start).inSeconds / s.duration.inSeconds
        : 0;
  }

  var kw = 0.0;
  for (final r in plan.runs) {
    final heatEnd = r.startUtc.add(r.appliance.peakDuration);
    // After heating, a washer or dishwasher draws little (pump, motor).
    kw += overlap(r.startUtc, heatEnd) * r.appliance.peakKw +
        overlap(heatEnd, r.endUtc) * min(0.15, r.appliance.peakKw);
  }
  return kw;
}

/// [residual] without the steps that are over at [nowUtc]: advice for
/// today never points at hours that have passed.
List<double> _fromNow(
        List<WeatherStep> steps, List<double> residual, DateTime? nowUtc) =>
    nowUtc == null
        ? residual
        : [
            for (var i = 0; i < residual.length; i++)
              steps[i].startUtc.add(steps[i].duration).isAfter(nowUtc)
                  ? residual[i]
                  : 0.0
          ];

/// [t], or the next half hour after [nowUtc] when [t] is earlier.
DateTime _notBefore(DateTime t, DateTime? nowUtc) {
  if (nowUtc == null) return t;
  final next = roundToHalfHour(nowUtc, up: true);
  return t.isBefore(next) ? next : t;
}

/// The lowest charging current a car takes, per phase (IEC 61851: 6 A).
const kEvMinAmps = 6;

/// kW per ampere on one phase: 230 V, or the country's charging voltage
/// with [gridVoltsByCountryEnabled] ([useEvGridOf]).
double get kEvKwPerAmpPhase => _evVoltsPerPhase / 1000;
double _evVoltsPerPhase = 230;

/// The voltage one charging phase runs at in [iso]'s homes. Only where an
/// official source was opened; everywhere else 230 V (IEC 60038).
/// US: Level 2 home charging is 240 V (U.S. DOE, Alternative Fuels Data
/// Center, https://afdc.energy.gov/fuels/electricity-charging-home,
/// opened 4 Dec 2026). Not yet: CA, BR, JP and the IT grids without a
/// neutral (BE, NO), where the power also depends on how the charger is
/// wired (review 2026-12): no source opened, so no guess.
double evVoltsPerPhase(String iso) => switch (iso.toUpperCase()) {
      'US' => 240,
      _ => 230,
    };

/// Sets [kEvKwPerAmpPhase] for the settings' country (Today's load).
void useEvGridOf(String iso) => _evVoltsPerPhase =
    gridVoltsByCountryEnabled ? evVoltsPerPhase(iso) : 230;

/// [evAdvice]: a shorter window at a higher current replaces the longest
/// one only when it gives the car clearly more own sun: a tenth more and at
/// least half a kWh. OWN CHOICE, not from a source: below it the longer
/// window at a low current is as good and easier on the house's connection.
const kEvShorterGain = 0.10;
const kEvShorterMinKwh = 0.5;

/// The car: the longest stretch where at least the minimum charging power
/// (6 A) is left, or a shorter one at a higher current when that gives
/// clearly more own sun ([kEvShorterGain]). The current is set so that most of that
/// stretch (the lowest quarter excepted) is covered by the sun. With
/// [nowUtc] (today) only the hours still to come count.
///
/// R3-C (review 6, §8.2, E-21): no longer on a "sunny day" only: a large
/// roof gives the minimum on a mixed day too, and the rule itself (an
/// hour or more on end above the minimum) is strict enough. [verdict] is
/// kept for the callers; the card adds "deels van het net" when the day
/// is not sunny ([evPartGrid]).
FlexAdvice? evAdvice({
  required List<WeatherStep> steps,
  required List<double> residual,
  required DayVerdict verdict,
  required int phases,
  required int maxAmps,
  DateTime? nowUtc,
  List<BusySpan> busy = const [],
  int minAmps = kEvMinAmps,
  String? cc,
  ({DateTime fromUtc, DateTime toUtc})? keep,
}) {
  // A stored or imported value below the 6 A minimum would make
  // clamp(minAmps, maxAmps) throw; no advice then, as in [evSlowCharge].
  // [minAmps]: the car's own lowest current ([ownEvMinAmpsEnabled]).
  if (minAmps < kEvMinAmps) minAmps = kEvMinAmps;
  if (phases <= 0 || steps.isEmpty || maxAmps < minAmps) {
    return null;
  }
  residual = _fromNow(steps, residual, nowUtc);
  // A-13 (kOneHousePlan) and A-14 (kOwnPowerLimit): no charging while a
  // heavy run heats or the boiler's block runs ([carBusy]).
  if (busy.isNotEmpty && (oneHousePlanEnabled || ownPowerLimitEnabled)) {
    residual = [
      for (var i = 0; i < residual.length; i++)
        _touches(busy, steps[i]) ? 0.0 : residual[i]
    ];
  }
  // The kW per ampere at each current ([evPhaseVolts]: 120 V up to 16 A
  // on one phase in the United States), as the car's price line counts.
  double kwPerAmp(int a) => evPhaseVolts(cc, phases, a, maxAmps: maxAmps) / 1000 * phases;
  final minKw = minAmps * kwPerAmp(minAmps);
  // Group L (yield, round 3): between equally long stretches the one with
  // the most sun wins, as the day's window does ([buildDayPlan]); before,
  // a weak morning beat an equally long strong afternoon by being first.
  var bestStart = -1, bestLen = 0, curStart = -1;
  var bestSum = 0.0, curSum = 0.0;
  for (var i = 0; i <= residual.length; i++) {
    final ok = i < residual.length && residual[i] >= minKw;
    if (ok && curStart < 0) {
      curStart = i;
      curSum = 0;
    }
    if (ok) curSum += residual[i];
    if (!ok && curStart >= 0) {
      final len = i - curStart;
      if (len > bestLen || (len == bestLen && curSum > bestSum)) {
        bestLen = len;
        bestStart = curStart;
        bestSum = curSum;
      }
      curStart = -1;
    }
  }
  final stepH = steps.first.duration.inMinutes / 60;
  if (bestStart < 0 || bestLen * stepH < 1) return null;
  // The current for a stretch: the highest its sun covers in all but the
  // lowest quarter of the steps.
  int ampsFor(List<double> sorted) {
    final p25 = sorted[(sorted.length - 1) ~/ 4];
    var amps = minAmps;
    for (var a = minAmps + 1; a <= maxAmps; a++) {
      if (a * kwPerAmp(a) <= p25 + 1e-9) amps = a;
    }
    return amps;
  }

  double sunKwh(int start, int len) {
    final amps = ampsFor(residual.sublist(start, start + len)..sort());
    final kw = amps * kwPerAmp(amps);
    var kwh = 0.0;
    for (var i = start; i < start + len; i++) {
      kwh += min(residual[i], kw) * stepH;
    }
    return kwh;
  }

  // One current holds for the whole window, so a long weak start or end
  // keeps it low while the middle of the day sends most of the sun away.
  // A shorter window at a higher current then gives the car more own sun
  // ([kEvShorterGain], [kEvShorterMinKwh]).
  {
    final whole = sunKwh(bestStart, bestLen);
    var most = max(whole * (1 + kEvShorterGain), whole + kEvShorterMinKwh);
    (int, int)? shorter;
    for (var i = 0; i < residual.length; i++) {
      for (var j = i; j < residual.length && residual[j] >= minKw; j++) {
        final len = j - i + 1;
        if (len * stepH < 1) continue;
        final kwh = sunKwh(i, len);
        if (kwh > most + 1e-9) {
          most = kwh;
          shorter = (i, len);
        }
      }
    }
    if (shorter case (final start, final len)?) {
      bestStart = start;
      bestLen = len;
      bestSum = 0;
      for (var i = start; i < start + len; i++) {
        bestSum += residual[i];
      }
    }
  }
  // Ronde 6, groep AC (V13): the window advised before ([keep]) stays
  // while every step in it still gives the car its minimum (within
  // [kStickyWindowSlack], the noise of a forecast update) and it holds at
  // least (1 − [kStickyWindowSlack]) of the new stretch's sun.
  DateTime? keptFrom, keptTo;
  if (keep != null && stickyPlanEnabled) {
    // Only the part still to come (today: from the next half hour on).
    final kf = _notBefore(keep.fromUtc, nowUtc);
    var first = -1, last = -1, sum = 0.0;
    var ok = keep.toUtc.difference(kf) >= const Duration(hours: 1);
    for (var i = 0; ok && i < steps.length; i++) {
      final a = steps[i].startUtc, b = a.add(steps[i].duration);
      if (!b.isAfter(kf) || !a.isBefore(keep.toUtc)) continue;
      if (residual[i] < (1 - kStickyWindowSlack) * minKw) ok = false;
      if (first < 0) first = i;
      last = i;
      sum += residual[i];
    }
    // The window the new stretch gives, to see whether the kept one is
    // another.
    final freshFrom = _notBefore(
        roundToHalfHour(steps[bestStart].startUtc, up: true), nowUtc);
    final freshTo = roundToHalfHour(
        steps[bestStart + bestLen - 1].startUtc.add(steps.first.duration),
        up: false);
    if (ok &&
        first >= 0 &&
        (kf != freshFrom || keep.toUtc != freshTo) &&
        sum >= (1 - kStickyWindowSlack) * bestSum &&
        sunKwh(first, last - first + 1) >=
            (1 - kStickyWindowSlack) * sunKwh(bestStart, bestLen)) {
      bestStart = first;
      bestLen = last - first + 1;
      keptFrom = kf;
      keptTo = keep.toUtc;
    }
  }
  final amps =
      ampsFor(residual.sublist(bestStart, bestStart + bestLen)..sort());
  final kw = amps * kwPerAmp(amps);
  final from = keptFrom ??
      _notBefore(roundToHalfHour(steps[bestStart].startUtc, up: true), nowUtc);
  final to = keptTo ??
      roundToHalfHour(
          steps[bestStart + bestLen - 1].startUtc.add(steps.first.duration),
          up: false);
  // Review (car): the stretch is an hour or more, but rounding to whole
  // half hours can leave less; the rule is an hour on end.
  if (to.difference(from) < const Duration(hours: 1)) return null;
  // Update 1 (u1money, low of dim 23): only the sun inside the advised
  // window counts ([from, to), whole half hours from the next one), not
  // the whole stretch; else "van je dak" promised more than the window
  // gives and the car's rest came out too small.
  var kwh = 0.0;
  for (var i = bestStart; i < bestStart + bestLen; i++) {
    final a = steps[i].startUtc, b = a.add(steps[i].duration);
    final lo = a.isAfter(from) ? a : from, hi = b.isBefore(to) ? b : to;
    if (!hi.isAfter(lo)) continue;
    kwh += min(residual[i], kw) * hi.difference(lo).inMinutes / 60;
  }
  return FlexAdvice(fromUtc: from, toUtc: to, amps: amps, maxAmps: maxAmps, kwh: kwh);
}

/// A stretch of time in which the car should not charge (A-13): a heavy
/// run's heating, or an electric boiler's time-switch block.
typedef BusySpan = ({DateTime fromUtc, DateTime toUtc});

bool _touches(List<BusySpan> busy, WeatherStep s) {
  final end = s.startUtc.add(s.duration);
  return busy.any((b) => b.fromUtc.isBefore(end) && b.toUtc.isAfter(s.startUtc));
}

/// A-13 (E10, [oneHousePlanEnabled]): the times of [plan]'s day in which
/// the car should not charge, so that the house runs its large loads one
/// after another: the heating phase (with the timer's step) of each
/// planned run of at least [kSmallLoadKw], and the block of a boiler's
/// time switch ([boiler] on the local date [day]) when it draws at least
/// [kSmallLoadKw] ([boilerKw]; a smaller one may run alongside). Empty
/// when no switch asks for it. With [overKw] (A-14, the own power limit
/// alone) only the loads that draw more than it count: below it the car
/// and that load fit under the limit together, and waiting would only
/// cost the car own sun.
///
/// Ronde 8 (AF22): with [overKw] (the own power limit) and [sunKw] (the
/// panels' own power in the plan's sun window, [ownSunKwAt]), the limit
/// holds for what the house takes from the grid: a load counts only when
/// it comes above [overKw] plus the least own sun while it heats.
List<BusySpan> carBusy(DayPlan plan,
    {BoilerClock? boiler,
    double boilerKw = 0,
    DateTime? day,
    double? overKw,
    double Function(DateTime t)? sunKw}) {
  if (!oneHousePlanEnabled && !ownPowerLimitEnabled) return const [];
  bool counts(double kw, DateTime from, DateTime to) =>
      kw >= kSmallLoadKw &&
      (overKw == null ||
          kw >
              overKw +
                  (sunKw == null ? 0.0 : leastSunKw(sunKw, from, to)) +
                  1e-9);
  final out = <BusySpan>[
    for (final r in plan.runs)
      if (counts(r.appliance.peakKw, r.startUtc,
          r.startUtc.add(r.appliance.peakDuration)))
        (
          fromUtc: r.startUtc,
          toUtc: r.startUtc
              .add(r.appliance.peakDuration + timerSlackOf(r.appliance)),
        ),
  ];
  if (boiler != null && day != null && boiler.hours > 0) {
    final from = placeDateUtc(day.year, day.month, day.day, boiler.fromHour);
    final to = placeDateUtc(day.year, day.month, day.day, boiler.toHour);
    if (counts(boilerKw, from, to)) out.add((fromUtc: from, toUtc: to));
  }
  return out;
}

/// Ronde 8 (AF22): the panels' own power (kW, [acKw] per step of
/// [steps]) at a moment inside [plan]'s sun window; 0 outside it, without
/// a window, or without the roof's figures. What the own power limit
/// counts against: the house's draw minus its own sun.
double Function(DateTime t) ownSunKwAt(
    DayPlan plan, List<WeatherStep> steps, List<double> acKw) {
  final from = plan.windowStartUtc, to = plan.windowEndUtc;
  if (from == null ||
      to == null ||
      steps.isEmpty ||
      acKw.length != steps.length) {
    return (_) => 0.0;
  }
  return (t) {
    if (t.isBefore(from) || !t.isBefore(to)) return 0.0;
    for (var i = 0; i < steps.length; i++) {
      final a = steps[i].startUtc;
      if (!t.isBefore(a) && t.isBefore(a.add(steps[i].duration))) {
        final v = acKw[i];
        return v.isFinite && v > 0 ? v : 0.0;
      }
    }
    return 0.0;
  };
}

/// Ronde 8 (AF22): the least of [sunKw] over [from]–[to], in 5-minute
/// slices (the careful side: the limit must hold at every moment).
double leastSunKw(
    double Function(DateTime t) sunKw, DateTime from, DateTime to) {
  var least = sunKw(from);
  for (var t = from.add(const Duration(minutes: 5));
      t.isBefore(to);
      t = t.add(const Duration(minutes: 5))) {
    least = min(least, sunKw(t));
  }
  return least;
}

/// R3-C (review 6, §8.2): on a day that is not sunny the sun covers the
/// car's window only in part: the card says "deels van het net".
bool evPartGrid(DayVerdict verdict) => verdict != DayVerdict.zonnig;

/// What is left after the car charges as [ev] advises, a step counting
/// when it starts inside the window. Group Q (round 4): the app itself
/// uses [residualAfterCar] (weighted by the part of a step the window
/// covers) for the boiler and the small devices; this rule stays for the
/// sums that were pinned on it.
List<double> residualAfterEv(List<WeatherStep> steps, List<double> residual,
    FlexAdvice? ev, int phases, {String? cc}) {
  if (ev == null) return residual;
  final kw = evChargeKw(phases, ev.amps!, cc: cc, maxAmps: ev.maxAmps);
  return [
    for (var i = 0; i < steps.length; i++)
      !steps[i].startUtc.isBefore(ev.fromUtc) &&
              steps[i].startUtc.isBefore(ev.toUtc)
          ? max(0.0, residual[i] - kw)
          : residual[i]
  ];
}

/// [residual] minus what a car draws in its window [ev] on [phases],
/// weighted by how much of each step the window covers (a step half
/// inside loses half the car's power over the step). Unlike
/// [residualAfterEv] (a step counts when it starts inside), so a second
/// car never gets the sun of a half step the first car already uses.
List<double> residualAfterCar(List<WeatherStep> steps, List<double> residual,
    FlexAdvice? ev, int phases, {String? cc}) {
  if (ev == null || phases <= 0 || ev.amps == null) return residual;
  final kw = evChargeKw(phases, ev.amps!, cc: cc, maxAmps: ev.maxAmps);
  return [
    for (var i = 0; i < steps.length; i++)
      () {
        final a = steps[i].startUtc, b = a.add(steps[i].duration);
        final lo = a.isAfter(ev.fromUtc) ? a : ev.fromUtc;
        final hi = b.isBefore(ev.toUtc) ? b : ev.toUtc;
        final part = hi.isAfter(lo)
            ? hi.difference(lo).inSeconds / steps[i].duration.inSeconds
            : 0.0;
        return max(0.0, residual[i] - kw * part);
      }()
  ];
}

/// The second car's sun window (kSecondCar, 18 Dec 2026): [evAdvice] on
/// what is left after the first car charges in its window [first] on
/// [firstPhases] ([residualAfterCar]). So the two cars never count the
/// same sun twice: where the first car takes the surplus, the second
/// gets what remains, or a window elsewhere in the day, or none. The
/// second car's lowest current is the norm's 6 A.
FlexAdvice? secondEvAdvice({
  required List<WeatherStep> steps,
  required List<double> residual,
  required DayVerdict verdict,
  required FlexAdvice? first,
  required int firstPhases,
  required int phases,
  required int maxAmps,
  DateTime? nowUtc,
  List<BusySpan> busy = const [],
  String? cc,
}) =>
    evAdvice(
        steps: steps,
        residual: residualAfterCar(steps, residual, first, firstPhases, cc: cc),
        verdict: verdict,
        phases: phases,
        maxAmps: maxAmps,
        nowUtc: nowUtc,
        busy: busy,
        cc: cc);

/// A setting for the boiler's time switch: from [fromHour]:00 to
/// [toHour]:00 on the town's clock. Whole hours, because every time switch
/// can do those, and wall-clock time, because that is what it runs on.
class BoilerClock {
  final int fromHour;
  final int toHour;
  const BoilerClock(this.fromHour, this.toHour);

  int get hours => toHour - fromHour;

  @override
  bool operator ==(Object other) =>
      other is BoilerClock &&
      other.fromHour == fromHour &&
      other.toHour == toHour;

  @override
  int get hashCode => Object.hash(fromHour, toHour);

  @override
  String toString() => 'BoilerClock($fromHour-$toHour)';
}

/// The boiler setting the user last saw or set on the card (ui/today/
/// flex_card.dart), with the kind of boiler and the clock's offset from
/// UTC then (summer or winter time). Stored as "kind|from|to|offset"
/// under [boilerClockKey].
///
/// Logic cycle 2, round 2: the battery's sum counts the boiler in this
/// same block ([boilerClock]'s `keep`), not in the best block of the
/// moment, so the card and the battery speak of one time switch.
typedef BoilerClockMemory = ({BoilerKind kind, BoilerClock clock, int offset});

/// Where [BoilerClockMemory] is kept (SharedPreferencesAsync).
const boilerClockKey = 'boiler_klok_v1';

/// [BoilerClockMemory] from its stored text; null when missing or
/// unreadable.
BoilerClockMemory? parseBoilerClockMemory(String? raw) {
  final p = raw?.split('|');
  if (p == null || p.length != 4) return null;
  final kind = BoilerKind.values.where((k) => k.name == p[0]).firstOrNull;
  final from = int.tryParse(p[1]), to = int.tryParse(p[2]);
  final offset = int.tryParse(p[3]);
  if (kind == null || from == null || to == null || offset == null) {
    return null;
  }
  return (kind: kind, clock: BoilerClock(from, to), offset: offset);
}

/// The stored text of [m].
String boilerClockMemoryText(BoilerClockMemory m) =>
    '${m.kind.name}|${m.clock.fromHour}|${m.clock.toHour}|${m.offset}';

/// Minutes the town's clock is ahead of UTC on [day] (a wall date), at
/// noon. Changes with summer and winter time.
int clockOffsetMinutes(DateTime day) {
  final noon = DateTime(day.year, day.month, day.day, 12);
  return DateTime.utc(day.year, day.month, day.day, 12)
      .difference(placeToUtc(noon))
      .inMinutes;
}

/// Whole hours a heat-up needs: the time switch block.
int boilerClockHours(BoilerKind kind, {BoilerProfile? profile}) =>
    ((profile ?? boilerProfile(kind)).duration.inMinutes / 60).ceil();

/// Per wall-clock hour (0..23): what the boiler can take from the sun on a
/// clear day, and the whole surplus, in kWh. The average over [today] and
/// every 7th day of the coming four weeks, but only days on the same clock
/// as today: after a change to summer or winter time the switch must move,
/// so the setting is for the time until then.
({List<double> capped, List<double> raw, double acKwh}) _clearDayHours({
  required PvSystem system,
  required double latitude,
  required double longitude,
  required BoilerKind kind,
  required bool someoneHome,
  required DateTime today,
  double heatingKw = 0,
  BoilerProfile? profile,
}) {
  final kw = (profile ?? boilerProfile(kind)).kw;
  final base = baseLoadKw(someoneHome: someoneHome, heatingKw: heatingKw);
  final offset = clockOffsetMinutes(today);
  final days = [
    for (var k = 0; k <= 28; k += 7)
      // By fields: a local day is not always 24 h.
      DateTime(today.year, today.month, today.day + k)
  ].where((d) => clockOffsetMinutes(d) == offset).toList();
  final capped = List.filled(24, 0.0), raw = List.filled(24, 0.0);
  var acKwh = 0.0;
  for (final d in days) {
    for (var h = 0; h < 24; h++) {
      // Four quarters per hour, each at its middle.
      for (var q = 0; q < 4; q++) {
        final utc = placeDateUtc(d.year, d.month, d.day, h, q * 15 + 7, 30);
        final sun = solarPosition(utc, latitude, longitude);
        if (!sun.isUp) continue;
        // A clear sky (Haurwitz 1945), as for stations without radiation.
        final cosZ = cos(sun.zenithDeg * pi / 180);
        final ghi = haurwitzGhi(cosZ);
        final split = erbsSplit(ghi, sun.zenithDeg);
        final ac = acPowerKw(
            system,
            WeatherStep(
                startUtc: utc,
                duration: const Duration(minutes: 15),
                ghi: ghi,
                dni: split.dni,
                dhi: split.dhi,
                temperatureC: 15,
                windMs: 3),
            sun);
        final surplus = max(0.0, ac - base);
        capped[h] += min(surplus, kw) / 4 / days.length;
        raw[h] += surplus / 4 / days.length;
        acKwh += ac / 4 / days.length;
      }
    }
  }
  return (capped: capped, raw: raw, acKwh: acKwh);
}

/// One time-switch setting for the boiler that holds for the coming weeks,
/// so nobody has to turn the switch every day: the block of whole hours
/// (its heat-up time) with the most sun on a clear day. With the same sun
/// the block nearer the middle of the day wins: more margin on a cloudy
/// morning or evening.
///
/// [keep] is the setting the user already has. It stays as long as it
/// gives at least 95% of the best block (and 85% of its whole surplus, the
/// margin for a cloudy hour), so a small shift of the sun over the season
/// does not ask for a new setting.
///
/// Null when even a clear day covers less than half of a heat-up: then the
/// night is the better choice in these weeks.
///
/// Audit of 9 December 2026, error 8 (10 December 2026): also null where
/// the cheap hours win on average. [priceAt] is the contract's price of a
/// kWh at a wall time (day/night with band prices); null: not known, and
/// the rule above alone. A clear day is not an ordinary one: on an
/// ordinary day of the season the block gets about the typical day's
/// share of a clear day's sun ([typicalDayKwhOn], PVGIS typical years).
/// What a heat-up then still buys in the block's band, against all of it
/// in the cheapest band: the block wins only when
/// `f × dear > dear − cheap`, with `f` the share of a heat-up the sun
/// gives on an ordinary day (the clear day's share × typical / clear).
/// The sun's own value (a missed feed-in) is counted as nothing, so the
/// night only wins where it wins even then. In December and January
/// that is often the case (BE, FR heures creuses); in summer the block
/// stays.
BoilerClock? boilerClock({
  required PvSystem system,
  required double latitude,
  required double longitude,
  required BoilerKind kind,
  required bool someoneHome,
  required DateTime today,
  BoilerClock? keep,
  double heatingKw = 0,
  BoilerProfile? profile,
  double? Function(DateTime wall)? priceAt,
}) {
  if (kind == BoilerKind.none) return null;
  final n = boilerClockHours(kind, profile: profile);
  final hours = _clearDayHours(
      system: system,
      latitude: latitude,
      longitude: longitude,
      kind: kind,
      someoneHome: someoneHome,
      today: today,
      heatingKw: heatingKw,
      profile: profile);
  double sum(List<double> l, int from) =>
      l.sublist(from, from + n).fold(0.0, (a, b) => a + b);
  var best = -1.0, bestRaw = -1.0, bestI = -1;
  for (var i = 0; i + n <= 24; i++) {
    final c = sum(hours.capped, i), r = sum(hours.raw, i);
    if (c > best + 1e-6 || (c > best - 1e-6 && r > bestRaw)) {
      best = c;
      bestRaw = r;
      bestI = i;
    }
  }
  final p = profile ?? boilerProfile(kind);
  final need = p.kw * p.duration.inMinutes / 60;
  if (best < need / 2) return null;
  if (priceAt != null &&
      _cheapHoursWin(
          priceAt: priceAt,
          today: today,
          from: bestI,
          hours: n,
          clearShare: best / need,
          clearKwh: hours.acKwh,
          typicalKwh: typicalDayKwhOn(system, latitude, longitude, today))) {
    return null;
  }
  if (keep != null &&
      keep.hours == n &&
      keep.fromHour >= 0 &&
      keep.toHour <= 24 &&
      sum(hours.capped, keep.fromHour) >= 0.95 * best &&
      sum(hours.raw, keep.fromHour) >= 0.85 * bestRaw) {
    return keep;
  }
  return BoilerClock(bestI, bestI + n);
}

/// [boilerClock]'s price check (audit error 8): whether heating in the
/// cheapest band of [today] costs less on an ordinary day than the block
/// [from] .. [from] + [hours] with its share of the sun. False when a
/// price or the typical day is not known.
bool _cheapHoursWin({
  required double? Function(DateTime wall) priceAt,
  required DateTime today,
  required int from,
  required int hours,
  required double clearShare,
  required double clearKwh,
  required double? typicalKwh,
}) {
  if (typicalKwh == null || clearKwh <= 0) return false;
  // 6.18.1: the bands of an ordinary working day, so a weekend that is
  // cheap all day does not flip the advice for the coming weeks.
  var d = today;
  while (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
    d = DateTime(d.year, d.month, d.day + 1);
  }
  DateTime at(int h) => DateTime(d.year, d.month, d.day, h, 30);
  final all = [for (var h = 0; h < 24; h++) priceAt(at(h))];
  if (all.any((p) => p == null)) return false;
  final prices = all.cast<double>();
  // 6.11.1: the cheapest window of the same length, as for [dear].
  var cheap = double.infinity;
  for (var s = 0; s < 24; s++) {
    var sum = 0.0;
    for (var i = 0; i < hours; i++) {
      sum += prices[(s + i) % 24];
    }
    cheap = min(cheap, sum / hours);
  }
  var dear = 0.0;
  for (var h = from; h < from + hours; h++) {
    dear += prices[h];
  }
  dear /= hours;
  if (dear <= cheap) return false;
  final share = min(1.0, clearShare) * min(1.0, typicalKwh / clearKwh);
  return share * dear < dear - cheap;
}

/// How much of a day's sun reaches the boiler within its time switch.
enum BoilerSun { enough, part, little }

/// The sun within [clock] on [day] (a wall date), from the forecast: what
/// is left after the runs (and the car), against what a heat-up needs.
/// Enough from 80%, some sun from 40%.
BoilerSun boilerSunOn({
  required List<WeatherStep> steps,
  required List<double> residual,
  required BoilerClock clock,
  required DateTime day,
  required BoilerKind kind,
  BoilerProfile? profile,
}) {
  final p = profile ?? boilerProfile(kind);
  final from =
      placeDateUtc(day.year, day.month, day.day, clock.fromHour);
  final to = placeDateUtc(day.year, day.month, day.day, clock.toHour);
  var kwh = 0.0;
  for (var i = 0; i < steps.length; i++) {
    final s = steps[i];
    final a = s.startUtc.isAfter(from) ? s.startUtc : from;
    final end = s.startUtc.add(s.duration);
    final b = end.isBefore(to) ? end : to;
    if (!b.isAfter(a)) continue;
    kwh += min(residual[i], p.kw) * b.difference(a).inMinutes / 60;
  }
  final need = p.kw * p.duration.inMinutes / 60;
  if (kwh >= 0.8 * need) return BoilerSun.enough;
  if (kwh >= 0.4 * need) return BoilerSun.part;
  return BoilerSun.little;
}
