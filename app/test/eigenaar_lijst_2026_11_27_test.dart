// Owner's list for Friday 27 November 2026 (internal notes
// §0): the date on Today, chips that keep their size, the checked
// languages first, and clearer words for the app's own assumption.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/choice_mark.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/theme.dart';

void main() {
  group('item 1: the date in full', () {
    final tue = DateTime(2026, 11, 24);
    test('in the reviewed languages', () {
      expect(Strings.of(AppLanguage.nl).datumLang(tue), 'dinsdag 24 november');
      expect(Strings.of(AppLanguage.en).datumLang(tue), 'Tuesday 24 November');
      expect(
          Strings.of(AppLanguage.de).datumLang(tue), 'Dienstag, 24. November');
      expect(Strings.of(AppLanguage.da).datumLang(tue), 'tirsdag 24. november');
      expect(Strings.of(AppLanguage.fr).datumLang(tue), 'mardi 24 novembre');
      expect(Strings.of(AppLanguage.fr).datumLang(DateTime(2026, 12, 1)),
          'mardi 1er décembre');
    });
    test('every language: the day number and no empty part', () {
      for (final l in AppLanguage.values) {
        for (var m = 1; m <= 12; m++) {
          final t = Strings.of(l).datumLang(DateTime(2026, m, 24));
          expect(t, contains('24'), reason: '${l.name} $m');
          expect(t, isNot(contains('  ')), reason: '${l.name} $m');
          expect(t.trim(), t, reason: '${l.name} $m');
        }
      }
    });
  });

  group('item 3: a chip keeps its size when chosen', () {
    Future<Size> chipSize(WidgetTester t, bool selected,
        {bool filter = false}) async {
      const label = 'Elke zonnige dag, ook in het weekend';
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: filter
                ? FilterChip(
                    key: const ValueKey('chip'),
                    label: const Text(label),
                    avatar: ChoiceMark(selected: selected, multi: true),
                    selected: selected,
                    onSelected: (_) {})
                : ChoiceChip(
                    key: const ValueKey('chip'),
                    label: const Text(label),
                    avatar: ChoiceMark(selected: selected),
                    selected: selected,
                    onSelected: (_) {}),
          ),
        ),
      ));
      await t.pumpAndSettle();
      return t.getSize(find.byKey(const ValueKey('chip')));
    }

    testWidgets('choice and filter chips', (t) async {
      expect(await chipSize(t, true), await chipSize(t, false));
      expect(await chipSize(t, true, filter: true),
          await chipSize(t, false, filter: true));
      expect(t.takeException(), isNull);
    });

    testWidgets('the theme draws no check mark of its own', (t) async {
      expect(buildTheme(Brightness.light).chipTheme.showCheckmark, isFalse);
      expect(buildTheme(Brightness.dark).chipTheme.showCheckmark, isFalse);
    });

    testWidgets('a choice tile keeps its height when chosen', (t) async {
      Future<Size> tile(bool selected) async {
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 260,
                child: BigChoice(
                    key: const ValueKey('tile'),
                    label: 'Ja, een thuisbatterij met een omvormer',
                    selected: selected,
                    onTap: () {}),
              ),
            ),
          ),
        ));
        await t.pumpAndSettle();
        return t.getSize(find.byKey(const ValueKey('tile')));
      }

      expect(await tile(true), await tile(false));
      // The answer is found once: the room-keeper is not a Text.
      expect(find.text('Ja, een thuisbatterij met een omvormer'),
          findsOneWidget);
    });
  });

  test('item 4: the checked languages after the phone\'s own', () {
    final order = languagesInListOrder('ja');
    expect(order.first, AppLanguage.ja);
    expect(order.sublist(1, 1 + reviewedLanguages.length).toSet(),
        reviewedLanguages);
    expect(order.sublist(1 + reviewedLanguages.length).toSet(),
        isNot(anyElement(isIn(reviewedLanguages))));
    // A checked phone language is not listed twice.
    expect(languagesInListOrder('de').where((l) => l == AppLanguage.de),
        hasLength(1));
  });

  test('item 7: no "own assumption" left in the app\'s words', () {
    final s = Strings.of(AppLanguage.en);
    expect(s.aannameEigen, 'Chosen by the app');
    expect(s.leegIsAanname('5'), 'Empty = 5 (chosen by the app).');
    expect(Strings.of(AppLanguage.nl).aannameEigen, 'Gekozen door de app');
  });
}
