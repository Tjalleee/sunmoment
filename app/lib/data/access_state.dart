import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import 'access.dart';
import 'json_store.dart';

/// Everything stored about the trial and the purchase, as one value
/// (review 6, §11.18). It was nine loose keys, each written on its own:
/// when the app stopped halfway, a state was left that nobody had tested.
/// Now it is one [JsonStore] value (`access_v2`), changed in one write,
/// and the rules are one pure function ([nextAccess]).
///
/// The fields keep the exact form of the old keys (a text, a yes/no, a
/// list; a missing key is a missing field), so the old keys can be kept
/// in step for one version ([AccessStore]).
class AccessState {
  /// Field name in `access_v2` → the old key, and what it holds.
  static const oldKeys = <String, String>{
    trialStartF: 'access_trial_start_utc',
    boughtF: 'access_purchased',
    cannotSellF: 'access_store_cannot_sell',
    sinceF: 'access_usable_since_v1',
    usableDaysF: 'access_usable_days_v1',
    paidF: 'access_paid_v1',
    pendingF: 'access_trial_pending_v1',
    fromFreeF: 'access_trial_from_free_v1',
    triedF: 'access_trial_tried_v1',
    startedNoticeF: 'access_trial_started_notice_v1',
    appleTrialStartF: 'access_apple_trial_v1',
  };

  static const trialStartF = 'trialStart';
  static const boughtF = 'bought';
  static const cannotSellF = 'cannotSell';
  static const sinceF = 'since';
  static const usableDaysF = 'usableDays';
  static const paidF = 'paid';
  static const pendingF = 'pending';
  static const fromFreeF = 'fromFree';
  static const triedF = 'tried';
  static const startedNoticeF = 'startedNotice';
  static const appleTrialStartF = 'appleTrialStart';

  /// Owner, 13 November 2026 (R5-A); no old key, only in `access_v2`:
  /// when (UTC) the store first answered clearly without the purchase,
  /// while it was bought here ([StoreListsNothing]).
  static const notListedF = 'notListed';

  /// Review 9 #7 (R9B); no old key, only in `access_v2`: the store said
  /// the purchase is waiting for the payment (cash, a slow bank). The card
  /// says so until the store says paid, cancelled or failed.
  static const buyPendingF = 'buyPending';

  /// No old key, only in `access_v2`: when (UTC) Google Play first said
  /// it cannot sell here ([StoreCannotSell]). When it can sell again, a
  /// trial that still ran then goes on with the days it had left.
  static const cannotSellSinceF = 'cannotSellSince';

  /// Every field, the ones with an old key first.
  static final fields = <String>[
    ...oldKeys.keys,
    notListedF,
    buyPendingF,
    cannotSellSinceF
  ];

  static const _bools = {
    boughtF,
    cannotSellF,
    pendingF,
    fromFreeF,
    triedF,
    buyPendingF
  };

  final Map<String, Object?> _v;

  const AccessState.empty() : _v = const {};

  AccessState._(this._v);

  /// From stored fields; a field of the wrong kind is left out.
  factory AccessState.fromJson(Object? j) {
    final out = <String, Object?>{};
    if (j is Map) {
      for (final f in fields) {
        final v = _clean(f, j[f]);
        if (v != null) out[f] = v;
      }
    }
    return AccessState._(out);
  }

  static Object? _clean(String field, Object? v) {
    if (field == usableDaysF) {
      return v is List ? [for (final e in v) if (e is String) e] : null;
    }
    if (_bools.contains(field)) return v is bool ? v : null;
    return v is String ? v : null;
  }

  Map<String, Object?> toJson() => {
        for (final f in fields)
          if (_v[f] != null) f: _v[f],
      };

  /// The field as stored (a text, a yes/no or a list of texts), or null.
  Object? operator [](String field) => _v[field];

  /// This state with [field] set, or removed when [value] is null.
  AccessState put(String field, Object? value) {
    final v = _clean(field, value);
    final out = {..._v};
    if (v == null) {
      out.remove(field);
    } else {
      out[field] = v;
    }
    return AccessState._(out);
  }

  String? get trialStart => _v[trialStartF] as String?;
  bool get bought => _v[boughtF] == true;
  bool get cannotSell => _v[cannotSellF] == true;
  String? get since => _v[sinceF] as String?;
  List<String> get usableDays =>
      (_v[usableDaysF] as List?)?.cast<String>() ?? const [];
  String? get paid => _v[paidF] as String?;
  bool get pending => _v[pendingF] == true;
  bool get fromFree => _v[fromFreeF] == true;
  bool get tried => _v[triedF] == true;
  String? get startedNotice => _v[startedNoticeF] as String?;
  String? get appleTrialStart => _v[appleTrialStartF] as String?;
  String? get notListed => _v[notListedF] as String?;
  bool get buyPending => _v[buyPendingF] == true;
  String? get cannotSellSince => _v[cannotSellSinceF] as String?;

  /// The same stored text.
  bool sameAs(AccessState o) => jsonEncode(toJson()) == jsonEncode(o.toJson());

  @override
  String toString() => jsonEncode(toJson());
}

/// What can happen to the trial and the purchase ([nextAccess]).
sealed class AccessEvent {
  const AccessEvent();
}

/// The app (or the morning task) starts with settings: the trial starts
/// once (Access.startTrialIfNeeded).
class AppStart extends AccessEvent {
  /// The day now ('yyyy-mm-dd', the real clock on the town's time).
  final String today;
  const AppStart(this.today);
}

/// The app could help on [day] ('yyyy-mm-dd'); the caller already left
/// out days away and tips that do not count (Access.markUsableDay).
class UsableDay extends AccessEvent {
  final String day;
  const UsableDay(this.day);
}

/// The store says: bought (a purchase or a restore), or listed but not
/// paid (false).
class Bought extends AccessEvent {
  final bool value;
  const Bought(this.value);

  /// A purchase given back by the store ("Aankoop terughalen").
  const Bought.restored() : value = true;
}

/// Review 9 #7 (R9B): the store says the purchase waits for the payment
/// (true), or no longer (false: paid, cancelled or failed).
class BuyPending extends AccessEvent {
  final bool value;
  const BuyPending(this.value);
}

/// The store answered clearly, and the full version is not among this
/// account's purchases (owner, 13 November 2026: after a refund the full
/// version closes again). Never sent for "no answer" (no network, an
/// error, not signed in).
class StoreListsNothing extends AccessEvent {
  const StoreListsNothing();
}

/// A purchase the store no longer lists is taken away only when a second
/// clear answer, at least this long after the first, still does not list
/// it: one odd answer (another account asked, Play's list not loaded yet)
/// never locks a buyer out.
const kNotListedWait = Duration(hours: 24);

/// Logica-ronde 5: no trial of this app started before this moment (the
/// trial was built in the autumn of 2026). A stored start before it was
/// made on a phone whose clock was far behind (one that lost its time
/// reads 1 January 2000 until the network sets it).
final kNoTrialBeforeUtc = DateTime.utc(2026, 1, 1);

/// GROUP-V (angle 211): a fresh forecast came in, and with it the weather
/// server's own moment [servedUtc] (Bright Sky's clock, or the model run
/// of a world pack). The sources refuse a forecast when the phone's clock
/// is days away from it (data/brightsky.dart, data/world_weather.dart), so
/// the phone's clock is about right. A trial whose start lies further
/// ahead of both was started while the phone's date was set ahead (by
/// mistake, or to stretch the trial: it then read "nog 21 dagen" until
/// that far date). It starts again, from now. Never before
/// [kNoTrialBeforeUtc] (then the clock is behind), on iOS (Apple's own
/// date) or once bought.
class ClockChecked extends AccessEvent {
  final DateTime servedUtc;
  const ClockChecked(this.servedUtc);
}

/// How far ahead of a checked clock a trial's start may lie
/// ([ClockChecked]): the day a station forecast allows (kPhoneClockOff)
/// plus the three days a world pack may be old (maxPackAge).
const kTrialStartAhead = Duration(days: 4);

/// Google Play says clearly whether it can sell to this phone.
class StoreCannotSell extends AccessEvent {
  final bool value;
  const StoreCannotSell(this.value);
}

/// iOS: the App Store's date of the free trial product.
class AppleTrialStarted extends AccessEvent {
  final DateTime startUtc;
  const AppleTrialStarted(this.startUtc);
}

/// What was paid, as the store gave it (already as stored text).
class PaidNoted extends AccessEvent {
  final String json;
  const PaidNoted(this.json);
}

/// "Begrepen" on the card "de proef is begonnen".
class StartedNoticeClosed extends AccessEvent {
  const StartedNoticeClosed();
}

/// The rules of the trial and the purchase as one pure step (review 6,
/// §11.18; the rules themselves: review 5, §2.1–§2.3, see [Access]).
///
/// [nowUtc]: the moment of the event. [nothingToLock]: the settings say
/// there is nothing worth locking (Access.nothingToLockFor). [apple]: the
/// trial is the App Store's (iOS). Only the town's clock
/// (core/place_clock.dart) is read besides the arguments.
AccessState nextAccess(AccessState s, AccessEvent e,
    {required DateTime nowUtc,
    required bool nothingToLock,
    bool apple = false}) {
  switch (e) {
    case Bought(:final value):
      return s
          .put(AccessState.boughtF, value)
          .put(AccessState.notListedF, null)
          .put(AccessState.buyPendingF, null);
    case BuyPending(:final value):
      return s.put(AccessState.buyPendingF, value ? true : null);
    case StoreListsNothing():
      // Logic cycle 2, round 2: Google Play lists a purchase that waits for
      // its payment (as pending). A clear answer without it: the payment
      // was cancelled or never made, and the buy button comes back (else
      // the card said "Je betaling wordt nog verwerkt" for ever). The App
      // Store does not list a waiting purchase: there only the restore
      // button clears it (PlayShop.restore).
      if (!apple) s = s.put(AccessState.buyPendingF, null);
      if (!s.bought) return s.put(AccessState.notListedF, null);
      final first = DateTime.tryParse(s.notListed ?? '')?.toUtc();
      // The first clear answer without the purchase: only noted. (Also
      // when the clock was set back past the note.)
      if (first == null || nowUtc.isBefore(first)) {
        return s.put(AccessState.notListedF, nowUtc.toUtc().toIso8601String());
      }
      if (nowUtc.difference(first) < kNotListedWait) return s;
      // The second one: refunded or revoked, the full version closes.
      return s
          .put(AccessState.boughtF, false)
          .put(AccessState.notListedF, null)
          .put(AccessState.paidF, null);
    case StoreCannotSell(:final value):
      // a25fix3 (access-3): the store can sell again after it could not.
      // A trial that still ran when it stopped selling goes on with the
      // days it had left then: else after two months of "free here" the
      // app locked at once, without a trial the user ever saw. A short
      // "cannot sell" (billingUnavailable has more causes) no longer
      // gives a new trial, nor a trial that had ended a new one; the
      // counted days stay. Not when bought, on iOS, with nothing to lock
      // or no trial yet.
      if (value) {
        s = s.put(AccessState.cannotSellF, true);
        if (s.cannotSellSince == null) {
          s = s.put(
              AccessState.cannotSellSinceF, nowUtc.toUtc().toIso8601String());
        }
        return s;
      }
      final from = DateTime.tryParse(s.cannotSellSince ?? '')?.toUtc();
      final began = DateTime.tryParse(s.trialStart ?? '')?.toUtc();
      final wasCannot = s.cannotSell;
      s = s
          .put(AccessState.cannotSellF, false)
          .put(AccessState.cannotSellSinceF, null);
      if (!wasCannot ||
          s.bought ||
          apple ||
          nothingToLock ||
          began == null) {
        return s;
      }
      if (from == null) {
        // Stored before the moment was kept: as before, from now.
        return s
            .put(AccessState.trialStartF, nowUtc.toUtc().toIso8601String())
            .put(AccessState.sinceF, isoDay(placeTime(nowUtc)))
            .put(AccessState.usableDaysF, null);
      }
      // Ended before the store stopped selling: stays ended.
      if (!began.add(const Duration(days: Access.trialDays)).isAfter(from)) {
        return s;
      }
      final shifted = nowUtc.toUtc().subtract(from.difference(began));
      if (!shifted.isAfter(began)) return s;
      return s.put(AccessState.trialStartF, shifted.toIso8601String());
    case ClockChecked(:final servedUtc):
      if (apple || s.bought || nowUtc.isBefore(kNoTrialBeforeUtc)) return s;
      final at = DateTime.tryParse(s.trialStart ?? '')?.toUtc();
      // Ahead of the phone's clock and of the server's: only then it was
      // the start that was wrong, not the clock of now.
      if (at == null ||
          !at.isAfter(nowUtc.add(kTrialStartAhead)) ||
          !at.isAfter(servedUtc.add(kTrialStartAhead))) {
        return s;
      }
      // The days counted with the clock ahead lie in the future too.
      return s
          .put(AccessState.trialStartF, nowUtc.toUtc().toIso8601String())
          .put(AccessState.sinceF, isoDay(placeTime(nowUtc)))
          .put(AccessState.usableDaysF, null);
    case PaidNoted(:final json):
      return s.put(AccessState.paidF, json);
    case StartedNoticeClosed():
      return s.put(AccessState.startedNoticeF, null);
    case AppleTrialStarted(:final startUtc):
      // The earliest date wins: a restore on a new phone gives the same
      // purchase, so reinstalling never starts the trial again.
      final old = s.appleTrialStart;
      final had = old == null ? null : DateTime.tryParse(old)?.toUtc();
      if (had != null && !startUtc.isBefore(had)) return s;
      return s.put(
          AccessState.appleTrialStartF, startUtc.toUtc().toIso8601String());
    case AppStart(:final today):
      if (apple) return s;
      if (nothingToLock) {
        // Free forever for now: a trial later waits for a usable day.
        if (s.trialStart == null) return s.put(AccessState.pendingF, true);
        return _forgetTryOut(s, nowUtc);
      }
      if (s.since == null && !s.pending) s = s.put(AccessState.sinceF, today);
      if (s.trialStart != null) {
        // Logica-ronde 5: a start before any trial of this app existed was
        // made with a clock far behind; now that the clock is right it
        // would be over at once. It starts again, once, from now.
        final at = DateTime.tryParse(s.trialStart!)?.toUtc();
        if (at != null &&
            at.isBefore(kNoTrialBeforeUtc) &&
            !nowUtc.isBefore(kNoTrialBeforeUtc) &&
            !s.bought) {
          return s
              .put(AccessState.trialStartF, nowUtc.toIso8601String())
              .put(AccessState.sinceF, today)
              .put(AccessState.usableDaysF, null);
        }
        return s;
      }
      // Left "free forever": the first usable day starts it.
      if (s.pending) return s;
      return s.put(AccessState.trialStartF, nowUtc.toIso8601String());
    case UsableDay(:final day):
      if (!_isDay(day)) return s;
      if (!apple &&
          s.pending &&
          s.trialStart == null &&
          !s.bought &&
          !s.cannotSell &&
          !nothingToLock) {
        // The trial waited for its first usable day: it starts now.
        // Another day than today (a tap on an old message): only today
        // counts.
        final today = isoDay(placeTime(nowUtc));
        return s
            .put(AccessState.trialStartF, nowUtc.toIso8601String())
            .put(AccessState.sinceF, today)
            .put(AccessState.usableDaysF, [if (day == today) day])
            .put(AccessState.fromFreeF, true)
            .put(AccessState.pendingF, null)
            .put(AccessState.startedNoticeF, today);
      }
      final a = Access.fromState(s, apple: apple, nothingToLock: nothingToLock);
      final start = a.trialStartUtc;
      if (a.purchased ||
          a.storeCannotSell ||
          a.usableSince == null ||
          a.usableDays.contains(day) ||
          start == null ||
          !a.inTrial(nowUtc)) {
        return s;
      }
      final first = isoDay(placeTime(start));
      return s.put(
          AccessState.usableDaysF,
          [
            for (final d in a.usableDays)
              if (d.compareTo(first) >= 0) d,
            day,
          ]..sort());
  }
}

/// Back to nothing to lock within [Access.tryOutDays] days of a trial
/// that started after "free forever", and not bought: that trial was a
/// try-out. It is forgotten (start, usable days, the card), once per
/// phone, and waits again for the first usable day.
AccessState _forgetTryOut(AccessState s, DateTime nowUtc) {
  if (!s.fromFree || s.tried || s.bought) return s;
  final at = DateTime.tryParse(s.trialStart ?? '')?.toUtc();
  if (at == null ||
      nowUtc.difference(at) >= const Duration(days: Access.tryOutDays)) {
    return s;
  }
  return s
      .put(AccessState.trialStartF, null)
      .put(AccessState.sinceF, null)
      .put(AccessState.usableDaysF, null)
      .put(AccessState.fromFreeF, null)
      .put(AccessState.startedNoticeF, null)
      .put(AccessState.triedF, true)
      .put(AccessState.pendingF, true);
}

bool _isDay(String d) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d);

class _Stored {
  AccessState state;

  /// The old keys as this store last left or saw them (by field name);
  /// null: the old keys were never taken over.
  AccessState? old;
  _Stored(this.state, this.old);
}

/// Where [AccessState] is kept: one value under `access_v2`.
///
/// **The old keys** (before version 1.1) stay for one version, so an
/// older build that is put back still finds the trial and the purchase:
/// * the first read takes them over as they are (the migration);
/// * after every change they are written again from the new state;
/// * a later change of an old key by someone else (that older build,
///   which bought or counted a day) is taken over too. The store knows
///   it from what it last left there. One thing is never taken over:
///   "not bought" over "bought". Only the store itself ([Bought], or
///   [StoreListsNothing] twice) takes a purchase away.
/// The new value is the truth and is written first, in one write; the old
/// keys follow. A stop in between is seen at the next read and repaired
/// at the next change.
class AccessStore {
  AccessStore._();

  static const key = 'access_v2';

  static final _store = JsonStore<_Stored>(
    key: key,
    version: 2,
    backupKey: 'access_v2_bad',
    errorTag: 'access',
    empty: () => _Stored(const AccessState.empty(), null),
    decode: (j, damaged) {
      if (j is! Map) throw const FormatException('access_v2');
      final old = j['old'];
      return _Stored(AccessState.fromJson(j['state']),
          old is Map ? AccessState.fromJson(old) : null);
    },
    encode: (v) => {'state': v.state.toJson(), 'old': v.old?.toJson()},
  );

  /// The old keys as they are now, by field name.
  static Future<AccessState> _readOld() async {
    final all = await SharedPreferencesAsync()
        .getAll(allowList: AccessState.oldKeys.values.toSet());
    return AccessState.fromJson({
      for (final e in AccessState.oldKeys.entries) e.key: all[e.value],
    });
  }

  /// The state that holds, given the stored value and the old keys.
  static AccessState reconcile(
      AccessState state, AccessState? left, AccessState actual) {
    var out = state;
    for (final f in AccessState.oldKeys.keys) {
      final a = actual[f];
      if (left != null && (_same(a, state[f]) || _same(a, left[f]))) continue;
      // Never "not bought" over "bought".
      if (f == AccessState.boughtF && state.bought) continue;
      out = out.put(f, a);
    }
    return out;
  }

  static bool _same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

  /// The state now. Writes nothing.
  static Future<AccessState> read() async {
    final v = await _store.load();
    return reconcile(v.state, v.old, await _readOld());
  }

  /// Changes the state in one write, under the lock, in every isolate;
  /// then brings the old keys in step. Returns the state before and
  /// after.
  static Future<({AccessState before, AccessState after})> update(
          AccessState Function(AccessState s) change) =>
      StoreLock.run('access_v2_old_keys', () async {
        late AccessState before, after, actual;
        await _store.update((v) async {
          actual = await _readOld();
          before = reconcile(v.state, v.old, actual);
          after = change(before);
          v.state = after;
          // What is in the old keys while they are not rewritten yet.
          v.old = actual;
        });
        final prefs = SharedPreferencesAsync();
        for (final e in AccessState.oldKeys.entries) {
          final want = after[e.key];
          if (_same(want, actual[e.key])) continue;
          if (want == null) {
            await prefs.remove(e.value);
          } else if (want is bool) {
            await prefs.setBool(e.value, want);
          } else if (want is List) {
            await prefs.setStringList(e.value, want.cast<String>());
          } else {
            await prefs.setString(e.value, want as String);
          }
        }
        await _store.update((v) {
          v.old = after;
        });
        return (before: before, after: after);
      });
}
