// Opdracht 20 (eigen controle, 20 Dec 2026): the decimal sign and the
// thousands separator of every language variant against Unicode CLDR 49.0.0
// (test/fixtures/cldr_number_symbols.json; npm cldr-numbers-full@49.0.0,
// main/<locale>/numbers.json, the default "latn" number system).
//
// The decimal sign must be CLDR's everywhere. The thousands separator is an
// own choice in two places, each listed below with its reason
// (internal notes):
//  - where CLDR groups with "." (nl, de, da, el, es, it, pt, ro, tr) the app
//    groups with a no-break space ([Strings.thousandsSeparator]): "12.000"
//    next to the app's own decimals ("0,27") reads as twelve;
//  - in Switzerland the app writes "’" (U+2019, P024-1); CLDR 49 writes the
//    ASCII apostrophe "'" (CLDR 46 to 48: U+2019 for de-CH and it-CH,
//    U+202F for fr-CH).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  final cldr = (jsonDecode(File('test/fixtures/cldr_number_symbols.json')
      .readAsStringSync()) as Map)['locales'] as Map;

  // CLDR locale -> the app's strings for it.
  final variants = <String, Strings>{
    'nl': Strings.of(AppLanguage.nl),
    'de': Strings.of(AppLanguage.de),
    'de-AT': Strings.of(AppLanguage.de, austrian: true),
    'de-CH': Strings.of(AppLanguage.de, swiss: true),
    'en': Strings.of(AppLanguage.en),
    'fr': Strings.of(AppLanguage.fr),
    'fr-CH': Strings.of(AppLanguage.fr, swiss: true),
    'da': Strings.of(AppLanguage.da),
    'sv': Strings.of(AppLanguage.sv),
    'nb': Strings.of(AppLanguage.nb),
    'fi': Strings.of(AppLanguage.fi),
    'et': Strings.of(AppLanguage.et),
    'lt': Strings.of(AppLanguage.lt),
    'pl': Strings.of(AppLanguage.pl),
    'cs': Strings.of(AppLanguage.cs),
    'hu': Strings.of(AppLanguage.hu),
    'it': Strings.of(AppLanguage.it),
    'it-CH': Strings.of(AppLanguage.it, swiss: true),
    'es': Strings.of(AppLanguage.es),
    'es-MX': Strings.of(AppLanguage.es, mexican: true),
    'pt-PT': Strings.of(AppLanguage.pt),
    'pt': Strings.of(AppLanguage.ptBR), // CLDR "pt" is Brazil
    'el': Strings.of(AppLanguage.el),
    'ro': Strings.of(AppLanguage.ro),
    'ja': Strings.of(AppLanguage.ja),
    'tr': Strings.of(AppLanguage.tr),
    'ar': Strings.of(AppLanguage.ar),
    'he': Strings.of(AppLanguage.he),
  };

  test('every variant has its CLDR record', () {
    expect(variants.keys.toSet(), cldr.keys.toSet());
  });

  for (final MapEntry(key: loc, value: s) in variants.entries) {
    final c = cldr[loc] as Map;
    test('$loc: decimal sign is CLDR\'s "${c['decimal']}"', () {
      expect(c['numberingSystem'], 'latn');
      expect(s.decimal(1.5), '1${c['decimal']}5');
      expect(s.decimal(1234.25, digits: 2), '1234${c['decimal']}25');
    });

    test('$loc: thousands separator is CLDR\'s or a listed own choice', () {
      final group = c['group'] as String;
      final want = switch (group) {
        '.' => '\u00A0', // own choice: no "." between thousands
        "'" => '’', // own choice: the typographic apostrophe
        '\u202F' => '\u00A0', // French: a no-break space, as CLDR's narrow one
        _ => group,
      };
      expect(s.thousandsSeparator, want);
      // The separator is never the decimal sign.
      expect(s.thousandsSeparator, isNot(c['decimal']));
    });
  }
}
