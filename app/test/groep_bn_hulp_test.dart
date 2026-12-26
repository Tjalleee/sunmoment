// Group BN: help at the moment of doubt. The word list answers in the
// search of the questions; the way to "I don't know how many panels I
// have" stands under the direction of the roof; the row that sends a
// message says so.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/faq_search.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_a11y_screens.dart';
import 'helpers_settings.dart';

List<String> _terms(AppLanguage l, String query) {
  final list = Strings.of(l).woordenlijst;
  return [
    for (final i in faqTermSearch(
        faqSearchEntries(l, faqFor(l)), [for (final (w, _) in list) w], query))
      list[i].$1
  ];
}

void main() {
  tearDown(() => appLanguage.value = AppLanguage.nl);

  test('a word asked about is found in the word list', () {
    expect(_terms(AppLanguage.nl, 'wat is een omvormer'), ['Omvormer']);
    expect(_terms(AppLanguage.nl, 'staffel'), ['Staffel']);
    expect(_terms(AppLanguage.nl, 'eigen zon'), ['Eigen zon']);
    // Other questions with a word of the list in them get none.
    expect(_terms(AppLanguage.nl, 'geen zon wat nu'), isEmpty);
    expect(_terms(AppLanguage.nl, 'hoe laat moet de was aan'), isEmpty);
    expect(_terms(AppLanguage.nl, 'app hond'), isEmpty);
    for (final l in faqByLanguage.keys) {
      for (final (w, _) in Strings.of(l).woordenlijst) {
        expect(_terms(l, w), contains(w), reason: '${l.name} $w');
      }
    }
  });

  testWidgets('the search shows the meaning above the questions', (t) async {
    appLanguage.value = AppLanguage.nl;
    await t.pumpWidget(const MaterialApp(home: FaqScreen()));
    await t.enterText(find.byKey(const ValueKey('faq_zoek')), 'omvormer');
    await t.pump();
    final (word, meaning) = S.woordenlijst.firstWhere((w) => w.$1 == 'Omvormer');
    expect(find.text(word), findsOneWidget);
    expect(find.text(meaning), findsOneWidget);
    expect(
        t.getTopLeft(find.text(meaning)).dy,
        lessThan(
            t.getTopLeft(find.byType(ExpansionTile).first).dy));
  });

  test('the link under the roof points to its question in every language', () {
    expect(faqEn[faqPanelsUnknownIndex].$1,
        "I don't know how many panels I have, or which way they face");
    expect(faqNl[faqPanelsUnknownIndex].$1,
        startsWith('Ik weet niet hoeveel panelen'));
  });

  testWidgets('Settings: the direction of the panels has a way out',
      (t) async {
    appLanguage.value = AppLanguage.nl;
    t.view.physicalSize = const Size(800, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
        MaterialApp(home: SettingsScreen(settings: a11ySettings())));
    await t.pump(const Duration(seconds: 1));
    await openSettingsGroups(t);
    final link = find.byKey(const ValueKey('panelen_onbekend_hulp'));
    expect(link, findsOneWidget);
    // "Vragen en hulp" says that it opens a message.
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('bericht_rij')),
            matching: find.text(S.feedbackRij)),
        findsOneWidget);
    await t.ensureVisible(link);
    await t.tap(link);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(FaqScreen), findsOneWidget);
    expect(find.text(faqNl[faqPanelsUnknownIndex].$2.first), findsOneWidget);
  });
}
