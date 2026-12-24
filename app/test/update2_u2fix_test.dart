// Update 2, fix round (u2fix): leftovers after the ten build agents.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the first-week hint names the button Today shows', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      // The timer known: "Timer gezet".
      expect(S.eersteWeek(panelen: true), contains(S.timerGezet),
          reason: l.name);
      // Not known yet (or no timer): the button says "Aangezet".
      final unknown = S.eersteWeek(panelen: true, timer: false);
      expect(unknown, contains(S.gedaan), reason: l.name);
      expect(unknown, isNot(contains(S.timerGezet)), reason: l.name);
    }
  });

  testWidgets('an ⓘ keeps its tooltip and is read as "Uitleg: …"',
      (t) async {
    useLanguage(AppLanguage.nl);
    final semantics = t.ensureSemantics();
    await t.pumpWidget(const MaterialApp(
        home: Scaffold(body: InfoButton(title: 'Onderwerp', body: 'Tekst'))));
    expect(find.byTooltip('Onderwerp'), findsOneWidget);
    expect(find.bySemanticsLabel(S.infoOver('Onderwerp')), findsOneWidget);
    expect(find.bySemanticsLabel('Onderwerp'), findsNothing);
    await t.tap(find.byTooltip('Onderwerp'));
    await t.pumpAndSettle();
    expect(find.text('Tekst'), findsOneWidget);
    semantics.dispose();
  });
}
