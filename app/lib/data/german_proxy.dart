import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart'
    show
        germanPriceProxyEnabled,
        germanPriceProxyAllContractsEnabled,
        germanPriceProxyNeighboursEnabled,
        energinetPricesEnabled,
        nlPricesEnabled;
import '../core/place_clock.dart' show isoDay;
import '../core/regelboek.dart' show FactKind, factInForce;
import '../core/tariff.dart' show ContractKind;
import '../feedback/error_log.dart';
import 'countries.dart';
import 'day_prices.dart';
import 'settings.dart';

// Product decision of 5 December 2026 ([kGermanPriceProxy] in config.dart):
// the German (DE-LU) day-ahead price as a signal for the Netherlands and
// Belgium. The app has no Dutch or Belgian prices; when Germany's price
// is below zero, the Dutch one usually is too (own backtest 2024–2026,
// internal notes, "Duitse prijs als signaal voor NL en BE"). Never
// shown as the Dutch or Belgian price: every text says "in Duitsland" or
// "volgens de Duitse prijs", with the source line.

/// The delivery day ('yyyy-mm-dd') whose German-price notice was closed.
const germanNegativeSeenKey = 'de_negatief_gezien_v1';

/// Whether the German price is a signal for [s]: the switch, the
/// Netherlands or Belgium, panels on the grid, and a dynamic contract
/// (any contract with [germanPriceProxyAllContractsEnabled]).
bool germanProxyApplies(Settings s) =>
    germanPriceProxyEnabled &&
    // The German file is Energinet's price: none while that is off
    // (24 December 2026, [kEnerginetPrices]).
    energinetPricesEnabled &&
    priceFilesUrl.isNotEmpty &&
    // With the Dutch prices themselves ([kNlPrices], off) the German
    // signal is not needed in the Netherlands.
    ((s.country == Country.nl && !nlPricesEnabled) ||
        s.country == Country.be ||
        germanProxyNeighbour(s) != null) &&
    s.hasPanels &&
    s.offGrid == null &&
    (s.contract?.kind == ContractKind.dynamic ||
        (germanPriceProxyAllContractsEnabled &&
            germanProxyNeighbour(s) == null));

/// Persona audit F1 (6 December 2026): in Germany the file is the own
/// zone's price. EEG § 51 (facts.json de-negative-price-no-payment): a
/// system since 25 February 2025 may get no feed-in payment in hours below
/// zero, so those are the hours to use or store the own power. For every
/// contract, with panels on the grid (not a plug-in set), unless the user
/// said the system is older ([Settings.deNewSystem] false: the hours
/// change no money then) or is paid per hour (the plan has the line
/// already, [Settings.exportHourlyHere]). Only while the fact is in force.
bool deNegativeApplies(Settings s, {DateTime? now}) {
  if (!germanPriceProxyEnabled ||
      !energinetPricesEnabled ||
      priceFilesUrl.isEmpty ||
      s.country != Country.de ||
      !s.hasPanels ||
      s.offGrid != null ||
      s.plugInSolar ||
      s.deNewSystem == false ||
      s.exportHourlyHere) {
    return false;
  }
  return factInForce('DE', FactKind.negativePriceNoPayment, now);
}

/// Whether Today asks for the German file at all: the signal for the
/// neighbours ([germanProxyApplies]) or Germany's own notice
/// ([deNegativeApplies]).
bool germanNoticeApplies(Settings s) =>
    germanProxyApplies(s) || deNegativeApplies(s);

/// Austria, Switzerland or Czechia (a place in Czechia is under
/// [Country.world]): the weaker signal ([germanPriceProxyNeighboursEnabled],
/// product decision of 5 December 2026). When Germany is below zero, these
/// countries were too in only about half the hours (own backtest,
/// internal notes, point 13): "kan ook", no cheapest hours, and only
/// for a dynamic contract. Null elsewhere.
String? germanProxyNeighbour(Settings s) {
  if (!germanPriceProxyNeighboursEnabled) return null;
  return switch (s.country) {
    Country.at => 'AT',
    Country.ch => 'CH',
    Country.world when s.placeCc == 'CZ' => 'CZ',
    _ => null,
  };
}

/// Whether the advice is the one for a dynamic contract.
bool germanProxyDynamic(Settings s) =>
    s.contract?.kind == ContractKind.dynamic;

/// One clock hour of a German price file: its mean (EUR per MWh, never
/// shown).
typedef GermanHour = ({DateTime fromUtc, DateTime toUtc, double mean});

/// The clock hours of [p], each the mean of its steps.
List<GermanHour> germanHours(DayPrices p) {
  final perHour = (const Duration(hours: 1)).inMinutes ~/ p.step.inMinutes;
  final out = <GermanHour>[];
  for (var i = 0; i + perHour <= p.prices.length; i += perHour) {
    final part = p.prices.sublist(i, i + perHour);
    out.add((
      fromUtc: p.startOf(i),
      toUtc: p.startOf(i + perHour),
      mean: part.reduce((a, b) => a + b) / part.length,
    ));
  }
  return out;
}

/// A stretch of hours.
typedef Stretch = ({DateTime fromUtc, DateTime toUtc});

/// Neighbouring hours of [hours] (in order) as stretches.
List<Stretch> _stretches(Iterable<GermanHour> hours) {
  final out = <Stretch>[];
  for (final h in hours) {
    if (out.isNotEmpty && out.last.toUtc == h.fromUtc) {
      out[out.length - 1] = (fromUtc: out.last.fromUtc, toUtc: h.toUtc);
    } else {
      out.add((fromUtc: h.fromUtc, toUtc: h.toUtc));
    }
  }
  return out;
}

/// The stretches of hours below zero in [p] that have not ended by
/// [nowUtc].
///
/// Group AO (round 7): [perStep] reads the file per step (a quarter
/// hour), as EEG § 51 counts the hours without payment ("the lost
/// quarter-hours", facts.json de-negative-price-no-payment) and as the
/// price card does (a25fix3, tariff-3): a quarter below zero inside an
/// hour whose mean is above zero is such a quarter too. For Germany
/// itself; the Dutch and Belgian signal keeps the hours of its backtest.
List<Stretch> germanNegative(DayPrices p, DateTime nowUtc,
        {bool perStep = false}) =>
    [
      for (final s in _stretches(
          (perStep ? _steps(p) : germanHours(p)).where((h) => h.mean < 0)))
        if (s.toUtc.isAfter(nowUtc)) s
    ];

/// Every step of [p] as its own stretch of time with its price.
List<GermanHour> _steps(DayPrices p) => [
      for (var i = 0; i < p.prices.length; i++)
        (fromUtc: p.startOf(i), toUtc: p.startOf(i + 1), mean: p.prices[i]),
    ];

/// The [n] cheapest hours of [p] (the backtest compared three), as
/// stretches in time order.
List<Stretch> germanCheapest(DayPrices p, {int n = 3}) {
  final hours = germanHours(p);
  final picked = ([...hours]..sort((a, b) => a.mean.compareTo(b.mean)))
      .take(n)
      .toSet();
  return _stretches(hours.where(picked.contains));
}

/// What the notice says: the day ([isToday]), the stretches below zero
/// and the cheapest hours of that German day.
class GermanNotice {
  final String day;
  final bool isToday;
  final List<Stretch> negative;
  final List<Stretch> cheapest;
  const GermanNotice(
      {required this.day,
      required this.isToday,
      required this.negative,
      required this.cheapest});
}

/// The notice for today's file (while a stretch below zero is still to
/// come) or else tomorrow's; null without hours below zero.
GermanNotice? germanNoticeFrom(
    DayPrices? today, DayPrices? tomorrow, DateTime nowUtc,
    {bool perStep = false}) {
  for (final (p, isToday) in [(today, true), (tomorrow, false)]) {
    if (p == null) continue;
    final neg = germanNegative(p, nowUtc, perStep: perStep);
    if (neg.isEmpty) continue;
    return GermanNotice(
        day: p.day,
        isToday: isToday,
        negative: neg,
        cheapest: germanCheapest(p));
  }
  return null;
}

/// Fetches the German files (tomorrow's from [kTomorrowPricesFromHour] on
/// [placeToday]'s clock) and gives the notice, unless closed for that day.
/// Never fails: null on any error.
Future<GermanNotice?> germanNoticeDue(Settings s, DateTime placeToday,
    DateTime nowUtc,
    {Future<DayPrices?> Function(PriceZone, String)? fetch}) async {
  if (!germanNoticeApplies(s)) return null;
  try {
    final get = fetch ?? (z, d) => fetchDayPrices(z, d);
    final tomorrow =
        DateTime(placeToday.year, placeToday.month, placeToday.day + 1);
    final files = await Future.wait([
      get(PriceZone.de, isoDay(placeToday)),
      if (placeToday.hour >= kTomorrowPricesFromHour)
        get(PriceZone.de, isoDay(tomorrow))
      else
        Future<DayPrices?>.value(null),
    ]);
    final n = germanNoticeFrom(files[0], files[1], nowUtc,
        perStep: s.country == Country.de);
    if (n == null) return null;
    final seen =
        await SharedPreferencesAsync().getString(germanNegativeSeenKey);
    return seen == n.day ? null : n;
  } catch (_) {
    return null;
  }
}

/// "Begrepen": not again for this delivery day.
Future<void> closeGermanNotice(String day) async {
  try {
    await SharedPreferencesAsync().setString(germanNegativeSeenKey, day);
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}
