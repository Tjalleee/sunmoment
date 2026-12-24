// Review 24 (Vandaag-scherm): a half-hour timer reads as words, not "0.5".
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  const half = Duration(minutes: 30);
  test('a half hour in words', () {
    final expected = {
      AppLanguage.en: 'half an hour',
      AppLanguage.de: 'eine halbe Stunde',
      AppLanguage.es: 'media hora',
      AppLanguage.fr: 'une demi-heure',
      AppLanguage.tr: 'yarım saat',
    };
    for (final e in expected.entries) {
      useLanguage(e.key);
      expect(S.uren(half), e.value);
    }
    useLanguage(AppLanguage.en);
    expect(S.uren(const Duration(minutes: 90)), '1.5 hours');
    useLanguage(AppLanguage.nl);
  });
}
