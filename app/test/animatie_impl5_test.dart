// Animation implementer 5: calm, seamless changes of size, and at once
// when the phone asks for no animations.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/counted_list.dart';
import 'package:sunmoment/ui/today/run_button.dart';

Widget _app(Widget home, {bool still = false}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!),
      home: home,
    );

CountedItem _item() => CountedItem(
    day: DateTime(2026, 11, 16),
    applianceId: 'wasmachine',
    kwh: 0.9,
    remove: () async {},
    restore: () async {});

void main() {
  Future<void> list(WidgetTester t, List<CountedItem> items,
          {bool still = false}) =>
      t.pumpWidget(_app(
          Scaffold(
              body: ListView(children: [
            CountedList(items: items, kwhText: (k) => '$k', onChanged: () {}),
            const SizedBox(key: ValueKey('onder'), height: 10),
          ])),
          still: still));

  double below(WidgetTester t) =>
      t.getTopLeft(find.byKey(const ValueKey('onder'))).dy;

  testWidgets('"Wat telde mee" closes smoothly when the last run goes out',
      (t) async {
    await list(t, [_item()]);
    final open = below(t);
    expect(open, greaterThan(0));
    await list(t, const []);
    expect(find.text(S.watTeldeMee), findsNothing);
    await t.pump(const Duration(milliseconds: 150));
    // Half way: the room is closing, not gone in one frame.
    expect(below(t), greaterThan(0));
    expect(below(t), lessThan(open));
    await t.pump(const Duration(milliseconds: 200));
    expect(below(t), 0);
  });

  testWidgets('"Wat telde mee" closes at once with less movement', (t) async {
    await list(t, [_item()], still: true);
    expect(below(t), greaterThan(0));
    await list(t, const [], still: true);
    await t.pump();
    expect(below(t), 0);
  });

  // '"Hoe telt de proef?" opens smoothly' is gone with that fold-out: the
  // trial is 21 calendar days on Android too since 28 November 2026
  // (internal notes), so there is no rule to unfold.

  testWidgets('the check mark grows calmly, never past full size', (t) async {
    await t.pumpWidget(_app(const PopIn(child: Icon(Icons.check))));
    double scale() => t
        .widget<Transform>(find
            .descendant(
                of: find.byType(PopIn), matching: find.byType(Transform))
            .first)
        .transform
        .storage[0];
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 25));
      expect(scale(), lessThanOrEqualTo(1.0));
    }
    expect(scale(), 1.0);
  });
}
