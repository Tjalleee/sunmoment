// P024-0 and P024-1 (internal notes
// batch-l10n.json): in Switzerland and Liechtenstein German is written
// without "ß", and German and Italian write a decimal point.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_screen.dart';

void main() {
  tearDown(() {
    useRegion(Country.nl);
    useLanguage(AppLanguage.nl);
  });

  test('swiss_de.dart matches strings_de.dart', () {
    final r = Process.runSync('python3', ['-I', '-B', 'tool/swiss_de.py', '--check']);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });

  test('German in Switzerland: no ß, a decimal point, ’ for thousands', () {
    useLanguage(AppLanguage.de);
    useRegion(Country.ch);
    expect(S.privacyTekst, isNot(contains('ß')));
    expect(S.privacyTekst, contains('grosses Gebiet'));
    expect(S.geenPlaatsGevonden, contains('grösseren'));
    expect(S.weetJePrecies, startsWith('Weisst du'));
    for (final (title, body) in S.weetjes(Country.ch)) {
      expect('$title $body', isNot(contains('ß')));
    }
    for (final (q, answers) in faqFor(AppLanguage.de)) {
      expect(q, isNot(contains('ß')));
      for (final a in answers) {
        expect(a, isNot(contains('ß')));
      }
    }
    expect(S.decimal(0.27, digits: 2), '0.27');
    expect(S.moneyIso('CHF', S.decimal(0.27, digits: 2)), 'CHF 0.27');
    expect(S.moneyIso('CHF', '297000'), 'CHF 297’000');
  });

  test('the same in Liechtenstein, and the language can change after', () {
    useRegion(Country.li);
    useLanguage(AppLanguage.de);
    expect(S.weetJePrecies, startsWith('Weisst du'));
    useLanguage(AppLanguage.it);
    expect(S.decimal(3.45), '3.5');
    useLanguage(AppLanguage.fr);
    // French in Switzerland keeps its comma.
    expect(S.decimal(3.45), '3,5');
    // but groups thousands with ’ (CLDR fr-CH).
    expect(S.moneyIso('CHF', '297000'), contains('297’000'));
    useRegion(Country.fr);
    useLanguage(AppLanguage.fr);
    expect(S.moneyIso('EUR', '297000'), isNot(contains('’')));
  });

  test('Germany and Austria keep ß and the comma', () {
    for (final c in [Country.de, Country.at]) {
      useRegion(c);
      useLanguage(AppLanguage.de);
      expect(S.weetJePrecies, startsWith('Weißt du'));
      expect(S.decimal(0.27, digits: 2), '0,27');
      expect(faqFor(AppLanguage.de).any((f) => f.$1.contains('ß')), isTrue);
    }
  });

  test('the active settings set the region', () {
    useLanguage(AppLanguage.de);
    Settings(placeName: 'Zürich', lat: 47.4, lon: 8.5, country: Country.ch)
        .useOwnNames();
    expect(swissRegion, isTrue);
    expect(S.decimal(1.5), '1.5');
    Settings(placeName: 'Wien', lat: 48.2, lon: 16.4, country: Country.at)
        .useOwnNames();
    expect(swissRegion, isFalse);
    expect(S.decimal(1.5), '1,5');
  });
}
