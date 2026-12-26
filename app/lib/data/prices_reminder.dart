import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import 'settings.dart';
import '../feedback/error_log.dart';

// "Zijn je prijzen veranderd?" (review-4 #27): once a year the app asks
// whether the prices the user typed still hold: in January, and twelve
// months after they were entered or last confirmed. Dismissable; one
// notice at a time on Today (ui/top10_cards.dart, OneNoticeCard).

/// Where the prices last seen are kept: their fingerprint and the day
/// ('yyyy-mm-dd', town's clock) they were first seen or last confirmed.
const pricesSeenKey = 'prices_seen_v1';

/// The user's own prices as one text, or null without any: the own
/// tariff (price, export pay, feed-in costs) and the contract's prices.
/// A change of any of them counts as entering new prices.
String? pricesFingerprint(Settings s) {
  final own = s.ownTariff;
  final c = s.contract;
  final hasOwn = own != null && !own.isEmpty;
  final hasContract = c != null && (c.prices.isNotEmpty || c.price != null);
  if (!hasOwn && !hasContract) return null;
  return jsonEncode({
    if (hasOwn) 'own': own.toJson(),
    if (hasContract) 'prices': {
      for (final e in c.prices.entries) e.key.name: e.value,
    },
    if (hasContract && c.price != null) 'price': c.price,
  });
}

/// No question in the first two weeks after prices were entered (own
/// choice, no source: a new user is not asked again at once).
const pricesQuietDays = 14;

/// Whether the card is due on [today] for prices seen on [seen] (both
/// dates on the town's clock): twelve months after [seen], or in January
/// when they were last seen in an earlier year; never in the first
/// [pricesQuietDays] days.
bool pricesCardDue({required DateTime today, required DateTime seen}) {
  final t = DateTime(today.year, today.month, today.day);
  final d = DateTime(seen.year, seen.month, seen.day);
  // u2a11y (D90): calendar days, also across a summer-time switch.
  if (daysBetween(d, t) < pricesQuietDays) return false;
  if (!t.isBefore(DateTime(d.year + 1, d.month, d.day))) return true;
  return t.month == DateTime.january && d.year < t.year;
}

/// With a new price planned this soon, no question whether the prices
/// changed (own choice, no source).
const plannedPriceQuietDays = 60;

/// Whether the contract of [s] ended before [today] and the prices were
/// last looked at ([seen]) while it still ran: they are most likely the
/// old contract's.
bool pricesFromOldContract(Settings s,
    {required DateTime today, required DateTime seen}) {
  final e = s.contractEnd;
  if (e == null) return false;
  final end = DateTime(e.year, e.month, e.day);
  return DateTime(today.year, today.month, today.day).isAfter(end) &&
      !DateTime(seen.year, seen.month, seen.day).isAfter(end);
}

/// Whether the card is due now for [s]. New or changed prices are noted
/// from today (and are not due). Not with a new price planned within
/// [plannedPriceQuietDays], nor while the card about the contract's end
/// ([contractCard]) asks the same. Never fails: false on any error.
Future<bool> pricesCardDueNow(Settings s,
    {DateTime? today, Future<bool> Function()? contractCard}) async {
  if (s.offGrid != null) return false;
  final fp = pricesFingerprint(s);
  if (fp == null) return false;
  final now = today ?? placeNow();
  try {
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getString(pricesSeenKey);
    final j = raw == null ? null : jsonDecode(raw);
    final seen = j is Map && j['fp'] == fp && j['day'] is String
        ? DateTime.tryParse(j['day'] as String)
        : null;
    if (seen == null) {
      await _store(fp, now);
      return false;
    }
    if (!pricesCardDue(today: now, seen: seen) &&
        !pricesFromOldContract(s, today: now, seen: seen)) {
      return false;
    }
    final plan = s.priceChangeHere;
    if (plan != null &&
        !plan.done &&
        daysBetween(now, plan.from) <= plannedPriceQuietDays) {
      return false;
    }
    return !(await contractCard?.call() ?? false);
  } catch (_) {
    return false;
  }
}

/// "Klopt nog" or after looking at the prices: the prices as they are
/// now count as confirmed today.
Future<void> confirmPrices(Settings s, {DateTime? today}) async {
  final fp = pricesFingerprint(s);
  if (fp == null) return;
  try {
    await _store(fp, today ?? placeNow());
  } catch (e) {
    await logError('keep.prices', e, typeOnly: true);
  }
}

Future<void> _store(String fp, DateTime day) => SharedPreferencesAsync()
    .setString(pricesSeenKey, jsonEncode({'fp': fp, 'day': isoDay(day)}));
