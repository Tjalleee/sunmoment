// P025-3 (internal notes,
// 29 Nov 2026): for a home in Austria German says "Jänner", not "Januar".
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  tearDown(() {
    useRegion(Country.nl);
    useLanguage(AppLanguage.nl);
  });

  test('an Austrian home: Jänner in month names and short dates', () {
    useLanguage(AppLanguage.de);
    useRegion(Country.at);
    expect(austrianRegion, isTrue);
    expect(S.maandNaam(1), 'Jänner');
    expect(S.maandTitel(1), 'Jänner mit eigener Sonne');
    expect(S.datumKort(DateTime(2027, 1, 5)), '5. Jän.');
    // The other months stay German.
    expect(S.maandNaam(2), 'Februar');
    expect(S.datumKort(DateTime(2027, 3, 5)), '5. März');
    // The language follows: picked again after the region was set.
    useLanguage(AppLanguage.de);
    expect(S.maandNaam(1), 'Jänner');
  });

  test('a German or Swiss home, or another language: as before', () {
    useLanguage(AppLanguage.de);
    useRegion(Country.de);
    expect(S.maandNaam(1), 'Januar');
    expect(S.datumKort(DateTime(2027, 1, 5)), '5. Jan.');
    useRegion(Country.ch);
    expect(S.maandNaam(1), 'Januar');
    expect(S.thousandsSeparator, '’', reason: 'still the Swiss variant');
    useRegion(Country.at);
    useLanguage(AppLanguage.en);
    expect(S.maandNaam(1), isNot('Jänner'));
    useRegion(Country.de);
    useLanguage(AppLanguage.de);
    expect(austrianRegion, isFalse);
    expect(S.maandNaam(1), 'Januar');
  });
}
