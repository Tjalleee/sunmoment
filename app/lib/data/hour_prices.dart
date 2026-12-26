import '../core/day_inputs.dart' show KnownHourPrices, knownHourPrices;
import '../core/place_clock.dart' show isoDay, placeNow;
import '../core/price_advice.dart' show PriceHour, rankHours;
import '../core/tariff.dart' show withSpecialWindow;
import 'day_prices.dart';
import 'dk_grid_store.dart' show gridAdderFor;
import 'settings.dart';
import 'tibber_prices.dart' show tibberActive;

/// Gives the plans of a sunny day the hourly prices of [today] and the next
/// day ([days], ranked as the screens read them; empty: none), so the
/// starts are chosen on the sun and the price together ([knownHourPrices]).
/// Prices forecast long ago ([hourlyPricesOldSince]) do not count.
void setKnownHourPrices(
    Settings s, DateTime today, List<List<PriceHour>> days) {
  final source = _source(s);
  if (source == null) {
    knownHourPrices = null;
    return;
  }
  final known = <String, List<PriceHour>>{};
  for (final (i, hours) in days.indexed) {
    final day = isoDay(DateTime(today.year, today.month, today.day + i));
    if (hours.isNotEmpty && hourlyPricesOldSince(s, day) == null) {
      known[day] = hours;
    }
  }
  final before = knownHourPrices;
  // The same prices again: the same object, so a kept plan stays kept.
  if (before != null &&
      before.source == source &&
      before.days.length == known.length &&
      known.entries.every((e) => _same(before.days[e.key], e.value))) {
    return;
  }
  knownHourPrices = known.isEmpty ? null : KnownHourPrices(source, known);
}

/// [setKnownHourPrices] from the price files already on this phone, without
/// asking the network: the same files Today and the last run in the
/// background planned with. For a message's or the widget's button. Never
/// throws.
Future<void> loadKnownHourPrices(Settings s) async {
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  final days = <List<PriceHour>>[];
  try {
    for (var i = 0; i < 2; i++) {
      final p = _source(s) == null
          ? null
          : await storedHourlyDayPrices(
              s, isoDay(DateTime(today.year, today.month, today.day + i)));
      days.add(p == null
          ? const []
          : withSpecialWindow(
              rankHours(p, gridEurMwh: gridAdderFor(s)), s.specialToday));
    }
  } catch (_) {
    days.clear();
  }
  setKnownHourPrices(s, today, days);
}

/// Null also with the user's own Tibber price, which a button outside the
/// app cannot read without asking.
String? _source(Settings s) =>
    s.dynamicContract && !tibberActive(s) && s.offGrid == null && offersDynamicPrices(s)
        ? hourlySourceCode(s)
        : null;

bool _same(List<PriceHour>? a, List<PriceHour> b) {
  if (a == null || a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].startUtc != b[i].startUtc ||
        a[i].cost != b[i].cost ||
        a[i].mean != b[i].mean) {
      return false;
    }
  }
  return true;
}
