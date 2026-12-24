// Afgewezen 1485 (18 Dec 2026): the example day says it is an example
// and shows no amounts, in every language.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/example_day_screen.dart';

void main() {
  for (final l in [AppLanguage.nl, AppLanguage.en, AppLanguage.ar]) {
    testWidgets('labelled, no money ($l)', (t) async {
      useLanguage(l);
      await t.pumpWidget(const MaterialApp(home: ExampleDayScreen()));
      expect(find.byKey(const ValueKey('voorbeeld_label')), findsOneWidget);
      expect(find.text(S.voorbeeldLabel), findsOneWidget);
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        final s = w.data ?? '';
        for (final c in ['€', r'$', '£', 'kr', 'CHF', 'zł']) {
          expect(s.contains(c), isFalse, reason: '"$s" has $c');
        }
      }
    });
  }

  test('every language has the texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.voorbeeldDag('11:00', '15:00'), contains('15:00'),
          reason: '$l');
      expect(S.voorbeeldRegel('X', '13:00'), contains('13:00'), reason: '$l');
      expect(S.voorbeeldLabel.trim(), isNotEmpty);
    }
  });
}
