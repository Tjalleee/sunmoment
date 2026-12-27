/// Improvement round of 24 December 2026 (group A): the hot-water boiler
/// in a home without panels, on the grid, with a price that changes in the
/// day (fixed cheap hours, a day/night contract, or hourly prices). Before,
/// such a home was never asked about its boiler: the boiler only followed
/// the sun. Heating it in the cheap hours is the advice consumer bodies
/// give for exactly these contracts:
/// - Test-Aankoop, "Hoe werkt een dynamisch energietarief?" (4 June 2026,
///   https://www.test-aankoop.be/woning-energie/gas-elektriciteit-mazout-pellets/dossier/dynamische-tarieven-elektriciteit,
///   opened 24 December 2026): a dynamic tariff pays when most of the use
///   can be planned in the cheap moments, for instance by planning when
///   the boiler runs;
/// - Test-Aankoop, "Dag- en nachttarief: tweevoudig tarief nog
///   interessant?" (14 February 2025,
///   https://www.test-aankoop.be/woning-energie/gas-elektriciteit-mazout-pellets/nieuws/dag-en-nachttarief-tweevoudig-tarief-nog-interessant,
///   opened 24 December 2026): an electric boiler programmed to heat at
///   night moves its use into the cheap hours.
/// No amount and no percentage is promised.
library;

import 'ev_charge.dart' show evCheapAdvice;
import 'outage_windows.dart' show OutageWindows;
import 'price_advice.dart' show PriceHour;

/// The cheapest stretch of [heatUp] (the boiler's heat-up time) in
/// [slots] (hourly or quarter-hour prices), from [nowUtc] up to [horizon]
/// ahead or the last price known, whichever comes first. Null when the
/// prices do not hold a whole heat-up in that time, miss an hour on the
/// way, or cost the same all through (the time then does not matter).
/// Never in the hours without power ([off]).
({DateTime fromUtc, DateTime toUtc})? boilerCheapWindow({
  required List<PriceHour> slots,
  required DateTime nowUtc,
  required Duration heatUp,
  Duration horizon = const Duration(hours: 24),
  OutageWindows? off,
}) {
  if (slots.isEmpty || heatUp <= Duration.zero) return null;
  var end = nowUtc.add(horizon);
  final last = slots
      .map((h) => h.endUtc)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  if (last.isBefore(end)) end = last;
  if (!end.isAfter(nowUtc)) return null;
  final a = evCheapAdvice(
    off: off,
    slots: slots,
    nowUtc: nowUtc,
    readyByUtc: end,
    need: heatUp,
  );
  if (a == null || a.tooShort) return null;
  return (fromUtc: a.fromUtc, toUtc: a.toUtc);
}
