// Review of 5 December 2026 (rule book and country rules): Germany's
// no-payment-at-negative-prices fact (EEG § 51, Solarspitzengesetz),
// Chile's net billing kind (SEC, Ley 20.571), and Croatia's old scheme
// said in the user's own language.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.en));

  test('Germany: no payment at negative prices, with its official page', () {
    final f = factRules
        .firstWhere((r) => r.meta.id == 'de-negative-price-no-payment');
    expect(f.kind, FactKind.negativePriceNoPayment);
    expect(f.where, 'DE');
    expect(f.meta.sourceUrl, startsWith('https://www.bundesregierung.de/'));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.regelFeitNegatief, isNotEmpty, reason: '$l');
      expect(S.regelFeitNegatiefTitel, isNotEmpty, reason: '$l');
    }
  });

  test('Chile: net billing, a kWh fed back earns less', () {
    final s = schemeRules.firstWhere((r) => r.meta.id == 'net-billing-cl');
    expect(s.where, 'CL');
    expect(s.kind, SchemeKind.netBilling);
  });

  test('Croatia: the old scheme in the app language, not legal Croatian',
      () {
    final r = legacyRules.firstWhere((r) => r.meta.id == 'old-hr');
    useLanguage(AppLanguage.nl);
    expect(S.regelingNaam(r.name), S.salderenNaam);
    expect(S.regelingNaam(r.name), isNot(contains('netiranje')));
  });
}
