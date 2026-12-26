// The country list opens quickly: only the rows in view are built, however
// long the list, and it still opens at the chosen country, scrolls to both
// ends, finds what is typed and answers the keys. Counts work, not time.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';

final _rows = find.byType(MenuItemButton, skipOffstage: false);
final _field = find.byType(TextField);

String? _picked;

Future<void> _pump(WidgetTester t, String? code, {double scale = 1}) async {
  _picked = null;
  await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(
          body: Padding(
              padding: const EdgeInsets.all(16),
              child: CountryPicker(
                  code: code, onChanged: (c) => _picked = c)))));
  await t.pumpAndSettle();
}

Future<void> _open(WidgetTester t) async {
  await t.tap(_field);
  await t.pumpAndSettle();
}

Finder _row(String name) => find.widgetWithText(MenuItemButton, name);

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => useLanguage(AppLanguage.nl));

  testWidgets('opening builds the rows in view, not all countries',
      (t) async {
    for (final code in ['NL', 'AF', 'ZW', null]) {
      await _pump(t, code);
      expect(_rows, findsNothing);
      final before = t.allElements.length;
      await _open(t);
      expect(_rows.evaluate().length, inInclusiveRange(7, 40),
          reason: '$code');
      // Flutter's own menu added over 16,000.
      expect(t.allElements.length - before, lessThan(4000), reason: '$code');
    }
  });

  testWidgets('it opens at the chosen country itself', (t) async {
    // "Caribisch Nederland" stands first in the alphabet and also holds
    // the word.
    for (final (code, name) in [
      ('NL', 'Nederland'),
      ('AF', 'Afghanistan'),
      ('ZW', 'Zimbabwe'),
    ]) {
      for (final scale in [1.0, 2.0]) {
        await _pump(t, code, scale: scale);
        await _open(t);
        expect(_row(name).hitTestable(), findsOneWidget,
            reason: '$name $scale');
        expect(t.takeException(), isNull);
      }
    }
  });

  testWidgets('it scrolls to both ends', (t) async {
    await _pump(t, 'NL');
    await _open(t);
    final list = find.byType(CustomScrollView);
    for (var i = 0; i < 30; i++) {
      await t.drag(list, const Offset(0, 330));
      await t.pumpAndSettle();
    }
    expect(_row('Afghanistan').hitTestable(), findsOneWidget);
    for (var i = 0; i < 60; i++) {
      await t.drag(list, const Offset(0, -330));
      await t.pumpAndSettle();
    }
    expect(_row('Zwitserland').hitTestable(), findsOneWidget);
    await t.tap(_row('Zwitserland'));
    await t.pumpAndSettle();
    expect(_picked, 'CH');
    expect(_rows, findsNothing);
  });

  testWidgets('typing, a short name and Enter', (t) async {
    await _pump(t, 'NL');
    await _open(t);
    await t.enterText(_field, 'usa');
    await t.pumpAndSettle();
    expect(_rows, findsOneWidget);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(_picked, 'US');
    await t.enterText(_field, 'qqqq');
    await t.pumpAndSettle();
    expect(_rows, findsNothing);
    await t.enterText(_field, '');
    await t.pumpAndSettle();
    expect(_rows.evaluate().length, inInclusiveRange(7, 40));
  });

  testWidgets('the arrow keys go round the list', (t) async {
    await _pump(t, 'AF');
    await _open(t);
    String text() => t.widget<TextField>(_field).controller!.text;
    await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await t.pumpAndSettle();
    final last = text();
    expect(last, isNot('Afghanistan'));
    expect(_row(last).hitTestable(), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    expect(text(), 'Afghanistan');
    for (var i = 0; i < 20; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(_row(text()).hitTestable(), findsOneWidget, reason: text());
    }
  });

  testWidgets('a screen reader hears the field, open or closed', (t) async {
    final h = t.ensureSemantics();
    await _pump(t, 'NL');
    expect(find.bySemanticsLabel(RegExp(S.land)), findsWidgets);
    final node = t.getSemantics(_field);
    expect(node.getSemanticsData().hasAction(SemanticsAction.expand), isTrue);
    await _open(t);
    expect(
        t.getSemantics(_field).getSemanticsData()
            .hasAction(SemanticsAction.collapse),
        isTrue);
    h.dispose();
  });
}
