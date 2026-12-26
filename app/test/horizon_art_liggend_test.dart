// The welcome picture lying down (landscape): at most about a fifth of
// the screen's height, so the title and the question stay in view.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/sky_art.dart';

Future<Size> _artSize(WidgetTester t, Size screen) async {
  t.view.physicalSize = screen;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: HorizonArt()))));
  await t.pump(const Duration(seconds: 2));
  return t.getSize(find.byType(CustomPaint).last);
}

void main() {
  testWidgets('lying down the picture keeps to a fifth of the height',
      (t) async {
    final size = await _artSize(t, const Size(800, 420));
    expect(size.height, lessThanOrEqualTo(420 * 0.22 + 0.01));
    expect(size.height, lessThan(size.width / 2.1));
  });

  testWidgets('standing up it keeps its wide shape', (t) async {
    final size = await _artSize(t, const Size(400, 860));
    expect(size.height, closeTo(size.width / 2.1, 0.01));
  });

  testWidgets('a small phone on its side: words instead of the picture',
      (t) async {
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    for (final (height, picture) in [(320.0, false), (420.0, true)]) {
      t.view.physicalSize = Size(640, height);
      await t.pumpWidget(MaterialApp(
          home: OnboardingScreen(key: UniqueKey(), onFinished: (_) {})));
      await t.pump(const Duration(seconds: 2));
      expect(find.byType(HorizonArt), picture ? findsOneWidget : findsNothing);
      expect(find.text(S.welkomTitel), findsOneWidget);
    }
  });
}
