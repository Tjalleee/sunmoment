// "Leren van je omvormer": a whole day's real yield from the lifetime
// counter of a linked device, so the forecast can learn from it as it does
// from a yield the user typed (yield_log.dart). Off until the user turns
// it on ([Settings.learnFromDevice]); then:
//
// - A day is the counter after the sun of that day minus the counter after
//   the sun of the day before (core/panel_counter.dart). Never a sum of
//   power readings: Today is on screen for minutes, not for the day.
// - When in doubt there is no day. What is missing teaches nothing; a
//   wrong day would.
// - A yield the user typed for that day wins ([YieldLog.yieldOf]).
// - The first days only show whether the device measures all the panels
//   ([_prove]); until then nothing learns from them.
// - What was expected is the watchdog's frozen yardstick (the comment at
//   the top of yield_log.dart): a roof that slowly gives less keeps
//   showing up there, however well the forecast follows it.
//
// Nothing here asks the network: the live service hands over what its own
// rounds read (devices/live_service.dart).
library;

import 'dart:math';

import '../config.dart';
import '../core/panel_counter.dart';
import '../core/place_clock.dart';
import '../core/price_advice.dart' show PriceHour, rankHours;
import '../core/pv_model.dart';
import '../core/pv_system.dart';
import '../core/solar_position.dart';
import '../devices/device_config.dart';
import '../devices/live_service.dart';
import 'day_prices.dart';
import 'settings.dart';
import 'tibber_prices.dart' show tibberActive;
import 'yield_log.dart';

/// The devices whose reader finds a lifetime counter, and whether it
/// counts at the panels (a battery then changes nothing).
const kCounterProtocols = <DeviceProtocol, bool>{
  DeviceProtocol.froniusSolarApi: false,
  DeviceProtocol.openDtu: false,
  DeviceProtocol.sunspecTcp: false,
  DeviceProtocol.sungrowModbus: true,
  DeviceProtocol.sunStrongPvs: true,
  DeviceProtocol.fenecon: true,
  DeviceProtocol.echonetLite: true,
  DeviceProtocol.homeAssistant: true,
};

/// Whether the switch is of use to [s]: a linked device with a counter,
/// and a roof whose day says something about its panels. Not off grid or
/// with a low feed-in limit ([Settings.yieldThrottled]); not with a
/// balcony set beside a roof (nobody can tell which of the two a device
/// counts); not on hourly prices this phone does not have (whether the
/// panels were switched off at a negative price stays unknown).
bool deviceYieldOffered(Settings s) =>
    deviceYieldEnabled &&
    deviceLinkOn &&
    s.hasPanels &&
    s.totalKwp > 0 &&
    s.offGrid == null &&
    !s.hasPlugInParts &&
    !s.yieldThrottled &&
    (!_onHourlyPrice(s) || offersDynamicPrices(s) && !tibberActive(s)) &&
    s.devices.usable.any((d) =>
        deviceBrandAllowed(d) &&
        switch (kCounterProtocols[d.protocol]) {
          null => false,
          final atPanels => atPanels || s.battery == BatteryKind.none,
        });

/// Whether the live service hands counters over ([recordPanelRound]).
bool deviceYieldOn(Settings s) => s.learnFromDevice && deviceYieldOffered(s);

bool _onHourlyPrice(Settings s) => s.dynamicContract || s.exportHourlyHere;

/// How much the counter may still go up once the sun is that low, Wh per
/// kWp. More is not sun: a battery behind the same inverter.
const _kNightWhPerKwp = 50.0;

/// More than any day gives, kWh per kWp (a clear summer day: 6 to 9).
const _kMostPerKwp = 12.0;

/// A lifetime counter stands above this soon, kWh per kWp; a counter of
/// one day (or one in the wrong unit) never does.
const _kLifePerKwp = 24.0;

/// The days that decide whether the device measures all the panels.
const kProveDays = 5;
const _kProveOver = 10;

/// Between these the learned factor can still follow (0.7 to 1.3,
/// [learnedYieldFactor]). Further off, the device does not measure these
/// panels, or other panels were entered.
const _kProveLow = 0.7, _kProveHigh = 1.3;

/// Puts one round after sunset ([round], for [day]) in [log]. [held]: the
/// panels may have been held back that day. Pure: no clock, no storage.
void applyPanelRound(YieldLog log, Settings s, String day, PanelRound round,
    {required bool held}) {
  final kwp = s.totalKwp;
  if (kwp <= 0 || round.counters.isEmpty) return;
  final was = log.counters[day] ?? const {};
  final night = <String, List<double>>{};
  final same = was.keys.where((k) => !k.startsWith('_')).toSet();
  final now = {for (final c in round.counters) c.code};
  // Another set of devices in the same night: from here on again.
  final goesOn = same.length == now.length && same.containsAll(now);
  if (was.containsKey(_heldKey) || held) night[_heldKey] = const [0, 0, 0];
  if (goesOn && was.containsKey(_brokenKey)) night[_brokenKey] = const [0, 0, 0];
  for (final c in round.counters) {
    final old = goesOn ? was[c.code] : null;
    final wh = c.counter.wh, step = max(c.counter.stepWh, old?[2] ?? 0);
    final first = old?[0] ?? wh;
    if (old != null &&
        (wh < old[1] - step || wh - first > _kNightWhPerKwp * kwp + step)) {
      night[_brokenKey] = const [0, 0, 0];
    }
    night[c.code] = [first, wh, step];
  }
  log.counters[day] = night;
  _measure(log, s, day, round);
  final keep = dayBefore(dayBefore(day));
  log.counters.removeWhere((d, _) => d.compareTo(keep) < 0);
  _prove(log, s);
}

/// The panels were seen held back on [day]: it teaches nothing.
void applyHeldBack(YieldLog log, String day) {
  (log.counters[day] ??= {})[_heldKey] = const [0, 0, 0];
  log.measured.remove(day);
}

const _heldKey = '_held', _brokenKey = '_broken';

void _measure(YieldLog log, Settings s, String day, PanelRound round) {
  final kwp = s.totalKwp;
  final to = log.counters[day]!, from = log.counters[dayBefore(day)];
  log.measured.remove(day);
  if (from == null) return;
  Set<String> codes(Map<String, Object> m) =>
      {for (final k in m.keys) if (!k.startsWith('_')) k};
  // Nothing was read the evening before, only the day seen held back.
  if (codes(from).isEmpty) return;
  if (codes(from).length != codes(to).length ||
      !codes(from).containsAll(codes(to))) {
    _otherDevices(log, day);
    return;
  }
  if (from.containsKey(_brokenKey) || to.containsKey(_brokenKey)) return;
  final most = _kMostPerKwp * kwp * 1000;
  final expected = max(
      log.expected[day] ?? 0, minComparableDayKwh(s.toPvSystem().ratedAcKw));
  double direct = 0, total = 0;
  var hasDirect = false, hasTotal = false;
  for (final c in round.counters) {
    final a = from[c.code]!, b = to[c.code]!;
    final wh = b[1] - a[1], step = max(a[2], b[2]);
    // Back to a lower number, or more than a day can give: another
    // inverter, or a counter that started again.
    if (wh < -step || wh > most) {
      _otherDevices(log, day);
      return;
    }
    if (wh <= 0 || a[1] < _kLifePerKwp * kwp * 1000) return;
    // One step is at most a twentieth of the day.
    if (step * 20 > expected * 1000) return;
    if (c.total) {
      hasTotal = true;
      total = max(total, wh);
    } else {
      hasDirect = true;
      direct += wh;
    }
  }
  // A device that counts the whole system says it alone, unless a linked
  // inverter gave more than that whole.
  if (hasTotal && hasDirect && direct > total * 1.05) return;
  final wh = hasTotal ? total : direct;
  if (wh > most || to.containsKey(_heldKey)) return;
  log.measured[day] = double.parse((wh / 1000).toStringAsFixed(2));
}

/// Other devices (or another inverter) measure from [day] on: the days
/// before stay if they had proved themselves, the new ones start over.
void _otherDevices(YieldLog log, String day) {
  final since = log.measuredSince;
  if (!log.measuredProven) {
    log.measured
        .removeWhere((d, _) => since == null || d.compareTo(since) >= 0);
  }
  log
    ..measuredSince = day
    ..measuredFor = null;
}

/// Whether the measured days are all the panels': the middle of the last
/// ones (at least [kProveDays]) lies where a factor can follow. Once
/// proved it holds until the devices or the yardstick change, so a defect
/// that comes later is the watchdog's to report.
void _prove(YieldLog log, Settings s) {
  final fp = s.baselineFingerprint;
  if (log.baselineFor != fp || log.measuredFor == fp) return;
  final days = _comparable(log, s)..sort((a, b) => b.$1.compareTo(a.$1));
  if (days.length < kProveDays) return;
  final r = [for (final d in days.take(_kProveOver)) d.$2]..sort();
  final n = r.length;
  final middle = n.isOdd ? r[n ~/ 2] : (r[n ~/ 2 - 1] + r[n ~/ 2]) / 2;
  if (middle >= _kProveLow && middle <= _kProveHigh) log.measuredFor = fp;
}

List<(String, double)> _comparable(YieldLog log, Settings s) {
  final floor = minComparableDayKwh(s.toPvSystem().ratedAcKw);
  final since = log.measuredSince;
  return [
    for (final e in log.measured.entries)
      if ((since == null || e.key.compareTo(since) >= 0) &&
          !s.snowDays.contains(e.key))
        if (log.expected[e.key] case final x? when x >= floor)
          (e.key, e.value / x),
  ];
}

/// Where the learning stands, for the switch's own lines.
enum DeviceYieldState {
  /// No whole day measured yet.
  waiting,

  /// Days measured, not yet enough to know they are all the panels'.
  proving,

  /// Enough days, but far from what these panels should give.
  mismatch,

  /// The measured days count.
  learning,
}

/// [days]: how many measured days count (learning), or are there so far.
({DeviceYieldState state, int days}) deviceYieldStatus(
    YieldLog log, Settings s, DateTime today) {
  final from = YieldLog.dayKey(
      DateTime(today.year, today.month, today.day - kDeviceYieldWindow));
  if (log.measuredProven && log.baselineFor == s.baselineFingerprint) {
    final n = log.measured.keys
        .where((d) =>
            d.compareTo(from) >= 0 &&
            !log.actual.containsKey(d) &&
            !s.snowDays.contains(d))
        .length;
    return (state: DeviceYieldState.learning, days: n);
  }
  final n = _comparable(log, s).length;
  return (
    state: n >= kProveDays
        ? DeviceYieldState.mismatch
        : log.measured.isEmpty
            ? DeviceYieldState.waiting
            : DeviceYieldState.proving,
    days: n
  );
}

/// The days the learned factor looks back ([usableYieldDays]).
const kDeviceYieldWindow = 60;

/// One round of the live service, as it was read at [PanelRound.at]:
/// stores what it says about a day. True when the log changed.
Future<bool> recordPanelRound(Settings s, PanelRound r) async {
  if (!deviceYieldOn(s)) return false;
  final day = dayDoneAt(r.at, s.lat, s.lon);
  if (day == null) {
    if (!r.heldBack) return false;
    final today = isoDay(placeTime(r.at));
    await YieldLog.change((log) => applyHeldBack(log, today));
    return true;
  }
  if (!panelRoundCounts(s, r, day)) return false;
  final held = _limited(s, r, day) || await _priceHeld(s, day);
  await YieldLog.change((log) => applyPanelRound(log, s, day, r, held: held));
  return true;
}

/// Whether [r] may stand for [day]'s evening.
bool panelRoundCounts(Settings s, PanelRound r, String day) {
  if (!r.complete || r.counters.isEmpty || r.nightPower) return false;
  final battery = r.battery || s.battery != BatteryKind.none;
  for (final c in r.counters) {
    if (battery && !c.counter.atPanels) return false;
    // A gateway that last heard its inverters in the afternoon.
    final at = c.counter.at;
    if (at != null &&
        dayDoneAt(at, s.lat, s.lon, belowDeg: kSunLastHeardDeg) != day) {
      return false;
    }
  }
  return true;
}

/// A feed-in limit, or a limit set in the inverter, below what the roof
/// gives on a clear moment of [day].
bool _limited(Settings s, PanelRound r, String day) {
  final pv = s.yieldYardstick(1.0);
  for (final c in r.counters) {
    final w = c.counter.limitW;
    if (w != null && w < pv.ratedAcKw * 980) return true;
  }
  final limit = s.exportLimitW;
  if (limit == null) return false;
  final d = DateTime.parse(day);
  final start = placeDateUtc(d.year, d.month, d.day);
  final peak = clearSkyPeakKw(
      pv,
      [
        for (var h = 0; h < 25; h++)
          WeatherStep(
              startUtc: start.add(Duration(hours: h)),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 12,
              windMs: kDefaultWindMs),
      ],
      s.lat,
      s.lon);
  return limit < peak * 1000;
}

/// On an hourly price: whether an hour with sun cost nothing or less, or
/// this phone does not know that day's prices. An inverter may be told to
/// switch off then.
Future<bool> _priceHeld(Settings s, String day) async {
  if (!_onHourlyPrice(s)) return false;
  final p = await storedHourlyDayPrices(s, day);
  return p == null || sunAtNoPrice(rankHours(p), s.lat, s.lon);
}

/// Whether [hours] has an hour with the sun up at a price of 0 or less,
/// or only our own estimate, or not every hour with sun.
bool sunAtNoPrice(List<PriceHour> hours, double lat, double lon) {
  if (hours.length < 23) return true;
  for (final h in hours) {
    final mid = h.startUtc.add(h.endUtc.difference(h.startUtc) ~/ 2);
    if (solarPosition(mid, lat, lon).elevationDeg < 3) continue;
    if (h.est != null || h.mean <= 0) return true;
  }
  return false;
}
