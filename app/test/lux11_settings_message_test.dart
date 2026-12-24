// Lux 11: a message of Settings does not wait behind an open undo bar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/settings/settings_group.dart'
    show showSettingsMessage;

void main() {
  testWidgets('the message shows right away, the undo bar goes first',
      (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }))));
    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
        duration: Duration(seconds: 10), content: Text('Gewijzigd')));
    await t.pumpAndSettle();
    expect(find.text('Gewijzigd'), findsOneWidget);
    showSettingsMessage(ScaffoldMessenger.of(ctx),
        const SnackBar(content: Text('Back-up gemaakt')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Back-up gemaakt'), findsOneWidget);
    expect(find.text('Gewijzigd'), findsNothing);
  });

  testWidgets('no messenger: nothing happens', (t) async {
    showSettingsMessage(null, const SnackBar(content: Text('x')));
  });
}
