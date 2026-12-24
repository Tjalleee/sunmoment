// Owner, 28 November 2026 (internal notes, "proef gelijk op Android en
// iPhone"): the trial is 21 calendar days on Android as on iOS, grey or
// not. Before, this file pinned the extension of review 15 A1 (a grey
// month ran on to at most 60 days, with "uiterlijk <date>"); that rule is
// gone, so these tests now pin the opposite: the weather (the usable days)
// changes nothing.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  final start = placeToUtc(DateTime(2026, 12, 1, 9));
  Access android(Set<String> usable) => Access(
        trialStartUtc: start,
        purchased: false,
        usableSince: '2026-12-01',
        usableDays: usable,
      );
  final grey = android(const {'2026-12-01', '2026-12-02', '2026-12-03'});
  final sunny = android({
    for (var d = 1; d <= 21; d++) isoDay(DateTime(2026, 12, d)),
  });
  final none = android(const {});

  test('the trial ends 21 calendar days after the start, whatever the weather',
      () {
    final end = start.add(const Duration(days: 21));
    for (final a in [grey, sunny, none]) {
      expect(a.trialEndUtc, end);
      expect(a.lockAtUtc, end);
      // The last second of day 21 is still in the trial; then it is over.
      final before = end.subtract(const Duration(seconds: 1));
      withClock(Clock.fixed(before), () {
        expect(a.inTrial(before), isTrue);
        expect(a.trialDaysLeft(before), 1);
      });
      withClock(Clock.fixed(end), () {
        expect(a.inTrial(end), isFalse);
        expect(a.unlocked(end), isFalse);
        expect(a.trialDaysLeft(end), 0);
      });
      // Weeks later, a grey December changes nothing.
      final later = start.add(const Duration(days: 40));
      expect(a.inTrial(later), isFalse);
    }
  });

  test('the count goes down by one each day, also on grey days', () {
    for (var d = 0; d < 21; d++) {
      final now = start.add(Duration(days: d, hours: 2));
      expect(grey.trialDaysLeft(now), 21 - d, reason: 'day $d');
      expect(grey.trialDaysLeft(now), sunny.trialDaysLeft(now),
          reason: 'day $d');
      expect(S.nogGratis(grey.trialDaysLeft(now)),
          d == 20 ? 'Nog 1 dag gratis' : 'Nog ${21 - d} dagen gratis');
    }
  });

  test('the banner comes in the last two days, grey or not', () {
    for (var d = 0; d < 21; d++) {
      final now = start.add(Duration(days: d, hours: 2));
      expect(grey.trialEndingSoon(now), d >= 19, reason: 'day $d');
      expect(sunny.trialEndingSoon(now), d >= 19, reason: 'day $d');
    }
  });

  test('a stored trial from the alpha with the old extension keeps 21 days',
      () {
    // The stored value of a tester whose grey trial was extended: it is
    // still read, and ends 21 days after its start (never sooner).
    final state = const AccessState.empty()
        .put(AccessState.trialStartF, start.toIso8601String())
        .put(AccessState.sinceF, '2026-12-01')
        .put(AccessState.usableDaysF, ['2026-12-01', '2026-12-02']);
    final a = Access.fromState(state);
    expect(a.trialStartUtc, start);
    expect(a.usableDays, {'2026-12-01', '2026-12-02'});
    expect(a.trialEndUtc, start.add(const Duration(days: 21)));
    expect(a.inTrial(start.add(const Duration(days: 20, hours: 23))), isTrue);
    expect(a.inTrial(start.add(const Duration(days: 22))), isFalse);
  });

  test('iOS: the same 21 days from the App Store start', () {
    final ios = Access(
        trialStartUtc: start, purchased: false, appleTrial: true);
    expect(ios.trialEndUtc, grey.trialEndUtc);
    for (var d = 0; d <= 22; d++) {
      final now = start.add(Duration(days: d, hours: 2));
      expect(ios.trialDaysLeft(now), grey.trialDaysLeft(now), reason: 'day $d');
    }
  });
}
