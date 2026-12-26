import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/month_sums.dart';
import '../core/place_clock.dart' show isoDay, utcNow, weekStartOf;
import 'brightsky.dart' show logPruneNow;
import 'json_store.dart';

/// Where "Aangezet" was tapped: in the app, or on the button in the
/// morning message (taps there come right after the message, so a later
/// look at the usual time can tell them apart).
enum TapVia { app, melding }

/// "Zonweek": a local log of appliance runs the user marked as done-on-sun.
/// Soft milestones, no streaks (internal notes, §1.4). Device-only.
///
/// Everything is stored under ONE key, written in one go, so a write that
/// is cut off (the morning task in the background) never leaves half a
/// log. Every read-modify-write goes through one lock, in all of the app's
/// isolates ([JsonStore]), so a tap on "Aangezet" and a sync never
/// overwrite each other.
class SunLog {
  static const _key = 'sun_log_v2';
  static const _keepDays = keepDays;

  /// How many days back the runs are kept one by one.
  static const keepDays = 70;

  /// Runs this phone logged, as 'yyyy-mm-dd|applianceId'.
  final List<String> own;

  /// Runs of housemates (lib/sync), per phone of the household: what that
  /// phone published at the last sync. Replaced on every sync, so a run a
  /// housemate took back goes here too. Kept when a phone leaves.
  final Map<String, List<String>> mates;

  /// Per own entry, the start the plan showed when it was marked done (UTC,
  /// ISO 8601), so a run that had to wait keeps its time on the screen.
  final Map<String, String> starts;

  /// Per own entry, when "Aangezet" or "Timer gezet" was tapped and where:
  /// '[TapVia.name] `UTC, ISO 8601`'. For later (a better notification
  /// time); stays on this phone: never in the housemates' block.
  final Map<String, String> taps;

  /// About how many kWh every OWN run ever logged used, so "since you
  /// started" survives the pruning of old entries. Null for logs from
  /// before it was kept: then count the own entries that are left.
  double? lifetimeKwh;

  /// How many own runs were ever logged (milestones). Null: count [own].
  int? lifetimeRuns;

  /// a25fix7 (logs-2): the highest milestone ([milestones]) already
  /// cheered. A run taken back and logged again reaches the same count:
  /// it is not cheered twice. Null: none yet.
  int? cheered;

  /// Whether the last [logDone] on this object reached a milestone not
  /// cheered before (and noted it in [cheered]). Not stored.
  bool justCheered = false;

  /// Per own entry, the kWh it saved: the EXTRA own-sun kWh compared with
  /// an ordinary moment of that day (core/sun_gain.dart; product decision
  /// of 6 November 2026). Entries logged before have none: they count as
  /// they were counted then ([savedOf]).
  final Map<String, double> saved;

  /// What every own run ever logged saved, kWh (money "since you
  /// started"). Null until the first run with [saved]: then it starts from
  /// the total as counted before ([lifetimeKwhOr]), so old totals stay.
  double? lifetimeSaved;

  /// What the own runs saved per calendar year of the run (year -> kWh),
  /// so the money since the start values each kWh at what it was worth in
  /// the year it was saved ([lifetimeSavedByYear]): in the Netherlands a
  /// kWh of 2026 saved only the feed-in costs, one of 2027 the whole gap.
  /// Kept from 7 November 2026; what was counted before has no year.
  final Map<int, double> savedByYear;

  /// r5-d: per own entry that ran "uit je batterij" (the home battery's
  /// evening, core/battery.dart), the kWh the battery gave it, with the
  /// round trip: an estimate, for the overview's "Batterij" line
  /// ([batteryKwhWhere]). Stays on this phone.
  final Map<String, double> battery = {};

  /// GROUP-X (angle 235): per own entry, the own-sun kWh it counted when
  /// it was logged ([logDone]'s kwhOf of that moment). The weeks, the
  /// month, "Wat telde mee" and taking a run away use this figure, not
  /// the appliance's kWh of now: another kWh per run, more panels, a home
  /// battery or another week schedule (all change what a run counts) no
  /// longer rewrite the runs that are already in the log, and a run taken
  /// away leaves "since you started" with exactly what it brought.
  /// Entries logged before 17 November 2026 have none: they count as
  /// before ([usedOf]). Stays on this phone; goes along in the move file.
  final Map<String, double> used = {};

  /// Per housemate's phone, the kWh its runs saved (entry -> kWh), as it
  /// shared them; replaced with [mates] at every sync.
  final Map<String, Map<String, double>> mateSaved = {};

  /// kWh per run of appliances that only a housemate's phone knows (their
  /// own appliances, as `eigen_1@1a2b3c4d`): synced in, needed to count
  /// their runs here (lib/sync).
  final Map<String, double> foreignKwh;

  /// Per housemate's phone, the start its plan showed for a run it marked
  /// done (entry -> UTC, ISO 8601). Replaced with [mates] at every sync. So
  /// the dryer here waits for the washer the housemate really started
  /// later ([shownStart]).
  final Map<String, Map<String, String>> mateStarts = {};

  /// Runs and kWh per month ('yyyy-mm') of the own runs that are older
  /// than [_keepDays] and left the log. With the runs still in it:
  /// [monthHistory]. Stays on this phone; goes along in the move file.
  final Map<String, MonthSum> months = {};

  SunLog(List<String> own,
      [Map<String, String>? starts,
      this.lifetimeKwh,
      Map<String, double>? foreign,
      Map<String, List<String>>? mates,
      this.lifetimeRuns,
      Map<String, String>? taps,
      Map<String, double>? saved,
      this.lifetimeSaved,
      Map<int, double>? savedByYear])
      : own = [...own],
        saved = saved ?? {},
        savedByYear = savedByYear ?? {},
        starts = starts ?? {},
        taps = taps ?? {},
        foreignKwh = foreign ?? {},
        mates = mates ?? {};

  /// All runs: own and housemates', each once (the same run tapped on two
  /// phones counts once).
  List<String> get entries {
    final seen = <String>{...own};
    final all = [...own];
    for (final list in mates.values) {
      for (final e in list) {
        if (seen.add(e)) all.add(e);
      }
    }
    return all;
  }

  /// A valid entry: a day and an appliance, own ('eigen_1') or a
  /// housemate's ('eigen_1@1a2b3c4d').
  static final entryPattern =
      RegExp(r'^\d{4}-\d{2}-\d{2}\|[a-z_0-9]+(@[0-9a-f]{8})?$');

  // Before 26 October 2026 the log lived under five keys.
  static const _oldEntries = 'sun_log_v1';
  static const _oldStarts = 'sun_log_starts_v1';
  static const _oldKwh = 'sun_log_kwh_v1';
  static const _oldForeign = 'sun_log_foreign_kwh_v1';
  static const _oldLifetime = 'sun_log_lifetime_v1';

  /// 'yyyy-mm-dd' of a wall date ([isoDay]).
  static String dayKey(DateTime localDay) => isoDay(localDay);

  /// The stored log (data/json_store.dart): every change reads it again
  /// and writes it back under one lock, across the app's isolates, so a
  /// tap on "Aangezet" and a sync never overwrite each other. A log that
  /// cannot be read starts empty, its text kept aside once. The old keys
  /// are older still: never go back to them once this key exists.
  static final _store = JsonStore<SunLog>(
    key: _key,
    empty: () => SunLog([]),
    decode: (j, damaged) =>
        _fromJson(j as Map<String, dynamic>, damaged: damaged),
    encode: (log) => log._json(),
    backupKey: corruptBackupKey,
    errorTag: 'sunlog.parse',
    whenMissing: () => _readOld(SharedPreferencesAsync()),
  );

  static Future<SunLog> load() => _store.load();

  /// Where a log that could not be read is kept, before it is overwritten.
  static const corruptBackupKey = 'sun_log_corrupt_backup';

  static List<String> _strings(Object? v) =>
      v is List ? [for (final e in v) if (e is String) e] : <String>[];

  static Map<String, double> _numbers(Object? v) => v is Map
      ? {
          for (final e in v.entries)
            // Review-016: Infinity from a hand-edited file is left out.
            if (e.value is num && (e.value as num).isFinite)
              '${e.key}': (e.value as num).toDouble()
        }
      : <String, double>{};

  /// GROUP-V (angles 212 and 216): the most one run can count, kWh (as
  /// for a housemate's run, [mergeHousemates]), the most a total since
  /// the start can hold, and the most own runs a log keeps (70 days of
  /// every appliance a phone can have is under a thousand). The app never
  /// writes more; a log or a move file changed by hand could.
  static const maxRunKwh = 100.0;
  static const maxLifetimeKwh = 1e6;
  static const maxOwnRuns = 5000;

  /// A kWh figure of one run as stored, or null when it cannot be one.
  static bool _runKwhOk(double v) => v.isFinite && v >= 0 && v <= maxRunKwh;

  /// A total since the start as stored, or null when it cannot be one
  /// (it is then counted again from the runs that are left).
  static double? _lifetime(Object? v) => v is num &&
          v.isFinite &&
          v >= 0 &&
          v <= maxLifetimeKwh
      ? v.toDouble()
      : null;

  /// Throws when [j] is not a log.
  ///
  /// GROUP-V (angles 212 and 216): what cannot be a run or a figure of
  /// this app is left out (a move file made by hand: "x" as a run made
  /// the overview crash, a negative or huge kWh was counted as saved).
  static SunLog _fromJson(Map<String, dynamic> j,
      {void Function()? damaged}) {
    // A part of another kind costs that part only, not the whole log: the
    // runs themselves stay.
    Map<Object?, Object?> part(String key) {
      final v = j[key];
      if (v is Map) return v;
      if (v != null) damaged?.call();
      return const {};
    }

    int? count(String key) {
      final v = j[key];
      if (v is num && v.isFinite) return v.toInt();
      if (v != null) damaged?.call();
      return null;
    }

    if (j['own'] != null && j['own'] is! List) damaged?.call();
    // Each run once, the newest [maxOwnRuns].
    var own = {
      for (final e in _strings(j['own']))
        if (entryPattern.hasMatch(e)) e
    }.toList();
    if (own.length > maxOwnRuns) {
      own = (own..sort()).sublist(own.length - maxOwnRuns);
    }
    final ownSet = own.toSet();
    final starts = <String, String>{
      for (final e in part('starts').entries)
        if (e.value is String && ownSet.contains(e.key))
          '${e.key}': e.value as String
    };
    final mates = <String, List<String>>{
      for (final e in part('mates').entries)
        '${e.key}': _strings(e.value)
    };
    final runs = count('runs');
    final log = SunLog(own, starts,
        _lifetime(j['kwh']), _numbers(part('foreign')), mates,
        runs != null && runs >= 0 && runs <= maxLifetimeKwh ? runs : null, {
      for (final e in part('taps').entries)
        if (e.value is String && ownSet.contains(e.key))
          '${e.key}': e.value as String
    }, {
      for (final e in _numbers(part('saved')).entries)
        if (_runKwhOk(e.value) && ownSet.contains(e.key)) e.key: e.value
    }, _lifetime(j['savedKwh']), {
      for (final e in _numbers(part('savedYears')).entries)
        if (int.tryParse(e.key) case final y?
            when e.value.isFinite && e.value <= maxLifetimeKwh)
          y: max(0.0, e.value)
    });
    final cheered = count('cheered');
    if (cheered != null && cheered >= 0 && cheered <= maxLifetimeKwh) {
      log.cheered = cheered;
    }
    for (final e in _numbers(part('battery')).entries) {
      if (_runKwhOk(e.value) && ownSet.contains(e.key)) {
        log.battery[e.key] = e.value;
      }
    }
    // GROUP-X: a log from before it was kept has no 'used'.
    for (final e in _numbers(part('used')).entries) {
      if (_runKwhOk(e.value) && ownSet.contains(e.key)) {
        log.used[e.key] = e.value;
      }
    }
    log.months.addAll(MonthSums.fromJson(j['months']));
    for (final d in part('mateSaved').entries) {
      final m = _numbers(d.value);
      if (m.isNotEmpty) log.mateSaved['${d.key}'] = m;
    }
    for (final d in part('mateStarts').entries) {
      if (d.value is! Map) continue;
      log.mateStarts['${d.key}'] = {
        for (final e in (d.value as Map).entries)
          if (e.value is String) '${e.key}': e.value as String
      };
    }
    return log;
  }

  /// The log as the app kept it before (five keys). Runs of a housemate's
  /// own appliance (with '@') were synced in: those go to the housemates.
  static Future<SunLog> _readOld(SharedPreferencesAsync prefs) async {
    List<String> entries;
    try {
      final raw = await prefs.getString(_oldEntries);
      if (raw == null) return SunLog([]);
      entries = _strings(jsonDecode(raw));
    } catch (_) {
      return SunLog([]);
    }
    var starts = <String, String>{};
    try {
      final raw = await prefs.getString(_oldStarts);
      if (raw != null) {
        starts = {
          for (final e in (jsonDecode(raw) as Map).entries)
            if (e.value is String) '${e.key}': e.value as String
        };
      }
    } catch (_) {
      // An old key that cannot be read: start without it.
    }
    double? kwh;
    try {
      kwh = await prefs.getDouble(_oldKwh);
    } catch (_) {
      // An old key that cannot be read: start without it.
    }
    int? runs;
    try {
      runs = await prefs.getInt(_oldLifetime);
    } catch (_) {
      // An old key that cannot be read: start without it.
    }
    var foreign = <String, double>{};
    try {
      final raw = await prefs.getString(_oldForeign);
      if (raw != null) foreign = _numbers(jsonDecode(raw));
    } catch (_) {
      // An old key that cannot be read: start without it.
    }
    final theirs = [for (final e in entries) if (e.contains('@')) e];
    return SunLog([for (final e in entries) if (!e.contains('@')) e], starts,
        kwh, foreign, {if (theirs.isNotEmpty) 'eerder': theirs}, runs);
  }

  String _encode() => jsonEncode(_json());

  Map<String, dynamic> _json() => {
        'own': own,
        'starts': starts,
        if (taps.isNotEmpty) 'taps': taps,
        if (lifetimeKwh != null) 'kwh': lifetimeKwh,
        if (lifetimeRuns != null) 'runs': lifetimeRuns,
        if (cheered != null) 'cheered': cheered,
        if (saved.isNotEmpty) 'saved': saved,
        if (battery.isNotEmpty) 'battery': battery,
        if (used.isNotEmpty) 'used': used,
        if (lifetimeSaved != null) 'savedKwh': lifetimeSaved,
        if (savedByYear.isNotEmpty)
          'savedYears': {
            for (final e in savedByYear.entries) '${e.key}': e.value
          },
        if (months.isNotEmpty) 'months': MonthSums.toJson(months),
        if (mateSaved.isNotEmpty) 'mateSaved': mateSaved,
        'foreign': foreignKwh,
        'mates': mates,
        if (mateStarts.isNotEmpty) 'mateStarts': mateStarts,
      };

  /// What a housemate's phone shared ([mates] and what goes with it): it
  /// comes back with the next sync, so a move to a new phone leaves it out.
  static const _mateKeys = ['mates', 'mateSaved', 'mateStarts', 'foreign'];

  /// This phone's own runs and totals, without the housemates' part, for
  /// "Naar een nieuwe telefoon" (data/phone_move.dart).
  Map<String, dynamic> ownPart() =>
      (jsonDecode(_encode()) as Map<String, dynamic>)
        ..removeWhere((k, _) => _mateKeys.contains(k));

  /// A log from [ownPart] (of another phone); throws when it is not one.
  static SunLog fromOwnPart(Map<String, dynamic> j) => _fromJson(
      jsonDecode(jsonEncode(Map.of(j)..removeWhere((k, _) => _mateKeys.contains(k))))
          as Map<String, dynamic>);

  /// Replaces the whole log with [log] (a move from another phone).
  static Future<void> replaceWith(SunLog log) => _store.save(log);

  /// Update 2 (u2house, audit 100 D79): forgets the housemates' runs
  /// (when this phone moves to another household: the copies of the old
  /// one would never be updated again; the housemates that come along
  /// publish theirs anew). This phone's own runs stay.
  static Future<void> forgetMates() => _store.update((s) {
        s.mates.clear();
        s.mateStarts.clear();
        s.mateSaved.clear();
        s.foreignKwh.clear();
      });

  void _take(SunLog o) {
    own
      ..clear()
      ..addAll(o.own);
    mates
      ..clear()
      ..addAll(o.mates);
    starts
      ..clear()
      ..addAll(o.starts);
    taps
      ..clear()
      ..addAll(o.taps);
    foreignKwh
      ..clear()
      ..addAll(o.foreignKwh);
    mateStarts
      ..clear()
      ..addAll(o.mateStarts);
    saved
      ..clear()
      ..addAll(o.saved);
    battery
      ..clear()
      ..addAll(o.battery);
    used
      ..clear()
      ..addAll(o.used);
    months
      ..clear()
      ..addAll(o.months);
    mateSaved
      ..clear()
      ..addAll(o.mateSaved);
    savedByYear
      ..clear()
      ..addAll(o.savedByYear);
    lifetimeKwh = o.lifetimeKwh;
    lifetimeRuns = o.lifetimeRuns;
    lifetimeSaved = o.lifetimeSaved;
    cheered = o.cheered;
    justCheered = o.justCheered;
  }

  /// Stores this log as it is (replaces what was stored).
  Future<void> save() => _store.save(this);

  /// Logs one run and returns how many own runs were ever logged. The log
  /// keeps only [_keepDays] days, so milestones ("your 25th time") and the
  /// rating request must use this lifetime count, which only goes up (but
  /// for [unlogDone]).
  ///
  /// [kwhOf] gives a run's kWh, for the running total ([lifetimeKwh]).
  /// Works on what is stored now (not on what this object held), and
  /// leaves this object equal to it.
  ///
  /// The moment of the tap ([tapUtc], now by default) is kept with [via]
  /// ([tapOf]).
  ///
  /// [savedKwh]: what the run saves (the extra own-sun kWh, [saved]); kept
  /// with it and added to [lifetimeSaved]. Null: as before (the run then
  /// counts its own-sun kWh, [savedOf]).
  ///
  /// GROUP-X: [usedKwh]: the own-sun kWh the run counted when it was first
  /// logged, for a run that is put back ("Ongedaan maken" after
  /// "Weghalen"); else [kwhOf] of its appliance now. Kept with it ([used]).
  Future<int> logDone(DateTime localDay, String applianceId,
          {DateTime? shownStartUtc,
          double Function(String id)? kwhOf,
          double? savedKwh,
          double? batteryKwh,
          double? usedKwh,
          TapVia via = TapVia.app,
          DateTime? tapUtc}) =>
      _store.update((s) {
        // a25fix7 (logs-4): a figure that is not a number (NaN, infinite)
        // counts as none: it would make the store refuse the log (JSON has
        // no NaN), and the tap would be lost.
        final savedOk =
            savedKwh != null && savedKwh.isFinite ? savedKwh : null;
        final usedOk = usedKwh != null && usedKwh.isFinite ? usedKwh : null;
        s.justCheered = false;
        final e = '${dayKey(localDay)}|$applianceId';
        var runs = s.lifetimeRuns ?? s.own.length;
        if (!s.own.contains(e)) {
          if (kwhOf != null) {
            // Older logs start from the runs they still hold.
            final base = s.lifetimeKwhOr(kwhOf);
            final savedBase = s.lifetimeSavedOr(kwhOf);
            final u = usedOk != null && _runKwhOk(usedOk)
                ? usedOk
                : kwhOf(applianceId);
            if (_runKwhOk(u)) s.used[e] = u;
            // a25fix7 (logs-4): a run whose kWh is no number adds nothing.
            final uOk = u.isFinite ? u : 0.0;
            s.lifetimeKwh = base + uOk;
            final add = savedOk ?? uOk;
            if (savedOk != null || s.lifetimeSaved != null) {
              s.lifetimeSaved = savedBase + add;
            }
            // What [lifetimeSavedOr] grew by, in the run's year.
            if (add.isFinite && add > 0) {
              s.savedByYear[localDay.year] =
                  (s.savedByYear[localDay.year] ?? 0) + add;
            }
          }
          if (savedOk != null && savedOk.isFinite) {
            s.saved[e] = max(0.0, savedOk);
          }
          // r5-d: a run "uit je batterij" keeps what the battery gave it.
          if (batteryKwh != null && batteryKwh.isFinite && batteryKwh > 0) {
            s.battery[e] = batteryKwh;
          }
          s.own.add(e);
          runs++;
          // a25fix7 (logs-2): each milestone is cheered once. An older
          // log (no [cheered]) cheered every milestone it had reached.
          final done = s.cheered ??
              milestones.where((m) => m < runs).fold<int>(0, max);
          if (milestones.contains(runs) && runs > done) {
            s.cheered = runs;
            s.justCheered = true;
          }
          if (shownStartUtc != null) {
            s.starts[e] = shownStartUtc.toUtc().toIso8601String();
          }
          s.taps[e] =
              '${via.name} ${(tapUtc ?? utcNow()).toUtc().toIso8601String()}';
        }
        s.lifetimeRuns = runs;
        s._prune(logPruneNow(localDay), kwhOf);
        _take(s);
        return runs;
      });

  /// Takes back a run logged with [logDone] ("Ongedaan maken"): it leaves
  /// the log and the totals. Housemates' phones drop it at their next sync
  /// (they replace this phone's runs with what it publishes). Returns the
  /// lifetime count, as [logDone].
  Future<int> unlogDone(DateTime localDay, String applianceId,
          {double Function(String id)? kwhOf}) =>
      _store.update((s) {
        final e = '${dayKey(localDay)}|$applianceId';
        var runs = s.lifetimeRuns ?? s.own.length;
        if (s.own.remove(e)) {
          s.starts.remove(e);
          s.taps.remove(e);
          final was = s.saved.remove(e);
          s.battery.remove(e);
          // GROUP-X (angle 235): what the run counted when it was logged,
          // not what its appliance uses now (a new kWh per run, more
          // panels or a battery since then left the difference in "since
          // you started" for good). An older run has none: as before.
          final u = s.used.remove(e) ?? kwhOf?.call(applianceId);
          runs = max(0, runs - 1);
          if (s.lifetimeKwh != null && u != null) {
            s.lifetimeKwh = max(0.0, s.lifetimeKwh! - u);
          }
          if (s.lifetimeSaved != null && (was != null || u != null)) {
            s.lifetimeSaved = max(0.0, s.lifetimeSaved! - (was ?? u!));
          }
          // Out of its year too, as far as that year holds it (a run
          // logged before the years were kept is in the undated rest,
          // which shrinks with the total).
          final y = localDay.year;
          final inYear = s.savedByYear[y];
          if (inYear != null && (was != null || u != null)) {
            final left = inYear - (was ?? u!);
            if (left > 1e-9) {
              s.savedByYear[y] = left;
            } else {
              s.savedByYear.remove(y);
            }
          }
          s.lifetimeRuns = runs;
        }
        _take(s);
        return runs;
      });

  /// Puts in the runs housemates' phones published ('yyyy-mm-dd|id', per
  /// phone), with the kWh of their own appliances. A phone's runs replace
  /// what it published before; phones not in [byDevice] keep theirs. Only
  /// the days this log keeps. Never touches the own runs or the lifetime
  /// totals: those are this phone's alone. Returns how many runs are new
  /// on the screen, and how many are gone from it (a housemate took one
  /// back). Stores nothing when nothing changed.
  ///
  /// [startsByDevice]: per phone, the start its plan showed for its runs
  /// (entry -> UTC); replaced together with that phone's runs.
  ///
  /// [savedByDevice]: per phone, what its runs saved (entry -> kWh,
  /// [saved]); merged over what that phone sent before, so a shrunk
  /// block without the older figures keeps them while the run stays.
  static Future<({int added, int removed})> mergeHousemates(
          Map<String, List<String>> byDevice, Map<String, double> kwhOfId,
          {required DateTime localToday,
          Map<String, Map<String, DateTime>> startsByDevice = const {},
          Map<String, Map<String, double>> savedByDevice = const {}}) =>
      _store.update((s) {
        final shown = s.entries.toSet();
        final cutoff = DateTime(
            localToday.year, localToday.month, localToday.day - _keepDays);
        for (final d in byDevice.entries) {
          final keep = <String>{};
          for (final e in d.value) {
            if (!entryPattern.hasMatch(e)) continue;
            final day = DateTime.tryParse(e.substring(0, 10));
            if (day == null || day.isBefore(cutoff) || day.isAfter(localToday)) {
              continue;
            }
            keep.add(e);
          }
          if (keep.isEmpty) {
            s.mates.remove(d.key);
          } else {
            s.mates[d.key] = keep.toList();
          }
          final starts = {
            for (final e in (startsByDevice[d.key] ?? const {}).entries)
              if (keep.contains(e.key))
                e.key: e.value.toUtc().toIso8601String()
          };
          if (starts.isEmpty) {
            s.mateStarts.remove(d.key);
          } else {
            s.mateStarts[d.key] = starts;
          }
          final kept = {
            for (final e in (s.mateSaved[d.key] ?? const {}).entries)
              if (keep.contains(e.key)) e.key: e.value,
            for (final e in (savedByDevice[d.key] ?? const {}).entries)
              if (keep.contains(e.key) &&
                  e.value.isFinite &&
                  e.value >= 0 &&
                  e.value <= 100)
                e.key: e.value
          };
          if (kept.isEmpty) {
            s.mateSaved.remove(d.key);
          } else {
            s.mateSaved[d.key] = kept;
          }
        }
        for (final k in kwhOfId.entries) {
          if (k.key.contains('@') && k.value.isFinite && k.value >= 0 &&
              k.value <= 100) {
            s.foreignKwh[k.key] = k.value;
          }
        }
        s._pruneMates(logPruneNow(localToday));
        final now = s.entries.toSet();
        final added = now.where((e) => !shown.contains(e)).length;
        final removed = shown.where((e) => !now.contains(e)).length;
        // Stored only when its text changed ([JsonStore.update]).
        return (added: added, removed: removed);
      });

  double _ownKwh(double Function(String id) kwhOf) =>
      own.fold<double>(0, (a, x) => a + usedOf(x, kwhOf));

  /// GROUP-X (angle 235): the own-sun kWh the run [entry]
  /// ('yyyy-mm-dd|id') counted: what was kept when this phone logged it
  /// ([used]); for a housemate's run or one logged before 17 November
  /// 2026, [kwhOf] of its appliance now.
  double usedOf(String entry, double Function(String id) kwhOf) =>
      used[entry] ?? kwhOf(entry.split('|').last);

  /// About how many kWh this phone's own runs ever used ("since you
  /// started"): [lifetimeKwh], or for a log from before it was kept, the
  /// own runs that are left, each [kwhOf] its appliance.
  double lifetimeKwhOr(double Function(String id) kwhOf) =>
      lifetimeKwh ?? _ownKwh(kwhOf);

  /// What the runs ever logged on this phone saved, kWh ([lifetimeSaved]);
  /// before the first run with a saved figure, the total as counted then
  /// ([lifetimeKwhOr]).
  double lifetimeSavedOr(double Function(String id) kwhOf) =>
      lifetimeSaved ?? lifetimeKwhOr(kwhOf);

  /// The first year with kWh kept per year ([savedByYear]): the app
  /// version that keeps them came out in it.
  static const yearsKeptSince = 2026;

  /// [lifetimeSavedOr] split by the year the runs were saved in, so each
  /// year's kWh can be valued at what a kWh was worth then.
  ///
  /// What was counted before the years were kept (the total minus the
  /// years) has no date. It goes to the earliest year it can be from:
  /// [yearsKeptSince], or an earlier year of a run still in the log (or
  /// [todayYear], for a clock before it). Logs only exist since 2026 and
  /// the years are kept from 2026 on, so that is the year it was saved
  /// in, unless a phone kept an older app version into a later year; then
  /// those kWh count at the earlier, never higher, value (the money since
  /// the start stays a lower bound, and never jumps when the year turns).
  Map<int, double> lifetimeSavedByYear(double Function(String id) kwhOf,
      {required int todayYear}) {
    final out = <int, double>{
      for (final e in savedByYear.entries)
        if (e.value > 0) e.key: e.value
    };
    final dated = out.values.fold<double>(0, (a, v) => a + v);
    final rest = lifetimeSavedOr(kwhOf) - dated;
    if (rest > 1e-9) {
      var year = min(yearsKeptSince, todayYear);
      for (final e in own) {
        final y = int.tryParse(e.substring(0, 4));
        if (y != null && y < year) year = y;
      }
      out[year] = (out[year] ?? 0) + rest;
    } else if (rest < -1e-9) {
      // The years hold more than the total (a total from an older phone,
      // moved in): never more than the total, the latest years first.
      var over = -rest;
      for (final y in (out.keys.toList()..sort()).reversed) {
        final take = min(over, out[y]!);
        out[y] = out[y]! - take;
        over -= take;
        if (out[y]! <= 1e-9) out.remove(y);
        if (over <= 1e-9) break;
      }
    }
    return out;
  }

  /// What the run [entry] ('yyyy-mm-dd|id') saved, kWh: this phone's own
  /// figure, else a housemate's (the smallest, when two phones logged it),
  /// else, for a run logged before 6 November 2026 or by an older app, its
  /// own-sun kWh as counted then ([kwhOf] of its appliance).
  double savedOf(String entry, double Function(String id) kwhOf) {
    final own = saved[entry];
    if (own != null) return own;
    double? least;
    for (final m in mateSaved.values) {
      final v = m[entry];
      if (v != null && (least == null || v < least)) least = v;
    }
    // GROUP-X: as it was counted then ([used]), when that is known.
    return least ?? usedOf(entry, kwhOf);
  }

  /// What this phone's own runs of the last days saved, for the
  /// housemates' phones (entry -> kWh, [saved]).
  Map<String, double> ownSavedWithin(DateTime localToday) => {
        for (final e in ownWithin(localToday)) e: ?saved[e]
      };

  /// When and where the own run [applianceId] of [localDay] was tapped,
  /// if known.
  ({DateTime utc, TapVia via})? tapOf(DateTime localDay, String applianceId) {
    final raw = taps['${dayKey(localDay)}|$applianceId'];
    if (raw == null) return null;
    final i = raw.indexOf(' ');
    if (i < 0) return null;
    final via =
        TapVia.values.where((v) => v.name == raw.substring(0, i)).firstOrNull;
    final t = DateTime.tryParse(raw.substring(i + 1));
    if (via == null || t == null) return null;
    return (utc: t.toUtc(), via: via);
  }

  /// The moments of this phone's own taps in the app itself (UTC), not
  /// those on the button of a message.
  Iterable<DateTime> get appTaps sync* {
    for (final raw in taps.values) {
      final i = raw.indexOf(' ');
      if (i < 0 || raw.substring(0, i) != TapVia.app.name) continue;
      final t = DateTime.tryParse(raw.substring(i + 1));
      if (t != null) yield t.toUtc();
    }
  }

  bool isLogged(DateTime localDay, String applianceId) =>
      entries.contains('${dayKey(localDay)}|$applianceId');

  /// R5-B (user test, pairing): the housemate's phone (its slot in
  /// [mates]) that marked this run, when this phone did not mark it
  /// itself; else null. With two housemates' phones: the first.
  String? mateOf(DateTime localDay, String applianceId) {
    final e = '${dayKey(localDay)}|$applianceId';
    if (own.contains(e)) return null;
    for (final m in mates.entries) {
      if (m.value.contains(e)) return m.key;
    }
    return null;
  }

  /// The start shown when this run was marked done, if known: this
  /// phone's own, else the one a housemate's phone shared (the earliest,
  /// when two phones marked it).
  DateTime? shownStart(DateTime localDay, String applianceId) {
    final e = '${dayKey(localDay)}|$applianceId';
    final raw = starts[e];
    if (raw != null) return DateTime.tryParse(raw)?.toUtc();
    DateTime? first;
    for (final m in mateStarts.values) {
      final t = DateTime.tryParse(m[e] ?? '')?.toUtc();
      if (t != null && (first == null || t.isBefore(first))) first = t;
    }
    return first;
  }

  /// Own runs of [localToday] and the day before with the start that was
  /// shown for them, for the housemates' phones. Only the plan of today
  /// needs them; older ones would only make the block bigger.
  Map<String, DateTime> ownStartsWithin(DateTime localToday) {
    final days = {
      dayKey(localToday),
      dayKey(DateTime(localToday.year, localToday.month, localToday.day - 1)),
    };
    return {
      for (final e in ownWithin(localToday))
        if (days.contains(e.substring(0, 10)))
          if (DateTime.tryParse(starts[e] ?? '') case final t?) e: t.toUtc()
    };
  }

  static bool _old(String e, DateTime cutoff) {
    final d = DateTime.tryParse(e.split('|').first);
    return d == null || d.isBefore(cutoff);
  }

  void _prune(DateTime now, double Function(String id)? kwhOf) {
    final cutoff = DateTime(now.year, now.month, now.day - _keepDays);
    own.removeWhere((e) {
      if (!_old(e, cutoff)) return false;
      // The run goes, its month keeps the sum ([months]).
      final kwh = used[e] ?? kwhOf?.call(e.split('|').last) ?? 0;
      MonthSums.add(months, e, _runKwhOk(kwh) ? kwh : 0);
      return true;
    });
    MonthSums.trim(months);
    // GROUP-V: a set (a list made this a product of two lengths).
    final left = own.toSet();
    starts.removeWhere((e, _) => !left.contains(e));
    taps.removeWhere((e, _) => !left.contains(e));
    saved.removeWhere((e, _) => !left.contains(e));
    battery.removeWhere((e, _) => !left.contains(e));
    used.removeWhere((e, _) => !left.contains(e));
    _pruneMates(now);
  }

  void _pruneMates(DateTime now) {
    final cutoff = DateTime(now.year, now.month, now.day - _keepDays);
    for (final list in mates.values) {
      list.removeWhere((e) => _old(e, cutoff));
    }
    mates.removeWhere((_, list) => list.isEmpty);
    mateStarts.removeWhere((d, m) {
      final list = mates[d];
      if (list == null) return true;
      m.removeWhere((e, _) => !list.contains(e));
      return m.isEmpty;
    });
    mateSaved.removeWhere((d, m) {
      final list = mates[d];
      if (list == null) return true;
      m.removeWhere((e, _) => !list.contains(e));
      return m.isEmpty;
    });
    // Forget the appliances of housemates that no run uses any more.
    final all = entries;
    foreignKwh.removeWhere((id, _) => !all.any((e) => e.endsWith('|$id')));
  }

  /// This phone's own runs per month: the sums kept ([months]) and the
  /// runs still in the log.
  MonthHistory monthHistory(double Function(String id) kwhOf) {
    final all = {...months};
    for (final e in own) {
      MonthSums.add(all, e, usedOf(e, kwhOf));
    }
    return MonthHistory.of(all, lifeRuns: lifetimeRuns ?? own.length);
  }

  /// Own runs within the [_keepDays] days before [localToday], each once:
  /// what this phone publishes to its housemates.
  List<String> ownWithin(DateTime localToday) {
    final cutoff = DateTime(
        localToday.year, localToday.month, localToday.day - _keepDays);
    return own.where((e) => !_old(e, cutoff)).toSet().toList();
  }

  /// Runs in the week (Mon-Sun) containing [localDay], own and housemates'.
  int countInWeek(DateTime localDay) {
    // P040-2 (open findings, 30 Nov 2026): the language's first day of
    // the week ([weekStartOf]), as the week strip and the overview.
    final monday = weekStartOf(localDay);
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    return entries.where((e) {
      final d = DateTime.tryParse(e.split('|').first);
      return d != null && !d.isBefore(monday) && d.isBefore(nextMonday);
    }).length;
  }

  int get total => entries.length;

  /// r5-d: the kWh this phone's runs "uit je batterij" took from the home
  /// battery on the days [keep] accepts (an estimate with the round trip),
  /// and how many runs.
  ({double kwh, int runs}) batteryKwhWhere(bool Function(DateTime day) keep) {
    var kwh = 0.0;
    var runs = 0;
    for (final e in battery.entries) {
      final d = DateTime.tryParse(e.key.split('|').first);
      if (d != null && keep(d)) {
        kwh += e.value;
        runs++;
      }
    }
    return (kwh: kwh, runs: runs);
  }

  /// Soft milestones, cheered once each (lifetime count).
  static const milestones = {5, 10, 25, 50, 100, 250, 500, 1000};
}
