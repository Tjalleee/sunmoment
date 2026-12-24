import 'appliance_spec.dart';

/// How a run spreads its kWh over its length, per built-in appliance id
/// (internal notes §7: "per kwartier rekenen, over de
/// hele run"): [ApplianceSpec.runShape], where the shapes and their
/// source (REFIT, CC BY 4.0) are.
final Map<String, List<double>> kRunShapes = {
  for (final a in ApplianceId.values) a.id: ?a.spec.runShape,
};

/// One stretch of a run and the share of its kWh used in it.
typedef RunPiece = ({DateTime fromUtc, DateTime toUtc, double share});

/// The run of [applianceId] from [startUtc] for [length], cut at every
/// quarter hour, each piece with its share of the kWh. update 4 (#14):
/// an appliance without a measured shape (own appliances) spreads its
/// kWh evenly over the run, as the price planner weighs it; before, all
/// of it sat in the start quarter, so an 8-hour run cost one quarter's
/// price. A run shorter than a minute: one piece, the start quarter.
List<RunPiece> runPieces(
    String applianceId, DateTime startUtc, Duration length) {
  final shape = kRunShapes[applianceId] ?? const [1.0];
  final total = length.inSeconds;
  if (total < 60) {
    return [
      (
        fromUtc: startUtc,
        toUtc: _nextQuarter(startUtc),
        share: 1.0
      )
    ];
  }
  final out = <RunPiece>[];
  final parts = shape.length;
  for (var i = 0; i < parts; i++) {
    final a = startUtc.add(Duration(seconds: total * i ~/ parts));
    final b = startUtc.add(Duration(seconds: total * (i + 1) ~/ parts));
    final span = b.difference(a).inSeconds;
    if (span <= 0) continue;
    // Cut at the quarter hours, so each piece has one price.
    var from = a;
    while (from.isBefore(b)) {
      final next = _nextQuarter(from);
      final to = next.isBefore(b) ? next : b;
      out.add((
        fromUtc: from,
        toUtc: to,
        share: shape[i] * to.difference(from).inSeconds / span
      ));
      from = to;
    }
  }
  return out;
}

/// The next whole quarter hour after [t] (UTC quarters are the town's
/// quarters in every zone whose offset is a whole number of quarter
/// hours, Nepal's +5:45 and Chatham's +12:45 included).
DateTime _nextQuarter(DateTime t) {
  final m = t.minute - t.minute % 15;
  final q = DateTime.utc(t.year, t.month, t.day, t.hour, m);
  return q.add(const Duration(minutes: 15));
}

/// The mean price a run of [applianceId] pays from [startUtc] for
/// [length]: each piece at the price of its moment ([priceAt] takes a
/// UTC moment). Null when one price is unknown.
double? runPrice(String applianceId, DateTime startUtc, Duration length,
    double? Function(DateTime utc) priceAt) {
  var sum = 0.0;
  for (final p in runPieces(applianceId, startUtc, length)) {
    final v = priceAt(p.fromUtc);
    if (v == null) return null;
    sum += p.share * v;
  }
  return sum;
}
