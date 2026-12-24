import '../data/countries.dart';
import 'day_plan.dart';
import 'plan_context.dart';
import 'place_clock.dart' show weekStartOf;

/// The share of a run of [kwh] that [availKw] of solar power (what the
/// panels give at most, after the house's base load) can cover: the heavy
/// part ([peakKw] for [peak]) and the rest of the kWh spread over the rest
/// of [program], each up to [availKw]. The planner's own load model
/// ([Appliance]); an upper bound, as if the panels gave their full power
/// the whole run.
double sunShareOf({
  required double kwh,
  required double peakKw,
  required Duration peak,
  required Duration program,
  required double availKw,
}) {
  if (!(kwh > 0)) return 1;
  if (!(availKw > 0)) return 0;
  final peakH = (peak < program ? peak : program).inMinutes / 60;
  final restH = program.inMinutes / 60 - peakH;
  final peakKwh = peakKw * peakH > kwh ? kwh : peakKw * peakH;
  final restKwh = kwh - peakKwh;
  final coveredPeak =
      peakKw <= availKw ? peakKwh : peakKwh * availKw / peakKw;
  final restKw = restH > 0 ? restKwh / restH : 0.0;
  final coveredRest = restH > 0
      ? (restKw < availKw ? restKw : availKw) * restH
      : restKwh;
  final share = (coveredPeak + coveredRest) / kwh;
  return share > 1 ? 1 : share;
}

/// This week on the user's own sun: which days had a run, how many runs,
/// about how many kWh, and what that is worth (cautious, low end).
class SunWeek {
  /// The seven days of the week from its first day ([weekStartOf]; Monday
  /// in most languages): whether something ran on the sun that day.
  final List<bool> days;
  final int runs;
  final double kwh;

  /// Low end of the money, in [currency]; null when the app has no
  /// researched price gap for the country.
  final double? worth;
  final String? currency;

  /// Set while running on the sun saves nothing yet (Dutch netting until
  /// 2027): [worth] is then what it is worth from that year on.
  final int? worthFromYear;

  const SunWeek(this.days, this.runs, this.kwh, this.worth, this.worthFromYear,
      [this.currency]);

  /// From the "yyyy-mm-dd|id" entries of the sun log.
  ///
  /// GROUP-X (angle 235): [usedOf] gives the kWh an entry counted when it
  /// was logged (SunLog.used), or null when that is not known: then its
  /// appliance's kWh of now, as before.
  factory SunWeek.of(
    List<String> entries,
    DateTime localDay,
    SavingsGap? gap,
    PlanContext ctx, [
    Map<String, double> foreign = const {},
    double? Function(String entry)? usedOf,
  ]) {
    // u2a11y (dim 64): from the first day of the week in the app language
    // (Sunday in Hebrew, Saturday in Arabic, else Monday); [days] in that
    // order (weekdaysInOrder).
    final monday = weekStartOf(localDay);
    final days = List.filled(7, false);
    var runs = 0;
    var kwh = 0.0;
    for (final e in entries) {
      final parts = e.split('|');
      if (parts.length != 2) continue;
      final d = DateTime.tryParse(parts[0]);
      if (d == null) continue;
      // Days are whole calendar days; a summer-time switch makes one 23 or
      // 25 hours long, so round.
      final idx =
          (DateTime(d.year, d.month, d.day).difference(monday).inMinutes / 1440)
              .round();
      if (idx < 0 || idx > 6) continue;
      days[idx] = true;
      runs++;
      kwh += usedOf?.call(e) ?? ctx.sunRunKwh(parts[1], foreign);
    }
    return SunWeek(days, runs, kwh, gap == null ? null : kwh * gap.low,
        gap?.fromYear, gap?.currency);
  }
}

/// Last month on the user's own sun, for the month card (research of 28
/// October 2026, §3.1).
class SunMonth {
  /// The month it is about.
  final int year, month;

  /// Runs: own and housemates', each once ([SunLog.entries]).
  final int runs;

  /// Days with at least one run.
  final int days;

  /// About how many kWh those runs used ([PlanContext.runKwh]).
  final double kwh;

  /// Runs per appliance id.
  final Map<String, int> perAppliance;

  /// A housemate's run is among them: the card says "Samen".
  final bool together;

  /// What the runs saved over an ordinary moment, kWh ([SunLog.savedOf]):
  /// the money counts only this. 0 when not asked for.
  final double saved;

  const SunMonth({
    required this.year,
    required this.month,
    required this.runs,
    required this.days,
    required this.kwh,
    required this.perAppliance,
    required this.together,
    this.saved = 0,
  });

  /// [kwh] in whole kWh; null under 1 kWh: then the card says nothing
  /// about kWh. SLOT-LOGICA-2: rounded, not rounded down: the card says
  /// "ongeveer", and 1,95 kWh read as "ongeveer 1 kWh".
  int? get wholeKwh => kwh < 1 ? null : kwh.round();

  /// 'yyyy-mm', the key the card is closed under.
  String get key => '$year-${month.toString().padLeft(2, '0')}';
}

/// The month card's first days: day 1 up to this one of a month.
const monthCardLastDay = 7;

/// The fewest runs for a month card: never "0×" or "1×".
const monthCardMinRuns = 3;

/// The month before [localToday] (a wall date on the roof's clock), from
/// the "yyyy-mm-dd|id" [entries] (own and housemates', each once) and the
/// [own] ones. Null when no card is due: after day [monthCardLastDay], or
/// fewer than [monthCardMinRuns] runs. The log keeps 70 days, so the whole
/// month before is always in it during the first week.
SunMonth? lastMonth(List<String> entries, List<String> own,
    DateTime localToday, double Function(String id) kwhOf,
    {double Function(String entry)? savedOf,
    double? Function(String entry)? usedOf}) {
  if (localToday.day > monthCardLastDay) return null;
  // DateTime normalises month 0 to December of the year before.
  final first = DateTime(localToday.year, localToday.month - 1, 1);
  final m = monthTally(entries, own, first.year, first.month, kwhOf,
      savedOf: savedOf, usedOf: usedOf);
  return m.runs < monthCardMinRuns ? null : m;
}

/// The runs of [month] of [year] in the "yyyy-mm-dd|id" [entries] (own
/// and housemates', each once), with the [own] ones to tell whether a
/// housemate's run is among them. The log keeps 70 days, so the month so
/// far and the whole month before are always in it.
///
/// GROUP-X (angle 235): [usedOf] as in [SunWeek.of].
SunMonth monthTally(List<String> entries, List<String> own, int year,
    int month, double Function(String id) kwhOf,
    {double Function(String entry)? savedOf,
    double? Function(String entry)? usedOf}) {
  final prefix = '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-';
  final ownSet = own.toSet();
  final days = <String>{};
  final per = <String, int>{};
  var runs = 0;
  var kwh = 0.0;
  var saved = 0.0;
  var together = false;
  for (final e in entries.toSet()) {
    if (!e.startsWith(prefix)) continue;
    final parts = e.split('|');
    if (parts.length != 2) continue;
    if (savedOf != null) saved += savedOf(e);
    runs++;
    days.add(parts[0]);
    per[parts[1]] = (per[parts[1]] ?? 0) + 1;
    kwh += usedOf?.call(e) ?? kwhOf(parts[1]);
    if (!ownSet.contains(e)) together = true;
  }
  return SunMonth(
    year: year,
    month: month,
    runs: runs,
    days: days.length,
    kwh: kwh,
    perAppliance: per,
    together: together,
    saved: saved,
  );
}
