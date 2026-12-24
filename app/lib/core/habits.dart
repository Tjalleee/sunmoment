import 'appliance_spec.dart';
import 'day_plan.dart';
import 'place_clock.dart' show isoDay;
import 'week_ahead.dart';

/// "Voorstel voor deze week": how often a household runs each appliance a
/// week, and on which of the coming days. Learned from the log "op eigen
/// zon" (own runs and housemates'), so it stays on the phone. It changes
/// nothing in the day's plan: that still shows every appliance.

/// Where a weekly count comes from.
enum HabitSource { standard, learned, user }

class Habit {
  final String applianceId;

  /// Runs a week, 0..7. 0: no proposal for this appliance.
  final int perWeek;
  final HabitSource source;
  const Habit(this.applianceId, this.perWeek, this.source);
}

/// The count the app starts from ([ApplianceSpec.defaultRunsPerWeek]). On
/// average a household runs about 3–4 washes and 4–5 dishwasher loads a
/// week (Milieu Centraal; A.I.S.E. 2025, as in core/nudge_budget.dart).
/// For the dryer and own appliances there is no such number: they get a
/// proposal only once learned or set.
int? defaultRunsPerWeek(String applianceId) =>
    ApplianceSpec.of(applianceId)?.defaultRunsPerWeek;

/// Whole weeks looked back on, and how many of their best weeks count.
const kHabitWeeks = 8;
const kHabitBestWeeks = 3;

/// Laundry ([ApplianceSpec.laundry]): two days in a row only when no other
/// good day is left.
bool _laundry(String applianceId) =>
    ApplianceSpec.of(applianceId)?.laundry ?? false;
const _nextToChosen = 0.9;

/// Monday (local midnight) of the week holding [day]. By date fields: a
/// summer-time switch makes a day 23 or 25 hours long.
DateTime mondayOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));

/// The days in [entries] ('yyyy-mm-dd|id') per appliance, within the week
/// starting [monday], as 'yyyy-mm-dd'. The same run on two phones is one
/// entry already ([SunLog.entries]).
Map<String, Set<String>> doneInWeek(List<String> entries, DateTime monday) {
  final from = isoDay(monday);
  final to = isoDay(DateTime(monday.year, monday.month, monday.day + 7));
  final out = <String, Set<String>>{};
  for (final e in entries) {
    final i = e.indexOf('|');
    if (i != 10) continue;
    final day = e.substring(0, 10);
    if (day.compareTo(from) < 0 || day.compareTo(to) >= 0) continue;
    out.putIfAbsent(e.substring(11), () => {}).add(day);
  }
  return out;
}

/// What the log says about [applianceId]: the average of its
/// [kHabitBestWeeks] best weeks among the last [kHabitWeeks] whole weeks
/// before the week of [today] in which anything ran on the sun (a holiday
/// or a grey week does not count). Null with fewer such weeks.
///
/// Why the best weeks: the log only holds runs on the sun that someone
/// tapped. In a grey week the laundry still runs, but not in the log.
int? learnedPerWeek(List<String> entries, DateTime today, String applianceId) {
  final monday = mondayOf(today);
  final counts = <int>[];
  for (var w = 1; w <= kHabitWeeks; w++) {
    final start = DateTime(monday.year, monday.month, monday.day - 7 * w);
    final done = doneInWeek(entries, start);
    if (done.isEmpty) continue;
    counts.add(done[applianceId]?.length ?? 0);
  }
  if (counts.length < kHabitBestWeeks) return null;
  counts.sort((a, b) => b.compareTo(a));
  final best = counts.take(kHabitBestWeeks);
  return (best.reduce((a, b) => a + b) / kHabitBestWeeks).round();
}

/// How often each of [applianceIds] runs a week. The user's own number
/// wins; else the learned one when it is not far below the default (a much
/// lower number mostly means few taps), else the default.
Map<String, Habit> weeklyHabits(
  List<String> entries,
  DateTime today,
  Iterable<String> applianceIds,
  Map<String, int> userSet,
) {
  final out = <String, Habit>{};
  for (final id in applianceIds) {
    final user = userSet[id];
    if (user != null) {
      out[id] = Habit(id, user.clamp(0, 7), HabitSource.user);
      continue;
    }
    final standard = defaultRunsPerWeek(id);
    final learned = learnedPerWeek(entries, today, id);
    if (learned != null &&
        learned >= 1 &&
        (standard == null || learned >= standard - 1)) {
      out[id] = Habit(id, learned.clamp(1, 7), HabitSource.learned);
    } else {
      out[id] = Habit(id, standard ?? 0, HabitSource.standard);
    }
  }
  return out;
}

/// One appliance in the proposal.
class ApplianceProposal {
  final Habit habit;

  /// The chosen days, in date order.
  final List<DayOutlook> days;

  /// Runs still to go this week ([Habit.perWeek] minus the ones done).
  final int left;
  const ApplianceProposal(this.habit, this.days, this.left);

  String get applianceId => habit.applianceId;
  bool get done => left <= 0;

  /// Six or seven times a week: every sunny day, no list.
  bool get everySunnyDay => !done && habit.perWeek >= 6;

  /// Fewer good days than runs to go.
  bool get short => !done && days.length < left;

  /// A chosen day from the day after tomorrow on: a rough guess still.
  bool get uncertain => days.any((d) => d.uncertain);
}

class WeekProposal {
  /// About the week that starts tomorrow (Sunday evening).
  final bool nextWeek;

  /// Appliances with a weekly count, in the order given.
  final List<ApplianceProposal> items;

  /// Some day of that week from now on has a forecast; without one the
  /// proposal says nothing at all.
  final bool anyForecast;

  /// The good days left in that week (sunny or mixed, within the forecast).
  final int goodDays;
  const WeekProposal(this.nextWeek, this.items, this.anyForecast, this.goodDays);

  /// Nothing to propose: every appliance is done, or there are no good days.
  bool get noSun => goodDays == 0 && items.any((p) => !p.done);
}

/// On Sunday the proposal is about the next week: the coming-days row has
/// no tile for today, so a proposal for Sunday alone would show nothing;
/// today's own plan stays on the day card.
bool proposalForNextWeek(DateTime nowLocal) =>
    nowLocal.weekday == DateTime.sunday;

/// The proposal for the rest of this week (to Sunday, as far as the
/// forecast reaches), seen at [nowLocal] / [nowUtc].
///
/// [done]: per appliance, the days it already ran this week ([doneInWeek]).
/// [grabToday]: today is a "pak vandaag" day ([WeekOutlook.grabDay]): it
/// goes first, so the proposal never contradicts the day's card.
///
/// Per appliance: the best days by the energy of their best two hours
/// (ties: the earliest), as many as runs are left. Laundry avoids two days
/// in a row while another good day is close in energy.
WeekProposal weekProposal(
  WeekOutlook week,
  Map<String, Habit> habits, {
  required Map<String, Set<String>> done,
  required DateTime nowLocal,
  required DateTime nowUtc,
  bool grabToday = false,
}) {
  final next = proposalForNextWeek(nowLocal);
  final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  final monday = next
      ? DateTime(today.year, today.month, today.day + 1)
      : mondayOf(today);
  final from = isoDay(next ? monday : today);
  final until = isoDay(DateTime(monday.year, monday.month, monday.day + 7));
  final inWeek = [
    for (final d in week.days)
      if (isoDay(d.day).compareTo(from) >= 0 &&
          isoDay(d.day).compareTo(until) < 0)
        d
  ];
  final good = [
    for (final d in inWeek)
      if (d.usable &&
          // a25fix1 (home-5): never a day of the away period, as
          // [nextHomeSunDay]; a day without a window ranks as grey
          // ([DayOutlook.useVerdict]).
          !d.away &&
          d.useVerdict != DayVerdict.weinigZon &&
          // Today only while its window is still ahead.
          (d.index > 0 || d.toUtc!.isAfter(nowUtc)))
        d
  ];
  final items = <ApplianceProposal>[];
  for (final h in habits.values) {
    if (h.perWeek <= 0) continue;
    final ran = next ? const <String>{} : done[h.applianceId] ?? const {};
    final left = h.perWeek - ran.length;
    if (left <= 0) {
      items.add(ApplianceProposal(h, const [], 0));
      continue;
    }
    // Not again on a day it already ran.
    final pool = [for (final d in good) if (!ran.contains(isoDay(d.day))) d];
    final taken = <String>{...ran};
    final chosen = <DayOutlook>[];
    final laundry = _laundry(h.applianceId);
    bool nextTo(DayOutlook d) {
      final before = isoDay(DateTime(d.day.year, d.day.month, d.day.day - 1));
      final after = isoDay(DateTime(d.day.year, d.day.month, d.day.day + 1));
      return taken.contains(before) || taken.contains(after);
    }

    double score(DayOutlook d) =>
        d.blockKwh * (laundry && nextTo(d) ? _nextToChosen : 1.0);
    while (chosen.length < left && pool.isNotEmpty) {
      DayOutlook? best;
      for (final d in pool) {
        if (grabToday && d.index == 0) {
          best = d;
          break;
        }
        if (best == null ||
            score(d) > score(best) + 1e-9 ||
            ((score(d) - score(best)).abs() <= 1e-9 && d.index < best.index)) {
          best = d;
        }
      }
      chosen.add(best!);
      pool.remove(best);
      taken.add(isoDay(best.day));
    }
    chosen.sort((a, b) => a.index.compareTo(b.index));
    items.add(ApplianceProposal(h, chosen, left));
  }
  return WeekProposal(
      next, items, inWeek.any((d) => d.hasForecast), good.length);
}
