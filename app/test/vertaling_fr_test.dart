// P065-1 (100 researchers, 29 Nov 2026): French typography. Before ":",
// ";", "?" and "!" a no-break space (U+00A0 or U+202F), never an ordinary
// space (the sign would wrap alone to the next line) and never none.
// Read from the ARB export of the Dart strings (app/l10n_arb/app_fr.arb,
// kept in step by tool/l10n_arb.py --check): every plain text at once.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final arb = jsonDecode(File('l10n_arb/app_fr.arb').readAsStringSync())
      as Map<String, Object?>;
  final texts = <String, String>{
    for (final e in arb.entries)
      if (!e.key.startsWith('@') && e.value is String && e.value != '')
        e.key: e.value! as String,
  };

  test('the export has the French texts', () {
    expect(texts.length, greaterThan(1000));
  });

  test('no ordinary space before : ; ? !', () {
    final bad = RegExp(r' [:;?!]');
    for (final MapEntry(:key, :value) in texts.entries) {
      expect(bad.hasMatch(value), isFalse, reason: '$key: $value');
    }
  });

  test('no word glued to ; ? ! or to a colon before a space', () {
    final glued = RegExp(r"[A-Za-zÀ-ÿ’»)0-9][;!?](?=\s|$)|[A-Za-zÀ-ÿ’»)0-9]:(?=\s)");
    for (final MapEntry(:key, :value) in texts.entries) {
      expect(glued.hasMatch(value), isFalse, reason: '$key: $value');
    }
  });
}
