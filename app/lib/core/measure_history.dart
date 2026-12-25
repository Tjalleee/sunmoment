// Grafieken (owner, 21 Dec 2026: "Ik denk dat mensen ook grafieken van
// inkomende stroom, stroomprijzen en batterij niveaus willen, en ook wat
// apparaten gebruiken aan stroom wanneer daar actuele gegevens van zijn"):
// what the linked meter, inverter, battery, car charger and heat pump
// measured, in compact 5-minute bins for 48 hours, and the kWh per day for
// 35 days. Pure: no I/O, no Flutter (data/measure_log.dart stores it).
//
// A bin holds the mean of each series over the readings in it (and the
// last battery charge); a day holds the energy integrated reading by
// reading: the value of a reading times the time to the next one, only
// when that is at most [kMeasureMaxStep] (the readings come every 10 s
// while Today is open; a longer pause is a gap, never filled in). Gaps
// stay gaps: [measureSegments] breaks a line where bins are more than
// [kMeasureMaxGap] apart.
library;

import 'dart:math' as math;

import 'live_reading.dart';
import 'place_clock.dart' show isoDay, placeTime;

/// The width of one bin.
const kMeasureBin = Duration(minutes: 5);

/// How long the bins are kept.
const kMeasureKeepBins = Duration(hours: 48);

/// How many days of totals are kept.
const kMeasureKeepDays = 35;

/// Two readings further apart than this: the time between them is not
/// counted in a day's kWh (the app was closed, a device did not answer).
const kMeasureMaxStep = Duration(minutes: 2);

/// Bins further apart than this are not joined by a line.
const kMeasureMaxGap = Duration(minutes: 15);

/// The most one series can hold in a day (kWh): more is no measurement
/// (a fast car charger all day stays below it).
const kMeasureMaxDayKwh = 1000.0;

/// The series of a bin.
enum MeasureSeries {
  /// The grid: + taken, − fed in ([LiveReading.gridW]).
  grid('g'),

  /// The panels ([LiveReading.pvW]).
  pv('p'),

  /// The home battery: + discharging, − charging.
  battery('b'),

  /// The house: grid + panels + battery ([houseW]); only where all of
  /// them are known.
  house('h'),

  /// The car chargers ([LiveReading.evChargeW]).
  ev('e'),

  /// The heat pump ([LiveReading.heatPumpW]).
  heatPump('w');

  final String code;
  const MeasureSeries(this.code);
}

/// What the house uses in [r] (W): what comes from the grid, plus the
/// panels, plus what the battery gives (minus what it takes). Only when
/// the grid and the panels are measured, and the battery too when there
/// is one; never below 0 (two devices a second apart can disagree).
double? houseW(LiveReading r) {
  final g = r.gridW, pv = r.pvW, b = r.batteryW;
  if (g == null || pv == null) return null;
  final hasBattery =
      b != null || r.batterySocPct != null || r.batterySocs != null;
  if (hasBattery && b == null) return null;
  return math.max(0, g + pv + (b ?? 0));
}

/// The values of [r] per series.
Map<MeasureSeries, double> seriesOf(LiveReading r) => {
      if (r.gridW != null) MeasureSeries.grid: r.gridW!,
      if (r.pvW != null) MeasureSeries.pv: r.pvW!,
      if (r.batteryW != null) MeasureSeries.battery: r.batteryW!,
      if (houseW(r) != null) MeasureSeries.house: houseW(r)!,
      if (r.evChargeW != null) MeasureSeries.ev: r.evChargeW!,
      if (r.heatPumpW != null) MeasureSeries.heatPump: r.heatPumpW!,
    };

/// Group V: the share of the measured sun that stayed at home (0 … 1, a
/// charged battery included), over the [bins] in which both the panels
/// and the grid were measured; null with less than 0.1 kWh of such sun.
/// The day's totals cannot give it: they may cover other hours (an
/// inverter read all day, a P1 meter only in the evening, or from another
/// phone). What a discharging battery fed in is not sun sent away
/// ([ownSunW] in core/measured_sun.dart).
double? selfUsedShare(Iterable<MeasureBin> bins) {
  var sun = 0.0, out = 0.0;
  for (final b in bins) {
    final pv = b.mean(MeasureSeries.pv), grid = b.mean(MeasureSeries.grid);
    if (pv == null || grid == null || pv <= 0) continue;
    final battery = b.mean(MeasureSeries.battery) ?? 0;
    final sent = math.max(0.0, -grid - math.max(0.0, battery));
    sun += pv;
    out += math.min(pv, sent);
  }
  final kwh = sun * kMeasureBin.inMinutes / 60 / 1000;
  return kwh < 0.1 ? null : 1 - out / sun;
}

/// One 5-minute bin.
class MeasureBin {
  /// The bin's number: minutes since 1970 (UTC) divided by 5.
  final int slot;

  /// Per series: the mean (W) and the number of readings in it.
  final Map<MeasureSeries, ({double mean, int n})> values;

  /// The battery's charge at the last reading in the bin (%).
  double? soc;

  MeasureBin(this.slot, [Map<MeasureSeries, ({double mean, int n})>? values,
      this.soc])
      : values = values ?? {};

  DateTime get startUtc => DateTime.fromMillisecondsSinceEpoch(
      slot * kMeasureBin.inMilliseconds,
      isUtc: true);

  /// The mean of [s] (W), or null when the bin has none.
  double? mean(MeasureSeries s) => values[s]?.mean;

  void _add(Map<MeasureSeries, double> xs, double? pct) {
    for (final MapEntry(key: s, value: x) in xs.entries) {
      final v = values[s];
      values[s] = v == null
          ? (mean: x, n: 1)
          : (mean: (v.mean * v.n + x) / (v.n + 1), n: v.n + 1);
    }
    if (pct != null) soc = pct;
  }

  /// `[slot, soc, code, mean, n, code, mean, n, …]`: means to the watt.
  List<Object?> toJson() => [
        slot,
        soc == null ? null : (soc! * 10).round() / 10,
        for (final MapEntry(key: s, value: v) in values.entries) ...[
          s.code,
          v.mean.round(),
          v.n,
        ],
      ];

  /// A bin from [toJson]; null when it is not one.
  static MeasureBin? fromJson(Object? j) {
    if (j is! List || j.length < 2 || (j.length - 2) % 3 != 0) return null;
    final slot = j[0];
    final soc = j[1];
    if (slot is! int) return null;
    if (soc != null && (soc is! num || !soc.isFinite || soc < 0 || soc > 100)) {
      return null;
    }
    final out = <MeasureSeries, ({double mean, int n})>{};
    for (var i = 2; i < j.length; i += 3) {
      final code = j[i], mean = j[i + 1], n = j[i + 2];
      final s =
          MeasureSeries.values.where((s) => s.code == code).firstOrNull;
      if (s == null ||
          mean is! num ||
          !mean.isFinite ||
          mean.abs() > kLiveMaxW ||
          n is! int ||
          n < 1) {
        return null;
      }
      out[s] = (mean: mean.toDouble(), n: n);
    }
    return MeasureBin(slot, out, (soc as num?)?.toDouble());
  }
}

/// The kWh of one day ('yyyy-mm-dd', the town's clock).
class MeasureDay {
  /// From the panels.
  double sun;

  /// Taken from the grid.
  double gridIn;

  /// Fed into the grid.
  double gridOut;

  /// The car chargers.
  double ev;

  /// The heat pump.
  double heatPump;

  /// Which of them were measured at all that day (a 0 that was measured
  /// is not the same as nothing measured).
  final Set<String> seen;

  MeasureDay(
      {this.sun = 0,
      this.gridIn = 0,
      this.gridOut = 0,
      this.ev = 0,
      this.heatPump = 0,
      Set<String>? seen})
      : seen = seen ?? {};

  bool get hasSun => seen.contains('sun');
  bool get hasGrid => seen.contains('grid');
  bool get hasEv => seen.contains('ev');
  bool get hasHeatPump => seen.contains('hp');

  static double _r(double v) => (v * 1000).round() / 1000;

  /// This day and [o] as one: per value the larger, for what either
  /// measured. Two phones of one house (or this phone and its backup)
  /// each count only the time they were open, so the larger is the
  /// better lower bound; a sum would count the same hour twice.
  MeasureDay mergedWith(MeasureDay o) {
    double pick(String k, double a, double b) => seen.contains(k)
        ? (o.seen.contains(k) ? math.max(a, b) : a)
        : b;
    return MeasureDay(
        sun: pick('sun', sun, o.sun),
        gridIn: pick('grid', gridIn, o.gridIn),
        gridOut: pick('grid', gridOut, o.gridOut),
        ev: pick('ev', ev, o.ev),
        heatPump: pick('hp', heatPump, o.heatPump),
        seen: {...seen, ...o.seen});
  }

  Map<String, Object> toJson() => {
        if (hasSun) 's': _r(sun),
        if (hasGrid) 'i': _r(gridIn),
        if (hasGrid) 'o': _r(gridOut),
        if (hasEv) 'e': _r(ev),
        if (hasHeatPump) 'w': _r(heatPump),
      };

  /// A day from [toJson]; null when it is not one.
  static MeasureDay? fromJson(Object? j) {
    if (j is! Map) return null;
    double? v(String k) {
      final x = j[k];
      if (x == null) return null;
      if (x is! num || !x.isFinite || x < 0 || x > kMeasureMaxDayKwh) {
        throw const FormatException('day value');
      }
      return x.toDouble();
    }

    try {
      for (final k in j.keys) {
        if (!const {'s', 'i', 'o', 'e', 'w'}.contains(k)) return null;
      }
      final s = v('s'), i = v('i'), o = v('o'), e = v('e'), w = v('w');
      return MeasureDay(
          sun: s ?? 0,
          gridIn: i ?? 0,
          gridOut: o ?? 0,
          ev: e ?? 0,
          heatPump: w ?? 0,
          seen: {
            if (s != null) 'sun',
            if (i != null || o != null) 'grid',
            if (e != null) 'ev',
            if (w != null) 'hp',
          });
    } on FormatException {
      return null;
    }
  }
}

/// A line of bins without a gap: what is drawn in one stroke.
typedef MeasureSegment = List<MeasureBin>;

/// [bins] (in order) cut where two bins are more than [maxGap] apart, or
/// where [s] is missing in a bin: a line is never drawn across a gap.
List<MeasureSegment> measureSegments(List<MeasureBin> bins,
    {MeasureSeries? s, bool soc = false, Duration maxGap = kMeasureMaxGap}) {
  final out = <MeasureSegment>[];
  final step = maxGap.inMinutes ~/ kMeasureBin.inMinutes;
  MeasureBin? last;
  for (final b in bins) {
    final has = soc ? b.soc != null : (s == null || b.mean(s) != null);
    if (!has) {
      last = null;
      continue;
    }
    if (last == null || b.slot - last.slot > step || out.isEmpty) {
      out.add([b]);
    } else {
      out.last.add(b);
    }
    last = b;
  }
  return out;
}

/// The bins of the last 48 hours and the days of the last 35.
class MeasureHistory {
  /// In order of [MeasureBin.slot].
  final List<MeasureBin> bins;

  /// Day ('yyyy-mm-dd') → its kWh.
  final Map<String, MeasureDay> days;

  /// The reading before, for the kWh between it and the next (not
  /// stored: after a restart the time between is a gap anyway).
  ({DateTime at, Map<MeasureSeries, double> xs})? _last;

  MeasureHistory([List<MeasureBin>? bins, Map<String, MeasureDay>? days])
      : bins = bins ?? [],
        days = days ?? {};

  bool get isEmpty => bins.isEmpty && days.isEmpty;

  /// The same history as a new object (for listeners), with the reading
  /// before, so the kWh go on across the copy.
  MeasureHistory shallowCopy() => MeasureHistory(bins, days).._last = _last;

  /// Whether any bin has [s] (or, with [soc], a battery charge).
  bool has(MeasureSeries s) => bins.any((b) => b.mean(s) != null);
  bool get hasSoc => bins.any((b) => b.soc != null);

  static int slotOf(DateTime utc) =>
      utc.millisecondsSinceEpoch ~/ kMeasureBin.inMilliseconds;

  /// Adds [r], read at [atUtc] (the round's time; default [r]'s own), to
  /// its bin and its day, and drops what is too old ([prune], with
  /// [atUtc] as now).
  void add(LiveReading r, {DateTime? atUtc}) {
    final at = (atUtc ?? r.at).toUtc();
    final xs = seriesOf(r);
    final pct = r.batterySocPct;
    if (xs.isEmpty && pct == null) return;
    final slot = slotOf(at);
    // The bin: mostly the last one, so look from the end.
    var i = bins.length;
    while (i > 0 && bins[i - 1].slot > slot) {
      i--;
    }
    if (i > 0 && bins[i - 1].slot == slot) {
      bins[i - 1]._add(xs, pct);
    } else {
      bins.insert(i, MeasureBin(slot).._add(xs, pct));
    }
    // The kWh since the reading before: its values held until this one.
    final last = _last;
    if (last != null) {
      final dt = at.difference(last.at);
      if (dt > Duration.zero && dt <= kMeasureMaxStep) {
        _addEnergy(last.at, last.xs, dt);
      }
    }
    // A reading just before the last one (another device's round) does not
    // replace it; one from well before it does: the clock was set back, and
    // waiting for it to catch up would count nothing for hours.
    if (last == null ||
        !at.isBefore(last.at) ||
        last.at.difference(at) > kMeasureMaxStep) {
      _last = (at: at, xs: xs);
    }
    prune(at);
  }

  void _addEnergy(DateTime from, Map<MeasureSeries, double> xs, Duration dt) {
    final h = dt.inMilliseconds / Duration.millisecondsPerHour;
    final key = isoDay(placeTime(from));
    final d = days.putIfAbsent(key, MeasureDay.new);
    double kwh(double w) => w / 1000 * h;
    double cap(double v) => math.min(v, kMeasureMaxDayKwh);
    final pv = xs[MeasureSeries.pv];
    if (pv != null) {
      d.sun = cap(d.sun + kwh(math.max(0, pv)));
      d.seen.add('sun');
    }
    final g = xs[MeasureSeries.grid];
    if (g != null) {
      if (g > 0) d.gridIn = cap(d.gridIn + kwh(g));
      if (g < 0) d.gridOut = cap(d.gridOut + kwh(-g));
      d.seen.add('grid');
    }
    final ev = xs[MeasureSeries.ev];
    if (ev != null) {
      d.ev = cap(d.ev + kwh(ev));
      d.seen.add('ev');
    }
    final hp = xs[MeasureSeries.heatPump];
    if (hp != null) {
      d.heatPump = cap(d.heatPump + kwh(hp));
      d.seen.add('hp');
    }
  }

  /// Keeps the bins of the [kMeasureKeepBins] before [nowUtc] (none more
  /// than an hour after it: a clock that was ahead) and the days of the
  /// last [kMeasureKeepDays] (none after tomorrow).
  void prune(DateTime nowUtc) {
    final now = slotOf(nowUtc);
    final keep = kMeasureKeepBins.inMinutes ~/ kMeasureBin.inMinutes;
    bins.removeWhere((b) => b.slot <= now - keep || b.slot > now + 12);
    final today = placeTime(nowUtc);
    final first = isoDay(DateTime(
        today.year, today.month, today.day - (kMeasureKeepDays - 1)));
    final last = isoDay(DateTime(today.year, today.month, today.day + 1));
    days.removeWhere((k, _) => k.compareTo(first) < 0 || k.compareTo(last) > 0);
  }

  /// The bins from [fromUtc] (inclusive) to [toUtc] (exclusive).
  List<MeasureBin> binsBetween(DateTime fromUtc, DateTime toUtc) {
    final a = slotOf(fromUtc), b = slotOf(toUtc);
    return [
      for (final x in bins)
        if (x.slot >= a && x.slot < b) x
    ];
  }

  /// [days] and [other] as one ([MeasureDay.mergedWith]).
  static Map<String, MeasureDay> mergeDays(
      Map<String, MeasureDay> days, Map<String, MeasureDay> other) {
    final out = {...days};
    for (final MapEntry(:key, :value) in other.entries) {
      final d = out[key];
      out[key] = d == null ? value : d.mergedWith(value);
    }
    return out;
  }

  /// This phone's history with what housemates' phones measured in the
  /// same house ([mates], from the household sync), per series: this
  /// phone's value where it has one, else the first housemate's that has
  /// it (one phone with the P1 meter, the other with the inverter: both
  /// lines show). The house is worked out again where grid and panels now
  /// come from different phones. The days merged ([mergeDays]). Pruned to
  /// [nowUtc]. A view for the charts: never stored, never sent on.
  MeasureHistory withMates(Iterable<MeasureHistory> mates,
      {required DateTime nowUtc}) {
    if (mates.isEmpty) return shallowCopy();
    final bySlot = {for (final b in bins) b.slot: b};
    // Bins made here (a copy of the own one, or a housemate's): changed
    // in place; the own bins and the housemates' are never changed.
    final made = <int>{};
    var merged = days;
    for (final m in mates) {
      for (final b in m.bins) {
        final have = bySlot[b.slot];
        if (have == null) {
          bySlot[b.slot] = b;
          continue;
        }
        final missing = [
          for (final s in b.values.keys)
            if (s != MeasureSeries.house && !have.values.containsKey(s)) s
        ];
        if (missing.isEmpty && (have.soc != null || b.soc == null)) continue;
        final out = made.contains(b.slot)
            ? have
            : MeasureBin(have.slot, {...have.values}, have.soc);
        made.add(b.slot);
        bySlot[b.slot] = out;
        for (final s in missing) {
          out.values[s] = b.values[s]!;
        }
        out.soc ??= b.soc;
        if (missing.any((s) =>
            s == MeasureSeries.grid ||
            s == MeasureSeries.pv ||
            s == MeasureSeries.battery)) {
          out.values.remove(MeasureSeries.house);
        }
      }
      merged = mergeDays(merged, m.days);
    }
    // The house where its parts came from more than one phone ([houseW]):
    // grid and panels known, and the battery too where there is one.
    for (final slot in made) {
      final b = bySlot[slot]!;
      if (b.values.containsKey(MeasureSeries.house)) continue;
      final g = b.mean(MeasureSeries.grid), pv = b.mean(MeasureSeries.pv);
      final bat = b.mean(MeasureSeries.battery);
      if (g == null || pv == null || (bat == null && b.soc != null)) continue;
      b.values[MeasureSeries.house] =
          (mean: math.max(0, g + pv + (bat ?? 0)).toDouble(), n: 1);
    }
    final sorted = bySlot.values.toList()
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return MeasureHistory(sorted, merged)
      .._last = _last
      ..prune(nowUtc);
  }

  /// The bins only, as stored (data/measure_log.dart: not in the backup).
  List<Object?> binsToJson() => [for (final b in bins) b.toJson()];

  /// The days only, as stored (in the backup).
  Map<String, Object> daysToJson() => {
        for (final MapEntry(:key, :value) in days.entries) key: value.toJson()
      };

  /// What goes to the housemates (lib/sync/sync.dart, inside the
  /// encrypted block): per series one text of the bins from [fromSlot]
  /// on, each value in tens of watts and empty where the bin has none,
  /// after 'f', the first slot; 'c' the battery's charge (whole %); 'd'
  /// the days. The house is left out: the housemate works it out again
  /// ([fromWire]). Nothing measured: null. 48 full hours of five series
  /// are about 15 kB, mostly far less (the app measures only while
  /// open).
  Map<String, Object>? toWire({int? fromSlot}) {
    final from = fromSlot ?? (bins.isEmpty ? 0 : bins.first.slot);
    final sent = [for (final b in bins) if (b.slot >= from) b];
    if (sent.isEmpty && days.isEmpty) return null;
    final out = <String, Object>{};
    if (sent.isNotEmpty) {
      final first = sent.first.slot, last = sent.last.slot;
      final at = {for (final b in sent) b.slot: b};
      String line(String? Function(MeasureBin b) v) {
        final parts = <String>[
          for (var s = first; s <= last; s++)
            if (at[s] case final b?) v(b) ?? '' else ''
        ];
        // Empty at the end: left off.
        var n = parts.length;
        while (n > 0 && parts[n - 1].isEmpty) {
          n--;
        }
        return parts.take(n).join(',');
      }

      out['f'] = first;
      for (final s in MeasureSeries.values) {
        if (s == MeasureSeries.house) continue;
        if (!sent.any((b) => b.mean(s) != null)) continue;
        out[s.code] = line((b) {
          final m = b.mean(s);
          return m == null ? null : '${(m / 10).round()}';
        });
      }
      if (sent.any((b) => b.soc != null)) {
        out['c'] = line((b) => b.soc == null ? null : '${b.soc!.round()}');
      }
    }
    if (days.isNotEmpty) out['d'] = daysToJson();
    return out;
  }

  /// A housemate's [toWire]; null when it is not one. Values that cannot
  /// be a measurement are left out, not the whole block; at most
  /// [kMeasureKeepBins] of bins are read.
  static MeasureHistory? fromWire(Object? j) {
    if (j is! Map) return null;
    final bins = <int, MeasureBin>{};
    final first = j['f'];
    final maxBins = kMeasureKeepBins.inMinutes ~/ kMeasureBin.inMinutes;
    List<String>? parts(String code) {
      final v = j[code];
      if (v is! String || v.length > maxBins * 8) return null;
      final out = v.split(',');
      return out.length > maxBins ? null : out;
    }

    if (first is int && first >= 0) {
      MeasureBin bin(int i) =>
          bins.putIfAbsent(first + i, () => MeasureBin(first + i));
      for (final s in MeasureSeries.values) {
        if (s == MeasureSeries.house) continue;
        final xs = parts(s.code);
        if (xs == null) continue;
        for (var i = 0; i < xs.length; i++) {
          final v = int.tryParse(xs[i]);
          if (v == null || (v * 10).abs() > kLiveMaxW) continue;
          if (s != MeasureSeries.grid && s != MeasureSeries.battery && v < 0) {
            continue;
          }
          bin(i).values[s] = (mean: v * 10.0, n: 1);
        }
      }
      final cs = parts('c');
      if (cs != null) {
        for (var i = 0; i < cs.length; i++) {
          final v = int.tryParse(cs[i]);
          if (v == null || v < 0 || v > 100) continue;
          bin(i).soc = v.toDouble();
        }
      }
      // The house, as [houseW]: grid and panels known, and the battery
      // too where the housemate has one.
      final battery = j['b'] is String || j['c'] is String;
      for (final b in bins.values) {
        final g = b.mean(MeasureSeries.grid), pv = b.mean(MeasureSeries.pv);
        final bat = b.mean(MeasureSeries.battery);
        if (g == null || pv == null || (battery && bat == null)) continue;
        b.values[MeasureSeries.house] =
            (mean: math.max(0, g + pv + (bat ?? 0)).toDouble(), n: 1);
      }
    }
    final days = <String, MeasureDay>{};
    final rawDays = j['d'];
    if (rawDays is Map && rawDays.length <= kMeasureKeepDays + 2) {
      for (final MapEntry(:key, :value) in rawDays.entries) {
        final d = MeasureDay.fromJson(value);
        if (key is String && _day.hasMatch(key) && d != null) days[key] = d;
      }
    }
    final sorted = bins.values.where((b) => b.values.isNotEmpty || b.soc != null)
        .toList()
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return MeasureHistory(sorted, days);
  }

  Map<String, Object> toJson() => {
        'bins': [for (final b in bins) b.toJson()],
        'days': {
          for (final MapEntry(:key, :value) in days.entries)
            key: value.toJson()
        },
      };

  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// A history from [toJson]. What is not a bin or a day is left out
  /// (`damaged` hears it); bins in order, one per slot. Throws when [j]
  /// is no history at all.
  static MeasureHistory fromJson(Object? j, [void Function()? damaged]) {
    if (j is! Map) throw const FormatException('measure history');
    final bins = <int, MeasureBin>{};
    final rawBins = j['bins'];
    if (rawBins is List) {
      for (final x in rawBins) {
        final b = MeasureBin.fromJson(x);
        if (b == null || bins.containsKey(b.slot)) {
          damaged?.call();
          continue;
        }
        bins[b.slot] = b;
      }
    } else if (rawBins != null) {
      damaged?.call();
    }
    final days = <String, MeasureDay>{};
    final rawDays = j['days'];
    if (rawDays is Map) {
      for (final MapEntry(:key, :value) in rawDays.entries) {
        final d = MeasureDay.fromJson(value);
        if (key is! String || !_day.hasMatch(key) || d == null) {
          damaged?.call();
          continue;
        }
        days[key] = d;
      }
    } else if (rawDays != null) {
      damaged?.call();
    }
    final sorted = bins.values.toList()
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return MeasureHistory(sorted, days);
  }
}
