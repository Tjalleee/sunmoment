// A-17 (cluster gamma, 29 Nov 2026; B1 in
// internal notes, E13 in
// internal notes; flag kBatteryGridAdvice):
// one advice sentence about charging the home battery from the grid in
// tonight's cheap hours. Advice only: the app steers nothing. Without a
// link it does not know the battery's real level ("geschat zonder
// koppeling"), so every amount is a range. Verbeteringen E (E20, owner):
// with a fresh level from a linked battery the start is measured
// (gridChargeAdvice's measuredStartKwh); the text then says so.
library;

import 'dart:math';

import 'battery.dart';

/// What the sentence says.
enum GridChargeKind {
  /// Tomorrow's sun fills the battery: no need to charge it from the grid
  /// tonight.
  notNeeded,

  /// Tomorrow's sun leaves room: charge about [GridChargeAdvice.loKwh] to
  /// [GridChargeAdvice.hiKwh] in the cheap hours.
  charge,
}

/// The advice for the night before [GridChargeAdvice.tomorrow]'s day.
typedef GridChargeAdvice = ({
  GridChargeKind kind,
  int loKwh,
  int hiKwh,
  DateTime fromUtc,
  DateTime toUtc,
});

/// OWN CHOICE, no source: the forecast's sun may be this share more or
/// less than said; the range covers both.
const kGridChargeSunSpread = 0.5;

/// OWN CHOICE, no source: below this many kWh (the range's top) charging
/// from the grid is not worth a sentence.
const kGridChargeMinKwh = 1;

/// The advice for the cheap night [cheapFromUtc]–[cheapToUtc] before
/// [tomorrow] (the home battery's estimate of the next day,
/// [planHomeBattery]); null when there is nothing worth saying.
///
/// * Tomorrow the sun fills the battery ([BatteryDay.fullAtUtc]): charging
///   from the grid tonight only takes room the sun would fill
///   ([GridChargeKind.notNeeded]). Review (Dec 2026): only when that holds
///   with the sun [kGridChargeSunSpread] less too, the battery is known
///   ([BatteryStart.assumedEmpty] says nothing), and no dear hours before
///   the sun ([morningNeedKwh], stored kWh) need more than the battery
///   holds at midnight; otherwise no sentence at all.
/// * Otherwise the room the sun leaves: the usable size minus what is in
///   it at midnight ([BatteryDay.startKwh]) and minus what tomorrow's sun
///   stores ([BatteryDay.chargedKwh], with the charging loss
///   [batteryInEff]). The range takes the sun [kGridChargeSunSpread] more
///   (low end) and less (high end), whole kWh, never above the room the
///   battery has at midnight. No sentence below [kGridChargeMinKwh].
///   Review (Dec 2026): none when the level at midnight is only assumed
///   ([BatteryStart.assumedEmpty]): "empty" is the safe side for the sun,
///   not for charging from the grid.
///
/// Tester gamma (30 Nov 2026): no [GridChargeKind.charge] unless
/// [worthIt] (the cheap price, with the battery's loss, under the dear
/// one: else charging from the grid costs money; without it not even
/// [GridChargeKind.notNeeded]), and never more than
/// [needKwh] (what the house takes from the battery in tomorrow's dear
/// hours without sun, stored kWh): above it the battery stays full and
/// only loses.
///
/// Verbeteringen E (E20, owner): [measuredStartKwh] the stored kWh at
/// midnight counted from a fresh level of a linked battery; it replaces
/// [BatteryDay.startKwh] (and its "assumed empty").
///
/// Review (Dec 2026): [blockDrawKwh] is what the house takes from the
/// battery in the cheap hours after midnight (stored kWh). The room is
/// counted at the end of the cheap hours, not at midnight: the level
/// there is [BatteryDay.startKwh] minus it, never below 0.
GridChargeAdvice? gridChargeAdvice(
  BatteryDay tomorrow, {
  required DateTime cheapFromUtc,
  required DateTime cheapToUtc,
  bool worthIt = true,
  double? needKwh,
  double? morningNeedKwh,
  double blockDrawKwh = 0,
  double? measuredStartKwh,
}) {
  if (!cheapToUtc.isAfter(cheapFromUtc)) return null;
  final b = tomorrow.battery;
  final cap = b.usableKwh;
  if (!(cap > 0)) return null;
  // Review (Dec 2026): when charging from the grid never pays (or the
  // prices are unknown) "no need tonight" is noise: say nothing.
  if (!worthIt) return null;
  // E20: a level measured by a linked battery (stored kWh at midnight)
  // is known, also where the estimate only assumed "empty".
  final measured = measuredStartKwh != null && measuredStartKwh.isFinite
      ? measuredStartKwh.clamp(0.0, cap)
      : null;
  if (measured == null && tomorrow.startFrom == BatteryStart.assumedEmpty) {
    return null;
  }
  final level =
      max(0.0, (measured ?? tomorrow.startKwh) - max(0.0, blockDrawKwh));
  // The estimate's "full tomorrow" counts from its own start; from a
  // measured start: whether the sun on offer fills the room.
  final fills = measured == null
      ? tomorrow.fullAtUtc != null
      : _sunOnOffer(tomorrow) * b.inEff >= cap - level;
  if (fills) {
    final room = cap - level;
    final sunLow = _sunOnOffer(tomorrow) *
        b.inEff *
        (1 - kGridChargeSunSpread);
    if (sunLow < room) return null;
    if ((morningNeedKwh ?? 0) > level) return null;
    return (
      kind: GridChargeKind.notNeeded,
      loKwh: 0,
      hiKwh: 0,
      fromUtc: cheapFromUtc,
      toUtc: cheapToUtc,
    );
  }
  final room = max(0.0,
      min(cap - level, needKwh ?? double.infinity));
  // E20: the estimate's stored sun stops at its own "full", counted from
  // its own start; from a measured start, the sun on offer (never above
  // what fits).
  final sun = measured == null
      ? max(0.0, tomorrow.chargedKwh) * b.inEff
      : min(_sunOnOffer(tomorrow) * b.inEff, cap - level);
  // What the battery can take in the cheap hours at its power.
  final hours = cheapToUtc.difference(cheapFromUtc).inMinutes / 60;
  final top = min(room, b.powerKw * hours * b.inEff);
  final hi = min(top, room - sun * (1 - kGridChargeSunSpread));
  final lo = max(0.0, min(hi, room - sun * (1 + kGridChargeSunSpread)));
  final hiK = hi.floor();
  var loK = lo.floor();
  if (hiK < kGridChargeMinKwh) return null;
  if (loK >= hiK) {
    // A range that collapses at the bottom would read "about 0 to 1 kWh":
    // too small to be worth a sentence.
    if (hiK - 1 < kGridChargeMinKwh) return null;
    loK = hiK - 1;
  }
  return (
    kind: GridChargeKind.charge,
    loKwh: loK,
    hiKwh: hiK,
    fromUtc: cheapFromUtc,
    toUtc: cheapToUtc,
  );
}

/// Review (Dec 2026): what tomorrow's sun could put into the battery,
/// before the charging loss, kWh: every half hour with sun to spare
/// ([BatteryDay.spare]) at most at the battery's power, also after it is
/// full. [BatteryDay.chargedKwh] alone stops at "full", so on a day the
/// sun fills the battery it can never be twice the room, and "not needed"
/// would never show. Never below [BatteryDay.chargedKwh].
double _sunOnOffer(BatteryDay d) {
  final spare = d.spare;
  if (spare.isEmpty) return max(0.0, d.chargedKwh);
  // The length of one slot: the shortest gap between two slots (the
  // steps are evenly spaced), else half an hour.
  var slot = 0.5;
  var gap = double.infinity;
  for (var i = 1; i < spare.length; i++) {
    final h = spare[i].atUtc.difference(spare[i - 1].atUtc).inMinutes / 60;
    if (h > 0 && h < gap) gap = h;
  }
  if (gap.isFinite) slot = gap;
  var sum = 0.0;
  for (final x in spare) {
    sum += min(max(0.0, x.kw), d.battery.powerKw) * slot;
  }
  return max(sum, max(0.0, d.chargedKwh));
}
