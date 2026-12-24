// Ronde 6, groep AG (prestaties): de zoekvraag in de veelgestelde vragen
// wordt één keer per toetsaanslag gevouwen, niet één keer per vraag.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_screen.dart';

void main() {
  test('AG9: the query words, folded once', () {
    expect(faqQueryWords('  Électricité   WARMEPUMPE '),
        ['electricite', 'warmepumpe']);
    expect(faqQueryWords(''), isEmpty);
    expect(faqQueryWords('   '), isEmpty);
  });

  test('AG9: the same questions found as before, in every language', () {
    for (final l in AppLanguage.values) {
      final items = faqFor(l);
      expect(items.length, greaterThan(10), reason: l.name);
      for (final q in ['app', 'timer zon', 'xyz', 'Wärme', '']) {
        final words = faqQueryWords(q);
        for (final (question, answers) in items) {
          final text = [question, ...answers].join('\n');
          expect(faqMatchesWords(text, words), faqMatches(text, q),
              reason: '${l.name} "$q"');
        }
      }
    }
  });
}
