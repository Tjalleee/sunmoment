// The settings screen starts with every group closed; tests open them all.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/setup_fields.dart' show ValueStepper;

/// Number of groups on the settings screen (kernflow round A, A5: six,
/// seven since help stands apart, 28 Nov 2026; keys 'hoofd1' … 'hoofd7';
/// the groups of before are the parts inside them, with their keys
/// 'groep0' …).
const settingsGroups = 7;

Future<void> openSettingsGroups(WidgetTester t) async {
  // Review 6, §12.4 (R3-E): the screen keeps one group open at a time;
  // these tests look at all of them at once.
  SettingsAccordion.debugKeepOpen = true;
  addTearDown(() => SettingsAccordion.debugKeepOpen = false);
  final list = find.byType(Scrollable).first;
  final keys = [
    for (var i = 1; i <= settingsGroups; i++) 'hoofd$i',
  ];
  for (final key in keys) {
    final group = find.byKey(ValueKey(key));
    // Not every home has every group ("Stroom en prijs" needs a
    // currency); the screen is not a lazy list, so a missing group is
    // really absent.
    if (group.evaluate().isEmpty) continue;
    await t.scrollUntilVisible(group, 200, scrollable: list);
    final header = find
        .descendant(of: group, matching: find.byType(ListTile))
        .first;
    // Already open (a test that pumps the screen again): leave it. Open
    // means more than the heading row and the card's padding: a fixed
    // height (120) took a closed card with a two-line title (large
    // letters) or summary (P017-5) for an open one, and left it shut.
    if (t.getSize(group).height > t.getSize(header).height + 60) continue;
    await t.ensureVisible(header);
    await t.pump();
    await t.tap(header);
    for (var k = 0; k < 4; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
  // "Panelen en batterij": the details under "Meer details" too (6
  // November 2026).
  final details = find.byKey(const ValueKey('panelen_details'));
  if (details.evaluate().isNotEmpty &&
      find
          // R3-E (§12.2): no slider in Settings any more; the steppers
          // of "Meer details" show that it is open.
          .descendant(of: details, matching: find.byType(ValueStepper))
          .evaluate()
          .isEmpty) {
    await t.scrollUntilVisible(details, 200, scrollable: list);
    final header = find
        .descendant(of: details, matching: find.byType(ListTile))
        .first;
    await t.ensureVisible(header);
    await t.pump();
    await t.tap(header);
    for (var k = 0; k < 4; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
  // Each appliance's "Meer details" (review 5, §7, r5-f).
  await openApplianceDetails(t);
  // Back to the top.
  await t.drag(list, const Offset(0, 20000));
  await t.pump();
}

/// Opens the "Meer details" of every appliance in Apparaten (keys
/// `'details_<id>'`; review 5, §7, r5-f) that is closed. The group itself
/// must be open.
Future<void> openApplianceDetails(WidgetTester t) async {
  final list = find.byType(Scrollable).first;
  for (final id in const ['wasmachine', 'vaatwasser', 'wasdroger']) {
    final details = find.byKey(ValueKey('details_$id'));
    if (details.evaluate().isEmpty) continue;
    // Open already: more than its header.
    if (t.getSize(details.first).height > 120) continue;
    await t.scrollUntilVisible(details.first, 200, scrollable: list);
    final header = find
        .descendant(of: details.first, matching: find.byType(ListTile))
        .first;
    await t.ensureVisible(header);
    await t.pump();
    await t.tap(header);
    for (var k = 0; k < 4; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }
}

/// Kernflow round A, A5: the groups of before ('groep0' …) are parts of
/// the seven groups, always open inside them, and in the tests the seven
/// start open (test/flutter_test_config.dart). Where a test tapped a
/// group's card to open it, it now only brings the part into view (a tap
/// in the middle of an open part could hit one of its fields).
Future<void> openPart(WidgetTester t, String key) async {
  final part = find.byKey(ValueKey(key));
  if (part.evaluate().isEmpty) return;
  await t.ensureVisible(part);
  await t.pump();
}
