// UURPRIJS THUIS (27 December 2026): the user's own electricity prices,
// today and tomorrow, from a box in their own home: evcc
// (readers/evcc.dart, /api/state) or an AMS reader
// (readers/ams_reader.dart, /importprice.json). Straight from that box to
// this phone, over the home network; nothing goes to us or anyone else.
//
//  * Off until the user turns it on ([Settings.homePriceFrom], "Je eigen
//    stroomprijs"); then it wins over the zone's prices.
//  * The price as the box gives it: what the user set up there (a bare
//    exchange price, or with tax and markup). We add nothing.
//  * The phone reaches the box only at home, on Wi-Fi, with the app open
//    (as all readers: lib/background reads no device). So the prices are
//    kept (`home_prices_v1`) until they end; the background work and the
//    buttons outside the app plan with the kept ones.
//  * Reads only, one at a time, at most once per [_gapFor].
library;

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show mapEquals, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import '../core/tariff.dart' show ContractKind;
import '../devices/device_config.dart';
import '../devices/device_reader.dart';
import '../devices/home_price_page.dart';
import '../feedback/error_log.dart';
import 'day_prices.dart'
    show DayPrices, kMaxPlausiblePrice, offersDynamicPrices, placeDaySlice;
import 'own_price.dart';
import 'settings.dart';

/// The kept prices (a cache; no secret in it).
const kHomePricesKey = 'home_prices_v1';

/// Asked again when the last answer is this old, also with every price of
/// today and tomorrow here: the user may have changed the tariff in evcc.
const kHomePricesFresh = Duration(hours: 1);

/// With today's or (from [kHomeTomorrowFromHour]) tomorrow's prices missing.
const kHomePricesGap = Duration(minutes: 10);

/// After a try without an answer: usually the phone is not at home.
const kHomePricesRetry = Duration(minutes: 2);

/// How long Today waits for the box while today's prices are on the phone
/// already: away from home there is no answer.
const kHomePricesWait = Duration(milliseconds: 800);

/// The exchange's prices of tomorrow are out from about 13:00.
const kHomeTomorrowFromHour = 13;

/// A stretch shorter than this many quarters (2 hours today, 12 hours for
/// another day) is no day to rank: its cheapest hour says too little.
const _leastToday = 8, _leastOther = 48;

/// What the last try brought.
enum HomePriceAnswer {
  /// Prices that differ over the day.
  ok,

  /// The box answers but has no prices.
  none,

  /// The box has one price for the whole day.
  flat,

  /// The box wants a password (an AMS reader with a login).
  login,

  /// No answer: not at home, or the box is off.
  unreachable,

  /// An answer the app cannot read.
  unreadable,
}

/// One read: the answer, and the prices with [HomePriceAnswer.ok] and
/// [HomePriceAnswer.flat].
typedef HomePriceRead = ({HomePriceAnswer answer, HomePricePage? page});

/// Tests: read [d] some other way.
@visibleForTesting
Future<HomePricePage?> Function(DeviceConfig d)? debugHomePriceRead;

/// Asks the box of [source] once, without keeping anything. Never throws.
Future<HomePriceRead> homePriceAsk(Settings s, OwnPriceSource source) async {
  final d = ownPriceDevice(s, source);
  if (d == null) return (answer: HomePriceAnswer.unreachable, page: null);
  try {
    final HomePricePage? page;
    if (debugHomePriceRead case final read?) {
      page = await read(d);
    } else {
      final r = readerFor(d);
      page = r is HomePriceSource
          ? await (r as HomePriceSource).readPrices()
          : null;
    }
    if (page == null) return (answer: HomePriceAnswer.none, page: null);
    // The same sanity limit as the price files (per MWh).
    final top = kMaxPlausiblePrice * (kOwnPriceScale[page.currency] ?? 1);
    if (page.perKwh.values.any((v) => v.abs() * 1000 > top)) {
      return (answer: HomePriceAnswer.unreadable, page: null);
    }
    return (
      answer: page.flat ? HomePriceAnswer.flat : HomePriceAnswer.ok,
      page: page
    );
  } on DeviceException catch (e) {
    return (
      answer: switch (e.fault) {
        DeviceFault.expired => HomePriceAnswer.login,
        DeviceFault.unknownAnswer => HomePriceAnswer.unreadable,
        _ => HomePriceAnswer.unreachable,
      },
      page: null
    );
  } catch (e) {
    // Only the type: never an address or an answer.
    await logError('home.prices', e, typeOnly: true);
    return (answer: HomePriceAnswer.unreadable, page: null);
  }
}

/// What is kept: whose prices, the currency, when last asked and what came.
class HomePriceKept {
  /// [OwnPriceSource.zone] of the box.
  final String? source;
  final String? currency;
  final DateTime? askedUtc;
  final HomePriceAnswer? answer;
  final Map<int, double> perKwh;
  const HomePriceKept(
      {this.source,
      this.currency,
      this.askedUtc,
      this.answer,
      this.perKwh = const {}});

  static Future<HomePriceKept> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(kHomePricesKey);
      if (raw == null) return const HomePriceKept();
      final j = jsonDecode(raw);
      if (j is! Map) return const HomePriceKept();
      return HomePriceKept(
          source: j['src'] is String ? j['src'] as String : null,
          currency: j['cur'] is String ? j['cur'] as String : null,
          askedUtc: DateTime.tryParse('${j['at']}')?.toUtc(),
          answer: HomePriceAnswer.values.asNameMap()['${j['answer']}'],
          perKwh: {
            if (j['p'] is List)
              for (final e in j['p'] as List)
                if (e is List && e.length == 2 && e[0] is int && e[1] is num)
                  e[0] as int: (e[1] as num).toDouble(),
          });
    } catch (_) {
      return const HomePriceKept();
    }
  }

  Future<void> save() async {
    // Only from yesterday on: older prices are of no use to the plan.
    final from = clock
            .now()
            .toUtc()
            .subtract(const Duration(days: 2))
            .millisecondsSinceEpoch ~/
        1000;
    final keep = perKwh.keys.where((t) => t >= from).toList()..sort();
    try {
      await SharedPreferencesAsync().setString(
          kHomePricesKey,
          jsonEncode({
            'src': ?source,
            'cur': ?currency,
            if (askedUtc != null) 'at': askedUtc!.toIso8601String(),
            'answer': ?answer?.name,
            'p': [
              for (final t in keep) [t, perKwh[t]],
            ],
          }));
    } catch (e) {
      await logError('home.prices.store', e, typeOnly: true);
    }
  }
}

/// Goes up when the kept prices change, so Today does not plan with the
/// ones it read before.
int homePricesStamp = 0;

/// Forgets the kept prices. Never throws.
Future<void> homePricesClear() async {
  homePricesStamp++;
  try {
    await SharedPreferencesAsync().remove(kHomePricesKey);
  } catch (_) {}
}

/// Keeps what [read] brought from [source]. A new list counts for the time
/// it spans; what was kept outside it stays (this morning's hours: evcc
/// tells only from now on). Another box or another currency starts anew.
Future<HomePriceKept> homePriceKeep(
    OwnPriceSource source, HomePriceRead read) async {
  final old = await HomePriceKept.load();
  final page = read.page;
  final same = old.source == source.zone &&
      (page == null || old.currency == page.currency);
  final per = <int, double>{if (same) ...old.perKwh};
  if (page != null) {
    final now = clock.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    if (page.perKwh.isEmpty) {
      // One price and no list of hours: what was ahead no longer holds.
      per.removeWhere((t, _) => t + 900 > now);
    } else {
      var lo = page.perKwh.keys.first, hi = lo;
      for (final t in page.perKwh.keys) {
        if (t < lo) lo = t;
        if (t > hi) hi = t;
      }
      per.removeWhere((t, _) => t >= lo && t <= hi);
      per.addAll(page.perKwh);
    }
  }
  final kept = HomePriceKept(
      source: source.zone,
      currency: page?.currency ?? (same ? old.currency : null),
      askedUtc: clock.now().toUtc(),
      answer: read.answer,
      perKwh: per);
  await kept.save();
  if (old.source != kept.source ||
      old.currency != kept.currency ||
      !mapEquals(old.perKwh, kept.perKwh)) {
    homePricesStamp++;
  }
  return kept;
}

/// Whether [perKwh] holds the town's day [y]-[m]-[d] from [fromSec] on.
bool _wholeFrom(Map<int, double> perKwh, int y, int m, int d, int fromSec) {
  final (from, to) = ownPriceDay(y, m, d);
  for (var t = from; t < to; t += 900) {
    if (t + 900 > fromSec && !perKwh.containsKey(t)) return false;
  }
  return true;
}

/// How long after the last try the box is asked again.
Duration _gapFor(HomePriceKept k) {
  if (k.answer == HomePriceAnswer.unreachable) return kHomePricesRetry;
  final now = placeNow();
  final sec = utcNow().millisecondsSinceEpoch ~/ 1000;
  final whole = _wholeFrom(k.perKwh, now.year, now.month, now.day, sec) &&
      (now.hour < kHomeTomorrowFromHour ||
          _wholeFrom(k.perKwh, now.year, now.month, now.day + 1, sec));
  return whole ? kHomePricesFresh : kHomePricesGap;
}

/// One read at a time in this process.
Future<void>? _asking;

/// Asks the chosen box again when it is time ([_gapFor]); [force]: now.
/// Only with the app open. Never throws.
Future<void> homePricesRefresh(Settings s, {bool force = false}) {
  final source = homePriceSourceOf(s);
  if (source == null) return Future.value();
  return _asking ??= () async {
    try {
      final k = await HomePriceKept.load();
      final at = k.askedUtc;
      final nowUtc = clock.now().toUtc();
      if (!force &&
          k.source == source.zone &&
          at != null &&
          !at.isAfter(nowUtc) &&
          nowUtc.difference(at) < _gapFor(k)) {
        return;
      }
      final read = await homePriceAsk(s, source);
      // Turned off or another box chosen meanwhile: nothing to keep.
      if (homePriceSourceOf(s) == source) await homePriceKeep(source, read);
    } catch (e) {
      await logError('home.prices.refresh', e, typeOnly: true);
    } finally {
      _asking = null;
    }
  }();
}

/// The kept prices of [day] ('yyyy-mm-dd', the town's day) for the plan, as
/// [DayPrices] per quarter hour, per MWh in the user's own currency (DKK
/// at the peg, [ownPriceUnit]). Asks nothing. Null: none, too few to rank,
/// or in another currency than the app's for this place. Never throws.
///
/// Prices with a hole: today the stretch that holds this moment (or the
/// first after it), another day the longest.
Future<DayPrices?> homeDayPrices(Settings s, String day) async {
  final source = homePriceSourceOf(s);
  if (source == null) return null;
  try {
    final k = await HomePriceKept.load();
    final unit = ownPriceUnit(k.currency);
    if (k.source != source.zone || k.currency != s.currency || unit == null) {
      return null;
    }
    final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
    if (dm == null) return null;
    final y = int.parse(dm[1]!), m = int.parse(dm[2]!), d = int.parse(dm[3]!);
    final (from, to) = ownPriceDay(y, m, d);
    final runs = ownPriceRuns({
      for (final e in ownPriceFillGaps(k.perKwh, y, m, d).entries)
        if (e.key >= from && e.key < to) e.key: unit(e.value),
    }, ownPriceZone(source, k.currency));
    if (runs.isEmpty) return null;
    final nowUtc = utcNow();
    final today = day == isoDay(placeNow());
    DayPrices? run;
    if (today) {
      for (final r in runs) {
        if (r.startOf(r.prices.length).isAfter(nowUtc)) {
          run = r;
          break;
        }
      }
    } else {
      run = runs.reduce((a, b) => b.prices.length > a.prices.length ? b : a);
    }
    if (run == null) return null;
    final p = placeDaySlice([run], day);
    return p == null || p.prices.length < (today ? _leastToday : _leastOther)
        ? null
        : p;
  } catch (e) {
    await logError('home.prices.day', e, typeOnly: true);
    return null;
  }
}

/// Turns the prices of [source] on for the plan: [read] is kept at once.
/// They are hourly prices, so the contract counts as hourly from now on.
Future<void> homePricesOn(
    Settings s, OwnPriceSource source, HomePriceRead read) async {
  await homePriceKeep(source, read);
  s.homePriceFrom = source.protocol!.code;
  if (s.offGrid == null && offersDynamicPrices(s)) s.dynamicContract = true;
}

/// Turns them off: the zone's prices again, or none. A home without other
/// hourly prices, or with another kind of contract, no longer plans by
/// the hour.
Future<void> homePricesOff(Settings s) async {
  s.homePriceFrom = null;
  final kind = s.contract?.kind;
  if (!offersDynamicPrices(s) ||
      kind != null && kind != ContractKind.dynamic) {
    s.dynamicContract = false;
  }
  await homePricesClear();
}

/// Tests: forget what is running.
@visibleForTesting
void debugHomePricesReset() {
  _asking = null;
  debugHomePriceRead = null;
}
