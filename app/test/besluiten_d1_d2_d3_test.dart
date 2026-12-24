// Coordinator decisions D1, D2, D3 (15 November 2026, internal notes):
// pins what the code does. D3 lapsed on 28 November 2026 (no counted days).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  // 1 November 2026, 09:00 in Amsterdam (CET, UTC+1).
  final start = DateTime.utc(2026, 11, 1, 8);
  String day(int i) => isoDay(DateTime(2026, 11, 1 + i));

  group('D1: trial ends exactly 21 x 24 hours after its start', () {
    for (final usableSince in [null, '2026-11-01']) {
      test('usableSince $usableSince', () {
        final a = Access(
            trialStartUtc: start,
            purchased: false,
            usableSince: usableSince,
            usableDays: {for (var i = 0; i < 21; i++) day(i)});
        final end = start.add(const Duration(days: 21));
        expect(a.trialEndUtc, end);
        // Day 21 (21 November) in the evening: last day.
        expect(a.trialDaysLeft(DateTime.utc(2026, 11, 21, 20)), 1);
        // Morning of day 22, before 09:00: still "1 day" (may show twice).
        expect(a.trialDaysLeft(end.subtract(const Duration(minutes: 1))), 1);
        expect(a.inTrial(end.subtract(const Duration(minutes: 1))), isTrue);
        // Exactly 21 x 24 h after the start: over, not earlier.
        expect(a.trialDaysLeft(end), 0);
      });
    }
  });

  // D3 ("N van de 14 dagen" counts today once its advice was shown) is
  // gone: since 28 November 2026 the trial counts no days on Android
  // either (internal notes), so there is no count to test.

  test('D2: welcome text names own sun and cheap hours', () {
    final nl = Strings.of(AppLanguage.nl).welkomUitleg;
    expect(nl, contains('eigen zon'));
    expect(nl, contains('goedkope uren'));
    final en = Strings.of(AppLanguage.en).welkomUitleg;
    expect(en, contains('own sun'));
    expect(en, contains('cheap hours'));
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.welkomUitleg, isNot(Strings.of(AppLanguage.en).welkomUitleg),
          skip: l == AppLanguage.en);
      expect(s.welkomUitleg.split(RegExp(r'[.。]')).length, greaterThan(2),
          reason: '$l: sun sentence and cheap-hours sentence');
    }
  });
}
