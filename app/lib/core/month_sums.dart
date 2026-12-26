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

  /// What the months of [year] add up to.
  MonthSum yearSum(int year) => months
      .where((m) => m.year == year)
      .fold(const MonthSum(0, 0), (a, m) => a.plus(m.sum.runs, m.sum.kwh));

  /// This year's whole months against the same months of last year, seen
  /// from [today] (a local date): not the month that still runs, and only
  /// months after the first one of the log (that one may be half). Null
  /// without such a month, or with no run in either.
  SameMonths? sameMonths(DateTime today) {
    if (months.isEmpty) return null;
    final first = months.last, last = today.year - 1;
    if (first.year > last) return null;
    final from = first.year == last ? first.month + 1 : 1;
    final to = today.month - 1;
    if (from > to) return null;
    int runs(int year) => months
        .where((m) => m.year == year && m.month >= from && m.month <= to)
        .fold(0, (a, m) => a + m.sum.runs);
    final now = runs(today.year), before = runs(last);
    if (now == 0 && before == 0) return null;
    return (from: from, to: to, runs: now, lastYear: last, lastRuns: before);
  }
}

/// The runs of the months [from]–[to] this year and in [lastYear].
typedef SameMonths = ({int from, int to, int runs, int lastYear, int lastRuns});
