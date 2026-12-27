import 'package:flutter/foundation.dart' show listEquals;

import '../config.dart' show outageWindowsEnabled;
import 'place_clock.dart' show placeFields;

/// One slot of a schedule of hours without power (load shedding), on the
/// town's clock: from [fromMin] up to [toMin] (minutes of the day); past
/// midnight when [toMin] is the smaller one. [days]: the weekdays the slot
/// begins on (1: Monday to 7: Sunday); a slot past midnight belongs to the
/// day it begins on.
class OutageSlot {
  final int fromMin;
  final int toMin;
  final Set<int> days;
  const OutageSlot(this.fromMin, this.toMin, {this.days = everyDay});

  static const everyDay = {1, 2, 3, 4, 5, 6, 7};

  bool get daily => days.length == 7;

  /// The minutes it lasts, from 1 to 1439.
  int get minutes => (toMin - fromMin) % 1440;

  /// `{from, to}` in minutes, with `days` only when not every day.
  Map<String, dynamic> toJson() => {
        'from': fromMin,
        'to': toMin,
        if (!daily) 'days': days.toList()..sort(),
      };

  /// Null for anything that is no slot.
  static OutageSlot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final f = raw['from'], t = raw['to'], d = raw['days'];
    if (f is! int || t is! int || f == t) return null;
    if (f < 0 || f >= 1440 || t < 0 || t >= 1440) return null;
    if (d == null) return OutageSlot(f, t);
    if (d is! List) return null;
    final days = {
      for (final x in d)
        if (x is int && x >= 1 && x <= 7) x
    };
    return days.isEmpty ? null : OutageSlot(f, t, days: days);
  }

  @override
  bool operator ==(Object other) =>
      other is OutageSlot &&
      other.fromMin == fromMin &&
      other.toMin == toMin &&
      other.days.length == days.length &&
      other.days.containsAll(days);

  @override
  int get hashCode =>
      Object.hash(fromMin, toMin, Object.hashAllUnordered(days));
}

/// A stretch without power.
typedef OutageSpan = ({DateTime fromUtc, DateTime toUtc});

/// Hours without power on a fixed schedule, as the user typed them
/// ([Settings.outages]). No plan runs an appliance in one. Behind
/// [outageWindowsEnabled]: off, nothing is blocked. The app does not
/// notice an outage itself.
class OutageWindows {
  final List<OutageSlot> slots;
  const OutageWindows(this.slots);

  /// The most slots kept: four a day, other ones each day of the week.
  static const maxSlots = 28;

  /// How far a planned run stays from a slot: a schedule and a timer are
  /// not exact to the minute (an own choice).
  static const margin = Duration(minutes: 15);

  /// The stored list; broken entries and doubles are left out.
  static List<OutageSlot> listFromJson(Object? raw) => raw is! List
      ? const []
      : {for (final e in raw) ?OutageSlot.fromJson(e)}
          .take(maxSlots)
          .toList();

  /// Whether any part of [startUtc, endUtc) lies in one of the slots.
  bool touches(DateTime startUtc, DateTime endUtc) {
    if (!outageWindowsEnabled || slots.isEmpty) return false;
    if (!startUtc.isBefore(endUtc)) return false;
    final a = placeFields(startUtc), b = placeFields(endUtc);
    // Across a change of the clock the wall time jumps: per minute.
    if (_wall(b).difference(_wall(a)) != endUtc.difference(startUtc)) {
      for (var t = startUtc;
          t.isBefore(endUtc);
          t = t.add(const Duration(minutes: 1))) {
        if (containsWall(placeFields(t))) return true;
      }
      return false;
    }
    final from = a.hour * 60 + a.minute + a.second / 60;
    final to = from + endUtc.difference(startUtc).inSeconds / 60;
    // From the day before: a slot past midnight.
    for (var d = -1; d * 1440 < to; d++) {
      final day = (a.weekday - 1 + d) % 7 + 1;
      for (final s in slots) {
        if (!s.days.contains(day)) continue;
        final f = d * 1440 + s.fromMin;
        if (f < to && f + s.minutes > from) return true;
      }
    }
    return false;
  }

  /// Whether the wall time [w] lies in one of the slots.
  bool containsWall(DateTime w) {
    if (!outageWindowsEnabled) return false;
    final m = w.hour * 60 + w.minute;
    final before = w.weekday == 1 ? 7 : w.weekday - 1;
    return slots.any((s) => s.fromMin < s.toMin
        ? s.days.contains(w.weekday) && m >= s.fromMin && m < s.toMin
        : s.days.contains(w.weekday) && m >= s.fromMin ||
            s.days.contains(before) && m < s.toMin);
  }

  /// The same slots on every day of the week: for a setting that holds for
  /// weeks (a time switch).
  OutageWindows get everyDay => OutageWindows(
      [for (final s in slots) OutageSlot(s.fromMin, s.toMin)]);

  /// The parts of [fromUtc, toUtc) with power.
  List<OutageSpan> freeIn(DateTime fromUtc, DateTime toUtc) {
    final out = <OutageSpan>[];
    var t = fromUtc;
    for (final c in between(fromUtc, toUtc)) {
      if (c.fromUtc.isAfter(t)) out.add((fromUtc: t, toUtc: c.fromUtc));
      t = c.toUtc;
    }
    if (toUtc.isAfter(t)) out.add((fromUtc: t, toUtc: toUtc));
    return out;
  }

  /// Whether a slot, on any day of the week, touches the clock hours
  /// [fromHour] up to [toHour] of a day (0 to 24).
  bool cutsHours(int fromHour, int toHour) =>
      outageWindowsEnabled &&
      slots.any((s) {
        final f = s.fromMin, t = s.fromMin + s.minutes;
        final a = fromHour * 60, b = toHour * 60;
        return f < b && t > a || f - 1440 < b && t - 1440 > a;
      });

  /// The stretches without power in [fromUtc, toUtc), in order; slots that
  /// touch are one. Read minute by minute only at a change of the clock.
  List<OutageSpan> between(DateTime fromUtc, DateTime toUtc) {
    final out = <OutageSpan>[];
    if (!outageWindowsEnabled || slots.isEmpty) return out;
    DateTime? open;
    var t = fromUtc;
    while (t.isBefore(toUtc)) {
      final off = containsWall(placeFields(t));
      if (off) open ??= t;
      if (!off && open != null) {
        out.add((fromUtc: open, toUtc: t));
        open = null;
      }
      t = _next(t, off);
    }
    if (open != null) out.add((fromUtc: open, toUtc: toUtc));
    return out;
  }

  /// The next moment worth looking at after [t]: the next whole quarter
  /// hour when nothing changes before it, else the next minute.
  DateTime _next(DateTime t, bool off) {
    const q = 15 * 60 * 1000;
    final ms = t.millisecondsSinceEpoch;
    final quarter =
        DateTime.fromMillisecondsSinceEpoch(ms - ms % q + q, isUtc: true);
    final a = placeFields(t);
    final m = a.hour * 60 + a.minute;
    final n = m + quarter.difference(t).inMinutes;
    final edge = slots.any((s) =>
        s.fromMin > m && s.fromMin < n || s.toMin > m && s.toMin < n);
    return edge
        ? DateTime.fromMillisecondsSinceEpoch(ms - ms % 60000 + 60000,
            isUtc: true)
        : quarter;
  }

  static DateTime _wall(DateTime w) =>
      DateTime.utc(w.year, w.month, w.day, w.hour, w.minute, w.second);

  @override
  bool operator ==(Object other) =>
      other is OutageWindows && listEquals(other.slots, slots);

  @override
  int get hashCode => Object.hashAll(slots);
}
