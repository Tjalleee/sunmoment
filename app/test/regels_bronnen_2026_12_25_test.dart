// Rules read again at their own source on 25 December 2026: the amounts
// and dates that changed with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

void main() {
  test('Lithuania: the fee of 2027 replaces the one of 2026', () {
    final old = savingsRuleAt('LT', '2026-12-31')!;
    final now = savingsRuleAt('LT', '2027-01-01')!;
    expect((old.meta.id, old.low, old.high), ('gap-lt', 0.06, 0.08));
    expect((now.meta.id, now.low, now.high), ('gap-lt-2027', 0.07, 0.09));
  });

  test('Israel 2027: a new roof gets less for its surplus', () {
    final r = savingsRuleAt('IL', '2027-01-01')!;
    expect((r.low, r.high), (0.10, 0.19));
  });

  test('Colorado Springs nets for new customers until 31 March 2027', () {
    SchemeRule? at(String day, String town) => schemeAt(
        'US-CO', SchemeKind.everyoneNets, day,
        town: town, adm: 'US-CO');
    expect(at('2027-03-31', 'Colorado Springs')?.meta.id,
        'everyone-nets-us-co-csu');
    expect(at('2027-04-01', 'Colorado Springs'), isNull);
    expect(at('2027-04-01', 'Denver')?.meta.id, 'everyone-nets-us-co');
  });

  test('old schemes: the end date of Georgia (US) and Moldova', () {
    String? until(String id) =>
        legacyRules.firstWhere((r) => r.meta.id == id).meta.validUntil;
    expect(until('old-us-ga'), '2037-12-31');
    expect(until('old-md'), '2027-12-31');
  });
}
