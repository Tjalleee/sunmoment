// EVCC (18 December 2026): a home battery read through evcc, the open
// source energy manager (MIT), read only.
// [P] evcc's own docs, Reference → State (docs.evcc.io/en/reference/state,
// read 18 Dec 2026): "`GET /api/state` returns the full state as a single
// JSON document, wrapped in a `result` object." and "There is no
// compatibility promise, fields may change between releases."
//   battery.power  "Current battery power in W. Positive means
//                  discharging, negative means charging."
//   battery.soc    "Charge level in %. Weighted by capacity across all
//                  batteries."
// [P] the source (github.com/evcc-io/evcc, master, 18 Dec 2026):
// server/http.go registers "state" {"GET", "/state", …} without
// ensureAuth (only the session PUT/DELETE use it); the current handler
// writes the state without the `result` wrapper; tag 0.200.0 still had
// the top-level keys `batteryPower` and `batterySoc`; the default port is
// 7070 (cmd/setup.go). So all three shapes are read. Never a PUT or POST.
// Owner, 19 Dec 2026 ("alles waar evcc op kan aansluiten, dus ook
// laadpalen"), the same page (read 19 Dec 2026):
//   pvPower               "Total solar power in W. Sum of all solar meters."
//   loadpoints[].chargePower  "Current charging power in W."
//   loadpoints[].charging "A vehicle is connected and charging."
// So the panels and the car chargers (any brand evcc drives) are read
// too. No vehicle, no plan; nothing is ever started from the app.
// Verbeteringen G (G19, 22 Dec 2026): the grid. The state page (read 22
// Dec 2026) has `grid` "Grid meter data." with `power` "Current power in
// W." but no sign. The source gives it (github.com/evcc-io/evcc, master,
// core/site.go, read 22 Dec 2026): `homePower := state.gridPower +
// max(0, state.pvPower) + state.battery.Power - totalChargePower` (home
// use = grid + panels + battery discharging − car), so + is taken from
// the grid and − fed in, as this app's; tag 0.200.0 has the same line
// (`site.gridPower + … + site.batteryPower`). It is published as
// `site.publish(keys.Grid, mm)` (keys.Grid = "grid"). Without a grid
// meter evcc publishes an estimate in its place, `state.gridPower =
// totalChargePower - state.pvPower` (no house use in it), so the value
// is read only when evcc says a meter is there: `site.publish(
// keys.GridConfigured, site.gridMeter != nil)` (keys.GridConfigured =
// "gridConfigured"). An evcc without that flag gives no grid value.
// UURPRIJS THUIS (27 Dec 2026): the prices, from the same document. [P] the
// state page (read 27 Dec 2026): `currency` "Configured currency for all
// monetary values", `forecast.grid` "Grid price forecast. Price per kWh in
// the configured currency per time slot", a slot "as [start, end, value]
// array. Start and end are unix seconds. … A trailing 1 marks an estimate",
// `tariffGrid` "Current grid energy price per kWh". [P] the source
// (core/site_tariffs.go, forecastRates; api/rates.go): up to 0.300.0 a slot
// was {"start", "end", "value"} with RFC 3339 times ("price" for "value" in
// the oldest), so both shapes are read. A slot can be a quarter, an hour or
// (tariff/fixed.go, one price or day and night prices) most of a day, for
// up to 7 days ahead. An estimate is no price: left out.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../home_price_page.dart';

/// evcc's default port.
const kEvccPort = 7070;

/// The largest /api/state read. With a price, a CO₂ and a sun forecast of
/// some days in it (each quarter a slot) the document outgrows the 64 KB
/// that is plenty for any meter.
const kEvccMaxBytes = 1024 * 1024;

class EvccReader implements DeviceReader, HomePriceSource {
  final String host;
  final int? port;
  final DateTime Function() now;
  EvccReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'evcc';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async =>
      parse(await _state(timeout), now().toUtc());

  @override
  Future<HomePricePage?> readPrices({Duration timeout = kReadTimeout}) async =>
      parsePrices(await _state(timeout), now().toUtc());

  Future<Map> _state(Duration timeout) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port ?? kEvccPort, '/api/state'),
        timeout: timeout,
        maxBytes: kEvccMaxBytes);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return json;
  }

  /// The grid prices in [json] (the body of /api/state, with or without
  /// `result`). Null: no price set up in evcc, or only estimates. With one
  /// price and no slots (`tariffGrid` alone) a [HomePricePage.flat] page.
  static HomePricePage? parsePrices(Map json, DateTime atUtc) {
    final root = json['result'] is Map ? json['result'] as Map : json;
    final cur = root['currency'];
    if (cur is! String || !RegExp(r'^[A-Z]{3}$').hasMatch(cur)) return null;
    final f = root['forecast'];
    final grid = f is Map ? f['grid'] : null;
    final slots = <PriceSlot>[];
    var estimates = false;
    if (grid is List) {
      for (final e in grid) {
        if (e is List && e.length > 3 && e[3] != 0 ||
            e is Map && e['estimate'] == true) {
          estimates = true;
          continue;
        }
        final s = _slot(e);
        if (s != null) slots.add(s);
      }
    }
    if (slots.isEmpty) {
      final one = numOrNull(root['tariffGrid']);
      return !estimates && one != null && one.isFinite
          ? HomePricePage(currency: cur, perKwh: const {}, flat: true)
          : null;
    }
    final per = quartersOf(slots, atUtc);
    return per.isEmpty
        ? null
        : HomePricePage(
            currency: cur,
            perKwh: per,
            flat: samePrice(slots.map((s) => s.value)));
  }

  /// One slot in either shape; null when it is neither.
  static PriceSlot? _slot(Object? e) {
    int? from, to;
    double? v;
    if (e is List && e.length >= 3) {
      from = numOrNull(e[0])?.round();
      to = numOrNull(e[1])?.round();
      v = numOrNull(e[2]);
    } else if (e is Map) {
      // A time without a zone would be read on the phone's clock: no slot.
      int? at(Object? t) {
        if (t is! String || !RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(t)) {
          return null;
        }
        final d = DateTime.tryParse(t);
        return d == null ? null : d.toUtc().millisecondsSinceEpoch ~/ 1000;
      }

      from = at(e['start']);
      to = at(e['end']);
      v = numOrNull(e['value']) ?? numOrNull(e['price']);
    }
    if (from == null || to == null || v == null || !v.isFinite || to <= from) {
      return null;
    }
    return (from: from, to: to, value: v);
  }

  /// [json]: the body of /api/state, with or without `result`.
  static LiveReading parse(Map json, DateTime atUtc) {
    final root = json['result'] is Map ? json['result'] as Map : json;
    final b = root['battery'];
    double? power, soc;
    if (b is Map) {
      power = numOrNull(b['power']);
      soc = numOrNull(b['soc']);
    } else {
      power = numOrNull(root['batteryPower']);
      soc = numOrNull(root['batterySoc']);
    }
    if (power != null && (!power.isFinite || power.abs() > kLiveMaxW)) {
      power = null;
    }
    if (soc != null && (!soc.isFinite || soc < 0 || soc > 100)) soc = null;
    // The panels: a sum of meters, so never below 0; a few watts below 0
    // at night (an inverter's own use) is 0, more is no value.
    var pv = numOrNull(root['pvPower']);
    if (pv != null && (!pv.isFinite || pv < -100 || pv > kLiveMaxW)) pv = null;
    if (pv != null && pv < 0) pv = 0;
    // The car chargers: the sum of the loadpoints' charge power.
    double? ev;
    // Verbeteringen E (E29): how many loadpoints charge (at least 100 W).
    var charging = 0;
    final lps = root['loadpoints'];
    if (lps is List) {
      for (final lp in lps) {
        if (lp is! Map) continue;
        final w = numOrNull(lp['chargePower']);
        if (w == null || !w.isFinite || w < 0 || w > kLiveMaxW) continue;
        final on = lp['charging'] == false ? 0.0 : w;
        ev = (ev ?? 0) + on;
        if (on >= 100) charging++;
      }
    }
    // G19: the grid meter evcc reads, only when it says it has one.
    double? grid;
    final g = root['grid'];
    if (root['gridConfigured'] == true && g is Map) {
      grid = numOrNull(g['power']);
      if (grid != null && (!grid.isFinite || grid.abs() > kLiveMaxW)) {
        grid = null;
      }
    }
    if (power == null &&
        soc == null &&
        pv == null &&
        ev == null &&
        grid == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'nothing');
    }
    // evcc's sign is the app's: + discharging (as Zendure's out − in).
    return LiveReading(
        at: atUtc,
        source: 'evcc',
        gridW: grid,
        batteryW: power,
        batterySocPct: soc,
        pvW: pv,
        evChargeW: ev,
        evChargers: ev == null ? null : charging);
  }
}
