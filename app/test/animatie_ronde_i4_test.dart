// Animation round, implementer 4: one clock per change, calm arrivals,
// and no motion when the phone asks for none.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/animatie_ronde_i4_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/choice_mark.dart';
import 'package:sunmoment/ui/contract_fields.dart' show BigChoice;
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart' show PopIn;

Widget _app(Widget child, {bool still = false}) => MaterialApp(
      theme: buildTheme(Brightness.light),
      builder: still
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!)
          : null,
      home: Scaffold(body: Center(child: child)),
    );

Color? _tileFill(WidgetTester t) => t
    .widget<Material>(find
        .descendant(of: find.byType(BigChoice), matching: find.byType(Material))
        .first)
    .color;

void main() {
  testWidgets('the check mark after "Gedaan" never grows past full size',
      (t) async {
    await t.pumpWidget(_app(const PopIn(child: Icon(Icons.check))));
    double scale() => t
        .widget<Transform>(find
            .descendant(
                of: find.byType(PopIn), matching: find.byType(Transform))
            .first)
        .transform
        .storage[0];
    for (var ms = 0; ms <= 300; ms += 16) {
      expect(scale(), lessThanOrEqualTo(1.0), reason: '$ms ms');
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(scale(), 1.0);
  });

  group('a choice tile', () {
    Widget tile(bool selected) => SizedBox(
        width: 260,
        child: BigChoice(label: 'Ja', selected: selected, onTap: () {}));

    testWidgets('fill and edge change together, within 300 ms', (t) async {
      await t.pumpWidget(_app(tile(false)));
      final scheme = buildTheme(Brightness.light).colorScheme;
      expect(_tileFill(t), scheme.surfaceContainerLow);
      await t.pumpWidget(_app(tile(true)));
      await t.pump(const Duration(milliseconds: 60));
      // Halfway: the fill is on its way, not switched at once.
      expect(_tileFill(t), isNot(chosenFill(scheme)));
      expect(_tileFill(t), isNot(scheme.surfaceContainerLow));
      await t.pump(const Duration(milliseconds: 240));
      expect(_tileFill(t), chosenFill(scheme));
    });

    testWidgets('instant with less movement on the phone', (t) async {
      await t.pumpWidget(_app(tile(false), still: true));
      await t.pumpWidget(_app(tile(true), still: true));
      await t.pump();
      final scheme = buildTheme(Brightness.light).colorScheme;
      expect(_tileFill(t), chosenFill(scheme));
    });
  });

  testWidgets('a chip moves on the clock of its mark, and not at all with less '
      'movement on the phone', (t) async {
    late ChipAnimationStyle moving, still;
    await t.pumpWidget(_app(Builder(builder: (context) {
      moving = chipMotion(context);
      return const SizedBox();
    })));
    await t.pumpWidget(_app(Builder(builder: (context) {
      still = chipMotion(context);
      return const SizedBox();
    }), still: true));
    expect(moving.selectAnimation?.duration, kChoiceDuration);
    expect(moving.selectAnimation?.reverseDuration, kChoiceDuration);
    for (final a in [
      still.selectAnimation,
      still.enableAnimation,
      still.avatarDrawerAnimation,
      still.deleteDrawerAnimation,
    ]) {
      expect(a?.duration, Duration.zero);
    }
  });

  test('the plain ripple, not the 600 ms sparkle', () {
    expect(buildTheme(Brightness.light).splashFactory,
        InkRipple.splashFactory);
    expect(buildTheme(Brightness.dark).splashFactory,
        InkRipple.splashFactory);
  });
}
