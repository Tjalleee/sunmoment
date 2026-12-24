// Review N2231–N3230 (review repo, 19 Dec 2026): behaviour that was right
// but pinned by no test.
//
//   cd app && flutter test test/review_n3230_testgaten_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/data/measured_log.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(_emptyPhone);

  test('Review-N3001: a move file of version 0 or below is not ours', () async {
    await Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).save();
    final j = jsonDecode(await buildPhoneMoveFile(note: 'n'))
        as Map<String, dynamic>;
    for (final v in [0, -1, '1', 1.5]) {
      j['version'] = v;
      expect(
          () => readPhoneMoveFile(jsonEncode(j)),
          throwsA(isA<PhoneMoveException>()
              .having((e) => e.error, 'error', PhoneMoveError.notOurs)),
          reason: '$v');
    }
    j['version'] = phoneMoveVersion;
    expect(readPhoneMoveFile(jsonEncode(j)), isNotNull);
  });

  test('Review-N3055: the measured log keeps the newest 400 days', () async {
    final first = DateTime.utc(2026, 1, 1);
    String day(int i) =>
        first.add(Duration(days: i)).toIso8601String().substring(0, 10);
    for (var i = 0; i < 401; i++) {
      await MeasuredLog.add(day(i), 1);
    }
    final log = await MeasuredLog.load();
    expect(log.kwh.length, 400);
    expect(log.kwh.containsKey(day(0)), isFalse, reason: 'the oldest goes');
    expect(log.kwh.containsKey(day(1)), isTrue);
    expect(log.kwh.containsKey(day(400)), isTrue);
  });

  test('Review-N2490: an unknown language gives English, none gives Dutch', () {
    final j = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson();
    expect(Settings.fromJson({...j, 'language': 'xx'}).language,
        AppLanguage.en);
    expect(Settings.fromJson({...j}..remove('language')).language,
        AppLanguage.nl);
  });

  test('Review-N2671: a day without weather steps has no explanation', () {
    expect(dayExplanation(steps: const [], latitude: 52.1, longitude: 5.1),
        isNull);
  });

  test('Review-N2454: the three waits a screen reader met in silence say so',
      () {
    for (final f in [
      'lib/ui/settings/move_group.dart',
      'lib/ui/household_screen.dart',
      'lib/ui/pair_qr.dart',
    ]) {
      final src = File(f).readAsStringSync();
      expect(RegExp(r'CircularProgressIndicator\(\s*\)').hasMatch(src),
          isFalse,
          reason: '$f: a spinner without semanticsLabel');
      expect(src, contains('semanticsLabel: S.winkelBezig'), reason: f);
    }
  });
}
