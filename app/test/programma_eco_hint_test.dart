// Review apparaatwaarden AW-01 (20 Dec 2026): under "Hoe lang duurt het
// programma?" a line says an eco programme often takes 3 to 4 hours
// (EPREL eco cycles of washers, dishwashers and dryers), so the user
// enters the time on the display instead of keeping the default.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today/timer_question_card.dart';

void main() {
  test('every language says 3 and 4, no placeholder left', () {
    for (final lang in AppLanguage.values) {
      final t = Strings.of(lang).programmaDuurEco;
      expect(t, contains('3'), reason: lang.name);
      expect(t, contains('4'), reason: lang.name);
      expect(t.contains(r'$'), isFalse, reason: lang.name);
    }
    expect(Strings.of(AppLanguage.nl).programmaDuurEco,
        'Een eco-programma duurt vaak 3 tot 4\u00A0uur.');
  });

  testWidgets('the line stands under the question, above the stepper',
      (tester) async {
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: TimerFields.programRow(112, (_) {})))));
    final hint = find.text(S.programmaDuurEco);
    expect(hint, findsOneWidget);
    final question = find.text(S.programmaDuurVraag);
    final stepper = find.byKey(const ValueKey('programma_duur'));
    expect(tester.getTopLeft(question).dy, lessThan(tester.getTopLeft(hint).dy));
    expect(tester.getTopLeft(hint).dy, lessThan(tester.getTopLeft(stepper).dy));
  });

  testWidgets('E14: the chip sets 3½ hours in one tap', (tester) async {
    useLanguage(AppLanguage.nl);
    int? set;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(
                children: TimerFields.programRow(112, (m) => set = m)))));
    final chip = find.byKey(const ValueKey('programma_eco_chip'));
    expect(chip, findsOneWidget);
    expect(find.text(S.halveUren(210)), findsOneWidget);
    await tester.tap(chip);
    expect(set, 210);
  });

  testWidgets('E16: a long programme already set: no eco line, no chip',
      (tester) async {
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: TimerFields.programRow(210, (_) {})))));
    expect(find.text(S.programmaDuurEco), findsNothing);
    expect(find.byKey(const ValueKey('programma_eco_chip')), findsNothing);
  });

  testWidgets('E15: two machines in the timer card: the eco line once',
      (tester) async {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    s.applianceIds
      ..clear()
      ..addAll(['wasmachine', 'vaatwasser']);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TimerQuestionCard(settings: s, onChanged: () {}),
        ),
      ),
    ));
    for (final id in ['wasmachine', 'vaatwasser']) {
      final k = find.byKey(ValueKey('timer_${id}_readyIn'));
      await tester.ensureVisible(k);
      await tester.tap(k);
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('timer_programma_duur')), findsOneWidget);
    expect(find.byKey(const ValueKey('timer_programma_duur_vaatwasser')),
        findsOneWidget);
    expect(find.text(S.programmaDuurEco), findsOneWidget);
  });
}
