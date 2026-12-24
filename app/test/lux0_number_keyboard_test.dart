// The number pad closes: "done" on the field, and a tap beside it.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/detail_number_field.dart';

void main() {
  testWidgets('a tap beside the number field closes the keyboard', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      DetailNumberField(
          label: 'kWh',
          helper: '',
          suffix: 'kWh',
          value: null,
          min: 0,
          max: 10,
          onChanged: (_) {}),
      const SizedBox(height: 300, width: 300, key: ValueKey('beside')),
    ]))));
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.textInputAction, TextInputAction.done);
    await t.tap(find.byType(TextField));
    await t.pump();
    expect(t.testTextInput.isVisible, isTrue);
    await t.tapAt(t.getCenter(find.byKey(const ValueKey('beside'))));
    await t.pump();
    expect(FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()));
    expect(t.testTextInput.isVisible, isFalse);
  });
}
