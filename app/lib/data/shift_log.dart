import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/month_sums.dart';
import '../core/place_clock.dart';
import 'access.dart';
import 'brightsky.dart' show logPruneNow;
import 'json_store.dart';
import '../feedback/error_log.dart';

/// Runs started in the cheap hours (households without panels, or what
/// did not fit in the sun) and tips ticked "Doe ik"
/// (internal notes §5). Each entry keeps its kWh and,
/// only with a known price, the money it saved against a normal moment.
/// Kept 70 days; the totals since the start are kept apart. The household
/// sync shares only which run started when, of today and yesterday
/// ([ShiftLog.mates]); the kWh and the money stay on the phone.
class ShiftEntry {
  /// 'yyyy-mm-dd' on the town's clock.
  final String day;

  /// An appliance id, or `tip:` and the tip's name.
  final String id;
  final double kwh;

  /// Saved against a normal moment, in [currency]; null without prices.
  final double? money;
  final String? currency;

  /// The start the plan gave, in minutes after midnight on the town's
  /// clock (3 to 6 November 2026; kept for those entries). It does not
  /// say on which day: a night run started after midnight read as a day
  /// early. Newer entries keep [startUtc].
  final int? startMin;

  /// The start the plan gave, as a moment (since 6-11-2026). For Today's
  /// plan (the run counts as started at that time, and the dryer waits for
  /// the washing machine), the widget, the messages and "Past je contract
  /// bij je?" (core/contract_check.dart).
  final DateTime? startUtc;

  /// The program's length in minutes when the run was logged (since
  /// 4-12-2026), so "Past je contract bij je?" spreads an old run over
  /// the hours it really ran, not over a length changed since. Older
  /// entries have none and use the length in the settings.
  final int? minutes;

  /// GROUP-V: the most one entry can count, kWh (as a run on the sun,
  /// SunLog.maxRunKwh), and in money (in any currency).
  static const maxKwh = 100.0;
  static const maxMoney = 1e9;
  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// The furthest moment a DateTime can hold (±100 000 000 days): a
  /// larger stored number is no start (and made the read throw).
  static const _maxEpochMs = 8640000000000000;

  /// Started in a cheap period (not a tip).
  bool get isRun => !id.startsWith('tip:');

  const ShiftEntry(this.day, this.id, this.kwh,
      {this.money, this.currency, this.startMin, this.startUtc, this.minutes});

  /// The start as a moment: [startUtc], or for an older entry its
  /// [startMin] on [day] (town's clock). Null when not known.
  DateTime? get startAt {
    if (startUtc != null) return startUtc;
    final m = startMin;
    final d = DateTime.tryParse(day);
    if (m == null || d == null) return null;
    final u = placeDateUtc(d.year, d.month, d.day, m ~/ 60, m % 60);
    return DateTime.fromMillisecondsSinceEpoch(u.millisecondsSinceEpoch,
        isUtc: true);
  }

  Map<String, dynamic> toJson() => {
        'd': day,
        'id': id,
        'kwh': kwh,
        if (money != null) 'm': money,
        if (currency != null) 'c': currency,
        if (startMin != null) 's': startMin,
        if (startUtc != null) 'u': startUtc!.millisecondsSinceEpoch,
        if (minutes != null) 'n': minutes,
      };

  /// GROUP-X (angle 239): [toJson] for a file a person reads (the move
  /// file, also the answer to "give me my data"): the start as ISO 8601
  /// in UTC ("2026-11-06T02:00:00.000Z"), as the sun log keeps its
  /// starts, not as milliseconds since 1970. On the phone the log stays
  /// as it was; [fromJson] reads both.
  Map<String, dynamic> toFileJson() => {
        ...toJson(),
        if (startUtc != null) 'u': startUtc!.toUtc().toIso8601String(),
      };

  static ShiftEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final d = j['d'], id = j['id'], k = j['kwh'];
    if (d is! String || id is! String || k is! num || !k.isFinite) {
      return null;
    }
    final m = j['m'];
    // GROUP-V (angles 212 and 216): what the app never writes is no
    // entry (a log or a move file changed by hand): a day that is no
    // date, kWh below zero or above [maxKwh], money below zero (a run
    // never costs extra, core/tariff.dart runSaving) or above [maxMoney].
    if (!_day.hasMatch(d) ||
        id.isEmpty ||
        id.length > 64 ||
        k < 0 ||
        k > maxKwh ||
        (m is num && (!m.isFinite || m < 0 || m > maxMoney))) {
      return null;
    }
    final s = j['s'];
    final u = j['u'];
    final n = j['n'];
    return ShiftEntry(d, id, k.toDouble(),
        money: m is num && m.isFinite ? m.toDouble() : null,
        currency: j['c'] is String ? j['c'] as String : null,
        startMin: s is int && s >= 0 && s < 1440 ? s : null,
        startUtc: switch (u) {
          // As the phone keeps it: milliseconds since 1970. GROUP-X: a
          // number no clock can hold is no start (it made the whole log
          // unreadable: the app started with an empty one).
          int() when u.abs() <= _maxEpochMs =>
            DateTime.fromMillisecondsSinceEpoch(u, isUtc: true),
          // As a move file holds it ([toFileJson]).
          String() => DateTime.tryParse(u)?.toUtc(),
          _ => null,
        },
        // A length no program has (up to a day) is none.
        minutes: n is int && n > 0 && n <= 1440 ? n : null);
  }
}

/// What a period adds up to: one figure per place, money only when every
/// entry has it in [currency].
class ShiftTotal {
  final int runs;
  final int tips;
  final double kwh;

  /// Null when an entry has no money, or another currency.
  final double? money;

  /// The money of the entries that do have an amount in this currency,
  /// when others have none ([money] is null then); else null.
  final double? knownMoney;
  const ShiftTotal(
      {this.runs = 0,
      this.tips = 0,
      this.kwh = 0,
      this.money,
      this.knownMoney});

  bool get isEmpty => runs == 0 && tips == 0;

  /// The sum of [es]. The money only when EVERY entry has an amount in
  /// [currency]; one entry without (or in another currency, after a move
  /// abroad) makes [money] null, so a total is never part money, part not.
  static ShiftTotal of(Iterable<ShiftEntry> es, String? currency) {
    var runs = 0, tips = 0;
    var kwh = 0.0, money = 0.0;
    var allMoney = currency != null;
    for (final e in es) {
      if (e.isRun) {
        runs++;
      } else {
        tips++;
      }
      kwh += e.kwh;
      if (e.money == null || e.currency != currency) {
        allMoney = false;
      } else {
        money += e.money!;
      }
    }
    return ShiftTotal(
        runs: runs,
        tips: tips,
        kwh: kwh,
        money: allMoney ? money : null,
        knownMoney: !allMoney && money > 0 ? money : null);
  }
}

class ShiftLog {
  static const _key = 'shift_log_v1';
  static const _keepDays = 70;

  final List<ShiftEntry> entries;

  /// Since the start: kWh, and money per currency (an entry without money
  /// makes [lifeMoneyComplete] false, until it is undone).
  double lifeKwh;
  int lifeCount;
  final Map<String, double> lifeMoney;

  /// Entries since the start without money ([remove] takes one back off).
  int lifeNoMoney;

  /// A log from before [lifeNoMoney] that had an entry without money: it
  /// is not known which one, so that stays.
  bool oldNoMoney;

  /// Runs (no tips) and kWh per month ('yyyy-mm') that are older than
  /// [_keepDays] and left the log ([monthHistory]).
  final Map<String, MonthSum> months = {};

  /// Tips that left the log: [lifeCount] counts them too.
  int oldTips = 0;

  /// What the housemates' phones (lib/sync) started in the cheap hours
  /// today and yesterday: per phone the entry ('yyyy-mm-dd|id') and its
  /// start (null: not known). Replaced at every sync, so a run taken back
  /// there goes here too. For the plan only ([runsFor], [startedFor],
  /// [lastNightFor]): never in a week, a total or the money.
  final Map<String, Map<String, DateTime?>> mates = {};

  bool get lifeMoneyComplete => lifeNoMoney == 0 && !oldNoMoney;

  ShiftLog(this.entries,
      {this.lifeKwh = 0,
      this.lifeCount = 0,
      Map<String, double>? lifeMoney,
      this.lifeNoMoney = 0,
      this.oldNoMoney = false})
      : lifeMoney = lifeMoney ?? {};

  static Future<String?> Function() read =
      () => SharedPreferencesAsync().getString(_key);
  static Future<void> Function(String) write =
      (v) => SharedPreferencesAsync().setString(_key, v);

  /// Counts up after every change: a card that shows the totals reads
  /// the log again.
  static final changes = ValueNotifier<int>(0);

  /// Where a log that could not be read is kept (once), before the next
  /// save overwrites it.
  static const corruptBackupKey = 'shift_log_corrupt_backup';

  /// The stored log (data/json_store.dart): [add] and [remove] read it
  /// again and write it back under one lock, across the app's isolates,
  /// so a copy loaded earlier (the tip card, the cheap-hours card, the
  /// button in a message) loses nothing.
  static final _store = JsonStore<ShiftLog>(
    key: _key,
    empty: () => ShiftLog([]),
    decode: _fromJson,
    encode: (log) => log._json(),
    backupKey: corruptBackupKey,
    errorTag: 'shiftlog.parse',
    readRaw: () => read(),
    writeRaw: (v) => write(v),
  );

  /// GROUP-V (angles 212 and 216): the most entries a log keeps (70 days
  /// of every appliance and tip is far less) and the most a total since
  /// the start can hold (kWh, a count).
  static const maxEntries = 5000;
  static const maxLife = 1e6;

  /// A total since the start as stored: not below zero, not above [most];
  /// else null (the app never writes one).
  static double? _total(Object? v, double most) =>
      v is num && v.isFinite && v >= 0 && v <= most ? v.toDouble() : null;

  static Future<ShiftLog> load() async {
    try {
      return await _store.load();
    } catch (_) {
      return ShiftLog([]);
    }
  }

  /// Field by field: a bad entry or figure is skipped, the rest kept.
  /// Anything off is kept aside once, before the next save.
  static ShiftLog _fromJson(Object? j, void Function() damaged) {
    final m = j is Map ? j : const {};
    if (j is! Map) damaged();
    final es = m['e'];
    if (es != null && es is! List) damaged();
    final entries = <ShiftEntry>[];
    final seen = <String>{};
    for (final e in es is List ? es : const []) {
      final x = ShiftEntry.fromJson(e);
      // GROUP-V: each day and appliance once ([_add]), and no more than
      // a phone can have (a file made by hand).
      if (x == null ||
          entries.length >= maxEntries ||
          !seen.add('${x.day}|${x.id}')) {
        damaged();
      } else {
        entries.add(x);
      }
    }
    final lm = m['lm'];
    final money = <String, double>{};
    if (lm is Map) {
      for (final e in lm.entries) {
        final v = _total(e.value, ShiftEntry.maxMoney * 1000);
        if (e.key is String && v != null) {
          money[e.key as String] = v;
        } else {
          damaged();
        }
      }
    } else if (lm != null) {
      damaged();
    }
    for (final k in const ['lk', 'ln', 'lu']) {
      if (m[k] != null && _total(m[k], maxLife) == null) damaged();
    }
    final log = ShiftLog(
      entries,
      lifeKwh: _total(m['lk'], maxLife) ?? 0,
      lifeCount: _total(m['ln'], maxLife)?.toInt() ?? 0,
      lifeMoney: money,
      lifeNoMoney: _total(m['lu'], maxLife)?.toInt() ?? 0,
      // Before 'lu' (6 November 2026) only this flag was kept.
      oldNoMoney: m['lc'] == false && m['lu'] == null,
    );
    log.months.addAll(MonthSums.fromJson(m['pm']));
    log.oldTips = _total(m['pt'], maxLife)?.toInt() ?? 0;
    if (m[matesField] case final Map mt) {
      for (final d in mt.entries) {
        if (d.value is! Map) continue;
        final runs = <String, DateTime?>{};
        for (final e in (d.value as Map).entries) {
          final v = e.value;
          runs['${e.key}'] = v is int &&
                  v != 0 &&
                  v.abs() <= ShiftEntry._maxEpochMs
              ? DateTime.fromMillisecondsSinceEpoch(v, isUtc: true)
              : null;
        }
        if (runs.isNotEmpty) log.mates['${d.key}'] = runs;
      }
    }
    return log;
  }

  /// The housemates' part of the stored log: it comes back with the next
  /// sync, so a move to another phone leaves it out.
  static const matesField = 'mt';

  /// Takes over what [fresh] holds (after a change on the stored log).
  void _take(ShiftLog fresh) {
    entries
      ..clear()
      ..addAll(fresh.entries);
    lifeKwh = fresh.lifeKwh;
    lifeCount = fresh.lifeCount;
    lifeMoney
      ..clear()
      ..addAll(fresh.lifeMoney);
    lifeNoMoney = fresh.lifeNoMoney;
    oldNoMoney = fresh.oldNoMoney;
    months
      ..clear()
      ..addAll(fresh.months);
    oldTips = fresh.oldTips;
    mates
      ..clear()
      ..addAll(fresh.mates);
  }

  /// Stores this log as it is (replaces what was stored), without the
  /// entries older than [_keepDays].
  Future<void> save() async {
    _prune();
    try {
      await _store.save(this);
    } catch (e) {
      await logError('keep.shift', e, typeOnly: true);
    }
  }

  void _prune() {
    final now = logPruneNow(placeNow());
    final cutoff = DateTime(now.year, now.month, now.day - _keepDays);
    entries.removeWhere((e) {
      final d = DateTime.tryParse(e.day);
      if (d != null && !d.isBefore(cutoff)) return false;
      // The run goes, its month keeps the sum ([months]).
      if (e.isRun) {
        MonthSums.add(months, e.day, e.kwh);
      } else {
        oldTips++;
      }
      return true;
    });
    MonthSums.trim(months);
  }

  /// The runs in the cheap hours per month: the sums kept ([months]) and
  /// the runs still in the log. Tips are no runs.
  MonthHistory monthHistory() {
    final all = {...months};
    var tips = oldTips;
    for (final e in entries) {
      if (e.isRun) {
        MonthSums.add(all, e.day, e.kwh);
      } else {
        tips++;
      }
    }
    return MonthHistory.of(all, lifeRuns: lifeCount - tips);
  }

  Map<String, dynamic> _json() => {
        'e': [for (final e in entries) e.toJson()],
        'lk': lifeKwh,
        'ln': lifeCount,
        'lm': lifeMoney,
        if (!lifeMoneyComplete) 'lc': false,
        if (!oldNoMoney) 'lu': lifeNoMoney,
        if (months.isNotEmpty) 'pm': MonthSums.toJson(months),
        if (oldTips > 0) 'pt': oldTips,
        if (mates.isNotEmpty)
          matesField: {
            for (final d in mates.entries)
              d.key: {
                for (final e in d.value.entries)
                  e.key: e.value?.millisecondsSinceEpoch ?? 0,
              },
          },
      };

  bool has(String day, String id) =>
      entries.any((e) => e.day == day && e.id == id);

  /// The phone that started [id] on [day], when it was a housemate's and
  /// not (also) this one; null otherwise.
  String? mateOf(String day, String id) {
    if (has(day, id)) return null;
    String? found;
    for (final d in mates.entries) {
      if (!d.value.containsKey('$day|$id')) continue;
      if (d.value['$day|$id'] != null) return d.key;
      found ??= d.key;
    }
    return found;
  }

  /// Whether [id] was started on [day], here or by a housemate.
  bool isStarted(String day, String id) =>
      has(day, id) || mateOf(day, id) != null;

  /// The own runs, then the housemates' that this phone did not mark too,
  /// each day and appliance once (no kWh: they count on the phone that
  /// marked them).
  List<ShiftEntry> get _allRuns {
    final own = [for (final e in entries) if (e.isRun) e];
    if (mates.isEmpty) return own;
    final seen = <String>{};
    return [
      ...own,
      for (final d in mates.values)
        for (final k in d.keys)
          if (k.length > 11 && seen.add(k))
            if (mateOf(k.substring(0, 10), k.substring(11)) case final slot?)
              ShiftEntry(k.substring(0, 10), k.substring(11), 0,
                  startUtc: mates[slot]![k]),
    ];
  }

  /// The own runs of [today] and the day before, with their start (null:
  /// not known), for the housemates (lib/sync).
  Map<String, DateTime?> shareable(DateTime today) {
    final days = {
      isoDay(today),
      isoDay(DateTime(today.year, today.month, today.day - 1)),
    };
    return {
      for (final e in entries)
        if (e.isRun && days.contains(e.day)) '${e.day}|${e.id}': e.startAt,
    };
  }

  /// Replaces what the housemates' phones started ([byDevice], as
  /// [mates]); only [today]'s and the day before's. Returns the
  /// appliances whose run of [today] came in or went, as this phone
  /// shows them (a run it marked itself is neither), and whether anything
  /// changed.
  static Future<({Set<String> added, Set<String> gone, bool changed})>
      setMates(Map<String, Map<String, DateTime?>> byDevice, DateTime today) async {
    final day = isoDay(today);
    final before =
        isoDay(DateTime(today.year, today.month, today.day - 1));
    final fresh = <String, Map<String, DateTime?>>{};
    for (final d in byDevice.entries) {
      final runs = {
        for (final e in d.value.entries)
          if (e.key.startsWith('$day|') || e.key.startsWith('$before|'))
            e.key: e.value
      };
      if (runs.isNotEmpty) fresh[d.key] = runs;
    }
    String text(Map<String, Map<String, DateTime?>> m) => ([
          for (final d in m.entries)
            for (final e in d.value.entries)
              '${d.key} ${e.key} ${e.value?.millisecondsSinceEpoch}'
        ]..sort())
            .join('\n');
    // Most syncs bring nothing: then nothing is written.
    if (text((await load()).mates) == text(fresh)) {
      return (added: const <String>{}, gone: const <String>{}, changed: false);
    }
    final r = await _store.update((s) {
      Set<String> marked() => {
            for (final d in s.mates.values)
              for (final k in d.keys)
                if (k.startsWith('$day|') && !s.has(day, k.substring(11)))
                  k.substring(11)
          };
      final was = marked();
      s.mates
        ..clear()
        ..addAll(fresh);
      final now = marked();
      return (
        added: now.difference(was),
        gone: was.difference(now),
        changed: true
      );
    });
    changes.value++;
    return r;
  }

  /// The runs of [day] ('yyyy-mm-dd') marked "Aangezet" / "Timer gezet",
  /// with the start the plan gave then ([ShiftEntry.startAt]; null when
  /// not known): they count as started at that time, as the runs of the
  /// sun log do. Only for [ids] when given.
  Map<String, DateTime?> startedOn(String day, [Iterable<String>? ids]) {
    final want = ids?.toSet();
    return {
      for (final e in _allRuns)
        if (e.day == day && (want == null || want.contains(e.id)))
          e.id: e.startAt,
    };
  }

  /// SLOT-LOGICA-2: the runs Today's card shows as marked on [day] (a
  /// local date) at [atUtc]: the day's own ([startedOn]), and the ones
  /// marked the day before that are still [day]'s business (what the plan
  /// does with them: [startedFor] and [lastNightFor]):
  ///
  ///  * a run of last evening or night (its start at or after 22:00 the
  ///    day before, and before 07:00 on [day]), until 07:00. Before, a
  ///    dishwasher marked at 22:30 for 23:00 was proposed again at 00:30,
  ///    on Today, on the widget and in "Nu goedkoop", while it ran;
  ///  * a run whose start lies on [day] in the daytime (hourly prices:
  ///    "Start morgen rond 11:00", marked the evening before): all day.
  ///
  /// The day's own entries first; of an appliance marked on both days
  /// only [day]'s.
  List<ShiftEntry> runsFor(DateTime day, DateTime atUtc) {
    final key = isoDay(day);
    final all = _allRuns;
    final own = [
      for (final e in all)
        if (e.day == key) e
    ];
    final before = isoDay(DateTime(day.year, day.month, day.day - 1));
    final evening =
        placeDateUtc(day.year, day.month, day.day - 1, lateFromHour);
    final morning =
        placeDateUtc(day.year, day.month, day.day, lateUntilHour);
    final nextDay = placeDateUtc(day.year, day.month, day.day + 1);
    return [
      ...own,
      for (final e in all)
        if (e.day == before && !own.any((o) => o.id == e.id))
          if (e.startAt case final at?)
            if (!at.isBefore(evening) &&
                at.isBefore(nextDay) &&
                (!at.isBefore(morning) || atUtc.isBefore(morning)))
              e,
    ];
  }

  /// The evening hour from which a run of the day before counts as last
  /// night's, and the morning hour until which it does ([runsFor]; as
  /// kAwakeUntilHour and kAwakeFromHour, core/price_advice.dart).
  static const lateFromHour = 22;
  static const lateUntilHour = 7;

  /// Whether [e], marked the day before [day], is a run of last evening
  /// or night: its start at or after 22:00 the day before and before
  /// 07:00 on [day] (the town's clock).
  bool _lastNight(ShiftEntry e, DateTime day) {
    final at = e.startAt;
    if (at == null) return false;
    return !at.isBefore(placeDateUtc(day.year, day.month, day.day - 1, lateFromHour)) &&
        at.isBefore(placeDateUtc(day.year, day.month, day.day, lateUntilHour));
  }

  /// The runs that count as started for the whole plan of [day], each
  /// appliance with its start, as [startedOn] gives them: the day's own,
  /// and the ones marked the day before for [day]'s daytime (hourly
  /// prices: "Start morgen rond 11:00").
  ///
  /// SLOT-LOGICA-3: without the runs of last evening and night
  /// ([lastNightFor]). SLOT-LOGICA-2 had them in here until 07:00: a plan
  /// made before 07:00 (the widget's morning run at 05:30, a morning
  /// message for 06:30) then lost the appliance for the whole day,
  /// tonight's run included.
  Map<String, DateTime?> startedFor(DateTime day, [Iterable<String>? ids]) {
    final want = ids?.toSet();
    // Any moment after 07:00: without last night's.
    final noon = placeDateUtc(day.year, day.month, day.day, 12);
    return {
      for (final e in runsFor(day, noon).reversed)
        if (want == null || want.contains(e.id)) e.id: e.startAt,
    };
  }

  /// SLOT-LOGICA-3: the runs of last evening and night seen from [day]:
  /// marked the day before, with a start at or after 22:00 that day and
  /// before 07:00 on [day]; each appliance with that start. Not of an
  /// appliance marked on [day] itself. The plan on the price gives such
  /// an appliance no new start before 07:00 on [day] and plans it as
  /// usual from then on (core/price_advice.dart, `lastNight`): the one
  /// place that rule lives.
  Map<String, DateTime> lastNightFor(DateTime day, [Iterable<String>? ids]) {
    final want = ids?.toSet();
    final key = isoDay(day);
    final before = isoDay(DateTime(day.year, day.month, day.day - 1));
    final all = _allRuns;
    return {
      for (final e in all)
        if (e.day == before &&
            (want == null || want.contains(e.id)) &&
            _lastNight(e, day) &&
            !all.any((o) => o.day == key && o.id == e.id))
          e.id: e.startAt!,
    };
  }

  /// Adds [e] to the stored log (read again first, so nothing written
  /// since this copy was loaded is lost); this copy then holds it too.
  /// Throws when it cannot be stored, as [SunLog.logDone]: the caller says
  /// so, instead of a tap that seems to do nothing.
  Future<void> add(ShiftEntry e) async {
    final added = await _store.update((s) {
      final done = s._add(e);
      _take(s);
      return done;
    });
    if (!added) return;
    changes.value++;
    // A counted run, or a tip without panels: a day on which the app
    // helped (the trial; review 5, §2.1: Access.markUsableDay).
    await Access.markUsableDay(e.day, tip: !e.isRun);
  }

  bool _add(ShiftEntry e) {
    if (has(e.day, e.id)) return false;
    entries.add(e);
    lifeKwh += e.kwh;
    lifeCount++;
    if (e.money != null && e.currency != null) {
      lifeMoney[e.currency!] = (lifeMoney[e.currency!] ?? 0) + e.money!;
    } else {
      lifeNoMoney++;
    }
    _prune();
    return true;
  }

  /// Takes the entry back off the stored log (read again first, as
  /// [add]); this copy then follows. Throws as [add].
  Future<void> remove(String day, String id) async {
    final removed = await _store.update((s) {
      final done = s._remove(day, id);
      _take(s);
      return done;
    });
    if (removed) changes.value++;
  }

  bool _remove(String day, String id) {
    final i = entries.indexWhere((e) => e.day == day && e.id == id);
    if (i < 0) return false;
    final e = entries.removeAt(i);
    lifeKwh = (lifeKwh - e.kwh).clamp(0, double.infinity);
    lifeCount = lifeCount > 0 ? lifeCount - 1 : 0;
    if (e.money != null && e.currency != null) {
      final left =
          ((lifeMoney[e.currency!] ?? 0) - e.money!).clamp(0, double.infinity);
      // Nothing left in that currency: gone, so an undone run in an old
      // currency does not hide the money since the start in a new one
      // ([life] shows money only with one currency).
      if (left < 1e-9) {
        lifeMoney.remove(e.currency!);
      } else {
        lifeMoney[e.currency!] = left.toDouble();
      }
    } else if (lifeNoMoney > 0) {
      lifeNoMoney--;
    }
    _prune();
    return true;
  }

  /// The entries from [from] up to and including [to] (local dates).
  Iterable<ShiftEntry> between(DateTime from, DateTime to) {
    final a = isoDay(from), b = isoDay(to);
    return entries.where(
        (e) => e.day.compareTo(a) >= 0 && e.day.compareTo(b) <= 0);
  }

  /// The first day of the week ([weekStartOf]: Monday, or Sunday/Saturday
  /// in Hebrew/Arabic, as the own-sun week) to [today].
  ShiftTotal week(DateTime today, String? currency) => ShiftTotal.of(
      between(weekStartOf(today), today),
      currency);

  ShiftTotal month(DateTime today, String? currency) => ShiftTotal.of(
      between(DateTime(today.year, today.month, 1), today), currency);

  ShiftTotal life(String? currency) => ShiftTotal(
      runs: lifeCount,
      kwh: lifeKwh,
      money: lifeMoneyComplete && currency != null && lifeMoney.length <= 1
          ? (lifeMoney[currency] ?? (lifeMoney.isEmpty ? 0 : null))
          : null,
      knownMoney: lifeMoneyComplete && lifeMoney.length <= 1
          ? null
          : lifeMoney[currency]);
}
