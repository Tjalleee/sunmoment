// vertrouwen1 N5 (kBackupReadBack): before "Bestand openen" replaces this
// phone's data, the question names how many runs the checked file's
// logbook holds, so the user sees it is the right file. The read-back of
// the automatic backup itself is in test/auto_backup_test.dart.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/vertrouwen_n5_restore_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';

/// A backup file written by build 64 (E9's fixture), with 4 runs.
String _file() {
  final f = jsonDecode(
      File('test/fixtures/move/build_64.json').readAsStringSync()) as Map;
  return jsonEncode(f['homes']['nl_panelen']);
}

void main() {
  const channel = MethodChannel('app.sunmoment/system');
  tearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null));

  Future<void> open(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final text = _file();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (c) async {
      if (c.method == 'pickTextFile') return text;
      return null;
    });
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () =>
                        openPhoneMoveFile(context, onDone: (_) {}),
                    child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('the question names the runs in the file', (t) async {
    expect(kBackupReadBack, isTrue);
    await open(t);
    expect(find.text(S.verhuisVervangVraag), findsOneWidget);
    expect(find.textContaining(S.verhuisInhoud(4)), findsOneWidget);
  });

  testWidgets('flag off: the question as before', (t) async {
    backupReadBackEnabled = false;
    addTearDown(() => backupReadBackEnabled = kBackupReadBack);
    await open(t);
    expect(find.text(S.verhuisVervangVraag), findsOneWidget);
    expect(find.textContaining(S.verhuisInhoud(4)), findsNothing);
  });

  test('every language has the three new lines, with the number and date',
      () {
    final en = Strings.of(AppLanguage.en);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.verhuisInhoud(37), contains('37'), reason: l.name);
      expect(s.backupNagekeken('23-11'), contains('23-11'), reason: l.name);
      expect(s.backupNietLeesbaar.trim(), isNotEmpty, reason: l.name);
      if (l != AppLanguage.en) {
        expect(s.backupNietLeesbaar, isNot(en.backupNietLeesbaar),
            reason: l.name);
      }
    }
  });
}
