import 'dart:math';

import 'day_plan.dart';
import 'place_clock.dart' show daysBetween, placeFields;
import 'week_ahead.dart';

/// How many days a week the user wants a nudge (morning or evening
/// message). Nobody washes every day: on average a household runs about
/// 3–4 washes and 4–5 dishwasher loads a week (Milieu Centraal; A.I.S.E.
/// 2025). One nudge covers every appliance of that day.
enum NudgeRhythm {
  /// About twice a week: only the very best days.
  few(2),

  /// About three times a week (the default).
  some(3),

  /// Every day with enough sun.
  every(7);

  final int perWeek;
  const NudgeRhythm(this.perWeek);

  static NudgeRhythm fromName(String? name) =>
      NudgeRhythm.values.where((r) => r.name == name).firstOrNull ??
      NudgeRhythm.some;
}

/// Whether the day at [index] of [week] gets a nudge.
///
/// Never on a day with little sun. With a weekly budget: what is left of it
/// ([perWeek] minus the days already nudged in the six days before) goes to
/// the sunniest days among this day and the next ones up to
/// [nudgeHorizonDays] ([perWeek] spread over a week: 3 a week looks at today
/// and tomorrow, 2 a week at three days). A day that is not among them
/// waits for a better one.
///
/// Before the simulation of 6 November 2026 the whole forecast (six days)
/// competed: a sunny day lost to a sunnier one four days out, which then
/// lost again to the next one. "3 a week" gave 1.9–2.3 messages, late in
/// the week, and the laundry ended up on a grey day. With the shorter
/// look-ahead (same simulation): 2.8–3.0 a week on the Utrecht roof, and
/// in October 1.44 → 1.72 kWh own sun per wash from this rule alone
/// (internal notes). A month with few sunny days
/// still gives fewer: never a nudge on a grey day.
///
/// [quietWeek] (kernflow B5, the safety net): nothing was sent in the
/// seven days before [index]'s day: the first day with something to say
/// gets its message, whatever the rhythm would pick (the winter Sunday
/// message is off, [kWeekMessage]).
bool worthNudge(WeekOutlook week, int index,
    {required int perWeek,
    required int nudgedLastSixDays,
    bool quietWeek = false}) {
  if (index < 0 || index >= week.days.length) return false;
  final day = week.days[index];
  // P037-0 (honderd perspectieven): ranked by [DayOutlook.useVerdict],
  // like the week strip. A clear winter day whose sun the heat pump takes
  // has no window and no message; it must not take the slot of a mixed
  // day that has one.
  if (!day.hasForecast || day.useVerdict == DayVerdict.weinigZon) return false;
  // Review SM-026: the safety net only holds when nothing was sent, as
  // [quietWeek] says; it never overrides a budget that is used up (the
  // scheduler passes it only with no nudge in the six days before).
  if (perWeek >= 7 || (quietWeek && nudgedLastSixDays <= 0)) return true;
  final left = perWeek - nudgedLastSixDays;
  if (left <= 0) return false;
  final last = index + nudgeHorizonDays(perWeek) - 1;
  // Update 2 (u2msg, D57): a day away never competes ([DayOutlook.away]).
  // Before, a sunnier day of the trip took the slot of the last day at
  // home.
  final good = [
    for (final d in week.days)
      if (d.index >= index &&
          d.index <= last &&
          d.hasForecast &&
          (d.index == index || !d.away) &&
          d.useVerdict != DayVerdict.weinigZon)
        d
  ]..sort((a, b) {
      final c = b.blockKwh.compareTo(a.blockKwh);
      return c != 0 ? c : a.index.compareTo(b.index);
    });
  return good.indexOf(day) < left;
}

/// How many days (this one included) compete for a nudge with a rhythm of
/// [perWeek] a week: a week divided by the rhythm, at least one (3 a week:
/// 2 days; 2 a week: 3 days).
int nudgeHorizonDays(int perWeek) => perWeek <= 0 ? 7 : max(1, 7 ~/ perWeek);

/// Kernflow B5 (§4, "Vaste zon"): days that make one streak with the
/// day at [index]: it and the four after it are sunny, each with a window
/// that starts and ends within [slack] of this day's.
const kSteadyDays = 5;

/// Tests whose weather is the same every day (most of them) switch the
/// "vaste zon" quiet off (test/flutter_test_config.dart); the tests about
/// it switch it on.
bool debugSteadySunOff = false;

/// The window of [week]'s day [index] as minutes of its own day
/// ('from|to'), when [index] starts a steady streak; else null.
String? steadyWindow(WeekOutlook week, int index,
    {Duration slack = const Duration(minutes: 60)}) {
  if (index < 0 || index + kSteadyDays > week.days.length) return null;
  int? minutes(DateTime? utc, DateTime day) =>
      utc == null ? null : wallMinutes(utc, day);
  final first = week.days[index];
  final f0 = minutes(first.fromUtc, first.day);
  final t0 = minutes(first.toUtc, first.day);
  if (f0 == null || t0 == null) return null;
  for (var i = index; i < index + kSteadyDays; i++) {
    final d = week.days[i];
    if (!d.hasForecast || d.verdict != DayVerdict.zonnig) return null;
    final f = minutes(d.fromUtc, d.day), t = minutes(d.toUtc, d.day);
    if (f == null || t == null) return null;
    if ((f - f0).abs() > slack.inMinutes || (t - t0).abs() > slack.inMinutes) {
      return null;
    }
  }
  return '$f0|$t0';
}

/// The clock time of [utc] on the town's clock as minutes after the
/// midnight that starts [day] (a local date). Logic round 1 (15 November
/// 2026): by the clock's fields, not by the real time since midnight,
/// which on the day the clocks change was an hour off (and, with the
/// phone in another zone, on the phone's own change day), so a steady
/// window looked moved.
int wallMinutes(DateTime utc, DateTime day) {
  final w = placeFields(utc);
  return daysBetween(day, w) * 1440 + w.hour * 60 + w.minute;
}

/// Whether the day at [index] stays quiet because its streak already had
/// its one message: [stored] is the streak that had it
/// ('yyyy-mm-dd|from|to', [steadyWindow]), [today] the day at [index]
/// ('yyyy-mm-dd'). Quiet while the same window holds and that message is
/// less than [kSteadyDays] + 2 days old; a changed window speaks again.
bool steadyQuiet(WeekOutlook week, int index,
    {required String? stored, required String today}) {
  if (debugSteadySunOff) return false;
  if (stored == null || index < 0 || index >= week.days.length) return false;
  final p = stored.split('|');
  if (p.length != 3) return false;
  final since = DateTime.tryParse(p[0]);
  final now = DateTime.tryParse(today);
  if (since == null || now == null) return false;
  final age = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(since.year, since.month, since.day))
      .inDays;
  if (age <= 0 || age > kSteadyDays + 2) return false;
  final d = week.days[index];
  if (!d.hasForecast || d.verdict != DayVerdict.zonnig) return false;
  int? minutes(DateTime? utc) => utc == null ? null : wallMinutes(utc, d.day);
  final f = minutes(d.fromUtc), t = minutes(d.toUtc);
  final f0 = int.tryParse(p[1]), t0 = int.tryParse(p[2]);
  if (f == null || t == null || f0 == null || t0 == null) return false;
  return (f - f0).abs() <= 60 && (t - t0).abs() <= 60;
}

/// Kernflow B5 (§4, "Vaste zon"): the streak's closing day. The day at
/// [index] is quiet in its streak ([steadyQuiet]) and the next day is not
/// sunny: one message closes it ("Morgen minder zon. …").
bool steadyEnds(WeekOutlook week, int index,
    {required String? stored, required String today}) {
  if (!steadyQuiet(week, index, stored: stored, today: today)) return false;
  if (index + 1 >= week.days.length) return false;
  final next = week.days[index + 1];
  return next.hasForecast && next.verdict != DayVerdict.zonnig;
}
