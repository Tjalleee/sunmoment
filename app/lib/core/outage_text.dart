import '../l10n/strings.dart';
import 'day_plan.dart' show TimerKind;
import 'outage_windows.dart';
import 'place_clock.dart';
import 'run_view.dart';

/// The hours without power as text ("14:00–16:30, 20:00–22:00"),
/// each stretch once.
String outageText(Iterable<OutageSpan> spans) =>
    {for (final w in spans) windowText(w.fromUtc, w.toUtc)}
        .join(S.listSeparator);

/// The hours without power on the town's [day], each cut whole: one from
/// 22:00 to 08:00 reads so, not as the two parts this day has of it.
String outageDayText(OutageWindows? cuts, DateTime day) {
  if (cuts == null) return '';
  DateTime at(int d) => placeDateUtc(day.year, day.month, day.day + d);
  final from = at(0), to = at(1);
  return outageText([
    for (final w in cuts.between(at(-1), at(2)))
      if (w.toUtc.isAfter(from) && w.fromUtc.isBefore(to)) w
  ]);
}

/// The end of the last cut of [cuts] between the moment [v]'s timer can be
/// set (from [nowUtc] on) and its start; null without one, or when there
/// is no timer to set.
DateTime? timerAfterCut(RunView v, DateTime nowUtc, OutageWindows? cuts) {
  if (cuts == null ||
      v.over ||
      v.instr.startNow ||
      v.run.appliance.timerKind == TimerKind.none) {
    return null;
  }
  final from = v.settableFromUtc ?? nowUtc;
  final at = v.run.startUtc;
  if (!from.isBefore(at)) return null;
  return cuts.between(from, at).lastOrNull?.toUtc;
}

/// One line per moment for the runs of [views] with a cut before their
/// start ([timerAfterCut]): the timer may lose its setting then. Runs in
/// [except] (marked, left alone, timer not known) have none.
List<String> timerCutLines(
    Iterable<RunView> views, DateTime nowUtc, OutageWindows? cuts,
    {Set<String> except = const {}}) {
  if (cuts == null) return const [];
  final at = <DateTime, List<String>>{};
  for (final v in views) {
    if (except.contains(v.applianceId)) continue;
    final end = timerAfterCut(v, nowUtc, cuts);
    if (end != null) (at[end] ??= []).add(S.applianceName(v.applianceId));
  }
  return [
    for (final e in at.entries)
      S.uitvalTimer(S.joinNames(e.value), clockAt(e.key)),
  ];
}
