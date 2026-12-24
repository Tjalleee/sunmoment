// Kernflow round A, A3: the plan's one figure (the kWh or the money) left
// the plan's foot; it is the last line of each run's "Waarom?" (key
// 'plan_kwh' there). These helpers open the first run's sheet, read the
// line and close the sheet again.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The "Waarom?" buttons of the sun plan's rows (keys `waarom_<id>`).
Finder planWhyButtons() => find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> &&
          k.value.startsWith('waarom_') &&
          k.value != 'waarom_blad' &&
          !k.value.startsWith('waarom_goedkoop');
    });

/// The plan's figure as the first run's "Waarom?" says it, or null when
/// the plan has no row with a "Waarom?" (or the sheet has no figure).
Future<String?> planFigure(WidgetTester t) async {
  final buttons = planWhyButtons();
  if (buttons.evaluate().isEmpty) return null;
  await t.ensureVisible(buttons.first);
  await t.pump();
  await t.tap(buttons.first);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  final line = find.byKey(const ValueKey('plan_kwh'));
  final text =
      line.evaluate().isEmpty ? null : t.widget<Text>(line).data;
  // Close the sheet.
  final sheet = find.byKey(const ValueKey('waarom_blad'));
  if (sheet.evaluate().isNotEmpty) {
    Navigator.of(t.element(sheet)).pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }
  return text;
}
