// R2 (round 4, 22 December 2026): the rules that ran out on 31 December
// 2026 without a successor, checked again on official pages.
// Luxembourg: MECO extended the €0.04 subsidy to 31 December 2027, so
// gap-lu-2027 follows gap-lu. The others have no 2027 figure yet: they
// keep ending with 2026 (no amount, the hours stay) and carry the day of
// the check.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

void main() {
  group('R2: successors for 2027', () {
    test('Luxembourg: gap-lu until 2026, gap-lu-2027 for all of 2027', () {
      expect(savingsRuleAt('LU', '2026-12-31')?.meta.id, 'gap-lu');
      final r = savingsRuleAt('LU', '2027-01-01');
      expect(r?.meta.id, 'gap-lu-2027');
      expect(r!.low, 0.03);
      expect(r.high, 0.12);
      expect(r.currency, 'EUR');
      expect(r.meta.sourceUrl, startsWith('https://meco.gouvernement.lu/'));
      expect(r.meta.checked, '2026-12-22');
      expect(savingsRuleAt('LU', '2027-06-30'), isNotNull);
      expect(r.meta.validUntil, '2027-12-31');
    });

    test('Hawaii: still no 2027 export rates, no amount from 2027', () {
      final r = savingsRules.firstWhere((r) => r.meta.id == 'gap-us-hi');
      expect(r.meta.checked, '2026-12-22');
      expect(savingsRuleAt('US-HI', '2027-01-01'), isNull);
    });

    test('tariffs without 2027 prices: checked, prices end, hours stay', () {
      for (final id in [
        'us_pge_etouc',
        'lk_tou',
        'kh_solar_night',
        'uy_trt',
        'uy_trd',
        'cr_cnfl_trh',
        'cr_esph_trh',
        'cr_ice_trh',
      ]) {
        final r = tariffRules.firstWhere((r) => r.id == id);
        expect(r.meta.checked, '2026-12-22', reason: id);
        expect(r.priceUntil, '2026-12-31', reason: id);
        final b = r.prices.first.band;
        expect(r.priceOf(b, DateTime(2027, 1, 2, 12)), isNull, reason: id);
        expect(r.bandAt(DateTime(2027, 1, 4, 3), false), isNotNull);
      }
    });

    test('MEA (th): no 2570 list yet, so no 2027 days', () {
      final r = holidayRules.firstWhere((r) => r.id == 'th');
      expect(r.meta.checked, '2026-12-22');
    });
  });
}
