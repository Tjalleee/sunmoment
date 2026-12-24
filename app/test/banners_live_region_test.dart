// Review (Dec 2026): the error card and the phone-clock note are
// announced by a screen reader when they appear (live regions).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/today/banners.dart';

bool _inLiveRegion(WidgetTester t, Finder f) => find
    .ancestor(
        of: f,
        matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true))
    .evaluate()
    .isNotEmpty;

void main() {
  testWidgets('ErrorView is a live region', (t) async {
    await t.pumpWidget(
        MaterialApp(home: Scaffold(body: ErrorView(onRetry: () {}))));
    expect(
        _inLiveRegion(t, find.byKey(const ValueKey('plan_niet_gemaakt'))),
        isTrue);
  });

  testWidgets('PhoneClockBanner is a live region', (t) async {
    await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: PhoneClockBanner())));
    expect(_inLiveRegion(t, find.byKey(const ValueKey('klok_balk'))), isTrue);
  });
}
