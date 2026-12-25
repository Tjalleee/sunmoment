// The rules check of 6 December 2026 (audit_bronnen §1, §7): the
// Uruguayan holidays of 2027 from Ley 16.805, and no amount from the
// rules whose prices run out at the end of 2026 (the hours stay).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

void main() {
  group('rules check of 6 December 2026', () {
    test('Hawaii: the amount ends with March 2027', () {
      // R2 (round 4): Luxembourg has a successor since 22 December 2026
      // (gap-lu-2027, extra_v4r2_regels_2027_test.dart).
      for (final w in ['US-HI']) {
        expect(savingsRuleAt(w, '2027-03-31'), isNotNull, reason: w);
        expect(savingsRuleAt(w, '2027-04-01'), isNull, reason: w);
      }
    });

    test('UY and CR time-of-use: prices end with 2026, hours stay', () {
      for (final id in [
        'uy_trt',
        'uy_trd',
        'cr_cnfl_trh',
        'cr_esph_trh',
        'cr_ice_trh'
      ]) {
        final r = tariffRules.firstWhere((r) => r.id == id);
        final last = DateTime(2026, 12, 31, 12), next = DateTime(2027, 1, 1, 12);
        expect(r.priceOf(r.bands.first, last), isNotNull, reason: id);
        expect(r.priceOf(r.bands.first, next), isNull, reason: id);
        expect(r.bands.length, greaterThan(1));
        // The hours do not end with the prices.
        expect(r.meta.validUntil, isNull, reason: id);
      }
    });

    test('Uruguay 2027: holidays from Ley 16.805', () {
      final uy = HolidaySet.byName('uy')!;
      final y = holidaysIn(uy, 2027);
      for (final d in [
        DateTime(2027, 1, 6),
        DateTime(2027, 2, 8),
        DateTime(2027, 3, 26),
        DateTime(2027, 4, 19),
        DateTime(2027, 5, 17), // 18 May (Tuesday) kept on Monday
        DateTime(2027, 6, 19),
        DateTime(2027, 10, 11), // 12 October (Tuesday) kept on Monday
        DateTime(2027, 11, 2),
      ]) {
        expect(y, contains(d), reason: '$d');
      }
      expect(y, isNot(contains(DateTime(2027, 5, 18))));
      expect(y.length, 15);
      // 2028 still has the days that cannot move.
      expect(holidaysIn(uy, 2028), contains(DateTime(2028, 7, 18)));
    });
  });
}
