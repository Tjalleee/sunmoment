// Kernflow round A, A4 (internal notes §3.2): "het ene
// vak". The pure rules of the one box ([pickBox]): one card a day by
// priority, empty after an answer until tomorrow, only recovery in
// between, at most one look back a week, and no card that never gets its
// turn.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/today/card_budget.dart';

String _day(int n) =>
    DateTime.utc(2026, 11, 1 + n).toIso8601String().substring(0, 10);

void main() {
  test('the order of the groups is the order of §3.2', () {
    final groups = [for (final c in BoxCard.values) c.group.index];
    expect(groups, [...groups]..sort(), reason: 'cards sorted by group');
    expect(BoxCard.values.first.group, BoxGroup.recovery);
    expect(BoxCard.ask.group, BoxGroup.question);
    expect(BoxCard.tariffInvite.group, BoxGroup.money);
    expect(BoxCard.trialStarted.group, BoxGroup.trial);
    expect(BoxCard.pinWidget.group, BoxGroup.once);
    expect(BoxCard.values.last.group, BoxGroup.review);
  });

  test('a test can give one card the turn (debugBoxTurn)', () {
    final due = {BoxCard.ask, BoxCard.winter, BoxCard.week};
    expect(
        pickBox(due, const BoxState(), today: _day(0), first: BoxCard.week)
            .shown,
        BoxCard.week);
    // Not when it is not due, and never before recovery.
    expect(
        pickBox(due, const BoxState(), today: _day(0), first: BoxCard.tip)
            .shown,
        BoxCard.ask);
    expect(
        pickBox({...due, BoxCard.crash}, const BoxState(),
                today: _day(0), first: BoxCard.week)
            .shown,
        BoxCard.crash);
  });

  test('one card a day: the highest priority that is due', () {
    final p = pickBox(
        {BoxCard.week, BoxCard.winter, BoxCard.ask, BoxCard.prices},
        const BoxState(),
        today: _day(0),
        askVariant: 'notify');
    expect(p.shown, BoxCard.ask);
    expect(p.state.day, _day(0));
    expect(p.state.card, BoxCard.ask);
    expect(p.state.variant, 'notify');
  });

  test('kept for the day: the same card again, no flicker', () {
    final due = {BoxCard.winter, BoxCard.week};
    final first = pickBox(due, const BoxState(), today: _day(0));
    expect(first.shown, BoxCard.winter);
    // A card of higher priority that becomes due later the same day
    // waits for tomorrow.
    final later = pickBox({...due, BoxCard.prices}, first.state,
        today: _day(0));
    expect(later.shown, BoxCard.winter);
    expect(identical(later.state, first.state), isTrue);
  });

  test('answered or closed: empty until tomorrow', () {
    final first = pickBox({BoxCard.winter, BoxCard.pinWidget},
        const BoxState(),
        today: _day(0));
    expect(first.shown, BoxCard.winter);
    // "Begrepen": the winter card is no longer due.
    final closed =
        pickBox({BoxCard.pinWidget}, first.state, today: _day(0));
    expect(closed.shown, isNull);
    final next = pickBox({BoxCard.pinWidget}, closed.state, today: _day(1));
    expect(next.shown, BoxCard.pinWidget);
  });

  test('never two questions on one day', () {
    final first = pickBox({BoxCard.ask}, const BoxState(),
        today: _day(0), askVariant: 'notify');
    expect(first.shown, BoxCard.ask);
    // Answered: the next question is due at once, and waits.
    final second = pickBox({BoxCard.ask}, first.state,
        today: _day(0), askVariant: 'home');
    expect(second.shown, isNull);
    final tomorrow = pickBox({BoxCard.ask}, second.state,
        today: _day(1), askVariant: 'home');
    expect(tomorrow.shown, BoxCard.ask);
    expect(tomorrow.state.variant, 'home');
  });

  test('only recovery comes in between, and takes no place', () {
    final first =
        pickBox({BoxCard.winter}, const BoxState(), today: _day(0));
    final crash = pickBox({BoxCard.winter, BoxCard.crash}, first.state,
        today: _day(0));
    expect(crash.shown, BoxCard.crash);
    expect(crash.state.card, BoxCard.winter);
    // The report is sent: the day's card is back.
    expect(pickBox({BoxCard.winter}, crash.state, today: _day(0)).shown,
        BoxCard.winter);
    // On a day without a card yet, recovery does not use the place up.
    final fresh = pickBox({BoxCard.missed, BoxCard.winter}, const BoxState(),
        today: _day(3));
    expect(fresh.shown, BoxCard.missed);
    expect(fresh.state.day, isNull);
    // The order inside recovery.
    expect(
        pickBox({BoxCard.newPhone, BoxCard.safeStart}, const BoxState(),
                today: _day(0))
            .shown,
        BoxCard.safeStart);
  });

  test('looking back: at most one a week, the one that waited longest', () {
    final reviews = {BoxCard.week, BoxCard.earnedBack, BoxCard.whatsNew};
    var state = const BoxState();
    final shown = <int, BoxCard>{};
    for (var d = 0; d < 21; d++) {
      final p = pickBox(reviews, state, today: _day(d));
      state = p.state;
      if (p.shown != null) shown[d] = p.shown!;
    }
    expect(shown, {
      0: BoxCard.week,
      7: BoxCard.earnedBack,
      14: BoxCard.whatsNew,
    });
    // The week card is due every week: it does not keep the others out.
    final again = pickBox(reviews, state, today: _day(21));
    expect(again.shown, BoxCard.week);
  });

  test('a card left open does not keep the lower ones waiting', () {
    // The user never answers the question and never closes the price
    // invitation; the winter card and the widget card are closed when
    // read.
    var state = const BoxState();
    final due = {
      BoxCard.ask,
      BoxCard.tariffInvite,
      BoxCard.winter,
      BoxCard.pinWidget,
    };
    final order = <BoxCard?>[];
    for (var d = 0; d < 6; d++) {
      final p = pickBox(due, state, today: _day(d), askVariant: 'notify');
      state = p.state;
      order.add(p.shown);
      if (p.shown == BoxCard.winter || p.shown == BoxCard.pinWidget) {
        due.remove(p.shown);
      }
    }
    expect(order, [
      BoxCard.ask,
      BoxCard.tariffInvite,
      BoxCard.winter,
      BoxCard.pinWidget,
      // Everything had its turn: back to the open question.
      BoxCard.ask,
      BoxCard.ask,
    ]);
  });

  test('every card within 14 days (the worst case: all due, none closed)',
      () {
    // Every card of groups 2 to 5 at once, each left open, and a look
    // back due every day. Recovery is left out: it shows at once.
    final due = {
      for (final c in BoxCard.values)
        // "Klopte gisteren?" is not on Today in the app (Settings); the
        // tip card is off for 1.0 (kTipCard; kernflow KD added the
        // housemate card).
        if (c.group != BoxGroup.recovery &&
            c != BoxCard.yesterday &&
            c != BoxCard.tip &&
            // Cluster epsilon (E19): off (kContractEndCard), and due only
            // in the six weeks before a contract end the user typed.
            // With it in, the last card of this worst case comes on day
            // 14 instead of 13.
            c != BoxCard.contractEnd &&
            // Product decision 5 December 2026: due only on a day with
            // German prices below zero (Netherlands, Belgium).
            c != BoxCard.germanNegative &&
            // Masterplan P2: due only after a week of grey days, in a
            // run of them: not part of this worst case.
            c != BoxCard.greyRun &&
            // Owner, 19 Dec 2026: the monthly question after "Gratis
            // gebruiken" comes only after the trial, so never together
            // with the trial's own cards; at most once a month.
            c != BoxCard.freeAsk)
          c
    };
    var state = const BoxState();
    final first = <BoxCard, int>{};
    // R7C (review 7, fix 10): one more question card (the night)
    // pushes the third look back one week later: within 35 days.
    for (var d = 0; d < 35; d++) {
      final p = pickBox(due, state, today: _day(d), askVariant: 'notify');
      state = p.state;
      expect(p.shown, isNotNull, reason: 'day $d');
      first.putIfAbsent(p.shown!, () => d);
    }
    for (final c in due) {
      expect(first, contains(c), reason: '$c never had the place');
      if (c.group != BoxGroup.review) {
        expect(first[c], lessThan(14), reason: '$c on day ${first[c]}');
      }
    }
    // The first look back within 14 days; the next ones a week apart
    // ("hooguit één per week"), so the third of three within 35.
    final reviews = [
      for (final c in due)
        if (c.group == BoxGroup.review) first[c]!
    ]..sort();
    // R7C: with the night question the first look back is on day 14.
    expect(reviews.first, lessThanOrEqualTo(14));
    for (var i = 1; i < reviews.length; i++) {
      expect(reviews[i] - reviews[i - 1], kReviewGapDays);
    }
  });

  test('the state survives its own JSON', () {
    final p = pickBox({BoxCard.ask}, const BoxState(seen: {'week': '2026-10-30'}),
        today: _day(0), askVariant: 'home');
    final back = BoxState.fromJson(p.state.toJson());
    expect(back.day, _day(0));
    expect(back.card, BoxCard.ask);
    expect(back.variant, 'home');
    expect(back.seen, {'week': '2026-10-30', 'ask:home': _day(0)});
    // An unknown card name (a newer version wrote it): no card today.
    expect(BoxState.fromJson({'day': _day(0), 'card': 'nieuw'}).card, isNull);
  });
}
