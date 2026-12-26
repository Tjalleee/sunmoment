import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import '../core/regelboek.dart';
import '../core/tariff.dart' show ContractKind;
import 'day_prices.dart' show offersDynamicPrices;
import 'countries.dart';
import 'regelboek_gen.dart' show legacyRules, schemeRules;
import 'settings.dart';
import 'world_savings.dart' show worldRegionNets;
import '../feedback/error_log.dart';

// R6-C (review 6, §7.1 and §7.2): two notices about the price that come
// once, in Today's one queue (ui/top10_cards.dart, OneNoticeCard):
// "Je hebt uurprijzen. De app kent ze voor jouw plek nog niet." for a home
// with panels and an hourly contract where the app has no hourly prices,
// and "Salderen is gestopt" from the day the country's net metering ends
// ([Country.nettingEnds]; the Netherlands, 1 January 2027), also for who
// never typed a price (the yearly "Zijn je prijzen veranderd?" only comes
// with typed prices, data/prices_reminder.dart).

/// Set once the hourly-prices notice was closed.
const hourlyNoPricesSeenKey = 'uur_geen_prijzen_gezien_v1';

/// The end date ('yyyy-mm-dd') whose "net metering has ended" notice was
/// closed.
const nettingEndedSeenKey = 'salderen_gestopt_gezien_v1';

/// Whether the hourly-prices notice belongs to [s]: panels, on the grid,
/// "Elk uur een andere prijs", and no hourly prices for the place.
/// (Without panels Today's plan says it itself, today/tariff_day.dart.)
bool hourlyNoPricesApplies(Settings s) =>
    s.hasPanels &&
    s.offGrid == null &&
    s.contract?.kind == ContractKind.dynamic &&
    !offersDynamicPrices(s);

/// Whether the hourly-prices notice is due: [hourlyNoPricesApplies] and
/// not closed before. Never fails: false on any error.
Future<bool> hourlyNoPricesDue(Settings s) async {
  if (!hourlyNoPricesApplies(s)) return false;
  try {
    return await SharedPreferencesAsync().getBool(hourlyNoPricesSeenKey) !=
        true;
  } catch (_) {
    return false;
  }
}

Future<void> closeHourlyNoPrices() async {
  try {
    await SharedPreferencesAsync().setBool(hourlyNoPricesSeenKey, true);
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}

/// A move to another country: "De app kent ze voor jouw plek nog niet" was
/// closed about the old place, so it may come once for the new one.
Future<void> reopenHourlyNoPrices() async {
  try {
    await SharedPreferencesAsync().remove(hourlyNoPricesSeenKey);
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
}

/// How long after the end of net metering the notice may still come (own
/// choice: January and February, for who opens the app late).
const nettingEndedDays = 59;

/// a25fix6 (e2e-2): the first day without net metering for [s] that has
/// come by [today], or null: the country's end ([Country.nettingEnds]);
/// else, after "Klopt" ([Settings.nettingSaid]), the day after the town's
/// "everyone nets" rule ended (Nevada, 1 October 2025); else,
/// with [Settings.legacyNetting], the day after its old scheme ended.
DateTime? nettingEndFor(Settings s, DateTime today) {
  final ends = s.country.nettingEnds;
  if (ends != null) return ends;
  final day = ruleDay(today);
  DateTime? lastEnd(Iterable<PlaceRule> rules) {
    DateTime? best;
    for (final r in rules) {
      final u = r.meta.validUntil;
      final d = u == null ? null : DateTime.tryParse(u);
      if (d == null || u!.compareTo(day) >= 0) continue;
      final e = DateTime(d.year, d.month, d.day + 1);
      if (best == null || e.isAfter(best)) best = e;
    }
    return best;
  }

  final adm = s.placeAdm;
  // Research of 29 November 2026: a whole country's rule too ("MX"). A
  // rule whose end closes the scheme for new households only (Georgia,
  // Serbia: [SchemeRule.endsForNewOnly]) is no end for this household:
  // it got in before.
  final nettingPlaces = {?adm, ?s.placeCc};
  if (s.nettingSaid == true &&
      s.country == Country.world &&
      nettingPlaces.isNotEmpty &&
      !worldRegionNets(adm, cc: s.placeCc, now: today, town: s.ruleTown)) {
    final e = lastEnd([
      for (final r in schemeRules)
        if (nettingPlaces.contains(r.where) &&
            r.holdsIn(s.ruleTown, adm: adm) &&
            r.kind == SchemeKind.everyoneNets &&
            !r.endsForNewOnly)
          r
    ]);
    if (e != null) return e;
  }
  if (s.legacyNetting &&
      legacySchemeFor(s.country, s.placeCc, s.region,
              adm: adm, now: today, town: s.ruleTown) ==
          null) {
    final places = s.country == Country.world
        ? {?adm, ?s.placeCc}
        : {?ruleWhere(s.country, s.region)};
    // Research of 29 November 2026: the end of a fixed feed-in (44 c) is
    // no end of netting: no notice for it.
    return lastEnd([
      for (final r in legacyRules)
        if (places.contains(r.where) &&
            r.holdsIn(s.ruleTown, adm: adm) &&
            r.form == LegacyForm.netting)
          r
    ]);
  }
  return null;
}

/// Whether "net metering has ended" belongs to [s] on [today] (the town's
/// date): panels, on the grid, an end of netting ([nettingEndFor]), and
/// that day or at most [nettingEndedDays] days after it. Never before the
/// date.
bool nettingEndedApplies(Settings s, DateTime today) {
  if (!s.hasPanels || s.offGrid != null) return false;
  final ends = nettingEndFor(s, today);
  if (ends == null) return false;
  final t = DateTime(today.year, today.month, today.day);
  final e = DateTime(ends.year, ends.month, ends.day);
  if (t.isBefore(e)) return false;
  return daysBetween(e, t) < nettingEndedDays;
}

/// Whether the notice is due now: [nettingEndedApplies] and not closed
/// for this end date. Never fails: false on any error.
Future<bool> nettingEndedDue(Settings s, {DateTime? today}) async {
  final now = today ?? placeNow();
  if (!nettingEndedApplies(s, now)) return false;
  try {
    return await SharedPreferencesAsync().getString(nettingEndedSeenKey) !=
        isoDay(nettingEndFor(s, now)!);
  } catch (_) {
    return false;
  }
}

/// Closes the notice for this end date. a25fix6 (e2e-2): after a
/// regional end the old "Klopt" no longer holds: [Settings.nettingSaid]
/// goes back to not asked (stored).
Future<void> closeNettingEnded(Settings s, {DateTime? today}) async {
  final ends = nettingEndFor(s, today ?? placeNow());
  if (ends == null) return;
  try {
    await SharedPreferencesAsync()
        .setString(nettingEndedSeenKey, isoDay(ends));
  } catch (e) {
    await logError('keep.seen', e, typeOnly: true);
  }
  if (s.country.nettingEnds == null && s.nettingSaid == true) {
    s.nettingSaid = null;
    try {
      await s.save();
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
  }
}
