// Review 14 #15: every text in lib/l10n/strings.dart is used by the app.
// A text that only the translation tests still read is dead weight in 23
// languages; this test fails when one appears.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every member of Strings is used in lib/', () {
    final strings = File('lib/l10n/strings.dart').readAsStringSync();
    final body = strings.substring(strings.indexOf('abstract class Strings'));
    final names = <String>{
      for (final m in RegExp(
              r'^  (?!static|const|//|factory)[\w<>?, ]+?\b(?:get )?(\w+)\s*(?:;|\(|=>)',
              multiLine: true)
          .allMatches(body))
        m.group(1)!,
    };
    expect(names.length, greaterThan(1000));

    final app = StringBuffer();
    final languages = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      if (f.path.contains('${Platform.pathSeparator}l10n${Platform.pathSeparator}strings')) {
        if (!f.path.endsWith('strings.dart')) languages.add(text);
      } else {
        app.write(text);
      }
    }
    final rest = app.toString();
    final unused = <String>[];
    for (final n in names) {
      final word = RegExp('\\b$n\\b');
      if (word.hasMatch(rest)) continue;
      // Used by strings.dart itself or by a language's own wording (a
      // helper such as maandNaam): more than its one definition. A line
      // `return name(...)` is a use, not a definition.
      final definition = RegExp('^ +(?!return\\b)[A-Za-z][\\w<>(), ?]*[\\w>?] (?:get )?$n\\b',
          multiLine: true);
      int uses(String t) =>
          word.allMatches(t).length - definition.allMatches(t).length;
      if (uses(strings) > 0) continue;
      if (languages.any((l) => uses(l) > 0)) continue;
      unused.add(n);
    }
    expect(unused, isEmpty, reason: 'texts nothing in lib/ uses');
  });
}
