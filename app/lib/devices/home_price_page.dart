// UURPRIJS THUIS (27 December 2026): the electricity prices a box in the
// user's own home knows (evcc, an AMS reader), as the app keeps them: per
// quarter hour what a kWh costs, in the box's own currency. Reading only.
library;

/// The app keeps prices per quarter hour.
const kQuarterSeconds = 900;

const _daySeconds = 86400;

/// One answer about prices.
class HomePricePage {
  /// ISO 4217, as the box says ('EUR', 'SEK').
  final String currency;

  /// The price per kWh by the quarter's start in seconds since 1970 (UTC).
  final Map<int, double> perKwh;

  /// The box knows one price for the whole time: no hour is cheaper.
  final bool flat;

  const HomePricePage(
      {required this.currency, required this.perKwh, this.flat = false});
}

/// One stretch with one price, in seconds since 1970 (UTC).
typedef PriceSlot = ({int from, int to, double value});

/// [slots] (any order and any length) per quarter hour. A quarter counts
/// only when the slots cover all of it; with more than one slot in it (five
/// minutes each) their mean, by time. Where two slots overlap the one that
/// starts first counts. Only quarters within two days before and three
/// days after [nowUtc]: a box may give a week ahead, the app plans two days.
Map<int, double> quartersOf(Iterable<PriceSlot> slots, DateTime nowUtc) {
  final now = nowUtc.millisecondsSinceEpoch ~/ 1000;
  final lo = (now - 2 * _daySeconds) ~/ kQuarterSeconds * kQuarterSeconds;
  final hi = lo + 5 * _daySeconds;
  final sorted = [...slots]..sort((a, b) => a.from.compareTo(b.from));
  final sum = <int, double>{};
  final covered = <int, int>{};
  var done = lo;
  for (final s in sorted) {
    var t = s.from < done ? done : s.from;
    final end = s.to > hi ? hi : s.to;
    while (t < end) {
      final q = t ~/ kQuarterSeconds * kQuarterSeconds;
      final next = q + kQuarterSeconds < end ? q + kQuarterSeconds : end;
      sum[q] = (sum[q] ?? 0) + s.value * (next - t);
      covered[q] = (covered[q] ?? 0) + next - t;
      t = next;
    }
    if (end > done) done = end;
  }
  return {
    for (final e in sum.entries)
      // Rounded: 0.3 × 900 / 900 stays 0.3.
      if (covered[e.key] == kQuarterSeconds)
        e.key: double.parse((e.value / kQuarterSeconds).toStringAsFixed(7)),
  };
}

/// Whether all of [values] are the same price.
bool samePrice(Iterable<double> values) {
  double? first;
  for (final v in values) {
    first ??= v;
    if ((v - first).abs() > 1e-6) return false;
  }
  return true;
}
