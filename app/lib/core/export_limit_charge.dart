// E14 with MG proposal 2 (schaduw group; internal notes
// energie-apps-lessen-2026-11.md E14, internal notes
// proposal 2, internal notes §6: "Alleen als zin ('laat
// je batterij pas rond 11 uur laden'); niet elke batterij-app kan dat,
// dus zo zeggen"). With a limit on what the inverter may feed in, a home
// battery that starts charging in the morning can be full before the
// midday peak; the sun above the limit is then lost. Charging later keeps
// room for it. The app steers nothing: it says the time, the user sets it
// in the battery's own app if that app can.
library;

import 'dart:math';

import 'battery.dart';

/// OWN CHOICE, no source: the sentence only when charging later keeps at
/// least this much sun (kWh) that would otherwise be lost above the
/// limit. Less is within the forecast's error.
const kLimitChargeMinKwh = 0.5;

/// OWN CHOICE, no source: of the start times that lose (nearly) the least,
/// the earliest one; "nearly" is this much (kWh), so the battery still
/// takes as much of the morning's sun as it can.
const kLimitChargeSlackKwh = 0.05;

/// The advice: start charging at [startUtc] (a half hour's start); that
/// keeps [keptKwh] that would be lost above the limit when the battery
/// charges from the first spare sun on.
typedef LimitChargeAdvice = ({DateTime startUtc, double keptKwh});

/// When the home battery of [day] should start charging so that as little
/// sun as possible is lost above [limitKw], the most the inverter may
/// feed in; null when charging at once loses (almost) nothing more
/// ([kLimitChargeMinKwh]), when the sun never comes above the limit, or
/// without the day's half hours ([BatteryDay.spare]).
///
/// The sum per half hour, on the estimate's own numbers: from the start
/// time on, the battery takes the spare sun up to its power and its room;
/// before it, the spare sun goes to the grid. What goes to the grid above
/// [limitKw] is lost. What the house took from the battery between two
/// half hours of spare sun (a cloud) is taken as in the estimate.
///
/// Review (Dec 2026): every half hour of spare sun is tried as a start,
/// also after the first one above the limit (a bigger peak later can be
/// worth losing a little first), and a later start only counts when the
/// battery still ends the sun as full as charging at once
/// ([kLimitChargeSlackKwh]): sun kept above the limit must not cost
/// stored kWh for the evening.
LimitChargeAdvice? limitChargeStart(BatteryDay day, double limitKw) {
  final spare = day.spare;
  if (spare.isEmpty || !(limitKw > 0) || !limitKw.isFinite) return null;
  final b = day.battery;
  final cap = b.usableKwh;
  if (!(cap > 0)) return null;
  final h = kBatterySlot.inMinutes / 60.0;
  final firstOver = spare.indexWhere((x) => x.kw > limitKw + 1e-9);
  if (firstOver < 0) return null;
  // A-18, B5: the charging loss as the estimate counts it ([batteryInEff];
  // 1 with the switch off).
  final inEff = b.inEff;
  double chargeKw(double kw, double soc) =>
      max(0.0, min(kw, min(b.powerKw, (cap - soc) / h / inEff)));
  // What the estimate's battery gave the house between two entries.
  final used = <double>[
    for (var i = 0; i < spare.length; i++)
      i + 1 < spare.length
          ? max(
              0.0,
              min(
                      cap,
                      spare[i].socKwh +
                          chargeKw(spare[i].kw, spare[i].socKwh) * h * inEff) -
                  spare[i + 1].socKwh)
          : 0.0,
  ];
  ({double lost, double soc}) run(int from) {
    var soc = spare.first.socKwh;
    var sum = 0.0;
    for (var i = 0; i < spare.length; i++) {
      final kw = spare[i].kw;
      final c = i >= from ? chargeKw(kw, soc) : 0.0;
      soc = min(cap, soc + c * h * inEff);
      sum += max(0.0, kw - c - limitKw) * h;
      soc = max(0.0, soc - used[i]);
    }
    return (lost: sum, soc: soc);
  }

  final all = [for (var k = 0; k < spare.length; k++) run(k)];
  final endSoc = all.first.soc;
  final each = [
    for (final r in all)
      r.soc >= endSoc - kLimitChargeSlackKwh ? r.lost : double.infinity,
  ];
  final now = each.first;
  final least = each.reduce(min);
  if (now - least < kLimitChargeMinKwh) return null;
  final k = each.indexWhere((v) => v <= least + kLimitChargeSlackKwh);
  if (k <= 0) return null;
  return (startUtc: spare[k].atUtc, keptKwh: now - each[k]);
}
