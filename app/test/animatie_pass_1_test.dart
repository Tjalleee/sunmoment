// Animation pass 2026-11 (implementer 1): screen changes at most 300 ms
// and in a single frame with less motion asked; the light/dark switch with
// the app's own curve (internal notes: motion at most 300 ms, reduced
// motion respected).
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/theme.dart';

Widget _app() => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Builder(
          builder: (context) => Scaffold(
                body: ListView(children: [
                  TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const Scaffold(
                                  body: Center(child: Text('B'))))),
                      child: const Text('open')),
                  const ExpansionTile(
                      title: Text('groep'),
                      children: [SizedBox(height: 200, child: Text('inhoud'))]),
                ]),
              )),
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('a screen change takes at most 300 ms (${p.name})', (t) async {
      debugDefaultTargetPlatformOverride = p;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await t.pumpWidget(_app());
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump();
      final route = ModalRoute.of(t.element(find.text('B')))!;
      expect(route.transitionDuration,
          lessThanOrEqualTo(const Duration(milliseconds: 300)));
      expect(route.reverseTransitionDuration,
          lessThanOrEqualTo(const Duration(milliseconds: 300)));
      // Halfway the new screen is still on its way.
      await t.pump(const Duration(milliseconds: 100));
      final mid = t.getRect(find.text('B'));
      await t.pump(const Duration(milliseconds: 201));
      expect(t.getRect(find.text('B')), isNot(mid));
      expect(route.animation!.status, AnimationStatus.completed);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('less motion: the new screen is there at once (${p.name})',
        (t) async {
      debugDefaultTargetPlatformOverride = p;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(_app());
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      final early = t.getRect(find.text('B'));
      await t.pumpAndSettle();
      expect(t.getRect(find.text('B')), early);
      // Back: the old screen is back at once too.
      Navigator.of(t.element(find.text('B'))).pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      final back = t.getRect(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('B'), findsNothing);
      expect(t.getRect(find.text('open')), back);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('light and dark cross-fade softly in 250 ms', (t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await t.pumpWidget(const SunMomentApp());
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(OnboardingScreen), findsOneWidget);
    final style = t.widget<MaterialApp>(find.byType(MaterialApp))
        .themeAnimationStyle!;
    expect(style.duration, const Duration(milliseconds: 250));
    expect(style.curve, SunMotion.move);
  });

  test('the motion tokens stay within 300 ms', () {
    expect(SunMotion.short, lessThanOrEqualTo(SunMotion.medium));
    expect(SunMotion.medium, const Duration(milliseconds: 300));
    expect(kExpandDuration, SunMotion.medium);
    expect(kExpandCurve, SunMotion.move);
  });
}
