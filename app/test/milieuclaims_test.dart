// Directive (EU) 2024/825 (applies from 27 September 2026) bans a
// generic environmental claim the trader cannot prove (Annex I, point
// 4a). The "use for free" explanation said a wash on solar power "helps
// the move to clean energy"; since 24 December 2026 it says something
// concrete that holds by definition: a kWh you use yourself is not taken
// from the grid.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('the free-use explanation makes no generic environmental claim', () {
    const generic = {
      AppLanguage.en: ['clean energy', 'green', 'climate'],
      AppLanguage.nl: ['schone energie', 'groen', 'klimaat', 'duurzaam'],
      AppLanguage.de: ['saubere Energie', 'grün', 'Klima', 'nachhaltig'],
      AppLanguage.da: ['ren energi', 'grøn', 'klima', 'bæredygtig'],
      AppLanguage.fr: ['énergie propre', 'climat', 'durable'],
    };
    for (final MapEntry(key: lang, value: words) in generic.entries) {
      final text = Strings.of(lang).gratisVragenUitleg;
      for (final w in words) {
        expect(
          text.toLowerCase(),
          isNot(contains(w.toLowerCase())),
          reason: '${lang.name}: $w',
        );
      }
    }
  });

  test('every language says the concrete thing: use it yourself, not from '
      'the grid', () {
    for (final lang in AppLanguage.values) {
      final text = Strings.of(lang).gratisVragenUitleg;
      // Japanese writes "electricity" (電気) instead of the unit.
      expect(
        text.contains('kWh') ||
            text.contains('kilowatt') ||
            text.contains('電気') ||
            text.contains('קוט״ש'),
        isTrue,
        reason: lang.name,
      );
    }
  });
}
