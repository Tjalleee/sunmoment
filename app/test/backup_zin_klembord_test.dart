// The suggested passphrase for the device keys in a backup is copied as a
// secret: through the native side (marked sensitive, gone after five
// minutes), not the ordinary clipboard.
//
//   cd app && flutter test test/backup_zin_klembord_test.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/backup_secrets_tile.dart';

void main() {
  testWidgets('"Kopiëren" hands the passphrase to the secret clipboard', (
    t,
  ) async {
    useLanguage(AppLanguage.nl);
    final messenger = t.binding.defaultBinaryMessenger;
    final plain = <String>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        plain.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    final secret = <String>[];
    const system = MethodChannel('app.sunmoment/system');
    messenger.setMockMethodCallHandler(system, (call) async {
      if (call.method == 'copySecret') {
        secret.add((call.arguments as Map)['text'] as String);
        return true;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(system, null);
    });
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => askNewBackupPassphrase(context),
              child: const Text('ga'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('ga'));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pumpAndSettle();
    final shown = t
        .widget<TextField>(find.byKey(const ValueKey('backup_sleutels_zin')))
        .controller!
        .text;
    expect(shown.split('-'), hasLength(5));
    await t.tap(find.byKey(const ValueKey('backup_sleutels_kopieer')));
    await t.pump();
    expect(secret, [shown]);
    expect(plain, isEmpty);
    expect(find.text(S.backupSleutelsGekopieerd), findsOneWidget);
  });
}
