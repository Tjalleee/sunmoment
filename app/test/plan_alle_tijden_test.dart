// The simple view's link to the full plan names what it holds, with one
// muted line built from the plan's rows (owner, 13 Dec 2026).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/simple_view.dart';

Future<void> _pump(WidgetTester t, int n,
    {VoidCallback? onPressed, double scale = 1}) async {
  await t.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: SizedBox(
          width: 360,
          child: SimpleShowAll(rowCount: n, onPressed: onPressed ?? () {}),
        ),
      ),
    ),
  ));
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('preview wording nl and en', () {
    useLanguage(AppLanguage.nl);
    expect(S.planAlleTijden, 'Alle tijden en afvinken');
    expect(S.planVoorproef(1), 'Starttijd, aanzetknop en waarom');
    expect(S.planVoorproef(3),
        '3 apparaten · starttijden, aanzetknoppen en waarom');
    useLanguage(AppLanguage.en);
    expect(S.planVoorproef(1), 'Start time, start button and why');
    expect(S.planVoorproef(3),
        '3 appliances · start times, start buttons and why');
  });

  test('every language has both strings', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.planAlleTijden, isNotEmpty, reason: '$l');
      for (final n in [1, 2, 3, 5, 11, 22]) {
        expect(S.planVoorproef(n), isNotEmpty, reason: '$l $n');
      }
    }
  });

  testWidgets('preview shown with rows, hidden at 0; semantics', (t) async {
    useLanguage(AppLanguage.nl);
    final handle = t.ensureSemantics();
    var tapped = 0;
    await _pump(t, 3, onPressed: () => tapped++);
    expect(find.text(S.planVoorproef(3)), findsOneWidget);
    expect(find.byIcon(Icons.unfold_more), findsNothing);
    final node = t.getSemantics(find.byKey(const ValueKey('eenvoudig_alles')));
    expect(node.label, contains(S.planAlleTijden));
    expect(node.label, contains(S.planVoorproef(3)));
    expect(node.flagsCollection.isExpanded.toString(), contains('isFalse'));
    await t.tap(find.byKey(const ValueKey('eenvoudig_alles')));
    expect(tapped, 1);
    await _pump(t, 0);
    expect(find.byKey(const ValueKey('eenvoudig_alles_voorproef')),
        findsNothing);
    handle.dispose();
  });

  testWidgets('text scale 2 at 360 wide: no overflow', (t) async {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      await _pump(t, 3, scale: 2);
      expect(t.takeException(), isNull, reason: '$l');
    }
  });
}
