// AD18 (ronde 8): on the first day of use, the timer question answered,
// the notification question follows the same day. The one exception to
// one question card a day: only this pair.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/card_budget.dart';

Settings _nl(Set<String> asks) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    timersConfirmed: true,
    morningNotification: false,
    eveningNotification: false,
    openAsks: asks);

void main() {
  const day = '2026-11-20';
  setUp(() {
    useLanguage(AppLanguage.nl);
    timersAnsweredDay = day;
  });
  tearDown(() => timersAnsweredDay = null);

  group('nextAsk', () {
    test('day 1: the notification question right after the timers', () {
      final s = _nl({Settings.askNotify, Settings.askHome});
      expect(nextAsk(s, timeMatters: true, today: day, useDay: 0),
          TodayAsk.notify);
      // On a grey day too (the message is still the reason).
      expect(
          nextAsk(s, timeMatters: true, greyDay: true, today: day, useDay: 0),
          TodayAsk.notify);
    });

    test('only this pair: no other question follows the timers', () {
      final s = _nl({Settings.askHome, Settings.askBattery});
      expect(nextAsk(s, timeMatters: true, today: day, useDay: 0), isNull);
      // The notifications already answered: nothing else that day.
      s.openAsks
        ..clear()
        ..add(Settings.askHome);
      expect(nextAsk(s, timeMatters: true, today: day, useDay: 0), isNull);
    });

    test('not after the first day of use, nor the next day', () {
      final s = _nl({Settings.askNotify});
      expect(nextAsk(s, timeMatters: true, today: day, useDay: 1), isNull);
      expect(nextAsk(s, timeMatters: true, today: day, useDay: 5), isNull);
      // The next day the notification question comes the normal way.
      expect(nextAsk(s, timeMatters: true, today: '2026-11-21', useDay: 1),
          TodayAsk.notify);
    });

    test('the second chance after "Nee" is not part of the pair', () {
      final s = _nl({Settings.askNotifyRetry});
      expect(
          nextAsk(s,
              timeMatters: true, today: day, useDay: 0, anyDone: true),
          isNull);
    });
  });

  group('the box', () {
    test('the question follows another card that had the day', () {
      // The box gave today's place to the trial card before the answer.
      const before = BoxState(
          day: day, card: BoxCard.trialStarted, seen: {'trialStarted': day});
      final normal = pickBox({BoxCard.ask, BoxCard.trialStarted}, before,
          today: day, askVariant: 'notify');
      expect(normal.shown, BoxCard.trialStarted);
      final pair = pickBox({BoxCard.ask, BoxCard.trialStarted}, before,
          today: day, askVariant: 'notify', askAfterTimers: true);
      expect(pair.shown, BoxCard.ask);
      expect(pair.state.card, BoxCard.ask);
      expect(pair.state.variant, 'notify');
      // Read again the same day: it stays.
      final again = pickBox({BoxCard.ask}, pair.state,
          today: day, askVariant: 'notify', askAfterTimers: true);
      expect(again.shown, BoxCard.ask);
      // Answered: no card follows it that day.
      expect(
          pickBox({BoxCard.trialStarted}, pair.state, today: day).shown,
          isNull);
    });

    test('a card of group 1 still goes first', () {
      final r = pickBox({BoxCard.ask, BoxCard.crash}, const BoxState(),
          today: day, askVariant: 'notify', askAfterTimers: true);
      expect(r.shown, BoxCard.crash);
    });
  });
}
