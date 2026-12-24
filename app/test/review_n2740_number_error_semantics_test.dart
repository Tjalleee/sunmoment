// Review-N2740 (19 Dec 2026): a number outside the range shows its error in
// the field, and a screen reader hears that error with the field.
//
//   cd app && flutter test test/review_n2740_number_error_semantics_test.dart
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/detail_number_field.dart';

void main() {
  testWidgets('the range error is in the field\'s semantics', (t) async {
    useLanguage(AppLanguage.nl);
    final h = t.ensureSemantics();
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: Scaffold(
            body: DetailNumberField(
                label: 'Opwarmtijd',
                helper: '',
                suffix: 'u',
                value: null,
                min: 0,
                max: 10,
                onChanged: (_) {}))));
    await t.enterText(find.byType(TextField), '99');
    await t.pump();
    final error = S.detailBereik(DetailNumberField.textOf(0),
        DetailNumberField.textOf(10), 'u');
    expect(find.text(error), findsOneWidget);
    // Flutter reads the error as the field's hint, with its label.
    final hints = <String>[];
    void walk(SemanticsNode n) {
      if (n.label.contains('Opwarmtijd')) hints.add(n.hint);
      n.visitChildren((c) {
        walk(c);
        return true;
      });
    }

    walk(t.getSemantics(find.byType(TextField)));
    expect(hints, contains(error));
    h.dispose();
  });
}
