// Choosing a country in the one country list (ui/place_picker.dart).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/place_picker.dart';

/// The setup shows language and country as one line ("Nederland ·
/// Nederlands", product decision 7 November 2026): "Wijzig" opens the
/// fields.
Future<void> openLangCountry(WidgetTester t) async {
  final edit = find.byKey(const ValueKey('taal_land_wijzig'));
  if (edit.evaluate().isEmpty) return;
  await t.ensureVisible(edit);
  await t.tap(edit);
  await t.pumpAndSettle();
}

Future<void> pickCountry(WidgetTester t, String name) async {
  await openLangCountry(t);
  final field = find.descendant(
      of: find.byType(CountryPicker), matching: find.byType(TextField));
  // Wholly in view: a longer setup screen can put the field under the
  // bottom button ("Next"), which would take the tap instead.
  await t.ensureVisible(field);
  await t.pumpAndSettle();
  await t.tap(field);
  await t.pumpAndSettle();
  await t.enterText(field, name);
  await t.pumpAndSettle();
  await t.tap(find.text(name).last);
  await t.pumpAndSettle();
}

/// Choosing the app language in the one language field
/// (ui/language_picker.dart): open the list and tap [name] in it.
Future<void> pickLanguage(WidgetTester t, String name) async {
  await openLangCountry(t);
  await t.ensureVisible(find.byType(LanguagePicker));
  // The field itself: in a language that has not been checked yet, the
  // picker also holds the line "Deze vertaling is nog niet nagekeken"
  // (review 6, §15.1), and its middle is no longer the field.
  await t.tap(find.byKey(const ValueKey('taalkeuze')));
  await t.pumpAndSettle();
  final entry = find.descendant(
      of: find.byType(ListTile), matching: find.text(name));
  await t.scrollUntilVisible(entry, 100,
      scrollable: find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(Scrollable)));
  // Wholly in view: with the label "nog niet nagekeken" the rows are
  // taller, and a row half under the edge of the sheet takes no tap.
  await t.ensureVisible(entry);
  await t.pumpAndSettle();
  await t.tap(entry);
  await t.pumpAndSettle();
}
