// CLDR plural rules for the 23 app languages (lib/l10n/plural.dart),
// checked against the sample numbers in CLDR's plurals.xml, against
// package:intl for whole numbers, and through the real texts of the
// languages with more than two forms. Review 4, #52 (stage 1).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:sunmoment/l10n/plural.dart';
import 'package:sunmoment/l10n/strings.dart';

const zero = PluralCategory.zero;
const one = PluralCategory.one;
const two = PluralCategory.two;
const few = PluralCategory.few;
const many = PluralCategory.many;
const other = PluralCategory.other;

void expectCategories(
    AppLanguage language, Map<PluralCategory, List<num>> samples) {
  for (final MapEntry(key: category, value: numbers) in samples.entries) {
    for (final n in numbers) {
      expect(pluralCategory(language, n), category,
          reason: '${language.name} $n');
    }
  }
}

void main() {
  group('CLDR samples', () {
    test('one = 1 (nl, en, de, sv, fi, et)', () {
      for (final l in [
        AppLanguage.nl,
        AppLanguage.en,
        AppLanguage.de,
        AppLanguage.sv,
        AppLanguage.fi,
        AppLanguage.et,
      ]) {
        expectCategories(l, {
          one: [1],
          other: [0, 2, 3, 5, 11, 21, 22, 25, 101, 1000000, 1.5, 0.5],
        });
      }
    });

    test('one = n 1 (nb, el, hu, tr)', () {
      for (final l in [
        AppLanguage.nb,
        AppLanguage.el,
        AppLanguage.hu,
        AppLanguage.tr,
      ]) {
        expectCategories(l, {
          one: [1],
          other: [0, 2, 3, 5, 11, 21, 22, 25, 101, 1.5],
        });
      }
    });

    test('Danish: one also for 0.1–1.6', () {
      expectCategories(AppLanguage.da, {
        one: [1, 0.1, 0.5, 1.5],
        other: [0, 2, 3, 5, 11, 21, 101, 2.5],
      });
    });

    test('Italian, Spanish, Portuguese (Portugal): many for a million', () {
      for (final l in [AppLanguage.it, AppLanguage.es, AppLanguage.pt]) {
        expectCategories(l, {
          one: [1],
          many: [1000000, 2000000],
          other: [0, 2, 3, 5, 11, 21, 22, 25, 101, 1000, 1.5],
        });
      }
    });

    test('French and Brazilian Portuguese: one for 0 and 1, with fractions',
        () {
      for (final l in [AppLanguage.fr, AppLanguage.ptBR]) {
        expectCategories(l, {
          one: [0, 1, 0.5, 1.5],
          many: [1000000],
          other: [2, 3, 5, 11, 21, 22, 25, 101, 2.5],
        });
      }
    });

    test('Lithuanian', () {
      expectCategories(AppLanguage.lt, {
        one: [1, 21, 31, 41, 51, 61, 71, 81, 101, 1001],
        few: [2, 3, 5, 9, 22, 25, 29, 102],
        many: [0.1, 0.5, 1.5, 10.1],
        other: [0, 10, 11, 12, 15, 19, 20, 30, 100, 111, 1000],
      });
    });

    test('Polish', () {
      expectCategories(AppLanguage.pl, {
        one: [1],
        few: [2, 3, 4, 22, 23, 24, 32, 102],
        many: [0, 5, 11, 12, 13, 14, 19, 21, 25, 100, 101, 112, 1000],
        other: [0.5, 1.5, 2.5],
      });
    });

    test('Czech', () {
      expectCategories(AppLanguage.cs, {
        one: [1],
        few: [2, 3, 4],
        many: [0.5, 1.5, 2.5],
        other: [0, 5, 11, 21, 22, 25, 101, 1000],
      });
    });

    test('Romanian', () {
      expectCategories(AppLanguage.ro, {
        one: [1],
        few: [0, 2, 3, 5, 11, 16, 19, 101, 119, 1001, 1.5],
        other: [20, 21, 22, 25, 35, 100, 120, 1000],
      });
    });

    test('Japanese: one form', () {
      expectCategories(AppLanguage.ja, {
        other: [0, 1, 2, 3, 5, 11, 21, 101, 1.5],
      });
    });

    test('Arabic: all six forms', () {
      expectCategories(AppLanguage.ar, {
        zero: [0],
        one: [1],
        two: [2],
        few: [3, 5, 10, 103, 110, 1003],
        many: [11, 21, 22, 25, 26, 99, 111, 1011],
        other: [100, 101, 102, 200, 202, 300, 1000, 0.5, 1.5, 10.1],
      });
    });

    test('Hebrew: one, two (the dual), other', () {
      expectCategories(AppLanguage.he, {
        one: [1, 0.5],
        two: [2],
        other: [0, 3, 5, 11, 20, 21, 22, 25, 101, 1000, 1.5, 2.5],
      });
    });
  });

  test('agrees with package:intl for whole numbers 0–1200', () {
    // intl names Portugal "pt_PT" (its "pt" is Brazil). For whole numbers
    // intl's rules are the CLDR ones; it differs only for fractions (it
    // rounds the integer part) and in million "many".
    String intlLocale(AppLanguage l) => switch (l) {
          AppLanguage.pt => 'pt_PT',
          AppLanguage.ptBR => 'pt_BR',
          _ => l.languageCode,
        };
    for (final l in AppLanguage.values) {
      for (var n = 0; n <= 1200; n++) {
        final theirs = Intl.pluralLogic<PluralCategory>(n,
            zero: zero,
            one: one,
            two: two,
            few: few,
            many: many,
            other: other,
            locale: intlLocale(l),
            useExplicitNumberCases: false);
        expect(pluralCategory(l, n), theirs, reason: '${l.name} $n');
      }
    }
  });

  test('a missing form falls back to other, as in ICU', () {
    expect(plural(AppLanguage.ar, 0, one: 'a', other: 'b'), 'b');
    expect(plural(AppLanguage.he, 2, one: 'a', other: 'b'), 'b');
    expect(plural(AppLanguage.he, 2, one: 'a', two: 'c', other: 'b'), 'c');
    expect(plural(AppLanguage.pl, 5, one: 'a', few: 'f', other: 'b'), 'b');
  });

  group('texts use the forms', () {
    test('Polish: 1 / 2–4 / 5+ and 22 / 25', () {
      final s = Strings.of(AppLanguage.pl);
      expect(s.panelenAantal(1), '1 panel');
      expect(s.panelenAantal(3), '3 panele');
      expect(s.panelenAantal(5), '5 paneli');
      expect(s.panelenAantal(12), '12 paneli');
      expect(s.panelenAantal(22), '22 panele');
      expect(s.panelenAantal(25), '25 paneli');
      expect(s.somBeurten(1, '1'), startsWith('1 cykl:'));
      expect(s.somBeurten(3, '1'), startsWith('3 cykle:'));
      expect(s.somBeurten(5, '1'), startsWith('5 cykli:'));
      expect(s.meldingGemist(5), contains('5 razy'));
    });

    test('Czech: 1 / 2–4 / 5+', () {
      final s = Strings.of(AppLanguage.cs);
      expect(s.panelenAantal(1), '1 panel');
      expect(s.panelenAantal(4), '4 panely');
      expect(s.panelenAantal(5), '5 panelů');
      expect(s.panelenAantal(22), '22 panelů');
      expect(s.somBeurten(2, '1'), startsWith('2 cykly:'));
      expect(s.somBeurten(7, '1'), startsWith('7 cyklů:'));
      expect(s.proefNog(3), contains('zbývají 3 dny'));
      expect(s.proefNog(5), contains('zbývá 5 dní'));
    });

    test('Lithuanian: 1 and 21 / 2–9 / 10–20', () {
      final s = Strings.of(AppLanguage.lt);
      expect(s.panelenAantal(1), '1 modulis');
      expect(s.panelenAantal(21), '21 modulis');
      expect(s.panelenAantal(5), '5 moduliai');
      expect(s.panelenAantal(11), '11 modulių');
      expect(s.panelenAantal(20), '20 modulių');
      expect(s.somBeurten(21, '1'), startsWith('21 ciklas:'));
      expect(s.somBeurten(12, '1'), startsWith('12 ciklų:'));
      expect(s.meldingGemist(3), contains('3 kartus'));
    });

    test('Romanian: 1 / 2–19 / 20+ with "de"', () {
      final s = Strings.of(AppLanguage.ro);
      expect(s.panelenAantal(1), '1 panou');
      expect(s.panelenAantal(19), '19 panouri');
      expect(s.panelenAantal(20), '20 de panouri');
      expect(s.panelenAantal(101), '101 panouri');
      expect(s.somBeurten(1, '1'), startsWith('1 pornire:'));
      expect(s.somBeurten(25, '1'), startsWith('25 de porniri:'));
      // (proefUitleg, the rule of the trial's extension, is gone since
      // 28 November 2026.) Fixer 71: the trial (21 days) and the price
      // formula (24 or 48 hours) also take "de".
      expect(s.proefNietsGemeten(21), contains('de probă de 21 de zile'));
      expect(s.vergelijkFormuleUitleg(24), contains('celor 24 de ore'));
      expect(s.vergelijkFormuleUitleg(48), contains('celor 48 de ore'));
    });

    test('Arabic: dual and 11–99', () {
      final s = Strings.of(AppLanguage.ar);
      expect(s.panelenAantal(1), 'لوح واحد');
      expect(s.panelenAantal(2), 'لوحان');
      expect(s.panelenAantal(5), '5 ألواح');
      expect(s.panelenAantal(21), '21 لوحًا');
      expect(s.panelenAantal(100), '100 لوح');
      expect(s.meldingGemist(2), contains('مرتين'));
      expect(s.meldingGemist(11), contains('11 مرة'));
    });

    test('Hebrew: the dual', () {
      final s = Strings.of(AppLanguage.he);
      expect(s.proefNog(1), contains('יום אחד'));
      expect(s.proefNog(2), contains('יומיים'));
      expect(s.proefNog(5), contains('5 ימים'));
      expect(s.meldingGemist(2), contains('פעמיים'));
    });

    test('French: one for 0 and 1, and for 1,5', () {
      final s = Strings.of(AppLanguage.fr);
      expect(s.uren(const Duration(hours: 1)), '1\u00A0heure');
      expect(s.uren(const Duration(minutes: 90)), '1,5\u00A0heure');
      expect(s.uren(const Duration(minutes: 150)), '2,5\u00A0heures');
      expect(s.panelenAantal(2), '2 panneaux');
    });
  });

  test('no "== 1 ?" count ternaries left in lib/l10n', () {
    // Plurals go through _plural (plural.dart). Allowed: ordinals, which
    // have their own CLDR rules and are not counts.
    const allowed = {
      // French ordinal "1er" in a date and a milestone.
      "datumKort(DateTime d) => '\${d.day == 1 ? '1er'",
      "'\${d.day == 1 ? '1er' : d.day} \${maandNaam(d.month)}.'",
      "final jour = eind.day == 1 ? '1er'",
      // The date on Today (owner's list 27 Nov, item 1): "mardi 1er …".
      "\${d.day == 1 ? '1er' : d.day} \${maandNaam(d.month)}';",
      "String _ordinal(int n) => n == 1 ? '1er'",
      // Italian ordinal "1º" in a date.
      "'\${d.day == 1 ? '1º' : d.day} \${maandNaam(d.month)}.'",
      "final giorno = eind.day == 1 ? '1º'",
      // Italian editor (27 Nov): "1º gen" in the short and long date.
      "datumKort(DateTime d) => '\${d.day == 1 ? '1º'",
      "\${d.day == 1 ? '1º' : d.day} \${maandNaam(d.month)}';",
      // The same date after an elided article (P065-0): "dall’8 ottobre".
      "_prep('dal', '\${d.day == 1 ? '1º' : d.day} \${maandNaam(d.month)}');",
      // English ordinal "11th", "21st" (milestone).
      'final teen = n % 100 >= 11 && n % 100 <= 13;',
      // Romanian ordinal "prima" / "a 21-a" (milestone).
      "\${n == 1 ? 'prima' : 'a \$n-a'}",
    };
    // n == 1 ?, n != 1 ?, n > 1 ?, n < 2 ?, n <= 10 ?, n % 100 >= 20 …
    final ternary = RegExp(r'(==|!=)\s*[12]\s*(\?|$)'
        r'|(?<![.\w])[a-z]\w*\s*(>\s*1|<\s*2)\s*(\?|$)'
        r'|(?<![.\w])[a-z]\w*\s*<=?\s*(10|20)\s*\?\s*[' "'" r'"]'
        r'|%\s*100?\s*(>=|<=|==|!=|<|>)');
    final found = <String>[];
    for (final f in Directory('lib/l10n').listSync()) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('plural.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!ternary.hasMatch(line)) continue;
        if (allowed.any(line.contains)) continue;
        // Whole-number thousands in watt(): "1.000 W".
        if (line.contains('w % 1000')) continue;
        // Digit grouping in the RTL files.
        if (line.contains('(d.length - i) % 3')) continue;
        found.add('${f.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
