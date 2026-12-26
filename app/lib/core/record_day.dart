/// FLAGS agent (16 November 2026, backlog M2, behind [recordDayEnabled] in
/// config.dart, on at launch): "Naar verwachting de zonnigste dag sinds je
/// begon", one calm line in the day's card (where "De zon is terug"
/// stands; never both). No message, no streak, no count.
library;

import '../data/yield_log.dart';
import 'place_clock.dart' show isoDay;

/// Not again within this many days after the line was shown: in spring
/// the days grow, and a record every few days would be a streak.
const kRecordQuietDays = 14;

/// Days with an expectation stored before today, at least: "since you
/// began" says nothing in the first weeks.
const kRecordMinStoredDays = 14;

/// Today must beat every stored day by this share (2%): a tie or a
/// rounding difference is no record.
const kRecordMargin = 1.02;

/// A record day: today beats every stored day since [since], the oldest
/// day in the log without a stretch the app was not used
/// ([unseenStretch]). [sinceStart]: the log goes back to the first day of
/// use (then "sinds je begon"; else "sinds [since]", for example after a
/// new roof cleared the log, or after 400 days).
class RecordDay {
  final DateTime since;
  final bool sinceStart;
  const RecordDay(this.since, {required this.sinceStart});
}

/// Whether today is the sunniest day on record, from the model's own
/// expectations in [log] (all made with the frozen yardstick, so the days
/// compare fairly; past days are never rewritten). [todayKwh] is today's
/// expectation as stored in the log, [sunny] whether today's verdict is
/// sunny, [ratedKw] the roof's AC power (no record on a dark day: today
/// needs 1.5 kWh per kW, as "De zon is terug": [brightEnoughDay]).
/// [lastShown]: the day the
/// line was last shown (it stays that day). [startedOn]: the first day of
/// use (the trial's start), when known. Null: no record today.
RecordDay? recordDay(
  YieldLog log,
  DateTime today, {
  required double todayKwh,
  required bool sunny,
  required double ratedKw,
  DateTime? lastShown,
  DateTime? startedOn,
}) {
  if (!sunny || !brightEnoughDay(todayKwh, ratedKw)) return null;
  final t = DateTime.utc(today.year, today.month, today.day);
  int ageOf(DateTime d) =>
      t.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (lastShown != null) {
    final age = ageOf(lastShown);
    if (age > 0 && age < kRecordQuietDays) return null;
  }
  final todayKey = isoDay(today);
  DateTime? oldest;
  final days = <DateTime>[];
  var best = 0.0;
  var stored = 0;
  for (final e in log.expected.entries) {
    if (e.key.compareTo(todayKey) >= 0) continue;
    final d = DateTime.tryParse(e.key);
    if (d == null) continue;
    stored++;
    days.add(d);
    if (e.value > best) best = e.value;
    if (oldest == null || d.isBefore(oldest)) oldest = d;
  }
  if (oldest == null || stored < kRecordMinStoredDays) return null;
  if (todayKwh <= best * kRecordMargin) return null;
  // Weeks the app was not used may have had a sunnier day: the claim goes
  // back to the day it was used again.
  days.sort((a, b) => b.compareTo(a));
  final seen = <DateTime>[];
  var next = today;
  for (final d in days) {
    if (unseenStretch([d], next)) break;
    seen.add(d);
    next = d;
  }
  if (seen.length < kRecordMinStoredDays) return null;
  final since = seen.last;
  final start = startedOn;
  final sinceStart = since == oldest &&
      start != null &&
      ageOf(oldest) >= ageOf(DateTime(start.year, start.month, start.day)) - 1;
  return RecordDay(since, sinceStart: sinceStart);
}
