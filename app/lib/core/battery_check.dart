// Afgewezen-A (review repo, herbeoordeling 18 Dec 2026; all points carried
// out): "Wat zou een thuisbatterij doen?" for a home with panels and no
// battery. It runs the app's own home-battery estimate ([planHomeBattery], the
// same sum Today uses for a real battery) on the coming days with a battery of
// a chosen size, and says what it would give the house after the sun, in kWh,
// as a range over those days.
//
// Bounds (the product line, kept): kWh only, never money, never a
// payback time, never advice to buy. The assumptions are the app's own
// and are said: [kBatteryCheckUsablePct] usable, the round trip of
// [kBatteryRoundTrip], the house as in "Meer details". Pure: no I/O.
library;

import 'battery.dart';

/// The sizes offered, kWh: a small, a common and a large home battery.
const kBatteryCheckSizes = [5.0, 10.0, 15.0];

/// The usable share the check assumes, percent: the app's default for a
/// home battery (Settings.defaultHomeBatteryUsablePct).
const kBatteryCheckUsablePct = 90;

/// The battery power the check assumes, kW: the app's default for a home
/// battery (Settings.defaultHomeBatteryKw), labelled as assumed.
const kBatteryCheckKw = 2.5;

/// What a battery of [kwh] would give the house per day, kWh, the lowest
/// and the highest over [days], and how many days counted. Null when no
/// day could be counted.
({double low, double high, int days})? batteryCheck(
  double kwh,
  List<BatteryDayInput> days, {
  BatteryHouse house = BatteryHouse.none,
}) {
  if (days.isEmpty || !(kwh > 0)) return null;
  final b = Battery(
      capacityKwh: kwh,
      usablePct: kBatteryCheckUsablePct,
      powerKw: kBatteryCheckKw,
      powerAssumed: true);
  // No appliances: no runs "uit je batterij", only the house.
  // Group AF (round 6): the first day no longer starts empty at
  // midnight. Its night and morning (00:00 to the sun) then took nothing
  // from the battery, so the first day counted only its own evening up
  // to midnight: over a made-up year in Utrecht 1,4 kWh a day against
  // 2,3–2,8 kWh for the same day carried from the day before, and the
  // same 1,4 kWh for 5, 10 and 15 kWh. As the range's low end that hid
  // the difference between the sizes. Now the first day starts from what
  // that same day leaves at midnight (its own forecast as "yesterday";
  // no other weather is assumed).
  final est = planHomeBattery(b, days, house: house, yesterday: days.first);
  // What it gave the house over the whole day, night and morning
  // included: the only inflow is the sun's charge (battery.dart), so
  // what went out is start + stored − end, after the loss on the way out.
  final per = <double>[
    for (final d in est)
      if (d != null)
        ((d.startKwh + d.chargedKwh * b.inEff - d.endKwh) * b.outEff)
            .clamp(0.0, double.infinity),
  ];
  if (per.isEmpty) return null;
  var low = per.first, high = per.first;
  for (final v in per) {
    if (v < low) low = v;
    if (v > high) high = v;
  }
  return (low: low, high: high, days: per.length);
}
