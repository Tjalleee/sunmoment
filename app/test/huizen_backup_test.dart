// Cluster delta (29 November 2026): the move file and the backup with
// more than one house (A-09), reading a file in one go with a "half af"
// mark (A-11 H3), and the picker saying a file is too large (A-11 H4).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/huizen_backup_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/system.dart';

void _emptyPhone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  FlutterSecureStorage.setMockInitialValues({});
}

Settings _home(String place) =>
    Settings(placeName: place, lat: 52.1, lon: 5.1);

Future<String?> _async(String key) => SharedPreferencesAsync().getString(key);

/// A phone with two houses: "Thuis" (Utrecht, in use, one run) and
/// "Vakantiehuis" (Texel, one run, a fetched forecast).
Future<void> _twoHouses() async {
  _emptyPhone();
  await _home('Utrecht').save();
  await SunLog([]).logDone(DateTime(2026, 11, 20), 'wasmachine');
  await Houses.addHouse(currentName: 'Thuis', newName: 'Vakantiehuis');
  final s = (await Settings.load())!..placeName = 'Texel';
  await s.save();
  await SunLog.replaceWith(SunLog([]));
  await (await SunLog.load()).logDone(DateTime(2026, 11, 21), 'wasdroger');
  await SharedPreferencesAsync().setString('forecast_cache_v1', '{"x":1}');
  final other = (await Houses.load()).list.firstWhere((h) => h.name == 'Thuis');
  await Houses.switchTo(other.id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => housesEnabled = true);
  tearDown(() => housesEnabled = kHouses);

  group('A-09: every house in the file', () {
    test('the house key lists cover every house key once', () {
      for (final k in houseKeys) {
        final carried = phoneMoveHouseCarried.contains(k.key);
        final left = phoneMoveHouseNotCarried.contains(k.key);
        expect(carried != left, isTrue,
            reason: '${k.key}: put it in phoneMoveHouseCarried or '
                'phoneMoveHouseNotCarried (data/phone_move.dart)');
      }
      final all = {for (final k in houseKeys) k.key};
      expect(all.containsAll(phoneMoveHouseCarried), isTrue);
      expect(all.containsAll(phoneMoveHouseNotCarried), isTrue);
      // What the section leaves out, the file leaves out of the house in
      // use too (with its reason).
      for (final k in phoneMoveHouseNotCarried) {
        expect(phoneMoveKeys.contains(k), isFalse, reason: k);
        expect(phoneMoveLeftOut.containsKey(k), isTrue, reason: k);
      }
    });

    test('a phone with one house writes no section', () async {
      _emptyPhone();
      await _home('Utrecht').save();
      final file = jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map;
      expect(file.containsKey('houses'), isFalse);
      expect(readPhoneMoveFile(jsonEncode(file)).houses, isEmpty);
    });

    test('the other house goes in its own section, without caches',
        () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      final file = jsonDecode(text) as Map;
      // The house in use stays where it always was.
      expect((file['settings'] as Map)['placeName'], 'Utrecht');
      expect(file['version'], 1);
      final houses = file['houses'] as Map;
      expect(houses['inUse'], 'Thuis');
      final others = houses['others'] as List;
      expect(others, hasLength(1));
      expect(others.single['name'], 'Vakantiehuis');
      final values = others.single['values'] as Map;
      expect(values.keys.toSet().difference(phoneMoveHouseCarried), isEmpty);
      expect(values.containsKey('forecast_cache_v1'), isFalse);
      final settings = jsonDecode((values['settings_v1'] as List)[1] as String);
      expect(settings['placeName'], 'Texel');
      expect(values.containsKey('sun_log_v2'), isTrue);
      final d = readPhoneMoveFile(text);
      expect(d.houseName, 'Thuis');
      expect(d.houses.single.name, 'Vakantiehuis');
    });

    test('read on a phone with one house: the houses are added', () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home('Groningen').save();
      await applyPhoneMove(readPhoneMoveFile(text));
      expect((await Settings.load())!.placeName, 'Utrecht');
      final hs = await Houses.load();
      expect([for (final h in hs.list) h.name], ['Thuis', 'Vakantiehuis']);
      expect(hs.active!.name, 'Thuis');
      expect(await _async(phoneMoveIncomingKey), isNull);
      // The other house is all there: its settings and its run.
      await Houses.switchTo(hs.list.last.id);
      expect((await Settings.load())!.placeName, 'Texel');
      expect((await SunLog.load()).own.single, endsWith('|wasdroger'));
      // And it is no cache: none fetched yet for it.
      expect(await _async('forecast_cache_v1'), isNull);
      // Back: the house in use as read in.
      await Houses.switchTo(hs.list.first.id);
      expect((await SunLog.load()).own.single, endsWith('|wasmachine'));
    });

    test('read on a phone with more houses: only the house in use',
        () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home('Zwolle').save();
      await Houses.addHouse(currentName: 'Hier', newName: 'Daar');
      await applyPhoneMove(readPhoneMoveFile(text));
      expect([for (final h in (await Houses.load()).list) h.name],
          ['Hier', 'Daar']);
      expect((await Settings.load())!.placeName, 'Utrecht');
    });

    test('with the houses off nothing is added', () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      housesEnabled = false;
      _emptyPhone();
      await applyPhoneMove(readPhoneMoveFile(text));
      expect((await Houses.load()).several, isFalse);
      expect((await Settings.load())!.placeName, 'Utrecht');
    });

    test('a damaged house is left out, the rest of the file reads',
        () async {
      await _twoHouses();
      final file = jsonDecode(await buildPhoneMoveFile(note: 'n')) as Map;
      final others = (file['houses'] as Map)['others'] as List;
      others.add({
        'name': 'Kapot',
        'values': {
          'settings_v1': ['s', 'geen json'],
        },
      });
      others.add({'name': 'Zonder', 'values': <String, Object>{}});
      others.add({
        'name': 'Vreemd',
        'values': {
          'settings_v1': (others.first['values'] as Map)['settings_v1'],
          'household_v1': ['s', 'sleutel'],
          'sun_log_v2': ['i', 'geen getal'],
        },
      });
      final d = readPhoneMoveFile(jsonEncode(file));
      expect([for (final h in d.houses) h.name], ['Vakantiehuis', 'Vreemd']);
      expect(d.houses.last.values.keys, ['settings_v1']);
      // A section that is no section: as a file without one.
      file['houses'] = 'x';
      expect(readPhoneMoveFile(jsonEncode(file)).houses, isEmpty);
    });

    test('the backup files of released builds still read and write',
        () async {
      final fixtures = Directory('test/fixtures/move')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'));
      expect(fixtures, isNotEmpty);
      for (final f in fixtures) {
        final homes = (jsonDecode(f.readAsStringSync()) as Map)['homes'] as Map<String, dynamic>;
        for (final e in homes.entries) {
          _emptyPhone();
          final d = readPhoneMoveFile(jsonEncode(e.value));
          expect(d.houses, isEmpty, reason: e.key);
          expect(d.houseName, isNull, reason: e.key);
          await applyPhoneMove(d);
          expect(await Settings.load(), isNotNull, reason: e.key);
          expect((await Houses.load()).several, isFalse, reason: e.key);
          expect(await _async(phoneMoveIncomingKey), isNull, reason: e.key);
        }
      }
    });
  });

  group('A-11 H3: read in one go', () {
    test('a stop half-way is finished at the next start', () async {
      _emptyPhone();
      await _home('Utrecht').save();
      await SunLog([]).logDone(DateTime(2026, 11, 20), 'wasmachine');
      final text = await buildPhoneMoveFile(note: 'n');
      // The new phone: its own start, then the mark was written and the
      // app stopped before (or during) the writes.
      _emptyPhone();
      await _home('Zwolle').save();
      await SharedPreferencesAsync().setString(
          phoneMoveIncomingKey, jsonEncode({'text': text}));
      expect(await finishPhoneMove(), isTrue);
      expect((await Settings.load())!.placeName, 'Utrecht');
      expect((await SunLog.load()).own.single, endsWith('|wasmachine'));
      expect(await phoneMoveTodoDue(), isTrue);
      expect(await _async(phoneMoveIncomingKey), isNull);
      // Nothing to do at the next start.
      expect(await finishPhoneMove(), isFalse);
    });

    test('the houses of a mark come with the ids chosen first, once',
        () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home('Zwolle').save();
      final mark = jsonEncode({
        'text': text,
        'houseIds': ['2'],
      });
      await SharedPreferencesAsync().setString(phoneMoveIncomingKey, mark);
      expect(await finishPhoneMove(), isTrue);
      // Stopped again after the houses were written: the same result.
      await SharedPreferencesAsync().setString(phoneMoveIncomingKey, mark);
      expect(await finishPhoneMove(), isTrue);
      final hs = await Houses.load();
      expect([for (final h in hs.list) '${h.id}:${h.name}'],
          ['1:Thuis', '2:Vakantiehuis']);
    });

    test('a mark whose file cannot be read goes; nothing changes',
        () async {
      _emptyPhone();
      await _home('Zwolle').save();
      await SharedPreferencesAsync().setString(
          phoneMoveIncomingKey, jsonEncode({'text': '{"format":"x"}'}));
      expect(await finishPhoneMove(), isFalse);
      expect(await _async(phoneMoveIncomingKey), isNull);
      expect((await Settings.load())!.placeName, 'Zwolle');
      await SharedPreferencesAsync()
          .setString(phoneMoveIncomingKey, 'geen json');
      expect(await finishPhoneMove(), isFalse);
      expect(await _async(phoneMoveIncomingKey), isNull);
    });

    test('a write that fails puts back what was there, and leaves no mark',
        () async {
      _emptyPhone();
      await _home('Utrecht').save();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home('Zwolle').save();
      final write = ShiftLog.write;
      ShiftLog.write = (_) async => throw StateError('disk full');
      addTearDown(() => ShiftLog.write = write);
      await expectLater(applyPhoneMove(readPhoneMoveFile(text)),
          throwsA(isA<PhoneMoveWriteError>()));
      expect((await Settings.load())!.placeName, 'Zwolle');
      expect(await _async(phoneMoveIncomingKey), isNull);
    });

    test('Review R4: a failure after the houses puts the houses back too',
        () async {
      await _twoHouses();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await _home('Zwolle').save();
      final listBefore = await _async(Houses.listKey);
      var addedFirst = false;
      phoneMoveAfterHousesForTest = () async {
        addedFirst = (await Houses.load()).several;
        throw StateError('disk full');
      };
      addTearDown(() => phoneMoveAfterHousesForTest = null);
      await expectLater(applyPhoneMove(readPhoneMoveFile(text)),
          throwsA(isA<PhoneMoveWriteError>()));
      expect(addedFirst, isTrue, reason: 'the house was added, then undone');
      expect(await _async(Houses.listKey), listBefore);
      expect((await Houses.load()).several, isFalse);
      for (final id in ['2', '3']) {
        expect(await _async(Houses.copyKey(id)), isNull);
      }
      expect((await Settings.load())!.placeName, 'Zwolle');
      expect(await _async(phoneMoveIncomingKey), isNull);
    });

    test('a finish that cannot write keeps its mark for the next start',
        () async {
      _emptyPhone();
      await _home('Utrecht').save();
      final text = await buildPhoneMoveFile(note: 'n');
      _emptyPhone();
      await SharedPreferencesAsync().setString(
          phoneMoveIncomingKey, jsonEncode({'text': text}));
      final write = ShiftLog.write;
      ShiftLog.write = (_) async => throw StateError('disk full');
      expect(await finishPhoneMove(), isFalse);
      expect(await _async(phoneMoveIncomingKey), isNotNull);
      ShiftLog.write = write;
      expect(await finishPhoneMove(), isTrue);
      expect((await Settings.load())!.placeName, 'Utrecht');
      expect(await _async(phoneMoveIncomingKey), isNull);
    });
  });

  group('A-11 H4: the picker says why', () {
    const channel = MethodChannel('app.sunmoment/system');
    Future<void> answer(String code) async => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: code);
    });
    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    test('too large and unreadable are told apart; others are nothing',
        () async {
      await answer('tooBig');
      await expectLater(
          SystemChannel.pickTextFile(maxBytes: 10),
          throwsA(isA<PickedFileUnreadable>()
              .having((e) => e.tooBig, 'tooBig', isTrue)));
      await answer('unreadable');
      await expectLater(
          SystemChannel.pickTextFile(maxBytes: 10),
          throwsA(isA<PickedFileUnreadable>()
              .having((e) => e.tooBig, 'tooBig', isFalse)));
      await answer('other');
      expect(await SystemChannel.pickTextFile(maxBytes: 10), isNull);
    });

    test('a file too large to be ours', () {
      final big = jsonEncode({'x': 'a' * (phoneMoveMaxBytes + 1)});
      expect(
          () => readPhoneMoveFile(big),
          throwsA(isA<PhoneMoveException>()
              .having((e) => e.error, 'error', PhoneMoveError.tooBig)));
    });
  });
}
