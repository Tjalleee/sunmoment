// Batch UI (P001-1): the start shows "Heb je zonnepanelen?" with nothing
// chosen. Tests that went on with the old preset "Ja" answer it first.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/contract_fields.dart';

/// Taps "Ja" when the panels question is on screen with no answer yet.
Future<void> answerPanelsYesIfOpen(WidgetTester t) async {
  final ja = find.byKey(const ValueKey('panelen_ja'));
  if (ja.evaluate().isEmpty) return;
  final chosen = find.byWidgetPredicate((w) =>
      w is BigChoice &&
      w.selected &&
      (w.key == const ValueKey('panelen_ja') ||
          w.key == const ValueKey('panelen_nee')));
  if (chosen.evaluate().isNotEmpty) return;
  // "Iets anders?" (off-grid) chosen: the question has an answer too.
  final offGrid = find.byWidgetPredicate((w) =>
      w is BigChoice && w.selected && w.key == const ValueKey('panelen_offgrid'));
  if (offGrid.evaluate().isNotEmpty) return;
  await t.ensureVisible(ja);
  await t.tap(ja);
  await t.pumpAndSettle();
}
