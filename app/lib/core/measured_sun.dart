// MASTERPLAN batch 8 (P3): the own sun a linked meter MEASURED in the
// suggested window, next to the app's estimate. Pure: no I/O, no Flutter.
// Behind measuredSavingsEnabled (config.dart): devices are only read while
// Today is on screen, so this counts minutes, not whole days.
library;

import 'live_reading.dart';

/// Two readings further apart than this are not joined: what happened in
/// between was not measured, so it is not counted.
const kMeasureMaxGap = Duration(minutes: 2);

/// What the house took of its own sun at [r] (W, ≥ 0): the panels minus
/// what of them went to the grid and into the home battery. Signs as in
/// [LiveReading]: grid + taken, − fed in; battery + discharging,
/// − charging. Charging the grid pays for is not sun, and what a
/// discharging battery feeds in is not lost sun. Null where the panels
/// or the grid were not measured: then nothing is known. Group V: also
/// where there is a battery (its charge is known) but not what it takes
/// or gives: the sun that charges it would count as used at home.
double? ownSunW(LiveReading r) {
  final pv = r.pvW, grid = r.gridW;
  if (pv == null || grid == null) return null;
  if (r.batteryW == null &&
      (r.batterySocPct != null || r.batterySocs != null)) {
    return null;
  }
  final battery = r.batteryW ?? 0;
  final import = grid > 0 ? grid : 0.0;
  final discharge = battery > 0 ? battery : 0.0;
  final exportW = grid < 0 ? -grid : 0.0;
  final export = exportW > discharge ? exportW - discharge : 0.0;
  final chargeW = battery < 0 ? -battery : 0.0;
  final charge = chargeW > import ? chargeW - import : 0.0;
  final w = pv - export - charge;
  return w > 0 ? w : 0;
}

/// The own sun used at home between readings [a] and [b] (Wh), counted
/// with the mean of [a]'s and [b]'s value (trapezium rule; [a]'s alone
/// when [b] lacks a measurement) over the part of [a.at, b.at) inside the window
/// [startUtc, endUtc). Zero when the readings are too far apart
/// ([kMeasureMaxGap]), out of order, or [a] lacks a measurement.
double ownSunWh(
    LiveReading a, LiveReading b, DateTime startUtc, DateTime endUtc) {
  if (!b.at.isAfter(a.at) || b.at.difference(a.at) > kMeasureMaxGap) {
    return 0;
  }
  final wa = ownSunW(a);
  if (wa == null) return 0;
  final wb = ownSunW(b);
  final w = wb == null ? wa : (wa + wb) / 2;
  final from = a.at.isAfter(startUtc) ? a.at : startUtc;
  final to = b.at.isBefore(endUtc) ? b.at : endUtc;
  if (!to.isAfter(from)) return 0;
  return w * to.difference(from).inMilliseconds / 3600000;
}
