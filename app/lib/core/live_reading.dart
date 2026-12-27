// KOPPEL-1 (internal notes §3.2): one reading of a meter
// or inverter in the home wifi, with one sign convention for every reader.
// Pure: no I/O, no Flutter.
library;

import 'panel_counter.dart';

/// How old a reading may be and still be "nu" (§1.5): never older.
const kLiveFreshFor = Duration(minutes: 2);

/// Larger than any home: a value beyond it is nonsense (§6) and dropped.
const kLiveMaxW = 100000.0;

/// One reading. Every reader turns its device's signs into these.
class LiveReading {
  /// When it was read (UTC).
  final DateTime at;

  /// The grid: + taken from the grid, − fed in. Null: no meter.
  final double? gridW;

  /// What the panels give now (W, ≥ 0). Null: not known.
  final double? pvW;

  /// The home battery: + discharging, − charging. Null: none.
  final double? batteryW;

  /// The home battery's charge (0–100 %). Null: none or not known.
  final double? batterySocPct;

  /// The brand that measured it ("HomeWizard", "Fronius"): a name, never
  /// translated.
  final String source;

  /// BACKLOG-DEVICES (B6, L21): the battery's size as the device itself
  /// says it (Wh; Huawei register 37758). Null: not said.
  final double? batteryWh;

  /// BACKLOG-DEVICES (B6, kBatteryPair): two or more batteries whose
  /// sizes are not both known: each one's charge, in order, and then
  /// [batterySocPct] is null (no made-up average).
  final List<double>? batterySocs;

  /// Afgewezen-B (review repo, 18 Dec 2026): the inverter itself says it
  /// has a fault (SunSpec models 101–103, St = 7 FAULT). Null: not said.
  /// The app never explains a fault code; it only says that there is one.
  final bool? inverterFault;

  /// Owner, 19 Dec 2026 ("alles waar evcc op kan aansluiten"): what the
  /// car chargers draw now (W, ≥ 0): evcc's loadpoints or a directly
  /// linked charger; [LiveService.merge] never counts one charger twice.
  /// Read only; null: no charger known.
  final double? evChargeW;

  /// KOPPEL-H2 (21 Dec 2026): what a heat pump draws now (W, ≥ 0): the
  /// compressor's electrical power plus its electric heater's (Bosch K 40
  /// RF Open Local API). Read only; null: no heat pump known. Today does
  /// not use it yet; the test says it.
  final double? heatPumpW;

  /// KOPPEL-H2: the hot-water cylinder's temperature (°C); null: not
  /// known. Outside −20 to 100 °C it is dropped.
  final double? dhwTempC;

  /// Verbeteringen E (E29): how many chargers charge now (each at least
  /// 100 W): evcc's loadpoints, cFos's wallboxes. Null: not said (one
  /// charger, when [evChargeW] is at least 100 W).
  final int? evChargers;

  /// Verbeteringen E (E28): every brand whose values are in this reading
  /// after [LiveService.merge] ("HomeWizard", "evcc"), in order, each
  /// once; null: [source] alone.
  final List<String>? sources;

  /// The panels' lifetime counter, when the device gave one with this
  /// answer. Never shown: only a whole day's yield is made of it
  /// (data/device_yield.dart), from the device's own answer. A merged or
  /// corrected reading has none.
  final PanelCounter? counter;

  /// The brands that measured this reading: [sources], else [source].
  List<String> get allSources => sources ?? [source];

  LiveReading({
    required this.at,
    required this.source,
    double? gridW,
    double? pvW,
    double? batteryW,
    double? batterySocPct,
    double? batteryWh,
    List<double>? batterySocs,
    this.inverterFault,
    double? evChargeW,
    double? heatPumpW,
    double? dhwTempC,
    int? evChargers,
    List<String>? sources,
    this.counter,
  })  : gridW = _w(gridW),
        evChargers = evChargers == null || evChargers < 0 ? null : evChargers,
        sources = sources == null || sources.length < 2
            ? null
            : List.unmodifiable(sources),
        heatPumpW = heatPumpW == null || heatPumpW < 0 ? null : _w(heatPumpW),
        dhwTempC = dhwTempC == null ||
                dhwTempC.isNaN ||
                dhwTempC < -20 ||
                dhwTempC > 100
            ? null
            : dhwTempC,
        evChargeW = evChargeW == null || evChargeW < 0 ? null : _w(evChargeW),
        // Verbeteringen E (E32): the panels never give less than 0. A few
        // watts below 0 (an inverter's own use at night) is 0; more is
        // no value (as evcc's reader does).
        pvW = pvW == null || pvW.isNaN || pvW < -100
            ? null
            : _w(pvW < 0 ? 0 : pvW),
        batteryW = _w(batteryW),
        batterySocPct = _pct(batterySocPct),
        batteryWh = batteryWh == null ||
                batteryWh.isNaN ||
                batteryWh <= 0 ||
                batteryWh > 1000000
            ? null
            : batteryWh,
        batterySocs = batterySocs == null ||
                batterySocs.length < 2 ||
                batterySocs.any((p) => _pct(p) == null)
            ? null
            : List.unmodifiable(batterySocs);

  static double? _pct(double? p) =>
      p == null || p.isNaN || p < 0 || p > 100 ? null : p;

  static double? _w(double? w) =>
      w == null || w.isNaN || w.abs() > kLiveMaxW ? null : w;

  /// Group T (round 4): the same reading, read at [atUtc] instead.
  LiveReading readAt(DateTime atUtc) => LiveReading(
        at: atUtc,
        source: source,
        gridW: gridW,
        pvW: pvW,
        batteryW: batteryW,
        batterySocPct: batterySocPct,
        batteryWh: batteryWh,
        batterySocs: batterySocs,
        inverterFault: inverterFault,
        evChargeW: evChargeW,
        heatPumpW: heatPumpW,
        dhwTempC: dhwTempC,
        evChargers: evChargers,
        sources: sources,
      );

  /// Nothing in it worth showing.
  bool get isEmpty =>
      gridW == null &&
      pvW == null &&
      batteryW == null &&
      batterySocPct == null &&
      batterySocs == null &&
      inverterFault != true &&
      (evChargeW ?? 0) < 100;

  /// Read at most [kLiveFreshFor] before [nowUtc] (and not from the future
  /// by more than a minute: a wrong clock is not "nu" either).
  bool freshAt(DateTime nowUtc) {
    final age = nowUtc.difference(at);
    return age <= kLiveFreshFor && age >= const Duration(minutes: -1);
  }
}

/// What the live line on Today says (§1.4): at most one sentence about
/// the power now and one about the battery.
enum LivePower { surplus, fromGrid, panels }

/// The sentence kinds for [r] at [nowUtc], with the kW for the power
/// sentence; null when [r] is missing, stale or says nothing.
({LivePower? power, double kw, double? socPct})? liveLine(
    LiveReading? r, DateTime nowUtc) {
  if (r == null || !r.freshAt(nowUtc) || r.isEmpty) return null;
  // Under 100 W either way is "about nothing": no sentence about it
  // ("0,0 kW over" says nothing).
  const quiet = 100.0;
  LivePower? power;
  var w = 0.0;
  final g = r.gridW;
  if (g != null && g <= -quiet) {
    power = LivePower.surplus;
    w = -g;
  } else if (g != null && g >= quiet) {
    power = LivePower.fromGrid;
    w = g;
  } else if (g == null && (r.pvW ?? 0) >= quiet) {
    power = LivePower.panels;
    w = r.pvW!;
  }
  final soc = r.batterySocPct;
  if (power == null &&
      soc == null &&
      r.batterySocs == null &&
      (r.evChargeW ?? 0) < quiet) {
    return null;
  }
  return (power: power, kw: w / 1000, socPct: soc);
}

/// KOPPEL-2 (koppelen §1.4, battery-aware): when the battery in [r] will
/// be full if it keeps charging as fast as now, rounded up to a quarter
/// of an hour; null when it is not charging (at least 100 W), already at
/// 95 % or more, its size is not known, or that is more than 6 hours off
/// (too far to say). [capacityKwh]: the whole battery's size; the
/// battery's percent is a percent of the whole battery, as in
/// Battery.usableAt, so what is left to fill is (100 - percent) of it.
/// Review r8: [sunEndUtc] (when the sun is gone, e.g. at sunset): also
/// null when the battery would only be full after it, since the charging
/// then stops ("vol om 20:30; zet je apparaten daarna aan" in November
/// would send the user past the sun).
DateTime? batteryFullAt(LiveReading r, double? capacityKwh,
    {DateTime? sunEndUtc}) {
  final soc = r.batterySocPct;
  final w = r.batteryW;
  if (soc == null || w == null || capacityKwh == null || capacityKwh <= 0) {
    return null;
  }
  if (soc >= 95 || w > -100) return null;
  final hours = (100 - soc) / 100 * capacityKwh / (-w / 1000);
  if (hours > 6) return null;
  final t = r.at.add(Duration(seconds: (hours * 3600).ceil()));
  const q = 15 * 60 * 1000;
  final ms = t.millisecondsSinceEpoch;
  final up = (ms + q - 1) ~/ q * q;
  final full = DateTime.fromMillisecondsSinceEpoch(up, isUtc: true);
  if (sunEndUtc != null && full.isAfter(sunEndUtc)) return null;
  return full;
}
