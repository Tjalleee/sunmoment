/// What the runs of one calendar month add up to: how many, and about how
/// many kWh.
class MonthSum {
  final int runs;
  final double kwh;
  const MonthSum(this.runs, this.kwh);

  MonthSum plus(int runs, double kwh) =>
      MonthSum(this.runs + runs, this.kwh + (kwh.isFinite ? kwh : 0));

  @override
  bool operator ==(Object other) =>
      other is MonthSum && other.runs == runs && other.kwh == kwh;

  @override
  int get hashCode => Object.hash(runs, kwh);

  @override
  String toString() => 'MonthSum($runs, $kwh)';
}

/// Sums per month ('yyyy-mm') of runs that left a log. The logs keep each
/// run for 70 days; before a run goes, it is added here, so a year can be
/// looked back on without keeping every run.
///
/// The month and year of a sum, no day and no appliance.
class MonthSums {
  /// The most months kept: ten years, the oldest go first.
  static const maxMonths = 120;

  /// The most runs and kWh one stored month can hold: a file changed by
  /// hand could hold anything.
  static const _maxRuns = 10000;
  static const _maxKwh = 1e5;

  static final _month = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

  static Map<String, MonthSum> fromJson(Object? j) {
    if (j is! Map) return {};
    final out = <String, MonthSum>{};
    for (final e in j.entries) {
      final v = e.value;
      if (e.key is! String || !_month.hasMatch(e.key as String)) continue;
      if (v is! List || v.length != 2) continue;
      final runs = v[0], kwh = v[1];
      if (runs is! int || runs <= 0 || runs > _maxRuns) continue;
      if (kwh is! num || !kwh.isFinite || kwh < 0 || kwh > _maxKwh) continue;
      out[e.key as String] = MonthSum(runs, kwh.toDouble());
    }
    trim(out);
    return out;
  }

  static Map<String, Object> toJson(Map<String, MonthSum> sums) => {
        for (final e in sums.entries)
          // Watt hours are more than enough for an estimate.
          e.key: [e.value.runs, (e.value.kwh * 1000).round() / 1000],
      };

  /// Adds one run of [day] ('yyyy-mm-dd') to its month.
  static void add(Map<String, MonthSum> sums, String day, double kwh) {
    if (day.length < 7) return;
    final m = day.substring(0, 7);
    if (!_month.hasMatch(m)) return;
    sums[m] = (sums[m] ?? const MonthSum(0, 0)).plus(1, kwh);
  }

  static void trim(Map<String, MonthSum> sums) {
    if (sums.length <= maxMonths) return;
    final keys = sums.keys.toList()..sort();
    for (final k in keys.take(sums.length - maxMonths)) {
      sums.remove(k);
    }
  }
}

/// The months of a log as the screen shows them, the newest first.
class MonthHistory {
  final List<({int year, int month, MonthSum sum})> months;

  /// Every run since the start is in [months]: the oldest month is the
  /// month of the first run. False for a log that lost runs before their
  /// months were kept.
  final bool complete;
  const MonthHistory(this.months, {required this.complete});

  factory MonthHistory.of(Map<String, MonthSum> sums, {required int lifeRuns}) {
    final keys = sums.keys.toList()..sort((a, b) => b.compareTo(a));
    var runs = 0;
    final months = [
      for (final k in keys)
        (
          year: int.parse(k.substring(0, 4)),
          month: int.parse(k.substring(5, 7)),
          sum: sums[k]!
        )
    ];
    for (final m in months) {
      runs += m.sum.runs;
    }
    return MonthHistory(months, complete: runs >= lifeRuns);
  }
}
