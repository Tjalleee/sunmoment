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
      expect(r.meta.checked, '2026-12-25');
      expect(savingsRuleAt('LU', '2027-06-30'), isNotNull);
      expect(r.meta.validUntil, '2027-12-31');
    });

    test('Hawaii: the tariff sheet rates run to April 2027', () {
      final r = savingsRules.firstWhere((r) => r.meta.id == 'gap-us-hi');
      expect(r.meta.sourceUrl, endsWith('/hawaiian_electric_rules/32.pdf'));
      expect(savingsRuleAt('US-HI', '2027-01-01'), isNotNull);
      expect(savingsRuleAt('US-HI', '2027-04-01'), isNull);
    });

    test('tariffs without 2027 prices: checked, prices end, hours stay', () {
      // Read again on 24 December 2026, still without 2027 prices: Sri
      // Lanka, Uruguay and Costa Rica. The other two: 22 December.
      const checked = {
        'us_pge_etouc': '2026-12-22',
        'lk_tou': '2026-12-24',
        'kh_solar_night': '2026-12-22',
        'uy_trt': '2026-12-24',
        'uy_trd': '2026-12-24',
        'cr_cnfl_trh': '2026-12-24',
        'cr_esph_trh': '2026-12-24',
        'cr_ice_trh': '2026-12-24',
      };
      for (final id in checked.keys) {
        final r = tariffRules.firstWhere((r) => r.id == id);
        expect(r.meta.checked, checked[id], reason: id);
        expect(r.priceUntil, '2026-12-31', reason: id);
        final b = r.prices.first.band;
        expect(r.priceOf(b, DateTime(2027, 1, 2, 12)), isNull, reason: id);
        expect(r.bandAt(DateTime(2027, 1, 4, 3), false), isNotNull);
      }
    });

    test('MEA (th): the 2570 list is in since 24 December 2026', () {
      final r = holidayRules.firstWhere((r) => r.id == 'th');
      expect(r.meta.checked, '2026-12-24');
      expect(r.meta.reviewBy, '2027-12-15');
    });
  });
}
