// Review 5, §8.3 (architect §2.3, the `Rhythm` group): who is home and when,
// the away period, the pause and the quiet hours as one value, with the
// rules that read them ("Thuis en weg" in Settings, r5-f). The JSON stays
// flat: Settings.toJson writes the same keys (`someoneHome`,
// `homecomingHour`, `weekHome`, `away`, `quietUntil`, `quietHours`) at the
// same places as before; [HomeRhythm.fromJson] reads them as before.
// Settings keeps a getter and setter per old field name for the call sites.
library;

import 'package:flutter/foundation.dart' show listEquals, setEquals;

import '../config.dart' show quietHalfHoursEnabled, secondQuietBlockEnabled;
import '../core/place_clock.dart' show isoDay;
import '../core/price_advice.dart' show QuietHours;

/// Who is home and when, the away period, the pause and the quiet hours.
class HomeRhythm {
  /// Someone is home in the daytime (the usual answer without a week
  /// schedule).
  final bool someoneHome;

  /// Zonwekker: hour (local) the user usually comes home; the planner then
  /// lets the last appliance finish just before this. null = off.
  final int? homecomingHour;

  /// r4-m1 (review 4, #34): a week schedule, only in Settings. Seven
  /// entries, Monday first: [homeAllDay], [awayNoHour] ("weg, wisselt"),
  /// or the hour someone is home again ("weg, thuis vanaf 17:00"). Null
  /// (the default, and every setting from before): each day follows
  /// [someoneHome] and [homecomingHour]. Unmodifiable.
  final List<int>? weekHome;

  /// Days ('yyyy-mm-dd', the roof's clock) on which someone is home all
  /// day although the rhythm above says otherwise ("Vandaag is er wel
  /// iemand thuis"). Only today and later days are kept
  /// ([withHomeDay]). Unmodifiable.
  final Set<String> homeDays;

  /// r4-m1 (review 4, #42): "Ik ben weg van … tot …": the first and last
  /// day away ('yyyy-mm-dd', the roof's clock; both set or both null).
  final String? awayFrom;
  final String? awayUntil;

  /// "Even geen meldingen": the last day without messages ('yyyy-mm-dd',
  /// the roof's clock). Null or past: no pause.
  final String? quietUntil;

  /// "Niet plannen tussen … en …" (r4-b2, review 4, #5): off by default
  /// (product decision, 8 November 2026); switched on it starts at
  /// 22:00–07:00.
  final bool quietHours;
  final int quietFromHour;
  final int quietToHour;

  /// Minutes past [quietFromHour] and [quietToHour] (0 or 30,
  /// [kQuietHalfHours]); JSON `fromMin`, `toMin` in `quietHours`, only
  /// when not 0.
  final int quietFromMinute;
  final int quietToMinute;

  /// A second quiet block ([kSecondQuietBlock]): a midday rest beside the
  /// night. Off by default; switched on it starts at 13:00–15:00. JSON
  /// `quietHours2`, stored only once changed.
  final bool quiet2;
  final int quiet2FromHour;
  final int quiet2ToHour;

  HomeRhythm({
    this.someoneHome = true,
    this.homecomingHour,
    List<int>? weekHome,
    Set<String> homeDays = const {},
    this.awayFrom,
    this.awayUntil,
    this.quietUntil,
    this.quietHours = false,
    this.quietFromHour = defaultQuietFromHour,
    this.quietToHour = defaultQuietToHour,
    this.quietFromMinute = 0,
    this.quietToMinute = 0,
    this.quiet2 = false,
    this.quiet2FromHour = defaultQuiet2FromHour,
    this.quiet2ToHour = defaultQuiet2ToHour,
  })  : weekHome = weekHome == null ? null : List.unmodifiable(weekHome),
        homeDays = Set.unmodifiable(homeDays);

  static const homeAllDay = -1;
  static const awayNoHour = -2;
  static const defaultQuietFromHour = 22;
  static const defaultQuietToHour = 7;
  static const defaultQuiet2FromHour = 13;
  static const defaultQuiet2ToHour = 15;

  /// This value with the given answers changed. A nullable answer is
  /// cleared by passing null explicitly.
  HomeRhythm copyWith({
    bool? someoneHome,
    Object? homecomingHour = _keep,
    Object? weekHome = _keep,
    Set<String>? homeDays,
    Object? awayFrom = _keep,
    Object? awayUntil = _keep,
    Object? quietUntil = _keep,
    bool? quietHours,
    int? quietFromHour,
    int? quietToHour,
    int? quietFromMinute,
    int? quietToMinute,
    bool? quiet2,
    int? quiet2FromHour,
    int? quiet2ToHour,
  }) =>
      HomeRhythm(
        someoneHome: someoneHome ?? this.someoneHome,
        homecomingHour: identical(homecomingHour, _keep)
            ? this.homecomingHour
            : homecomingHour as int?,
        weekHome: identical(weekHome, _keep)
            ? this.weekHome
            : weekHome as List<int>?,
        homeDays: homeDays ?? this.homeDays,
        awayFrom:
            identical(awayFrom, _keep) ? this.awayFrom : awayFrom as String?,
        awayUntil:
            identical(awayUntil, _keep) ? this.awayUntil : awayUntil as String?,
        quietUntil: identical(quietUntil, _keep)
            ? this.quietUntil
            : quietUntil as String?,
        quietHours: quietHours ?? this.quietHours,
        quietFromHour: quietFromHour ?? this.quietFromHour,
        quietToHour: quietToHour ?? this.quietToHour,
        quietFromMinute: quietFromMinute ?? this.quietFromMinute,
        quietToMinute: quietToMinute ?? this.quietToMinute,
        quiet2: quiet2 ?? this.quiet2,
        quiet2FromHour: quiet2FromHour ?? this.quiet2FromHour,
        quiet2ToHour: quiet2ToHour ?? this.quiet2ToHour,
      );

  // --- Who is home ---

  /// The entry of one day as it holds without a schedule.
  int get usualDayHome =>
      someoneHome ? homeAllDay : (homecomingHour ?? awayNoHour);

  /// The schedule's entry for [localDay] (the usual answer without one).
  /// A day of [homeDays] goes first.
  int dayHome(DateTime localDay) => homeDayOn(localDay)
      ? homeAllDay
      : weekHome?[localDay.weekday - 1] ?? usualDayHome;

  /// Whether [localDay] is one of [homeDays].
  bool homeDayOn(DateTime localDay) =>
      homeDays.isNotEmpty && homeDays.contains(isoDay(localDay));

  /// This value with [localDay] in or out of [homeDays]; the days before
  /// [localToday] go.
  HomeRhythm withHomeDay(DateTime localDay, bool home,
          {required DateTime localToday}) =>
      copyWith(homeDays: {
        for (final d in homeDays)
          if (d.compareTo(isoDay(localToday)) >= 0 && d != isoDay(localDay)) d,
        if (home) isoDay(localDay),
      });

  /// Whether someone is home in the daytime on [localDay].
  bool homeOn(DateTime localDay) => dayHome(localDay) == homeAllDay;

  /// The hour someone comes home on [localDay], or null (home all day, or
  /// the time varies).
  int? homecomingOn(DateTime localDay) {
    final e = dayHome(localDay);
    return e >= 0 ? e : null;
  }

  /// r5-a (review 5, §2.6): whether someone is home in the daytime on
  /// most days of the week (four or more); the one answer for what is
  /// judged per season, not per day.
  bool get homeMostDays => weekHome == null
      ? someoneHome
      : weekHome!.where((e) => e == homeAllDay).length >= 4;

  /// Whether some day of the week is away in the daytime.
  bool get awaySomeDay => weekHome == null
      ? !someoneHome
      : weekHome!.any((e) => e != homeAllDay);

  // --- Away and the pause ---

  /// Whether [localDay] lies in the away period.
  bool awayOn(DateTime localDay) {
    final f = awayFrom, u = awayUntil;
    if (f == null || u == null) return false;
    final d = isoDay(localDay);
    return d.compareTo(f) >= 0 && d.compareTo(u) <= 0;
  }

  /// The away period while it is still to come or running on
  /// [localToday], else null (past: ended by itself).
  ({DateTime from, DateTime until})? awayPeriod(DateTime localToday) {
    final f = DateTime.tryParse(awayFrom ?? '');
    final u = DateTime.tryParse(awayUntil ?? '');
    if (f == null || u == null || isoDay(localToday).compareTo(awayUntil!) > 0) {
      return null;
    }
    return (
      from: DateTime(f.year, f.month, f.day),
      until: DateTime(u.year, u.month, u.day)
    );
  }

  /// Whether messages about [localDay] stay away ([quietUntil], or a day
  /// of the away period, [awayOn]).
  bool quietOn(DateTime localDay) =>
      (quietUntil != null && isoDay(localDay).compareTo(quietUntil!) <= 0) ||
      awayOn(localDay);

  /// The pause's last day while it still holds on [localToday], else null.
  DateTime? quietLastDay(DateTime localToday) {
    final q = quietUntil;
    // The pause itself, not an away period (r4-m1).
    if (q == null || isoDay(localToday).compareTo(q) > 0) return null;
    final d = DateTime.tryParse(q);
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  // --- Quiet hours ---

  /// The quiet hours as the price advice takes them, or null when off.
  ///
  /// u2plan (D56): one range for all seven days. Per-weekday quiet hours
  /// (a shift worker who sleeps by day on shift days only) need a stored
  /// field per weekday, a Settings control and texts in every language;
  /// not built yet. Every plan reads this one getter (day plan, price
  /// advice, battery plan, week outlook, greyCheapWindows), so a later
  /// `quietRangeOn(day)` changes them in one place.
  ///
  /// The minutes count with [kQuietHalfHours] on, the second block with
  /// [kSecondQuietBlock] on (each only while its own switch is on).
  QuietHours? get quietRange {
    final half = quietHalfHoursEnabled;
    final fm = half ? quietFromMinute : 0, tm = half ? quietToMinute : 0;
    final second = secondQuietBlockEnabled && quiet2 &&
            quiet2FromHour != quiet2ToHour
        ? QuietHours(quiet2FromHour, quiet2ToHour)
        : null;
    if (!quietHours ||
        quietFromHour * 60 + fm == quietToHour * 60 + tm) {
      return second;
    }
    return QuietHours(quietFromHour, quietToHour,
        fromMinute: fm, toMinute: tm, also: second);
  }

  /// Whether `quietHours` is written: only once changed from the default.
  bool get quietHoursChanged =>
      quietHours ||
      quietFromHour != defaultQuietFromHour ||
      quietToHour != defaultQuietToHour ||
      quietFromMinute != 0 ||
      quietToMinute != 0;

  /// Whether `quietHours2` is written: only once changed from the default.
  bool get quiet2Changed =>
      quiet2 ||
      quiet2FromHour != defaultQuiet2FromHour ||
      quiet2ToHour != defaultQuiet2ToHour;

  // --- Flat JSON (the keys of settings_v1) ---

  /// Reads the flat keys of `settings_v1` as Settings always did. A value
  /// of the wrong type throws (the safe start then drops that one key).
  static HomeRhythm fromJson(Map<String, dynamic> j) {
    final away = storedAway(j['away']);
    return HomeRhythm(
      someoneHome: j['someoneHome'] as bool? ?? true,
      // a25fix6 (home-4): an hour 0..23 only; -1 would read as "home all
      // day" ([homeAllDay]), 30 as tomorrow morning.
      homecomingHour: switch ((j['homecomingHour'] as num?)?.toInt()) {
        final int h when h >= 0 && h <= 23 => h,
        _ => null,
      },
      weekHome: storedWeekHome(j['weekHome']),
      homeDays: {
        if (j['homeDays'] is List)
          for (final d in j['homeDays'] as List)
            if (d is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) d,
      },
      awayFrom: away?.$1,
      awayUntil: away?.$2,
      quietUntil: switch (j['quietUntil']) {
        final String q when RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(q) => q,
        _ => null,
      },
      quietHours:
          j['quietHours'] is Map && (j['quietHours'] as Map)['on'] == true,
      quietFromHour:
          storedHour(j['quietHours'], 'from') ?? defaultQuietFromHour,
      quietToHour: storedHour(j['quietHours'], 'to') ?? defaultQuietToHour,
      quietFromMinute: storedHalfHour(j['quietHours'], 'fromMin'),
      quietToMinute: storedHalfHour(j['quietHours'], 'toMin'),
      quiet2:
          j['quietHours2'] is Map && (j['quietHours2'] as Map)['on'] == true,
      quiet2FromHour:
          storedHour(j['quietHours2'], 'from') ?? defaultQuiet2FromHour,
      quiet2ToHour:
          storedHour(j['quietHours2'], 'to') ?? defaultQuiet2ToHour,
    );
  }

  /// A stored week schedule (seven entries), or null.
  static List<int>? storedWeekHome(Object? raw) {
    if (raw is! List || raw.length != 7) return null;
    final out = <int>[];
    for (final e in raw) {
      if (e is! num) return null;
      final v = e.toInt();
      if (v != homeAllDay && v != awayNoHour && (v < 0 || v > 23)) return null;
      out.add(v);
    }
    return out;
  }

  /// r4-m1: a stored away period (first, last day), or null.
  static (String, String)? storedAway(Object? raw) {
    if (raw is! Map) return null;
    final day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    final f = raw['from'], u = raw['until'];
    if (f is! String || u is! String || !day.hasMatch(f) || !day.hasMatch(u)) {
      return null;
    }
    return f.compareTo(u) <= 0 ? (f, u) : null;
  }

  /// A stored hour 0..23 under [key] of [raw], or null.
  static int? storedHour(Object? raw, String key) {
    if (raw is! Map) return null;
    final v = raw[key];
    return v is int && v >= 0 && v <= 23 ? v : null;
  }

  /// Stored minutes 0 or 30 under [key] of [raw]; anything else 0.
  static int storedHalfHour(Object? raw, String key) =>
      raw is Map && raw[key] == 30 ? 30 : 0;

  @override
  bool operator ==(Object other) =>
      other is HomeRhythm &&
      other.someoneHome == someoneHome &&
      other.homecomingHour == homecomingHour &&
      listEquals(other.weekHome, weekHome) &&
      setEquals(other.homeDays, homeDays) &&
      other.awayFrom == awayFrom &&
      other.awayUntil == awayUntil &&
      other.quietUntil == quietUntil &&
      other.quietHours == quietHours &&
      other.quietFromHour == quietFromHour &&
      other.quietToHour == quietToHour &&
      other.quietFromMinute == quietFromMinute &&
      other.quietToMinute == quietToMinute &&
      other.quiet2 == quiet2 &&
      other.quiet2FromHour == quiet2FromHour &&
      other.quiet2ToHour == quiet2ToHour;

  @override
  int get hashCode => Object.hash(
      someoneHome,
      homecomingHour,
      weekHome == null ? null : Object.hashAll(weekHome!),
      Object.hashAllUnordered(homeDays),
      awayFrom,
      awayUntil,
      quietUntil,
      quietHours,
      quietFromHour,
      quietToHour,
      quietFromMinute,
      quietToMinute,
      quiet2,
      quiet2FromHour,
      quiet2ToHour);
}

const Object _keep = Object();
