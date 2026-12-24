// E9 (internal notes): writes the move
// files of a released build, for test/fixtures/move/build_NN.json
// (test/history_survives_test.dart reads every file there).
//
// Run it in a checkout of the RELEASED build's commit, never in the
// current code (the point is a file written by the old code):
//
//   git archive <commit> app | tar -x -C /some/dir
//   cp app/tool/move_fixture_gen.dart /some/dir/app/tool/
//   cp app/test/fixtures/upgrade/build_NN.json /some/dir/app/test/fixtures/upgrade/
//   cd /some/dir/app && flutter pub get
//   IN=test/fixtures/upgrade/build_NN.json OUT=/tmp/move_NN.json \
//     TZ=Europe/Amsterdam flutter test tool/move_fixture_gen.dart
//
// Then wrap the output as the existing files are ({"_about", "build",
// "clockUtc", "homes"}) and never edit it by hand.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('write the move file of each home', () async {
    final input = Platform.environment['IN'];
    final output = Platform.environment['OUT'];
    if (input == null || output == null) {
      markTestSkipped('set IN and OUT');
      return;
    }
    final f = jsonDecode(File(input).readAsStringSync()) as Map;
    // The evening (18:00 UTC) of the upgrade fixture's own day, after
    // the runs it logged.
    final clockUtc = DateTime.parse(f['clockUtc'] as String).toUtc();
    final at = DateTime.utc(clockUtc.year, clockUtc.month, clockUtc.day, 18);
    final out = <String, Object?>{};
    for (final e in (f['homes'] as Map).entries) {
      final h = e.value as Map;
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues(
          (h['legacy'] as Map).cast<String, Object>());
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      // ignore: invalid_use_of_visible_for_testing_member
      FlutterSecureStorage.setMockInitialValues(
          (h['secure'] as Map).cast<String, String>());
      final prefs = SharedPreferencesAsync();
      for (final kv in (h['async'] as Map).entries) {
        final k = kv.key as String, v = kv.value;
        if (v is String) {
          await prefs.setString(k, v);
        } else if (v is bool) {
          await prefs.setBool(k, v);
        } else if (v is int) {
          await prefs.setInt(k, v);
        } else if (v is double) {
          await prefs.setDouble(k, v);
        } else if (v is List) {
          await prefs.setStringList(k, v.cast<String>());
        }
      }
      final text = await withClock(
          Clock.fixed(at), () => buildPhoneMoveFile(note: S.verhuisNotitie));
      out[e.key as String] = jsonDecode(text);
    }
    File(output).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(out));
  });
}
