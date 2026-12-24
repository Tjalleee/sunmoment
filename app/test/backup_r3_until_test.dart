// Review R3 (16 December 2026): each question of the background backup
// carries "until" (the end of this step's wait, epoch ms), so
// FolderBackup.kt starts no step after it; and the question is gone once
// Dart stops waiting, so a late write or delete is never started.
//
//   cd app && flutter test test/backup_r3_until_test.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/data/auto_backup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a question says until when, and is gone after the time-out',
      () async {
    SharedPreferences.setMockInitialValues({});
    final seen = <Map>[];
    final timer = Timer.periodic(const Duration(milliseconds: 5), (_) async {
      final raw = (await SharedPreferencesStorePlatform.instance.getAll())[
          'flutter.$autoBackupRequestKey'];
      if (raw is String) seen.add(jsonDecode(raw) as Map);
    });
    final deadline = DateTime.now().add(const Duration(milliseconds: 120));
    final folder = const PrefsBackupFolder(
            wait: Duration(seconds: 5), poll: Duration(milliseconds: 10))
        .until(deadline);
    // Nobody answers: the step fails at the deadline, not after 5 s.
    expect(await folder.list('content://folder'), isNull);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    timer.cancel();
    expect(seen, isNotEmpty);
    expect(seen.first['until'], deadline.millisecondsSinceEpoch);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getString(autoBackupRequestKey), isNull);
  });
}
