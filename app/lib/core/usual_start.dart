import 'place_clock.dart' show placeTime;

/// Fewest days with a tap before [usualStartMinutes] says anything.
const usualStartMinDays = 8;

/// When the user usually starts the day's first appliance, in minutes
/// after midnight on the town's clock: the median, over the last
/// [withinDays] days, of each day's first tap in the app. Null with fewer
/// than [usualStartMinDays] days. [taps]: the moments (UTC) of taps in the
/// app; a tap on the button of a message says nothing about the habit.
int? usualStartMinutes(Iterable<DateTime> taps, DateTime nowUtc,
    {int withinDays = 42}) {
  final from = nowUtc.subtract(Duration(days: withinDays));
  final first = <DateTime, int>{};
  for (final t in taps) {
    if (t.isBefore(from) || t.isAfter(nowUtc)) continue;
    final w = placeTime(t);
    final day = DateTime(w.year, w.month, w.day);
    final m = w.hour * 60 + w.minute;
    // A tap at night belongs to the evening before, not to a morning.
    if (w.hour < 5) continue;
    if (first[day] case final had? when had <= m) continue;
    first[day] = m;
  }
  if (first.length < usualStartMinDays) return null;
  final all = first.values.toList()..sort();
  return all[all.length ~/ 2];
}

/// The time to offer for the morning message, in minutes after midnight:
/// a quarter of an hour or more before [usual], on a quarter, between
/// 5:00 and 11:00. Null when it is close to [now] already, or when the
/// day usually starts too late for a morning message to be about it.
int? betterMorningTime(int? usual, int now) {
  if (usual == null || usual > 12 * 60) return null;
  final t = ((usual - 15) ~/ 15 * 15).clamp(5 * 60, 11 * 60);
  return (t - now).abs() < 45 ? null : t;
}
