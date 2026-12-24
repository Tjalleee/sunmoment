// Fixer 74: the Polish and Czech bill codes, and a Polish glossary that
// fits Poland (research internal notes
// §6 and internal notes §1).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart' show Country;
import 'package:sunmoment/l10n/language.dart' show AppLanguage;
import 'package:sunmoment/l10n/strings.dart' show Strings;
import 'package:sunmoment/ui/contract_fields.dart' show billTermFor;

void main() {
  test('the contract step names G12 in Poland and HDO in Czechia', () {
    expect(billTermFor(const TariffPlace(Country.world, cc: 'PL')),
        contains('G12'));
    expect(billTermFor(const TariffPlace(Country.world, cc: 'CZ')),
        contains('HDO'));
  });

  test('the contract step names Γ1Ν in Greece', () {
    expect(billTermFor(const TariffPlace(Country.world, cc: 'GR')),
        contains('Γ1Ν'));
  });

  test('Polish: net-billing in the glossary, no feed-in fee', () {
    final pl = Strings.of(AppLanguage.pl);
    final words = [for (final (w, _) in pl.woordenlijst) w];
    expect(words, contains('Net-billing'));
    expect(words, isNot(contains('Opłata za oddawanie prądu')));
    // One name for net metering, not one that reads like net-billing.
    // The Polish editor pass (November 2026) uses the Polish legal term,
    // "system opustów", everywhere; the glossary adds "(net-metering)".
    expect(pl.salderenNaam, 'system opustów');
  });
}
