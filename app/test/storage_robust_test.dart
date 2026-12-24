// Storage robustness: Infinity in a move file and the settings format
// version.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/storage_robust_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<String> file() async {
    await Settings(
            country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        .save();
    return buildPhoneMoveFile(note: 'n');
  }

  test('1e999 in the yield log: damaged when read, not at writing',
      () async {
    final raw = (await file()).replaceFirst(
        RegExp(r'^\{'), '{"yieldLog":{"actual":{"2026-06-01":1e999}},');
    expect(
        () => readPhoneMoveFile(raw),
        throwsA(isA<PhoneMoveException>()
            .having((e) => e.error, 'error', PhoneMoveError.damaged)));
  });

  test('1e999 in the shift log: damaged when read', () async {
    final raw = (await file())
        .replaceFirst(RegExp(r'^\{'), '{"shiftLog":{"e":[{"k":1e999}]},');
    expect(() => readPhoneMoveFile(raw), throwsA(isA<PhoneMoveException>()));
  });

  test('readOrRescue with Infinity and a broken field does not throw', () {
    final j = jsonDecode(
            '{"country":"nl","lat":52.1,"lon":5.1,'
            '"yieldFactor":1e999,"placeName":5}')
        as Map<String, dynamic>;
    expect(() => Settings.readOrRescue(j), returnsNormally);
  });

  test('a newer format version is kept on save', () {
    final s = Settings.fromJson({
      ...Settings(
              country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          .toJson(),
      'v': 2,
    });
    expect(s.toJson()['v'], 2);
  });
}
