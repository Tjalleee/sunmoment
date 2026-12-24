// Fixer 77 (r203): every message at the bottom with an action
// ("Ongedaan maken", "Invullen") stays while a screen reader or switch
// access is on (lib/ui/announce.dart keepBar, WCAG 2.2.1).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every SnackBarAction in lib/ui sits in a SnackBar with persist', () {
    final missing = <String>[];
    var found = 0;
    for (final f in Directory('lib/ui').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      // GROUP-AP (round 7): the app's own BarAction (bar_action.dart,
      // words that wrap) took the place of SnackBarAction.
      if (f.path.endsWith('bar_action.dart')) continue;
      for (final m in RegExp(r'\b(?:Snack)?BarAction\(').allMatches(src)) {
        final at = m.start;
        final bar = src.lastIndexOf('SnackBar(', at);
        if (bar < 0 || !src.substring(bar, at).contains('persist:')) {
          final line = '\n'.allMatches(src.substring(0, at)).length + 1;
          missing.add('${f.path}:$line');
        }
        found++;
      }
    }
    expect(missing, isEmpty);
    // The check still finds the bars (not empty-handed after a rename).
    expect(found, greaterThan(10));
  });
}
