import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/day_plan.dart';
import '../core/place_clock.dart';
import '../core/price_advice.dart'
    show PriceHour, PriceRank, kOvernightUntilHour;
import '../core/tariff.dart';
import 'access_state.dart';
import 'settings.dart';
import '../feedback/error_log.dart';

/// Free trial and the one-time purchase.
///
/// The trial runs [trialDays] calendar days from the first time the app
/// was set up, grey weather or not, as on iOS (owner, 28 November 2026,
/// internal notes: one story on both phones; before, Android ran on
/// to at most 60 days while there were fewer than 14 days on which the
/// app could help). A grey start is covered by "Gebruik SunMoment
/// gratis" ([freeOnRequest]) after the trial.
/// It is counted on the phone (Google Play has no trial for one-time
/// purchases); reinstalling starts it again, which is fine at this price.
/// After the trial today's sunny-hours overview stays free (without
/// panels: the cheap hours, internal notes); the timer advice,
/// notifications, tomorrow, the week, the widget and car/boiler need the
/// purchase.
///
/// On iOS ([appleTrial]) the trial is a free purchase in the App Store
/// ([trialProductId], "21-day Trial", App Review Guidelines 3.1.1): it
/// runs exactly [trialDays] days from the date Apple gives that purchase,
/// and it only starts when the user
/// taps to start it (internal notes, 2b). Before that, only today is open.
///
/// A home with nothing to lock ([nothingToLockFor]: no panels, not
/// off-grid, one price all day) has no trial and no paywall: everything
/// stays open, with no trial counter (review-4 #2, owner 8 November
/// 2026).
///
/// Usable days no longer make the trial longer (28 November 2026). They
/// still start a trial that waits after "free forever" (below), and the
/// purchase card names how many days of the trial had a plan
/// ([usableDays]).
///
/// Which days count as usable (review 5, §2.1 and §2.2): a day with a
/// sunny slot or with cheap hours ([canHelpOn]), and a counted run. A
/// counted tip only in a home without panels (and not off-grid): there
/// the tips are the help; with panels a grey day with a tip must not use
/// start a waiting trial before the first sunny day. A day of the away period
/// ([Settings.awayOn]) never counts. [markUsableDay] checks both, so
/// every caller (Today, the morning pipeline, the logs) follows one rule.
///
/// Leaving "free forever" (review 5, §2.3): a home that was free
/// ([startTrialIfNeeded] saw nothing to lock) and then gets panels, cheap
/// hours or hourly prices does not start its trial at the next app
/// start, but on the first day the app could really help
/// ([markUsableDay]); Today then shows one calm card once
/// ([trialStartedNoticeDue]). Until that day everything stays open.
/// Trying it out does not burn the trial: when such a home goes back to
/// nothing to lock within [tryOutDays] days of that start, the trial is
/// forgotten and waits again for the next usable day. That happens once
/// per phone; after it, or later than [tryOutDays] days, a trial that
/// has started is kept as it is (never moved): switching settings must
/// not give a new trial.
///
/// Review 6, §11.18: all of it is stored as one value ([AccessState] in
/// `access_v2`, [AccessStore]) and the rules are one pure function
/// ([nextAccess]).
class Access {
  /// Review 6, §11.1: the closed test lasts 14 days, the trial at least
  /// 21, so no tester would see the trial end. A build made with
  /// `--dart-define=TEST_TRIAL_DAYS=3` (1 to 20) has a trial of that many
  /// calendar days. Not set (every
  /// production build: tool/release.sh refuses the variable unless it is
  /// asked for by name, internal notes stap 13b): 21 days as always.
  /// There is no switch inside the app: nothing a user could turn on.
  static const _testTrialDays = int.fromEnvironment('TEST_TRIAL_DAYS');

  /// A test build with a short trial ([_testTrialDays]).
  static const testTrial = _testTrialDays >= 1 && _testTrialDays < 21;

  static const trialDays = testTrial ? _testTrialDays : 21;

  /// Review 5, §2.3: within this many days of a trial that started after
  /// "free forever", going back to nothing to lock forgets that trial
  /// (once): trying cheap hours for an evening does not burn it.
  static const tryOutDays = 3;

  /// The one-time product in Google Play (Play Console → Products →
  /// In-app products). Must match exactly.
  static const productId = 'sunmoment_volledig';

  /// iOS only: the free Non-Consumable that starts the trial (App Store
  /// Connect, name "21-day Trial", price 0). Must match exactly.
  static const trialProductId = 'sunmoment_proef';

  /// The old key (before `access_v2`) of the day the trial started after
  /// "free forever", until Today's card was closed.
  static const trialStartedNoticeKey = 'access_trial_started_notice_v1';

  final DateTime? trialStartUtc;
  final bool purchased;

  /// free1 (owner, 23 November 2026): "Gebruik SunMoment gratis" was
  /// chosen on this phone ([chooseFreeOnRequest]). Counts as the full
  /// version for everything ([full]), like a purchase on this phone; it
  /// is not a purchase, so [purchased] stays as the store says.
  final bool freeOnRequest;

  /// free1: where [freeOnRequest] is kept, on this phone only. Its own
  /// key, outside `access_v2`, so that:
  /// - it is never sent (no server, no move file: data/phone_move.dart
  ///   takes listed keys only; not in the household's shared settings);
  /// - "Alles wissen en opnieuw beginnen" wipes it (data/start_over.dart
  ///   keeps only `access_…`): after a fresh start the phone asks again,
  ///   one tap. The purchase and the trial stay, as before.
  static const freeOnRequestKey = 'free_on_request_v1';

  /// Google Play said clearly that it cannot sell to this phone ("billing
  /// unavailable": per Google an unsupported country, among other causes).
  /// Then there is no way to buy, so everything stays open: never lock
  /// someone out who cannot pay. Checked again at every start, so it
  /// closes again once buying works. A safety net only: Play often gives no
  /// such clear answer (no connection, or an empty product list), and then
  /// nothing changes (internal notes, "Landen waar kopen niet kan").
  final bool storeCannotSell;

  /// The day ('yyyy-mm-dd', town's clock) from which [usableDays] are
  /// kept (installs from before 2 November 2026 have none before it).
  /// Until 28 November 2026 it made the trial longer on grey days; now it
  /// is only read for the purchase card.
  final String? usableSince;

  /// The days ('yyyy-mm-dd') on which the app could help ([markUsableDay]).
  final Set<String> usableDays;

  /// The App Store's trial (iOS): a fixed [trialDays] from the start of
  /// the free trial product; no trial before that start.
  final bool appleTrial;

  const Access(
      {required this.trialStartUtc,
      required this.purchased,
      this.storeCannotSell = false,
      this.usableSince,
      this.usableDays = const {},
      this.appleTrial = false,
      this.nothingToLock = false,
      this.freeOnRequest = false});

  /// The full version on this phone: bought, or free on request (free1).
  bool get full => purchased || freeOnRequest;

  /// The settings say there is nothing worth locking ([nothingToLockFor]):
  /// everything open, no trial, no paywall.
  final bool nothingToLock;

  /// Whether a home has nothing worth locking: no panels, not off-grid,
  /// and one price all day (no cheap hours, no hourly prices). The app
  /// then only says that the time does not matter, with tips; asking money
  /// for that would not be fair.
  static bool nothingToLockFor(Settings s) =>
      !s.hasPanels &&
      s.offGrid == null &&
      !s.dynamicContract &&
      // lux-9: cheaper fixed hours chosen but not filled in yet is no
      // "one price all day" (the same rule as Settings.priceVariesInDay).
      !s.timeOfUseChosen &&
      s.tariffSchedule == null;

  /// iOS, before the free trial product was bought: only today is open,
  /// and the purchase card offers the trial. Never with nothing to lock.
  bool get trialNotStarted =>
      appleTrial && trialStartUtc == null && !full && !nothingToLock;

  /// Everything free because there is nothing to lock ([nothingToLock]),
  /// and not bought.
  bool get freeNothingToLock => nothingToLock && !purchased;

  /// Free because buying is not possible here ([storeCannotSell]).
  bool get freeHere => storeCannotSell && !purchased;

  /// When the trial ends: [trialDays] calendar days after the start, on
  /// Android and on iOS alike. Null without a start.
  ///
  /// Owner, 28 November 2026 (internal notes, "proef gelijk op Android
  /// en iPhone"): before, Android ran on past the 21 days while there
  /// were fewer than 14 days on which the app could help, up to 60 days.
  /// That extension is gone; a stored trial from then (only alpha
  /// testers had one) simply ends 21 days after its start.
  DateTime? get trialEndUtc =>
      trialStartUtc?.add(const Duration(days: trialDays));

  /// Whole days of trial left (0 when over). The day the trial started
  /// counts as day 1.
  int trialDaysLeft(DateTime nowUtc) {
    final start = trialStartUtc;
    // iOS: no trial before the free trial product was bought.
    if (start == null) return appleTrial ? 0 : trialDays;
    final used = _daysUsed(start, nowUtc);
    // Grote controle 2: whole days on the roof's clock, not blocks of 24
    // hours from the start. Else the morning after a start at 09:00 still
    // said 21, and a summer-time switch or a move to another time zone
    // took two days at once. The end itself stays [trialDays] × 24 hours
    // after the start: the last morning says 1 until then.
    return nowUtc.isBefore(start.add(const Duration(days: trialDays)))
        ? (trialDays - used).clamp(1, trialDays)
        : 0;
  }

  /// The trial's banner ("Nog 2 dagen proef") is due: its last two days.
  bool trialEndingSoon(DateTime nowUtc) =>
      inTrial(nowUtc) && trialDaysLeft(nowUtc) <= 2;

  /// Days after the end of the trial from which Today shows one calm line
  /// instead of the big purchase card.
  static const calmAfterTrialDays = 30;

  /// The trial ended at least [calmAfterTrialDays] days ago and the full
  /// version is still closed. Never for a trial that did not start.
  bool trialLongOver(DateTime nowUtc) {
    final end = trialEndUtc;
    return end != null &&
        !unlocked(nowUtc) &&
        !nowUtc.isBefore(end.add(const Duration(days: calmAfterTrialDays)));
  }

  /// When everything closes: the end of the trial ([trialEndUtc]), or
  /// null when bought or free on this phone.
  DateTime? get lockAtUtc {
    if (full || storeCannotSell || nothingToLock || trialStartUtc == null) {
      return null;
    }
    return trialEndUtc;
  }

  /// In the trial. Never with nothing to lock: no trial counter then.
  bool inTrial(DateTime nowUtc) =>
      !full &&
      !storeCannotSell &&
      !nothingToLock &&
      trialDaysLeft(nowUtc) > 0;

  /// Everything open: bought, still in the trial, no way to buy here, or
  /// nothing to lock.
  bool unlocked(DateTime nowUtc) =>
      full ||
      storeCannotSell ||
      nothingToLock ||
      trialDaysLeft(nowUtc) > 0;

  /// The access that [state] gives. [apple]: the App Store's trial (its
  /// own start, no usable days, and the App Store never says "cannot
  /// sell": Shop.checkCanSell is Android only).
  factory Access.fromState(AccessState state,
      {bool apple = false,
      bool nothingToLock = false,
      bool freeOnRequest = false}) {
    DateTime? utc(String? raw) =>
        raw == null ? null : DateTime.tryParse(raw)?.toUtc();
    if (apple) {
      return Access(
        trialStartUtc: utc(state.appleTrialStart),
        purchased: state.bought,
        appleTrial: true,
        nothingToLock: nothingToLock,
        freeOnRequest: freeOnRequest,
      );
    }
    return Access(
      trialStartUtc: utc(state.trialStart),
      purchased: state.bought,
      storeCannotSell: state.cannotSell,
      usableSince: _day(state.since),
      usableDays: {
        for (final d in state.usableDays) ?_day(d),
      },
      nothingToLock: nothingToLock,
      freeOnRequest: freeOnRequest,
    );
  }

  /// The stored access (review 6, §11.18: one stored value, `access_v2`,
  /// see [AccessStore]; the keys from before are still read).
  ///
  /// [settings]: the settings the caller just loaded (review 6, §11.17),
  /// so they are not read from storage again; without them, read here.
  static Future<Access> load({Settings? settings}) async {
    try {
      final free = await _nothingToLockNow(settings);
      return Access.fromState(await AccessStore.read(),
          apple: usesAppleTrial,
          nothingToLock: free,
          // 18.4.1: a read error falls into the open fallback below.
          freeOnRequest: await _freeOnRequestRead());
    } catch (_) {
      // Storage not readable: never lock anyone out because of it.
      return const Access(trialStartUtc: null, purchased: false);
    }
  }

  /// Starts the trial once (at the end of the setup, or for users who had
  /// the app before the trial existed). Never moves an existing start.
  /// Also starts counting usable days, once, from today (the real clock):
  /// for a new trial that is its first day; for a trial from before, or
  /// a start given in the past ([nowUtc]), none before it are kept
  /// ([usableSince]).
  ///
  /// iOS: nothing; the trial starts with the App Store's free trial
  /// product ([setAppleTrialStart]).
  ///
  /// Nothing to lock ([nothingToLockFor]): nothing yet, so the trial
  /// starts on the first app start after panels, cheap hours or hourly
  /// prices were added (main.dart calls this at every start).
  ///
  /// Review 5, §2.3: a home that was free forever (nothing to lock seen
  /// here, no trial yet) waits for the first usable day instead
  /// ([markUsableDay]); and a trial that started that way is forgotten
  /// when the home is free again within [tryOutDays] days (once).
  ///
  /// The rules: [nextAccess] with [AppStart]. [settings]: as for [load].
  static Future<void> startTrialIfNeeded(
      {DateTime? nowUtc, Settings? settings}) async {
    if (usesAppleTrial) return;
    final free = await _nothingToLockNow(settings);
    await AccessStore.update((s) => nextAccess(s, AppStart(isoDay(placeNow())),
        nowUtc: nowUtc ?? utcNow(), nothingToLock: free));
  }

  /// The day ('yyyy-mm-dd') a trial started on its first usable day after
  /// "free forever", while Today's card about it was not closed; else
  /// null (review 5, §2.3).
  static Future<String?> trialStartedNoticeDue() async {
    try {
      return _day((await AccessStore.read()).startedNotice);
    } catch (_) {
      return null;
    }
  }

  /// Review 9 #8 (R9B): the store reported a refund; Today says so once
  /// ("De volledige versie staat weer uit"), wherever the app was.
  static const refundNoticeKey = 'refund_notice_v1';

  static Future<void> noteRefund() async {
    try {
      await SharedPreferencesAsync().setBool(refundNoticeKey, true);
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  static Future<bool> refundNoticeDue() async {
    try {
      return await SharedPreferencesAsync().getBool(refundNoticeKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> closeRefundNotice() async {
    try {
      await SharedPreferencesAsync().remove(refundNoticeKey);
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// "Begrepen" on that card: it never comes back.
  static Future<void> closeTrialStartedNotice() async {
    try {
      await _apply(const StartedNoticeClosed());
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// One event that does not depend on the settings.
  static Future<bool> _apply(AccessEvent e) async {
    final r = await AccessStore.update((s) => nextAccess(s, e,
        nowUtc: utcNow(), nothingToLock: false, apple: usesAppleTrial));
    return !r.before.sameAs(r.after);
  }

  /// Notes that the app could help on [day] ('yyyy-mm-dd', town's clock):
  /// a sunny slot or cheap hours ([canHelpOn]), or a counted run; a
  /// counted [tip] only without panels (review 5, §2.1). Never a day of
  /// the away period (§2.2). Only during the trial; never fails. The
  /// trial does not get longer by it (28 November 2026): the days are
  /// kept for the purchase card ([usableDays]).
  ///
  /// A home that left "free forever" and waits for its trial
  /// ([startTrialIfNeeded]) starts it here, on this first usable day
  /// (§2.3), and Today says so once ([trialStartedNoticeDue]).
  ///
  /// Read again and written in one write under one lock across the app's
  /// isolates ([AccessStore.update]): a tap in a message counts too. The
  /// rules: [nextAccess] with [UsableDay].
  static Future<void> markUsableDay(String day, {bool tip = false}) async {
    try {
      // One read of the settings for the whole question (§11.17).
      final s = await Settings.load();
      if (!_countsAsUsable(s, day, tip: tip)) return;
      final free = await _nothingToLockNow(s);
      await AccessStore.update((st) => nextAccess(st, UsableDay(day),
          nowUtc: utcNow(), nothingToLock: free, apple: usesAppleTrial));
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// Whether [day] may count at all (review 5, §2.1, §2.2): not a day of
  /// the away period, and a [tip] only in a home without panels. No
  /// settings: as before.
  static bool _countsAsUsable(Settings? s, String day, {required bool tip}) {
    final date = DateTime.tryParse(day);
    if (s == null || date == null) return true;
    if (s.awayOn(DateTime(date.year, date.month, date.day))) return false;
    // Kernflow B9 (§7.3): a day it nets without feed-in costs.
    if (s.nettingFreeOn(DateTime(date.year, date.month, date.day))) {
      return false;
    }
    return !tip || (!s.hasPanels && s.offGrid == null);
  }

  /// What was paid, as Google Play gave it at the purchase; null when not
  /// known (bought before 2 November 2026, or no answer then).
  static Future<({String text, double amount, String currency})?>
      paid() async {
    try {
      final raw = (await AccessStore.read()).paid;
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map;
      final a = j['a'], c = j['c'], t = j['t'];
      if (a is! num || !a.isFinite || a <= 0 || c is! String || t is! String) {
        return null;
      }
      return (text: t, amount: a.toDouble(), currency: c);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPaid(String text, double amount, String currency) async {
    try {
      await _apply(
          PaidNoted(jsonEncode({'t': text, 'a': amount, 'c': currency})));
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// Update 2 (u2money, D76): the purchase is known to have cost nothing
  /// (a Google Play promo code): [paid] stays null and [paidFree] says so,
  /// so "SunMoment heeft zich terugverdiend" never names the store's
  /// price for it.
  static Future<void> setPaidFree() async {
    try {
      await _apply(PaidNoted(jsonEncode({'free': true})));
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// Update 2 (u2money, D76): whether the purchase is known to have cost
  /// nothing ([setPaidFree]); false when unknown.
  static Future<bool> paidFree() async {
    try {
      final raw = (await AccessStore.read()).paid;
      if (raw == null) return false;
      final j = jsonDecode(raw);
      return j is Map && j['free'] == true;
    } catch (_) {
      return false;
    }
  }

  /// free1 (owner, 23 November 2026): "Gratis gebruiken" was tapped: the
  /// full version on this phone, for good, on trust. Stored here only
  /// ([freeOnRequestKey]); nothing is sent, nothing is counted.
  static Future<void> chooseFreeOnRequest() async {
    await SharedPreferencesAsync().setBool(freeOnRequestKey, true);
  }

  /// free1: whether this phone chose [chooseFreeOnRequest]; false when the
  /// storage cannot be read.
  static Future<bool> freeOnRequestChosen() async {
    try {
      return await _freeOnRequestRead();
    } catch (_) {
      return false;
    }
  }

  /// [freeOnRequestChosen], but a storage error is thrown on (18.4.1).
  static Future<bool> _freeOnRequestRead() async =>
      await SharedPreferencesAsync().getBool(freeOnRequestKey) ?? false;

  static Future<void> setPurchased(bool value) async {
    await _apply(Bought(value));
  }

  /// Review 9 #7 (R9B): the purchase waits for the payment (or no longer).
  static Future<void> setBuyPending(bool value) async {
    await _apply(BuyPending(value));
  }

  /// Whether the purchase waits for the payment ([setBuyPending]); false
  /// when the storage cannot be read.
  static Future<bool> buyPending() async {
    try {
      return (await AccessStore.read()).buyPending;
    } catch (_) {
      return false;
    }
  }

  /// The store answered clearly without the full version
  /// ([StoreListsNothing]): the second such answer, a day or more after
  /// the first, takes the purchase away (a refund). True when the
  /// purchase went.
  static Future<bool> noteNotListed({DateTime? nowUtc}) async {
    // Read here, not inside the store's own turn.
    final at = nowUtc ?? utcNow();
    final r = await AccessStore.update((s) => nextAccess(
        s, const StoreListsNothing(),
        nowUtc: at,
        nothingToLock: false,
        apple: usesAppleTrial));
    return r.before.bought && !r.after.bought;
  }

  static Future<void> setStoreCannotSell(bool value) async {
    await _apply(StoreCannotSell(value));
  }

  /// GROUP-V (angle 211): a fresh forecast came in with the weather
  /// server's own moment [servedUtc] (forecastServedUtc), so the phone's
  /// clock is about right ([ClockChecked]): a trial that starts in the
  /// future starts again from now. Without [servedUtc] (a source that
  /// gives none) nothing. Read first; written only when there is such a
  /// trial. Never fails.
  static Future<void> noteClockChecked(DateTime? servedUtc) async {
    if (usesAppleTrial || servedUtc == null) return;
    try {
      final at =
          DateTime.tryParse((await AccessStore.read()).trialStart ?? '');
      if (at == null || !at.toUtc().isAfter(utcNow().add(kTrialStartAhead))) {
        return;
      }
      await _apply(ClockChecked(servedUtc));
    } catch (e) {
      await logError('keep.access', e, typeOnly: true);
    }
  }

  /// iOS: the App Store's date of the free trial product ([trialProductId]).
  /// The earliest date wins: a restore on a new phone gives the same
  /// purchase, so reinstalling never starts the trial again.
  /// True when the stored start changed.
  static Future<bool> setAppleTrialStart(DateTime startUtc) =>
      _apply(AppleTrialStarted(startUtc));
}

/// Whether the stored settings say there is nothing to lock
/// ([Access.nothingToLockFor]). No settings, or not readable: false (the
/// normal trial; the setup is not done yet).
///
/// [known]: settings the caller just loaded; then storage is not read
/// again (review 6, §11.17: it was read three to five times per question).
Future<bool> _nothingToLockNow([Settings? known]) async {
  try {
    final s = known ?? await Settings.load();
    return s != null && Access.nothingToLockFor(s);
  } catch (_) {
    return false;
  }
}

/// Whether the trial is the App Store's ([Access.appleTrial]): on iOS.
/// [defaultTargetPlatform] follows debugDefaultTargetPlatformOverride, so
/// tests can take the iOS path.
bool get usesAppleTrial => defaultTargetPlatform == TargetPlatform.iOS;

/// 'yyyy-mm-dd' as stored, or null for anything else.
String? _day(String? d) =>
    d != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d) ? d : null;

/// Whole days on the town's clock from the day of [startUtc] to the day of
/// [nowUtc]: 0 on the first day of the trial.
int _daysUsed(DateTime startUtc, DateTime nowUtc) =>
    _daysFrom(isoDay(placeTime(startUtc)), isoDay(placeTime(nowUtc)));

/// Calendar days from [a] to [b] (both 'yyyy-mm-dd').
int _daysFrom(String a, String b) {
  final x = DateTime.parse(a), y = DateTime.parse(b);
  return DateTime.utc(y.year, y.month, y.day)
      .difference(DateTime.utc(x.year, x.month, x.day))
      .inDays;
}

/// The one rule for counting [day] (a date on the town's clock) for the
/// trial (review 5, §8.8: Today and the morning pipeline each had their own
/// copy): while [access] is in its trial and the app could still help on
/// that day ([canHelpOn] from now on), [Access.markUsableDay]. [sunPlan]
/// is asked only in the trial (planning can be costly). True when it was
/// marked.
Future<bool> markUsableIfHelped(
  Access access, {
  required DateTime day,
  DayPlan? Function()? sunPlan,
  TariffSchedule? schedule,
  List<PriceHour> prices = const [],
}) async {
  if (!access.inTrial(utcNow())) return false;
  if (!canHelpOn(
      sunPlan: sunPlan?.call(),
      schedule: schedule,
      prices: prices,
      day: day,
      nowUtc: utcNow())) {
    return false;
  }
  await Access.markUsableDay(isoDay(day));
  return true;
}

/// Whether the app could help on a day: a sunny slot in [sunPlan], cheap
/// hours in the contract's [schedule] (not one price all day) on [day],
/// or a cheap hour among the hourly [prices]. Runs counted in the cheap
/// hours mark their day themselves (data/shift_log.dart), tips only
/// without panels; a run on the sun counts through its day's sunny slot.
/// [Access.markUsableDay] leaves out the days away.
///
/// Logica-ronde 4: with [nowUtc], only help that is still to come counts:
/// a run of the sun plan that can still be followed ([isRunOver], as
/// Today's rows: a late start that still gets sun counts), a cheap
/// quarter or hour still ahead.
/// Set up at 21:00 after a sunny day, that day helped nobody: it must not
/// start a waiting trial.
bool canHelpOn(
    {DayPlan? sunPlan,
    TariffSchedule? schedule,
    List<PriceHour> prices = const [],
    required DateTime day,
    DateTime? nowUtc}) {
  bool ahead(DateTime endUtc) => nowUtc == null || endUtc.isAfter(nowUtc);
  if (sunPlan != null &&
      sunPlan.verdict != DayVerdict.weinigZon &&
      sunPlan.windowStartUtc != null &&
      sunPlan.runs.isNotEmpty &&
      (nowUtc == null ||
          sunPlan.runs.any((r) => !isRunOver(r, nowUtc,
              windowEndUtc: sunPlan.windowEndUtc,
              // a25fix1 (plan-2): as the plan's own rows count it.
              quiet: sunPlan.quiet)))) {
    return true;
  }
  if (schedule != null) {
    final quarters = tariffQuarters(schedule, day);
    final ranks = {for (final q in quarters) q.rank};
    if (ranks.length > 1 &&
        quarters.any((q) => q.rank == PriceRank.cheap && ahead(q.endUtc))) {
      return true;
    }
  }
  return prices.any((h) => h.rank == PriceRank.cheap && ahead(h.endUtc)) &&
      prices.any((h) => h.rank != PriceRank.cheap);
}

/// Review 6, §25.1 (owner, 12 November 2026): a home without panels with
/// fixed cheap hours keeps one free line after the trial, "Vandaag
/// goedkoop: 23:00–07:00": the hours that are on the bill anyway. No timer
/// setting, no notification. These are the cheap stretches of [day] (a
/// date on the town's clock) in [schedule]: each from its first cheap
/// quarter of that day; one that runs past midnight goes on into the next
/// day until its end, or to [kOvernightUntilHour] when the next day is
/// cheap all day (a weekend would read "23:00–23:00"; u2price, D34). Empty when no quarter of the day is
/// cheap; [allDay] when every quarter is.
({List<({DateTime fromUtc, DateTime toUtc})> spans, bool allDay})
    freeCheapHours(TariffSchedule schedule, DateTime day) {
  final today = tariffQuarters(schedule, day);
  final spans = <({DateTime fromUtc, DateTime toUtc})>[];
  if (today.isEmpty) return (spans: spans, allDay: false);
  // update 4 (a50 #20): [cheapIn]: a day cheap in every quarter but at
  // two prices (Ontario ULO weekend) names its cheapest hours, not "the
  // whole day your low rate".
  final cheap = cheapIn(today);
  if (today.every(cheap)) {
    return (spans: spans, allDay: true);
  }
  DateTime? from;
  for (final q in today) {
    if (cheap(q)) {
      from ??= q.startUtc;
    } else if (from != null) {
      spans.add((fromUtc: from, toUtc: q.startUtc));
      from = null;
    }
  }
  if (from != null) {
    // Past midnight: on into the next morning.
    var to = today.last.endUtc;
    // u2price (D34): until the first quarter that is not cheap (22:00–
    // 08:00 ends at 08:00, 21:00–16:00 at 16:00); the cap at
    // [kOvernightUntilHour] only when the next day is cheap all day (a
    // weekend: "23:00–23:00" would say nothing).
    final next = tariffQuarters(
        schedule, DateTime(day.year, day.month, day.day + 1));
    final nextCheap = cheapIn(next);
    final limit = next.every(nextCheap)
        ? placeToUtc(
            DateTime(day.year, day.month, day.day + 1, kOvernightUntilHour))
        : null;
    for (final q in next) {
      if (!nextCheap(q) ||
          (limit != null && !q.startUtc.isBefore(limit))) {
        break;
      }
      to = q.endUtc;
    }
    spans.add((fromUtc: from, toUtc: to));
  }
  return (spans: spans, allDay: false);
}

/// GROUP-U (angles 204, 207, 209): the cheap stretches behind the grey
/// day's line (ui/today.dart, greyCheapLine) alone ("23:00–07:00"), for
/// the head of a grey day
/// ("Vandaag goedkoop: 23:00–07:00."). Only what is still to come:
/// before, at nine in the morning the line named the night that was over
/// ("Goedkoop: 00:00–07:00, 23:00–07:00").
///
/// [tab]: the day, counted from today (0); [day] names it outright (the
/// scheduler's delivery day). [fromUtc]: the moment it is read (now; for
/// a message, its delivery).
///
/// u2plan (D56): never a stretch that touches the quiet hours ("Niet
/// plannen als je slaapt"): the plan places nothing there. A day sleeper
/// keeps the cheap night; 22–07 drops it. One rule for Today's head, its
/// plan line and the first-week message (before: any quiet hours dropped
/// or kept them all).
String? greyCheapWindows(Settings s, int tab,
        {List<PriceHour> hours = const [], DateTime? day, DateTime? fromUtc}) =>
    greyCheapSpans(s, tab, hours: hours, day: day, fromUtc: fromUtc)
        ?.map((w) => windowText(w.fromUtc, w.toUtc))
        .join(', ');

/// The windows [greyCheapWindows] names, as times: a screen reader hears
/// them as "van ... tot ..." (23.13.1).
List<({DateTime fromUtc, DateTime toUtc})>? greyCheapSpans(Settings s, int tab,
    {List<PriceHour> hours = const [], DateTime? day, DateTime? fromUtc}) {
  final nowUtc = fromUtc ?? utcNow();
  final quiet = s.quietRange, cuts = s.outageWindows;
  bool free(({DateTime fromUtc, DateTime toUtc}) w) =>
      quiet == null || !quiet.touches(w.fromUtc, w.toUtc);
  // The hours without power on a schedule come off a stretch; what is left
  // of it stays cheap.
  List<({DateTime fromUtc, DateTime toUtc})> withPower(
          Iterable<({DateTime fromUtc, DateTime toUtc})> spans) =>
      [for (final w in spans) ...(cuts?.freeIn(w.fromUtc, w.toUtc) ?? [w])];
  if (s.dynamicContract && hours.isNotEmpty && s.offGrid == null) {
    final spans = <({DateTime fromUtc, DateTime toUtc})>[];
    for (final h in hours) {
      if (h.rank != PriceRank.cheap || !h.endUtc.isAfter(nowUtc)) continue;
      if (spans.isNotEmpty && !h.startUtc.isAfter(spans.last.toUtc)) {
        spans.last = (fromUtc: spans.last.fromUtc, toUtc: h.endUtc);
      } else {
        spans.add((fromUtc: h.startUtc, toUtc: h.endUtc));
      }
    }
    if (spans.isEmpty || hours.every((h) => h.rank == PriceRank.cheap)) {
      return null;
    }
    final open = [for (final w in withPower(spans)) if (free(w)) w];
    if (open.isEmpty) return null;
    return open.take(2).toList();
  }
  final schedule = s.tariffSchedule;
  if (schedule == null || s.dynamicContract || s.offGrid != null) return null;
  // The day counted from the moment it is read ([fromUtc]), not from the
  // phone's now (update 1, S7).
  final now = placeTime(nowUtc);
  final date = day ?? DateTime(now.year, now.month, now.day + tab);
  final cheap = freeCheapHours(schedule, date);
  if (cheap.allDay) return null;
  // update 4 (a50 #6): read before [date] begins (the Morgen tab, the
  // evening before), the stretch from its midnight is the night before
  // it ("tonight"), which that day's plan does not use: its rows are the
  // night after. Before, "Morgen goedkoop: 00:00–07:00, 23:00–07:00"
  // stood above "Start rond 04:00" of the night after.
  // Group U: placeDateUtc, not placeToUtc(DateTime(...)): a phone whose
  // clock skips midnight that day (Santiago, Havana) put it at 01:00.
  final dayStart = placeDateUtc(date.year, date.month, date.day);
  final readEarlier = nowUtc.isBefore(dayStart);
  final spans = [
    for (final w in withPower(cheap.spans))
      if (w.toUtc.isAfter(nowUtc) &&
          free(w) &&
          !(readEarlier && !w.fromUtc.isAfter(dayStart)))
        w,
  ];
  if (spans.isEmpty) return null;
  // Group P (round 4, P9): each moment once. A stretch already under way
  // starts now ("00:30–07:00", as the line without panels), not at its
  // own start: at 00:30 "00:00–07:00, 23:00–07:00" named a past half
  // hour and read as the same night twice. Stretches that touch or
  // overlap become one.
  final from = DateTime.fromMillisecondsSinceEpoch(
      nowUtc.millisecondsSinceEpoch -
          nowUtc.millisecondsSinceEpoch % Duration.millisecondsPerMinute,
      isUtc: true);
  final out = <({DateTime fromUtc, DateTime toUtc})>[];
  for (final w in spans) {
    final start = w.fromUtc.isBefore(from) ? from : w.fromUtc;
    if (out.isNotEmpty && !start.isAfter(out.last.toUtc)) {
      if (w.toUtc.isAfter(out.last.toUtc)) {
        out.last = (fromUtc: out.last.fromUtc, toUtc: w.toUtc);
      }
    } else {
      out.add((fromUtc: start, toUtc: w.toUtc));
    }
  }
  return out;
}
