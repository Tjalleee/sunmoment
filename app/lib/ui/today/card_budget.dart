// Kernflow round A, A4 (internal notes §3.2, 13 November
// 2026): "het ene vak". Everything Today has to ask or tell goes through
// one box below the plan: one card a day, by priority. Once that card is
// answered or closed the box stays empty until tomorrow; only a card of
// group 1 (recovery) may come in between.
//
// Before (review 5, §5.1, r5-g) there were two rows: the one notice below
// the plan and two daily cards below the week strip. Which card has
// today's place is kept for the day, so nothing flickers in and out when
// the screen loads again.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart' show daysBetween;
import '../../feedback/error_log.dart';

/// The six groups of the box, in their order (§3.2).
enum BoxGroup {
  /// 1. Recovery: something is wrong and the user can mend it. May come
  /// in between: it does not take the day's place.
  recovery,

  /// 2. Questions that change the day's sentence.
  question,

  /// 3. The money question and the notices about prices.
  money,

  /// 4. The trial: started, nearly over, how it works.
  trial,

  /// 5. Said once.
  once,

  /// 6. Looking back, at most one a week.
  review,
}

/// The cards of the box, in the order they get the day's place.
enum BoxCard {
  /// A setting was put back at the start (safe_start_card.dart).
  safeStart(BoxGroup.recovery),

  /// "Wil je een rapport sturen?" after a crash.
  crash(BoxGroup.recovery),

  /// The morning messages did not arrive (notifications blocked).
  missed(BoxGroup.recovery),

  /// Battery review (2026-12, [batteryAdviceCardEnabled]): Android limits
  /// the app's battery use; once, before a message is missed.
  batteryAdvice(BoxGroup.recovery),

  /// A housemate changed the house's settings.
  housemate(BoxGroup.recovery),

  /// P031-0: a housemate made a new pairing code: ask for it.
  housemateMoved(BoxGroup.recovery),

  /// What the move file did not bring along to this phone.
  newPhone(BoxGroup.recovery),

  /// Review 9 #8 (R9B): the store reported a refund; the full version is
  /// off again. Once.
  refunded(BoxGroup.recovery),

  /// Today's open question (ask_cards.dart): the notifications, someone
  /// home, the appliances. One question a day ([BoxState.variant]).
  ask(BoxGroup.question),

  /// Review 7, fix 10 (R7C): "Liever niet 's nachts?" when today's price
  /// plan runs in the real night (23:00–06:00) and the quiet hours are
  /// off (hints.dart, [NightHint]). It changes the day's plan.
  night(BoxGroup.question),

  /// "Salderen is gestopt": once, after the date.
  nettingEnded(BoxGroup.money),

  /// The end of net metering, once, in its last thirty days (it was a
  /// line on Today every day).
  nettingSoon(BoxGroup.money),

  /// E19 (cluster epsilon, kContractEndCard): the contract ends in about
  /// six weeks: once, closed with "Begrepen" (contract_end_card.dart).
  contractEnd(BoxGroup.money),

  /// Hourly prices the app does not have: once.
  hourlyNoPrices(BoxGroup.money),

  /// The Netherlands and Belgium: the German price is below zero today
  /// or tomorrow (german_price_card.dart, [kGermanPriceProxy]); once per
  /// such day.
  germanNegative(BoxGroup.money),

  /// "Zijn je prijzen veranderd?", once a year.
  prices(BoxGroup.money),

  /// "Vul je stroomprijs in" (it stood under the plan).
  tariffInvite(BoxGroup.money),

  /// "Je proef is begonnen".
  trialStarted(BoxGroup.trial),

  /// "Proefperiode: nog 5 dagen".
  trialSoon(BoxGroup.trial),

  /// "Zo werkt het" in the first week (earn_back.dart).
  firstWeek(BoxGroup.trial),

  /// Owner, 19 Dec 2026: "Gratis gebruiken" chosen and the app in use:
  /// at most once a month, "Kun je SunMoment nu kopen?" (free_ask_card.dart).
  freeAsk(BoxGroup.trial),

  /// Kernflow B5: "De app was even stil, omdat je niet keek."
  wasQuiet(BoxGroup.once),

  /// The winter card, once a season.
  winter(BoxGroup.once),

  /// Masterplan P2: "Al een week weinig zon", once per run of grey days
  /// (grey_run.dart).
  greyRun(BoxGroup.once),

  /// "Zet SunMoment op je startscherm" (after the first run marked).
  pinWidget(BoxGroup.once),

  /// Kernflow B13: "Woon je niet alleen?" after the third run marked.
  household(BoxGroup.once),

  /// One tip (tariff_day.dart); off for 1.0 ([kTipCard]).
  tip(BoxGroup.once),

  /// The month on the own sun (days 1 to 7), else the week on the own
  /// sun, else the week in the cheap hours.
  week(BoxGroup.review),

  /// "SunMoment heeft zich terugverdiend".
  earnedBack(BoxGroup.review),

  /// "Wat is er nieuw".
  whatsNew(BoxGroup.review),

  /// "Klopte gisteren?" or the yield watchdog. It lives in Settings →
  /// Panelen (kernflow A3); on Today only through
  /// [yesterdayOnTodayEnabled], for the tests. c5pkg3: it gives way to
  /// the other review cards ([pickBox]).
  yesterday(BoxGroup.review);

  const BoxCard(this.group);
  final BoxGroup group;
}

/// Tests about one card of the box: it is that card's turn (it goes
/// first on a new day when it is due). Null in the app.
@visibleForTesting
BoxCard? debugBoxTurn;

/// Days between two cards of group 6 ("hooguit één per week").
const kReviewGapDays = 7;

/// Where the box keeps its state ([BoxState]).
const boxKey = 'today_box_v1';

/// What the box remembers: the [day] ('yyyy-mm-dd') and the [card] that
/// has that day's place ([variant]: which question, for [BoxCard.ask]),
/// and for every card the last day it had the place ([seen], by
/// [seenId]).
class BoxState {
  final String? day;
  final BoxCard? card;
  final String? variant;
  final Map<String, String> seen;
  const BoxState({this.day, this.card, this.variant, this.seen = const {}});

  /// The name a card is remembered by: each question on its own.
  static String seenId(BoxCard card, String? variant) =>
      card == BoxCard.ask && variant != null ? 'ask:$variant' : card.name;

  factory BoxState.fromJson(Map<String, dynamic> j) => BoxState(
        day: j['day'] as String?,
        card: BoxCard.values.asNameMap()[j['card']],
        variant: j['variant'] as String?,
        seen: {
          for (final e in ((j['seen'] as Map?) ?? const {}).entries)
            if (e.value is String) '${e.key}': e.value as String,
        },
      );

  Map<String, dynamic> toJson() => {
        'day': ?day,
        'card': ?card?.name,
        'variant': ?variant,
        'seen': seen,
      };

  static Future<BoxState> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(boxKey);
      if (raw == null) return const BoxState();
      return BoxState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const BoxState();
    }
  }

  Future<void> save() async {
    try {
      await SharedPreferencesAsync().setString(boxKey, jsonEncode(toJson()));
    } catch (e) {
      await logError('keep.hint', e, typeOnly: true);
    }
  }
}

/// The card of the box on [today] ('yyyy-mm-dd'), given what is [due] now
/// and what the box remembers ([state]); [askVariant] names today's
/// question when [BoxCard.ask] is due. Returns the card to show (or
/// null) and the state after it.
///
/// - A due card of group 1 shows at once, whatever has the day's place,
///   and does not take that place.
/// - A day that has its card keeps it: still due, it shows; answered or
///   closed, the box stays empty until tomorrow (another question is
///   another card: never two on one day).
/// - A new day: the first due card by priority that never had the place;
///   then a card of group 6, when the last one was at least
///   [kReviewGapDays] days ago (the one that waited longest first); then
///   the cards that had the place before and are still due (left
///   unanswered), by priority. So a card that is left open never keeps a
///   lower one waiting for ever.
///
/// [first]: for tests about one card ([debugBoxTurn]): on a new day that
/// card goes before the others when it is due.
///
/// [askAfterTimers] (ronde 8, AD18): the one exception to one card a day:
/// on the first day of use the notification question follows the timer
/// answer the same day, whatever had the day's place. Only after a card
/// of group 1.
({BoxCard? shown, BoxState state}) pickBox(Set<BoxCard> due, BoxState state,
    {required String today,
    String? askVariant,
    BoxCard? first,
    bool askAfterTimers = false}) {
  for (final c in BoxCard.values) {
    if (c.group != BoxGroup.recovery) break;
    if (due.contains(c)) return (shown: c, state: state);
  }
  if (askAfterTimers && due.contains(BoxCard.ask)) {
    final kept = state.day == today &&
        state.card == BoxCard.ask &&
        state.variant == askVariant;
    if (kept) return (shown: BoxCard.ask, state: state);
    return (
      shown: BoxCard.ask,
      state: BoxState(
          day: today,
          card: BoxCard.ask,
          variant: askVariant,
          seen: {
            ...state.seen,
            BoxState.seenId(BoxCard.ask, askVariant): today
          }),
    );
  }
  // c5pkg3 (concurrentie p4, step 2b): "Klopte gisteren?" gives way to
  // every other review card that is due (the week on the own sun, the
  // month, earned back, what is new), in three ways: it only has the
  // turn when it is the only one; its look does not hold the others back
  // a week; and when one of them becomes due on a day it holds the place
  // (a run marked "Gedaan": "Deze week 1× op eigen zon"), that one takes
  // the place. Else it crowded out the week and month cards
  // (internal notes).
  final othersDue = due.any(
      (c) => c.group == BoxGroup.review && c != BoxCard.yesterday);
  // 24 November 2026 (yield card on Today): a question that becomes due
  // on a day "Klopt de schatting?" holds the place (the second chance for
  // the morning message after the first run) takes the place too.
  final questionDue = due.any((c) => c.group == BoxGroup.question);
  var swap = false;
  if (state.day == today && state.card != null) {
    final kept = state.card!;
    // Only while it is still open: answered or closed, the box stays
    // empty until tomorrow, as for every card.
    if (kept == BoxCard.yesterday &&
        (othersDue || questionDue) &&
        due.contains(kept)) {
      swap = true;
    } else {
      final same = kept != BoxCard.ask || state.variant == askVariant;
      return (shown: same && due.contains(kept) ? kept : null, state: state);
    }
  }
  String id(BoxCard c) => BoxState.seenId(c, askVariant);
  // Update 1, C29 (u1today): a card that is no longer due forgets that it
  // had the place, so it counts as new when it comes back (winter next
  // season, the next run of grey days, the prices next year). Without
  // this a returning card only reached the fallback by priority and an
  // open question above it could keep it away for ever. Group 6 keeps
  // its days: they space the looks back a week apart.
  bool keep(String key) {
    if (key.startsWith('ask:')) return due.contains(BoxCard.ask);
    final c = BoxCard.values.asNameMap()[key];
    return c == null || c.group == BoxGroup.review || due.contains(c);
  }

  if (state.seen.keys.any((k) => !keep(k))) {
    state = BoxState(
        day: state.day,
        card: state.card,
        variant: state.variant,
        seen: {
          for (final e in state.seen.entries)
            if (keep(e.key)) e.key: e.value
        });
  }
  final slot = [
    for (final c in BoxCard.values)
      if (c.group != BoxGroup.recovery && due.contains(c)) c
  ];
  BoxCard? pick =
      !swap && first != null && slot.contains(first) ? first : null;
  for (final c in slot) {
    if (pick != null) break;
    if (swap && c.group != BoxGroup.question) continue;
    if (c.group != BoxGroup.review && !state.seen.containsKey(id(c))) {
      pick = c;
      break;
    }
  }
  if (pick == null) {
    final lastReview = [
      for (final c in BoxCard.values)
        if (c.group == BoxGroup.review &&
            !(othersDue && c == BoxCard.yesterday))
          ?state.seen[c.name]
    ].fold<String?>(null, (a, b) => a == null || b.compareTo(a) > 0 ? b : a);
    final gapOver = lastReview == null ||
        _daysFrom(lastReview, today) >= kReviewGapDays;
    if (gapOver) {
      // c5pkg3: "Klopte gisteren?" only when no other review card is due.
      for (final c in slot) {
        if (c.group != BoxGroup.review) continue;
        if (c == BoxCard.yesterday && othersDue) continue;
        final seen = state.seen[c.name];
        final best = pick == null ? null : state.seen[pick.name];
        if (pick == null ||
            (best != null && (seen == null || seen.compareTo(best) < 0))) {
          pick = c;
        }
      }
    }
  }
  // c5pkg3: no other review card may come yet: "Klopte gisteren?" keeps
  // the day's place.
  if (swap && pick == null) return (shown: BoxCard.yesterday, state: state);
  pick ??= slot.where((c) => c.group != BoxGroup.review).firstOrNull;
  if (pick == null) return (shown: null, state: state);
  return (
    shown: pick,
    state: BoxState(
        day: today,
        card: pick,
        variant: pick == BoxCard.ask ? askVariant : null,
        seen: {...state.seen, id(pick): today}),
  );
}

int _daysFrom(String from, String to) {
  final a = DateTime.tryParse(from);
  final b = DateTime.tryParse(to);
  if (a == null || b == null) return kReviewGapDays;
  return daysBetween(a, b);
}

/// A card Today offers the box: whether it has something to say today
/// ([due], read without side effects), and the card itself.
class BoxCandidate {
  final BoxCard kind;
  final FutureOr<bool> Function() due;
  final WidgetBuilder build;
  const BoxCandidate(this.kind, {required this.due, required this.build});
}
