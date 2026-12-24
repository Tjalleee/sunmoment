// Review (paying): Apple's refund page is a link on iPhone and iPad; on
// Android the money-back line stays plain text.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';

Widget _app() => MaterialApp(
    home: Scaffold(
        body: Builder(builder: (c) => moneyBackText(Theme.of(c)))));

void main() {
  testWidgets('iOS: the refund line is a tappable link', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await t.pumpWidget(_app());
    expect(find.byType(InkWell), findsOneWidget);
    expect(find.text(S.geldTerugIos), findsOneWidget);
    expect(appleRefundUrl, 'https://reportaproblem.apple.com');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android: plain text, no link', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await t.pumpWidget(_app());
    expect(find.byType(InkWell), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  test('the pending box names the next step in every language', () {
    expect(S.betalingNogVerwerktVervolg, contains(S.opnieuwKijken));
  });
}
