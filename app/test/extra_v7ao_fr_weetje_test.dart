// Ronde 7, AO11: the French fact's headline says what own solar power is
// worth as its own text works it out: grid €0,20 (Tarif Bleu Base 0,2001)
// minus €0,011 for export (regels/savings.json, gap-fr) ≈ €0,19.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('French fact headline: about 0,19 per kWh in every language', () {
    for (final lang in AppLanguage.values) {
      final s = Strings.of(lang);
      final head = s.weetjes(Country.fr).first.$1;
      expect(RegExp(r'0[,.]19').hasMatch(head), isTrue,
          reason: '${s.runtimeType}: $head');
      expect(RegExp(r'0[,.]20').hasMatch(head), isFalse,
          reason: '${s.runtimeType}: $head');
    }
  });
}
