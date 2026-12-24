// Group taal, E6 (internal notes; flag
// kExplainCards): three explanation cards in plain words in the help
// list (internal notes): the inverter or battery app, the meter, a power cut.
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';

void main() {
  // A-43 T5: every app language has its own list.
  final lists = faqByLanguage;

  test('three cards in each help page, before the privacy part', () {
    for (final MapEntry(:key, :value) in lists.entries) {
      final cards = [
        for (final (i, (q, _)) in value.indexed)
          if (faqExplainQuestions.contains(q)) i
      ];
      expect(cards, hasLength(3), reason: key.name);
      // Together, and right before the last question (privacy).
      expect(cards.last, value.length - 2, reason: key.name);
      expect(cards.last - cards.first, 2, reason: key.name);
    }
  });

  test('every card names its source and month', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final code in ['nl', 'en', 'de']) {
      final md = File('../docs/hulp/vragen-$code.md').readAsStringSync();
      for (final q in faqExplainQuestions) {
        final at = md.indexOf('## $q\n');
        if (at < 0) continue;
        final end = md.indexOf('\n## ', at + 1);
        final body = md.substring(at, end < 0 ? md.length : end);
        expect(body, contains('](https://'), reason: '$code: $q');
        expect(body, contains(RegExp('november|November')),
            reason: '$code: $q');
      }
    }
  });

  test('the meter codes as the grid operators give them', () {
    final nl = faqNl.firstWhere((f) => f.$1 == 'Zo lees je je meter');
    final text = nl.$2.join(' ');
    // Liander: 1.8.1/1.8.2 taken from the grid, 2.8.1/2.8.2 sent back.
    expect(text, contains('1.8.1 en 1.8.2 is de stroom die je van het net haalt'));
    expect(text, contains('2.8.1 en 2.8.2 is de stroom die je teruglevert'));
    final de = faqDe.firstWhere((f) => f.$1 == 'So liest du deinen Zähler');
    // e-netz Südhessen: 1.8.0 Bezug, 2.8.0 Einspeisung.
    expect(de.$2.join(' '), contains('1.8.0 ist der Strom, den du aus dem Netz beziehst'));
  });

  test('switch on: the list as the help page; off: without the cards', () {
    expect(faqFor(AppLanguage.nl), same(faqNl));
    explainCardsEnabled = false;
    addTearDown(() => explainCardsEnabled = kExplainCards);
    for (final l in AppLanguage.values) {
      final list = faqFor(l);
      expect(list.where((f) => faqExplainQuestions.contains(f.$1)), isEmpty,
          reason: l.name);
      final full = lists[l] ?? faqEn;
      expect(list, hasLength(full.length - 3), reason: l.name);
    }
  });
}
