import 'dart:math';

import '../core/place_clock.dart' show isoDay;
import 'brightsky.dart' show logPruneNow;
import 'json_store.dart';
import 'settings.dart';

/// Opbrengst-waakhond ("Klopt mijn dak nog?"), v0: the data layer.
///
/// Each morning the pipeline stores the MODEL-expected kWh for that day,
/// computed with a FROZEN calibration factor (baselineK). The daily
/// "Klopte het gisteren?" self-learning must never tune a defect away
/// (internal notes, §1.1), hence the frozen baseline. The user occasionally
/// types the real daily yield from their inverter app; weeks of structural
/// deviation turn the status amber. Everything stays on the device.
class YieldLog {
  static const _key = 'yield_log_v1';
  // 400 days: room for a factor per season later (the same rule on the
  // same weeks of last year); at most 800 numbers. The watchdog itself
  // only looks at the last [watchdogDays].
  static const _keepDays = 400;

  double? baselineK;

  /// Settings.baselineFingerprint the baseline was frozen for.
  String? baselineFor;
  final Map<String, double> expected; // 'yyyy-mm-dd' -> kWh (model, frozen k)
  final Map<String, double> actual; // 'yyyy-mm-dd' -> kWh (user input)

  /// c5pkg3 (concurrentie p4, step 1): 'yyyy-mm-dd' -> kWh the app really
  /// expected of the panels the entered yields measure that day: the
  /// forecast's own calibration ([Settings.computedCalibration]: yearly
  /// yield, learned factor or daily answers) on the roof-only yardstick
  /// ([Settings.yieldYardstick]), the first figure of the day. [expected]
  /// is the frozen yardstick, for the watchdog and the learning only; a
  /// line that tells the user what the app expected must use this one
  /// ("Gisteren: verwacht …", [yieldMargin]). A log from before has none.
  final Map<String, double> shown;

  /// 'yyyy-mm-dd' -> kWh of a whole day from a linked device's lifetime
  /// counter (data/device_yield.dart, only with "Leren van je omvormer"
  /// on). Never mixed with [actual]: what the user typed wins
  /// ([yieldOf]), and turning the switch off takes these away again.
  final Map<String, double> measured;

  /// The first day measured by the devices linked now; the days before it
  /// were measured by others, and had proved themselves.
  String? measuredSince;

  /// The [baselineFor] for which the measured days since [measuredSince]
  /// were near enough to what the panels should give to be all of them.
  /// Until then they teach nothing and the watchdog does not see them.
  String? measuredFor;

  /// The counters after sunset of the last days: day -> device protocol
  /// -> [first seen, last seen, step] in Wh.
  final Map<String, Map<String, List<double>>> counters;

  /// Whether [measuredFor] holds for the yardstick of now.
  bool get measuredProven => measuredFor != null && measuredFor == baselineFor;

  /// The real yield of [day] ('yyyy-mm-dd'): what the user typed, else
  /// what a linked device measured, once that proved to be all panels.
  double? yieldOf(String day) {
    final typed = actual[day];
    if (typed != null) return typed;
    final m = measured[day];
    if (m == null) return null;
    final since = measuredSince;
    return measuredProven || (since != null && day.compareTo(since) < 0)
        ? m
        : null;
  }

  /// All days [yieldOf] knows.
  Iterable<String> get yieldDays => measured.isEmpty
      ? actual.keys
      : {
          ...actual.keys,
          for (final d in measured.keys)
            if (yieldOf(d) != null) d,
        };

  /// Everything the linked devices brought, gone ("Leren van je omvormer"
  /// off, another house).
  void forgetMeasured() {
    measured.clear();
    counters.clear();
    measuredSince = null;
    measuredFor = null;
  }

  YieldLog(
      {this.baselineK,
      this.baselineFor,
      Map<String, double>? expected,
      Map<String, double>? actual,
      Map<String, double>? shown,
      Map<String, double>? measured,
      this.measuredSince,
      this.measuredFor,
      Map<String, Map<String, List<double>>>? counters})
      : expected = expected ?? {},
        actual = actual ?? {},
        shown = shown ?? {},
        measured = measured ?? {},
        counters = counters ?? {};

  /// 'yyyy-mm-dd' of a wall date ([isoDay]).
  static String dayKey(DateTime d) => isoDay(d);

  /// The most a day's yield can be when entered (parseDayKwh,
  /// ui/setup_fields.dart), and far more than the model can expect of
  /// the largest roof the settings allow.
  static const maxDayKwh = 200.0;
  static const maxExpectedDayKwh = 10000.0;
  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Where a log that could not be read is kept (once), before the next
  /// save overwrites it.
  static const corruptBackupKey = 'yield_log_corrupt_backup';

  /// The stored log (data/json_store.dart). The morning task writes the
  /// expected kWh, the app the entered ones: change it with [change], which
  /// reads it again and writes it back under one lock across isolates.
  static final _store = JsonStore<YieldLog>(
    key: _key,
    empty: YieldLog.new,
    decode: _fromJson,
    encode: (log) => {
      'baselineK': log.baselineK,
      'baselineFor': log.baselineFor,
      'expected': log.expected,
      'actual': log.actual,
      // c5pkg3: only once there is a shown figure, so an older log is
      // written back byte for byte.
      if (log.shown.isNotEmpty) 'shown': log.shown,
      // Only while a linked device teaches: without it, not a byte more.
      if (log.measured.isNotEmpty) 'measured': log.measured,
      'measuredSince': ?log.measuredSince,
      'measuredFor': ?log.measuredFor,
      if (log.counters.isNotEmpty) 'counters': log.counters,
    },
    backupKey: corruptBackupKey,
  );

  static Future<YieldLog> load() => _store.load();

  /// Changes the stored log with [f] (read again first, so what another
  /// isolate wrote since is kept) and stores it; returns the log as stored.
  static Future<YieldLog> change(void Function(YieldLog log) f) =>
      _store.update((log) {
        f(log);
        return log;
      });

  /// Field by field: a bad day or figure is skipped, the rest kept.
  /// Anything off is kept aside once, before the next save.
  static YieldLog _fromJson(Object? j, void Function() damaged) {
    final m = j is Map ? j : const {};
    if (j is! Map) damaged();
    double? finite(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
    // GROUP-V (angles 212 and 216): a day's kWh the app never writes (a
    // move file made by hand: below zero, or above what the field and the
    // largest roof allow) is no day.
    Map<String, double> days(Object? v, double most) {
      final out = <String, double>{};
      if (v is Map) {
        for (final e in v.entries) {
          final x = finite(e.value);
          if (e.key is String &&
              _day.hasMatch(e.key as String) &&
              x != null &&
              x >= 0 &&
              x <= most) {
            out[e.key as String] = x;
          } else {
            damaged();
          }
        }
      } else if (v != null) {
        damaged();
      }
      return out;
    }

    // The counters: a night with anything odd in it is left out.
    final counters = <String, Map<String, List<double>>>{};
    if (m['counters'] case final Map c) {
      for (final e in c.entries) {
        final night = <String, List<double>>{};
        var ok = e.key is String &&
            _day.hasMatch(e.key as String) &&
            e.value is Map;
        if (ok) {
          for (final d in (e.value as Map).entries) {
            final l = d.value;
            final n = [if (l is List) for (final x in l) ?finite(x)];
            ok = ok && d.key is String && n.length == 3 && n.every((x) => x >= 0);
            if (ok) night[d.key as String] = n;
          }
        }
        if (ok) {
          counters[e.key as String] = night;
        } else {
          damaged();
        }
      }
    }
    final since = m['measuredSince'], proven = m['measuredFor'];
    final k = m['baselineK'], f = m['baselineFor'];
    if ((k != null && finite(k) == null) || (f != null && f is! String)) {
      damaged();
    }
    return YieldLog(
      baselineK: finite(k),
      baselineFor: f is String ? f : null,
      expected: days(m['expected'], maxExpectedDayKwh),
      actual: days(m['actual'], maxDayKwh),
      shown: days(m['shown'], maxExpectedDayKwh),
      measured: days(m['measured'], maxExpectedDayKwh),
      measuredSince: since is String && _day.hasMatch(since) ? since : null,
      measuredFor: proven is String ? proven : null,
      counters: counters,
    );
  }

  /// Stores this log as it is (replaces what was stored).
  Future<void> save() => _store.save(this);

  /// Drops the days older than [_keepDays] (400) before [day], so the
  /// log never grows without end. Not stored yet ([save]).
  void prune(DateTime day) {
    final now = logPruneNow(day);
    final cutoff = dayKey(DateTime(now.year, now.month, now.day - _keepDays));
    expected.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    actual.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    shown.removeWhere((k, _) => k.compareTo(cutoff) < 0);
    measured.removeWhere((k, _) => k.compareTo(cutoff) < 0);
  }
}

enum WatchdogState { unknown, healthy, slightlyLow, check }

class WatchdogStatus {
  final WatchdogState state;

  /// Average actual/expected over the compared days, as a percentage.
  final int? ratioPct;
  final int samples;
  const WatchdogStatus(this.state, this.ratioPct, this.samples);
}

/// Pure status computation (unit-tested). Rules from the feature research:
/// only days with a meaningful expected yield count (dark winter days are
/// noise), at least [minSamples] pairs, and the verdict is always phrased as
/// a suspicion, never a diagnosis.
///
/// [today]: only the last [watchdogDays] days count (the log keeps more,
/// for [learnedYieldFactor]); a defect must not drown in old days.
///
/// Cycle 3, group D (angles 31 and 33): with [ratedKw] (the roof's
/// [PvSystem.ratedAcKw]) a day counts from the same expected kWh as in
/// [usableYieldDays] (0.35 × [ratedKw] kWh, at least 0.5 kWh),
/// not from a fixed [minExpectedKwh]: a 400 Wp balcony set gives at most
/// ±2 kWh, so it never had five days to compare, and on 30 kWp a day of
/// 1.5 kWh is mostly chance. [skipDays]: the days the user said the
/// panels lay under snow ([Settings.snowDays]); they say nothing about
/// the roof, and a snowy week made the watchdog suspect it.
WatchdogStatus watchdogStatus(
  YieldLog log, {
  int minSamples = watchdogMinSamples,
  double minExpectedKwh = 1.5,
  DateTime? today,
  double? ratedKw,
  Set<String> skipDays = const {},
}) {
  final from = today == null
      ? null
      : YieldLog.dayKey(
          DateTime(today.year, today.month, today.day - watchdogDays));
  final floor =
      ratedKw == null ? minExpectedKwh : minComparableDayKwh(ratedKw);
  final days = <(String, double)>[];
  for (final e in log.expected.entries) {
    final act = log.yieldOf(e.key);
    if (act == null || e.value < floor) continue;
    if (skipDays.contains(e.key)) continue;
    if (from != null && e.key.compareTo(from) < 0) continue;
    days.add((e.key, act / e.value));
  }
  // The newest days only, so a new fault, and its repair, shows after days
  // and not after weeks of entries.
  days.sort((a, b) => b.$1.compareTo(a.$1));
  final newest = [for (final d in days.take(watchdogRecentDays)) d.$2];
  // One number typed ten times too high must not lift the mean for weeks;
  // when most days are that high the panels are entered wrong, and it stays.
  final sorted = [...newest]..sort();
  final middle = sorted.isEmpty ? 1.0 : sorted[sorted.length ~/ 2];
  final ratios = [
    for (final r in newest)
      if (r <= 2 * max(1.0, middle)) r
  ];
  if (ratios.length < minSamples) {
    return WatchdogStatus(WatchdogState.unknown, null, ratios.length);
  }
  final avg = ratios.reduce((a, b) => a + b) / ratios.length;
  final pct = (avg * 100).round();
  if (avg >= 0.85) return WatchdogStatus(WatchdogState.healthy, pct, ratios.length);
  if (avg >= 0.70) {
    return WatchdogStatus(WatchdogState.slightlyLow, pct, ratios.length);
  }
  return WatchdogStatus(WatchdogState.check, pct, ratios.length);
}

/// How many comparable days the watchdog needs before it says anything.
const watchdogMinSamples = 5;

/// The most days the watchdog averages: the newest within [watchdogDays].
const watchdogRecentDays = 20;

/// Group V: from this share of the expected yield on (%) the watchdog
/// asks whether the panels are entered right, instead of calling it healthy.
const watchdogHighPct = 130;

/// The days the watchdog compares (what the log kept before it kept 400).
const watchdogDays = 120;

/// GROUP-R (angle 172): the least a day must be expected to give before
/// its entered yield is compared with it, kWh: 0.35 kWh per kW of the
/// roof's AC power ([ratedKw]), and never under 0.5 kWh. Below that a
/// day's yield is mostly chance. One rule for the watchdog
/// ([watchdogStatus]) and the learned factor ([usableYieldDays]).
double minComparableDayKwh(double ratedKw) =>
    max(_minComparableKwh, _minComparableKwhPerKw * ratedKw);
const _minComparableKwh = 0.5;
const _minComparableKwhPerKw = 0.35;

/// Whether an entered yield is so far from what was expected that it
/// teaches nothing ([usableYieldDays]): often a typing slip, the wrong day
/// or snow, so the field asks once.
bool unlikelyYield(double kwh, double expectedKwh) =>
    expectedKwh > 0 &&
    (kwh / expectedKwh < _minUsableRatio || kwh / expectedKwh > _maxUsableRatio);
const _minUsableRatio = 0.3;
const _maxUsableRatio = 2.0;

/// The fewest usable days [learnedYieldFactor] needs.
const kLearnMinDays = 3;

/// The usable entered days of the last [windowDays] before [today]: age in
/// days and actual ÷ expected. Dark days (little expected: mostly chance)
/// and outliers (a typo, a monthly total, snow, an inverter that was off;
/// the watchdog still counts those) are left out.
List<({int age, double ratio})> usableYieldDays(
  YieldLog log, {
  required DateTime today,
  required double ratedKw,
  int windowDays = 60,
  Set<String> skipDays = const {},
}) {
  final t = DateTime.utc(today.year, today.month, today.day);
  final minExpected = minComparableDayKwh(ratedKw);
  final out = <({int age, double ratio})>[];
  for (final e in log.expected.entries) {
    final act = log.yieldOf(e.key);
    if (act == null || e.value < minExpected) continue;
    // R11B (review 11, #11): a day the panels lay under snow teaches
    // nothing about the roof.
    if (skipDays.contains(e.key)) continue;
    final d = DateTime.tryParse(e.key);
    if (d == null) continue;
    // Whole calendar days, also over a summer-time switch.
    final age = t.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
    if (age < 0 || age > windowDays) continue;
    final r = act / e.value;
    if (r < _minUsableRatio || r > _maxUsableRatio) continue;
    out.add((age: age, ratio: r));
  }
  return out;
}

/// c5pkg3 (concurrentie p4, step 3): the fewest usable days
/// [yieldMargin] needs.
const kMarginMinDays = 10;

/// c5pkg3 (concurrentie p4, step 3): how far the panels were off what the
/// app expected, in words only from the user's OWN entered days, never a
/// general figure (no source gives one for a home roof's daily kWh).
///
/// The days of the last [windowDays] before [today] with both a [YieldLog.shown]
/// figure (what the app really said) and an entered yield, with the same
/// filters as [usableYieldDays]: not a dark day ([minComparableDayKwh] of
/// [ratedKw]), not under snow ([skipDays]), actual ÷ shown within
/// 0.3–2.0. Null with fewer than [kMarginMinDays].
///
/// [pct]: on at least 4 of 5 of those days the yield was at most this far
/// off (the 80th percentile of |actual ÷ shown − 1|, nearest rank, so at
/// least 80 % of the days lie within it), rounded UP to a multiple of 5,
/// at least 5. [days]: how many days it rests on.
({int pct, int days})? yieldMargin(
  YieldLog log, {
  required DateTime today,
  required double ratedKw,
  int windowDays = 60,
  Set<String> skipDays = const {},
}) {
  final t = DateTime.utc(today.year, today.month, today.day);
  final minShown = minComparableDayKwh(ratedKw);
  final off = <double>[];
  for (final e in log.shown.entries) {
    final act = log.yieldOf(e.key);
    if (act == null || e.value < minShown) continue;
    if (skipDays.contains(e.key)) continue;
    final d = DateTime.tryParse(e.key);
    if (d == null) continue;
    // Whole calendar days, also over a summer-time switch.
    final age = t.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
    if (age < 0 || age > windowDays) continue;
    final r = act / e.value;
    if (r < _minUsableRatio || r > _maxUsableRatio) continue;
    off.add((r - 1).abs());
  }
  if (off.length < kMarginMinDays) return null;
  off.sort();
  // ceil(4n / 5) in whole numbers.
  final p80 = off[(4 * off.length + 4) ~/ 5 - 1];
  // Up to a multiple of 5 (a hair under it for 0.15 read as 0.1500…01).
  final pct = max(5, ((p80 * 100 - 1e-6) / 5).ceil() * 5);
  return (pct: pct, days: off.length);
}

/// What the entered day yields teach: a factor on top of the forecast's
/// calibration, and on how many days it rests. Null with fewer than
/// [kLearnMinDays] usable days ([usableYieldDays]).
///
/// The weighted median of actual ÷ expected (one odd day does not pull),
/// recent days weigh most (half the weight every [halfLifeDays], so it
/// follows the season), pulled towards 1.0 while there are few days, and
/// within 0.7–1.3.
///
/// Why it combines with the yearly yield without counting twice: every
/// "expected" in the log was made with the watchdog's frozen yardstick
/// (baselineK = [Settings.yearlyFactor], the factor from last year's
/// yield). So actual ÷ expected is exactly what is still off AFTER that
/// factor, and the forecast multiplies both ([Settings.computedCalibration]).
/// A new yearly yield or roof sets the yardstick again and clears the old
/// expectations; the factor learned for the old one no longer counts
/// ([Settings.yieldFactorFor]).
({double factor, int days})? learnedYieldFactor(
  YieldLog log, {
  required DateTime today,
  required double ratedKw,
  int windowDays = 60,
  double halfLifeDays = 30,
  Set<String> skipDays = const {},
}) {
  final days = usableYieldDays(log,
      today: today,
      ratedKw: ratedKw,
      windowDays: windowDays,
      skipDays: skipDays);
  final n = days.length;
  if (n < kLearnMinDays) return null;
  final weighted = [
    for (final d in days)
      (ratio: d.ratio, w: pow(0.5, d.age / halfLifeDays).toDouble())
  ]..sort((a, b) => a.ratio.compareTo(b.ratio));
  final total = weighted.fold(0.0, (a, x) => a + x.w);
  // The first ratio where half the weight is reached; exactly half: the
  // middle of the two.
  var acc = 0.0;
  var m = weighted.last.ratio;
  for (var i = 0; i < weighted.length; i++) {
    acc += weighted[i].w;
    if ((acc - total / 2).abs() < 1e-9 && i + 1 < weighted.length) {
      m = (weighted[i].ratio + weighted[i + 1].ratio) / 2;
      break;
    }
    if (acc > total / 2) {
      m = weighted[i].ratio;
      break;
    }
  }
  // update 4 (a50 #35): days count in full for half the window, then
  // less and less, to nothing at its end. The factor fades to 1.0 as the
  // last entered days age, instead of dropping away in one night.
  final wn = days.fold(
      0.0,
      (a, d) =>
          a + ((windowDays - d.age) / (windowDays / 2)).clamp(0.0, 1.0));
  final f = 1 + (m - 1) * wn / (wn + 2);
  return (factor: f.clamp(0.7, 1.3).toDouble(), days: n);
}

/// Learns the factor again from [log] into [s] ([Settings.yieldFactor]).
/// Only while the log's yardstick is this roof's: right after a change of
/// roof the old expectations are still in the log until the morning run
/// clears them. True when something changed (then save [s]).
bool updateYieldFactor(Settings s, YieldLog log, DateTime today) {
  final fp = s.baselineFingerprint;
  if (log.baselineFor != fp) return false;
  final learned = learnedYieldFactor(log,
      today: today, ratedKw: s.toPvSystem().ratedAcKw, skipDays: s.snowDays);
  // Four decimals: enough, and a stored value reads back the same.
  final f = learned == null
      ? null
      : double.parse(learned.factor.toStringAsFixed(4));
  final days = learned?.days ?? 0;
  final forFp = learned == null ? null : fp;
  if (f == s.yieldFactor &&
      days == s.yieldFactorDays &&
      forFp == s.yieldFactorFor) {
    return false;
  }
  s
    ..yieldFactor = f
    ..yieldFactorDays = days
    ..yieldFactorFor = forFp;
  return true;
}

/// "De zon is terug" (research of 28 October 2026, §3.4): after a grey
/// stretch, the last day with about as much sun as today.
class SunBack {
  /// The last day before today with at least [sunBackShare] of today's
  /// expected kWh; with [beyondLog], the oldest day in the log.
  final DateTime since;

  /// No such day in the whole log (at least [sunBackLogDays] back): the
  /// text says "in N months" instead of a date.
  final bool beyondLog;

  /// Whole months since [since] (for [beyondLog]); at least 2.
  final int months;
  const SunBack(this.since, {this.beyondLog = false, this.months = 0});
}

/// GROUP-R (angles 172 and 173): "no record on a dark day". A sunny day
/// is worth a line of its own only when the roof is expected to give at
/// least this many kWh per kW of its AC power. One number for the line
/// "De zon is terug" on Today ([sunBackSince]), the morning message of
/// that name (`sunBackMessageDue`, background) and the record day
/// (`recordDay`, core/record_day.dart): the three always agree on which
/// day is bright enough.
const brightDayMinKwhPerKw = 1.5;

/// Whether a day expected to give [dayKwh] on a roof of [ratedKw] (AC) is
/// bright enough for such a line ([brightDayMinKwhPerKw]).
bool brightEnoughDay(double dayKwh, double ratedKw) =>
    !(ratedKw <= 0 || dayKwh < brightDayMinKwhPerKw * ratedKw);

/// The share of today's kWh an earlier day needs to count as "as sunny".
const sunBackShare = 0.8;

/// The comparable day must lie this many days back, at least.
const sunBackMinGapDays = 21;

/// Days with an expectation stored between that day and today, at least
/// (else the app was not there, or the morning task did not run).
const sunBackMinStoredDays = 14;

/// Without a comparable day, the log must go back this far.
const sunBackLogDays = 60;

/// Not again within this many days after the line was shown.
const sunBackQuietDays = 30;

/// More days than this in a row without a stored expectation: the app was
/// not used then, so it cannot say that no day in between was as sunny.
const kUnseenDays = 14;

/// Whether the stored days [newestFirst] and [today] leave a stretch of
/// more than [kUnseenDays] days without any: nothing is known of it.
bool unseenStretch(Iterable<DateTime> newestFirst, DateTime today) {
  var next = DateTime.utc(today.year, today.month, today.day);
  for (final day in newestFirst) {
    final d = DateTime.utc(day.year, day.month, day.day);
    if (next.difference(d).inDays > kUnseenDays + 1) return true;
    next = d;
  }
  return false;
}

/// Whether today is worth "De zon is terug", from the model's own
/// expectations in [log] (made with the frozen yardstick, so the days
/// compare fairly). [todayKwh] is today's expected kWh as stored in the
/// log; [sunny] whether today's verdict is sunny; [ratedKw] the roof's
/// AC power ("no record on a dark day": [brightEnoughDay], 1.5 kWh per kW).
/// [lastShown] is the day the line was last shown (it stays that day).
/// Null: nothing special.
SunBack? sunBackSince(
  YieldLog log,
  DateTime today, {
  required double todayKwh,
  required bool sunny,
  required double ratedKw,
  DateTime? lastShown,
}) {
  if (!sunny || !brightEnoughDay(todayKwh, ratedKw)) return null;
  final t = DateTime.utc(today.year, today.month, today.day);
  int ageOf(DateTime d) =>
      t.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (lastShown != null) {
    final age = ageOf(lastShown);
    if (age > 0 && age < sunBackQuietDays) return null;
  }
  final todayKey = isoDay(today);
  // The stored days before today, newest first.
  final days = <(DateTime, double)>[
    for (final e in log.expected.entries)
      if (e.key.compareTo(todayKey) < 0)
        if (DateTime.tryParse(e.key) case final d?) (d, e.value),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  if (days.isEmpty) return null;
  final i = days.indexWhere((d) => d.$2 >= sunBackShare * todayKwh);
  if (i < 0) {
    // None as sunny in the whole log: only when it goes back far enough.
    final oldest = days.last.$1;
    final age = ageOf(oldest);
    if (age < sunBackLogDays || days.length < sunBackMinStoredDays) {
      return null;
    }
    // Months the app was not opened may have had such a day.
    if (unseenStretch(days.map((d) => d.$1), today)) return null;
    return SunBack(oldest, beyondLog: true, months: age ~/ 30);
  }
  final (since, _) = days[i];
  if (ageOf(since) < sunBackMinGapDays) return null;
  // Days stored after that day, before today.
  if (i < sunBackMinStoredDays) return null;
  if (unseenStretch(days.take(i + 1).map((d) => d.$1), today)) return null;
  return SunBack(since);
}
