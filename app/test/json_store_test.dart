// review 4, nr. 37 (r4-r1): one store for the logs, with a lock that holds
// across isolates, a one-time copy of an unreadable value and a schema
// envelope; the logs keep their keys and formats.
@TestOn('!windows')
library;

import 'package:clock/clock.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/json_store.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/feedback/error_log.dart';

/// A list of strings in a file, the way two isolates of the app share
/// storage: each read and write goes to the file (written whole, via a
/// temp file and a rename).
JsonStore<List<String>> fileStore(String path) => JsonStore<List<String>>(
      key: 'test_list_v1',
      empty: () => [],
      decode: (j, _) => [for (final e in j as List) e as String],
      encode: (l) => l,
      readRaw: () async {
        final f = File(path);
        return await f.exists() ? await f.readAsString() : null;
      },
      writeRaw: (v) async {
        final tmp = File('$path.${Isolate.current.hashCode}.tmp');
        await tmp.writeAsString(v, flush: true);
        await tmp.rename(path);
      },
    );

/// Adds [n] items named [who]-i, each with a pause between the read and
/// the write (where a lost update would happen).
Future<void> hammer(
    String path, String lockDir, String who, int n, bool locked) async {
  StoreLock.acrossIsolates = locked;
  StoreLock.directory = () => Directory(lockDir);
  final store = fileStore(path);
  for (var i = 0; i < n; i++) {
    await store.update((l) async {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      l.add('$who-$i');
    });
  }
}

void main() {
  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('json_store_test');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    StoreLock.acrossIsolates = false;
    StoreLock.directory =
        () => Directory('${Directory.systemTemp.path}/store_locks');
    StoreLock.staleAfter = const Duration(seconds: 30);
    tmp.deleteSync(recursive: true);
  });

  group('lock across isolates', () {
    Future<List<String>> race(bool locked) async {
      final path = '${tmp.path}/list.json';
      final lockDir = '${tmp.path}/locks';
      await Future.wait([
        Isolate.run(() => hammer(path, lockDir, 'a', 30, locked)),
        Isolate.run(() => hammer(path, lockDir, 'b', 30, locked)),
        hammer(path, lockDir, 'app', 30, locked),
      ]);
      return fileStore(path).load();
    }

    test('three isolates add at once: nothing is lost', () async {
      final all = await race(true);
      expect(all, hasLength(90));
      expect(all.toSet(), hasLength(90));
      // Released: no lock file is left.
      expect(Directory('${tmp.path}/locks').listSync(), isEmpty);
    });

    test('without the lock across isolates, updates do get lost', () async {
      // Shows the test above can see the race (as the per-isolate locks
      // of before review 4 nr. 37).
      expect(await race(false), hasLength(lessThan(90)));
    });

    test('RandomAccessFile.lock does not keep isolates apart', () async {
      // Why the store uses an atomic create (json_store.dart, StoreLock).
      final p = '${tmp.path}/fcntl.lock';
      final a = await File(p).open(mode: FileMode.append);
      await a.lock(FileLock.exclusive);
      final other = await Isolate.run(() async {
        final b = await File(p).open(mode: FileMode.append);
        await b.lock(FileLock.exclusive); // would throw if per isolate
        return true;
      });
      expect(other, isTrue);
      await a.close();
    });

    Link lockOf(String name) => Link('${tmp.path}/locks/$name.lock');

    test('a lock left by a process that is gone is taken at once', () async {
      StoreLock.acrossIsolates = true;
      StoreLock.directory = () => Directory('${tmp.path}/locks');
      Directory('${tmp.path}/locks').createSync();
      final now = clock.now().millisecondsSinceEpoch;
      lockOf('k').createSync('999999999:$now:dead');
      final sw = Stopwatch()..start();
      expect(await StoreLock.run('k', () async => 1), 1);
      expect(sw.elapsed, lessThan(const Duration(seconds: 1)));
      expect(lockOf('k').existsSync(), isFalse);
    });

    test('a lock left in this process is taken after staleAfter', () async {
      StoreLock.acrossIsolates = true;
      StoreLock.directory = () => Directory('${tmp.path}/locks');
      StoreLock.staleAfter = const Duration(milliseconds: 300);
      Directory('${tmp.path}/locks').createSync();
      final now = clock.now().millisecondsSinceEpoch;
      lockOf('k').createSync('$pid:$now:stuck');
      final sw = Stopwatch()..start();
      await StoreLock.run('k', () async {});
      expect(sw.elapsed, greaterThanOrEqualTo(const Duration(milliseconds: 200)));
    });

    test('a held lock is waited for, then taken', () async {
      StoreLock.acrossIsolates = true;
      StoreLock.directory = () => Directory('${tmp.path}/locks');
      Directory('${tmp.path}/locks').createSync();
      final now = clock.now().millisecondsSinceEpoch;
      lockOf('k').createSync('$pid:$now:other');
      var ran = false;
      final done = StoreLock.run('k', () async => ran = true);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(ran, isFalse);
      lockOf('k').deleteSync();
      await done;
      expect(ran, isTrue);
    });

    // Review 5, §2.17 (r5-e): a frozen process makes a held lock look
    // left behind; the holder checks before it writes.
    test('staleAfter is 30 s', () {
      expect(StoreLock.staleAfter, const Duration(seconds: 30));
    });

    test('a lock taken over during a change: read again, apply again',
        () async {
      StoreLock.acrossIsolates = true;
      StoreLock.directory = () => Directory('${tmp.path}/locks');
      String? stored = '[1]';
      final store = JsonStore<List<int>>(
        key: 'k',
        empty: () => [],
        decode: (v, _) => [for (final e in v as List) e as int],
        encode: (v) => v,
        readRaw: () async => stored,
        writeRaw: (v) async => stored = v,
      );
      var calls = 0;
      await store.update((list) {
        calls++;
        if (calls == 1) {
          // Meanwhile another isolate judged the lock stale, took it,
          // wrote and let go.
          lockOf('k').deleteSync();
          stored = '[1,2]';
        }
        list.add(3);
      });
      expect(calls, 2);
      expect(stored, '[1,2,3]');
      expect(lockOf('k').existsSync(), isFalse);
    });

    test('no usable directory: still one at a time within the isolate',
        () async {
      StoreLock.acrossIsolates = true;
      final file = File('${tmp.path}/not_a_dir')..writeAsStringSync('x');
      StoreLock.directory = () => Directory(file.path);
      final order = <int>[];
      await Future.wait([
        for (var i = 0; i < 3; i++)
          StoreLock.run('k', () async {
            order.add(i);
            await Future<void>.delayed(const Duration(milliseconds: 5));
            order.add(i);
          }),
      ]);
      expect(order, [0, 0, 1, 1, 2, 2]);
    });
  });

  group('tolerant reading', () {
    JsonStore<List<int>> ints({int? version, Object? Function(int, Object?)? migrate}) =>
        JsonStore<List<int>>(
          key: 'ints_v1',
          empty: () => [],
          decode: (j, damaged) {
            final out = <int>[];
            for (final e in j as List) {
              if (e is int) {
                out.add(e);
              } else {
                damaged();
              }
            }
            return out;
          },
          encode: (l) => l,
          backupKey: 'ints_corrupt_backup',
          version: version,
          migrate: migrate,
        );
    late SharedPreferencesAsync prefs;
    setUp(() => prefs = SharedPreferencesAsync());

    test('an unreadable value starts empty and is kept aside once', () async {
      await prefs.setString('ints_v1', '[1, 2');
      expect(await ints().load(), isEmpty);
      expect(await prefs.getString('ints_corrupt_backup'), '[1, 2');
      await prefs.setString('ints_v1', 'also broken');
      await ints().update((l) => l.add(7));
      expect(await prefs.getString('ints_corrupt_backup'), '[1, 2');
      expect(await prefs.getString('ints_v1'), '[7]');
    });

    test('a partly bad value keeps the rest, and is kept aside', () async {
      await prefs.setString('ints_v1', '[1,"x",3]');
      expect(await ints().load(), [1, 3]);
      expect(await prefs.getString('ints_corrupt_backup'), '[1,"x",3]');
    });

    test('a good value leaves no copy; nothing changed: nothing written',
        () async {
      var writes = 0;
      final store = JsonStore<List<int>>(
        key: 'ints_v1',
        empty: () => [],
        decode: (j, _) => [for (final e in j as List) e as int],
        encode: (l) => l,
        backupKey: 'ints_corrupt_backup',
        writeRaw: (v) async {
          writes++;
          await prefs.setString('ints_v1', v);
        },
      );
      await prefs.setString('ints_v1', '[1,2]');
      await store.update((l) {});
      expect(writes, 0);
      await store.update((l) => l.add(3));
      expect(writes, 1);
      expect(await prefs.getString('ints_corrupt_backup'), isNull);
    });

    test('a failing read throws and writes nothing', () async {
      final store = JsonStore<List<int>>(
        key: 'x',
        empty: () => [],
        decode: (j, _) => [],
        encode: (l) => l,
        readRaw: () async => throw const FileSystemException('no'),
        writeRaw: (_) async => fail('written'),
      );
      await expectLater(store.update((l) => l.add(1)), throwsException);
    });

    test('envelope: an older value is migrated, then stored with v', () async {
      await prefs.setString('ints_v1', '["1","2"]');
      final store = ints(
          version: 2,
          migrate: (from, j) {
            expect(from, 0);
            return [for (final e in j as List) int.parse(e as String)];
          });
      expect(await store.load(), [1, 2]);
      await store.update((l) => l.add(3));
      expect(jsonDecode((await prefs.getString('ints_v1'))!), {
        'v': 2,
        'data': [1, 2, 3]
      });
      expect(await store.load(), [1, 2, 3]);
    });

    test('envelope: a newer version is not guessed at', () async {
      await prefs.setString('ints_v1', '{"v":3,"data":[1]}');
      expect(await ints(version: 2).load(), isEmpty);
      // Kept apart from the first damaged copy, under its own key.
      expect(await prefs.getString('ints_corrupt_backup_newer'),
          '{"v":3,"data":[1]}');
      expect(await prefs.getString('ints_corrupt_backup'), isNull);
    });

    test('Review-N2069: an update over a newer version keeps that data aside',
        () async {
      await prefs.setString('ints_v1', '{"v":3,"data":[1]}');
      await ints(version: 2).update((l) => l.add(7));
      expect(jsonDecode((await prefs.getString('ints_v1'))!),
          {'v': 2, 'data': [7]});
      expect(await prefs.getString('ints_corrupt_backup_newer'),
          '{"v":3,"data":[1]}');
      // A next update (now of this version) leaves the copy alone.
      await ints(version: 2).update((l) => l.add(8));
      expect(await prefs.getString('ints_corrupt_backup_newer'),
          '{"v":3,"data":[1]}');
      expect(await prefs.getString('ints_corrupt_backup'), isNull);
    });

    test('Review-N2053: a migration that throws starts empty, the text kept',
        () async {
      await prefs.setString('ints_v1', '["a"]');
      final store = ints(
          version: 2, migrate: (from, j) => throw const FormatException('x'));
      expect(await store.load(), isEmpty);
      expect(await prefs.getString('ints_corrupt_backup'), '["a"]');
    });
  });

  // Fixtures in the formats the app stored before nr. 37: read as before,
  // and written back in the same format (older app versions and the
  // copies of a house, data/profiles.dart, read them as they are).
  group('existing stored logs', () {
    late SharedPreferencesAsync prefs;
    setUp(() => prefs = SharedPreferencesAsync());

    test('sun_log_v2', () async {
      const fixture = '{"own":["2026-11-05|wasmachine"],'
          '"starts":{"2026-11-05|wasmachine":"2026-11-05T10:00:00.000Z"},'
          '"taps":{"2026-11-05|wasmachine":"melding 2026-11-05T09:58:00.000Z"},'
          '"kwh":12.5,"runs":14,"saved":{"2026-11-05|wasmachine":0.4},'
          '"savedKwh":3.25,"savedYears":{"2026":3.25},'
          '"mateSaved":{"1a2b3c4d":{"2026-11-04|vaatwasser":0.3}},'
          '"foreign":{"eigen_1@1a2b3c4d":0.7},'
          '"mates":{"1a2b3c4d":["2026-11-04|vaatwasser"]},'
          '"mateStarts":{"1a2b3c4d":{"2026-11-04|vaatwasser":"2026-11-04T11:00:00.000Z"}}}';
      await prefs.setString('sun_log_v2', fixture);
      final log = await SunLog.load();
      expect(log.own, ['2026-11-05|wasmachine']);
      expect(log.lifetimeRuns, 14);
      expect(log.savedByYear, {2026: 3.25});
      expect(log.mates['1a2b3c4d'], ['2026-11-04|vaatwasser']);
      await log.save();
      expect(jsonDecode((await prefs.getString('sun_log_v2'))!),
          jsonDecode(fixture));
      // A run logged goes into the same format.
      final runs = await log.logDone(DateTime(2026, 11, 6), 'vaatwasser',
          kwhOf: (_) => 1.0);
      expect(runs, 15);
      final j = jsonDecode((await prefs.getString('sun_log_v2'))!) as Map;
      expect(j['own'], ['2026-11-05|wasmachine', '2026-11-06|vaatwasser']);
      expect(j.keys, containsAll((jsonDecode(fixture) as Map<String, dynamic>).keys));
      expect(await prefs.getString(SunLog.corruptBackupKey), isNull);
    });

    test('sun log under the five old keys is still read', () async {
      await prefs.setString('sun_log_v1', '["2026-11-05|wasmachine"]');
      await prefs.setInt('sun_log_lifetime_v1', 9);
      final log = await SunLog.load();
      expect(log.own, ['2026-11-05|wasmachine']);
      expect(log.lifetimeRuns, 9);
    });

    test('shift_log_v1', () async {
      final day = isoDay(placeNow());
      final fixture = '{"e":[{"d":"$day","id":"wasmachine","kwh":0.9,'
          '"m":0.12,"c":"EUR","u":1762425600000}],"lk":10.5,"ln":7,'
          '"lm":{"EUR":1.5},"lu":0}';
      String? stored = fixture;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      final log = await ShiftLog.load();
      expect(log.entries.single.money, 0.12);
      await log.add(ShiftEntry(day, 'tip:x', 0.5));
      final j = jsonDecode(stored!) as Map;
      expect(j['ln'], 8);
      expect(j['lu'], 1);
      expect(j['lc'], false);
      expect((j['e'] as List).first, (jsonDecode(fixture)['e'] as List).first);
      await log.remove(day, 'tip:x');
      expect(jsonDecode(stored!), jsonDecode(fixture));
    });

    test('yield_log_v1', () async {
      const fixture = '{"baselineK":0.92,"baselineFor":"fp","expected":'
          '{"2026-11-01":5.2},"actual":{"2026-11-01":4.9}}';
      await prefs.setString('yield_log_v1', fixture);
      final log = await YieldLog.load();
      expect(log.actual, {'2026-11-01': 4.9});
      await log.save();
      expect(jsonDecode((await prefs.getString('yield_log_v1'))!),
          jsonDecode(fixture));
      // A change keeps what another isolate stored since this copy.
      await prefs.setString('yield_log_v1',
          fixture.replaceFirst('"2026-11-01":5.2', '"2026-11-01":5.2,"2026-11-02":6'));
      await YieldLog.change((l) => l.actual['2026-11-02'] = 5.5);
      final j = jsonDecode((await prefs.getString('yield_log_v1'))!);
      expect(j['expected'], {'2026-11-01': 5.2, '2026-11-02': 6});
      expect(j['actual'], {'2026-11-01': 4.9, '2026-11-02': 5.5});
    });

    test('net_log_v1', () async {
      await prefs.setString(netLogKey, '[{"t":1762408800,"s":"w","x":"a","c":200}]');
      await addNetLog(NetLogEntry(
          timeUtc: DateTime.utc(2026, 11, 7),
          service: NetService.prices,
          sent: NetSent.priceZone));
      expect(jsonDecode((await prefs.getString(netLogKey))!), [
        {'t': 1762408800, 's': 'w', 'x': 'a', 'c': 200},
        {'t': DateTime.utc(2026, 11, 7).millisecondsSinceEpoch ~/ 1000, 's': 'p', 'x': 'z'},
      ]);
      expect((await recentNetLog()).first.service, NetService.prices);
    });

    test('error_log_v1', () async {
      await prefs.setString(errorLogKey, '["2026-11-01T05:00Z bg X"]');
      await logErrorLine('2026-11-02T05:00Z bg Y');
      expect(await prefs.getString(errorLogKey),
          '["2026-11-01T05:00Z bg X","2026-11-02T05:00Z bg Y"]');
      expect(await recentErrors(), hasLength(2));
    });

    test('day_skips_v1 (the older store) is read once v2 is missing',
        () async {
      // Review 5, §3.13 (r5-e): the skips moved to day_skips_v2 (async,
      // with an envelope); v1 is read, never written.
      final day = DateTime(2026, 11, 9);
      SharedPreferences.setMockInitialValues({
        DaySkips.legacyKey: [
          '2026-11-08|wasmachine|niet',
          '2026-11-09|droger|gedaan'
        ]
      });
      expect(await DaySkips.load(day), {'droger': SkipKind.doneOffSun});
      await DaySkips.set(day, 'wasmachine', SkipKind.notToday);
      final legacy = await SharedPreferences.getInstance();
      expect(legacy.getStringList(DaySkips.legacyKey), hasLength(2));
      expect(await prefs.getString(DaySkips.key),
          '{"v":1,"data":["2026-11-09|droger|gedaan","2026-11-09|wasmachine|niet"]}');
      expect(await DaySkips.load(day),
          {'droger': SkipKind.doneOffSun, 'wasmachine': SkipKind.notToday});
    });
  });
}
