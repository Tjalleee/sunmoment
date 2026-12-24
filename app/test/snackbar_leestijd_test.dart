// Finding P011-1 (honderd perspectieven, 2026-11): a SnackBar that tells
// the user what to do, or offers a way out, stays 10 seconds instead of
// Flutter's 4. Someone with reading glasses or a magnifier must be able
// to read the sentence and still reach the button.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The SnackBar( ... ) call that contains [marker] in [path].
String _snackBarWith(String path, String marker) {
  final src = File(path).readAsStringSync();
  final at = src.indexOf(marker);
  expect(at, isNot(-1), reason: '$marker not found in $path');
  final start = src.lastIndexOf('SnackBar(', at);
  expect(start, isNot(-1), reason: 'no SnackBar around $marker in $path');
  return src.substring(start, at + marker.length);
}

void main() {
  const cases = {
    'lib/ui/today/ask_cards.dart': 'S.meldingenGeweigerd)',
    'lib/ui/test_message.dart': 'S.meldingenGeweigerd)',
    'lib/ui/today/extras.dart': 'S.widgetHandmatig)',
    'lib/ui/onboarding.dart': 'S.bewarenMislukt)',
    'lib/ui/save_or_say.dart': 'S.bewarenMislukt)',
  };
  for (final e in cases.entries) {
    test('${e.key}: ${e.value} stays 10 seconds', () {
      expect(_snackBarWith(e.key, e.value),
          contains('duration: const Duration(seconds: 10)'));
    });
  }
}
