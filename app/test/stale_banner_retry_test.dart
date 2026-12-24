// Review (Dec 2026): offline, the stale-forecast note has an
// "Opnieuw proberen" button, not only the pull-down gesture (TalkBack,
// VoiceOver, switch access). Online it stays a note without a button.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';

void main() {
  Widget host(Widget child) =>
      MaterialApp(home: Scaffold(body: ListView(children: [child])));

  testWidgets('offline: a retry button that calls back', (t) async {
    var tapped = 0;
    await t.pumpWidget(host(StaleBanner(
        since: DateTime.utc(2026, 12, 4, 8), onRetry: () => tapped++)));
    expect(find.text(S.opnieuw), findsOneWidget);
    await t.tap(find.text(S.opnieuw));
    expect(tapped, 1);
  });

  testWidgets('online: no button', (t) async {
    await t.pumpWidget(host(StaleBanner(
        since: DateTime.utc(2026, 12, 4, 8), online: true, onRetry: () {})));
    expect(find.text(S.opnieuw), findsNothing);
  });
}
