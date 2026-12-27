import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../core/place_clock.dart' show isoDay, placeTime, utcNow;
import '../data/json_store.dart';
import '../feedback/error_log.dart';

/// The day and moment of the last planned start-moment message
/// ('yyyy-mm-dd|UTC'), for "at most one a day".
const startNudgeAtKey = 'start_nudge_at_v1';

/// The day and moment of the last planned "Nu goedkoop" ('yyyy-mm-dd|UTC'):
/// at most one a day (update 1, u1msg, C8), and the low-price message
/// knows it. Gone when a waiting one is taken away.
const cheapNowAtKey = 'cheap_now_at_v1';

/// Where the day the low-price message reached the phone is kept
/// (the day and the UTC moment), so a later plan that day sends no second.
const priceAlertKey = 'price_alert_v1';

/// The moment of a 'yyyy-mm-dd|UTC' record, or null.
DateTime? dayRecordAt(String? v) {
  final parts = v?.split('|');
  return parts != null && parts.length == 2 ? DateTime.tryParse(parts[1]) : null;
}

/// Writes what the app keeps about a message ([write]). A phone that
/// cannot keep it (storage full) still gets the message, and the ones
/// planned after it: the record only guards against one too many.
Future<void> onRecord(Future<void> Function() write) async {
  try {
    await write();
  } catch (e) {
    await logError('keep.notif', e, typeOnly: true);
  }
}

/// Removes the 'yyyy-mm-dd|UTC' record under [key] when its moment is
/// still ahead: the message was taken away and never came. Never fails.
Future<void> forgetFutureRecord(String key) async {
  try {
    final prefs = SharedPreferencesAsync();
    final at = dayRecordAt(await prefs.getString(key));
    if (at != null && at.isAfter(utcNow())) await prefs.remove(key);
  } catch (_) {
    // Only a guard against a second message.
  }
}

/// The days that got (or will get) a nudge, for the weekly budget
/// (core/nudge_budget.dart). Kept for two weeks, on the phone only.
///
/// Review 5, §2.17 (r5-e): both lists are [JsonStore]s (in their old
/// format, a string list), so the app and the morning task, which both
/// plan messages, change them one at a time.
class NudgeLog {
  static const _key = 'nudge_days_v1';
  static const _atKey = 'nudge_at_v1';

  static List<String> _strings(Object? v, void Function() damaged) {
    final out = <String>[];
    for (final e in v as List) {
      if (e is String) {
        out.add(e);
      } else {
        damaged();
      }
    }
    return out;
  }

  static final _days = () {
    final raw = stringListRaw(_key);
    return JsonStore<List<String>>(
      key: _key,
      empty: () => [],
      decode: _strings,
      encode: (l) => l,
      readRaw: raw.read,
      writeRaw: raw.write,
    );
  }();

  static final _at = () {
    final raw = stringListRaw(_atKey);
    return JsonStore<List<String>>(
      key: _atKey,
      empty: () => [],
      decode: _strings,
      encode: (l) => l,
      readRaw: raw.read,
      writeRaw: raw.write,
    );
  }();

  static Future<Set<String>> _load() async => (await _days.load()).toSet();

  /// Whether a day kept here ('yyyy-mm-dd') stays at a write about [day]:
  /// the two weeks before it up to two weeks after it (iOS plans a few
  /// days ahead). Cycle 3, group G (angle 68): before, every later day
  /// stayed, so the days nudged while the phone's date was a year ahead
  /// took a year later's budget.
  static bool _near(String key, DateTime day) =>
      key.compareTo(isoDay(DateTime(day.year, day.month, day.day - 14))) >= 0 &&
      key.compareTo(isoDay(DateTime(day.year, day.month, day.day + 14))) <= 0;

  /// Nudged days in the six days before [day] (a local day).
  static Future<int> countBefore(DateTime day) async =>
      countBeforeIn(await _load(), day);

  /// The days kept here, read once ('yyyy-mm-dd'), for a caller that asks
  /// about several days in a row ([countBeforeIn]; planAhead's week).
  static Future<Set<String>> snapshot() => _load();

  /// [countBefore] on days read once with [snapshot].
  static int countBeforeIn(Set<String> days, DateTime day) {
    var n = 0;
    for (var i = 1; i <= 6; i++) {
      if (days.contains(isoDay(
          DateTime(day.year, day.month, day.day - i)))) {
        n++;
      }
    }
    return n;
  }

  /// Whether a message about [day] counts for the weekly budget (it is
  /// planned or came).
  static Future<bool> has(DateTime day) async =>
      (await _load()).contains(isoDay(day));

  /// Remembers that a message about [day] is planned at [wall] (the town's
  /// clock); the earliest one counts. With [firstPlannedAt] a cancelled
  /// nudge can tell whether one already reached the phone.
  static Future<void> plannedAt(DateTime day, DateTime wall) =>
      onRecord(() => _at.update((raw) {
        final key = isoDay(day);
        final map = <String, String>{
          for (final e in raw)
            if (e.contains('|') && _near(e.split('|').first, day))
              e.split('|').first: e.split('|').last,
        };
        final had = DateTime.tryParse(map[key] ?? '');
        if (had != null && !wall.isBefore(had)) return;
        map[key] = wall.toIso8601String();
        raw
          ..clear()
          ..addAll([for (final e in map.entries) '${e.key}|${e.value}']..sort());
      }));

  /// The earliest planned delivery of a message about [day], or null.
  static Future<DateTime?> firstPlannedAt(DateTime day) async {
    final raw = await _at.load();
    final key = isoDay(day);
    for (final e in raw) {
      final p = e.split('|');
      if (p.length == 2 && p.first == key) return DateTime.tryParse(p.last);
    }
    return null;
  }

  /// Forgets the planned time of a message about [day]: it was cancelled
  /// before it could reach the phone. Otherwise that old time would make a
  /// later cancel think a message already came, and the day would keep
  /// counting for the budget.
  static Future<void> clearPlanned(DateTime day) =>
      onRecord(() => _at.update((raw) {
        final key = isoDay(day);
        raw.removeWhere((e) => e.split('|').first == key);
      }));

  /// The message planned at [wall] never showed (the phone was off until
  /// it was over): its day is free again.
  static Future<void> missed(DateTime wall) async {
    for (final e in await _at.load()) {
      final p = e.split('|');
      final day = DateTime.tryParse(p.first);
      if (p.length != 2 || day == null) continue;
      final at = DateTime.tryParse(p.last);
      if (at == null || !at.isAtSameMomentAs(wall)) continue;
      await clearPlanned(day);
      await mark(day, nudged: false);
    }
  }

  /// Counts a message about [day] for the weekly budget ([nudged] true),
  /// or takes it out again (false: it was cancelled before it came).
  /// Days further than two weeks from [day] are dropped at the same time.
  static Future<void> mark(DateTime day, {required bool nudged}) =>
      onRecord(() => _days.update((list) {
        final days = list.toSet();
        final key = isoDay(day);
        if (nudged ? !days.add(key) : !days.remove(key)) return;
        // Two weeks are enough for a rolling week.
        days.removeWhere((k) => !_near(k, day));
        list
          ..clear()
          ..addAll(days.toList()..sort());
      }));

  // Kernflow B5 (§4, "Vanzelf stil"): after [kAutoQuietAfter] messages
  // without a tap and without the app being opened, no more messages
  // until the app is opened again; then Today asks once why.

  /// When the app was last opened or a message's button tapped (the
  /// town's clock, ISO).
  static const openedKey = 'opened_at_v1';

  /// Set when the messages stopped by themselves; Today's card about it
  /// is due while it is set.
  static const autoQuietKey = 'auto_quiet_v1';

  /// The app was opened, or a button in a message tapped, at [wall].
  static Future<void> opened(DateTime wall) async {
    try {
      await SharedPreferencesAsync()
          .setString(openedKey, wall.toIso8601String());
    } catch (_) {
      // Not kept: the messages simply do not go quiet by themselves.
    }
  }

  /// Whether the messages are quiet by themselves at [now] (wall); when
  /// they are, it is remembered for Today's card ([autoQuietKey]).
  ///
  /// M7 (verbeteringen ronde 3): with [shown] false the phone does not
  /// let SunMoment show messages: the ones planned never came, so they
  /// were not left untapped either. They count from [now] on again
  /// (as after a tap); before, five planned messages behind a "no" made
  /// the messages stop by themselves the day they were allowed, and Today
  /// asked why they had been ignored.
  static Future<bool> autoQuiet(DateTime now, {bool? shown}) async {
    try {
      final prefs = SharedPreferencesAsync();
      if (shown == false) {
        await prefs.setString(openedKey, now.toIso8601String());
        return false;
      }
      final opened = DateTime.tryParse(await prefs.getString(openedKey) ?? '');
      final quiet = untappedCount(await _at.load(), opened, now) >=
          kAutoQuietAfter;
      if (quiet) await prefs.setBool(autoQuietKey, true);
      return quiet;
    } catch (_) {
      return false;
    }
  }

  /// GROUP-F (persona 51, someone who reads the messages but never taps
  /// or opens the app): whether the next message is the last one before
  /// the messages go quiet by themselves ([autoQuiet]), seen at [now]
  /// (wall). That message says so ([withLastBeforeQuiet]); before, the
  /// messages simply stopped.
  static Future<bool> lastBeforeQuiet(DateTime now) async {
    try {
      final prefs = SharedPreferencesAsync();
      final opened = DateTime.tryParse(await prefs.getString(openedKey) ?? '');
      return untappedCount(await _at.load(), opened, now) ==
          kAutoQuietAfter - 1;
    } catch (_) {
      return false;
    }
  }

  /// a25fix4 (background-1): which of the moments [walls] (the town's
  /// clock; the messages set ahead, by day) is the last message before the
  /// messages go quiet by themselves, counted with the messages planned
  /// before it ([plannedAt]): the one with [kAutoQuietAfter] − 1 untapped
  /// messages before it. Null when none is, or the app was never opened.
  static Future<String?> lastBeforeQuietAmong(
      Map<String, DateTime> walls) async {
    try {
      final opened = DateTime.tryParse(
          await SharedPreferencesAsync().getString(openedKey) ?? '');
      if (opened == null) return null;
      final all = <String, DateTime>{
        for (final e in await _at.load())
          if (e.split('|').length == 2 &&
              DateTime.tryParse(e.split('|').last) != null)
            e.split('|').first: DateTime.parse(e.split('|').last),
      };
      for (final w in walls.entries) {
        final had = all[w.key];
        if (had == null || w.value.isBefore(had)) all[w.key] = w.value;
      }
      final order = walls.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      for (final w in order) {
        final before = [
          for (final e in all.entries)
            if (e.key != w.key &&
                e.value.isAfter(opened) &&
                e.value.isBefore(w.value))
              e.key
        ].length;
        if (before == kAutoQuietAfter - 1) return w.key;
        if (before >= kAutoQuietAfter) return null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// The one message in a silence ([autoQuiet]): "De zon is terug" in
  /// spring. Kept as 'opened|yyyy-mm-dd|UTC': the silence it belongs to
  /// (when the app was last opened, [openedKey]), its day and its moment.
  static const springKey = 'quiet_spring_v1';

  /// The moment of the spring message of the current silence, or null when
  /// none was set in it.
  static Future<DateTime?> springAt() async {
    final prefs = SharedPreferencesAsync();
    final v = (await prefs.getString(springKey))?.split('|');
    if (v == null || v.length != 3) return null;
    if (v[0] != await prefs.getString(openedKey)) return null;
    return DateTime.tryParse(v[2]);
  }

  /// Keeps the spring message about [day] at [atUtc]. An error is the
  /// caller's: without a record the message must not go out.
  static Future<void> springPlanned(DateTime day, DateTime atUtc) async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString(
        springKey,
        '${await prefs.getString(openedKey) ?? ''}|${isoDay(day)}|'
        '${atUtc.toUtc().toIso8601String()}');
  }

  /// The spring message that was still to come is taken away: it never
  /// came, so a later sunny day may bring it.
  static Future<void> forgetFutureSpring() async {
    try {
      final at = await springAt();
      if (at != null && at.isAfter(utcNow())) {
        await SharedPreferencesAsync().remove(springKey);
      }
    } catch (_) {
      // At worst no message in this silence.
    }
  }

  /// The last message that came by [now] (wall) since the app was last
  /// opened, or null.
  static Future<DateTime?> lastCameSinceOpened(DateTime now) async {
    final opened = DateTime.tryParse(
        await SharedPreferencesAsync().getString(openedKey) ?? '');
    if (opened == null) return null;
    DateTime? last;
    for (final e in await _at.load()) {
      final p = e.split('|');
      final t = p.length == 2 ? DateTime.tryParse(p.last) : null;
      if (t == null || !t.isAfter(opened) || t.isAfter(now)) continue;
      if (last == null || t.isAfter(last)) last = t;
    }
    return last;
  }

  /// Whether Today owes the card "De app was even stil".
  static Future<bool> wasQuiet() async {
    try {
      return await SharedPreferencesAsync().getBool(autoQuietKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> clearQuiet() async {
    try {
      await SharedPreferencesAsync().remove(autoQuietKey);
    } catch (_) {}
  }

  // Kernflow B5 (§4, "Vaste zon"): the streak whose one message went
  // out ('yyyy-mm-dd|from|to', the window as minutes of the town's day).
  static const steadyKey = 'steady_sun_v1';

  /// The days left without a message because the sun was the same every
  /// day ('yyyy-mm-dd'): they do not count for the trial (Android).
  static const steadyQuietKey = 'steady_quiet_days_v1';

  static Future<String?> steadyStreak() async {
    try {
      return await SharedPreferencesAsync().getString(steadyKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setSteadyStreak(String v) async {
    try {
      await SharedPreferencesAsync().setString(steadyKey, v);
    } catch (_) {}
  }

  static Future<void> markSteadyQuiet(DateTime day) async {
    try {
      final prefs = SharedPreferencesAsync();
      final list = {
        ...?await prefs.getStringList(steadyQuietKey),
        isoDay(day),
      }.where((d) => _near(d, day)).toList()
        ..sort();
      await prefs.setStringList(steadyQuietKey, list);
    } catch (_) {}
  }

  /// Whether [day] was left quiet for the steady sun, or the messages
  /// were quiet by themselves then: no help seen, no trial day.
  static Future<bool> silentDay(DateTime day) async {
    try {
      final prefs = SharedPreferencesAsync();
      return (await prefs.getStringList(steadyQuietKey) ?? const [])
              .contains(isoDay(day)) ||
          (await prefs.getBool(autoQuietKey) ?? false);
    } catch (_) {
      return false;
    }
  }
}

/// a25fix4 (background-1, background-3): one message set ahead
/// (background/ahead.dart): the day it is about, its kind ([aheadMorning],
/// [aheadEvening], [aheadStart]), when it goes out, and the steady-sun
/// streak it starts ([NudgeLog.steadyStreak]), if any.
typedef AheadEntry = ({String day, String kind, DateTime atUtc, String? steady});

const aheadMorning = 'm', aheadEvening = 'e', aheadStart = 's';

/// "Nu goedkoop" set ahead: as the regular one it counts for no rhythm and
/// not as an untapped message.
const aheadCheapNow = 'c';

/// Set while the phone does not let SunMoment show messages, so the first
/// start after that plans at once (scheduler.dart, replanFromApp): iOS
/// refuses to hold any message while they are not allowed.
const messagesBlockedKey = 'messages_blocked_v1';

/// Keeps or clears [messagesBlockedKey]. Never throws.
Future<void> noteMessagesBlocked(bool blocked) async {
  try {
    final prefs = SharedPreferencesAsync();
    if (blocked) {
      await prefs.setBool(messagesBlockedKey, true);
    } else {
      await prefs.remove(messagesBlockedKey);
    }
  } catch (_) {
    // Not kept: planned again at the next regular run.
  }
}

/// Whether the messages were blocked when they were last planned.
Future<bool> messagesWereBlocked() async {
  try {
    return await SharedPreferencesAsync().getBool(messagesBlockedKey) ?? false;
  } catch (_) {
    return false;
  }
}

/// a25fix4 (background-1, background-3): the record of every message set
/// ahead ([aheadKey]). Before, only the start messages set ahead were on
/// record (ahead.dart, startAheadKey): a morning or evening message set
/// ahead that came was not counted for the weekly rhythm, nor for "quiet
/// after five untapped messages", and a later message time the same day
/// sent a second morning message.
class AheadLog {
  static const aheadKey = 'ahead_set_v1';

  static Future<List<AheadEntry>> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(aheadKey);
      if (raw == null) return const [];
      return [
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (e.value is Map &&
              DateTime.tryParse('${(e.value as Map)['at']}') != null)
            (
              day: e.key,
              kind: '${(e.value as Map)['k']}',
              atUtc: DateTime.parse('${(e.value as Map)['at']}').toUtc(),
              steady: (e.value as Map)['st'] as String?,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _save(Iterable<AheadEntry> entries) async {
    try {
      final prefs = SharedPreferencesAsync();
      final map = <String, Object>{
        for (final e in entries)
          e.day: {
            'k': e.kind,
            'at': e.atUtc.toUtc().toIso8601String(),
            if (e.steady != null) 'st': e.steady!,
          },
      };
      if (map.isEmpty) {
        await prefs.remove(aheadKey);
      } else {
        await prefs.setString(aheadKey, jsonEncode(map));
      }
    } catch (_) {
      // Not kept: the days set ahead count as before.
    }
  }

  /// Replaces the record by [set] (the messages just set ahead): of the
  /// old entries only those whose moment came stay, from two days before
  /// [today] on; one still ahead was just taken away with the waiting
  /// messages and never comes.
  static Future<void> keep(List<AheadEntry> set,
      {required DateTime today}) async {
    final nowUtc = utcNow();
    final since = isoDay(DateTime(today.year, today.month, today.day - 2));
    final byDay = <String, AheadEntry>{
      for (final e in await load())
        if (!e.atUtc.isAfter(nowUtc) && e.day.compareTo(since) >= 0) e.day: e,
    };
    for (final e in set) {
      final had = byDay[e.day];
      // A message that came keeps its day; a new one for a later moment
      // of the same day does not undo it.
      if (had == null || had.atUtc.isAfter(nowUtc)) byDay[e.day] = e;
    }
    await _save(byDay.values);
  }

  /// The messages set ahead whose moment is still to come were taken
  /// away: they leave no record.
  static Future<void> dropFuture() async {
    final nowUtc = utcNow();
    final all = await load();
    final kept = [for (final e in all) if (!e.atUtc.isAfter(nowUtc)) e];
    if (kept.length != all.length) await _save(kept);
  }

  /// Counts every message set ahead that came by now as a message about
  /// its day, as the regular messages are counted when planned: for the
  /// weekly rhythm ([NudgeLog.mark]), for "quiet after five untapped
  /// messages" ([NudgeLog.plannedAt]), and for the steady sun: the streak
  /// it started ([NudgeLog.setSteadyStreak]). Called at the start of each
  /// plan (scheduler/message_policy.dart, planMessages).
  ///
  /// With [shown] false (the phone does not let SunMoment show messages)
  /// the ones whose moment passed never came: they are dropped without
  /// counting, so they use no rhythm, no untapped message and no streak.
  static Future<void> countCame({bool? shown}) async {
    final nowUtc = utcNow();
    if (shown == false) {
      final all = await load();
      final kept = [for (final e in all) if (e.atUtc.isAfter(nowUtc)) e];
      if (kept.length != all.length) await _save(kept);
      return;
    }
    await _dropMissed();
    final stored = await NudgeLog.steadyStreak();
    String? streak;
    for (final e in await load()) {
      if (e.atUtc.isAfter(nowUtc) || e.kind == aheadCheapNow) continue;
      final day = DateTime.tryParse(e.day);
      if (day == null) continue;
      await NudgeLog.mark(day, nudged: true);
      await NudgeLog.plannedAt(day, placeTime(e.atUtc));
      final st = e.steady;
      // The latest streak that came; never an older one over a newer.
      if (st != null &&
          (streak == null || st.compareTo(streak) > 0) &&
          (stored == null || st.compareTo(stored) > 0)) {
        streak = st;
      }
    }
    if (streak != null) await NudgeLog.setSteadyStreak(streak);
  }

  /// Android: the moments (ms, joined with ",") of messages that were over
  /// before the phone was on again (BootMessagesReceiver.kt). They never
  /// showed, so they are no untapped messages and use no rhythm: a week
  /// with the phone off made the messages go quiet by themselves.
  static const missedKey = 'missed_messages_v1';

  static Future<void> _dropMissed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final raw = prefs.getString(missedKey);
      if (raw == null) return;
      final missed = {
        for (final v in raw.split(',')) ?int.tryParse(v),
      };
      final all = await load();
      await _save([
        for (final e in all)
          if (!missed.contains(e.atUtc.millisecondsSinceEpoch)) e
      ]);
      for (final ms in missed) {
        final wall =
            placeTime(DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true));
        await NudgeLog.missed(wall);
        // The spring message never showed: it may still come.
        if ((await NudgeLog.springAt())?.millisecondsSinceEpoch == ms) {
          await SharedPreferencesAsync().remove(NudgeLog.springKey);
        }
      }
      await prefs.remove(missedKey);
    } catch (_) {
      // Counted as if they came, as before.
    }
  }

  /// Whether a message set ahead of [kind] went out today by [nowLocal]
  /// (the town's clock): a morning one is today's morning message, an
  /// evening one tonight's evening message.
  static Future<bool> cameToday(DateTime nowLocal, String kind) async {
    for (final e in await load()) {
      if (e.kind != kind) continue;
      final at = placeTime(e.atUtc);
      if (at.year == nowLocal.year &&
          at.month == nowLocal.month &&
          at.day == nowLocal.day &&
          !at.isAfter(nowLocal)) {
        return true;
      }
    }
    return false;
  }

  /// The message set ahead for [day] ('yyyy-mm-dd') was taken away.
  static Future<void> drop(String day) async => _save([
        for (final e in await load())
          if (e.day != day) e
      ]);

  /// Whether a morning message set ahead ever went out by [nowUtc].
  static Future<bool> morningEverCame(DateTime nowUtc) async {
    for (final e in await load()) {
      if (e.kind == aheadMorning && !e.atUtc.isAfter(nowUtc)) return true;
    }
    return false;
  }
}

/// Kernflow B5: messages without a tap before the messages go quiet
/// (10 with [kAutoQuietLonger]).
int get kAutoQuietAfter => autoQuietLongerEnabled ? 10 : 5;

/// How many planned messages ([NudgeLog.plannedAt] entries,
/// 'yyyy-mm-dd|wall') came after [opened] and by [now]. Without a known
/// opening none count (the app was never opened since this existed).
@visibleForTesting
int untappedCount(List<String> at, DateTime? opened, DateTime now) {
  if (opened == null) return 0;
  var n = 0;
  for (final e in at) {
    final p = e.split('|');
    final t = p.length == 2 ? DateTime.tryParse(p.last) : null;
    if (t != null && t.isAfter(opened) && !t.isAfter(now)) n++;
  }
  return n;
}
