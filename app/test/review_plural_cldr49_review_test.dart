// SM-033; bron: https://www.unicode.org/cldr/charts/49/supplemental/language_plural_rules.html
// Gelezen 2026-12-22. Opgenomen en uitgevoerd op 2026-12-22 (zie onderaan).
// App 1.0.0+1, broncommit 448599021361c6fcda1c31c16cc8d050a0b6fd0b.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/language.dart';
import 'package:sunmoment/l10n/plural.dart';

void main() {
  // Referentiegroepen: expliciete voorbeelden, geen kopie van de appformule.
  const groups = <AppLanguage, Map<PluralCategory, List<num>>>{
    AppLanguage.ar: {PluralCategory.zero: [0], PluralCategory.one: [1], PluralCategory.two: [2], PluralCategory.few: [3,4,5,6,7,8,9,10], PluralCategory.many: [11,12,13,14,15,16,17,18,19,21], PluralCategory.other: [100,101,102,1.5,0.5]},
    AppLanguage.cs: {PluralCategory.one: [1], PluralCategory.few: [2,3,4], PluralCategory.many: [1.5,0.5], PluralCategory.other: [0,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,21,100,101,102]},
    AppLanguage.he: {PluralCategory.one: [1,0.5], PluralCategory.two: [2], PluralCategory.other: [0,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,21,100,101,102,1.5]},
    AppLanguage.lt: {PluralCategory.one: [1,21,101], PluralCategory.few: [2,3,4,5,6,7,8,9,102], PluralCategory.many: [1.5,0.5], PluralCategory.other: [0,10,11,12,13,14,15,16,17,18,19,100]},
    AppLanguage.pl: {PluralCategory.one: [1], PluralCategory.few: [2,3,4,102], PluralCategory.many: [0,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,21,100,101], PluralCategory.other: [1.5,0.5]},
    AppLanguage.ro: {PluralCategory.one: [1], PluralCategory.few: [0,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,101,102,1.5,0.5], PluralCategory.other: [21,100]},
  };
  for (final language in groups.entries) {
    for (final category in language.value.entries) {
      for (final n in category.value) {
        test('${language.key} $n', () {
          expect(pluralCategory(language.key, n), category.key);
        });
      }
    }
  }
  // Uitgevoerd 2026-12-22: alle groepen hierboven slagen. De Deense skip
  // was een echte fout: Dart schrijft 0.0000001 als "1e-7" en _Operands
  // las dat als drie nullen (t = 0). CLDR 49, da: one = "n = 1 or t != 0
  // and i = 0,1" (bron bovenaan). Opgelost in lib/l10n/plural.dart.
  test('Deens: kleine niet-nulfractie', () {
    expect(pluralCategory(AppLanguage.da, 1e-7), PluralCategory.one);
    expect(pluralCategory(AppLanguage.da, 1.5e-7), PluralCategory.one);
  });
  test('exponentnotatie telt als breuk (v != 0)', () {
    // cs many = "v != 0"; he one = "i = 0 and v != 0"; lt many = "f != 0";
    // pl other = de breuken (CLDR 49, bron bovenaan).
    expect(pluralCategory(AppLanguage.cs, 1e-7), PluralCategory.many);
    expect(pluralCategory(AppLanguage.he, 2.5e-9), PluralCategory.one);
    expect(pluralCategory(AppLanguage.lt, 1e-7), PluralCategory.many);
    expect(pluralCategory(AppLanguage.pl, 1e-7), PluralCategory.other);
    expect(pluralCategory(AppLanguage.en, 1e-7), PluralCategory.other);
  });
  test('NaN en oneindig: geen uitzondering (operanden als 0)', () {
    for (final l in AppLanguage.values) {
      for (final n in [double.nan, double.infinity]) {
        expect(() => pluralCategory(l, n), returnsNormally, reason: '$l $n');
      }
    }
    expect(pluralCategory(AppLanguage.pl, double.nan), PluralCategory.many);
    expect(pluralCategory(AppLanguage.en, double.infinity),
        PluralCategory.other);
  });
}

