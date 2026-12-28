// UURPRIJS THUIS (27 December 2026): one place for "the user's own
// electricity price", whatever tells it: their Tibber account
// (tibber_prices.dart) or a box in their own home (home_prices.dart: evcc,
// an AMS reader). What the plan needs to know is the same for all: it is
// the user's own price instead of the zone's exchange price, no formula of
// ours goes on top, and it is in the user's own currency.
library;

import '../core/dk_grid.dart' show kDkkPerEur;
import '../core/place_clock.dart';
import '../core/price_advice.dart' show AllInFormula;
import '../devices/device_config.dart';
import '../devices/live_service.dart' show deviceBrandAllowed;
import '../config.dart';
import 'day_prices.dart' show DayPrices;
import 'settings.dart';

/// Who tells the user's own price. [zone]: what its hours are known under
/// in place of a price zone's code.
enum OwnPriceSource {
  tibber('TIBBER', null),
  evcc('EVCC', DeviceProtocol.evcc),
  ams('AMS', DeviceProtocol.amsReader);

  const OwnPriceSource(this.zone, this.protocol);
  final String zone;

  /// The linked device that tells it; null: not a device.
  final DeviceProtocol? protocol;
}

/// The currencies an own price may be in, each with how many times larger
/// than for the euro the planner's limits per MWh are taken
/// (core/price_advice.dart: kFlatDaySpread, kNoticeableSpread,
/// kSpikeSpread).
///
/// OWN CHOICE (27 December 2026), not an exchange rate, exactly as
/// [PriceMarket.spreadScale] does it for the yen, and in step with
/// kMoneyFloorOwn (ui/today/tariff_day.dart): the prices stay in the
/// user's own currency; only the round limits ("half a cent makes no
/// difference") are taken in round numbers of that currency. A currency
/// not in this list is not used: "Je eigen stroomprijs" then says so.
/// DKK is 1: it is counted in euros at the peg ([kDkkPerEur]), as all
/// Danish prices in the app.
const kOwnPriceScale = <String, double>{
  'EUR': 1, 'DKK': 1, 'GBP': 1, 'CHF': 1, 'USD': 1, //
  'CAD': 1, 'AUD': 1, 'NZD': 1, 'SGD': 1,
  'SEK': 10, 'NOK': 10, 'CZK': 20, 'PLN': 5, 'RON': 5, 'HUF': 400,
  'ILS': 5, 'BRL': 5, 'TRY': 40, 'MXN': 20, 'ZAR': 20,
  'JPY': 100, 'INR': 100, 'CNY': 10, 'HKD': 10, 'TWD': 40,
};

/// The linked device that can tell [source]'s price, or null.
DeviceConfig? ownPriceDevice(Settings s, OwnPriceSource source) {
  final p = source.protocol;
  if (p == null || !homePricesEnabled || !deviceLinkOn) return null;
  for (final d in s.devices.usable) {
    if (d.protocol == p && deviceBrandAllowed(d)) return d;
  }
  return null;
}

/// The linked devices that could tell a price, one per source.
List<OwnPriceSource> homePriceSources(Settings s) => [
      for (final o in OwnPriceSource.values)
        if (ownPriceDevice(s, o) != null) o,
    ];

/// The box at home whose prices the plan uses: chosen by the user
/// ([Settings.homePriceFrom], off by default), still linked, and in a
/// currency the planner can take.
OwnPriceSource? homePriceSourceOf(Settings s) {
  final from = s.homePriceFrom;
  if (from == null || !kOwnPriceScale.containsKey(s.currency)) return null;
  for (final o in OwnPriceSource.values) {
    if (o.protocol?.code == from) return ownPriceDevice(s, o) == null ? null : o;
  }
  return null;
}

/// Whether the plan uses the prices of a box at home.
bool homePriceActive(Settings s) => homePriceSourceOf(s) != null;

/// Whose own price the plan uses, or null: then the zone's prices, if any.
OwnPriceSource? ownPriceSourceOf(Settings s) =>
    homePriceSourceOf(s) ??
    (tibberOn && s.tibberHomeId != null ? OwnPriceSource.tibber : null);

/// Whether the plan uses the user's own price.
bool ownPriceActive(Settings s) => ownPriceSourceOf(s) != null;

/// What [source]'s hours in [currency] are known under. A currency other
/// than the euro (and the Danish krone, counted in euros) is in the name,
/// so a mean kept in one currency is never held against another, and
/// [ownPriceZoneScale] finds its limits.
String ownPriceZone(OwnPriceSource source, String? currency) =>
    currency == null || currency == 'EUR' || currency == 'DKK'
        ? source.zone
        : '${source.zone}-$currency';

/// [kOwnPriceScale] of a code made by [ownPriceZone]; null for any other.
double? ownPriceZoneScale(String code) {
  for (final o in OwnPriceSource.values) {
    if (code == o.zone) return 1;
    if (code.startsWith('${o.zone}-')) {
      return kOwnPriceScale[code.substring(o.zone.length + 1)] ?? 1;
    }
  }
  return null;
}

/// From a price per kWh in [currency] to the planner's own money: the same
/// currency, but DKK as euros at the peg. Null: a currency the planner
/// cannot take ([kOwnPriceScale]).
double Function(double perKwh)? ownPriceUnit(String? currency) =>
    !kOwnPriceScale.containsKey(currency)
        ? null
        : currency == 'DKK'
            ? (v) => v / kDkkPerEur
            : (v) => v;

/// The formula for an own price in [currency]: nothing on top (no tax, no
/// markup, no VAT); DKK counts back at the peg. Null: see [ownPriceUnit].
AllInFormula? ownPriceFormula(String? currency) =>
    currency == null || !kOwnPriceScale.containsKey(currency)
        ? null
        : AllInFormula(
            taxPerKwh: 0,
            markupPerKwh: 0,
            vatPercent: 0,
            currency: currency,
            exchangeRate: currency == 'DKK' ? kDkkPerEur : 1);

/// A gap in the middle of a day of at most this many quarters (an hour)
/// is filled with the quarter before it ([ownPriceFillGaps]); a longer one
/// stays a gap.
const kOwnPriceMaxFill = 4;

/// The first and last second of the town's day [y]-[m]-[d] (23, 24 or 25
/// hours), since 1970 (UTC); the last not included.
(int, int) ownPriceDay(int y, int m, int d) => (
      placeDateUtc(y, m, d).millisecondsSinceEpoch ~/ 1000,
      placeDateUtc(y, m, d + 1).millisecondsSinceEpoch ~/ 1000
    );

/// [perKwh] with each gap of at most [kOwnPriceMaxFill] quarters inside the
/// town's day [y]-[m]-[d] filled with the quarter before it: only between
/// two known quarters of that day, so one missing quarter does not end
/// the day's prices there (placeDaySlice keeps the first stretch).
Map<int, double> ownPriceFillGaps(
    Map<int, double> perKwh, int y, int m, int d) {
  final (from, to) = ownPriceDay(y, m, d);
  final out = {...perKwh};
  int? lastKnown;
  for (var t = from; t < to; t += 900) {
    if (perKwh.containsKey(t)) {
      final l = lastKnown;
      final missing = l == null ? 0 : (t - l) ~/ 900 - 1;
      if (l != null && missing > 0 && missing <= kOwnPriceMaxFill) {
        for (var g = l + 900; g < t; g += 900) {
          out[g] = perKwh[l]!;
        }
      }
      lastKnown = t;
    }
  }
  return out;
}

/// Prices per kWh by quarter as [DayPrices] runs (each without gaps),
/// per MWh (×1000), known under [zone].
List<DayPrices> ownPriceRuns(Map<int, double> perKwh, String zone) {
  final keys = perKwh.keys.toList()..sort();
  final runs = <DayPrices>[];
  var start = -1;
  var vals = <double>[];
  void close() {
    if (vals.isEmpty) return;
    runs.add(DayPrices(
        zone: zone,
        day: '',
        startUtc: DateTime.fromMillisecondsSinceEpoch(start * 1000, isUtc: true),
        step: const Duration(minutes: 15),
        prices: vals));
    vals = <double>[];
  }

  for (final k in keys) {
    if (vals.isNotEmpty && k != start + vals.length * 900) close();
    if (vals.isEmpty) start = k;
    vals.add(perKwh[k]! * 1000);
  }
  close();
  return runs;
}

/// How far the kept own prices go (the end of the last quarter, null
/// without any), and in which currency (null before the first read).
typedef OwnPriceKept = ({DateTime? untilUtc, String? currency});

/// The end of the last quarter in [perKwh]; null without any.
DateTime? ownPriceUntil(Map<int, double> perKwh) {
  int? last;
  for (final k in perKwh.keys) {
    if (last == null || k > last) last = k;
  }
  return last == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch((last + 900) * 1000, isUtc: true);
}
