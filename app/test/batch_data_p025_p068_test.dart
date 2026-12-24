// Batch "data" of the hundred perspectives (2026-11): the plug-in limit
// chip of Austria (P025-0) and the backup on the screen for unreadable
// settings (P068-1).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';
import 'package:sunmoment/ui/setup_fields.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  testWidgets('P025-0: below the limit (Austria) no chip says "800 W"',
      (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlugInWattsChips(
                watts: 800, maxWatts: 800, below: true, onChanged: (_) {}))));
    expect(find.text('800\u00A0W'), findsNothing);
    expect(find.text(S.stekkerOnderWatt(800)), findsOneWidget);
    expect(find.text('600\u00A0W'), findsOneWidget);
    // Where the limit itself is allowed, the chip stays "800 W".
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlugInWattsChips(
                watts: 800, maxWatts: 800, onChanged: (_) {}))));
    expect(find.text('800\u00A0W'), findsOneWidget);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.stekkerOnderWatt(800), contains('800'), reason: l.name);
    }
  });

  testWidgets('P068-1: the unreadable screen offers the backup', (t) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(MaterialApp(
        home: SettingsUnreadableScreen(
            onRetry: () async {}, onStartOver: () {})));
    expect(find.text(S.onleesbaarBackupTekst), findsOneWidget);
    expect(find.byKey(const ValueKey('onleesbaar_backup')), findsOneWidget);
    expect(find.text(S.onleesbaarBackupKnop), findsOneWidget);
  });
}
